# App 128 Page 25 — AP Cash Requirement (`XXME_AP_CASH_REQ_PKG`)

Target environment: **`APEXQ_AWS`** (`GL_ACCOUNTS` schema, Oracle AI Database `23.26.3` / 26ai, Oracle APEX `26.2`, Application `128` *"TMS GBS Control Tower"*, EBS 12.2 read-only DB link `@ADG`).

Source Blitz Report adapted: `C:\Dev\Gravity-Apex\app128_month_end_ai\reference\blitz-excel-skill-reports\sql\AP Cash Requirement.sql` (DTRXI4 Blitz Report ID `96`).

---

## 1. Key Transformations from Blitz Report #96 to APEX App 128

| Original Blitz Report Construct | Why It Could Not Run As-Is on `@ADG` | App 128 Adaptation (`XXME_AP_CASH_REQ_PKG`) |
|---|---|---|
| `ap_apxcrrcr_xmlp_pkg.c_amountformula(...)` & `c_base_currency_amountformula(...)` | `APPSREAD@ADG` has **no `EXECUTE` privilege** on `AP_APXCRRCR_XMLP_PKG`. Additionally, both formulas rely on XMLP package globals (`P_CHECK_DATE_V`, `P_PAY_ONLY_WHEN_DUE_FLAG`) that are `NULL` unless `BEFOREREPORT` ran, silently dropping early-payment discounts. | Rewritten in **100% pure SQL** using explicit bind variables `:b_payment_date` (defaults to `TRUNC(SYSDATE)`) and `:b_pay_only_when_due` (defaults to `'N'`). |
| `xxen_util.ap_invoice_status(...)` & `ap_invoices_utility_pkg.get_approval_status(...)` | Fails at runtime over `@ADG` with **`ORA-00942`** (line 620 of `AP_INVOICES_UTILITY_PKG`). | Rewritten in **100% pure SQL** via 3 compact primary-key-indexed scalar subqueries (`ap_holds_all`, `ap_invoice_distributions_all`, `ap_payment_schedules_all`) + `financials_system_params_all` + `fnd_concurrent_requests`/`fnd_concurrent_programs`. Verified **1,500 / 1,500 = 0 differences** against live EBS on `DTRXI4`. |
| `ap_invoices_utility_pkg.get_payment_status(...)` & `xxen_util.meaning(...)` | Per-row remote PL/SQL RPC overhead over `@ADG`. | Inlined in pure SQL (`ps_packed` check + English lookup labels `Not Paid` / `Partially Paid` / `Fully Paid`, `Yes` / `No`). |
| `xxen_util.meaning(apsa.payment_method_lookup_code, 'PAYMENT METHOD', 200)` | On Terex EBS R12.2, legacy column `apsa.payment_method_lookup_code` is **100% NULL**; actual values (`EFT`, `WIRE`, `CHECK`, `VCARD`, `CLEARING`) live in `apsa.payment_method_code`. | Reads `apps.iby_payment_methods_tl@ADG` (`language = 'US'`) on `apsa.payment_method_code` with fallback to `fnd_lookup_values` and raw code; preserves column name `payment_method_lookup_code` and also exposes `payment_method_code`. |
| `fnd_currencies` joined only on `aia.invoice_currency_code` | Original SQL passed invoice-currency `precision`/`minimum_accountable_unit` into `base_currency_amount` rounding. | Joins `apps.fnd_currencies@ADG` twice: `fc_inv` on `invoice_currency_code` (for `EURO`/`EMU` in `num_invoices_no_rate`) and `fc_base` on `aspa.base_currency_code` (for base currency rounding). |
| `&apt_table` (`ap_payment_templates`) & Federal `fv_econ_benf_disc` | Out of scope for APEX Page 25. | Removed cleanly; replaced by standard APEX bind filters. |
| Optional filters & `@ADG` performance | Unfiltered GBS open payment schedules exceed ~390k rows; `LATERAL` or `WITH+MATERIALIZE` breaks `DRIVING_SITE`; `(:b IS NULL OR col = :b)` disables indexes. | Pipelined `XXME_AP_CASH_REQ_PKG.get_cash_requirements` dynamically appends only active `WHERE` predicates and binds every value via `DBMS_SQL.BIND_VARIABLE` + `DBMS_SQL.TO_REFCURSOR`, using `/*+ QB_NAME(src) DRIVING_SITE(apsa) */`, `/*+ NO_MERGE */`, and comma joins. |
| Column width `hz_parties.party_name` | `VARCHAR2(360)` in EBS (exceeds 240). | Sized to `VARCHAR2(360)` in `xxme_ap_cash_req_row_ot` to prevent `ORA-06502`. |

---

## 2. Parameter Semantics (Clarifying Legacy EBS 11i vs R12 Terminology)

Oracle's legacy `APXCRRCR` report swapped the names "Approved" and "Validated". In `XXME_AP_CASH_REQ_PKG` and Page 25, parameter names match modern R12 meaning:

| Parameter / APEX Item | Default | Behavior |
|---|---|---|
| `p_ledger_id` / `P25_LEDGER_ID` | `NULL` (GBS ledgers `1003, 5001, 10001`) | Restricts to one ledger when provided; otherwise defaults to all 3 GBS ledgers. |
| `p_org_id` / `P25_ORG_ID` | `NULL` | Restricts to a single Operating Unit (`hou.organization_id` and `apsa.org_id`). |
| `p_due_date_from` / `P25_DUE_DATE_FROM` | Page default: `TRUNC(SYSDATE)` | Inclusive lower bound on `apsa.due_date`. |
| `p_due_date_to` / `P25_DUE_DATE_TO` | Page default: `TRUNC(SYSDATE) + 30` | Inclusive upper bound (`apsa.due_date < TRUNC(p_due_date_to) + 1`). |
| `p_payment_date` / `P25_PAYMENT_DATE` | `TRUNC(SYSDATE)` | Reference date for evaluating 1st / 2nd / 3rd early-payment discount tiers. |
| `p_pay_only_when_due` / `P25_PAY_ONLY_WHEN_DUE` | `'N'` | When `'Y'`, suppresses early-payment discount unless supplier site `always_take_disc_flag = 'Y'`. |
| `p_supplier_name` / `P25_SUPPLIER_NAME` | `NULL` | Case-insensitive contains search against `hp.party_name` or `aps.vendor_name`. |
| `p_supplier_number` / `P25_SUPPLIER_NUMBER` | `NULL` | Exact match against `aps.segment1`. |
| `p_pay_group` / `P25_PAY_GROUP` | `NULL` | Exact match against `aia.pay_group_lookup_code`. |
| `p_payment_currency` / `P25_PAYMENT_CURRENCY` | `NULL` | Exact match against `aia.payment_currency_code`. |
| `p_priority_from` / `P25_PRIORITY_FROM` | `NULL` | Minimum priority (`1` = highest priority; `NVL(apsa.payment_priority, 99) >= :b_priority_from`). |
| `p_priority_to` / `P25_PRIORITY_TO` | `NULL` | Maximum priority (`99` = lowest priority; `NVL(apsa.payment_priority, 99) <= :b_priority_to`). |
| `p_include_unvalidated` / `P25_INCLUDE_UNVALIDATED` | `'Y'` | When `'N'`, excludes invoices whose validation status is `NEVER APPROVED`, `NEEDS REAPPROVAL`, or `UNAPPROVED`. |
| `p_include_unapproved` / `P25_INCLUDE_UNAPPROVED` | `'Y'` | When `'N'`, restricts to workflow-approved invoices (`wfapproval_status IN ('NOT REQUIRED','WFAPPROVED','MANUALLY APPROVED')`). |
| `p_exclude_selected` / `P25_EXCLUDE_SELECTED` | `'N'` | When `'Y'`, excludes installments already locked by a payment batch (`apsa.checkrun_id IS NULL`). |
| `p_db_link` / `P25_DB_LINK` | `'ADG'` | Validated via `xxme_db_source_pkg.normalize_db_link`. |

---

## 3. File Manifest

| File | Purpose |
|---|---|
| `01_types_xxme_ap_cash_req.sql` | Creates `xxme_ap_cash_req_row_ot` (37 original + 12 APEX helper columns) and `xxme_ap_cash_req_row_nt`. |
| `02_xxme_ap_cash_req_pkg.pks` | Package specification for `xxme_ap_cash_req_pkg`. |
| `03_xxme_ap_cash_req_pkg.pkb` | Pipelined package body with `DBMS_SQL` dynamic binding, pure-SQL discount/status logic, and `@ADG` tuning. |
| `04_apex_page25_sql.sql` | APEX App 128 Page 25 item list, `@ADG`-safe cascading LOVs, Interactive Report SQL, and KPI Summary SQL. |
| `05_standalone_adg_query.sql` | Standalone parameterized `@ADG` query for ad-hoc testing in Toad/SQL Developer or direct APEX region use. |
| `06_verify_readonly_and_rollback.sql` | Pre-deploy checks, 3-ledger post-deploy verification queries, and rollback `DROP` commands. |
| `README.md` | This guide. |

---

## 4. Deployment Order (`APEXQ_AWS`, connected as `GL_ACCOUNTS`)

> **Approval gate:** Do not run DDL/PLSQL scripts until the user gives an explicit **"go"**. Only App 128 / `GL_ACCOUNTS` is touched; App 115 stays untouched.

1. Run Section A of `06_verify_readonly_and_rollback.sql` (pre-checks).
2. Run `@01_types_xxme_ap_cash_req.sql` (types + zero compile errors).
3. Run `@02_xxme_ap_cash_req_pkg.pks` (package spec + zero compile errors).
4. Run `@03_xxme_ap_cash_req_pkg.pkb` (package body + zero compile errors).
5. Run Section B of `06_verify_readonly_and_rollback.sql` (3-ledger verification across `1003`, `5001`, `10001`).
6. Wire Page 25 in App 128 using `04_apex_page25_sql.sql` (or build a single-page APEX 26.2 export after backing up App 128).

### Rollback
```sql
DROP PACKAGE xxme_ap_cash_req_pkg;
DROP TYPE xxme_ap_cash_req_row_nt;
DROP TYPE xxme_ap_cash_req_row_ot;
```

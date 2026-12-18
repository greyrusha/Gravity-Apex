# Ergo 1.0 — App 600 Phase 2 `v2.1` Independent Round 3 Review

**Review date:** 2026-12-16
**Release candidate:** `v2.1`
**Scope:** independent, adversarial, read-only pre-deployment review. No code files were modified. No DDL/DML, compilation, concurrent jobs, SQL*Loader, or `apex import` was run. No other model's Round 1/2/3 review or challenge file was read. Owner-locked `D-01`–`D-06` and all withdrawn `CH-ERGO-*` items are treated as closed.

> **Snapshot-integrity notice:** the findings and verdict below apply to the exact `v2.1` files hashed at the start of this review (the §2 values). The source files changed on disk later in the session while this audit was running. At final close-out, `sql/02_xxcr_packages.sql` was 14,296 lines with SHA-256 `aa2e1af03cd2319e8f58262224f35aded4f4b53077018bdaf128ed7c18c75699` (baseline 13,872 / `045268bd…`), `sql/26` was 2,964 lines / `fb9d4805…` (baseline 2,800 / `a2134fe4…`), and `ebs/03` was 2,314 lines / `66d25050…` (baseline 2,095 / `4ab89e42…`). Findings must not be assumed to describe, or to be closed by, that later working tree. A new release label and fresh hashes are required for the next review. Importantly, the later tree visibly contains fixes for NB-01 (AY column handled, later lines shifted), NH-01 (POSIX regex and early return for excluded contacts), and NM-02 (excluded-row early return), confirming the original snapshot findings rather than contradicting them.

## 1. Audit Metadata & SHA-256 Verification

**Snapshot-integrity caveat:** all 31 deliverables were hashed **before** source review, and at that time every digest and line count matched `Model_Review_Brief_v2.1_2026-12-16.md` §2 exactly. The findings below refer to that original snapshot (line references were captured against it). **After the initial audit completed, the files in the directory changed on disk during this review session.** A final close-out hash showed: `sql/02` = 14,296 lines / `aa2e1af03cd2319e8f58262224f35aded4f4b53077018bdaf128ed7c18c75699` (baseline 13,872 / `045268bd…`); `sql/26` = 2,964 / `fb9d480542de8f92f79d6cda3a49ef5dbf0193bd59b6f6ec3d005beaf4abb2fc` (baseline 2,800 / `a2134fe4…`); `ebs/03` = 2,314 / `66d2505012f53ef9e91dbd4e55913ea61f2abd1b3019321d989cd61ef856aa41` (baseline 2,095 / `4ab89e42…`). `ebs/02` remained at the baseline digest. **The conclusions below do not claim to describe that later working tree**, and the changed tree must not be assumed to have the same defects or fixes. Re-baseline and re-run the full review against a frozen release artifact before deployment.

### Baseline verification (performed before any source audit)

| # | File | Lines | SHA-256 vs §2 |
|---:|---|---:|:---:|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | 240 | Match |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 255 | Match |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | Match |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 2,095 | Match |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | 309 | Match |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | 78 | Match |
| 7 | `sql/02_xxcr_packages.sql` | 13,872 | Match |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | 2,800 | Match |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | 104 | Match |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | 1,751 | Match |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | 570 | Match |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,705 | Match |
| 13 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,410 | Match |
| 14 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | Match |
| 15 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | 21 | Match |
| 16 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | 21 | Match |
| 17 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | 21 | Match |
| 18 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | 21 | Match |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | 21 | Match |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | 21 | Match |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | 21 | Match |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | 21 | Match |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | 21 | Match |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | 31 | Match |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | 21 | Match |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | 21 | Match |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | 21 | Match |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | 31 | Match |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | 21 | Match |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | 31 | Match |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | 21 | Match |

Parent context was read from `C:\Dev\Gravity-Apex\sql\` (tables, security, triggers, LOV/index migrations) and `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` (parent pages/shared components). Four independent source audits were cross-checked against the actual files before findings were accepted.

### Read-only database checks executed

All were `SELECT` only through saved SQLcl connection `APEXQ_AWS` (`GL_ACCOUNTS`, `QTRXAPX`).

- Local dictionary: `USER_OBJECTS`, `USER_CONSTRAINTS`, `USER_TAB_COLUMNS`, `ALL_ARGUMENTS` for package validity/signature checks.
- `@ADG` (`APPSREAD`): `HZ_CUST_ACCOUNT_V2PUB.CREATE_CUST_ACCT_RELATE` overloads 1 and 2. Overload 2 has `X_CUST_ACCT_RELATE_ID OUT NUMBER` at position 3, confirming `ebs/03` calls the intended 6-parameter overload.
- `@ADG`: `HZ_CUSTOMER_PROFILE_V2PUB` record fields include `MIN_DUNNING_AMOUNT` and `MIN_STATEMENT_AMOUNT`, confirming those attribute names exist.
- Local FK/delete-rule metadata for `XXCR_STG_PROFILE_AMTS`, `XXCR_STG_ACCT_RELATES`, `XXCR_STG_PAYMENT_INSTR`: all have `ON DELETE CASCADE` from `XXCR_STG_CUSTOMERS` (`PROFILE_AMTS` and `PAYMENT_INSTR` also from `XXCR_STG_SITE_USES`). This refuted the candidate stale-child-row defect.
- `@ADG` (`APPSREAD`): active `HZ_CUST_SITE_USES_ALL` rows and staging/customer counts. No data changes were made.
- Local regex semantics: `regexp_like('sales@domain.com', '^[^@\s]+@[^@\s]+\.[^@\s]+$')` returned false, while the POSIX form `'^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$'` returned true; the same false result was reproduced for `first.last@domain.com`.
- `@TMS_DTRXI4`: `FND_LOOKUP_VALUES` columns `LANGUAGE`, `SOURCE_LANG`, `MEANING`, `DESCRIPTION`, `ENABLED_FLAG`, `START_DATE_ACTIVE`, `END_DATE_ACTIVE` are present. Some combined dictionary probes timed out; no write was attempted and hung SQLcl sessions were terminated.
- Historical Round 2 checks reused only as context: live staging customer/account/party pairing strongly supported the old swapped-ID defect; `v2.1` source now uses the correct pairing.

No live compile, package execution, or APEX runtime validation is claimed. Unverified EBS API behavioral assertions below are called out explicitly.

## 2. Overall `v2.1` Verdict

**HOLD — BLOCKERS REMAIN**

The two Round 2 blockers are genuinely fixed in source: `CUSTOMER` IDs are no longer swapped (`ebs/03:542-552`, `sql/26:1525-1526`), and `DBMS_FLASHBACK` is fully replaced by a local autonomous transaction. Static 120-column, IBY polymorphic, `ACCT_RELATE` overload, header lifecycle, and cache-link changes are also substantially correct.

However, one new Blocker and several High defects remain in the Excel round-trip and loader paths. The Blocker is deterministic silent loss of the `3_Site_Uses!AY` value on upload; the email validator, SITE_USE primary handling, stale-batch lineage, link resolution, and job-submission atomicity are High. These are everyday Wave 2E operations, so the release is not ready for the dress rehearsal until they are fixed.

A suspected additional Blocker — stale profile/relationship/payment rows surviving a same-scope re-extract — was **refuted by live FK inspection**: all three child tables have `ON DELETE CASCADE` to `xxcr_stg_customers`, and deleting customers during extract removes them. See the refuted-claims appendix.

## 3. Round 2 Closure Audit

Only accepted Round 2 items that remain partially closed or still broken are listed. The two Round 2 blockers and all other accepted items are closed in source; see Appendices B and C.

### N-04 — Exact-ID reconciliation could verify unrelated objects — **PARTIALLY CLOSED**

Parent lineage is substantially tightened (`sql/26:2468-2530`), but CONTACT and IBY still omit primary/priority comparison, and SITE_USE/PROF_AMT/SITE compare only a subset of staged attributes (see NM-08 and NM-09). The original "unrelated account/site/currency" mechanism is fixed for the checked keys, but "same parent, wrong managed value" can still verify.

### N-05 — Delta retry omitted unresolved work / incomplete closure — **PARTIALLY CLOSED**

Retryable lines are now `EBS_ERROR`, `MISSING_IN_EBS`, `VALUE_MISMATCH`; terminal-state gating and ancestor checks are present (`sql/26:1319-1379`, `:2084-2148`). Two closure mismatches remain: excluded related customers can be made mandatory (NM-04), and an excluded BILL_TO can make retry permanently impossible (NM-05).

### N-13 — `STG_VALIDATED` was never written / count sets disagreed — **PARTIALLY CLOSED**

`sql/26:2612-2617` now maps `VALIDATED → STG_VALIDATED`. But batch `recon_pending_cnt` includes `STG_LOADED` and `UNCONFIRMED_MATCH` (`sql/26:2673-2676`), while the Page 60 `PENDING` filter excludes them (`p00060:542-545`). `UNCONFIRMED_MATCH` is never assigned in `sql/26`, leaving a dead status. A non-zero pending count can therefore show no rows under the UI filter.

### N-14 — Reconciliation expected-value checks were incomplete/asymmetric — **STILL BROKEN**

`sql/26:2499-2530` still omits CONTACT primary flag, IBY priority/primary, PROF_AMT exchange-rate type and minimum amounts, most SITE_USE attributes, and account-site DFF/category attributes. These omissions allow `SKIPPED_EXISTS`/`VERIFIED_IN_EBS` when corrected values were not applied (NM-08, NM-09).

## 4. New `v2.1` Findings (Ranked)

### Blocker

**NB-01 — The 51st `3_Site_Uses` column (`AY`, Dunning Letters) is silently dropped on upload**

*Blocker rationale:* this is a deterministic, silent loss of an operator-approved value in the exact D-02/Excel workflow Wave 2E is intended to validate. It cannot be detected from the UI, and the affected field is a financial/dunning control. The fix is small but must land before rehearsal.

- **Exact refs:** workbook writer `sql/02_xxcr_packages.sql:10627`, `:10718`; parser projection `:11483-11487`, `:11562-11566`; varray bound/constructors `:11204`, `:11495-11506`, `:11578-11589`; target variable `:11873`.
- **Failure mechanism:** the generated workbook includes column 51 and writes `tgt_dunning_letters`, but `t_col_arr` is `varray(50)` and every parser projection/constructor stops at `col050`. The upload reads `get_cell(..., 'DUNNING_LETTERS_Y_N', ...)` from a map that never contains key 51, so it returns NULL; `resolve_cell` treats NULL as "leave unchanged", reports no parse error, and the user's Dunning Letters edit is silently discarded. This is a concrete round-trip data-loss defect, not a display issue.
- **Lean fix:** extend the projection, varray bounds, constructors, and header map through at least `col051` (and audit every sheet for columns beyond 50). Add a round-trip test that edits `AY` and asserts the staged value changes.

### High

**NH-01 — Contact email validator can reject valid addresses and block edits/exclusions**

- **Exact refs:** `sql/02_xxcr_packages.sql:1506-1507`, called from the contact upload path at `:12229-12239`.
- **Failure mechanism:** the pattern `^[^@\s]+@[^@\s]+\.[^@\s]+$` is embedded in a SQL string with backslash sequences. Oracle regular expressions do not treat `\s` inside a bracket expression as the intended portable whitespace class; ordinary valid addresses containing the character `s` can be rejected (the audit reproduced this against Oracle regex semantics). Because validation runs whenever the row changes, a user may be unable to save or even exclude a contact carrying such an address, leaving no remediation path through Excel.
- **Lean fix:** use `^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$`, and add a regression test with `sales@domain.com`, `first.last@domain.com`, and an address containing whitespace that must fail.

**NH-02 — Secondary-only SITE_USE can be created as TCA primary**

- **Exact refs:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:758-810`, `:1058-1080`.
- **Failure mechanism:** for a new `primary_flag='N'` site use with no existing primary, the failure branch requires `l_batch_primary>0`. A batch containing only secondary rows therefore passes, and the whole guard is IMPORT-only. If TCA auto-promotes the first active site use to primary, the staged `N` becomes EBS `Y`; reconciliation then reports `VALUE_MISMATCH`, and retry cannot repair it because the existing-row comparison at `:1016-1018` rejects the different primary flag. Both primary-existence queries also omit `hcasa.status='A'` at `:767-774` and `:784-790`, so a primary under an inactive account site incorrectly counts as usable.
- **Lean fix:** for every new non-primary site use, fail if no primary exists on an active account site unless a valid primary sibling will be created first; add `hcasa.status='A'` and run the projected check during VALIDATE as well as IMPORT.

**NH-03 — Full re-extract can destroy old batch usability without superseding DELTA_RETRY batches**

- **Exact refs:** `sql/26:1444-1449`, `:2289-2291`, `:2557-2559`; `ebs/03:367-371`.
- **Failure mechanism:** a new CUTOVER supersedes only prior `export_mode='CUTOVER'` rows. Its old DELTA_RETRY children remain `EXPORTED` or `RECONCILED_PARTIAL`, and download/reconciliation examine only the selected row's status. An operator can still download an old retry file from the prior snapshot/BSV after a newer CUTOVER, and the loader accepts the DELTA_RETRY header on PTRXI without checking ancestor currency. A forced **same-scope** full extract is worse: `prepare_and_start_extract_job` only supersedes batches when the link/OU changes (`sql/02:5347-5356`, `:5378-5393`), so it can replace staging and advance provenance while leaving the prior batch active.
- **Lean fix:** supersede all active CUTOVER and DELTA_RETRY batches for the project whenever a full extract replaces staging or a new CUTOVER is generated, or require a current non-superseded CUTOVER ancestor for download and reconciliation.

**NH-04 — `active_project_db_link` can resolve a different project and return TMS on cold start**

- **Exact refs:** `sql/02:662-676`; `sql/14_xxcr_sec_role_cap.sql:235-259`; LOV callers including `lov-ebs-order-types.apx:11-22`, `lov-ebs-tax-codes.apx:11-22`, `lov-ebs-receipt-methods.apx:11-22`.
- **Failure mechanism:** for a non-null `p_project_id`, the helper selects `db_link_name` directly with no authorization check, so any existing project's instance can be used; for a non-existent ID it returns `'TMS'` on `NO_DATA_FOUND`. When passed NULL, it calls `resolve_active_project(null,'N')`, which falls back to the user's lowest authorized project rather than the page's intended active project. Every link-scoped shared LOV can therefore display another project's instance rows. In a mixed TMS/ADG portfolio this can put TTRXI OUs/LOVs on a PTRXI project's Page 5 and stamp wrong-instance defaults.
- **Lean fix:** resolve and authorize the requested project ID, default a null ID to `to_number(v('P0_PROJECT_ID') default null on conversion error)` like `lov_exists` (`sql/02:1142`), return `NULL` when no authorized project exists, and remove the implicit `'TMS'` fallback.

**NH-05 — Re-extract/job-submit is not atomic across staging, scope, and scheduler**

- **Exact refs:** `sql/02:5395-5410`, `:5487-5508`; `p00001:1627-1634`.
- **Failure mechanism:** `prepare_and_start_extract_job` commits project scope/forced clears before `start_extract_job` creates and enables the scheduler job. If `create_job` or `enable` fails, the project remains cleared and old batches `SUPERSEDED`, with no extract running. The catch-up page separately updates filters without `begin_system_update` or a savepoint; a `start_catchup_job` failure can leave those filter changes committed. The new "atomic" API is therefore atomic only up to the scheduler submission.
- **Lean fix:** create/enable the job inside the same controlled transaction boundary or add a compensating rollback/restore. Wrap catch-up filter updates in the same system-update/savepoint pattern as `update_target_scope`.

### Medium

*Late-audit note:* several additional cutover findings (receipt-method fallback, CONTACT/PROF_AMT verification expansion, customer-account remapping, snapshot pinning, DB-link pinning, staging freshness) are **already addressed in the post-baseline working tree**. They were not counted as new frozen-baseline findings if the baseline already contained a partial fix; see Appendix D for the split. The findings below are those verified against the frozen `v2.1` baseline.

**NM-01 — `VAL-309` can block valid secondary `BILL_TO` site uses and is satisfiable by an unrelated amount**

- **Exact refs:** `sql/02_xxcr_packages.sql:9402-9425`.
- **Failure mechanism:** the rule triggers when **either** the site-use inline limit **or the parent customer's** inline limit is non-null (`su.tgt_*` or `c.tgt_*`), then checks for any included `PROF_AMT` row for that site use with any non-null limit. Parent customer limits are populated from the primary/highest-limit BILL_TO during extraction (`sql/02:3327-3330`), so a secondary BILL_TO with no limits of its own inherits the primary's requirement and is flagged. Conversely, an included amount row in a different currency or with wrong limits suppresses the error because the `NOT EXISTS` checks only non-nullness. The suggested remedy (add a Sheet 5 row) is update-only for existing IDs (`sql/02:12296-12381`), so a missing row cannot simply be created.
- **Lean fix:** base the rule on the site-use's own limits, match the profile row on the relevant currency and intended amounts, and provide a supported way to add a new target-currency row.

**NM-02 — Excluded rows are still validated as if included**

- **Exact refs:** `sql/02:1393-1458`, `:1471-1485`, `:1497-1508`, and the upload callers at `:12017`, `:12230`.
- **Failure mechanism:** after checking the Include flag, the row validators do not return early for `N`; they still enforce numeric formats, email syntax, LOVs and GL formats. Final `validate_project` rules generally ignore excluded rows. A row with retired/invalid setup can therefore be impossible to exclude through Excel even though exclusion is the intended remediation. The contact email defect (NH-01) makes this worse.
- **Lean fix:** after validating the Include flag itself, return NULL immediately for excluded rows, retaining only read-only/immutable-field checks.

**NM-03 — Metadata/cache TTL is bypassed by `sync_project_metadata`**

- **Exact refs:** `sql/02:1104-1116`, `:1574-1580`, `:1804`.
- **Failure mechanism:** `ensure_ebs_caches` refreshes caches older than one day, but `sync_project_metadata` calls it only when the cache is completely empty. Any stale row causes project creation, target-scope save and extraction metadata sync to use old OU/ledger/COA/currency data. Validation and workbook generation also read the cache directly.
- **Lean fix:** call `ensure_ebs_caches(l_link)` unconditionally from `sync_project_metadata` (it is a no-op when fresh) and once at validation/workbook entry points.

**NM-04 — DELTA_RETRY requires excluded related customers that export correctly omits**

- **Exact refs:** `sql/26:1234-1238`, `:1381-1385`, `:1497-1499`, `:2120-2130`.
- **Failure mechanism:** `c_related_customers` ignores `include_yn` and `action_code`; the closure adds an excluded related customer to the delta set, while export correctly emits only `include_yn='Y' AND action_code='EXTEND_OU'`. The completeness check then raises `-20604`, making retry impossible even though the loader only needs the related account already in EBS.
- **Lean fix:** filter the cursor and closure to exportable customers, or require a batch CUSTOMER row only when that related customer is exportable.

**NM-05 — DELTA_RETRY can be permanently blocked by an excluded BILL_TO**

- **Exact refs:** `sql/26:1388-1408`, `:2132-2146`, `:1659-1663`.
- **Failure mechanism:** closure only pulls in BILL_TO rows with `include_yn='Y'` and included parents, but the final completeness check searches all staging BILL_TO rows without those predicates and then requires a matching row in the retry export. An intentionally excluded target-existing BILL_TO therefore raises `-20604` after being correctly omitted.
- **Lean fix:** apply the same include/parent predicates to the `EXISTS` at `:2137-2139`, preferably via one shared exportable-site-use predicate.

**NM-06 — Deploy cleanup is fail-open and leaves validation/dup scans fresh**

- **Exact refs:** `sql/26:239-324`.
- **Failure mechanism:** remote cleanup exceptions (including link failures) are rolled back and printed, then execution continues. If no local rows were deleted, `xxcr_projects.updated_at` is untouched, so prior validation and duplicate scans remain apparently fresh and readiness can pass with stale legacy profile/IBY rows still exportable.
- **Lean fix:** re-raise on cleanup failure so the deployment stops and is rerun after the link is fixed, or persist a cleanup-pending marker that blocks CUTOVER until cleanup succeeds.

**NM-07 — Cleanup scope differs from extraction for IBY assignments**

- **Exact refs:** `sql/26:291-303`; extraction `sql/02:6292-6327`; export `sql/26:1999-2013`.
- **Failure mechanism:** cleanup omits the `piu.start_date/end_date` active predicate used by extraction, so an assignment that expired after extraction satisfies `NOT EXISTS` and remains exportable. It also skips rows with `user_updated_at is not null`, so a user-edited row that does not satisfy the D-05 contract is preserved; the local staging table cannot filter `payment_flow` at export.
- **Lean fix:** mirror extraction's active-date predicate and block/delete source-invalid IBY rows regardless of user-edit timestamp. If target-side edits must be kept, mark them `include_yn='N'` rather than exporting them.

**NM-08 — CONTACT and IBY reconciliation ignores primary/priority**

- **Exact refs:** `sql/26:2342-2343`, `:2512-2513`, `:2526-2529`; loader `ebs/03:1402-1417`, `:1785-1789`; expected values stored at `sql/26:1910-1921`, `:2064-2080`.
- **Failure mechanism:** CONTACT live verification selects no `primary_flag`, and IBY selects no `order_of_preference`; both compare only parent IDs. An existing role with primary `Y` can satisfy a staged `N`, and an existing IBY assignment can satisfy a staged different priority/primary. The loader returns `SKIPPED_EXISTS`, and reconciliation marks it `VERIFIED_IN_EBS`.
- **Lean fix:** select and compare `hcar.primary_flag`; select and compare IBY order of preference (add `expected_order_of_pref` to export lines if exact priority is required).

**NM-09 — Existing SITE_USE and PROF_AMT replays silently accept corrected ancillary values**

- **Exact refs:** `ebs/03:989-1051`, `:1173-1186`; `sql/26:2503-2511`.
- **Failure mechanism:** existing SITE_USE compares only primary, rec/rev CCID, payment term, BILL_TO link and conditionally credit hold. Existing PROF_AMT compares only the two limits. Corrected salesrep/order type/warehouse/tax/DFF/shipping values, or profile `exchange_rate_type`/`min_statement_amount`/`min_dunning_amount`, return `SKIPPED_EXISTS` and can still verify. Account-site replay also omits category/DFF attributes (`ebs/03:643-664` vs `:729-743`).
- **Lean fix:** compare every managed attribute in the existing-row branches and extend reconciliation to the same fields. Decide explicitly which attributes are loader-managed and enforce all of them symmetrically.

**NM-10 — IBY priority default is per instrument type but the API shifts assignments payer-wide**

- **Exact refs:** `ebs/03:1765-1783`, `:1796-1800`, `:1816-1827`, `:1925-1930`.
- **Failure mechanism:** `l_max_priority` is selected for the staged instrument type only, but `IBY_FNDCPT_SETUP_PUB.set_payer_instr_assignment` shifts existing FUNDS_CAPTURE assignments at or above the supplied priority for the payer without an instrument-type restriction. A new bank account defaulted to max-bank+1 can therefore resequence credit-card assignments and move ahead of another instrument type, contrary to the append-only intent. Ordering by `instrument_type` before `order_of_pref` can compound the shifts.
- **Live verification boundary:** the payer-wide shift behavior is an API assertion not executed in this read-only review; it must be proved with two instrument types on TTRXI before relying on the current default.
- **Lean fix:** calculate and validate priorities across all instrument types for the payer and allocate one payer-wide sequence; or, if IBY is proved to scope shifts by type, document that evidence and keep the current logic.

**NM-11 — Page 60 can silently re-target an older batch selection to the newest batch**

- **Exact refs:** `p00060:1219-1247`.
- **Failure mechanism:** any submit with a null or no-longer-owned `P60_BATCH_ID` selects `max(batch_id)` for the project. This makes Generate Delta Retry or Reconcile act on the newest batch rather than the operator's intended older batch, with no warning.
- **Lean fix:** auto-select the latest batch only on initial page navigation, not after a submit; preserve an explicitly posted valid batch and reject a stale/tampered one.

**NM-12 — Cleared target receipt-method names fall back to a prefixed display string**

- **Exact refs:** `sql/26:2126-2127`; extraction `sql/02:6330-6350`; loader lookup `ebs/03:1667-1686` (baseline).
- **Failure mechanism:** extraction stores `masked_account_or_method = 'Receipt Method: ' || arm.name` and the bare name in `tgt_receipt_method_name`. If a user clears `tgt_receipt_method_name`, export falls back to the prefixed display string, so the `.dat` contains `Receipt Method: <name>`. The loader looks up `ar_receipt_methods.name` exactly and fails. Reconciliation also compares the live bare name to the stored `receipt_method_name`, so it would report a mismatch.
- **Lean fix:** do not fall back to `masked_account_or_method`; store a dedicated bare source method name (or strip the display prefix) before export.

**NM-13 — Informational contact duplicates can block CUTOVER**

- **Exact refs:** `sql/26:895-899`, `:964-977`; `sql/02` contact INFO classification at `sql/02:9518-9540` (baseline).
- **Failure mechanism:** `read_readiness` counts every `xxcr_duplicates` row with `resolution_action='OPEN'` into `open_dup_cnt`, which must be zero for CUTOVER. Contact duplicates are emitted as `INFO` findings with the documented "no sign-off required" treatment, but the underlying duplicate rows remain `OPEN` and therefore block readiness. A low-risk informational duplicate set can produce a false CUTOVER blocker.
- **Lean fix:** filter `open_dup_cnt` consistently with the intended entity/severity policy (for example, exclude contact-only informational candidates), or provide a supported resolution path.

**NM-14 — `reconcile_batch` commits the caller's transaction**

- **Exact refs:** `sql/26:2539`, `:2701-2709`.
- **Failure mechanism:** the procedure begins with a savepoint but issues an unconditional `COMMIT` on success. In APEX this commits any pending work in the same session/transaction, while the exception path only rolls back to the savepoint and leaves other pending work untouched. This makes reconciliation's transaction boundary surprising and can commit unrelated caller state.
- **Lean fix:** declare reconciliation autonomous with its own commit/rollback, or remove the internal commit and make the caller responsible; do not mix models.

**NM-15 — DELTA_RETRY does not require the parent's snapshot revision, and standalone responsibilities refresh does not advance freshness**

- **Exact refs:** `sql/26:1303-1317`, `:1345-1375`, `:1494-1503`; `sql/02:6634-6719`.
- **Failure mechanism:** the parent is validated for environment/OU/BSV/status but not `snapshot_revision`. Parent lines store only staging IDs; the retry then rereads current staging. If staging changed after the parent export (even without a new CUTOVER), the retry can contain different account, address, GL, credit, or payment values from the parent it claims to retry. A related freshness hole exists in `refresh_contact_responsibilities`: it updates `tgt_responsibilities` under `begin_system_update` without updating any staging/project timestamp, so validation can remain nominally current while exported responsibilities change.
- **Lean fix:** require `l_parent.snapshot_revision = nvl(l_proj.snapshot_revision,1)` and matching source/target metadata, or construct retry rows from stored parent-line values. Make every standalone staging mutator bump `xxcr_projects.updated_at` and clear `last_validate_at`, or invoke `validate_project` afterward.

**NM-17 — Expired/future AR receipt-method assignments are invisible to loader idempotency**

- **Exact refs:** `ebs/03:1694-1717`; extraction filter `sql/02:6341-6350`.
- **Failure mechanism:** extraction stages only assignments active at extraction time (`sql/02:6350`), and the loader's existing-assignment query also filters to currently effective rows (`ebs/03:1701-1704`). An expired or future-dated assignment of the same receipt method is therefore treated as absent, and the loader calls `hz_payment_method_pub.create_payment_method` rather than explicitly resolving the existing row. This is inconsistent with the IBY path, which deliberately distinguishes active from inactive/future assignments.
- **Live verification boundary:** the exact `create_payment_method` behavior when a non-current duplicate exists (duplicate error, new row, or implicit update) is an EBS API behavior not executed in this read-only review; the defect is that the loader does not detect or deliberately handle the row before calling it. Prove this on TTRXI with an expired assignment.
- **Lean fix:** query all assignments for the customer/site-use/method first; return success only for an exactly reusable current row and explicitly reject or handle expired/future rows before calling the create API.

**NM-18 — `DELTA_RETRY` terminal-state gate rejects the normal VALIDATE output**

- **Exact refs:** `sql/26:1393-1399` (baseline); `sql/26:1393-1399` (current tree after late audit).
- **Failure mechanism:** a normal validate-only reconciliation leaves parent lines in `STG_VALIDATED`, but the DELTA_RETRY gate treats `STG_VALIDATED` as non-terminal and refuses retry generation until the batch is imported and reconciled again. This is a workflow contradiction, not data corruption, but it can make retry impossible at the point where the operator expects to retry. The current working tree still has the same gate.
- **Lean fix:** allow `STG_VALIDATED` when retryable error siblings exist, or require import/reconciliation with a distinct status and an explicit operator message.

**NM-19 — DELTA_RETRY ancestor walk omits source OU**

- **Exact refs:** `sql/26:1386-1412`.
- **Failure mechanism:** the direct parent is checked against the current `src_org_id`, but the `CONNECT BY` for the CUTOVER ancestor checks only project, environment, target OU and BSV. A retry chain can therefore reach a CUTOVER ancestor from another source OU, even though the parent itself matches the current source OU.
- **Lean fix:** add `and prior b.src_org_id = b.src_org_id` to the ancestor walk.

**NM-20 — Batch DB link is stored but not enforced during reconciliation**

- **Exact refs:** `sql/26:2296-2307`, `:2564-2579`.
- **Failure mechanism:** `xxcr_export_batches.db_link_name` is populated at export but never selected by `reconcile_batch`. Reconciliation uses the project's current link and checks only the environment code and remote `global_name`. If a project changes link to another link resolving to the same environment code, reconciliation can query a different physical DB link than the one used for export.
- **Lean fix:** select `b.db_link_name`, require it to equal the normalized current project link, and use that batch link for the HEADER and live queries.

**NM-21 — Reconciliation live queries omit `DRIVING_SITE`**

- **Exact refs:** `sql/26:2379-2460`, especially `:2456-2464`.
- **Failure mechanism:** the dynamically built remote lookup queries join multiple `apps.*@#LINK#` objects and correlated remote subqueries without a `DRIVING_SITE` hint. On the ADG path this can produce poor distributed plans or local row-by-row execution, making reconciliation slow or timing out on large batches.
- **Lean fix:** add a `DRIVING_SITE` hint naming the remote alias for each lookup type, consistent with the rest of the project.

**NM-22 — Profile-amount readiness count includes rows export excludes**

- **Exact refs:** `sql/26:839-850`, `:1768-1782`, and `:964-977`.
- **Failure mechanism:** `prof_amt_cnt` counts included profile amounts without checking `su.tgt_site_use_code='BILL_TO'`, while the export's `PROF_AMT` loop only emits BILL_TO rows. The "Included Export Scope" summary and batch counts can therefore overstate the number of rows actually exported. The separate non-BILL_TO blocker prevents CUTOVER, but the summary and counts remain misleading for DRY_RUN and reconciliation expectations.
- **Lean fix:** count only exportable BILL_TO rows in `prof_amt_cnt`, and keep the separate non-BILL_TO error count.

**NM-23 — Remote HEADER authentication does not reject extra HEADER rows**

- **Exact refs:** `sql/26:2582-2608`.
- **Failure mechanism:** the seq-0 HEADER check runs in a scalar `EXISTS`, but the detail query accepts any `seq_no>0` row with `record_type<>'HEADER'`. An extra HEADER at another sequence is therefore treated as a detail row. If it displaces a real row while the total count is preserved, the batch can be authenticated with the wrong detail set; the later identity checks only compare rows that are present, not the complete set of staging rows. The query also does not compare `src_org_id`, `project_id`, `snapshot_revision`, `export_mode`, or `target_bsv`.
- **Lean fix:** require exactly one seq-0 HEADER, reject any other `record_type='HEADER'`, require total rows = `total_rows + 1`, and compare every header attribute.

**NM-24 — Remote deploy cleanup has no per-project exception guard**

- **Exact refs:** `sql/26:203-329`, especially `:241-303` and `:325-329`.
- **Failure mechanism:** the cleanup executes remote `apps.*` statements with no savepoint or exception handler. Any `ORA-00942`, `ORA-02063`, or link failure propagates to the top-level `whenever sqlerror exit ... rollback` and aborts the whole deployment. This differs from the controlled "skip and continue" behavior originally intended for a missing link; the deployment stops rather than performing a local-only cleanup.
- **Lean fix:** gate remote cleanup behind explicit object/link capability checks, or restore a per-project savepoint plus a narrowly scoped remote-error handler; keep local cleanup transactional and make remote cleanup a separate skippable step.

**NM-25 — Readiness does not fully mirror loader payment validation**

- **Exact refs:** `sql/26:798-883`, `:964-977`; loader `ebs/03:461-507`, `:1688-1692`, `:1796-1800`.
- **Failure mechanism:** readiness counts payment rows but does not reproduce all loader-side rejections: contradictory `(primary_flag, order_of_pref)` on AR_RECEIPT_METHOD, fractional/duplicate IBY priorities, or AR_RECEIPT_METHOD parent-not-BILL_TO checks can pass readiness and then fail the EBS loader. The result is a false-ready CUTOVER that fails only at the EBS stage.
- **Lean fix:** add equivalent `read_readiness` counts or `validate_project` rules for these loader-enforced conditions.

### Low

**NL-01 — DELTA_RETRY parent lock is blocking**

`sql/26:1303-1307` uses a blocking `FOR UPDATE` on the parent batch, while reconciliation holds that lock across remote reads (`:2545-2648`). A retry can hang rather than return the intended `-20609` busy response. Use `FOR UPDATE NOWAIT`.

**NL-02 — `clean_field` concatenates multiline text**

`sql/26:410-426` removes tabs/CR/LF without substituting a space (`1 Main St` + LF + `Floor 2` → `1 Main StFloor 2`). Replace delimiters with one space to avoid silent address/contact corruption.

**NL-03 — DRY_RUN allows equal source/target OUs that the loader always rejects**

`sql/26:1281-1293` does not check `src_org_id <> tgt_org_id`; only CUTOVER readiness does. `ebs/03:378-380` rejects the generated header. Add the common check to all export modes.

**NL-04 — Cold-start default Create Project path can be unusable**

`p00001:715-724`, `:768-777`, `:1401-1427`, and `sql/02:1768` show that the required source-OU LOV is empty until the cache is refreshed, while refresh is keyed to `P1_DB_LINK_NAME`. A default new project can be blocked before create. Pre-refresh the default `TMS` cache on page initialization or allow explicit "Refresh selected instance" before entering the create form.

**NL-05 — Page 60 defaults to a possibly `SUPERSEDED` batch**

`p00060:1237-1247`, `:988-992` select `max(batch_id)` even if superseded, then download/reconcile rejects it. Filter the default and LOV to usable batches.

**NL-06 — About-page cache totals are not link-scoped**

Parent `p00090:75-84` counts all `xxcr_ebs_ou_cache` and `xxcr_ebs_ref_lovs` rows, whereas Page 1 counts per link (`p00001:1424-1425`). This is a reporting inconsistency; label them global totals or scope them to the active project's link.

## 5. Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`)

1. **Repeat full extract/force-reload row-fidelity test (regression for the refuted cascade concern).** Extract a small project, then force a same-link/same-OU full reload. Assert row counts in all seven staging tables return exactly to the new source snapshot, with zero stale `xxcr_stg_profile_amts`, `xxcr_stg_acct_relates`, or `xxcr_stg_payment_instr` rows from the prior run. This is a regression test for the cascade-based cleanup, not a claimed open defect. Also verify same-scope reload supersedes prior batches (NH-03).

2. **Workbook round-trip + loader state-machine test.** First prove NB-01: change `3_Site_Uses!AY` from N to Y, upload, and assert `tgt_dunning_letters` changed and no error was logged. Then upload contacts containing `sales@domain.com` and `first.last@domain.com` and assert they save/exclude normally (NH-01/NM-02). Export one row of every type; inspect `.dat` positions for CUSTOMER IDs and the ACCT_RELATE relationship ID; run `VALIDATE`/`IMPORT`, force one API error, and retry with `Retry=Y`. Include a secondary-only SITE_USE case to prove NH-02 cannot create an unintended TCA primary, and existing-row correction cases to expose NM-09.

3. **Retry lineage and reconciliation test.** Produce a parent CUTOVER, a failed child DELTA_RETRY, then a new CUTOVER. Assert old DELTA_RETRY batches cannot be downloaded or reconciled (NH-03), including after a same-scope forced extract. Exercise DELTA_RETRY with (a) an excluded related customer (NM-04), (b) an excluded target-existing BILL_TO (NM-05), and (c) a PARTIAL/no staging batch. Verify no erroneous -20604 is raised and that reconciliation counts match the Page 60 filter (N-13, NM-11).

4. **Multi-instance/provenance and cache-failure test.** Create TMS and ADG projects with overlapping org IDs and null/stale `P0_PROJECT_ID`; assert every shared LOV shows only the intended project's instance (NH-04/NL-04). Refresh caches for both links and verify ledger/COA/LOV separation. Simulate scheduler `create_job`/`enable` failure and verify scope/staging/batch state is not left half-committed (NH-05).

5. **APEX 26.2 runtime, authorization, and loader-locale test.** As all four roles, test Page 1/Page 5/Page 60 project switching, link-scoped LOVs, CUTOVER mode visibility, download redirect with SSP and two authorized projects, request scoping, and audit rows. Select an older batch before Delta Retry/Reconcile and confirm no silent `max(batch_id)` re-targeting (NM-11/NL-05). Finally run the exact SQL*Loader concurrent program in the real manager NLS environment and one non-US locale, recording bad/discard counts and commit behavior.

**Bottom line:** `v2.1` closes the two Round 2 blockers and most accepted findings, but the Excel round-trip still has one Blocker and one High that directly affect Wave 2E. Fix NB-01 and NH-01 before rehearsal; NH-02 through NH-05 and the retry-lineage High items should be fixed before any production-targeted CUTOVER.

---

## Appendix A — Refuted Candidate Findings and Verification Boundaries

These are not findings and must not be carried into remediation as defects.

1. **Refuted — same-scope full re-extract leaves profile/relationship/payment rows behind.** Source deletes customers during extract, and live `USER_CONSTRAINTS` confirms all three child tables have `ON DELETE CASCADE` foreign keys from `XXCR_STG_CUSTOMERS` (profile amounts and payment instruments also cascade from site uses). `XXCR_STG_ACCT_RELATES.RELATED_STG_CUST_ID` is `ON DELETE SET NULL`. Deleting the parent customers therefore removes those rows. Live counts at review time were 4,455 customers and zero orphan profile amounts. Keep Wave 2E test #1 as a regression test only.
2. **Refuted — 51st-column truncation can be dismissed because all sheets use ≤50 columns.** The workbook writer emits `AY1` and `AYn` for Dunning Letters (`sql/02:10627`, `:10718`), while the upload parser/varray stops at 50. The defect stands as NB-01.
3. **Refuted — `active_project_db_link` necessarily falls back to the lowest project even when a valid ID is passed.** For a non-null ID it reads that project directly; the problem is missing authorization, non-existent-ID fallback to `'TMS'`, and null-ID fallback to `resolve_active_project`. NH-04 is worded accordingly.
4. **Not re-raised — all withdrawn Round 2 claims.** No claim is made about silent NLS numeric corruption, primary-preflight filtering, account-level payment instruments, BIU-trigger freshness, BILL_TO-only IBY, Boolean `can_admin_project` in SQL, or direct DBMS_FLASHBACK access.
5. **Not asserted as proven runtime behavior:** TCA auto-promotion of the first site use to primary (NH-02) and payer-wide IBY priority resequencing (NM-10) are strongly indicated by the source/guard intent but were not executed. They are mandatory TTRXI tests. Also not executed: live package compilation, `sqlldr`, APEX import, or any EBS concurrent request.

## Appendix B — Closed Round 2 Items (Verified in Source)

- **B-01 — CUSTOMER IDs swapped:** `sql/26:1525-1526` exports account then party; `ebs/03:542-552` requires `cust_account_id=src_ebs_id_1` and `party_id=src_ebs_id_2`. Closed.
- **B-02 — DBMS_FLASHBACK unavailable:** no reference remains; local autonomous read-only/serializable snapshots replace it (`sql/26:982-1005`, `:1186`, `:1240`). Closed.
- **N-01 — Cache not link-keyed:** link columns/PK/indexes added (`sql/02:51-85`), link-scoped DML (`:850-859`, `:1085-1092`), link-filtered LOVs. Closed.
- **N-02 — Link/scope provenance:** extracted link/org stamped (`sql/02:2649-2650`, `:3493-3494`) and checked in readiness (`sql/26:804-809`); catch-up blocks mismatch (`sql/02:5560-5563`). Closed.
- **N-03 — ACCT_RELATE ID:** overload 2 with `X_CUST_ACCT_RELATE_ID` is called and stored (`ebs/03:1634-1644`); live `@ADG` signature confirmed. Closed.
- **N-06 — SUPERSEDED resurrection:** reconciliation rejects it (`sql/26:2557-2559`); download rejects it (`:2289-2291`). Closed. A separate stale-DELTA lineage issue remains as NH-03.
- **N-07 — Any detail authenticated a batch:** exactly one remote HEADER and exact detail count/identity are required (`sql/26:2582-2645`). Closed.
- **N-08 — Stale evidence:** all evidence fields are reset before refresh (`sql/26:2650-2671`). Closed.
- **N-09 — Download dropped project:** `p00060:1359-1366` passes `P0_PROJECT_ID,P60_BATCH_ID`; ownership checked at `:1219-1249`. Closed.
- **N-10 — Unconditional link assertion:** now conditional on `tgt_coa_id` (`sql/02:8736-8739`). Closed.
- **N-11 — Unrelated action requests:** process restricted to four requests (`p00060:1404-1407`). Closed.
- **N-12 — Inactive/ambiguous profile:** `hcp.status='A'` plus ambiguity/inactive handling (`ebs/03:256-280`). Closed.
- **N-15 — Scope/link freshness:** provenance and timestamp invalidation are present (`sql/26:804-809`, `sql/02:707-714`). Closed.
- **N-16 — Remote environment check:** both instance code and remote GLOBAL_NAME are checked (`sql/26:2568-2579`). Closed.
- **N-17 — Constraint upgrade idempotency:** validate-before-drop helper at `sql/26:2729-2773`. Closed in source; live upgrade rerun remains a test.
- **N-18 — Cleanup scope/transaction:** per-project loop and explicit commit at `sql/26:203-329`. Closed; fail-open remote skip remains as NM-06.
- **N-19 — Unknown filter:** unknown values map to ALL (`p00060:542`). Closed.
- **N-20 — Page 10 locked columns:** `queryOnly` retained. No holdable defect re-opened.
- **N-21 — create_project link/OU validation:** link/cache validation present (`sql/02:1770`, `:1804`). Closed; cold-start UX remains as NL-04.
- **N-22 — Loader NLS:** explicit `TO_NUMBER(... NLS_NUMERIC_CHARACTERS='.,')` on all six fields (`ebs/02:101-105,116,137`). Closed; concurrent-manager NLS remains a test.
- **N-23 — Stale export mode:** reset on switch/ineligible context (`p00060:1205-1217`). Closed.

## Appendix C — Verified Clean Areas

- Exact 120-column header, positional line builder, staging-table columns 1–120, and control-file order match.
- `CUSTOMER` ID order and environment/batch-UUID/export-mode/header lifecycle gates in `ebs/03`.
- Six-argument `create_cust_acct_relate` usage and live overload-2 signature with `X_CUST_ACCT_RELATE_ID`.
- Link-keyed OU/LOV cache DML, `instrument_type` dedup, D-05 polymorphic IBY filters in extraction, and D-06 active detail-posting CCID predicates.
- Autonomous export snapshot is local-only; there is no multi-link SCN claim. `read_project_snapshot`/`generate_export_batch` commit placement is structurally correct.
- Reconciliation HEADER authentication, exact detail count/identity checks, full evidence reset, and `SUPERSEDED` rejection.
- Download redirect item passing and four-request action-process scoping in Page 60.
- Warning acknowledgement no longer stamps `last_validate_at`.

## Appendix D — Late Core-Audit Adjudication (Post-Baseline Working Tree)

A late subagent returned additional claims. Because the working tree had changed after baseline hashing (see the caveat in Section 1), each claim was re-opened against source before any acceptance. The following are **accepted as candidates for the next review**, not silently added to the frozen `v2.1` finding count:

1. **Accepted in principle — target-COA gate must remain fail-closed.** Baseline `validate_project` skips VAL-306 when `tgt_coa_id is null`, but it separately raises a `VAL-300` ERROR when `tgt_org_id` is set and `tgt_coa_id` is null (`sql/02` baseline around lines 9077-9093, current 9084-9092). Therefore `tgt_coa_id is null` does not by itself bypass all validation. The remaining valid point is that cutover readiness/export in `sql/26` should independently require a current target COA rather than relying only on validation errors. Verify and, if needed, fix in the next release.
2. **Accepted in principle — catch-up provenance should be non-null and advanced only on success.** Baseline catch-up uses `nvl(extracted_*, current_*)` and does not update `extracted_db_link_name`/`extracted_src_org_id` in `catchup_project_data`. This is a real hardening candidate; re-check it against the frozen tree before assigning severity.
3. **Accepted in principle — cache migration/refresh should be failure-atomic.** `ensure_ref_lov_index` drops before recreating (baseline `sql/02:29-49`) and `ensure_ebs_caches` retries on `dup_val_on_index` (`:1095-1132`), while `sql/02` lacks the `whenever sqlerror` guard used by `sql/26`. Valid deployment-hardening candidate.
4. **Accepted in principle — validation freshness uses a shared `updated_at`.** Baseline `refresh_val_rollup` sets `last_validate_at` and `updated_at` to the same timestamp when stamping; subsequent non-data project updates can make a fresh validation appear stale or a scope change appear current. Valid freshness-design candidate.
5. **Accepted in principle — VAL-310 should join included ancestors.** Baseline `sql/02:9427-9444` counts duplicate currencies without joining site-use/customer inclusion, so excluded rows can raise errors. Valid candidate.
6. **Accepted in principle — mixed SQL/local GTT in VAL-306 deserves live plan/compile validation.** The baseline references local `xxcr_gl_val_work` inside a `DRIVING_SITE` statement. I attempted to reproduce the claimed `ORA-00942` read-only on `APEXQ_AWS` against `@ADG` with local `xxcr_gl_val_work` and `xxcr_projects`; the exact correlated shape **did not error** and returned row counts. Therefore the claimed unconditional remote failure is **not accepted as a Blocker** on the evidence available. It remains a mandatory Wave 2E `validate_project` test with a target COA.
7. **Rejected — `VAL-309`/`VAL-311` complete dismissal.** Baseline VAL-309 does include both site-use and parent-customer limits as described in NM-01; its actual false-positive mechanism is documented there. No new finding is substituted without source proof.
8. **Rejected — tax-code `org_id` is the ZX OU party ID.** Read-only `@ADG` checks returned 48 `ZX_PARTY_TAX_PROFILE` OU rows, 48 joins to `HR_OPERATING_UNITS.ORGANIZATION_ID`, and only 1 join to `HZ_PARTIES.PARTY_ID` for the same rows. The cache's `org_id = ptp.party_id` therefore matches the effective `organization_id` in the tested data; do not change it without instance-specific evidence.

None of these late items changes the frozen-baseline verdict: **HOLD — BLOCKERS REMAIN**.
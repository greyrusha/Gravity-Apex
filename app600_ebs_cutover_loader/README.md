# App 600 Phase 2 (`v2.8`) — EBS R12.2 Customer OU Rollout Cutover Loader & Reconciliation

Self-contained Phase 1 overlay + Phase 2 cutover loader kit for **Oracle APEX 26.2 App 600 (`CUST-ROLLOUT`)** and **Oracle EBS R12.2 (19c)** using a single **120-column UTF-8 Tab-Delimited (`X'09'`, LF-only) `.dat`** wire contract (zero JSON, zero EBS write credentials in APEX).

---

## 1. Owner-Locked Design Scope (`D-01` – `D-06`, Updated 2026-12-17)

- **`D-01` (`EXTEND_OU` Only — `NEW_ACCT` Out of Scope):** Existing active EBS customer accounts only. `create_cust_account` / `is_new_account` are removed; Pass 1 (`CUSTOMER`) is a read-only verification & ID-binding pass against existing active `HZ_CUST_ACCOUNTS` + `HZ_PARTIES` (`src_ebs_id_1 = cust_account_id`, `src_ebs_id_2 = party_id`). Account-level `PROF_AMT`, `CONTACT`, and `PAYMENT_INSTR` rows are excluded, and shared-account / `REUSE_PERSON` attributes are immutable (`VAL-311`).
- **`D-02` (`5_Multi_Curr_Credit` Sole Credit-Limit Source & Excel-Only Edits):** All user edits occur in the downloaded Excel workbook (APEX grids are read-only with Cell Selection + Copy, except warning `ACK_YN` on Page `50`); Excel sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the only editable credit-limit sheet and sole EBS credit-limit source. Inline credit-limit columns on `1_Customers` / `3_Site_Uses` (and Page 10) are read-only; Phase 1 extract/catch-up and `ebs/03` filter `HZ_CUSTOMER_PROFILES.STATUS = 'A'` and reject duplicate currencies per site use (`VAL-310`).
- **`D-03` (Flexible End-to-End EBS Instance LOV):** Each App 600 project selects its EBS instance (`TTRXI` -> `@TMS` default weekly refresh, `DTRXI4` -> `@TMS_DTRXI4` monthly refresh, `PTRXI` -> `@ADG` Production read-only) via `XXCR_PROJECTS.DB_LINK_NAME`. `XXCR_EBS_OU_CACHE` and `XXCR_EBS_REF_LOVS` are keyed by `DB_LINK_NAME`, and `XXCR_PROJECTS` tracks `EXTRACTED_DB_LINK_NAME` / `EXTRACTED_SRC_ORG_ID` so multi-instance projects never cross-contaminate caches or staging. `CUTOVER` is restricted to `PTRXI` + `ROLLOUT_ADMIN`; `DRY_RUN` imports are blocked on `PTRXI`.
- **`D-04` (Lean Internal-Tool Controls):** Page 60 Download and Reconciliation require `@can-edit-or-approve` with `XXCR_ACCESS_AUDIT` download logging. `XXCR_EXPORT_BATCHES.PROJECT_ID` retains `ON DELETE CASCADE`; EBS cutover gating uses the single-table `HEADER` (`GLOBAL_NAME` + `VALIDATED` + `batch_uuid`) + FND incompatibilities.
- **`D-05` (`IBY_INSTRUMENT` Site-Use Scope + Polymorphic `FUNDS_CAPTURE` Filter):** `IBY_INSTRUMENT` supports `SHIP_TO` and any active Target-OU `SITE_USE` parent in `ebs/03`; the `BILL_TO`-only restriction applies strictly to `PROF_AMT` and `AR_RECEIPT_METHOD`. Extraction (`sql/02`), deploy-time cleanup (`sql/26`), and live reconciliation (`sql/26`) strictly filter polymorphic IBY joins to `payment_flow = 'FUNDS_CAPTURE'`, `payment_function = 'CUSTOMER_PAYMENT'`, `org_type = 'OPERATING_UNIT'`, and `acct_site_use_id is not null`.
- **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`ENABLED_FLAG = 'Y'`, `DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, `SUMMARY_FLAG = 'N'`, active dates, matching non-blank `target_bsv`) before `CUTOVER`. Missing or non-postable CCIDs are `ERROR` in `validate_project` even when COA Dynamic Insertion is `'Y'`.

---

## 2. Folder Layout (`35` Technical Deliverables + Docs)

*(Breakdown: `6` EBS kit files + `2` App 600 SQL scripts + `27` APEX 26.2 `.apx` overlay files. Legacy `v2.0` bootstrap files `sql/build_phase1_packages.py` and `sql/phase1_packages.patch` remain for historical reference only and are superseded by `sql/02_xxcr_packages.sql`.)*

```text
app600_ebs_cutover_loader/
├── README.md                                                     (This file)
├── App_600_Phase2_EBS_Cutover_Summary.md                         (Plain-language architecture & file-by-file reference)
├── Consolidated_4_Model_Review_and_Action_Plan_2026-12-16.md     (Rounds 1–3 review synthesis, D-01–D-06 & v2.2 closure)
├── Model_Review_Brief_v2.1_2026-12-16.md                         (Superseded Round 3 review brief)
├── Model_Review_Brief_v2.2_2026-12-16.md                         (Superseded Round 4 review brief — pointer to v2.3)
├── Model_Review_Brief_v2.3_2026-12-17.md                         (Current Round 5 external agent review brief & v2.3 manifest)
├── ebs/                                                          (Oracle EBS R12.2 Loader Kit — deploy to TTRXI / DTRXI4 / PTRXI)
│   ├── 00_apps_seed_hz_created_by_module.sql                     (Idempotent APPS seed via FND_LOOKUP_VALUES_PKG.INSERT_ROW/UPDATE_ROW)
│   ├── 01_bolinf_xxcr_ebs_cust_load_stg.sql                      (BOLINF.XXCR_EBS_CUST_LOAD_STG 127-col table, 'VALIDATING' CK1, indexes & grants)
│   ├── 02_xxcr_ebs_cust_load.ctl                                 ($XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl 120-col LF UTF-8 NLS-safe loader)
│   ├── 03_apps_xxcr_ebs_cust_load_pkg.sql                        (Create-only, EXTEND_OU-only importer with NEW_ADDRESS email lookup checks and same-party copy)
│   ├── 04_xbol_fnd_conc_prog_reg.sql                             (Idempotent XBOL FND_PROGRAM registration + incompatibilities)
│   └── README_EBS_CUTOVER_DEPLOY.md                              (EBS deployment & operator cutover runbook)
├── sql/                                                          (App 600 Database Layer — deploy to GL_ACCOUNTS on APEXQ_AWS)
│   ├── 02_xxcr_packages.sql                                      (Phase 1 overlay with Round 6 scope, validation, duplicate handling, and workbook safeguards)
│   └── 26_xxcr_phase2_cutover_recon.sql                          (Phase 2 cutover package with PTRXI retry download readiness and project-first reconciliation locking)
└── apexlang/                                                     (App 600 APEX 26.2 UI delta files — 27 files overlaid onto cust-rollout)
    └── cust-rollout/
        ├── pages/                                                (9 pages)
        │   ├── p00000-global-page.apx                            (v2.6 global smart progress modal, fetch() xlsx downloader, 4s live bg poller, [EBS_INSTANCE] switcher)
        │   ├── p00001-home.apx                                   (v2.7 prefix/wildcard Product Line filter, POLL_BG_STATUS, instance column & link-matched BU refresh)
        │   ├── p00005-bulk-remap-defaults.apx                    (v2.7 TMS BILL_TO/SHIP_TO labels & Clear Legacy Non-TMS Fields switch, link-filtered Target OU LOV)
        │   ├── p00010-customers-sites.apx                        (Address grid includes TX-EXL-STMT alongside invoice and statement emails)
        │   ├── p00040-find-duplicates.apx                        (AI review checks for active duplicate scans and Excel imports)
        │   ├── p00050-validation-phase.apx                       (Validation grid saves refresh rollups; VAL-313 confirmation explains how to re-include rows)
        │   ├── p00060-ebs-cutover-recon.apx                      (Page 60: v2.4 non-mutating download, explicit batch preservation, Target-OU gate)
        │   ├── p00080-security-admin.apx                         (Page 80: Users, Roles & Activity Log; Cell Selection + Copy)
        │   └── p00090-about.apx                                  (Help and Guide updated for v2.8)
        └── shared-components/
            ├── lists/
            │   └── navigation-menu.apx                           (Adds 6. EBS Cutover & Reconcile; shifts Users & Permissions to 7.)
            └── lovs/
                └── lov-ebs-*.apx (17 files)                      (Link-filtered EBS reference LOVs; cross-OU warehouses unlocked)
```

---

## 3. Architecture & Safety Guarantees (`v2.8`)

- **1-File 120-Column UTF-8 Tab-Delimited (`.dat`, LF-only) Contract:** Row 1 = column headers (`SKIP=1`), Row 2 = `HEADER` (`seq_no = 0`, `target_org_id`, target EBS instance in `action_mode`, 32-hex `batch_uuid` in `record_ref_code`, `DRY_RUN`/`CUTOVER`/`DELTA_RETRY` in `export_mode`, expected row count in `src_ebs_id_1`), Rows 3..N = hierarchical records (`CUSTOMER` -> `SITE` -> `SITE_USE` [`BILL_TO` + `primary='Y'` first] -> `PROF_AMT` -> `CONTACT` -> `ACCT_RELATE` -> `PAYMENT_INSTR` [`order_of_pref asc nulls last`]). All 6 `DECIMAL EXTERNAL` fields use explicit locale-independent `TO_NUMBER(..., 'NLS_NUMERIC_CHARACTERS=''.,''')` expressions. `ebs/02_xxcr_ebs_cust_load.ctl` is byte-unchanged from `v2.1`.
- **Strict Create-Only & `EXTEND_OU`-Only in Target OU (`ebs/03`):** `APPS.XXCR_EBS_CUST_LOAD_PKG` never calls `create_cust_account` or TCA `update_*` APIs and never mutates Source OU or shared account-level records. `v2.4` hardens `same_text`/`same_num` to strict 2-valued `NULL` semantics, verifies `bill_to_site_use_id` equivalence on existing non-`BILL_TO` site uses in both `VALIDATE` and `IMPORT`, checks active `HZ_PARTIES` + `hr.subject_id` on `REUSE_PERSON` contacts, checks `raw_phone_number` alongside `phone_number` on `NEW_PERSON` contacts, re-checks live active `CUSTOMER`/`SITE`/`SITE_USE` parents during `IMPORT`, and resets stranded `HEADER = 'VALIDATING'` rows to `'ERROR'` inside `main` `WHEN OTHERS` while holding the batch lock.
- **Safety Gates Inside EBS:** Verifies `GLOBAL_NAME = HEADER.action_mode`, 32-hex `batch_uuid`, `CUTOVER` restricted to `PTRXI`, `DRY_RUN` `IMPORT` blocked on `PTRXI`, `HEADER.load_status = 'VALIDATED'` required for `IMPORT` (`VALIDATE` commits `HEADER = 'VALIDATING'` — permitted by `XXCR_EBS_CUST_STG_CK1` — before passes run; failed `VALIDATE` sets `HEADER = 'ERROR'`; `IMPORT Retry=Y` resumes both `ERROR` and stranded `VALIDATED` rows), `HZ_CREATED_BY_MODULES = 'XXCR_ROLLOUT'`, Target-COA `GL_BALANCING = target_bsv` + `DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, batch-wide primary-flag (`SITE_USE`, `CONTACT`, `AR_RECEIPT_METHOD`), duplicate-`PROF_AMT`-currency, and `IBY_INSTRUMENT` positive-integer/unique/earlier-rank `order_of_pref` preflight checks, full managed attribute/DFF equivalence on `SKIPPED_EXISTS`, and per-row `FOR UPDATE NOWAIT` inside `DBMS_LOCK` + FND incompatibilities.
- **Round 5 (`v2.4`) Converged Hardening Across `sql/02`, `sql/26` & APEX Pages:**
  - **Re-Validation Lineage Awareness & `250`-ID Chunks (`B1`/`H-01`, `H1`, `L-03`, `M-01`):** `VAL-313` and `VAL-314` share `250`-ID remote chunks and load reconciled `CUTOVER` `VERIFIED` lineage via dynamic SQL (preserving fresh-install ordering with zero compile-time coupling to `sql/26`). `313-A`/`313-B` resolve `coalesce(tgt_reuse_party_site_id, src_party_site_id)`, `313-B`/`313-C`/`313-D` exempt only verified matching Target-OU objects owned by this project, `314-B`/`314-C` exempt only verified active Target-OU lineage, and `VAL-203` enforces Target-OU-aware `ERROR` checks across all non-`BILL_TO` site uses when a distinct Target OU is set.
  - **Sheet 5 Authoritative Credit Mirror & Overflow-Safe Summaries (`B2`, `M1`):** `sync_deltas` mirrors the preferred included `5_Multi_Curr_Credit` row back onto read-only `BILL_TO` inline credit columns (or `NULL` limits when all Sheet 5 rows are excluded) and bounds `multi_curr_summary` via `LISTAGG(... ON OVERFLOW TRUNCATE '...' WITHOUT COUNT)`. `VAL-309` and `sql/26`'s `unsynced_limit_cnt` align strictly on unextracted `STEP D` gaps.
  - **Active Contact/Person Parity & Pre-Cutover Guards (`H2`, `L-02`, `M5`, `H10`):** `extract_project_data`, `catchup_project_data`, `enrich_project_api_data`, `VAL-314` `314-D`, `ebs/03`, and `sql/26` recon all enforce active organization/person parties, active `ROLE_TYPE = 'CONTACT'` roles, and `hr.subject_id` matching. `VAL-304` + row validators enforce `SITE_USE` `tax_reference <= 50` bytes, required `tgt_receipt_method_name` on `AR_RECEIPT_METHOD` (removing the `'Receipt Method: '` fallback), and read-only rank-derived `Primary Flag` on `IBY_INSTRUMENT`.
  - **Hardened Excel & Duplicate Uploads (`H6`, `H7`, `H8`, `H9`, `L-01`, `M2`, `M3`):** Both uploaders strictly require `.xlsx` (`-20544`), reject duplicate row IDs and printed row-identity mismatches on Tabs `5–7` and Duplicate Review workbooks, reject `ACTION_CODE = 'SKIP'` on included Tab 1 rows, automatically reopen `'EXCLUDE_DUPLICATE'` rows when re-included via Master Data Excel, preserve `AUTO_CASCADE` / `AUTO_EXCLUDED_SITE_USE` metadata across `STEP D/E/F`, and skip redundant `find_duplicates` scans when only non-duplicate-relevant fields changed.
  - **Cutover Gate, Non-Mutating Downloads & `100`-ID Recon (`H3`/`H-02`, `H4`, `H5`, `M4`, `M-01`, `M-02`, `M-03`):** `acknowledge_warning` locks the project row before updating; `sql/26` gates legacy cleanup with an idempotent `v22_cleanup_done_yn` column (zero `WHEN OTHERS` swallowing), returns `BLOCKED` summary verdict when Target-OU probing fails, runs live `read_readiness` on unreconciled `CUTOVER` downloads, reports stranded `HEADER = 'VALIDATING'` clearly via `ORA-20626`, and chunks remote reconciliation at `100` IDs using `DBMS_SQL` + `SITE_USE` `LEFT JOIN`s. Pages `10` & `40` fail closed on download project resolution, Page `60` `PREPARE_DOWNLOAD_DAT` never regenerates batches and preserves explicit non-`SUPERSEDED` batch selection, and Page `90` About is updated to `v2.5`.
  - **`v2.5` `VAL-313` Mass Exclusion & Excel `Val Rules` Support:** Added `xxcr_rollout_pkg.exclude_target_ou_existing` and a confirmation-gated **`Exclude Pre-Existing Target-OU Records (VAL-313)`** button (`EXCLUDE_VAL313`, `@can-edit-data`) on Page `50` that excludes `VAL-313` `ERROR` rows for `TARGET_OU_SITE_USE` / `TARGET_OU_SITE` (never `TGT_PRIMARY_FLAG` or `WARNING`), cascades downward to child credit/payment/contact/relationship rows, prunes touched parent `SITE`s and `CUSTOMER`s with zero remaining included records (`excluded_reason = 'MANUAL'`), advances `snapshot_revision`, refreshes duplicate/validation state, and logs `VAL313_MASS_EXCLUDED`. Added trailing read-only **`Val Rules`** columns across all 7 tabs of `generate_connected_xlsx`, plus `STG_ROW_ID` and CSV/Excel/HTML download on Page `50`.
  - **`v2.6` Long-Running Process UX & Dynamic Background Excel Uploads (Option B):**
    - **Global Smart "Working..." Modal Overlay (`p00000-global-page.apx`):** Action-aware modal card across Pages `1, 5, 10, 40, 50, 60, 90` with animated progress bar, live `MM:SS` elapsed timer, double-click prevention, `pageshow` reset, and `fetch()` Blob `.xlsx` downloads (`window.xxcrDownloadFile`) on Pages `10`, `40`, and `90` that auto-dismiss when the file downloads or surface server errors cleanly.
    - **Live `4s` Auto-Polling Progress Banner (`p00001`, `p00010`, `p00040`):** Dedicated deadlock-free `XXCR_BG_PROGRESS` table (autonomous updates with zero `V$SESSION` privilege dependency) + read-only `POLL_BG_STATUS` (`point: ajaxCallback`) JSON endpoints update a pulsing top progress banner & live status items every 4 seconds while any background job runs (`EXTRACT`, `CATCHUP`, `DUP_SCAN`, `AI_REVIEW`, `XLS_IMPORT`, `DUP_IMPORT`), stop completely when idle, and auto-reload cleanly when finished.
    - **Dynamic `> 1,000`-Customer Background Excel Uploads (`Page 10` & `Page 40`):** `start_or_run_excel_upload` and `start_or_run_dup_upload` validate `.xlsx` format and `0_*_Summary!B1:B2` project/snapshot guards synchronously upfront (`< 0.5s`), execute synchronously for projects `<= 1,000` customers, or persist the BLOB (`status = 'PARSED'`, preserving `XXCR_DUP_IMP_STAT_CK`) and launch `DBMS_SCHEDULER` jobs (`XXCR_XLSIMP_<id>` / `XXCR_DUPIMP_<id>`) for projects `> 1,000` customers, with `assert_no_running_xls_import_job` guarding concurrent mutations, downloads, and Page `60` cutover exports.
  - **`v2.7` Customer Feedback, TMS Scoping, Two-Pass Contact Dedup & OpenXML Enhancements (`FIX-01`–`FIX-05`, `ENH-01`–`ENH-08`):**
    - **Functional-Currency Open AR & Prefix/Wildcard Product Line Filter (`FIX-01`, `FIX-02`):** Replaced raw `amount_due_remaining` with functional ledger currency `acctd_amount_due_remaining` and dynamic `Open AR (<CURR>)` labels across APEX Page `10` and Excel Tabs 1–3. Added `normalize_product_line_filter` (`4` / `4%` / `4*` -> `^4.*$`, `4010` -> `^4010$`, `4%, 5%` -> `^(4.*|5.*)$`, full Oracle regex passthrough) and replaced hardcoded `^[2-9]` checks so `Product Scope` (`AERIALS_ONLY` vs. `SHARED`) evaluates dynamically against the project filter.
    - **TMS `BILL_TO`/`SHIP_TO` Bulk Scoping (`FIX-03`, `D-01`):** Enforced TMS site-use ownership in `apply_mapping_rules` and `bulk_manipulate_data` (`BILL_TO`-only: Payment Terms, Order Type, Price List, Tax Code; `SHIP_TO`-only: Warehouse) plus an opt-in `Clear Legacy Non-TMS Fields` switch (`p_clean_non_tms_yn`) on Page `5`.
    - **Two-Pass Contact Deduplication & Non-Blocking `VAL-404` Cutover Gate (`FIX-04`, `FIX-05`, `D-04`):** Split Contact deduplication into Pass 4A (true same-person clones with name/phone/responsibility safety checks -> `SAME_PERSON_EMAIL_CLONE` / `SAME_CONTACT_ON_SITE`, `EXCLUDE_DUPLICATE`) and Pass 4B (distinct people sharing a branch/AP email over Pass 4A survivors -> `SHARED_EMAIL_DIFF_PERSON`, `KEEP_BOTH_OVERRIDE`), and scoped `XXCR_CUTOVER_PKG` blocking `open_dup_cnt` to `CUSTOMER`/`ADDRESS_SITE`/`SITE_USE` while reporting `info contact dups` separately.
    - **Terex Party-Site Delivery Emails & `NEW_ADDRESS` EBS Auto-Copy (`ENH-08`, `D-03`):** Added `src_invoice_email`, `src_statement_email`, and `src_excel_stmt_email` (`TX-CUS-INV`, `TX-CUS-STM`, `TX-EXL-STMT` from `HZ_CONTACT_POINTS` on `HZ_PARTY_SITES`) via `refresh_site_delivery_emails` as read-only columns in APEX (`Page 10`) and Excel (`2_Addresses_Sites` + linked formulas on `3_Site_Uses_GL` & `4_Contacts`), and added `copy_party_site_emails` (`HZ_CONTACT_POINT_V2PUB.CREATE_EMAIL_CONTACT_POINT`) in `ebs/03` when `NEW_ADDRESS` creates a new `HZ_PARTY_SITE`.
    - **10-Tab Workbook 2, Enriched Workbook 1 & Page `50` Filter Bar (`ENH-01`–`ENH-07`):** Expanded Workbook 2 to 10 tabs (adding read-only 29-rule `8_Validation_Rules` on `sheet9.xml`, moving hidden `9_EBS_LOVs` to `sheet10.xml`), added rolled-up `CHILD(...)` `Val Rules` on Tabs 1 & 2, exposed `Credit Check (Y/N)` / `Credit Hold` + `Site Tax Registration` + `Product Scope`, added `Party_Name` + Contact ref/responsibilities on Workbook 1, and added the `Severity View` / `Rule Code (VAL-*)` / `Quick Find` filter bar + `Customer Name` on Page `50`.

### Round 6 hardening (`v2.8`)

- The Product Line filter accepts `.*` and normalizes wildcard forms in lists. Catch-up refreshes scope on staged rows and preserves the Terex intercompany suffix. Unreconciled `PTRXI DELTA_RETRY` downloads recheck cutover readiness, and reconciliation locks the project before the batch.
- `NEW_ADDRESS` validates delivery-email purpose and format in date-effective `AR_LOOKUPS` before creating the site. It copies deduplicated active `TX-*` emails from the active source site on the same party. Page 10 displays `TX-EXL-STMT` in the Addresses grid.
- `VAL-401` uses a length-framed digest of all 10 address fields and a byte-bounded preview. Workbook 2 guards credit-flag changes outside `BILL_TO` and expands `8_Validation_Rules` to 31 rules, including `VAL-310` and `VAL-311`.
- Page 0 retries initial polling failures, uses the page URL after background work completes on `wwv_flow.accept`, and starts its progress modal once submit proceeds. Page 40 checks for running duplicate scans and Excel imports before starting AI review. Page 50 refreshes validation rollups in the grid save transaction and explains how to re-include a customer excluded under `VAL-313`.

---

## 4. Historical verification and deployment (`v2.7` — 2026-12-18)

The deployment results and checksums below describe the `v2.7` baseline. Round 6 (`v2.8`) is a source update.

- **Part A (`APEXQ_AWS` — `GL_ACCOUNTS`, PDB `QTRXAPX`, Oracle `23.26.3.0.0` + APEX `26.2` App `600`): DEPLOYED & VERIFIED.**
  - Compiled `sql/02_xxcr_packages.sql` and `sql/26_xxcr_phase2_cutover_recon.sql` (`0` `USER_ERRORS`, `0` invalid `XXCR%` objects, `SRC_INVOICE_EMAIL` / `SRC_STATEMENT_EMAIL` / `SRC_EXCEL_STMT_EMAIL` `VARCHAR2(1000)` live on `XXCR_STG_SITES`).
  - Validated (`apex validate`: `Validation successful.`, `0` errors, `0` warnings) and deployed App `600` (`CUST-ROLLOUT`) into workspace `GL_ACCOUNTS` via `SQLcl 26.3.0.0` `apex import -input` (`Import successful.`).
  - Live E2E & In-Database OpenXML (`APEX_ZIP` + `XMLTYPE`) Verification Passed:
    - `normalize_product_line_filter` unit tests: **`7/7 PASS`** (`4`, `4%`, `4*`, `4%, 5%`, `4010`, `^1[0-9]{3}$`, `NULL`).
    - Live `TX-CUS-*` email extraction: Project `1` (`8,050` sites: `2,228` invoice, `2,207` statement, `8` Excel stmt); Project `81` (`8` sites: `6` invoice, `5` statement, `1` Excel stmt).
    - Two-pass Contact dedup & Cutover gate: Project `1` Account `8237701` (`SITE-25882702`) resolved `7` `SAME_PERSON_EMAIL_CLONE` + `7` `SAME_CONTACT_ON_SITE` + `1` `SHARED_EMAIL_DIFF_PERSON` (`KEEP_BOTH_OVERRIDE`); `readiness_summary_text(1)` reported `open blocking duplicates=805 (info contact dups=4058)`.
    - Rolled-back TMS bulk remap (`Project 81`): `applied_bt=6`, `applied_st=6`, `leak_bt=0`, `leak_st=0`.
    - Rolled-back 10-tab Excel upload round-trip (`Project 81`): `status=APPLIED`, `rows=42`, `cells=0`, `errs=0` (`8_Validation_Rules` skipped cleanly).
    - OpenXML audit (`0` XML errors): `WB2_P81` (`15/15` XML, 10 tabs, `9_EBS_LOVs` `hidden`, `8_Validation_Rules=29`, `Open AR (EUR)`, `0` `AUD` refs, `sqref="AX2:AZ..."`), `WB2_P1` (`6.07 MB`, `15/15` XML, `Open AR (AUD)`, `SITE-24820810` `CHILD(SITE_USE): VAL-304, VAL-306` + `dave@24-7access.com.au`), and `WB1_P1` (`10/10` XML, `Party_Name` on Tabs 2 & 3, Contact refs/responsibilities, `sqref="V2:V..."`).
- **Part B (`EBS_TTRXI` — `APPS`, `GLOBAL_NAME = TTRXI`, Oracle `19.32.0.0.0`): DEPLOYED (`DTRXI4` & `PTRXI` UNDEPLOYED).**
  - Verified `DB_NAME = TTRXI`, passed `lint_plsql.py` (`exit 0`), and compiled `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` cleanly (`2/2` `PACKAGE` & `PACKAGE BODY` `VALID`, `0` `USER_ERRORS`); `ebs/00`, `01`, `02`, and `04` remain byte-unchanged from the `v2.3` `TTRXI` live dress rehearsal (`Batch #7`: `31/31` `VALIDATED` -> `IMPORT` -> `RECONCILED_OK`).
  - **EBS Functional Cutover Note (Terex Custom OAF):** Before viewing newly loaded `BILL_TO` sites in a new Target-OU AR responsibility (e.g. `69421` `NL974 AR Customer Master`), seed that responsibility ID in `FND_LOOKUP_VALUES` for `LOOKUP_TYPE = 'TREX_BILL_TO_ENABLED_RESP'` with a **non-null `START_DATE_ACTIVE`** (otherwise Terex's OAF customization hides `BILL_TO` rows in `ArAcctSiteOverviewPG`). Also check `TREX_ARC_INV_ORG` and `$XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl` (`chmod 644`).
- **Offline Verification & Dual-Tree Parity Gates Passed (`v2.7`):**
  - **Gate 1 (`lint_plsql.py`):** Clean (`exit 0`) on `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
  - **Gate 2 (Line Endings & Wire Contract):** `0` `\r` bytes across all `35` technical deliverables; `ebs/02_xxcr_ebs_cust_load.ctl` remains byte-unchanged (`8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c`).
  - **Gate 3 (SQLcl 26.3 `apex validate -input`):** `Validation successful.` (`0` errors, `0` warnings across assembled App `600`).
  - **Gate 4 (`35/35` Checksum & Dual-Tree Byte Parity):** `35/35` exact SHA-256/lines/bytes verified; all modified overlay `.apx` files and `2/2` SQL files verified byte-identical between `app600_ebs_cutover_loader/` and `C:\Dev\Gravity-Apex\`.

### Verified `v2.7` Technical Deliverable SHA-256 Checksums (`35` Technical Files)

| # | Relative Path (`app600_ebs_cutover_loader/`) | Lines | Bytes | Verified `v2.7` SHA-256 |
|---:|---|---:|---:|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | 240 | 7,636 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 307 | 12,614 | `f952e61419fa8adad9d218a2cbf5c2ddf0a907cec20633eb530d308dcc549656` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | 6,056 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 2,461 | 100,632 | `25d9299ee62b8dcbe2611b9f4d9214f65e0d0dff97998f7e10c41606e20a0b49` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | 313 | 13,308 | `125b74fb81fe33683e7c59e600b7f7dd2a496272d048d027ecd9ec94177a7e43` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | 77 | 10,737 | `40b73e11056edd898e1886b50ea42542bc6c65ad9ee7b3654a42fe52d096d516` |
| 7 | `sql/02_xxcr_packages.sql` | 18,744 | 897,589 | `1d971fb520a922f76281312a469e37fe689c08d004bed3d82393658f6c435c0c` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | 3,370 | 161,018 | `cdab33bf95f95ee6fc1d8412cf836fced06928bb3355021c587761635430b8d4` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | 605 | 30,583 | `d9a08050560ba74410b77ee6fac0f1325975a11bd49660ab3625ff408988125a` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | 1,933 | 61,684 | `db2fbb08bea9dc2097f3fdb3a00217f734e38f78a8d76733b64f42cd87b70dfd` |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | 626 | 20,295 | `d7b9ec5712f1f7c27f05bc64a64d71fe810f499c80936efdad321f8a785c11cf` |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,949 | 125,149 | `2727b33b5c626dd50ccd9b59666c44924a26afe2e8d583e1c55a37812a886a28` |
| 13 | `apexlang/cust-rollout/pages/p00040-find-duplicates.apx` | 1,320 | 37,688 | `289c4bb88c3f6cfa2012add6ad4a4dcf02efe89a229adf2fb74a40c5daeeeec2` |
| 14 | `apexlang/cust-rollout/pages/p00050-validation-phase.apx` | 951 | 28,191 | `1de699cf50bdf93a51b42650562b2a290b56f99fc9ef6ab4a878b3a08d9ba3a9` |
| 15 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,530 | 45,357 | `5a0bd2c40dff3516dde660ee322079f9c49d6cc198ab39bb650a9c8b924b15c5` |
| 16 | `apexlang/cust-rollout/pages/p00080-security-admin.apx` | 1,867 | 58,749 | `c53aa4e1bbfdd0dc85b64790770cb2794993071124d1af865547aba69b5fc1d7` |
| 17 | `apexlang/cust-rollout/pages/p00090-about.apx` | 1,438 | 110,380 | `972b077ac25f4e15d2741cc3b725511a00c38c9c76314e09be7b2ed9d42e2967` |
| 18 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | 2,342 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | 21 | 621 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | 21 | 612 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | 21 | 609 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | 21 | 615 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | 21 | 626 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | 21 | 615 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | 21 | 595 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | 21 | 618 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | 21 | 621 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | 31 | 1,023 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | 21 | 618 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | 21 | 612 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | 21 | 623 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 32 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | 31 | 1,035 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 33 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | 21 | 617 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 34 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | 31 | 1,017 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 35 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | 21 | 609 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

---

## 5. Deployment Steps

### A. Deploy App 600 Phase 1 Overlay + Phase 2 to `APEXQ_AWS` (`GL_ACCOUNTS`)
*(Zero `SYS`/DBA grants required — `sql/26` uses standard Oracle `SET TRANSACTION READ ONLY` / `SERIALIZABLE` snapshot isolation and deploys directly as `GL_ACCOUNTS`.)*
1. Overlay all **27** `.apx` files onto the live App 600 source folder:
   ```bash
   cp -r C:/Dev/Gravity-Apex/app600_ebs_cutover_loader/apexlang/cust-rollout/* C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/
   ```
2. Run `sql/02_xxcr_packages.sql`, then `sql/26_xxcr_phase2_cutover_recon.sql` as `GL_ACCOUNTS` on `APEXQ_AWS` (both include post-compile `USER_ERRORS` and `USER_OBJECTS` assertions).
3. Import App `600` using SQLcl (`conn -name APEXQ_AWS`, then `apex import -input applications/cust-rollout/cust-rollout -id 600`).

### B. Deploy EBS R12.2 Loader Kit to EBS (`TTRXI` / `DTRXI4` / `PTRXI`)
Follow [ebs/README_EBS_CUTOVER_DEPLOY.md](ebs/README_EBS_CUTOVER_DEPLOY.md):
1. Copy `ebs/02_xxcr_ebs_cust_load.ctl` to `$XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl` (`chmod 644`).
2. Run `ebs/00_apps_seed_hz_created_by_module.sql` (`APPS`), `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` (`BOLINF`/`APPS`), `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` (`APPS`), and `ebs/04_xbol_fnd_conc_prog_reg.sql` (`APPS`).
3. Verify Terex functional prerequisites for the Target OU (`TREX_BILL_TO_ENABLED_RESP` with non-null `START_DATE_ACTIVE`, `TREX_ARC_INV_ORG`, and `FDFCMPD` if needed).

# App 600 (`CUST-ROLLOUT`) — Phase 2 EBS Cutover Loader & Reconciliation Summary (`v2.2`)

**Folder:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`  
**Applies To:** Oracle APEX 26.2 Application `600` (`EBS Customer OU Rollout Workbench`, `APEXQ_AWS` / `GL_ACCOUNTS`) + Oracle EBS R12.2 (`19c`, `BOLINF` / `APPS` / `XBOL`)  
**Status:** `v2.2` remediated against Round 1 + Round 2 + Round 3 independent reviews (`GPT-6`, `Opus 5.5`, `Kimi K3`, `Ergo 1.0`), settled Round 2 & Round 3 challenges, and locked decisions `D-01`–`D-06`. **Offline-verified only; not yet deployed or runtime-tested** on `APEXQ_AWS`, `TTRXI`, `DTRXI4`, or `PTRXI`.

---

## 1. Executive Summary — What All of This Does for App 600

Until now, **App 600 Phase 1** handled everything *up to* cutover:
1. Extract active customers, sites, site uses, contacts, multi-currency credit limits, account relationships, and masked payment instruments from EBS read-only.
2. Find and resolve duplicates (`Page 40` + Workbook 1).
3. Bulk-remap GL balancing segments (BSV) and Target-OU commercial defaults (`Page 5`).
4. Cleanse master data in the downloaded Excel workbook (`Page 10` + Workbook 2).
5. Run 4-stage validation and Finance warning approvals (`Page 50`).

**This `v2.2` kit upgrades Phase 1 and completes Phase 2** with six locked architectural rules:
- **Existing Accounts Only (`D-01` — `EXTEND_OU`):** App 600 extends existing active EBS customer accounts into a new Target Operating Unit. Brand-new account creation (`NEW_ACCT` / `create_cust_account`) is out of scope and blocked fail-closed in Excel, validation, export, and EBS import; shared-account and `REUSE_PERSON` attributes are immutable (`VAL-311`).
- **Single Credit-Limit Authority (`D-02` — Excel Sheet `5_Multi_Curr_Credit`):** All user edits occur in the downloaded Excel workbook. Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the sole editable credit-limit sheet and sole EBS credit-limit source; inline credit-limit columns on `1_Customers` / `3_Site_Uses` (and Page 10) are read-only, `HZ_CUSTOMER_PROFILES.STATUS = 'A'` is enforced everywhere, and duplicate currencies per site use are blocked (`VAL-310`).
- **Flexible EBS Instance Selection (`D-03` — `TTRXI` / `DTRXI4` / `PTRXI`):** Each App 600 project chooses its EBS instance via an **EBS Instance** LOV (`TTRXI` -> `@TMS` default weekly refresh, `DTRXI4` -> `@TMS_DTRXI4` monthly refresh, `PTRXI` -> `@ADG` Production read-only). `XXCR_EBS_OU_CACHE` and `XXCR_EBS_REF_LOVS` are keyed by `DB_LINK_NAME`, and `XXCR_PROJECTS` tracks `EXTRACTED_DB_LINK_NAME` / `EXTRACTED_SRC_ORG_ID` so multi-instance projects stay isolated end-to-end. `@ADG` / `PTRXI` is used strictly for real Production rollouts.
- **Zero EBS Write Credentials in APEX (`D-04` — Lean Controls):** App 600 never writes over a DB link. Instead, `Page 60` freezes an immutable 120-column UTF-8 tab-delimited (LF-only) `.dat` file with a `DBMS_CRYPTO` `SHA-256` checksum and an **EBS Operator Run Card** (zero `SYS`/DBA privilege grants required on `APEXQ_AWS` — uses standard transaction-level snapshot isolation); an EBS DBA loads and imports it via two `XBOL` concurrent programs (`XXCR_EBS_CUST_LOAD_LDR` + `XXCR_EBS_CUST_ROLLOUT_IMP`); and editors/approvers click **Run EBS Reconciliation** on `Page 60` to authenticate the staging `HEADER` and verify every line by exact EBS ID.
- **`IBY_INSTRUMENT` Site-Use Scope & `FUNDS_CAPTURE` Filtering (`D-05`):** `IBY_INSTRUMENT` supports `SHIP_TO` and any active Target-OU `SITE_USE` parent in `ebs/03`, while `PROF_AMT` and `AR_RECEIPT_METHOD` remain `BILL_TO`-only. Polymorphic IBY joins (`IBY_PMT_INSTR_USES_ALL.EXT_PMT_PARTY_ID`) are filtered strictly to `payment_flow = 'FUNDS_CAPTURE'`, `payment_function = 'CUSTOMER_PAYMENT'`, `org_type = 'OPERATING_UNIT'`, and `acct_site_use_id is not null` in `sql/02`, `sql/26`, and `ebs/03`.
- **Pre-Existing Detail-Posting GL CCIDs (`D-06`):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, `SUMMARY_FLAG = 'N'`, matching non-blank `target_bsv`) in `GL_CODE_COMBINATIONS` before cutover (`ERROR` even when COA Dynamic Insertion is `'Y'`).

---

## 2. End-to-End Workflow (App 600 <-> Oracle EBS R12.2)

```mermaid
flowchart LR
    A["App 600 Page 1\nSelect EBS Instance\n(TTRXI / DTRXI4 / PTRXI)\n& Extract Active Data"] --> B["App 600 Pages 5–50\nDedup, Remap, Excel Cleanse\n(5_Multi_Curr_Credit) & Approve"]
    B --> C["App 600 Page 60\nReadiness Gate +\nGenerate 120-Col LF .dat\n(DRY_RUN / CUTOVER)"]
    C --> D["SFTP .dat File\nto Matching EBS Instance\n(Verify SHA-256)"]
    D --> E["EBS Conc Program 1\nXXCR_EBS_CUST_LOAD_LDR\n(SQL*Loader -> BOLINF STG)"]
    E --> F["EBS Conc Program 2\nXXCR_EBS_CUST_ROLLOUT_IMP\nRun Mode = VALIDATE\n(Zero Writes; Sets VALIDATED)"]
    F --> G["EBS Conc Program 2\nXXCR_EBS_CUST_ROLLOUT_IMP\nRun Mode = IMPORT\n(Create-Only EXTEND_OU APIs)"]
    G --> H["App 600 Page 60\nRun EBS Reconciliation\n(Dynamic DB Link: STG + Live HZ/IBY)"]
    H -->|"If Any Errors"| I["Fix in App 600 or EBS\n-> Generate DELTA_RETRY .dat\nor Re-Run Retry Errors = Yes"]
    I --> E
```

### Plain-Language Step-by-Step Flow
1. **Pick Target EBS Instance & Cleanse in Excel (App 600 — Pages 1–50):**
   - On `Page 1`, choose the project's EBS instance (`TTRXI` `@TMS`, `DTRXI4` `@TMS_DTRXI4`, or `PTRXI` `@ADG`) before refreshing OU/LOV caches and extracting data.
   - Cleanse master data in the downloaded Excel workbook (using `5_Multi_Curr_Credit` for all credit-limit edits), re-upload, and resolve validation blockers on `Page 50`.
2. **Check Readiness & Export `.dat` (App 600 — Page 60):**
   - `Page 60` checks that Target OU differs from Source OU, the project snapshot is current, and counts blocking `ERROR`s, unacknowledged `WARNING`s, and `OPEN` duplicates.
   - **`CUTOVER`** mode is only available when the project targets `PTRXI` (`@ADG`), the user is a `ROLLOUT_ADMIN`, and all blockers are `0`. **`DRY_RUN`** is available to `DATA_STEWARD`, `FINANCE_APPROVER`, or `ROLLOUT_ADMIN` for `TTRXI`/`DTRXI4` dress rehearsals (and read-only `VALIDATE` checks on `PTRXI`).
   - App 600 freezes a single-SCN transaction-isolated snapshot (`SET TRANSACTION ISOLATION LEVEL SERIALIZABLE` + `FOR UPDATE NOWAIT`) into `XXCR_EXPORT_BATCHES` + `XXCR_EXPORT_LINES`, writes the 120-column LF-only UTF-8 `.dat` (`Row 1` = headers, `Row 2` = `HEADER` with `seq_no = 0`, `target_org_id`, target EBS instance in `action_mode`, `batch_uuid` in `record_ref_code`, `export_mode` in `site_use_code`, and exact data row count in `src_ebs_id_1`), hashes the exact exported BLOB via `DBMS_CRYPTO.HASH`, and renders the **EBS Operator Run Card**.
3. **Load Staging Table in EBS (`XXCR_EBS_CUST_LOAD_LDR`):**
   - SFTP the `.dat` file to the matching EBS instance, verify its `SHA-256`, and submit **XXCR EBS Customer Rollout Staging Loader** (`Data File Path`).
   - SQL\*Loader inserts all rows into `BOLINF.XXCR_EBS_CUST_LOAD_STG` (`OPTIONS (SKIP=1, ERRORS=0)`, `load_status = 'NEW'`).
4. **Mandatory Dry-Run Validate in EBS (`XXCR_EBS_CUST_ROLLOUT_IMP`, `Run Mode = VALIDATE`):**
   - Checks `GLOBAL_NAME` matches `HEADER.action_mode` (preventing cross-environment loads), verifies `HZ_CREATED_BY_MODULES = 'XXCR_ROLLOUT'`, checks MOAC access and exact `HEADER` row count, validates every Target-OU lookup and Target-COA GL CCID (`DETAIL_POSTING_ALLOWED_FLAG = 'Y'` + `GL_BALANCING = target_bsv`), runs batch-wide primary-flag preflight checks (`SITE_USE`, `CONTACT` including inactive roles, `AR_RECEIPT_METHOD`), and stamps `HEADER.load_status = 'VALIDATED'` on success — **with zero TCA/IBY writes**.
5. **Create Target-OU Records in EBS (`XXCR_EBS_CUST_ROLLOUT_IMP`, `Run Mode = IMPORT`):**
   - Refuses to run unless `HEADER.load_status = 'VALIDATED'` (and blocks `DRY_RUN` imports on `PTRXI`).
   - Runs 7 hierarchical `EXTEND_OU`-only passes (`CUSTOMER` verify-only -> `SITE` -> `SITE_USE` [`BILL_TO` + `primary='Y'` first] -> `PROF_AMT` -> `CONTACT` -> `ACCT_RELATE` -> `PAYMENT_INSTR`) using `FOR UPDATE NOWAIT`, per-row savepoints/commits, and idempotent `SKIPPED_EXISTS` checks.
6. **Reconcile & Retry in App 600 (Page 60):**
   - Clicking **3. Run EBS Reconciliation** (`@can-edit-or-approve`) verifies project ownership (`p_project_id`), rejects `SUPERSEDED` or null-UUID batches, confirms the project's active DB link matches `target_ebs_env` and remote `GLOBAL_NAME`, authenticates the exact sequence-zero `HEADER` (`batch_uuid`, `target_ebs_env`, `target_org_id`, `total_rows`) and detail count in `BOLINF.XXCR_EBS_CUST_LOAD_STG`, maps stage-validated rows to `STG_VALIDATED`, and verifies loaded rows against live Target-OU `HZ_*`/`IBY_*`/`RA_*` tables by exact EBS ID, parent lineage, flags, active profiles, and `FUNDS_CAPTURE` IBY assignments (`VERIFIED_IN_EBS`, `VALUE_MISMATCH`, `EBS_ERROR`, `MISSING_IN_EBS`, `STG_VALIDATED`, `PENDING`).
   - Data fixes use **4. Generate Delta Retry (`.dat`)** (enforcing terminal parent states and full ancestor closure); EBS setup fixes re-run `XXCR_EBS_CUST_ROLLOUT_IMP` on the same `Batch ID` (rerunning `VALIDATE` with `Retry Errors Only = Yes` if `HEADER = 'ERROR'`, or `IMPORT` with `Retry Errors Only = Yes` after a partial `IMPORT`).

---

## 3. Complete File-by-File Reference (`31` Technical Deliverables + `4` Core Docs)

### Quick Index

| # | File | Runs On | Primary Purpose |
|---:|---|---|---|
| 1 | [sql/02_xxcr_packages.sql](sql/02_xxcr_packages.sql) | `APEXQ_AWS` (`GL_ACCOUNTS`) | Phase 1 overlay: `whenever sqlerror exit failure rollback` + `USER_OBJECTS` `VALID` gate, link-keyed caches, fail-closed `active_project_db_link`, `lock_project_row` serialization & `supersede_export_batches`, 60-col Excel parser (`col001..col060`) + IEEE-754 float snap + `Include='N'`/untouched-`REUSE_PERSON` bypass, POSIX regexes, `VAL-204`/`300`/`304`/`305`/`307`/`308`/`309`/`310`/`311`/`312`, aligned freshness stamps |
| 2 | [sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql) | `APEXQ_AWS` (`GL_ACCOUNTS`) | `whenever sqlerror exit failure rollback`, zero-grant single-SCN snapshot isolation, `XXCR_EXPORT_BATCHES`/`LINES` (+ 15 `expected_*` recon columns), fail-fast deploy cleanup, `BILL_TO`-only `PROF_AMT` & Target-OU readiness/export guards, `CUTOVER` superseding `DELTA_RETRY`, and deep exact-ID live EBS reconciliation |
| 3 | [apexlang/cust-rollout/pages/p00000-global-page.apx](apexlang/cust-rollout/pages/p00000-global-page.apx) | `APEXQ_AWS` (`App 600`) | Enables global switcher on Page `60` and prefixes projects with `[TTRXI]` / `[DTRXI4]` / `[PTRXI]` |
| 4 | [apexlang/cust-rollout/pages/p00001-home.apx](apexlang/cust-rollout/pages/p00001-home.apx) | `APEXQ_AWS` (`App 600`) | Defaults new projects to `TMS` (`TTRXI`), adds Create-Project `Update Business Unit List` (`REFRESH_NEW_EBS_CACHE`), cascading link-filtered OU LOVs, link-scoped cache counts, atomic `prepare_and_start_extract_job`, and Catch-Up instance-switch guard |
| 5 | [apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx](apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx) | `APEXQ_AWS` (`App 600`) | Filters `P5_TGT_ORG_ID` Target Business Unit LOV by `xxcr_rollout_pkg.active_project_db_link` and resets transient bulk inputs on project switch (`P5_LOADED_PROJECT_ID`) |
| 6 | [apexlang/cust-rollout/pages/p00010-customers-sites.apx](apexlang/cust-rollout/pages/p00010-customers-sites.apx) | `APEXQ_AWS` (`App 600`) | Locks `ACTION_CODE` & inline credit limits read-only, labels Payment Instruments `TGT_LOCATION_CODE` as `Site-Use Location`, and pins fail-closed `P0_PROJECT_ID` on workbook download |
| 7 | [apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx](apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx) | `APEXQ_AWS` (`App 600`) | **Page 60 (`6. EBS Cutover & Reconciliation`)** UI with `P60_LOADED_PROJECT_ID` cross-project reset, non-`SUPERSEDED` default batch selection, `P60_RECON_FILTER` (`STG_VALIDATED`), `P0_PROJECT_ID,P60_BATCH_ID` download redirect, and project-scoped `reconcile_batch` |
| 8 | [apexlang/cust-rollout/shared-components/lists/navigation-menu.apx](apexlang/cust-rollout/shared-components/lists/navigation-menu.apx) | `APEXQ_AWS` (`App 600`) | Adds `6. EBS Cutover & Reconcile` to sidebar menu; moves `Users & Permissions` to `7.` |
| 9–25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-*.apx` (`17` files) | `APEXQ_AWS` (`App 600`) | Link-filters all 17 shared EBS reference LOVs by `xxcr_rollout_pkg.active_project_db_link` and removes OU restriction on `lov-ebs-warehouses.apx` |
| 26 | [ebs/00_apps_seed_hz_created_by_module.sql](ebs/00_apps_seed_hz_created_by_module.sql) | EBS (`APPS`) | Idempotent seed & reactivation for `HZ_CREATED_BY_MODULES = 'XXCR_ROLLOUT'` via `FND_LOOKUP_VALUES_PKG.INSERT_ROW` / `UPDATE_ROW` (`whenever sqlerror exit failure rollback`) |
| 27 | [ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) | EBS (`BOLINF` / `APPS`) | 127-column staging table `BOLINF.XXCR_EBS_CUST_LOAD_STG`, indexes, `APPS` synonym, read grants, and dictionary assertion (`whenever sqlerror exit failure rollback`) |
| 28 | [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl) | EBS App Tier (`$XBOL_TOP/bin`) | SQL\*Loader control file for the 120-column UTF-8 LF tab-delimited `.dat` contract with locale-independent `TO_NUMBER` on all 6 `DECIMAL EXTERNAL` fields (unchanged from `v2.1`) |
| 29 | [ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) | EBS (`APPS`) | `APPS.XXCR_EBS_CUST_LOAD_PKG` — `EXTEND_OU`-only, create-only, idempotent 9-pass TCA/AR/IBY importer (`same_text`/`same_num` zero procedural `decode()`, `HEADER='VALIDATING'`, `IMPORT Retry=Y` resuming stranded `VALIDATED`, full `SKIPPED_EXISTS` checks, `IBY_INSTRUMENT` rank guards, `USER_OBJECTS` `VALID` gate) |
| 30 | [ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql) | EBS (`APPS`) | Idempotent `FND_PROGRAM` registration for `XXCR_EBS_CUST_LOAD_LDR` and `XXCR_EBS_CUST_ROLLOUT_IMP` with updated Retry description, `Yes_No` default `'No'`, and mutual incompatibilities |
| 31 | [ebs/README_EBS_CUTOVER_DEPLOY.md](ebs/README_EBS_CUTOVER_DEPLOY.md) | Documentation | EBS DBA deployment checklist (`00` -> `01` -> `02` -> `03` -> `04`), operator steps, `VALIDATING` / `IMPORT Retry=Y` state machine, and rollback guide |
| Docs | [README.md](README.md), [Consolidated_4_Model_Review_and_Action_Plan_2026-12-16.md](Consolidated_4_Model_Review_and_Action_Plan_2026-12-16.md), [Model_Review_Brief_v2.2_2026-12-16.md](Model_Review_Brief_v2.2_2026-12-16.md), [App_600_Phase2_EBS_Cutover_Summary.md](App_600_Phase2_EBS_Cutover_Summary.md) | Documentation | Top-level overview, Rounds 1–3 review synthesis & `D-01`–`D-06`, current `v2.2` review brief, and this plain-language summary |

---

### Detailed Breakdown of Key Modules

#### App 600 Database & UI (`sql/02`, `sql/26`, `apexlang/`)
- **[sql/02_xxcr_packages.sql](sql/02_xxcr_packages.sql):** Eliminates all static `@adg` references in executable SQL; introduces `normalize_db_link`, `ebs_instance_code`, `assert_db_link_exists`, and `update_project_db_link`; dynamically routes all 9 remote EBS extract/catch-up/cache/validation routines via `xxcr_projects.db_link_name`; filters `HZ_CUSTOMER_PROFILES.STATUS = 'A'` on extract/catch-up; locks `ACTION_CODE = 'EXTEND_OU'` and inline credit limits in Excel generation, Excel upload, and validation (`VAL-100`, `VAL-309`).
- **[sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql):** Creates/upgrades `XXCR_EXPORT_BATCHES` (`db_link_name`, `target_ebs_env`, `batch_uuid`) and `XXCR_EXPORT_LINES` (`src_ebs_id_4`, `receipt_method_name`, `expected_*` verification columns), clears inherited inactive-profile inline limits on upgrade, and implements `XXCR_CUTOVER_PKG` with zero-grant `SET TRANSACTION READ ONLY` / `SERIALIZABLE` single-SCN snapshots, LF-only BMP-safe 120-column formatting, `DBMS_CRYPTO.HASH` SHA-256 on the exact exported BLOB, `EXTEND_OU`-only + `5_Multi_Curr_Credit`-only export, duplicate-survivor `src_ebs_id_2`/`3` resolution, `can_edit_or_approve` download gating with `XXCR_ACCESS_AUDIT` logging, and dynamic-link exact-ID reconciliation.
- **[apexlang/cust-rollout/pages/](apexlang/cust-rollout/pages/):** Updates Pages `0`, `1`, `10`, and `60` plus `navigation-menu.apx`. Page `60` displays `TARGET_EBS_ENV`, hides `CUTOVER` unless the project targets `PTRXI` and the user is `ROLLOUT_ADMIN`, uses a submit-then-redirect download flow (`PREPARE_DOWNLOAD_DAT` -> `DOWNLOAD_BATCH_DAT`) with fail-closed project ownership checks, and gates Download & Reconciliation to `@can-edit-or-approve`.

#### Oracle EBS R12.2 Loader Kit (`ebs/00`–`ebs/04`)
- **[ebs/00_apps_seed_hz_created_by_module.sql](ebs/00_apps_seed_hz_created_by_module.sql):** Idempotently registers `XXCR_ROLLOUT` in `HZ_CREATED_BY_MODULES` across all installed/base languages via `fnd_lookup_values_pkg.insert_row` and verifies visibility in `ar_lookups`.
- **[ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) & [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl):** Exact 120-column UTF-8 tab-delimited (LF-only) staging schema (`127` columns total with 7 server-side status/audit columns), explicit `CHAR(n)` byte widths on all string fields, and post-DDL dictionary assertion.
- **[ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql):** `EXTEND_OU`-only, create-only 9-pass importer verified against live `DTRXI4` API specs (`HZ_PARTY_V2PUB.person_rec_type`, `GL_CODE_COMBINATIONS.detail_posting_allowed_flag`, dynamic COA `GL_BALANCING` segment check, `RA_SITE_USES_HZ` target-org DFF check, batch-wide primary preflight checks, `NEW_ADDRESS` 10-field matching, `REUSE_PERSON` responsibility reconciliation, `NEW_PERSON` idempotency, `FOR UPDATE NOWAIT`, `retcode = '2'` on fatal errors, and post-compile `USER_ERRORS` assertion).
- **[ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql):** Registers `XXCR_EBS_CUST_LOAD_LDR` and `XXCR_EBS_CUST_ROLLOUT_IMP` under `XBOL` with `Yes_No` default `'No'` and self + mutual FND incompatibilities so two runs cannot overlap on the same staging table.

---

## 4. Security, SoD Roles & Safety Invariants

### App 600 Page 60 Role Matrix

| Action on Page 60 | `VIEWER` | `DATA_STEWARD` | `FINANCE_APPROVER` | `ROLLOUT_ADMIN` |
|---|:---:|:---:|:---:|:---:|
| View Readiness, Batch History, Run Card & Recon Lines | Yes | Yes | Yes | Yes |
| Download `.dat` File *(logged to `XXCR_ACCESS_AUDIT`)* | No | Yes | Yes | Yes |
| Run Target EBS Reconciliation *(Read-Only via project DB link)* | No | Yes | Yes | Yes |
| Generate `DRY_RUN` or non-`PTRXI` `DELTA_RETRY` `.dat` | No | Yes | Yes | Yes |
| Generate `PTRXI` `CUTOVER` or `PTRXI` `DELTA_RETRY` `.dat` *(requires 0 blockers)* | No | No | No | **Yes** |

### Core Data-Protection Invariants
1. **Strict `EXTEND_OU`-Only & Create-Only in Target OU:** `APPS.XXCR_EBS_CUST_LOAD_PKG` contains **zero calls** to `create_cust_account`, `update_organization`, `update_cust_account`, `update_location`, `update_party_site`, `update_person`, or `update_cust_account_role`.
2. **Source OU Untouched:** Every OU-scoped API call runs under `mo_global.set_policy_context('S', p_target_org_id)` and rejects any row whose `target_org_id` differs from `p_target_org_id`.
3. **Cross-Environment & Validate-First Gates:** `Pass 0` checks `GLOBAL_NAME = HEADER.action_mode`, blocks `DRY_RUN` imports on `PTRXI`, rejects `IMPORT` unless `HEADER.load_status = 'VALIDATED'`, and aborts on any row-count mismatch against `HEADER.src_ebs_id_1`.
4. **Shared Account Protection:** Account-level `PROF_AMT`, `CONTACT`, and `PAYMENT_INSTR` rows are excluded in both App 600 (`sql/26`) and EBS (`ebs/03`).
5. **No Duplicate Creations on Re-Run:** Every pass checks Target-OU existence first and marks existing records `SKIPPED_EXISTS` with their live EBS IDs.
6. **Zero Raw Bank/Card Instrument Numbers:** `PAYMENT_INSTR` rows pass only existing EBS `instrument_id` (`src_ebs_id_3`) or AR `receipt_method_name` — never raw bank account or credit card numbers. (Note: `.dat` files still contain business customer names, addresses, tax IDs, and contact emails/phones, which is why downloads are restricted to `@can-edit-or-approve` and logged to `XXCR_ACCESS_AUDIT`.)
7. **Offline vs. Post-Deployment Testing Boundary:** All verification completed to date is static/offline (`lint_plsql.py`, 120-column wire-contract & anti-regression audit, and SQLcl `/nolog` `apex validate`). Runtime PL/SQL compilation, SQL\*Loader ingestion, TCA/IBY `VALIDATE`/`IMPORT` dress rehearsals, and live reconciliation must be executed on `APEXQ_AWS` + `TTRXI` / `DTRXI4` after deployment approval.

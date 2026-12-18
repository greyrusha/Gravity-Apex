# App 600 Phase 1 Overlay & Phase 2 EBS Cutover Loader (`v2`) — Independent External Model Review Brief

**Date:** 2026-12-16  
**Target Directory:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`  
**Review Round:** Round 2 (`v2` remediation following Round 1 reviews from `Opus`, `Astra`, `Kimi`, and `Ergo`)  
**Deployment Status:** Offline-verified only (`lint_plsql.py`, 120-column wire-contract parity, `SQLcl 26.3 apex validate`, `git status` clean). **Not yet deployed or executed** on `APEXQ_AWS`, `TTRXI`, `DTRXI4`, or `PTRXI`.

---

## 1. Ready-to-Paste Prompt for Independent Reviewer Models

Copy and paste the block below to each external model (`Opus`, `Astra`, `Kimi`, `Ergo`, or any fresh model) to run an independent, apples-to-apples Round 2 audit:

```markdown
Perform an independent, adversarial pre-deployment code review of release candidate `v2` in `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`.

First read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Model_Review_Brief_v2_2026-12-16.md` in full, then inspect the actual source code of all 13 technical deliverables listed in §2 (plus parent repo context in `C:\Dev\Gravity-Apex\sql\` and `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` where needed).

Strict rules for your review:
1. Verify the SHA-256 checksums in §2 first so we know you audited the exact `v2` snapshot.
2. Do NOT read any other model's `v2` review files in this folder — keep your review 100% independent.
3. Read-only only: if you have database MCP access (`APEXQ_AWS`, `@ADG`, `@TMS`, `@TMS_DTRXI4`, `DTRXI4`), you may run strictly read-only dictionary/data queries (`SELECT`), but NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, and NEVER modify any code files.
4. Treat the 4 owner-locked decisions (`D-01`–`D-04`) in §3 as fixed scope requirements. Do NOT penalize the kit for omitting `NEW_ACCT` (`D-01`) or for dropping multi-table EBS release workflows / cryptographic manifests / `ON DELETE RESTRICT` / narrow `@ADG` PII views (`D-04`). Instead, focus 100% on real bugs inside the chosen lean architecture: compile errors, SQL/bind defects, data corruption, create-only/MOAC/TCA/IBY violations, wire-contract edge cases, reconciliation bugs, APEX 26.2 runtime traps, and regressions newly introduced in `v2`.
5. Try to break `v2`. Do NOT trust any "claimed fix" in §5 without verifying the actual lines of code.
6. Write your findings to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\<YourModelName>_App_600_Phase2_v2_Review_2026-12-16.md` using the output structure in §7.
```

---

## 2. Exact `v2` Deliverable Inventory & SHA-256 Baseline (`13` Technical Files)

Verify these exact digests before reviewing so every model audits the identical `v2` snapshot:

| # | Relative Path (`app600_ebs_cutover_loader/`) | `v1 -> v2` Status | Lines | Verified `v2` SHA-256 |
|---:|---|---|---:|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | **NEW in v2** | 126 | `7c510ce7a3ff7c7edd53d8785027456761e87db7a2444a8b72cd0bc51062d2ee` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | **MODIFIED in v2** | 255 | `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | **MODIFIED in v2** | 141 | `c60780339bf807a52c7ec8185ecb1b1c021d3a8a4dc9efe06a3a34a1071d72ee` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | **MODIFIED in v2** | 1,920 | `1de4d5f73e31a6258e079562e73139527aa08223420ab241659f1d71c81d7ec7` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | **MODIFIED in v2** | 309 | `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | **MODIFIED in v2** | 78 | `e9c06a2c1590a7767c4bfce9760e00c9ce07b4f329d4e44564c0217839077d8c` |
| 7 | `sql/02_xxcr_packages.sql` | **NEW in v2** *(Phase 1 overlay of `C:\Dev\Gravity-Apex\sql\02_xxcr_packages.sql`)* | 13,319 | `898599e339df9634310095a0fe213894bbeef0de72772d2d9025ca8457719952` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | **MODIFIED in v2** | 2,563 | `f1584d63ff5cb5eef24926aa4d72ebd88541e84c380bd189e5f7ea699d19133b` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | **MODIFIED in v2** | 104 | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | **NEW in v2** *(overlay of `applications/cust-rollout/cust-rollout/pages/p00001-home.apx`)* | 1,752 | `8186c6288bce4ac2549dd5f876d734fdcba6533fee6a2745702027dd7074724e` |
| 11 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | **NEW in v2** *(overlay of `applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx`)* | 4,705 | `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| 12 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | **MODIFIED in v2** | 1,396 | `a9aa31da58f07b57eda4fcf5fc37f233b65e3bbfaee902d647c000f2ec409935` |
| 13 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | **UNCHANGED from v1** | 127 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |

### Supporting Context in Parent Repo & Folder (Read-Only Reference)
- Parent App 600 schema & base packages: `C:\Dev\Gravity-Apex\sql\01_*.sql` through `25_*.sql` (defines `XXCR_PROJECTS`, `XXCR_STG_*`, `XXCR_SECURITY_PKG`, `XXCR_CTX_PKG`, `XXCR_ACCESS_AUDIT`, etc.).
- Parent App 600 APEX 26.2 source (`mmdVersion 26.2.0+3479`): `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\`.
- Folder overview & Round 1 consolidation: `README.md`, `App_600_Phase2_EBS_Cutover_Summary.md`, `Consolidated_4_Model_Review_and_Action_Plan_2026-12-16.md`.

---

## 3. Owner-Locked Scope & Proportionality Decisions (`D-01` – `D-04`)

These four decisions were explicitly locked by the project owner on `2026-12-16` after reviewing Round 1. Reviewers should audit **implementation correctness within these boundaries**, not re-argue the scope choices:

1. **`D-01` — `EXTEND_OU` Only (`NEW_ACCT` Out of Scope, Fail-Closed):**
   - App 600 is strictly an Operating-Unit extension workbench for existing active EBS customer accounts (`4,455 / 4,455` live rows across Projects `1`, `41`, `63` are `EXTEND_OU`).
   - `HZ_CUST_ACCOUNT_V2PUB.create_cust_account` and `is_new_account` are intentionally removed. Pass 1 (`CUSTOMER`) is a read-only verification & ID-binding pass against existing active `HZ_CUST_ACCOUNTS` + `HZ_PARTIES`.
   - All account-level (`site_use_id IS NULL` / `cust_acct_site_id IS NULL`) `PROF_AMT`, `CONTACT`, and `PAYMENT_INSTR` rows are intentionally excluded; `NEW_ACCT` is blocked fail-closed in Excel, validation, export, and EBS import.
2. **`D-02` — Option A: Excel Sheet `5_Multi_Curr_Credit` Is the Sole Credit-Limit Source:**
   - All user master-data edits happen in the downloaded Excel workbook.
   - Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the sole editable credit-limit sheet and sole EBS credit-limit source. Inline credit-limit columns on Excel `1_Customers` / `3_Site_Uses` (and Page 10 `customers-ig` / `site-uses-ig`) are intentionally read-only.
   - Phase 1 extract/catch-up filters `HZ_CUSTOMER_PROFILES.STATUS = 'A'` so deactivated (`STATUS = 'I'`) profiles (the 50 live rows up to \$530k AUD / \$4M USD found in Round 1) are never extracted; inline credit-limit upload edits are rejected and unsynced inline edits are flagged (`VAL-309`).
3. **`D-03` — Flexible End-to-End EBS Instance LOV (`TTRXI` / `DTRXI4` / `PTRXI`):**
   - Each project stores its allowlisted EBS DB link in existing `XXCR_PROJECTS.DB_LINK_NAME`:
     - `TTRXI` -> `@TMS` (weekly Production copy, primary repeated testing instance)
     - `DTRXI4` -> `@TMS_DTRXI4` (monthly Production copy)
     - `PTRXI` -> `@ADG` (Production Active Data Guard read-only — used strictly for real Production rollouts)
   - This selection drives Phase 1 OU/LOV Cache Refresh, Extract/Catch-Up, Validation, Phase 2 `.dat` `HEADER` target stamping (`HEADER.action_mode`), EBS `GLOBAL_NAME` safety verification, and Page 60 Reconciliation.
   - `CUTOVER` mode is restricted to `PTRXI` + `ROLLOUT_ADMIN` + `0` blockers; `DRY_RUN` imports are blocked on `PTRXI`.
4. **`D-04` — Lean Internal-Tool Controls (Over-Engineering Explicitly Dropped):**
   - Page 60 Download and Reconciliation actions are restricted to `@can-edit-or-approve` with a 1-line `XXCR_ACCESS_AUDIT` entry on download.
   - Normal `ON DELETE CASCADE` on `XXCR_EXPORT_BATCHES.PROJECT_ID` is intentionally retained so admins can freely delete old `TTRXI`/`DTRXI4` test projects.
   - Multi-table EBS release-approval state machines, cryptographic manifest engines, narrow `@ADG` PII views, and append-only reconciliation history tables were explicitly dropped in favor of the single-table `HEADER` (`GLOBAL_NAME` + `VALIDATED` + `batch_uuid`) gate and FND program incompatibilities.

---

## 4. Verified Live Environment & Dictionary Ground Truth

The facts below were verified read-only against `APEXQ_AWS` and `DTRXI4` during Round 1 consolidation (reviewers with DB MCP access are welcome to re-verify independently):

| Area | Verified Ground Truth |
|---|---|
| **APEX Host (`APEXQ_AWS`)** | `QTRXAPX`, Oracle AI Database `23.26.3.0.0`, APEX `26.2.0`, schema `GL_ACCOUNTS`. Direct `EXECUTE` on `SYS.DBMS_CRYPTO` is granted. Live DB links in `ALL_DB_LINKS`: `ADG` (`PTRXI`, `APPSREAD`), `TMS` (`TTRXI`, `APPS`), `TMS_DTRXI4` (`DTRXI4`, `APPS`). |
| **EBS Instance (`DTRXI4`)** | Oracle EBS `R12.2.6` on Oracle DB `19.32.0.0.0`, `UTF8`, `BYTE` length semantics. |
| **`XBOL` Execution Schema** | `FND_DATA_GROUP_UNITS` maps `XBOL` (`20003`) under Data Group `Standard` to **`APPS`** (`7,288 / 7,288` active responsibilities use `Standard`). `XBOL` hosts `931` PL/SQL executables and `165` SQL\*Loader executables; `547` unqualified `XBOL` packages live in `APPS` (vs `1` in `BOLINF`). *(Refuted Round 1 `Ergo B6`.)* |
| **GL CCID Posting Flag** | `APPS.GL_CODE_COMBINATIONS_KFV` exposes `DETAIL_POSTING_ALLOWED` (without `_FLAG`); base `GL.GL_CODE_COMBINATIONS` exposes `DETAIL_POSTING_ALLOWED_FLAG` and `SEGMENT1..30`. |
| **TCA `PARTY_REC_TYPE`** | `HZ_PARTY_V2PUB.PARTY_REC_TYPE` has no `created_by_module` or `application_id` fields; those belong on `PERSON_REC_TYPE` (`lines 121–122`) / `ORGANIZATION_REC_TYPE` (`line 276`). |
| **TCA Primary Site Use** | `HZ_CUST_ACCOUNT_SITE_V2PUB:1408` auto-promotes the first site use inserted with `primary_flag = 'N'` to `'Y'` when no active primary exists in Target OU. |
| **TCA Primary Contact Role** | `HZ_CUST_ACCOUNT_ROLE_V2PUB:265-304` does **not** demote existing primaries, and `HZ_ACCOUNT_VALIDATE_V2PUB:10461-10526` enforces hard uniqueness on `PRIMARY_FLAG = 'Y'` across **both active and inactive** roles (rejecting with `HZ_CUST_ACCT_ROLE_PRIMARY`). |
| **`HZ_CREATED_BY_MODULES`** | Lookup type in `AR_LOOKUPS` is plural (`HZ_CREATED_BY_MODULES`, `147` rows on `DTRXI4`), not singular; `XXCR_ROLLOUT` is not seeded yet (addressed by `ebs/00`). |
| **`RA_SITE_USES_HZ` DFF** | `ATTRIBUTE19` (`TREX_LGCY_CUST_NUM`) and `ATTRIBUTE21` (`TREX_CN_GTI_TYPE`) exist only under 5 China OU-keyed contexts (`29830`, `31970`, `36913`, `36932`, `36933`); `Global Data Elements` defines `ATTRIBUTE2`, `10–18`, `20`. |
| **`Yes_No` Value Set (`20117`)** | Table-validated against `FND_LOOKUPS` with `VALUE_COLUMN_NAME = 'MEANING'` (`No`/`Yes`) and `ID_COLUMN_NAME = 'LOOKUP_CODE'` (`N`/`Y`). |
| **ANSI `JOIN` over DB Link** | Valid on `APEXQ_AWS -> 19c` (used throughout Phase 1 `XXCR_ROLLOUT_PKG`), provided queries do not mix local CTEs with remote `@link` tables (which defeats `/*+ DRIVING_SITE */`). |

---

## 5. Round 1 Finding-by-Finding Claimed Resolution Matrix (Verify or Falsify in Code)

Reviewers should check whether each claimed fix below is genuinely sound in the actual `v2` source code or leaves residual gaps:

| Round 1 ID | Original Finding Summary | Claimed `v2` Resolution & Where to Verify |
|---|---|---|
| **C-01** | Static unqualified `@adg` (`ORA-00942`) in `sql/26` | Dynamic allowlisted `apps.<obj>@<link>` in `sql/02` and `sql/26` (`0` static `@adg` in executable SQL). |
| **C-02** | `STANDARD_HASH(BLOB)` (`ORA-00902`) in `sql/26` | Replaced with `lower(rawtohex(dbms_crypto.hash(l_blob, dbms_crypto.hash_sh256)))` in `sql/26`. |
| **C-03** | Body-private `current_actor` in SQL DML (`PLS-00231`) | Bound to local `l_actor := current_actor` outside SQL in `sql/26`. |
| **C-04** | `gcck.detail_posting_allowed_flag` (`ORA-00904`) + missing `target_bsv` check | `ccid()` in `ebs/03` joins `gl_code_combinations` (`detail_posting_allowed_flag = 'Y'`) and checks dynamic COA `GL_BALANCING = target_bsv`. |
| **C-05** | Missing `HZ_CREATED_BY_MODULES = 'XXCR_ROLLOUT'` + singular typo | New `ebs/00_apps_seed_hz_created_by_module.sql`; checked in `ebs/03` `init_and_check_header`; fixed in `ebs/README_EBS_CUTOVER_DEPLOY.md`. |
| **C-06** | `CRLF` corrupts col 120 on Linux `sqlldr` + `AL32UTF8`/`UTF8` mismatch | `sql/26` emits `chr(10)` (LF-only), strips 4-byte supplementary UTF-8 chars, asserts `CONVERTTOBLOB` `l_warn = 0`; `ebs/02` updated. |
| **C-07** | `NEW_ACCT` broken (auto-numbering, collisions, new-party mismatch) | Eliminated by `D-01`: `create_cust_account` removed in `ebs/03`; `NEW_ACCT` blocked in `sql/02`, `sql/26`, `p00010`, `ebs/03`. |
| **C-08** | Credit-limit authority conflict (`NEW_ACCT` defaults, `BILL_TO` inline limits, no diff) | `D-01` + `D-02`: `STATUS = 'A'` filter in `sql/02`; inline limits locked in `sql/02`, `p00010`, and omitted in `sql/26`; one-time cleanup in `sql/26`; `PROF_AMT` amount equality check in `ebs/03`. |
| **C-09** | Recon false greens, `MISSING_IN_EBS`/`STG_LOADED`, evidence wipe, pinned `@ADG` | `sql/26` `reconcile_batch` uses batch's dynamic `db_link_name`, `GLOBAL_NAME` check, `batch_uuid` match, exact `ebs_primary_id` + value verification (`VALUE_MISMATCH`, `UNCONFIRMED_MATCH`, `RECON_DIAGNOSTIC`), `SAVEPOINT`, `FORALL`; `p00060` filter updated. |
| **C-10** | `DELTA_RETRY` & replay defects (`is_new_account`, `NEW_PERSON` dups, README) | `is_new_account` removed (`D-01`); `NEW_PERSON` idempotency check added in `ebs/03`; `ebs/README` aligned with `sql/26`. |
| **C-11** | Stale/missing validation passes `CUTOVER`; non-consistent 7-cursor export | `sql/26` checks `last_validate_at`/`last_dup_scan_at` >= max `updated_at`, `0` `PENDING`/`ERROR` rows, `FOR UPDATE NOWAIT` on `xxcr_projects`, and `AS OF SCN` snapshot across all 7 tables. |
| **C-12** | EBS `IMPORT` accepts `DRY_RUN`/`NEW`, 0-row retry exits `0`, fatal exits `1` | `ebs/03` checks `GLOBAL_NAME = HEADER.action_mode`, blocks `DRY_RUN` `IMPORT` on `PTRXI`, requires `HEADER.load_status = 'VALIDATED'`, fails closed on 0-row retry, moves `FOR UPDATE NOWAIT` inside row handler, returns `retcode = '2'` on fatal errors. |
| **C-13** | Duplicate-survivor `tgt_reuse_party_site_id`/`location_id` ignored | `sql/26` exports `coalesce(tgt_reuse_party_site_id, src_party_site_id)` in `SITE.src_ebs_id_2` (and `location_id` in `src_ebs_id_3`, original in `src_ebs_id_4`). |
| **C-14** | `N`-before-`Y` primary `SITE_USE` triggers Oracle auto-promotion | `sql/26` and `ebs/03` order `SITE_USE` `BILL_TO` first, `primary_flag = 'Y'` first; `ebs/03` runs batch-wide primary preflight (`SITE_USE`, `CONTACT` incl. inactive, `AR_RECEIPT_METHOD`). |
| **C-15** | Permissive `SKIPPED_EXISTS`, `NEW_ADDRESS`, `REUSE_PERSON`, truncation | `ebs/03` adds 10-field normalized `NEW_ADDRESS` match, `REUSE_PERSON` responsibility sync, `lengthb` checks (>40/>50) in `VALIDATE`, and flag/limit comparisons before `SKIPPED_EXISTS`. |
| **C-16** | Page 60 cached `P60_DL_URL`, `max(batch_id)` fallback, `VIEWER` download, wording | `p00060` uses submit `PREPARE_DOWNLOAD_DAT` -> `redirect_url` -> `DOWNLOAD_BATCH_DAT`, fails closed on invalid batch, enforces `@can-edit-or-approve` + `XXCR_ACCESS_AUDIT` (`D-04`); docs wording fixed. |
| **C-17** | Account-level `IBY` payer `org_id`/`org_type` | Eliminated by `D-01`: account-level `PAYMENT_INSTR` rows excluded in `sql/26` and `ebs/03`. |
| **C-18** | R12.2 deployment, FND incompatibilities, `batch_uuid`, post-compile checks | `ebs/01` 127-col assertion, `ebs/04` self + mutual FND incompatibilities, `batch_uuid` in `HEADER.record_ref_code`, post-compile `USER_ERRORS` assertions in `sql/02`, `sql/26`, `ebs/03`. |
| **U-OPUS-1** | China OU `RA_SITE_USES_HZ` `ATTRIBUTE19` context mismatch | `ebs/03` checks `fnd_descr_flex_contexts` for `to_char(target_org_id)` before setting `attribute_category` / `attribute19`. *(Note: `ATTRIBUTE21` `TREX_CN_GTI_TYPE` remains a Phase 1/CN enhancement if China OU needs it.)* |
| **U-OPUS-2** | `JTF_RS_SALESREPS.NAME` nulls & dup `ORA-01427` | `ebs/03` resolves via `jtf_rs_resource_extns_vl` / ambiguity `count(*)` + `min()` checks on Salesrep, Order Type, Price List. |
| **U-OPUS-3** | `Yes_No` constant default `'N'` vs `'No'` | `ebs/04` updated to `default_value => 'No'`. |
| **U-KIMI-1..6** | `DELTA_RETRY` priv escalation, 60-byte overflow, canonicalization, `src_ebs_id_4`, `SAVEPOINT`, `SELECT b.*` | All 6 addressed in `sql/26` (`can_admin_project` on `PTRXI`/`CUTOVER` lineage, `substrb`/byte-safe refs, `clean_field` on `XXCR_EXPORT_LINES`, `src_ebs_id_4` + `expected_*`, `SAVEPOINT`/`ROLLBACK TO`, explicit column selects + `FORALL`). |
| **U-ERGO-1..2** | `party_rec` `PLS-00302` compile errors; non-`BILL_TO` `profile_record` + mandatory `gl_id_rec` | Fixed in `ebs/03` (`l_person.created_by_module` / `application_id`, removed nested `party_rec` assignment, `BILL_TO`-only `profile_record`, mandatory `gl_id_rec` on `BILL_TO`). |

---

## 6. High-Risk `v2` Refactor Surfaces — Where to Probe Hardest

Because `v2` introduced substantial new code (especially `sql/02_xxcr_packages.sql`, rewritten `sql/26_xxcr_phase2_cutover_recon.sql`, expanded `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`, and 4 `.apx` page overlays), reviewers should specifically try to break these high-risk surfaces:

1. **`sql/02_xxcr_packages.sql` (`13,319` lines) — Dynamic DB-Link Refactor Across 9 Remote Routines:**
   - Audit every converted `EXECUTE IMMEDIATE` and `OPEN l_rc FOR` statement for bind-variable count/order mismatches, missing or double-escaped quotes inside `q'[...]'`, unclosed `SYS_REFCURSOR`s in exception paths, and dynamic link allowlist enforcement (`normalize_db_link` / `assert_db_link_exists`).
   - Verify whether any `SELECT ... @adg` or subtle Phase 1 signature drift (`create_project`, `refresh_ou_cache`, `refresh_ebs_ref_lovs`) broke callers on other App 600 pages (`p00005`, `p00040`, `p00050`, `p00090`) in `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\`.
   - Verify the `STATUS = 'A'` profile filter in `extract_project_data` and `catchup_project_data` plus `VAL-100` / `VAL-309` and Excel upload rejection logic (`process_excel_upload`).
2. **`sql/26_xxcr_phase2_cutover_recon.sql` (`2,563` lines) — Upgrade Cleanup Block, `AS OF SCN` & Chunked `reconcile_batch`:**
   - Inspect the anonymous cleanup block (`lines 187–256`) that queries remote DB links at script-deploy time to strip untouched `STATUS = 'I'` inline `BILL_TO` limits: what happens if an old project references a DB link that is unreachable, or if a remote query raises an error during deployment?
   - Inspect `DBMS_FLASHBACK.GET_SYSTEM_CHANGE_NUMBER` (`AS OF SCN`) in `readiness_summary_text` and `generate_export_batch`: check privilege requirements (`EXECUTE` on `DBMS_FLASHBACK` for `GL_ACCOUNTS`), `ORA-01466` right after DDL, and whether `XXCR_EXPORT_LINES` / `XXCR_PROJECTS` queries match all `AS OF SCN` rules.
   - Inspect `reconcile_batch` chunking (`c_chunk_size`), dynamic `IN (...)` / `TABLE(...)` bindings across DB links, status transitions (`STG_LOADED` -> `MISSING_IN_EBS` / `VALUE_MISMATCH` / `UNCONFIRMED_MATCH`), and `DELTA_RETRY` lineage checks.
3. **`ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` (`1,920` lines) — `HEADER` State Machine, Preflight Math & Replay Semantics:**
   - Trace the exact `HEADER.load_status` lifecycle across `VALIDATE` -> `IMPORT` (full success) vs `IMPORT` (partial failure -> `IMPORT_PARTIAL`?) -> `Retry Errors Only = Yes` (`VALIDATE` again or direct `IMPORT`?). Check whether batch-wide primary preflight double-counts or mis-counts already-imported (`IMPORTED` / `SKIPPED_EXISTS`) rows vs live EBS rows during a retry!
   - Verify every EBS R12.2.6 API parameter name/type against `DTRXI4` (`ALL_ARGUMENTS` / `ALL_SOURCE`), especially `ccid()`, `RA_SITE_USES_HZ` DFF handling, `NEW_ADDRESS` 10-field match, `REUSE_PERSON` responsibility reconciliation, `NEW_PERSON` replay idempotency, `ACCT_RELATE`, `AR_RECEIPT_METHOD`, and `IBY_INSTRUMENT`.
   - Verify `ebs/04_xbol_fnd_conc_prog_reg.sql` incompatibility registration calls (`fnd_program.incompatibility`) and parameter types/defaults against `DTRXI4` `FND_PROGRAM` spec.
4. **APEX 26.2 Overlays (`p00000`, `p00001`, `p00010`, `p00060`):**
   - **Page 1 (`p00001-home.apx`):** Check what happens if a user changes `P1_DB_LINK_NAME` on an existing project that already has extracted staging rows from another EBS instance (is switching blocked, warned, or allowed safely?), and verify `P1_NEW_DB_LINK` / `P1_DB_LINK_NAME` wiring into `create_project`, `refresh_ou_cache`, `refresh_ebs_ref_lovs`, and `run-adg-extract`.
   - **Page 10 (`p00010-customers-sites.apx`):** Critically check changing `ACTION_CODE`, `TGT_OVERALL_CREDIT_LIMIT`, and `TGT_TRX_CREDIT_LIMIT` from editable types to `displayOnly` inside Interactive Grids (`customers-ig`, `site-uses-ig`): verify whether `queryOnly: true` / `saveSessionState` / IG DML process (`regionData`) could fail, null out columns, or break row updates when a user edits another column in the same IG row!
   - **Page 60 (`p00060-ebs-cutover-recon.apx`):** Verify `P60_EXPORT_MODE` SQL LOV (`effective_role(p.project_id, :APP_USER) = 'ROLLOUT_ADMIN'`) against `xxcr_security_pkg.can_admin_project` (e.g., global/app admin parity!), verify `PREPARE_DOWNLOAD_DAT` -> `apex_util.redirect_url` -> `DOWNLOAD_BATCH_DAT` session state & checksum (`SSP`) behavior in APEX 26.2, and verify `P60_RECON_FILTER` covers every `recon_status` value in `sql/26`.

---

## 7. Honest Verification Boundary & Requested Reviewer Output Format

### Already Run (Offline Only)
- **Gate 1 (`lint_plsql.py`):** `OK: lint clean across 2 file(s)` (exit `0`) on `ebs/00` & `ebs/03`.
- **Gate 2 (Wire-Contract & Anti-Regression Audit):** `120/120` exact positional/name parity across `ebs/01` (`127` cols), `ebs/02`, and `sql/26`; `0` anti-regression matches.
- **Gate 3 (Offline `SQLcl 26.3 /nolog` `apex validate`):** `Validation successful.` (exit `0`, `0` errors, `0` warnings) on assembled App 600 overlaid with all 5 `.apx` files.
- **Gate 4 (`git status --short`):** `0` modified tracked files in `C:\Dev\Gravity-Apex`.

### NOT Yet Run (Pending Post-Review Deployment Approval — Wave `2E`)
- Zero live PL/SQL compilation on `APEXQ_AWS` or `TTRXI` / `DTRXI4`.
- Zero live `apex import` or APEX Interactive Grid runtime tests.
- Zero live `sqlldr` or `XXCR_EBS_CUST_ROLLOUT_IMP` `VALIDATE`/`IMPORT` runs.

### Requested Output Structure for Your Review File
Please structure `<YourModelName>_App_600_Phase2_v2_Review_2026-12-16.md` as follows:
1. **Audit Metadata & SHA-256 Verification:** List which of the 13 files you read in full, confirm SHA-256 matches, and state which live read-only DB endpoints (if any) you queried.
2. **Overall `v2` Verdict:** `GO FOR TTRXI DRESS REHEARSAL` **or** `HOLD — BLOCKERS REMAIN` (with a 3–5 bullet executive rationale).
3. **Round 1 Closure Audit:** Only list Round 1 findings (`C-01`..`C-18`, `U-*`) that are **`PARTIALLY CLOSED`** or **`STILL BROKEN`** (with exact `file:line` proof). Confirm in one line that all other Round 1 items are verified closed or N/A per `D-01`–`D-04`.
4. **New `v2` Findings (Ranked by Severity: `Blocker` / `High` / `Medium` / `Low`):** For each finding, provide:
   - Exact `file:line` reference
   - Concrete failure mechanism (compile error, runtime exception, data corruption, UI bug, or security bypass)
   - Minimal, lean fix consistent with `D-01`–`D-04`
5. **Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`):** Highest-value runtime scenarios that static code review cannot prove on its own.

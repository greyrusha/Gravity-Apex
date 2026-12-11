# Engineering Handoff — EBS Customer OU Rollout Workbench (`App 600`)

**Phase 1 Status:** Complete & Live | **Application:** Oracle APEX `26.2` (`App 600` / `CUST-ROLLOUT`) | **Phase 2 (EBS Target API Load):** Deferred pending business cleansing & Target OU/BSV sign-off

---

## 1. Environment & Runtime Quick Reference

| Item | Value / Configuration |
| :--- | :--- |
| **APEX Application** | **App `600`** (`Alias: CUST-ROLLOUT`, `Name: EBS Customer OU Rollout Workbench`, `mmdVersion: 26.2.0+3479`) |
| **Runtime URL** | https://awndb010.terex.local:7779/ords/r/gl_accounts/cust-rollout/ (HTTPS only. The session cookie is `Secure`, so an old `http://…:7779` bookmark loops back to the login page) |
| **Authentication** | Central TMS login since 2026-12-03 (`aws-auth-unification/`): `xx_tms_security_pkg.authenticate_ebs` (EBS `AppsLocalLogin.jsp`, 3-strike / 15-minute throttle), app admission = `CUST_ROLLOUT` grant in TMS Administration Console (App 400). Cookie `TMS_APP600`, path `/ords/`, `secure: true`. Users without an `XXCR_APP_USERS` row enter as `VIEWER` |
| **Generative AI** | App AI service `aws-bedrock-gpt-6-1-sol` (workspace default) with explicit D4 data-disclosure consent message (`application.apx`). Optional background duplicate review (`XXCR_AI_PKG`, `sql/15` + `sql/17`) uses AWS Bedrock `us-east-1` (`aws-anthropic-opus-5-5`) on customer/address/tax/credit metadata only (contacts & payment instruments excluded) for Pass 2A (`SQL+AI` second opinion) and Pass 2B (`AI_ONLY` semantic discovery), with append-only audit history in `XXCR_AI_DUP_HISTORY`. |
| **Target Host Database** | AWS Oracle AI Database 26ai (`23.26.1.0.0`) — `AWNDB010.terex.local:1526/QTRXAPX` |
| **SQLcl Connection / Schema** | Saved connection `APEXQ_AWS` · Workspace & Parsing Schema: `GL_ACCOUNTS` |
| **Source EBS System** | Oracle EBS R12.2 Production Data Guard over read-only DB link `@ADG` (`/*+ DRIVING_SITE(...) */` mandatory on every `@ADG` query) |
| **Namespace Isolation** | Strictly standalone `XXCR_*` DB objects and `App 600` — **never** modify `App 500`, `CNV_*`, or `XXDC_*` |
| **Active Project (`PROJECT_ID = 1`)** | `AU_AWP_17001_ROLLOUT` — Source OU `14474` (`Terex Australia Pty Ltd`, Ledger `17001`), Segment 7 filter `^1[0-9]{3}$` (AWP / Aerials `1000–1999`), Target OU `TBD` (`NULL`), Target BSV **`311`**, `SNAPSHOT_REVISION = 1` |
| **Other Projects** | `41` `NL973_CONVERSION` (Source OU `30210`, created 2026-12-03, 6 customers / 8 sites staged) |
| **Provisioned EBS Users** (2026-12-11) | `ARTUR.RUSHEVICH`, `CHRISTIAN.ADERBAUER`, `JOHN.MULROE` (`ROLLOUT_ADMIN`); `CAMERON.BURRY` (`DATA_STEWARD`); `APEX.CONV` (`DATA_STEWARD`, disabled). No `FINANCE_APPROVER` provisioned yet; 0 per-project overrides |

---

## 2. Current Progress (Phase 1 — 100% Complete & Live)

### Live Health & Verification Baseline
- **Database Objects:** `0` invalid `XXCR%` objects; `0` `USER_ERRORS`.
- **APEX Build & Runtime Integrity:** `0` compile errors on `apex import -id 600`; all `29` dynamic SQL queries across App `600` verified clean via `DBMS_SQL.PARSE`.
- **Staged Baseline (`Project 1: AU_AWP_17001_ROLLOUT`, 36-month / 3-year activity window):**
  - `2,142` Customers
  - `8,065` Sites (`1,943` Sales Currencies, `8,010` RPS flags)
  - `9,565` Site Uses (`1,324` AWP-Genie Reps, `3,391` Tax Refs/ABNs, `2,206` Statement Cycles)
  - `11,660` Contacts (`202` Mobiles)
  - `2,865` Multi-Currency Credit Limit rows (`XXCR_STG_PROFILE_AMTS`)
  - `523` OU Account Relationships (`XXCR_STG_ACCT_RELATES`)
  - `48` Masked Payment & Receipt Instrument rows (`XXCR_STG_PAYMENT_INSTR`, `0` raw bank/card PII)
  - Reference Caches: `46` cached EBS OUs (`XXCR_EBS_OU_CACHE`), `2,610` cached EBS LOV rows across 17 domains (`XXCR_EBS_REF_LOVS`)

### Delivered Phase 1 Capabilities
1. **3-Stream `@ADG` Extraction + Tier 1 & Tier 2 API Completeness (`XXCR_ROLLOUT_PKG`):**
   - Extracts Customers, Sites, Site Uses, and Contacts active via 36-month (3-year)/Open AR, Open Sales Orders, or Active Service/Warranty Contracts in a single `/*+ DRIVING_SITE */` pass.
   - `enrich_project_api_data` populates Tier 1 & Tier 2 OU-striped TCA/IBY attributes: `RA_ADDRESSES_HZ` Site DFFs, `RA_SITE_USES_HZ` `AWP - GENIE` Rep DFF (`TGT_AWP_GENIE_REP`), Site `TAX_REFERENCE`, Multi-Currency `HZ_CUST_PROFILE_AMTS`, `HZ_CUST_ACCT_RELATE_ALL`, masked `IBY_EXTERNAL_PAYERS_ALL` / `RA_CUST_RECEIPT_METHODS`, Mobile/Fax `HZ_CONTACT_POINTS`, and sibling `STMTS`/`DUN`/`LEGAL` site uses.
2. **Multi-Project Concurrency & SoD Security (`XXCR_SECURITY_PKG`, `Page 0`, `Page 1`, `Page 80`):**
   - Concurrent project workspace switching via global `P0_PROJECT_ID` switcher.
   - EBS credential login via the central TMS package `xx_tms_security_pkg.authenticate_ebs` (App 400 governs `CUST_ROLLOUT` admission and the EBS endpoint; 3-strike / 15-minute throttle; no passwords or tokens stored). Before 2026-12-03 App 600 had its own `AppsLocalLogin.jsp` client in `XXCR_SECURITY_PKG` (`save_ebs_origin` now raises -20535).
   - 4-role Maker-Checker Segregation of Duties (`ROLLOUT_ADMIN`, `FINANCE_APPROVER`, `DATA_STEWARD`, `VIEWER`), per-project role overrides (`XXCR_PROJECT_ACCESS`), anti-lockout admin guard, and `XXCR_ACCESS_AUDIT` trail.
3. **Read-Only Online Inspection & 4-Stage Validation (`Page 10`, `Page 40`, `Page 50`):**
   - Pages `10` (Tabs 1–7) and `40` are 100% read-only online (`Page 15` inline edit drawer retired to a clean redirect to Page `10`) so business cleansing never drifts out of sync with Excel.
   - All writes go through validated Excel round-trips (Workbook 1 & Workbook 2) with all 7 pre-save row validators (`validate_cust_row`..`validate_payment_instr_row`), `BIU` triggers + hard `CHECK` constraints, and 4-stage `validate_project` (`VAL-101..VAL-404`) with Finance Checker `ACK_YN` warning sign-off (conditional read-only on non-`WARNING` rows).
4. **Two-Workbook Excel Architecture (`Workbook 1` Duplicate Review + `Workbook 2` Master Data Cleansing):**
   - **Workbook 1 (`Page 40` — Duplicate Review `.xlsx`):** Unified read-only SQL + optional AWS Bedrock Opus 5.5 (`Pass 2A SQL+AI` + `Pass 2B AI_ONLY`) inspection grid + 5-sheet Duplicate Review `.xlsx` (`0_Dup_Summary` with `B1`/`B2` revision guard, `1_Customer_Duplicates`, `2_Address_SiteUse_Duplicates`, `3_Contact_Duplicates`, `_Dup_LOVs`) with safe pre-populated defaults (`3,793` verbatim contact clones -> `EXCLUDE_DUPLICATE`, `185` distinct contacts -> `KEEP_BOTH`) and reversible merge (`process_dup_review_upload`), replacing the legacy 1-click Auto-Exclude button.
   - **Workbook 2 (`Page 10` — Customer Master Workbook `.xlsx`):** 9-sheet ECMA-376 OpenXML workbook (`0_Rollout_Summary` `B1`/`B2`, Tabs `1`–`7` exporting both `Include = Y` and `Include = N` with true flags, `Exclusion Status`, and all 4 GL accounts including `Freight GL Account`, plus OU-scoped deduplicated `9_EBS_LOVs` with dynamic `$2:$<N>` ranges and `showErrorMessage="1"`), parsed via fail-closed `APEX_DATA_PARSER` (`process_excel_upload`, `ORA-20544`/`ORA-20401`/`ORA-20547`) with row-level savepoint validation and zero-delta untouched re-upload parity.

---

## 3. Key Architectural Decisions & EBS R12.2 TCA Rules

1. **OU Credit Profiles Reside on `BILL_TO` Site Uses:** In Terex Multi-OU EBS (`HZ_CUSTOMER_PROFILES` / `HZ_CUST_PROFILE_AMTS`), account-level rows (`SITE_USE_ID IS NULL`) hold global `0.01` / `1` placeholders, whereas Operating-Unit credit limits, profile classes, collectors, statement cycles, AutoCash/grouping rules, and fallback payment terms live on **`BILL_TO` Site-Use rows (`SITE_USE_ID = HZ_CUST_SITE_USES_ALL.SITE_USE_ID`)**.
2. **`MACHINES` vs. `AFTERMARKET` Account Split Protection:** Distinct `HZ_CUST_ACCOUNTS.ACCOUNT_NAME` business streams (`MACHINES` for Capital vs. `AFTERMARKET` for Parts & Service) are intentional splits—even under separate `PARTY_ID`s—and are never collapsed as duplicates.
3. **Shared `HZ_LOCATIONS` Protection (`REUSE_PARTY_SITE` -> `NEW_ADDRESS`):** Staged sites start in `REUSE_PARTY_SITE` mode with a baseline SHA-256 address hash (`SRC_ADDR_HASH`). If any street/city/state/postal/country column is modified, `XXCR_STG_SITES_BIU_TRG` automatically switches `ADDRESS_MODE` to `NEW_ADDRESS` so shared source OU locations are never altered in place.
4. **Flexible `TBD` Target OU / Target BSV Early Cleansing:** `XXCR_PROJECTS` allows `NULL` Target OU and Target BSV during extraction, deduplication, and Excel cleansing; Stage-3 Target OU/BSV COA validations activate once target values are saved.
5. **Masked-Only `IBY` Payment Instruments:** `XXCR_STG_PAYMENT_INSTR` stores only masked bank/card strings (`MASKED_BANK_ACCOUNT_NUM`, `MASKED_CC_NUMBER`) and assignment metadata—never raw bank account or credit card numbers.
6. **Intentional Exclusion of Tier 3 Global TCA & `ZX` Tax Profiles:** `ZX_PARTY_TAX_PROFILE`, `ZX_REGISTRATIONS`, and `RA_CUSTOMERS_HZ` account header DFFs are excluded from staging because `EXTEND_OU` + `REUSE_PARTY_SITE` automatically share global `PARTY_ID` / `PARTY_SITE_ID` / `CUST_ACCOUNT_ID` setups (documented in `Page 90: About This App`).
7. **Session Cookie & EBS Auth (updated 2026-12-10):** ORDS on `:7779` is now HTTPS, and all five TMS apps (115/128/300/400/600) use a `Secure` cookie (`TMS_APP600`, path `/ords/`). Outbound EBS validation (`^https://` `AppsLocalLogin.jsp`, `X-Service: AuthenticateUser` / `logout`) lives in `XX_TMS_SECURITY_PKG`. The earlier "omit `secure: true`" rule applies only if a site is reached over plain `http://`.

---

## 4. Open Bugs, Operational Guardrails & Deferred Phase-2 Backlog

### Open Runtime Bugs (re-review 2026-12-10: [app600_review_v4.md](applications/cust-rollout/app600_review_v4.md))
- **B1 (fixed, deployed 2026-12-10):** the 2026-12-01 36-month deploy compiled the unsynced `sql/02`, which silently dropped the Wave 4 package fixes (edit-history maker-checker, NLS-safe `parse_num_clean`). Re-applied by [sql/13_xxcr_wave4_reapply.sql](sql/13_xxcr_wave4_reapply.sql); `sql/02` is synced to live.
- **B2 (fixed, deployed 2026-12-10):** `XXCR_ROLLOUT_PKG` body was INVALID after the 2026-12-03 security spec recompile; `sql/13` recompiled it.
- **B3 (fixed 2026-12-10):** the repo app files and `sql/04` were behind live (TMS auth, page 80, genAI). Both now match the live export / `user_source`, including `workspace-components/` (Bedrock service + credential stub, no secret).
- **B4 (fixed, deployed 2026-12-10 18:50):** a per-project override could exceed the user's global role after a demotion. Fix: [sql/14_xxcr_sec_role_cap.sql](sql/14_xxcr_sec_role_cap.sql).
- **B5 (fixed, deployed 2026-12-10):** Page 1 "Create Project" showed a raw ORA-20410 on blank fields. Fix: 3 `itemIsNotNull` validations (`whenButtonPressed: @btn-create-project`) in `pages/p00001-home.apx`. `apex validate` passes.
- **B7 (fixed, deployed 2026-12-10):** Page 80 showed raw ORA-20521 / ORA-20524 when Save was clicked with an empty username, project or user. It now has 4 button-scoped validations and required labels, and the help text describes the TMS login. See [app600_review_v4.md](applications/cust-rollout/app600_review_v4.md) §5.
- Earlier resolved issues:
  - `Page 15` immediate auto-close on open &rarr; fixed by explicit `fireOnInit: false` on `act-cancel` and `Page 10` refresh actions.
  - `Page 90` render crash & navigation freeze &rarr; fixed `ORA-00904: "ENABLED_FLAG"` to `XXCR_EBS_REF_LOVS.ACTIVE_YN` and set all 7 columns on `live-dict-ig` to `displayOnly`.
  - `Page 15` invalid column identifier &rarr; fixed `TGT_DFF_AWP_GENIE_REP` to `TGT_AWP_GENIE_REP`.
  - `Page 80` per-project role override save/display &rarr; added auto-load of `XXCR_PROJECT_ACCESS`, enhanced `P80_ACC_USERNAME` LOV (`having count(*) > 0`), updated `XXCR_SECURITY_PKG.resolve_active_project` fallback for null `P0_PROJECT_ID`, and aligned `Page 1` Extract button to `@can-admin-project`.

### Compile Status
- **0 Errors / 0 Warnings:** App `600` in [applications/cust-rollout/cust-rollout](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx) now uses canonical per-LOV files under `shared-components/lovs/` (`boolean.apx` + 22 `lov-*.apx` files) with the legacy empty `lovs.apx` placeholder retired, resulting in **0 errors and 0 warnings** (`Validation successful.`) on `apex validate`.

### Mandatory Development & Deployment Guardrails
1. **SQLcl Connection for `apex import`:** Always connect via `sqlcl_run('conn -name APEXQ_AWS')` — **never** use the MCP `connect` tool before `apex import`, as it forces JDBC `autoCommit = true` (`ORA-17274`).
2. **APEXlang Dynamic Actions:** Always declare `fireOnInit: false` explicitly on `cancelDialog`, `closeDialog`, `refresh`, and click actions (omitting it defaults `EXECUTE_ON_PAGE_INIT` to `'Yes'`).
3. **Interactive Grid Read-Only Columns:** Always set `type: displayOnly` alongside `queryOnly: true`, keep `allowedOperations: [ update ]`, and pair `whereClause` with `type: tableView`.
4. **Local Shell Restriction:** PowerShell (`run_command`) is blocked by Windows OS policy in this workspace; use `read_file` / `write_file` / `edit_file` and `sqlcl` MCP tools exclusively.
5. **Deploy PL/SQL from the live body:** before compiling any `XXCR_*` package, diff the repo file against live `USER_SOURCE` (B1 happened because `sql/02` was stale). Pending changes go in numbered scripts (`sql/13`, `sql/14`, …); after deploying one, sync `sql/02` / `sql/04` again. Dump source with a line marker (`'#'||text`), because a plain SQLcl `spool` drops blank lines.

### Deferred Phase-2 Items & Business Triage
1. **Target EBS R12.2 TCA/IBY Public API Execution Engine:** Calling `HZ_CUST_ACCOUNT_V2PUB`, `HZ_CUST_ACCOUNT_SITE_V2PUB`, `HZ_CUSTOMER_PROFILE_V2PUB`, `HZ_CUST_ACCOUNT_ROLE_V2PUB`, `HZ_CONTACT_POINT_V2PUB`, and `IBY_FNDCPT_SETUP_PUB` to create Target OU records is deferred until Target OU/BSV setup and business cleansing complete.
2. **Online Editing Retired (`Page 15`):** Modal drawer `Page 15` is retired (redirects cleanly to `Page 10`); all 7 staging entities (`Tabs 1–7`) are inspected read-only online and edited exclusively via Workbook 1 (Duplicates, Page 40) and Workbook 2 (Master Data, Page 10).
3. **Cutover Review for Manual `NEW_ACCT` / `NEW_ADDRESS` Rows:** Any row manually switched from `EXTEND_OU` / `REUSE_PARTY_SITE` to `NEW_ACCT` or `NEW_ADDRESS` requires manual `ZX` Party/Site Tax Profile and account-header review at cutover.
4. **Project `1` Business Cleansing Backlog:** `4,778` open duplicate candidates (`Page 40`) and `4,845` validation rows (`18` errors, `849` warnings, `3,978` info on `Page 50`) await Data Steward / Finance Approver triage and Target OU/BSV assignment.

---

## 5. Exact Repository File Paths

### Governance & Workspace Rules
| File | Purpose |
| :--- | :--- |
| [AGENTS.md](file:///C:/Dev/Gravity-Apex/AGENTS.md) | Root APEX `26.2` & EBS development governance rules |
| [ebs-tca-rollout.md](file:///C:/Dev/Gravity-Apex/.agents/rules/ebs-tca-rollout.md) | Codified Terex Multi-OU TCA & APEXlang `26.x` / SQLcl traps (Rules `1`–`6`) |
| [blitz-environment.md](file:///C:/Dev/Gravity-Apex/.claude/rules/blitz-environment.md) | Blitz Report EBS instance connection template (`.claude/rules/` & `.agents/rules/`) |
| [.gitignore](file:///C:/Dev/Gravity-Apex/.gitignore) | Repository ignores for OS/editor/log/temp/env/scratch artifacts |

### Database DDL & PL/SQL (`sql/`)
| File | Purpose |
| :--- | :--- |
| [01_xxcr_tables.sql](file:///C:/Dev/Gravity-Apex/sql/01_xxcr_tables.sql) | Baseline DDL for all `XXCR_*` project, staging, duplicate, validation, Excel delta, and security tables |
| [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql) | Core engine `XXCR_ROLLOUT_PKG` (`@ADG` extraction, enrichment, LOV cache, blocked/set-based dedup & delta sync, 4-stage validation, 7 row validators, Workbook 1 & Workbook 2 OpenXML generators & fail-closed importers) **Synced to live 2026-12-11** (includes Consolidated Waves 1–4 / `sql/16`–`sql/19`) |
| [03_xxcr_site_activity_dups.sql](file:///C:/Dev/Gravity-Apex/sql/03_xxcr_site_activity_dups.sql) | Migration adding Site / Site-Use Open AR, 24m AR counts, Open SO counts, `DUP_ROLE`, and `DUP_COUNT` |
| [04_xxcr_multi_project_and_security.sql](file:///C:/Dev/Gravity-Apex/sql/04_xxcr_multi_project_and_security.sql) | `XXCR_SECURITY_PKG` & security tables (TMS-delegating App 400 auth, 4-role SoD lattice meet, strict `resolve_active_project`, anti-lockout TMS check, no-`@` username validation, audit) **Synced to live 2026-12-11** (includes `sql/16` & `sql/19`) |
| [05_xxcr_lovs_and_constraints.sql](file:///C:/Dev/Gravity-Apex/sql/05_xxcr_lovs_and_constraints.sql) | `XXCR_EBS_REF_LOVS` cache table, data normalization, `CHECK` constraints, and `BIU` validation triggers |
| [06_xxcr_api_completeness_tier1_tier2.sql](file:///C:/Dev/Gravity-Apex/sql/06_xxcr_api_completeness_tier1_tier2.sql) | Tier 1 & Tier 2 TCA/IBY columns, child tables (`XXCR_STG_PROFILE_AMTS`, `XXCR_STG_ACCT_RELATES`, `XXCR_STG_PAYMENT_INSTR`), constraints, and triggers |
| [07_xxcr_wave1_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/07_xxcr_wave1_hardening.sql) | Wave 1 hardening: `XXCR_CTX_PKG` system-update isolation, `USER_UPDATED_BY`/`USER_UPDATED_AT` on 7 staging tables & `BIU` triggers, SoD constraint (`XXCR_PROJ_ACC_ROLE_CK`) & `APEX.CONV` override removal |
| [08_xxcr_wave2_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/08_xxcr_wave2_hardening.sql) | Wave 2 hardening (`M5`): non-destructive `TGT_REUSE_PARTY_SITE_ID` and `TGT_REUSE_LOCATION_ID` columns on `XXCR_STG_SITES` |
| [09_xxcr_wave3_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/09_xxcr_wave3_hardening.sql) | Wave 3 hardening (`H4` & `M3`): `XXCR_EBS_REF_LOVS_IX2` OU index and `XXCR_GL_VAL_WORK` work table for set-based Target COA/CVR validation |
| [10_xxcr_wave35_polish.sql](file:///C:/Dev/Gravity-Apex/sql/10_xxcr_wave35_polish.sql) | Wave 3.5 polish (`R8`): converts `XXCR_GL_VAL_WORK` to an `ON COMMIT DELETE ROWS` global temporary table |
| [11_xxcr_36m_window.sql](file:///C:/Dev/Gravity-Apex/sql/11_xxcr_36m_window.sql) | Expands `XXCR_PROJECTS.FILTER_ACTIVE_MONTHS` default and existing projects from `24` (2 years) to `36` months (3 years) |
| [12_xxcr_apps_local_login.sql](file:///C:/Dev/Gravity-Apex/sql/12_xxcr_apps_local_login.sql) | Updates `XXCR_SEC_CONFIG_CK2` and sets App `600` `EBS_ORIGIN` to `https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp` |
| [13_xxcr_wave4_reapply.sql](file:///C:/Dev/Gravity-Apex/sql/13_xxcr_wave4_reapply.sql) | B1/B2: re-applies Wave 4 package fixes onto the 36-month body. **Deployed 2026-12-10 18:20** (rollback: `applications/cust-rollout/db/xxcr_rollout_pkg_body_aws_20261210_pre_reapply.sql`) |
| [14_xxcr_sec_role_cap.sql](file:///C:/Dev/Gravity-Apex/sql/14_xxcr_sec_role_cap.sql) | B4: caps per-project overrides at the global role (`effective_role` + `save_user`). **Deployed 2026-12-10 18:50** (rollback: `applications/cust-rollout/db/xxcr_security_pkg_body_aws_20261210_pre_b4.sql`) |
| [15_xxcr_ai_dup_review.sql](file:///C:/Dev/Gravity-Apex/sql/15_xxcr_ai_dup_review.sql) | Optional AWS Bedrock (Opus 5.5) AI duplicate engine (`XXCR_AI_PKG`, `XXCR_AI_DUP_SUGGESTIONS`, `XXCR_AI_DUP_HISTORY`): Pass 2A (`SQL+AI`) + Pass 2B (`AI_ONLY`), `-20610`/`-20611` guards, AL32UTF8-safe balanced JSON parser, opposite-side `MACHINES`/`AFTERMARKET` guard, autonomous `start_review_jobs`. **Synced to live 2026-12-11** |
| [16_xxcr_wave5_security_and_integrity.sql](file:///C:/Dev/Gravity-Apex/sql/16_xxcr_wave5_security_and_integrity.sql) | Consolidated Wave 1 (2026-12-11): 4-role SoD lattice (`-20546`), TMS anti-lockout (`-20523`), dedicated `EXCLUDED_REASON`/`AUTO_EXCLUDED_BY`/`SNAPSHOT_REVISION`, `NEW_ACCT` unique index, 13 FK indexes, `VAL-304`/`VAL-305` rollup, `XXCR_STG_EDIT_LOG` clean no-op trigger guard |
| [17_xxcr_wave6_dedup_workbook_and_ai.sql](file:///C:/Dev/Gravity-Apex/sql/17_xxcr_wave6_dedup_workbook_and_ai.sql) | Consolidated Wave 2 (2026-12-11): `XXCR_DUP_IMPORTS` + `XXCR_AI_DUP_HISTORY` + `XXCR_DUPLICATES` extensions, exact-first dedup ranking, Workbook 1 generator/reversible merge (`generate_dup_review_xlsx`/`process_dup_review_upload`), Pass 2A/2B `XXCR_AI_PKG` hardening |
| [18_xxcr_wave7_master_excel_gl_and_perf.sql](file:///C:/Dev/Gravity-Apex/sql/18_xxcr_wave7_master_excel_gl_and_perf.sql) | Consolidated Wave 3 (2026-12-11): Workbook 2 redesign (both `Y`/`N` rows, `Exclusion Status`, `Freight GL Account`, OU-scoped `9_EBS_LOVs` with dynamic ranges, fail-closed `-20544`/`-20547`), `get_balancing_segment_num` cache + `-20540`, `VAL-302` 4-GL coverage, set-based `sync_deltas` (2.0x faster) & lossless blocked `find_duplicates` (2.7x faster) |
| [19_xxcr_wave8_ux_audit_and_docs.sql](file:///C:/Dev/Gravity-Apex/sql/19_xxcr_wave8_ux_audit_and_docs.sql) | Consolidated Wave 4 (2026-12-11): no-`@` username validation, `is_valid_regex` & BSV format guards (`-20548`/`-20549`), no-op `acknowledge_warning` suppression, case-insensitive `apply_mapping_rules`, operational audit events (`EXTRACT_COMPLETED`/`TARGET_SCOPE_UPDATED`/`BULK_REMAP_APPLIED`), and `COMMENT ON TABLE` across all 26 `XXCR_*` tables |
| [20_xxcr_clear_and_delete_extract.sql](file:///C:/Dev/Gravity-Apex/sql/20_xxcr_clear_and_delete_extract.sql) | Extract & Project Lifecycle Controls (2026-12-11): adds `clear_project_extract` (`EXTRACT_CLEARED`) and `delete_project` (`PROJECT_DELETED`) with `ROLLOUT_ADMIN` checks, running-AI-job guard (`-20609`), work-loss guard (`-20530`), and last-project guard (`-20550`), wired to Page 1 confirmation buttons |

### Oracle APEX `26.2` Application `600` (`applications/cust-rollout/cust-rollout/`)
| File | Purpose |
| :--- | :--- |
| [apexlang.json](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/.apex/apexlang.json) | APEXlang metadata (`mmdVersion: 26.2.0+3479`) |
| [application.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx) | Root App `600` (`CUST-ROLLOUT`) definition |
| [default.json](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/deployments/default.json) | Deployment configuration (`GL_ACCOUNTS` workspace, App `600`, parsing schema `GL_ACCOUNTS`) |
| [page-groups.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/page-groups.apx) | Application page group definitions (`Administration`) |
| [authentications.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/authentications.apx) | `@ebs-credentials` scheme (`xx_tms_security_pkg.authenticate_ebs`) & `TMS_APP600` secure cookie, path `/ords/` |
| [authorizations.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/authorizations.apx) | `7` `always`-evaluated SoD & project-scoped authorization schemes (`@can-view-project`, `@can-edit-data`, `@can-approve-finance`, `@can-edit-or-approve`, `@can-admin-project`, `@rollout-admin`, `@application-access`; duplicate `@administration-rights` retired) |
| [breadcrumb.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/breadcrumbs/breadcrumb.apx) | Shared navigation breadcrumb definition |
| [build-options.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/build-options.apx) | Application build options (`Commented Out`) |
| [component-settings.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/component-settings.apx) | Application-level component & item settings |
| [navigation-menu.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lists/navigation-menu.apx) | Top-level left sidebar navigation menu |
| [navigation-bar.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lists/navigation-bar.apx) | Header navigation bar (user badge, About link, Sign Out) |
| [boolean.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lovs/boolean.apx) | Standard `BOOLEAN` Yes/No shared LOV |
| [lov-yn.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lovs/lov-yn.apx) | `INCLUDE_YN` LOV (plus 21 sibling `lov-*.apx` static and `XXCR_EBS_REF_LOVS` domain LOV files under `shared-components/lovs/`) |
| [static-files.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/static-files.apx) | App icon static file manifest (`icons/app-icon-*.png`) |
| [theme.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/themes/universal-theme/theme.apx) | Universal Theme (`42`) configuration |
| [supporting-objects.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/supporting-objects/supporting-objects.apx) | Supporting objects manifest |
| [p00000-global-page.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00000-global-page.apx) | Global `P0_PROJECT_ID` active project & SoD role switcher (`Pages 1, 10, 40, 50`) |
| [p00001-home.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00001-home.apx) | `1. Scope, Extract & Remap` (multi-project KPIs, TBD Target OU/BSV, `@ADG` extract, `Clear Extract Data`, `Delete Conversion Project`, bulk remapping) |
| [p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx) | `2. Customer Master Workbench` (Read-Only Tabs 1–7 with `EXCLUDED_REASON` & 4 GL columns + Tab 8 Workbook 2 Upload, Stale-Revision Override & Delta Audit) |
| [p00015-edit-record.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00015-edit-record.apx) | Retired inline edit drawer (clean `beforeHeader` redirect to `Page 10`) |
| [p00020-site-uses-contacts.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00020-site-uses-contacts.apx) | Legacy bookmark redirect to unified `Page 10` |
| [p00030-excel-roundtrip.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00030-excel-roundtrip.apx) | Legacy bookmark redirect to unified `Page 10` |
| [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx) | `3. Find Duplicates` (Unified Read-Only SQL/SQL+AI/AI_ONLY Grid, Optional Bedrock AI Scan with D4 confirm, Workbook 1 Download & Reversible Merge Upload) |
| [p00050-validation-phase.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00050-validation-phase.apx) | `4. Validation & Triage` (4-stage findings, conditional read-only `ACK_YN` on non-`WARNING` rows, Finance Checker sign-off & Admin Break-Glass override) |
| [p00080-security-admin.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00080-security-admin.apx) | `5. Security, Roles & SoD` (EBS user roles with `[Unusable — No App 400 Access]` labels, SoD lattice overrides, Two-Workbook SoD matrix, unified `XXCR_ACCESS_AUDIT` + `XX_TMS_ADMIN_AUDIT` Tab 4 trail) |
| [p00090-about.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00090-about.apx) | `About This App` (7-tab Two-Workbook SOP, COA Segment 7 vs dynamic BSV guide, `VAL-101..VAL-404` rulebook, central App 400 TMS auth guide, live 17-table project-scoped dictionary) |
| [p09999-login.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p09999-login.apx) | `Login Page` (TMS (Windows) username / password, optional Remember username) |
| `workspace-components/` | Exported with the app since 2026-12-10: `aws-bedrock-gpt-6-1-sol` Generative AI service + its credential stub (no secret) |

---

## 6. Remediation Progress ([app600_remediation_plan_v2.md](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/app600_remediation_plan_v2.md))

- **Wave 1 (Data-Loss & Security Hardening) — Complete & Verified on `APEXQ_AWS` (`App 600`):**
  - **Pre-Wave Backups (`C9`):** Created `XXCR_PROJECT_ACCESS_BK_20261129` (`1` row), `XXCR_VAL_ERRORS_BK_20261129` (`4,504` rows), and `applications/cust-rollout/db/f600.sql`.
  - **`W1-0` (`XXCR_CTX_PKG` & User Audit Columns):** Added `USER_UPDATED_BY`/`USER_UPDATED_AT` across all 7 `XXCR_STG_*` tables and `BIU` triggers; guarded `XXCR_ROLLOUT_PKG` system passes via `begin_system_update`/`end_system_update`.
  - **`H1` (Preserve Warning Acks):** `validate_project` preserves existing `ACK_YN`/`ACK_BY`/`ACK_AT` across re-validation.
  - **`H2` (Re-Extract Data-Loss Guard):** `extract_project_data` raises `ORA-20530` when user edits, duplicate resolutions, or warning acks exist unless `p_force_discard_yn = 'Y'`; Page 1 displays work snapshot (`P1_WORK_SUMMARY`), discard checkbox (`P1_FORCE_DISCARD_YN`), and confirmation dynamic action (`da-confirm-extract`).
  - **`H3` (SoD & Maker-Checker):** Removed `APEX.CONV` Project `1` `ROLLOUT_ADMIN` override; restricted `XXCR_PROJ_ACC_ROLE_CK` to `FINANCE_APPROVER`/`DATA_STEWARD`/`VIEWER`; enforced `ORA-20534` on role escalation, row-level Maker-Checker (`ORA-20536`) + `FINANCE_APPROVER` project-wide edit block, and audited `ROLLOUT_ADMIN` break-glass `p_admin_override_yn` (wired on Page `80` and, in Wave 3.5, via Page `50` `P50_ADMIN_OVERRIDE_YN`).
  - **`M6` (Auth Anti-Lockout):** `XXCR_SECURITY_PKG.save_ebs_origin` enforces `ORA-20531` against disabling auth; Page 80 removed disable option.
  - **`M1` (Batch Dedup Perf):** Added `p_rescan` parameter to `resolve_duplicate` and removed redundant per-save `cascade_exclusions` calls on Pages 10, 15, and 40.
  - **`W1-6` (`H5` Excel Upload Fixes):** Autonomous `FAILED` status/error logging on exceptions (`mark_import_failed`), `nvl(...)` blank preservation, and invalid numeric `'ERROR'` delta handling in `process_excel_upload`.
- **Wave 2 (Excel Round-Trip, Cleansing Correctness & Low Tidy-Ups) — Complete & Verified on `APEXQ_AWS` (`App 600`):**
  - **`H5` (Full Round-Trip Hardening):** Standardized blank-cell preservation and `#CLEAR#` nulling via `resolve_cell`/`resolve_num_cell`/`resolve_yn_cell` across all 7 entity branches; skipped `get_xlsx_worksheets` on `.csv` uploads and filtered `.xlsx` sheets by `p_target_sheet`; added `log_delta` on `MULTI_CURR`, `ACCT_RELATES`, and `PAYMENT_INSTR`; added per-row exception handler logging `ERROR` (`applied_yn = 'N'`) to `XXCR_XLS_DELTAS` and reporting `'APPLIED_WITH_ERRORS'`.
  - **`M2` (De-Noise `VAL-402`):** Split `3,844` open `CONTACT` duplicates into informational `VAL-404` (`INFO`), reducing `VAL-402` warnings on `Project 1` from `4,468` to `624`, and excluded `INFO` rows from `xxcr_stg_contacts.val_error_count`.
  - **`M4` (`cascade_exclusions` Part A Restore):** Added Part A restore `UPDATE`s keyed on `[AUTO-EXCLUDED: Account]` for `xxcr_stg_profile_amts`, `xxcr_stg_acct_relates`, and `xxcr_stg_payment_instr`.
  - **`M5` (Non-Destructive `REUSE_EXISTING` Lineage):** Added `TGT_REUSE_PARTY_SITE_ID` and `TGT_REUSE_LOCATION_ID` to `XXCR_STG_SITES` ([08_xxcr_wave2_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/08_xxcr_wave2_hardening.sql)); preserved `src_party_site_id`/`src_location_id` in `resolve_duplicate`, copied survivor address + hash, and updated `sync_deltas` (`coalesce(tgt_reuse_party_site_id, src_party_site_id)`).
  - **`L1`–`L6` (Low Tidy-Ups):** Added `tgt_trx_credit_limit` delta (`Order Limit; `) in `sync_deltas` (`L1`); gated `seed_default_project` behind `is_admin` on Page 1 (`L2`); added `P15_UPDATED_AT` optimistic lock check (`ORA-20532`) on Page 15 (`L3`); added deterministic `order by` to `effective_role(null)` (`L4`); switched App `600` authorization schemes to `perPageView` (`L5`); validated `create_project` code/name length (`ORA-20533`, `L6`).
- **Wave 3 (Target OU/COA Validation & Cookie Hygiene) — Complete & Verified on `APEXQ_AWS` (`App 600`):**
  - **`H4` (OU-Aware Reference LOV Cache & `VAL-304`):** Populated `XXCR_EBS_REF_LOVS.ORG_ID` in `refresh_ebs_ref_lovs` for `WAREHOUSE`, `ORDER_TYPE`, `TAX_CODE` (via `zx_rates_b`/`zx_subscription_details`/`zx_party_tax_profile` `OU`), and `RECEIPT_METHOD` (via `ar_receipt_method_accounts_all.org_id`); indexed `(domain_code, org_id, upper(return_value))`; updated `lov_exists`, `validate_cust_row`, `validate_site_use_row`, and shared LOVs (`lov-ebs-order-types.apx`, `lov-ebs-warehouses.apx`, `lov-ebs-tax-codes.apx`, `lov-ebs-receipt-methods.apx`) to filter by effective OU `coalesce(tgt_org_id, src_org_id)`; added `VAL-304` check in `validate_project`.
  - **`M3` (Dynamic `GL_BALANCING` & Set-Based COA/CVR Validation `VAL-306`):** Added `get_balancing_segment_num` and `get_gl_segment` (`fnd_segment_attribute_values@adg`), generalized `remap_gl_bsv`/`update_target_scope`/`apply_mapping_rules`/`bulk_manipulate_data`/`VAL-302` to use the actual COA balancing segment, and added set-based Target COA `VAL-306` validation (`XXCR_GL_VAL_WORK` + `gl_code_combinations@adg` + `fnd_flex_values@adg` + `fnd_flex_validation_rules@adg`/`fnd_flex_validation_rule_lines@adg` + `dynamic_inserts_allowed_flag`).
  - **`M7` (Cookie Path & Dev Toolbar Hygiene):** Cleared custom `/ords/` `cookiePath` in `authentications.apx` (default path, `XXCR_APP600`) and set `availability { status: available }` in `application.apx` to disable Developer Toolbar (`COOKIE_SECURE = 'N'` remains deferred until ORDS `:7779` moves to HTTPS/TLS per D3).
- **Wave 3.5 (Post-Re-Review Polish from [app600_review_v2.md](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/app600_review_v2.md)) — Complete & Verified on `APEXQ_AWS` (`App 600`):**
  - **`R1` (Multi-Row IG Warning Acknowledgements):** Extracted lightweight `refresh_val_rollup` in `XXCR_ROLLOUT_PKG`, added `p_revalidate in boolean default true` to `acknowledge_warning`, and updated Page `50` (`save-val-errors-ig` passes `false`; `run-validation-actions` calls `refresh_val_rollup` once per IG Save / `ACK_ALL_WARNINGS`) so saving multiple ticked rows keeps `error_id`s intact.
  - **`R2` (Scope/BSV Non-Lockout & Page `1` Bulk Split):** Wrapped `update_target_scope` and the BSV remap branch of `bulk_manipulate_data` in `begin_system_update`/`end_system_update`; split Page `1` into `Step 2A: Bulk GL Balancing Segment (BSV) Remap` (`@can-approve-finance`) and `Step 2B: Bulk Operational Defaults` (`@can-edit-data`), keeping bulk payment term / warehouse / order type edits stamped for Maker-Checker.
  - **`R3` (Strict Multi-Project Authorization):** Added `p_fallback_yn in varchar2 default 'N'` to `XXCR_SECURITY_PKG.resolve_active_project` so explicit unauthorized `p_project_id` checks (`can_*` schemes & action processes) return `NULL`/`FALSE`, restricting fallback to `beforeHeader` page-load resolvers (`'Y'`).
  - **`R4` & `R5` (Excel Savepoint & Supersede):** Added `savepoint xxcr_xls_row_sp` / `rollback to xxcr_xls_row_sp` per row in `process_excel_upload`, expanded `extract_project_data` supersede filter to `('APPLIED', 'APPLIED_WITH_ERRORS')`, and documented update-only semantics (`new_rows_added = 0`).
  - **`R6` (Admin Break-Glass Checkbox):** Added `@rollout-admin`-only `P50_ADMIN_OVERRIDE_YN` checkbox on Page `50` wired to `save-val-errors-ig` and `ACK_ALL_WARNINGS` (auto-reset to `'N'`).
  - **`R7` (`xxcr_ctx_pkg` Depth Safety):** Added `l_began boolean` guards in `extract_project_data`, `validate_project`, `refresh_val_rollup`, `update_target_scope`, and `bulk_manipulate_data`, plus `xxcr_ctx_pkg.reset_system_update;` in `application.apx` `databaseSession` (`initPlsqlCode` & `cleanupPlsqlCode`).
  - **`R8` & `R9` (`XXCR_GL_VAL_WORK` GTT & Workbook Instructions):** Converted `XXCR_GL_VAL_WORK` to an `ON COMMIT DELETE ROWS` GTT ([10_xxcr_wave35_polish.sql](file:///C:/Dev/Gravity-Apex/sql/10_xxcr_wave35_polish.sql)), verified `VAL-306` over `@ADG`, and updated `0_Rollout_Summary` in `generate_connected_xlsx` to document blank = keep, `#CLEAR#` = set `NULL`, and update-only upload behavior (referencing `Tab 8`).
  - **All Remediation Waves (`Wave 1`–`Wave 3.5`) Complete.**
- **Re-review #4 (2026-12-10, [app600_review_v4.md](applications/cust-rollout/app600_review_v4.md)):** B1/B2 fixed and deployed (`sql/13`), B3 repo synced to live, B4 (`sql/14`) and B5 (page 1 validations) deployed and verified, B6 this handoff refreshed. AI proposals ranked in §3 of the review.
- **Consolidated Remediation Waves 1–4 (`Waves 5–8`, 2026-12-11, [app600_remediation_plan_v3.md](applications/cust-rollout/app600_remediation_plan_v3.md)) — Complete & Verified on `APEXQ_AWS` (`App 600`):**
  - **Pre-Wave Backup:** Exported `f600.sql` (`18,129` lines) and `user_source_xxcr_pre_wave5.sql` (`9,208` lines) to `applications/cust-rollout/db/backup_20261211_pre_wave5/`.
  - **Wave 1 (`sql/16`):** Enforced 4-role SoD lattice (`ORA-20546`), TMS-aware anti-lockout (`ORA-20523`), cross-project `@can-view-project` + `resolve_active_project` isolation on Pages 10/40/50/90, 100% read-only online lock on Pages 10 & 40 + Page 15 redirect retirement, dedicated `EXCLUDED_REASON`/`AUTO_EXCLUDED_BY`/`SNAPSHOT_REVISION` columns, `NEW_ACCT` partial unique index, 13 missing FK indexes (`0` unindexed FKs), and `VAL-304`/`VAL-305` rollup completeness.
  - **Wave 2 (`sql/17` + `sql/15` + Page 40 + `application.apx`):** Retired 1-click Auto-Exclude and dual Page 40 grids; delivered unified read-only Duplicate & AI grid + 5-sheet Workbook 1 (Duplicate Review `.xlsx`) with safe defaults (`3,793` verbatim contact clones -> `EXCLUDE_DUPLICATE`, `185` distinct contacts -> `KEEP_BOTH`) and reversible merge (`process_dup_review_upload` preserving `SRC_ADDR_HASH`); hardened `XXCR_AI_PKG` with Pass 2B (`AI_ONLY`) semantic discovery, `-20610`/`-20611` guards, AL32UTF8 balanced JSON extraction, opposite-side `MACHINES`/`AFTERMARKET` guard, `XXCR_AI_DUP_HISTORY`, and D4 Bedrock disclosure.
  - **Wave 3 (`sql/18` + Page 10 + 17 `lov-ebs-*.apx`):** Redesigned Workbook 2 (9 sheets exporting both `Include = Y` and `Include = N`, true `Include`, `Exclusion Status`, `Freight GL Account`, OU-scoped deduplicated `9_EBS_LOVs` with exact `17` AU `TAX_CODE`s and `showErrorMessage="1"`, fail-closed `-20544`/`-20401`/`-20547` guards); verified `34,868`-row untouched re-upload = `0` deltas / `0` edit-log rows; cached `get_balancing_segment_num` (`-20540` fail-closed); expanded `VAL-302` to all 4 GL columns; optimized `sync_deltas(1)` (`3,243 ms -> 1,600 ms`, 2.0x faster) and lossless blocked `find_duplicates(1)` (`14,467 ms -> 5,310 ms`, 2.7x faster, exact `138/353/315/3,978` pair parity).
  - **Wave 4 (`sql/19` + Pages 1, 50, 80, 90 + `authorizations.apx` + `HANDOFF.md`):** Aligned no-`@` username validation (`M6`), added Page 1 BSV/regex validations (`is_valid_regex`) & pre-`@ADG` `-20530` re-extract guard + removed `beforeHeader` DML (`M5`), made Page 50 `ACK_YN` conditionally read-only on non-`WARNING` rows & suppressed no-op `WARNING_UNACK` logs (`M7`), unified Page 80 Tab 4 audit log (`XXCR_ACCESS_AUDIT` `UNION ALL` `XX_TMS_ADMIN_AUDIT`), retired duplicate `@administration-rights`, added case-insensitive `apply_mapping_rules` & operational audit events (`EXTRACT_COMPLETED`/`TARGET_SCOPE_UPDATED`/`BULK_REMAP_APPLIED`), commented all `26` `XXCR_*` tables, and refreshed Page 90 (`17`-table dictionary & Two-Workbook SOP) and `HANDOFF.md`.

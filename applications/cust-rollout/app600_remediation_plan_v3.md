# App 600 (`CUST-ROLLOUT` / `XXCR_*`) Consolidated Remediation Plan, v3

- **Date:** 2026-12-11 *(updated with confirmed architectural decisions `D1`–`D5` and Two-Workbook Pipeline)*
- **Target Application:** Oracle APEX `26.2` App `600` (`CUST-ROLLOUT` — EBS Customer OU Rollout Workbench)
- **Target Database / Schema:** `APEXQ_AWS` (Oracle AI Database 26ai) / `GL_ACCOUNTS`
- **Source EBS Link:** `@ADG` (Oracle EBS R12.2 Production Data Guard — strictly read-only)
- **Workspace Root:** `C:\Dev\Gravity-Apex`
- **Execution Gate:** Document-only plan. Per `AGENTS.md` Rule 2, **no DDL, DML, PL/SQL compilation, or APEX import will execute** until you give the go-ahead for Wave 1 (or Waves 1–4).

---

## 1. Executive Summary, Confirmed Two-Workbook Architecture & Excluded False Positives

This consolidated plan merges every **code- and database-verified** finding across five independent reviews conducted on `2026-12-10` into a single, dependency-ordered 4-wave remediation roadmap:

1. **Review #5 & Verification Pass:** [app600_review_v5.md](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/app600_review_v5.md) & [app600_review_v5_verification.md](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/app600_review_v5_verification.md)
2. **Ergo Deep Review:** [App600_Ergo_Deep_Review_2026-12-10.md](file:///C:/Ergo/App600_Ergo_Deep_Review_2026-12-10.md)
3. **Kimi Independent Live Review:** [App600_Kimi_Independent_Live_Review_2026-12-10.md](file:///C:/Ergo/App600_Kimi_Independent_Live_Review_2026-12-10.md)
4. **Muse Deep Review:** [App600_Muse_Deep_Review_2026-12-10.md](file:///C:/Ergo/App600_Muse_Deep_Review_2026-12-10.md)

### Confirmed Architectural Direction — Two-Workbook Excel-First Pipeline + Read-Only Online Grids *(Subject to UAT Test)*
To eliminate split-brain / lost-update drift between online APEX cell edits and offline Excel snapshots — and eliminate both the `75 s` single-row online save spinner (`D5`) and the Page 15 drawer attack surface (`M4`) — App 600 is streamlined into a **Read-Only Online Inspection + Two-Workbook Excel Round-Trip Architecture**:

1. **Online Master-Data & Duplicate Grids Become 100% Read-Only:**
   - **Page 10 Tabs 1–7** (`customers-ig`, `sites-ig`, `site-uses-ig`, `contacts-ig`, `prof-amts-ig`, `acct-relates-ig`, `payment-instr-ig`) and **Page 40** (unified SQL + AI duplicate view) become read-only inspection grids (`edit` disabled; inline `Save` buttons, IG DML/row-validation processes, and Page 10's duplicate `Auto-Exclude` button removed).
   - **Page 15 (`Guided Edit Record Drawer`)** is retired/redirected to Page 10 (like Pages 20/30) and `EDIT_DRAWER*` link columns are removed from Page 10.
   - **What remains online in APEX:** `Page 1` (`@ADG` Extract, Concurrent Project Creation, Finance Target OU / Target BSV Binding & Bulk Remaps — each incrementing `XXCR_PROJECTS.SNAPSHOT_REVISION`), `Page 40` (Optional AI Duplicate Scan + Duplicate Workbook Download/Upload & Merge), `Page 10` (Master Data Workbook Download + Tab 8 Upload & Audit Trail), `Page 50` (4-Stage Validation Triage & Finance Checker `ACK_YN` Sign-Off), and `Page 80`/`90` (Security/SoD Admin & Project-Scoped Guide).
2. **Workbook 1 — `Duplicate Review Workbook (.xlsx)` (Page 40):**
   - **Extract + SQL Duplicate Scan:** `@ADG` extract creates the untouched local baseline (`XXCR_STG_*`) and populates a separate local Duplicate Review table (`XXCR_DUPLICATES` extended + `XXCR_DUP_IMPORTS`, connected by `PROJECT_ID`, `STG_ROW_ID`, `MATCHED_STG_ID`) with `DETECTION_SOURCE = 'SQL'` — **without mutating `XXCR_STG_*` yet**.
   - **Optional User-Triggered AI Duplicate Scan:** User optionally clicks **`Run AI Duplicate Scan (Background)`** (with `D4` Bedrock data disclosure). Runs **Pass 2A** (second opinion on fuzzy SQL Customer/Site/Site-Use pairs &rarr; `DETECTION_SOURCE = 'SQL+AI'`) and **Pass 2B** (semantic AI discovery across blocked candidate clusters — same Postal Code/City, shared root tokens/acronyms, or `72%–87%` fuzzy band — inserting new discoveries as `DETECTION_SOURCE = 'AI_ONLY'`). Skipping AI works cleanly with SQL-only pairs.
   - **Download Duplicate Review `.xlsx`:** Focused 3-tab side-by-side workbook (`1_Customer_Duplicates`, `2_Address_SiteUse_Duplicates`, `3_Contact_Duplicates` + `0_Dup_Summary` stamping `PROJECT_CODE` and `SNAPSHOT_REVISION`) displaying Candidate vs. Survivor side-by-side, `Detection Source`, `SQL Rule & Score %`, `AI Verdict, Confidence % & Reason`, `Recommended_Decision` (Contacts pre-defaulted safely: `EXCLUDE_DUPLICATE` for the `3,793` 100%-verbatim clones, `KEEP_BOTH` for the `185` different-person/shared-email/different-phone contacts like *Travis Clark* / *Tamara Randall*; Sites/Site Uses pre-defaulted to `EXCLUDE_DUPLICATE` when `$0 AR & 0 Open SO` and `REVIEW` when active AR/SO exists), editable `Final_User_Decision` dropdown (`EXCLUDE_DUPLICATE`, `REUSE_SURVIVOR_ADDRESS` [Sites only], `KEEP_BOTH`, `OPEN`), and `Reviewer_Notes`.
   - **Upload & Reversibly Merge into Staged Extract:** Validates project/revision (`-20401`/`-20547`) and entity rules (`-20542` blocks `REUSE_SURVIVOR_ADDRESS` on non-sites), audits decisions in `XXCR_DUP_IMPORTS`, and reversibly merges onto `XXCR_STG_*` (`Include = N` + `EXCLUDED_REASON = 'DUPLICATE'` + `AUTO_EXCLUDED_BY` cascade, or `TGT_REUSE_PARTY_SITE_ID` preserving `SRC_ADDR_HASH`, or `KEEP_BOTH` keyed on `(stg_row_id, matched_stg_id)`), then runs `sync_deltas` + `validate_project` and increments `SNAPSHOT_REVISION`. Re-uploading an updated Duplicate Review `.xlsx` cleanly reverses/updates prior decisions.
3. **Workbook 2 — `Customer Master Cleansing Workbook (.xlsx)` (Page 10):**
   - **Exports BOTH `Include = Y` and `Include = N` Rows (Confirmed):** Every worksheet exports each row's **true** `Include (Y/N)` value (eliminating confusing fake-`Y` values on auto-excluded children and bogus round-trip deltas) alongside a clear read-only `Exclusion_Status` column (`INCLUDED`, `EXCLUDED_DUPLICATE`, `AUTO_EXCLUDED_ACCOUNT`, `AUTO_EXCLUDED_SITE`, `EXCLUDED_MANUAL`), cleaner visual column grouping, `TGT_GL_FREIGHT_CONCAT`, and OU-scoped deduplicated `9_EBS_LOVs` dropdowns (`showErrorMessage="1"`, exact dynamic `$2:$<N>` ranges).
   - **Stale-Snapshot & Row-Validation Guard on Upload (Tab 8):** Enforces fail-closed `0_Rollout_Summary!B1` project marker (`-20544`/`-20401`) and `SNAPSHOT_REVISION` stale-workbook check (`-20547`, unless override is explicitly checked), runs all 7 `validate_*_row` validators per changed row before update, updates **only** changed rows (`C1`), cascades exclusions via `AUTO_EXCLUDED_BY`, and refreshes validation.

### Live Baseline Verified Across All Reviews
- **97 / 97** `XXCR%` and `XX_TMS%` schema objects on `APEXQ_AWS` are `VALID` (`0` rows in `USER_ERRORS`); `apex validate` passes (`0` errors, `0` warnings).
- Live `USER_SOURCE` matches repository SQL line-for-line for `XXCR_ROLLOUT_PKG`, `XXCR_SECURITY_PKG`, `XXCR_AI_PKG`, and `XXCR_CTX_PKG`.
- Staging state is still a fresh baseline (`0` edit-log rows, `0` Excel imports/deltas, `0` duplicate resolutions, `0` warning acknowledgements, `5` pilot AI suggestions) — zero irreversible cleansing damage has occurred yet.

### Excluded False Positives & Calibrated Claims (Do Not Introduce Regressions)
- **`Muse H2` (*False Positive*):** Page 50 `save-val-errors-ig` ([p00050-validation-phase.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00050-validation-phase.apx#L544-L559)) already invokes `xxcr_rollout_pkg.acknowledge_warning` via custom IG PL/SQL (`ATTRIBUTE_04`, not `PROCESS_SOURCE`).
- **`Muse H1` (*Calibrated*):** [application.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx#L54-L57) already calls `xxcr_ctx_pkg.reset_system_update;` in `initPlsqlCode` and `cleanupPlsqlCode`; only the local `l_cust_ids.count = 0` early `return;` inside `extract_project_data` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L1693-L1699)) needs `end_system_update` (Wave 1).
- **`Muse M2` (*Calibrated*):** Page 10 IG already sets `readOnly: :ACTION_CODE = 'EXTEND_OU'` on `TGT_ACCOUNT_NUMBER` ([p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L1360-L1364)); with Page 10 moving to read-only, only Excel `EXTEND_OU` phantom-delta rejection and `NEW_ACCT` uniqueness apply (Waves 1 & 3).
- **`v5 L1` (*Corrected*):** [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md#L14) (`#L128`) already documents `XXCR_AI_PKG` and `sql/15_xxcr_ai_dup_review.sql`; only Project 1 `TGT_BSV` (`'311'`) and Dec 10 user roles need updating (Wave 4).

### Collision-Free Error-Code Registry
Existing error codes occupy `-20401`, `-20410`..`-20411`, `-20520`..`-20526`, `-20530`..`-20537`, and `-20601`..`-20609`. Clean reserved ranges:

| Code | Owner | Meaning |
|---|---|---|
| `-20540` | `XXCR_ROLLOUT_PKG` | Invalid or malformed BSV / Segment-7 regex / COA metadata lookup failure (`get_balancing_segment_num`) |
| `-20541` | `XXCR_ROLLOUT_PKG` | Unrecognized `p_action` passed to `resolve_duplicate` / `process_dup_review_upload` |
| `-20542` | `XXCR_ROLLOUT_PKG` | `REUSE_EXISTING` / `REUSE_SURVIVOR_ADDRESS` attempted on non-`ADDRESS_SITE` entity (`CUSTOMER` / `SITE_USE` / `CONTACT`) |
| `-20543` | `XXCR_ROLLOUT_PKG` | Reserved (formerly Page 15 invalid entity/lock token; Page 15 retired under Excel-first architecture) |
| `-20544` | `XXCR_ROLLOUT_PKG` | Connected `.xlsx` or Duplicate Review `.xlsx` upload missing required Sheet 0 `B1` project marker (fail-closed) |
| `-20545` | `XXCR_ROLLOUT_PKG` | Attempted workbook download without an authorized active project |
| `-20546` | `XXCR_SECURITY_PKG` | Invalid SoD lattice override (e.g., assigning Maker `DATA_STEWARD` under global Checker `FINANCE_APPROVER`) |
| `-20547` | `XXCR_ROLLOUT_PKG` | Stale Excel Workbook Snapshot: staged project `SNAPSHOT_REVISION` advanced since workbook download (download latest or confirm override) |
| `-20610` | `XXCR_AI_PKG` | Unauthorized `review_status` / `pair_json` / `review_duplicates` project access (including `p_run_as` validation) |
| `-20611` | `XXCR_AI_PKG` | Invalid `P40_AI_MIN_CONF` outside `50..100` |

---

## 2. Confirmed Governance & Design Decisions (`D1`–`D5` — Locked In `2026-12-11`)

| # | Findings | Status | Confirmed Decision |
|---|---|---|---|
| **D1** | `M8`, `H2` (`Kimi M3`, `Muse H3`, `v5 M4`) | **CONFIRMED** | Allow `@can-view-project` (including `VIEWER`) to download both `.xlsx` workbooks on authorized projects, guard `l_proj_id is not null` (`-20545`), and log `WORKBOOK_DOWNLOADED` (workbook type, project, user, row counts, filename) to `XXCR_ACCESS_AUDIT`. |
| **D2** | `H4`, `C2`, `H7` (`Kimi H3`, `Muse M7`) | **CONFIRMED** | Superseded & absorbed into **Workbook 1 (`Duplicate Review .xlsx`)** on Page 40: retire the aggressive 1-click `Auto-Exclude` button (and its duplicate on Page 10). Instead, export SQL + optional AI duplicate pairs into the 3-tab Duplicate Review `.xlsx` with safe pre-filled recommendations (`3,793` verbatim contact clones &rarr; `EXCLUDE_DUPLICATE`; `185` distinct-person/shared-email/different-phone contacts &rarr; `KEEP_BOTH`; `$0-AR / 0-Open-SO` sites/site uses &rarr; `EXCLUDE_DUPLICATE`), letting reviewers verify and upload/merge cleanly. |
| **D3** | `M2` (`Ergo #4`, `Kimi M11`) | **CONFIRMED** | Enforce `xx_tms_security_pkg.can_access(u.user_name, 600)` inside `save_user`'s last-admin anti-lockout query (`ORA-20523`) and surface `[Unusable — No App 400 Access]` distinctly on Page 80 for local accounts like `CHRISTIAN.ADERBAUER`. |
| **D4** | `H7` (`v5 H5.5`, `Kimi M5`, `Muse M11`) | **CONFIRMED** | Organizational approval confirmed for sending customer names, addresses, tax references, and credit limits (excluding contacts/payment instruments) to AWS Bedrock (`us-east-1` `aws-anthropic-opus-5-5`), with an explicit AI data-disclosure notice on Page 40 + `application.apx`. |
| **D5** | `M11`, `M4` (`Kimi M9`, `Muse §8`) | **CONFIRMED** *(subject to UAT test)* | Switch **Page 10 Tabs 1–7** and **Page 40** grids to **100% Read-Only** and retire **Page 15 Edit Drawer**, making **Excel (Two-Workbook Pipeline)** the sole editing channel (with **both `Include = Y` and `Include = N`** rows exported in Workbook 2 + `SNAPSHOT_REVISION` stale-workbook guard `-20547`), paired with Wave 3 set-based `sync_deltas` / blocked `find_duplicates` tuning so uploads complete quickly. |

---

## 3. Complete Unified Triage Matrix (All Verified Findings)

### Critical Findings (`C1`–`C3`)
| ID | Finding | Verified Code / DB Location | Source Reviews | Target Wave |
|---|---|---|---|---|
| **C1** | `process_excel_upload` unconditionally `UPDATE`s all 34,868 staged rows on upload; all 7 `BIU` triggers unconditionally stamp `USER_UPDATED_BY` and insert into `XXCR_STG_EDIT_LOG` — 1-cell upload poisons Maker-Checker across the entire project | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L7356-L7795), [07_xxcr_wave1_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/07_xxcr_wave1_hardening.sql#L81-L295) | `v5 C1` | **Wave 1** |
| **C2** | `find_duplicates` ranks by `surv_rnk asc` (shadowing **15 live 100% twins** on Project 1: 8 customers incl. Komatsu/Terex Global + 7 exact sites); `KEEP_BOTH_OVERRIDE` keys `not exists` on `stg_row_id` only (permanent blindness); `resolve_duplicate` `REUSE_EXISTING` silently no-ops on non-sites, overwrites `src_addr_hash`, skips `norm_address_key`/`sync_deltas`, and mislinks chained/edited survivors | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4080-L4275), `#L4500-L4584`, [lov-dup-resolution.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lovs/lov-dup-resolution.apx#L25-L29) | `v5 C2.1–C2.3`, `Kimi M7`, `Muse M6/Low` | **Wave 2** |
| **C3** | `enrich_project_api_data` pulls all active non-`BILL_TO`/`SHIP_TO` site uses into `XXCR_STG_SITE_USES.TGT_SITE_USE_CODE`, crashing with `ORA-02290 (XXCR_STG_SU_CODE_CK)` on **258 active `@ADG` rows** across 7 codes (`DELIVER_TO`, `DRAWEE`, `INV`, `SELF_SERVICE_USER`, `ACK`, `BOL`, `LATE_CHARGE`; 46 rows in OUs 14474/30210) | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L2748-L2768), [06_xxcr_api_completeness_tier1_tier2.sql](file:///C:/Dev/Gravity-Apex/sql/06_xxcr_api_completeness_tier1_tier2.sql#L20) | `v5 C3` | **Wave 1** |

### High Findings (`H1`–`H8`)
| ID | Finding | Verified Code / DB Location | Source Reviews | Target Wave |
|---|---|---|---|---|
| **H1** | Linear `role_rank` (`FINANCE_APPROVER=3 > DATA_STEWARD=2`) treats orthogonal Maker/Checker SoD peers as a hierarchy: `save_user` rewrites Checker overrides into Maker write access on role switch; `save_project_access` allows granting `DATA_STEWARD` under global `FINANCE_APPROVER` | [14_xxcr_sec_role_cap.sql](file:///C:/Dev/Gravity-Apex/sql/14_xxcr_sec_role_cap.sql#L32-L49), `#L400-L415`, `#L470-L490` | `v5 H1` | **Wave 1** |
| **H2** | Cross-project AJAX read leak: `P0_PROJECT_ID` is `Unrestricted` and submitted on IG refreshes (`beforeHeader` does not run on AJAX); all 10 table IGs (`project_id = :P0_PROJECT_ID`) and Page 40 `ai-dup-review-ig` lack region-level `@can-view-project` or server-resolved SQL predicate | [p00000-global-page.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00000-global-page.apx#L42-L74), [p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L17), [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx), [p00050-validation-phase.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00050-validation-phase.apx) | `Ergo #1`, `Kimi H1` | **Wave 1** |
| **H3** | Connected Excel upload bypasses all 5 `validate_*_row` validators, fails open when `0_Rollout_Summary` is missing/renamed/blank (`#L7154`), increments `l_rows_parsed` before matching a project row (silent skip), logs phantom `EXTEND_OU` account-number deltas, silently ignores bad `Y/N`, lacks stale-snapshot revision guard, and lacks `NEW_ACCT` account-number uniqueness | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L7135-L7795) | `Kimi H2`, `Muse M1/M2` | **Wave 1** (unique idx / rev col) / **Wave 3** (upload) |
| **H4** | `auto_exclude_dormant_duplicates` unconditionally excludes all **3,978** open duplicate Contacts (dropping 185 distinct-person/diff-phone rows) with no confirmation and misattributes prior manual exclusions — superseded by **Workbook 1 (`Duplicate Review .xlsx`)** (`D2`) | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4586-L4696) | `Kimi H3`, `Muse M6/M7` | **Wave 1** (remove P10 btn) / **Wave 2** (Dup Workbook) |
| **H5** | `TGT_GL_FREIGHT_CONCAT` has **zero edit path anywhere** in UI/Excel despite `VAL-306` errors; `TGT_TAX_CODE` & `TGT_GL_TAX_CONCAT` unbound on Page 10 Tab 3; `VAL-302` checks BSV on Receivable GL only; `extract_project_data` omits `l_bsv_pos` | [p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L2560-L3597), `#L4686-L4722`, [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L874-L965), `#L2297-L2300`, `#L4966-L4984`, `#L5409` | `v5 H2.1–H2.4` | **Wave 3** |
| **H6** | Fragile `[AUTO-EXCLUDED: ...]` `USER_NOTES` tags + fake-`Y` child export cause confusing Excel views & bogus `N->Y` + `Y->N` round-trip delta explosions; `load_lov_col` dumps cross-OU un-deduped LOVs and truncates 87% of `TAX_CODE` (`$K$2:$K$200` vs 1,569 rows) with `showErrorMessage="0"` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L6315-L6655), `#L6849-L6886`, `#L7430-L7825` | `v5 H3.1–H3.2`, `Kimi H2/M7`, `Muse M1/M3` | **Wave 1** (columns) / **Wave 3** (Excel redesign) |
| **H7** | AI review hardening & Workbook 1 integration: `review_status`/`pair_json` project auth; `review_duplicates(p_run_as)` `can_admin_project` check; `parse_reply` `AL32UTF8` `8000`-char cap; opposite-side `MACHINES`/`AFTERMARKET` check; autonomous `start_review_jobs`; Pass 2B `AI_ONLY` discovery; unified Page 40 grid with PK; re-extract cleanup/work count, run history & `D4` consent notice | [15_xxcr_ai_dup_review.sql](file:///C:/Dev/Gravity-Apex/sql/15_xxcr_ai_dup_review.sql#L365-L819), [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx#L10-L379), `#L962-L1055`, [application.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx#L3-L5) | `v5 H5.1–H5.5`, `Ergo #3`, `Kimi M4/M5`, `Muse M11` | **Wave 2** |
| **H8** | Maker-Checker bypass on `PAYMENT_INSTR` (`VAL-304` files under `CUSTOMER`/`SITE_USE` while edits log `PAYMENT_INSTR`, so `get_row_editor` misses self-edits); `VAL-305` filters `pa.stg_site_use_id is not null`, skipping Account-level multi-currency credit limit violations | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L5028-L5055), `#L5486-L5503`, `#L5541-L5578` | `v5 H6.1–H6.2` | **Wave 1** |

### Medium Findings (`M1`–`M12`)
| ID | Finding | Verified Code / DB Location | Source Reviews | Target Wave |
|---|---|---|---|---|
| **M1** | 13 of 27 `XXCR_*` foreign keys lack a leading-column index (causing cross-project child-table TM locks and full scans during parent `DELETE`) | [01_xxcr_tables.sql](file:///C:/Dev/Gravity-Apex/sql/01_xxcr_tables.sql#L136-L555), [06_xxcr_api_completeness_tier1_tier2.sql](file:///C:/Dev/Gravity-Apex/sql/06_xxcr_api_completeness_tier1_tier2.sql#L122-L256) | `v5 H4` (calibrated) | **Wave 1** |
| **M2** | `CHRISTIAN.ADERBAUER` is `ENABLED_YN='Y'` `ROLLOUT_ADMIN` locally with `can_access=FALSE` in TMS; `save_user` anti-lockout query counts unauthenticatable local admins (`D3`) | [14_xxcr_sec_role_cap.sql](file:///C:/Dev/Gravity-Apex/sql/14_xxcr_sec_role_cap.sql#L365-L375), [p00080-security-admin.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00080-security-admin.apx#L824-L842) | `Ergo #4`, `Kimi M11` | **Wave 1** (guard) / **Wave 4** (UI) |
| **M3** | `VAL-402` Finance acknowledgement restore key uses `match_rule (score%)` without `matched_stg_id` — rescan pairing a new survivor at the same score resurrects old sign-off | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L5449), `#L5512-L5514` | `Kimi M6`, `Muse M5` | **Wave 2** |
| **M4** | Page 15 `:P15_UPDATED_AT is null` bypasses optimistic lock; unknown `P15_ENTITY` silently runs full rescan; 9.5 KB inline drawer PL/SQL — **closed completely by retiring Page 15 under Excel-First (`D5`)** | [p00015-edit-record.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00015-edit-record.apx#L1683-L1806) | `Kimi M2`, `Muse M8/§9` | **Wave 1** (retire Page 15) |
| **M5** | Page 1 unvalidated BSV (`>30`/dot) & Regex inputs; `refresh_ebs_ref_lovs` runs before `ORA-20530` guard; `extract_project_data` `l_cust_ids.count=0` bare `return;` leaks `xxcr_ctx_pkg` locally; `get_balancing_segment_num` swallows `@ADG` errors (`return 1`); `refresh_ou_cache` has no caller; `seed_default_project` runs DML on Page 1 `beforeHeader` | [p00001-home.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00001-home.apx#L1290-L1488), [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L1063), `#L1693-L1699` | `v5 M1`, `Kimi M8/M10/Low`, `Muse H1/M9/M10` | **Wave 1** (`ctx`) / **Wave 3** (BSV) / **Wave 4** (Page 1) |
| **M6** | Page 80 Tab 4 (`audit-ig`) reads only `XXCR_ACCESS_AUDIT` (`0` logins since Dec 3 `XX_TMS_ADMIN_AUDIT` move); Tab 2 `load-origin-defaults` (`#L1705`) sets `P80_ACC_ROLE_CODE := 'ROLLOUT_ADMIN'` (not in LOV); disabled users in `P80_ACC_USERNAME`; `@` allowed at provisioning vs blocked on Page 9999 login; stale Tab 2 help copy | [p00080-security-admin.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00080-security-admin.apx#L18-L33), `#L1307-L1320`, `#L1602`, `#L1705` | `v5 M2`, `Kimi/Muse Low` | **Wave 4** |
| **M7** | Page 50 `ACK_YN` editable on `ERROR` and `3,978` `INFO` rows (misleading `ORA-20535` on `Y`, spurious `WARNING_UNACK` on `N`); `run-validation-actions` mixes `g_print_success_message` and static `successMessage` | [p00050-validation-phase.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00050-validation-phase.apx#L156-L185), `#L484-L538` | `v5 M3` | **Wave 4** |
| **M8** | Page 10 empty-upload false success (`"across all 4 entities"`); `download-connected-xlsx` lacks auth scheme, null-project guard (`ORA-01403`), and audit event (`D1`); `lov_exists` skips OU filter when `l_eff_org_id is null`; stale `multi_curr_summary` | [p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L4583-L4867), [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L691) | `v5 M4`, `Kimi M3`, `Muse H3` | **Wave 3** |
| **M9** | `ADDRESS_SITE` `EXACT_NORMALIZED_ADDRESS` scored via raw `jaro_winkler_similarity` (`69%` live on Project 1) instead of `100` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4145-L4148) | `v5 M5` | **Wave 2** |
| **M10** | Page 90 `live-dict-ig` sums across all projects without `project_id` filter (leaks volumes to project-limited users), omits `XXCR_STG_EDIT_LOG`/`XXCR_AI_DUP_SUGGESTIONS`, uses inconsistent excluded predicates; Tab 7 documents retired `XXCR_SECURITY_PKG.AUTHENTICATE`/`erpdev4tex`; Tab 5 omits `VAL-304`/`306`/`307`/`404` | [p00090-about.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00090-about.apx#L18-L62), `#L927-L937`, `#L1073-L1182` | `v5 M6`, `Ergo #2`, `Kimi M1`, `Muse Low` | **Wave 1** (scoping) / **Wave 4** (docs) |
| **M11** | 22/24 `XXCR%` tables have `LAST_ANALYZED IS NULL`; `sync_deltas` hashes 8,065 sites in a row-by-row PL/SQL loop; `find_duplicates` compares ~2.3M unblocked customer pairs (`74.7s` `RESCAN_DUPS` in activity log) | Live `USER_TABLES`, [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L3600-L4100) | `Ergo #6/#7`, `Kimi M9`, `Muse §8` | **Wave 1** (stats) / **Wave 3** (SQL perf) |
| **M12** | Non-APEX `current_app_user`/`effective_role` defaults to schema owner `GL_ACCOUNTS`; 9-segment COA & Segment-7 AWP assumptions are hard-wired without explicit project-creation guard | [14_xxcr_sec_role_cap.sql](file:///C:/Dev/Gravity-Apex/sql/14_xxcr_sec_role_cap.sql#L52-L59), [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L738-L744) | `Muse M4/M12` | **Wave 1** (auth) / **Wave 4** (COA guard) |

### Low Findings (`L1`–`L4`)
| ID | Finding | Verified Code / DB Location | Source Reviews | Target Wave |
|---|---|---|---|---|
| **L1** | [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md#L19-L21) stale on Project 1 `TGT_BSV` (`'311'`), Dec 10 user roles (`CAMERON.BURRY`, `CHRISTIAN.ADERBAUER`), and Two-Workbook architecture | [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md) | `v5 L1` (corrected) | **Wave 4** |
| **L2** | Static success banners on Page 10/40 discard `OUT` counts (`l_cnt`); dead `:REQUEST = 'AUTO_EXCLUDE_DUPS'` branch inside Page 40 `apply-dup-resolutions` | [p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L4788-L4821), [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx#L962-L1035) | `v5 L2`, `Muse M6` | **Wave 2** |
| **L3** | Case-sensitive `XXCR_MAP_RULES.src_value` matching; lowercase GL segments not uppercased before CCID check; dynamic LOV SQL missing explicit `ORDER BY`; major operational events (extract, Excel upload, duplicate merge, bulk remap, target scope) unlogged in `XXCR_ACCESS_AUDIT` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql), `shared-components/lovs/lov-ebs-*.apx` | `Kimi Low`, `Muse Low` | **Wave 3** / **Wave 4** |
| **L4** | Duplicate `@administration-rights` / `@rollout-admin` auth schemes; retired `XXCR_SEC_CONFIG` table & `*_BK_20261129` backups; missing `COMMENT ON TABLE` across 24 `XXCR` tables; SQL formatting drift in `sql/14`–`15` | [authorizations.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/authorizations.apx), live `GL_ACCOUNTS` schema | `v5 L3`, `Ergo #7`, `Kimi/Muse Low` | **Wave 4** |

---

## 4. Detailed 4-Wave Engineering Implementation Plan

### Wave 1 — Security, SoD Lattice, Cross-Project Isolation, Read-Only Online Lock & Core Data Integrity
**Addresses:** `C1`, `C3`, `H1`, `H2`, `H6` (columns), `H8`, `M1`, `M2` (guard), `M4` (retire Page 15), `M5` (`ctx` fix), `M10` (counts scoping), `M11` (stats), `M12` (non-APEX guard), `D3`, `D5`  
**Deliverables:** New migration script `sql/16_xxcr_wave5_security_and_integrity.sql` (synced back into `sql/02` and `sql/04` after deploy) + APEX updates to `authorizations.apx`, `p00000-global-page.apx`, `p00010-customers-sites.apx`, `p00015-edit-record.apx`, `p00040-find-duplicates.apx`, `p00050-validation-phase.apx`, `p00090-about.apx`.

#### A. Database & PL/SQL Changes (`sql/16_xxcr_wave5_security_and_integrity.sql`)
1. **`H1` + `M2` + `M12` (`XXCR_SECURITY_PKG`):**
   - Replace linear `role_rank` comparison in `cap_role`, `save_user`, and `save_project_access` with a true 4-role SoD lattice helper `sod_meet(p_role_a, p_role_b)`:
     - `ROLLOUT_ADMIN` is top; `VIEWER` is bottom; `DATA_STEWARD` and `FINANCE_APPROVER` are incomparable peers (`sod_meet('FINANCE_APPROVER', 'DATA_STEWARD') = 'VIEWER'`).
     - In `save_user`, cap existing `xxcr_project_access` rows to `sod_meet(pa.project_role_code, p_role_code)` on role change so switching `FINANCE_APPROVER -> DATA_STEWARD` downgrades Checker project overrides to `VIEWER` (never escalating to Maker write access).
     - In `save_project_access`, reject any `p_project_role_code` where `sod_meet(p_project_role_code, l_global_role) <> p_project_role_code` with **`ORA-20546`**.
   - Add `function can_view_project(p_project_id in number) return boolean` to spec/body.
   - In `save_user` anti-lockout query (`#L366-L374`), require `xx_tms_security_pkg.can_access(u.user_name, 600)` so unauthenticatable local admins (`CHRISTIAN.ADERBAUER`) are excluded from `l_other_admins` (**D3**).
   - In `effective_role`, when called outside an APEX session with `p_username is null`, return `null` instead of falling back to schema owner `GL_ACCOUNTS`.
2. **`C3` + `M5` (`XXCR_STG_SITE_USES` & `extract_project_data`):**
   - Drop and recreate `XXCR_STG_SU_CODE_CK` to allow standard EBS AR `SITE_USE_CODE` lookup values: `('BILL_TO','SHIP_TO','STMTS','DUN','LEGAL','SOLD_TO','DELIVER_TO','DRAWEE','INV','ACK','BOL','LATE_CHARGE','SELF_SERVICE_USER','MARKET','INSTALL_AT')`.
   - Add an explicit matching `and su.site_use_code in (...)` allowlist inside `enrich_project_api_data` Step A.
   - In `extract_project_data` (`#L1693-L1699`), call `xxcr_ctx_pkg.end_system_update; l_began := false;` before `return;` on the `l_cust_ids.count = 0` path.
3. **`C1` + `H6` + Revision Guard (Dedicated `AUTO_EXCLUDED_BY`, `EXCLUDED_REASON`, `SNAPSHOT_REVISION` & Diff-Guarded Triggers):**
   - Add `snapshot_revision number default 1 not null` to `xxcr_projects` (incremented on `@ADG` extract, Duplicate Review merge, Master Excel upload, Target OU/BSV scope update, and Bulk Remap).
   - Add `excluded_reason varchar2(30)` (`'DUPLICATE'`, `'MANUAL'`, `'AUTO_CASCADE'`) and `auto_excluded_by varchar2(20)` (`NULL` / `'ACCOUNT'` / `'SITE'`) to the 7 staging tables (`auto_excluded_by` on the 6 child tables), backfilling from any `[AUTO-EXCLUDED: ...]` notes.
   - Refactor `cascade_exclusions` to read/write `auto_excluded_by` & `excluded_reason` instead of parsing/mutating `USER_NOTES`.
   - Guard every `UPDATE xxcr_stg_<entity>` in `process_excel_upload` so it executes **only** when `l_row_changed = true`.
   - Add business-column diff detection inside all 7 `XXCR_STG_*_BIU_TRG` triggers so `user_updated_by`, `user_updated_at`, and `INSERT INTO xxcr_stg_edit_log` execute **only** when `not xxcr_ctx_pkg.is_system_update` **and** at least one business column actually changed.
4. **`H8` (Payment Instrument Maker-Checker & Account-Level `VAL-305`):**
   - Change `VAL-304` for `TGT_RECEIPT_METHOD_NAME` to record `entity_level = 'PAYMENT_INSTR'` and `stg_row_id = pmt.stg_pmt_id` (rolled up in `refresh_val_rollup`), and extend `get_row_editor` to handle `'PAYMENT_INSTR'`, `'PROFILE_AMT'`, and `'ACCT_RELATE'`.
   - In `VAL-305` (`#L5491-L5502`), remove `and pa.stg_site_use_id is not null` and roll Account-level multi-currency credit limit violations up onto `CUSTOMER`.
5. **`M1` + `H3` Index + `M11` Stats:**
   - Create the **13 missing leading-column FK indexes** across all child staging tables, `xxcr_project_access(user_name)`, and `xxcr_xls_imports(project_id)`.
   - Create partial unique index `xxcr_stg_cust_new_acct_uk1` on `xxcr_stg_customers(case when action_code = 'NEW_ACCT' and include_yn = 'Y' then project_id end, case when action_code = 'NEW_ACCT' and include_yn = 'Y' then upper(trim(tgt_account_number)) end)`.
   - Run `dbms_stats.gather_schema_stats(ownname => 'GL_ACCOUNTS', options => 'GATHER AUTO')`.

#### B. APEX Changes
- **`authorizations.apx`:** Add `@can-view-project` (`return xxcr_security_pkg.can_view_project(to_number(v('P0_PROJECT_ID') default null on conversion error));`).
- **Pages `10`, `40`, `50` (`H2`):** Apply `authorizationScheme: @can-view-project` to all project-scoped IG regions and replace `project_id = :P0_PROJECT_ID` with `project_id = xxcr_security_pkg.resolve_active_project(to_number(:P0_PROJECT_ID default null on conversion error))`.
- **Page `10` & Page `15` Read-Only Lock (`D5` / `M4` / `H4`):**
  - Disable inline `edit` on all 7 entity IGs on Page 10 Tabs 1–7, remove inline `SAVE` button, `AUTO_EXCLUDE_DUPS` button, `EDIT_DRAWER*` link columns, the 7 IG auto-row DML processes, the 5 IG row validations, and `da-refresh-after-drawer`. Keep **Download Customer Master (.xlsx)** and **Tab 8 Upload & Delta Audit Trail** active (`@can-edit-data` on Upload).
  - Replace `p00015-edit-record.apx` with a clean `beforeHeader` redirect to Page 10 (retiring the 63-item inline drawer completely).
- **Page `90` (`p00090-about.apx`):** Scope every staging/duplicate/validation/Excel count in `live-dict-ig` to `resolve_active_project(..., 'Y')`.

#### C. Wave 1 Verification Checks
- Negative AJAX/SQL test with a project-restricted user (`ALL_PROJECTS_YN = 'N'`, Project 1 only): verify `resolve_active_project(41)` returns `NULL` and Pages 10/40/50/90 return `0` rows for Project 41.
- SoD lattice test: verify `cap_role('FINANCE_APPROVER', 'DATA_STEWARD') = 'VIEWER'` and `save_project_access(1, <FA_USER>, 'DATA_STEWARD')` raises `ORA-20546`.
- Unindexed FK query on `USER_CONSTRAINTS`/`USER_IND_COLUMNS` returns `0` `UNINDEXED_FK` rows across `XXCR%`; `USER_TABLES` shows `LAST_ANALYZED IS NOT NULL` on all `XXCR%` tables.
- Verify Page 10 Tabs 1–7 are read-only (`IS_EDITABLE = 'No'`), Page 15 redirects cleanly to Page 10, and uploading an untouched `.xlsx` writes `0` rows to `XXCR_STG_EDIT_LOG`.

---

### Wave 2 — Unified Duplicate Review Workbook (`.xlsx`) & Optional AI Engine (`Workbook 1`)
**Addresses:** `C2` (`C2.1`–`C2.3`), `H4`, `H7` (`H5.1`–`H5.5`), `M3`, `M9`, `L2`, `D2`, `D4`  
**Deliverables:** `sql/17_xxcr_wave6_dedup_workbook_and_ai.sql` (synced into `sql/02` and `sql/15`) + `p00040-find-duplicates.apx`, `application.apx`.  
*Note: Wave 2 is the pre-flight gate before running the full Opus 5.5 background AI scan on Project 1.*

#### A. Database & PL/SQL Changes (`sql/17_xxcr_wave6_dedup_workbook_and_ai.sql`)
1. **Separate Connected Local Duplicate Review Schema (`XXCR_DUPLICATES` + `XXCR_DUP_IMPORTS` + `XXCR_AI_DUP_HISTORY`):**
   - Extend `xxcr_duplicates` with `detection_source varchar2(20) default 'SQL' not null check (detection_source in ('SQL','SQL+AI','AI_ONLY'))`, `recommended_action varchar2(40)`, `merged_yn varchar2(1) default 'N' not null`, `merged_at timestamp with time zone`, and `last_dup_import_id number`.
   - Create `xxcr_dup_imports` (import session header, file blob, filename, parsed/applied/error counts, `uploaded_by`, `uploaded_at`) and `xxcr_ai_dup_history` (append-only model prompt/response archive so re-reviews never destroy prior AI runs).
2. **`C2.1` + `C2.2` + `M9` + `M3` (`find_duplicates` & `VAL-402`):**
   - Rank SQL candidate pairs in `CUSTOMER`, `ADDRESS_SITE`, and `SITE_USE` by `(exact_rule_priority asc, similarity_score desc, surv_rnk asc)` so 100% exact matches always precede fuzzy higher-AR neighbors.
   - Score `ADDRESS_SITE` `EXACT_NORMALIZED_ADDRESS` as `100` (matching `SITE_USE`).
   - Scope `KEEP_BOTH_OVERRIDE` in `not exists` strictly to `(d.stg_row_id = cand_id and d.matched_stg_id = surv_id)` so marking a false fuzzy pair `KEEP_BOTH` immediately surfaces any remaining 100% twin.
   - Populate `recommended_action` automatically without mutating `XXCR_STG_*`:
     - `CUSTOMER`: `'REVIEW'` (or AI recommendation if AI ran).
     - `ADDRESS_SITE` / `SITE_USE`: `'EXCLUDE_DUPLICATE'` when `dup_open_ar_amt = 0 and dup_open_so_cnt = 0`, else `'REVIEW'`.
     - `CONTACT`: `'EXCLUDE_DUPLICATE'` **only** when Name + Email + Phone match the survivor 100% verbatim (`3,793` Project 1 clones); `'KEEP_BOTH'` for the `185` different-person/shared-email/different-phone pairs (**D2**).
   - Change `VAL-402` `invalid_value` to `d.match_rule || ' (' || d.similarity_score || '%) | Surv#' || d.matched_stg_id` (`M3`).
3. **`H7` (`XXCR_AI_PKG` — Optional SQL+AI Enrichment + AI-Only Semantic Discovery):**
   - **Pass 2A (SQL Second Opinion):** Evaluates open SQL Customer/Site/Site-Use pairs, updating `xxcr_duplicates.detection_source = 'SQL+AI'` and populating `xxcr_ai_dup_suggestions` + `xxcr_ai_dup_history`.
   - **Pass 2B (AI Semantic Discovery Beyond SQL):** Queries smart blocked candidate clusters missed by strict SQL thresholds (same normalized Postal Code/City, shared distinctive root tokens/acronyms, or `72%–87%` Jaro-Winkler band), sends compact cluster prompts to Opus 5.5, and inserts newly confirmed semantic pairs into `xxcr_duplicates` with `detection_source = 'AI_ONLY'`.
   - **Security & Parsing Hardening:** Enforce `can_view_project` inside `review_status` and `pair_json` (`ORA-20610`); enforce `can_admin_project(p_project_id)` **after** `apex_session.create_session` for `p_run_as`; use `dbms_lob.substr(p_text, 8000, 1)` + balanced `{...}` JSON extraction in `parse_reply`; fix opposite-side `MACHINES` vs `AFTERMARKET` check; wrap `start_review_jobs` in `pragma autonomous_transaction`; delete stale `xxcr_ai_dup_suggestions` in `extract_project_data` and count AI suggestions in `get_project_work_counts`.
4. **Workbook 1 Generator & Reversible Merge Engine (`generate_dup_review_xlsx` & `process_dup_review_upload`):**
   - `generate_dup_review_xlsx(p_project_id in number) return blob`:
     - Logs `WORKBOOK_DOWNLOADED` (`type=DUP_REVIEW`) to `XXCR_ACCESS_AUDIT` (**D1**), guards `l_proj_id is not null` (`-20545`).
     - Streams 4 worksheets: `0_Dup_Summary` (`PROJECT_CODE` in `B1`, `SNAPSHOT_REVISION` in `B2`, SQL vs AI counts, instructions), `1_Customer_Duplicates`, `2_Address_SiteUse_Duplicates`, `3_Contact_Duplicates`.
     - Shows Candidate vs. Survivor side-by-side (IDs, Account #, Name, Tax ID, Address, Open AR, 36m Trx, Open SO), `Detection_Source` (`SQL`/`SQL+AI`/`AI_ONLY`), `SQL_Rule`, `SQL_Score_%`, `AI_Verdict`, `AI_Confidence_%`, `AI_Reasoning`, `Recommended_Decision`, editable `Final_User_Decision` dropdown (`EXCLUDE_DUPLICATE`, `REUSE_SURVIVOR_ADDRESS` [Tab 2 Sites only], `KEEP_BOTH`, `OPEN`), and `Reviewer_Notes`.
   - `process_dup_review_upload(p_project_id, p_file_name, p_mime_type, p_file_blob, p_override_stale_yn default 'N', p_import_id out, p_merged_cnt out)`:
     - Validates `0_Dup_Summary!B1` (`-20544`/`-20401`) and `SNAPSHOT_REVISION` (`-20547` unless override checked).
     - Whitelists `Final_User_Decision` (`-20541`) and rejects `REUSE_SURVIVOR_ADDRESS` on non-`ADDRESS_SITE` rows (`-20542`).
     - **Reversibly merges** every reviewed decision onto `XXCR_STG_*`:
       - `EXCLUDE_DUPLICATE` &rarr; sets `include_yn = 'N'`, `excluded_reason = 'DUPLICATE'`, runs `cascade_exclusions`.
       - `REUSE_SURVIVOR_ADDRESS` (`ADDRESS_SITE` only) &rarr; sets `tgt_reuse_party_site_id := coalesce(r_surv.tgt_reuse_party_site_id, case when r_surv.address_mode = 'REUSE_PARTY_SITE' then r_surv.src_party_site_id end)`, preserves `src_addr_hash`, recomputes `norm_address_key`, updates address fields cleanly.
       - `KEEP_BOTH` / `OPEN` &rarr; if previously excluded by `excluded_reason = 'DUPLICATE'`, cleanly restores `include_yn = 'Y'` and clears `excluded_reason`.
     - Increments `xxcr_projects.snapshot_revision`, calls `sync_deltas` + `find_duplicates` + `validate_project`, and logs `DUP_REVIEW_MERGED` to `XXCR_ACCESS_AUDIT`.

#### B. APEX Changes
- **`p00040-find-duplicates.apx`:**
  - Replace the two competing editable/AI grids with **one unified Read-Only Duplicate & AI Inspection Grid** (`DUP_ID` as `primaryKey: true`, showing `DETECTION_SOURCE`, SQL score, AI verdict/confidence/reasoning, recommended decision, and merged status).
  - Clean 4-button toolbar:
    1. `Run SQL Duplicate Scan` (`@can-edit-data`)
    2. `Run Optional AI Duplicate Scan (Background)` (`@can-admin-project`, with `D4` Bedrock data-scope confirmation dialog)
    3. `Download Duplicate Review Workbook (.xlsx)` (`@can-view-project`, **D1**)
    4. `Upload & Merge Duplicate Review (.xlsx)` dropzone + submit button (`@can-edit-data`, prints exact merged/reversed/error counts `L2`)
  - Retire Page 40 inline IG DML, `apply-dup-resolutions` (including dead `AUTO_EXCLUDE_DUPS` branch), and the 1-click `Auto-Exclude` button.
- **`application.apx`:** Add AI data-disclosure consent message aligned with `aws-anthropic-opus-5-5` (**D4**).

#### C. Wave 2 Verification Checks
- Re-run `find_duplicates(1)` and verify `stg_cust_id=4622` (`141743 KOMATSU AUSTRALIA PTY LTD`) pairs with `7896455` at `100%`, `stg_cust_id=4656` (`1623480 TEREX GLOBAL GMBH`) pairs with `132450` at `100%`, and `EXACT_NORMALIZED_ADDRESS` rises from `234` to `241` (`min_sim = 100`).
- Download `Duplicate Review (.xlsx)` (both before and after an optional AI pilot): verify 3 tabs, `3,793` contact clones pre-defaulted to `EXCLUDE_DUPLICATE` and `185` distinct contacts pre-defaulted to `KEEP_BOTH`, and `WORKBOOK_DOWNLOADED` logged in `XXCR_ACCESS_AUDIT`.
- Round-trip upload & merge a test Duplicate Review `.xlsx` (testing `EXCLUDE_DUPLICATE`, `REUSE_SURVIVOR_ADDRESS`, and reversing back to `KEEP_BOTH`): verify reversible merge, preserved `src_addr_hash`, `SNAPSHOT_REVISION` increment, and clean `sync_deltas`/`validate_project`.
- Verify `APEX_APPL_PAGE_IGS` shows `PK_COL_CNT = 1` across every IG in App 600.

---

### Wave 3 — Master Data Workbook Redesign (`Workbook 2`), GL/Tax Completeness & Set-Based Performance
**Addresses:** `H3`, `H5`, `H6` (Excel), `M5` (`get_balancing_segment_num`), `M8`, `M11` (SQL perf), `L3` (GL/LOVs), `D1`, `D5`  
**Deliverables:** `sql/18_xxcr_wave7_master_excel_gl_and_perf.sql` (synced into `sql/02`) + `p00010-customers-sites.apx`, `shared-components/lovs/lov-ebs-*.apx`.

#### A. Database & PL/SQL Changes (`sql/18_xxcr_wave7_master_excel_gl_and_perf.sql`)
1. **`H5` + `M5` + `L3` (GL/Tax Completeness & `get_balancing_segment_num`):**
   - Add `p_gl_freight in varchar2 default null` to `validate_site_use_row`, uppercase/trim all 4 GL concat strings in `xxcr_stg_su_biu_trg` and `process_excel_upload`, and expand `VAL-302` to enforce `Target BSV` across all 4 GL columns (`tgt_gl_rec_concat`, `tgt_gl_rev_concat`, `tgt_gl_tax_concat`, `tgt_gl_freight_concat`).
   - Pass `l_bsv_pos := get_balancing_segment_num(coalesce(l_proj.tgt_coa_id, l_proj.src_coa_id))` to `remap_gl_bsv` in `extract_project_data` (`#L2297-L2300`).
   - Remove silent `when others then return 1;` in `get_balancing_segment_num` — raise `ORA-20540` on `@ADG`/COA failure and cache resolved segment per `coa_id` in package state.
2. **`H3` + `H6` + `M8` (Clean Master Data Workbook 2 — Both `Include = Y` and `Include = N`, OU-Scoped LOVs, Stale-Snapshot & Row Validation):**
   - **`generate_connected_xlsx` Redesign (Fixing Excel Confusion):**
     - Exports **both `Include = Y` and `Include = N` rows** (confirmed), writing each row's **true** `Include (Y/N)` value (no fake `'Y'` values on auto-excluded children!) alongside a read-only `Exclusion_Status` column (`INCLUDED`, `EXCLUDED_DUPLICATE`, `AUTO_EXCLUDED_ACCOUNT`, `AUTO_EXCLUDED_SITE`, `EXCLUDED_MANUAL`), clear visual shading separating frozen Source reference columns from editable Target columns, and `TGT_GL_FREIGHT_CONCAT` added to Sheet 4 (`3_Site_Uses_GL`).
     - Stamps `PROJECT_CODE` in `0_Rollout_Summary!B1` and `SNAPSHOT_REVISION` in `0_Rollout_Summary!B2`.
     - Filters `load_lov_col` by `(org_id is null or org_id = l_eff_org_id)` with `select distinct`, emitting exact dynamic `<dataValidation showErrorMessage="1">` row ranges (`$2:$<count+1>`) instead of hardcoded `$200`/`$300` caps.
     - Logs `WORKBOOK_DOWNLOADED` (`type=MASTER_DATA`) to `XXCR_ACCESS_AUDIT` (**D1**) and guards `l_proj_id is not null` (`-20545`).
   - **`process_excel_upload` Hardening:**
     - Fail **closed** (`-20544` / `-20401`) on `.xlsx` uploads if `0_Rollout_Summary` is missing or `B1` is blank/mismatched.
     - Check `0_Rollout_Summary!B2` against `xxcr_projects.snapshot_revision` — raise **`ORA-20547`** if staged data changed since export (unless explicit `p_override_stale_yn = 'Y'` is checked).
     - Increment `l_rows_parsed` only after matching a row in `p_project_id`, and log unmatched `stg_*_id`s as `ERROR` deltas (`applied_yn = 'N'`).
     - Reject invalid `Y/N` text in `resolve_yn_cell` and reject `EXTEND_OU` `TGT_ACCOUNT_NUMBER` edits as `ERROR` deltas instead of silently preserving or logging phantom deltas.
     - Invoke `validate_cust_row`, `validate_site_row`, `validate_site_use_row`, `validate_contact_row`, `validate_prof_amt_row`, plus new `validate_acct_relate_row` and `validate_payment_instr_row` on every **changed** row before `UPDATE`; on failure, `rollback to xxcr_xls_row_sp`, log `ERROR` delta, and finish as `'APPLIED_WITH_ERRORS'`.
     - Increment `xxcr_projects.snapshot_revision` and log `EXCEL_IMPORT_APPLIED` to `XXCR_ACCESS_AUDIT`.
3. **`M8` + `M11` (Set-Based Performance & `multi_curr_summary`):**
   - Fix `lov_exists` so `l_eff_org_id is null` fails closed for OU-striped domains, and refresh `xxcr_stg_site_uses.multi_curr_summary` inside `sync_deltas`.
   - Rewrite `sync_deltas` 8,065-site row-by-row PL/SQL hashing loop into a single set-based `UPDATE` using SQL `standard_hash`.
   - Add cheap blocking predicates (tax ID / first-token / normalized-length band) in `find_duplicates` customer matching to dramatically cut full-scan duration.

#### B. APEX Changes
- **`p00010-customers-sites.apx`:**
  - Add read-only display columns `TGT_TAX_CODE`, `TGT_GL_TAX_CONCAT`, `TGT_GL_FREIGHT_CONCAT`, and `EXCLUSION_STATUS` to Tab 3 / Tabs 1–7 inspection grids.
  - Add `itemIsNotNull` validation on `P10_EXCEL_FILE` (`whenButtonPressed: @btn-upload-excel`), optional `P10_OVERRIDE_STALE_YN` checkbox (default `N`), update upload success message (`"across all 7 entities"` + dynamic applied/error counts), and attach `@can-view-project` + null-project guard to `download-connected-xlsx`.
- **`shared-components/lovs/lov-ebs-*.apx`:** Add explicit `order by display_value` (`L3`).

#### C. Wave 3 Verification Checks
- Download Master Data `.xlsx` for Project 1: verify both `Include = Y` and `Include = N` rows appear with true `Include` values and `Exclusion_Status`, `9_EBS_LOVs` has `17` AU-only `TAX_CODE` rows (not `1,569` cross-OU truncated at 200), and `TGT_GL_FREIGHT_CONCAT` is present.
- Re-upload the untouched `.xlsx`: verify `0` `XXCR_XLS_DELTAS` rows and `0` `XXCR_STG_EDIT_LOG` rows.
- Test fail-closed guards: missing `0_Rollout_Summary` (`ORA-20544`), stale `SNAPSHOT_REVISION` (`ORA-20547`), invalid Payment Term / bad email (`APPLIED_WITH_ERRORS` with row-level `ERROR` deltas).
- Measure and record before/after elapsed times for `sync_deltas(1)` and `find_duplicates(1)`.

---

### Wave 4 — UX Guards, Unified Login Audit, Cache Lifecycle & Documentation Sync
**Addresses:** `M2` (UI), `M5` (Page 1), `M6`, `M7`, `M10` (docs), `M12` (COA docs/check), `L1`, `L3` (audit/map rules), `L4`  
**Deliverables:** `sql/19_xxcr_wave8_ux_audit_and_docs.sql` + `p00001-home.apx`, `p00050-validation-phase.apx`, `p00080-security-admin.apx`, `p00090-about.apx`, `authorizations.apx`, [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md).

#### A. Database & PL/SQL Changes (`sql/19_xxcr_wave8_ux_audit_and_docs.sql`)
- **`M6` (`XXCR_SECURITY_PKG`):** Remove `@` from `valid_username` (`^[A-Z0-9][A-Z0-9._-]*$`) to match Page 9999 `Reject Email Username`.
- **`M7` (`acknowledge_warning`):** Skip no-op `N -> N` updates without logging spurious `WARNING_UNACK` rows, and update `ORA-20535` wording to cover both `ERROR` and `INFO` findings.
- **`L3` (`apply_mapping_rules` & Audit Coverage):** Match `xxcr_map_rules.src_value` case-insensitively (`upper(trim(...))`), and log `EXTRACT_COMPLETED`, `TARGET_SCOPE_UPDATED`, and `BULK_REMAP_APPLIED` to `XXCR_ACCESS_AUDIT`.
- **`L4` (Hygiene & Schema Comments):** Add `COMMENT ON TABLE` statements across all active `XXCR_*` tables; after retention confirmation, archive/drop `XXCR_SEC_CONFIG`, `XXCR_PROJECT_ACCESS_BK_20261129`, and `XXCR_VAL_ERRORS_BK_20261129`.

#### B. APEX & Documentation Changes
- **Page `1` (`p00001-home.apx` — `M5`):** Add validations on `P1_TGT_BSV` / `P1_BULK_BSV` / `P1_NEW_TGT_BSV` (`<=30` chars, no `.` or whitespace) and `P1_AWP_SEG7_RE` / `P1_NEW_SEG7_RE` (valid Oracle regex via `regexp_instr('1000', ...)`), check the `ORA-20530` re-extract work guard **before** running `refresh_ou_cache` + `refresh_ebs_ref_lovs` over `@ADG`, and remove `seed_default_project` DML from `beforeHeader`.
- **Page `50` (`p00050-validation-phase.apx` — `M7`):** Add `readOnly { type: expression, plsqlExpression: :SEVERITY <> 'WARNING', execute: forEachRow }` on `ACK_YN`, and remove the duplicate static `successMessage` on `run-validation-actions` (emit a single dynamic `g_print_success_message`).
- **Page `80` (`p00080-security-admin.apx` — `M2`, `M6`):**
  - Update Tab 4 `audit-ig` to `UNION ALL` App 600 login/lockout events from `XX_TMS_ADMIN_AUDIT` alongside `XXCR_ACCESS_AUDIT`.
  - In `load-origin-defaults` (`#L1705`), cap `:P80_ACC_ROLE_CODE := case when u.role_code in ('DATA_STEWARD','FINANCE_APPROVER','VIEWER') then u.role_code else 'VIEWER' end;`.
  - Filter `P80_ACC_USERNAME` LOV to `u.enabled_yn = 'Y'`, label `[Unusable — No App 400 Access]` cleanly on Tab 1/Tab 2, remove `@` from `val-p80-username-fmt`, and fix stale Tab 2 help HTML.
- **Page `90` (`p00090-about.apx` — `M10`, `M12`):** Add `XXCR_STG_EDIT_LOG`, `XXCR_AI_DUP_SUGGESTIONS`, and `XXCR_DUP_IMPORTS` to `live-dict-ig` (normalize `include_yn = 'N'` predicates), update Tabs 1–4 for the **Two-Workbook, Read-Only-Online SOP**, update Tab 7 for central `XX_TMS_SECURITY_PKG` / App 400 auth, add `VAL-304`/`VAL-306`/`VAL-307`/`VAL-404` to Tab 5 Rulebook, and document the 9-segment / Segment-7 Terex COA scope assumption.
- **`authorizations.apx` (`L4`):** Retire duplicate `@administration-rights` scheme (use `@rollout-admin` everywhere).
- **[HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md) (`L1`):** Refresh Project 1 `TGT_BSV = '311'`, Dec 10 user roles, Two-Workbook architecture, and Waves 5–8 completion status.

---

## 5. Mandatory Pre-Wave Backup, Rollback, Deployment & Verification Gates

Every wave deployed to `APEXQ_AWS` must pass all 6 gates in order:

1. **Pre-Wave Backup & Rollback Snapshot:**
   - Connect strictly via `sqlcl_run('conn -name APEXQ_AWS')` (never MCP `connect`, which sets `autoCommit = true` and causes `ORA-17274` on `apex import`).
   - Export App `600` (`apex export -applicationid 600`) and spool live `USER_SOURCE` with line markers (`'#' || text`, per [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md#L91)) for `XXCR_ROLLOUT_PKG`, `XXCR_SECURITY_PKG`, `XXCR_AI_PKG`, and `XXCR_CTX_PKG` into `applications/cust-rollout/db/` with a `YYYYMMDD` suffix.
   - Snapshot any table touched by DDL/data migration before running the script.
   - Deploy outside active UAT hours (recompiling packages invalidates active session package state — `ORA-04068`).
2. **PL/SQL Compilation & Static Lint Gate:**
   - Run `set define off`, compile specs before bodies, and verify `0` rows in `USER_ERRORS` and `0` invalid `XXCR%` objects in `USER_OBJECTS`.
   - Immediately sync every deployed numbered script (`sql/16`..`sql/19`) back into canonical [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql), [04_xxcr_multi_project_and_security.sql](file:///C:/Dev/Gravity-Apex/sql/04_xxcr_multi_project_and_security.sql), and [15_xxcr_ai_dup_review.sql](file:///C:/Dev/Gravity-Apex/sql/15_xxcr_ai_dup_review.sql), and confirm line-count parity against `USER_SOURCE`.
3. **APEXlang Validation Gate:**
   - Run `apex validate -input "C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout"` via `sqlcl_run` and confirm `Validation successful.` with **0 errors and 0 warnings**.
4. **APEX Import & SQL Parse Gate:**
   - Import App `600` via `apex import` using `deployments/default.json`, verify all dynamic region/LOV queries parse cleanly via `DBMS_SQL.PARSE`, and confirm `PK_COL_CNT = 1` across every IG in App `600`.
5. **End-to-End Wave Verification:**
   - Execute the per-wave functional, negative-authorization, round-trip Excel, and performance verification checks listed in §4 above against `APEXQ_AWS` (never modifying `App 500`, `CNV_*`, or `XXDC_*`).
6. **Re-Plan Triggers (Stop & Hand Back Immediately If):**
   - Any `ALTER TABLE ... ADD CONSTRAINT` or unique index creation fails due to unexpected live data;
   - Any `XXCR%` object fails to compile cleanly or `apex validate` emits any warning/error;
   - A negative authorization test fails to block cross-project AJAX reads or SoD escalation;
   - Either Workbook 1 (Duplicate Review) or Workbook 2 (Master Data) fails an untouched zero-delta round-trip or stale-snapshot `-20547` check.

# App 600 (`CUST-ROLLOUT`) — Deepest Engineering Review (#5)

- **Date:** 2026-12-10
- **Application:** Oracle APEX 26.2 Application `600` (`CUST-ROLLOUT` — EBS Customer OU Rollout Workbench)
- **Target Database / Schema:** `APEXQ_AWS` (Oracle AI Database 26ai) / `GL_ACCOUNTS`
- **Source EBS Link:** `@ADG` (Oracle EBS R12.2 Production Data Guard — read-only)
- **Scope:** Strictly read-only line-by-line code review and live database/metadata audit (zero DDL/DML executed)

---

## 1. Executive Summary & Live Audit Baseline

A full, strictly read-only line-by-line and live-database audit was performed across **Oracle APEX 26.2 Application 600** (`EBS Customer OU Rollout Workbench`), parsing schema `GL_ACCOUNTS` on `APEXQ_AWS` (Oracle AI Database 26ai), and read-only EBS R12.2 Data Guard link `@ADG`:

- **Compilation & Repository Parity (100% Verified):**
  - All **97** `XXCR%` and `XX_TMS%` schema objects on `APEXQ_AWS` are `VALID` (`0` rows in `USER_ERRORS`).
  - `apex validate` on [application.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx) passes cleanly (`Validation successful.`).
  - Live `USER_SOURCE` matches repository SQL line-for-line across [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql) (`XXCR_ROLLOUT_PKG`: `208` spec / `7,638` body lines), [14_xxcr_sec_role_cap.sql](file:///C:/Dev/Gravity-Apex/sql/14_xxcr_sec_role_cap.sql) (`XXCR_SECURITY_PKG`: `73` spec / `514` body lines), [15_xxcr_ai_dup_review.sql](file:///C:/Dev/Gravity-Apex/sql/15_xxcr_ai_dup_review.sql) (`XXCR_AI_PKG`: `49` spec / `687` body lines), and [07_xxcr_wave1_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/07_xxcr_wave1_hardening.sql) (`XXCR_CTX_PKG`: `6` spec / `25` body lines).
  - All `@ADG` queries enforce `/*+ driving_site(...) */` and remain strictly read-only; Session State Protection is `Enabled` (`3,600s` idle / `28,800s` max session).
- **Review #4 (`B1`–`B7`) Verification Status:**
  - `B1` (`XXCR_GL_VAL_WORK` GTT `ON COMMIT DELETE ROWS`), `B2`/`B3` (Page 1 & Page 80 required-field validations — note the 4 `ORA-20521` errors in `APEX_WORKSPACE_ACTIVITY_LOG` at `19:44–20:06 UTC` occurred *prior* to the `22:33 UTC` deployment), `B5` (AI Second-Opinion engine & Page 40 UI), `B6` (live-DB sync), and `B7` (`NL973_CONVERSION` verified against `@ADG` — OU `30210` genuinely has 6 active AR customers in 36m) are all deployed.
  - However, **`B4` (`role_rank` / `cap_role`) introduced an SoD privilege escalation bug (`H1`)**, and **`B5` (`XXCR_AI_PKG` + Page 40 integration) introduced several lifecycle, process-condition, and duplicate-blindness interactions (`C2`, `H5`)**.

### Severity Summary
| Severity | Count | Headline Themes |
|---|---:|---|
| **Critical** | **3** | `C1` Excel upload updates all 34,868 rows unconditionally & poisons Maker-Checker edit logs; `C2` Duplicate engine `surv_rnk` shadowing + `KEEP_BOTH_OVERRIDE` permanent blindness (15 exact duplicates shadowed live on Project 1) + silent no-op `REUSE_EXISTING` on Customers/Site Uses/Contacts; `C3` `ORA-02290` extraction crash on 10+ Terex OUs (`DELIVER_TO`, `DRAWEE`, `INV`, `ACK`, etc.) |
| **High** | **6** | `H1` SoD Maker/Checker role-lattice escalation in `B4`; `H2` Missing/uneditable `TGT_GL_FREIGHT_CONCAT`, `TGT_GL_TAX_CONCAT`, `TGT_TAX_CODE` & single-account `VAL-302`; `H3` Excel round-trip bogus delta explosion & broken `9_EBS_LOVs` (`$K$2:$K$200`, cross-OU); `H4` 13 unindexed foreign keys causing cross-project table locks; `H5` AI duplicate review orphans, unintended Page 40 process firing & missing IG PK; `H6` Maker-Checker bypass on Payment Instruments + Account-level `VAL-305` blind spot |
| **Medium** | **6** | `M1` Unvalidated BSV/Regex inputs & pre-guard `@ADG` refresh; `M2` Page 80 blind login audit trail since Dec 3 + `ROLLOUT_ADMIN` Tab 2 LOV bug + `@` mismatch; `M3` Page 50 `ACK_YN` editable on `ERROR`/`INFO` rows + duplicate success banner; `M4` Page 10 empty-upload false success, `0`-project `ORA-01403` & stale `multi_curr_summary`; `M5` `EXACT_NORMALIZED_ADDRESS` `69%` similarity score skew; `M6` Page 90 cross-project row counts & retired auth/rulebook drift |
| **Low** | **3** | `L1` [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md) drift vs live DB; `L2` Static success banners discarding `OUT` counts; `L3` Dead `XXCR_SEC_CONFIG` artifact & SQL formatting drift |

---

## 2. Critical Findings (`C1`–`C3`)

### `C1` — `process_excel_upload` Unconditionally Updates Every Staged Row, Poisoning `XXCR_STG_EDIT_LOG` & Maker-Checker SoD Across the Entire Project
- **Where:** [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L7356-L7795) (`process_excel_upload`) + all 7 `XXCR_STG_*_BIU_TRG` triggers in [07_xxcr_wave1_hardening.sql](file:///C:/Dev/Gravity-Apex/sql/07_xxcr_wave1_hardening.sql#L81-L295) (plus live `INSERT INTO xxcr_stg_edit_log` blocks inside all 7 `BIU` triggers).
- **Root Cause:**
  1. When `p_target_sheet = 'AUTO'` (the default), `process_excel_upload` iterates through every row of all 7 data worksheets (`34,868` rows on Project 1) and executes `UPDATE xxcr_stg_<entity> SET ..., updated_at = systimestamp` **unconditionally on every row**, even when zero cells on that row changed (`l_row_mod = false`).
  2. None of the 7 `BIU` triggers compare `:new` vs `:old` business columns before executing `if not xxcr_ctx_pkg.is_system_update then :new.user_updated_by := ...; insert into xxcr_stg_edit_log ...; end if;`.
- **Impact:**
  - Uploading a Connected `.xlsx` workbook with a **single 1-cell fix** stamps the uploader as `USER_UPDATED_BY` on all **34,868 rows** and inserts **34,868 edit-log rows** into `XXCR_STG_EDIT_LOG`.
  - **SoD Denial-of-Service:** If a `ROLLOUT_ADMIN` uploads even a 1-cell Excel fix, `get_row_editor` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L5541-L5578)) and `user_edited_project` permanently classify that admin as having edited **every single row in the project**, blocking them from acknowledging any warning without Break-Glass Override.
  - **Re-Extract Guard & Write Amplification:** `get_project_work_counts` inflates from `1` edited row to `34,868`, and every Excel upload performs ~`104,600` unnecessary row + index + audit writes before `sync_deltas` and `validate_project` even start.
- **Fix:** Guard every `UPDATE xxcr_stg_<entity>` inside `process_excel_upload` so it executes **only** when at least one cell on that row actually differs from the staged row, **and** guard the `not xxcr_ctx_pkg.is_system_update` block inside all 7 `BIU` triggers so `user_updated_by` / `xxcr_stg_edit_log` only record genuine column value mutations.

---

### `C2` — Duplicate Engine `surv_rnk` Shadowing + `KEEP_BOTH_OVERRIDE` Permanent Blindness + Silent No-Op `REUSE_EXISTING`
- **Where:** [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4080-L4275) (`find_duplicates`), [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4500-L4584) (`resolve_duplicate`), [15_xxcr_ai_dup_review.sql](file:///C:/Dev/Gravity-Apex/sql/15_xxcr_ai_dup_review.sql#L647-L693) (`apply_suggestions`), and [lov-dup-resolution.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lovs/lov-dup-resolution.apx#L25-L29).
- **Three Compounding Defects (Proven Live on Project 1):**
  1. **Exact 100% Duplicates Shadowed by Fuzzy Higher-AR Neighbors:**
     - Across `CUSTOMER` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4080)), `ADDRESS_SITE` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4158)), and `SITE_USE` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4250)), candidate pairs pick `rn = 1` using `row_number() over (partition by <candidate_id> order by <survivor>.surv_rnk asc)` — ranking purely by global AR/activity rank instead of **exact match / `similarity_score desc` first**.
     - **Live Proof on Project 1 Right Now:**
       - **8 Customer accounts** with exact 100% normalized-name twins are paired with the wrong fuzzy company instead of their true duplicate — e.g., `stg_cust_id=4622` (`141743 - KOMATSU AUSTRALIA PTY LTD`) is paired at `88%` with `7896457 - KOMATSU FORKLIFT AUSTRALIA PTY LTD` instead of 100%-identical `7896455 - KOMATSU AUSTRALIA PTY LTD`; `stg_cust_id=4656` (`1623480 - TEREX GLOBAL GMBH`) is paired at `88%` with `111224 - TEREX CORPORATION` instead of 100%-identical `132450 - TEREX GLOBAL GMBH`.
       - **7 Address Sites** with exact `norm_address_key` duplicates (`241` actual vs `234` detected as `EXACT_NORMALIZED_ADDRESS`) are shadowed by `92–98%` fuzzy postal matches.
  2. **`KEEP_BOTH_OVERRIDE` Permanently Blinds Subsequent Scans:**
     - `find_duplicates` filters `where not exists (select 1 from xxcr_duplicates d where d.project_id = p_project_id and d.entity_level = ... and d.stg_row_id = c1.stg_cust_id)` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4090-L4095), `#L4170-L4175`, `#L4269-L4273`) — keyed **only** on `stg_row_id`, not `(stg_row_id, matched_stg_id)`.
     - When a Steward — or **AI Second Opinion (`apply_suggestions`)**, which accurately judges `KOMATSU AUSTRALIA` vs `KOMATSU FORKLIFT AUSTRALIA` as `DIFFERENT` -> `KEEP_BOTH_OVERRIDE` — resolves that 88% pair, `find_duplicates` **never** resurfaces the true 100% duplicate (`141743` vs `7896455`), and `VAL-402` disappears permanently.
  3. **Silent No-Op `REUSE_EXISTING` on `CUSTOMER`, `SITE_USE`, and `CONTACT` (+ Stale Survivor Link on `ADDRESS_SITE`):**
     - `DUPLICATE_RESOLUTION_ACTION` ([lov-dup-resolution.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lovs/lov-dup-resolution.apx#L27)) presents `REUSE_EXISTING — Map to Existing Party / Site` on **all** rows of `duplicates-ig`.
     - Yet `resolve_duplicate` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4541)) checks `elsif p_action = 'REUSE_EXISTING' and l_dup.entity_level = 'ADDRESS_SITE' ...` with **no `else` branch**. Picking `REUSE_EXISTING` on any `CUSTOMER`, `SITE_USE`, or `CONTACT` marks the duplicate resolved, suppresses `VAL-402`, performs **zero** staging updates, and leaves both duplicate rows `INCLUDE_YN = 'Y'`.
     - Even on `ADDRESS_SITE`, `REUSE_EXISTING` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4556-L4575)) overwrites the frozen snapshot column `src_addr_hash`, fails to recalculate `norm_address_key`, fails to call `sync_deltas`, and sets `tgt_reuse_party_site_id = r_surv.src_party_site_id` (pointing to the wrong Party Site if the survivor itself was chained via `tgt_reuse_party_site_id` or edited into `NEW_ADDRESS`).
- **Fix:**
  1. Order `rn` in `find_duplicates` by `(exact_rule_priority asc, similarity_score desc, surv_rnk asc)`.
  2. Scope the `KEEP_BOTH_OVERRIDE` suppression in `not exists` to `(d.stg_row_id = cand_id and d.matched_stg_id = surv_id)` when `d.resolution_action = 'KEEP_BOTH_OVERRIDE'`, so overriding a false fuzzy match immediately surfaces the next remaining match (`100%` twin).
  3. Reject `REUSE_EXISTING` with a clear `raise_application_error` when `entity_level != 'ADDRESS_SITE'` (or restrict the per-row LOV), preserve `src_addr_hash`, refresh `norm_address_key`, resolve `coalesce(r_surv.tgt_reuse_party_site_id, case when r_surv.address_mode = 'REUSE_PARTY_SITE' then r_surv.src_party_site_id end)`, and call `sync_deltas`.

---

### `C3` — `@ADG` Extract Crashes with `ORA-02290 (XXCR_STG_SU_CODE_CK)` on 10+ Terex Operating Units
- **Where:** [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L2748-L2768) (`enrich_project_api_data` Step A) vs live `XXCR_STG_SU_CODE_CK` constraint on `XXCR_STG_SITE_USES.TGT_SITE_USE_CODE` (and header intent in [06_xxcr_api_completeness_tier1_tier2.sql](file:///C:/Dev/Gravity-Apex/sql/06_xxcr_api_completeness_tier1_tier2.sql#L20)).
- **Root Cause & Live `@ADG` Proof:**
  - `enrich_project_api_data` inserts every active secondary site use from `apps.hz_cust_site_uses_all@adg` (`su.status = 'A' and su.site_use_code not in ('BILL_TO', 'SHIP_TO')`) into `xxcr_stg_site_uses.tgt_site_use_code`.
  - Live `XXCR_STG_SU_CODE_CK` restricts `tgt_site_use_code` to `('BILL_TO','SHIP_TO','STMTS','DUN','LEGAL','SOLD_TO')` — omitting `DELIVER_TO`, `INV`, `ACK`, `DRAWEE`, etc.
  - Querying `apps.hz_cust_site_uses_all@adg` live across Terex OUs confirmed **258 active rows across 7 unallowed codes**: `DELIVER_TO` (`147` rows across `10` OUs), `DRAWEE` (`51` rows, `5` OUs), `INV` (`38` rows, `10` OUs), `SELF_SERVICE_USER` (`10` rows, `4` OUs), `ACK` (`7` rows, `6` OUs), `BOL` (`3` rows, `3` OUs), and `LATE_CHARGE` (`2` rows, `2` OUs). Extracting any of those OUs aborts mid-transaction with `ORA-02290: check constraint (GL_ACCOUNTS.XXCR_STG_SU_CODE_CK) violated`.
- **Fix:** Expand `XXCR_STG_SU_CODE_CK` (and `@lov-site-use-code`) to cover standard EBS AR `SITE_USE_CODE` lookup values (`DELIVER_TO`, `DRAWEE`, `INV`, `ACK`, `BOL`, `LATE_CHARGE`, `SELF_SERVICE_USER`, `MARKET`, `INSTALL_AT`) **and** add an explicit `su.site_use_code in (...)` filter in `enrich_project_api_data` so custom/unknown EBS lookup codes cannot crash extraction.

---

## 3. High-Severity Findings (`H1`–`H6`)

### `H1` — SoD Maker-Checker Privilege Escalation in `role_rank` / `cap_role` / `save_user` / `save_project_access`
- **Where:** [14_xxcr_sec_role_cap.sql](file:///C:/Dev/Gravity-Apex/sql/14_xxcr_sec_role_cap.sql#L32-L49), `#L400-L415`, and `#L470-L490`.
- **Root Cause:** `FINANCE_APPROVER` (Checker: `can_approve_finance = TRUE`, **`can_edit_data = FALSE`**) and `DATA_STEWARD` (Maker: **`can_edit_data = TRUE`**, `can_approve_finance = FALSE`) are **orthogonal, mutually exclusive SoD roles**, not a linear hierarchy. Yet `role_rank` assigns `FINANCE_APPROVER = 3 > DATA_STEWARD = 2`.
- **Two Concrete Escalations:**
  1. **`save_user` Role Switch Rewrites Checker Overrides into Maker Write Access (`#L400-L415`):** If a user has a per-project `FINANCE_APPROVER` override on Project A and their global role is changed from `FINANCE_APPROVER` (or `ROLLOUT_ADMIN`) to `DATA_STEWARD`, `save_user` sees `3 > 2` and **updates `pa.project_role_code = 'DATA_STEWARD'`** — silently granting Maker write privileges (`can_edit_data`) on Project A where only read/Checker access was authorized. In a proper SoD lattice, `meet(FINANCE_APPROVER, DATA_STEWARD) = VIEWER`.
  2. **`save_project_access` Permits Escalating a Global Checker into a Project Maker (`#L470-L490`):** Because `role_rank('DATA_STEWARD') = 2 <= role_rank('FINANCE_APPROVER') = 3`, `save_project_access` allows assigning `DATA_STEWARD` on a project to a user whose global role is `FINANCE_APPROVER` — granting data-editing rights that exceed their global zero-write posture (and allowing one user to act as Maker on Project A and Checker globally).
- **Fix:** Replace linear `role_rank` comparison in `cap_role`, `save_user`, and `save_project_access` with true 4-element SoD lattice ordering (`ROLLOUT_ADMIN` at top, `VIEWER` at bottom, `DATA_STEWARD` and `FINANCE_APPROVER` incomparable peers whose greatest lower bound is `VIEWER`).

---

### `H2` — Uneditable / Unbound GL & Tax Columns Across Page 10, Page 15, Excel, and `VAL-302`
- **Where:** [p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L2560-L3597) & `#L4686-L4722`, [p00015-edit-record.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00015-edit-record.apx#L880-L1150), and [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L874-L965), `#L2297-L2300`, `#L4966-L4984`, `#L5409`.
- **Four Interlocking Defects:**
  1. **Unbound `:TGT_TAX_CODE` and `:TGT_GL_TAX_CONCAT` in Page 10 `val-su-ig` (`#L4709-L4712`):** `val-su-ig` passes `p_tax_code => :TGT_TAX_CODE` and `p_gl_tax => :TGT_GL_TAX_CONCAT`, but **neither column exists in `@site-uses-ig`** (verified live in `APEX_APPL_PAGE_IG_COLUMNS`). APEX binds them as non-existent session-state items (`NULL`), and users cannot view or fix `TGT_TAX_CODE` (**3 live `VAL-304` warnings exist on Project 1 right now**) or `TGT_GL_TAX_CONCAT` inline on Tab 3.
  2. **`TGT_GL_FREIGHT_CONCAT` Has Zero Edit Path Anywhere in App 600:** `VAL-306` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L5409)) raises blocking `ERROR` findings on `TGT_GL_FREIGHT_CONCAT`, yet `TGT_GL_FREIGHT_CONCAT` is absent from Page 10 Tab 3, Page 15 Drawer, `validate_site_use_row`, `generate_connected_xlsx`, and `process_excel_upload`. A Steward has **no UI or Excel mechanism** to remediate a `VAL-306` Freight GL error.
  3. **`VAL-302` Enforces Target BSV Only on Receivable GL (`#L4966-L4984`):** `VAL-302` checks `get_gl_segment(su.tgt_gl_rec_concat, l_bsv_pos) <> l_proj.tgt_bsv` and ignores `tgt_gl_rev_concat`, `tgt_gl_tax_concat`, and `tgt_gl_freight_concat` — contradicting [p00090-about.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00090-about.apx#L872) and allowing manual/Excel edits with a wrong Company BSV on Revenue/Tax/Freight to pass `VAL-302` whenever Dynamic Insertion is enabled.
  4. **Hardcoded Segment 1 in Initial Extract (`#L2297-L2300`):** `extract_project_data` calls `remap_gl_bsv(..., l_proj.tgt_bsv)` without passing `l_bsv_pos` (`get_balancing_segment_num`), defaulting to segment 1 (safe on Terex's current 27 COAs where `GL_BALANCING = SEGMENT1`, but inconsistent with `update_target_scope` and `bulk_manipulate_data`).

---

### `H3` — Connected `.xlsx` Round-Trip Bogus Delta Explosion & Broken `9_EBS_LOVs` Dropdown Sheet
- **Where:** [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L6315-L6655), `#L6849-L6886`, and `#L7430-L7825`.
- **Two Defects:**
  1. **Bogus `N -> Y` + `Y -> N` Delta Explosion on Every Auto-Excluded Child Row:** `generate_connected_xlsx` exports `Include (Y/N) = 'Y'` on child Sites, Site Uses, and Contacts that were cascade-excluded (`[AUTO-EXCLUDED: Account]` / `[AUTO-EXCLUDED: Site]`) so Excel formulas compute `Effective Include = N`. When that untouched workbook is uploaded back, `process_excel_upload` sees Excel `B = 'Y'` vs DB `include_yn = 'N'`, logs a false `CELL_EDIT (N -> Y)` in `XXCR_XLS_DELTAS`, flips `include_yn` to `'Y'`, and then `cascade_exclusions(..., l_import_id)` flips them back to `'N'` and logs a second false `CASCADE_EXCLUDE (Y -> N)` delta for every auto-excluded child row.
  2. **Cross-OU Contamination, Duplicates & `87%` Truncation in `9_EBS_LOVs`:** Unlike the 4 OU-scoped APEX shared LOVs ([lov-ebs-tax-codes.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx), `order-types`, `warehouses`, `receipt-methods`), `load_lov_col` (`#L6849-L6886`) queries `xxcr_ebs_ref_lovs` with **no `org_id` filter and no `distinct`**, and Sheet 4 (`3_Site_Uses_GL`, `#L6541`) hardcodes `'9_EBS_LOVs'!$K$2:$K$200`. Live `APEXQ_AWS` counts show `TAX_CODE` has `1,569` rows (`529` distinct; only `17` valid for AU OU `14474` and `21` for NL OU `30210`), meaning **rows `201..1,570` are cut off** while foreign-OU Tax Codes, Order Types (`162` vs `7`), Warehouses (`224` vs `13`), and Receipt Methods (`190` vs `3`) are offered in Excel dropdowns only to be rejected on upload/validation by `VAL-304`.

---

### `H4` — 13 Unindexed Foreign Keys Causing Cross-Project Table Locks & Slow Cascade Deletes
- **Where:** [01_xxcr_tables.sql](file:///C:/Dev/Gravity-Apex/sql/01_xxcr_tables.sql#L136-L555) and [06_xxcr_api_completeness_tier1_tier2.sql](file:///C:/Dev/Gravity-Apex/sql/06_xxcr_api_completeness_tier1_tier2.sql#L122-L256) (confirmed live via `USER_CONSTRAINTS` / `USER_IND_COLUMNS`).
- **Root Cause:** 13 of 27 foreign keys in `XXCR_*` have **no index with the FK column in position 1**:
  - `XXCR_STG_SITES(STG_CUST_ID)`, `XXCR_STG_SITE_USES(STG_CUST_ID)`, `XXCR_STG_SITE_USES(STG_SITE_ID)`, `XXCR_STG_CONTACTS(STG_CUST_ID)`, `XXCR_STG_PROFILE_AMTS(STG_CUST_ID)`, `XXCR_STG_PROFILE_AMTS(STG_SITE_USE_ID)`, `XXCR_STG_ACCT_RELATES(STG_CUST_ID)`, `XXCR_STG_PAYMENT_INSTR(STG_CUST_ID)`, `XXCR_STG_PAYMENT_INSTR(STG_SITE_USE_ID)` — all existing indexes lead with `PROJECT_ID` (`(PROJECT_ID, STG_*_ID)`).
  - `XXCR_STG_CONTACTS(STG_SITE_ID)`, `XXCR_STG_ACCT_RELATES(RELATED_STG_CUST_ID)` (`ON DELETE SET NULL`), `XXCR_PROJECT_ACCESS(USER_NAME)`, and `XXCR_XLS_IMPORTS(PROJECT_ID)` — **no index on the FK column at all**.
- **Impact:** In Oracle, deleting parent rows (`delete from xxcr_stg_customers where project_id = p_project_id` during `extract_project_data` when `extract_project_data` wipes staging, or deleting from `xxcr_app_users`) without a leading-column FK index acquires a **table-wide TM lock across all projects** (blocking concurrent users editing Project 41 while Project 1 re-extracts) and forces per-parent-row scans on 11k+ child rows.

---

### `H5` — AI Duplicate Review Orphans on Re-Extract, Unintended Page 40 Process Execution & `XXCR_AI_PKG` Hardening Gaps
- **Where:** [15_xxcr_ai_dup_review.sql](file:///C:/Dev/Gravity-Apex/sql/15_xxcr_ai_dup_review.sql#L365-L693), [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx#L10-L379) & `#L962-L1055`, [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L1262-L1305) & `#L1520-L1531`, and [application.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx#L90-L97).
- **Specific Defects:**
  1. **Orphaned AI Suggestions After Re-Extract:** `extract_project_data` does not delete `xxcr_ai_dup_suggestions where project_id = p_project_id` (and `get_project_work_counts` ignores AI suggestions). Because re-extraction regenerates all `stg_cust_id` / `dup_id` keys, Page 40's outer-joined `ai-dup-review-ig` retains dead `Stg#<old_id>` suggestions (`CURRENT_RESOLUTION = 'NO LONGER LISTED'`).
  2. **Unintended `apply-dup-resolutions` Execution on AI Buttons:** Page 40 process `apply-dup-resolutions` (seq 20, [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx#L984-L987)) uses `requestIsNotContainedInValue: SWITCH_PROJECT`, so clicking **`Run AI Review (Background)`** or **`Apply AI Suggestions`** also runs `apply-dup-resolutions` (`find_duplicates` + `validate_project`) and flashes `"Duplicate scan and resolution actions applied..."` alongside the AI message.
  3. **Missing Primary Key on `ai-dup-review-ig`:** Verified live in `APEX_APPL_PAGE_IGS`: `ai-dup-review-ig` is the **only** Interactive Grid of all 16 IGs in App 600 with `PK_COL_CNT = 0` (`SUGGESTION_ID` lacks `primaryKey: true` despite `singleRowView` being enabled).
  4. **Missing `sync_deltas` & Discarded Count in `apply-ai-suggestions`:** `XXCR_AI_PKG.apply_suggestions` calls `resolve_duplicate(..., p_rescan => false)` followed by `find_duplicates` + `validate_project`, omitting `sync_deltas(p_project_id)`. Page 40 process `apply-ai-suggestions` discards `l_cnt`, displaying a static `"AI suggestions applied..."` banner even when `0` suggestions qualified; `P40_AI_MIN_CONF` has no `50..100` validation on Page 40.
  5. **`XXCR_AI_PKG` Internal Edge Cases:**
     - `review_duplicates` (`#L544-L552`) skips `can_admin_project` authorization whenever `p_run_as` is passed outside an APEX session (`sys_context('APEX$SESSION','APP_USER') is null`).
     - `start_review_jobs` (`#L609-L645`) executes explicit `commit;` and `dbms_scheduler.create_job` (implicit DDL commit) mid-APEX page accept processing.
     - `parse_reply` (`#L368-L376`) calls `dbms_lob.substr(p_text, 32000, 1)` — on `AL32UTF8`, 32,000 characters with multi-byte glyphs can exceed 32,767 bytes and raise `ORA-06502` (use `8000` chars), and `instr(l_txt, '}', -1)` breaks if trailing prose contains `{...}`.
     - `MACHINES` vs `AFTERMARKET` guard (`#L592-L597`) concatenates `l_surv_name || ' ' || l_cand_name` instead of testing opposite sides (`(surv has MACHINES and cand has AFTERMARKET) or vice versa`), misfiring if one account name contains both words.
     - [application.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/application.apx#L90-L97) leaves `generativeAi { service: @/aws-bedrock-gpt-6-1-sol }` with no consent message while `XXCR_AI_PKG` hardcodes `aws-anthropic-opus-5-5`.

---

### `H6` — Maker-Checker Self-Approval Bypass on Payment Instruments + Account-Level Multi-Currency `VAL-305` Blind Spot
- **Where:** [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L5028-L5055), `#L5486-L5503`, and `#L5541-L5578`.
- **Two Defects:**
  1. **Maker-Checker Bypass on `TGT_RECEIPT_METHOD_NAME` (`VAL-304`):** `VAL-304` inserts invalid Receipt Method findings with `entity_level = nvl2(pmt.stg_site_use_id, 'SITE_USE', 'CUSTOMER')` and `stg_row_id = nvl(pmt.stg_site_use_id, pmt.stg_cust_id)`. However, editing `XXCR_STG_PAYMENT_INSTR` logs `entity_level = 'PAYMENT_INSTR'` and `stg_row_id = stg_pmt_id` in `XXCR_STG_EDIT_LOG`. When `acknowledge_warning` calls `get_row_editor(l_err.entity_level, l_err.stg_row_id)`, it looks up `'CUSTOMER'`/`'SITE_USE'` instead of `'PAYMENT_INSTR'`, misses the edit, and allows a `ROLLOUT_ADMIN` who introduced the bad receipt method to waive their own warning **without** Break-Glass Override (`AdminOverride=Y`).
  2. **Account-Level Multi-Currency Credit Limits Skipped by `VAL-305` (`#L5500`):** `VAL-305` filters `and pa.stg_site_use_id is not null`, silently ignoring Account-level multi-currency credit limit rows (`pa.profile_level = 'ACCOUNT'`, `stg_site_use_id is null`) where `Order Credit Limit > Overall Credit Limit`.

---

## 4. Medium & Low Findings (`M1`–`M6`, `L1`–`L3`)

### Medium Findings
- **`M1` — Unvalidated BSV & Regex Inputs + Pre-Guard `@ADG` LOV Refresh on Page 1:**
  - [p00001-home.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00001-home.apx#L1290-L1488) & [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L1063): `P1_TGT_BSV`, `P1_BULK_BSV`, and `P1_NEW_TGT_BSV` have no `maxLength: 30` or segment-delimiter check — entering `>30` characters throws raw `ORA-06502`, and entering a dot (e.g. `311.0000`) turns every 9-segment GL account into a 10-segment string.
  - `P1_AWP_SEG7_RE` and `P1_NEW_SEG7_RE` have no regex syntax validation (`regexp_instr('1000', :P1_AWP_SEG7_RE)` check), so a malformed regex aborts `@ADG` extraction with raw `ORA-12725`/`ORA-12726`.
  - In `run-adg-extract` ([p00001-home.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00001-home.apx#L1395-L1425)), expensive remote `refresh_ou_cache` + `refresh_ebs_ref_lovs` (17 `UNION ALL` queries over `@ADG`) run **before** `extract_project_data` checks the `ORA-20530` `Confirm Re-Extract` guard.
- **`M2` — Page 80 Security Console Blind Login Audit Trail, Tab 2 `ROLLOUT_ADMIN` LOV Bug & `@` Username Contradiction:**
  - **Blind Login Audit Since Dec 3:** After migrating authentication to `XX_TMS_SECURITY_PKG.authenticate_ebs` ([authentications.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/authentications.apx#L14)), login/lockout events write to `XX_TMS_ADMIN_AUDIT`, while Page 80 Tab 4 (`audit-ig`, [p00080-security-admin.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00080-security-admin.apx#L18-L33)) queries only `XXCR_ACCESS_AUDIT` (`0` login events visible since `2026-12-03 15:02`).
  - **Tab 2 `load-origin-defaults` Sets Invalid LOV Value (`#L1705`):** Selecting a global `ROLLOUT_ADMIN` user in `P80_ACC_USERNAME` sets `:P80_ACC_ROLE_CODE := u.role_code` (`'ROLLOUT_ADMIN'`), which is not in `P80_ACC_ROLE_CODE`'s 3-option static LOV (`displayExtraValues: false`), and `P80_ACC_USERNAME` (`#L1307-L1320`) includes disabled users (`APEX.CONV`).
  - **Username `@` Mismatch & Stale Help Copy:** Page 80 `val-p80-username-fmt` (`#L1602`) and `XXCR_SECURITY_PKG.valid_username` (`^[A-Z0-9][A-Z0-9._@-]*$`) allow `@` (contradicting their own error message text), whereas Page 9999 `Reject Email Username` blocks `@` at login. Tab 2 help HTML (`#L317`) still claims per-project overrides govern `Extract from @ADG`.
- **`M3` — Page 50 `ACK_YN` Editable on `ERROR` & `INFO` (`3,978` `VAL-404`) Rows + Double Success Message:**
  - In [p00050-validation-phase.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00050-validation-phase.apx#L156-L185), `ACK_YN` has no row-level `readOnly` expression (`:SEVERITY <> 'WARNING'`). Editing `ACK_YN = 'Y'` on any of Project 1's `3,978` `INFO` (`VAL-404`) rows throws misleading `ORA-20535` (*"ERROR-severity blockers cannot be waived"*), while saving `'N'` on an unacknowledged row logs spurious `WARNING_UNACK` rows in `XXCR_ACCESS_AUDIT`.
  - `run-validation-actions` (`#L486-L545`) sets `apex_application.g_print_success_message` in PL/SQL while also declaring static `successMessage`.
- **`M4` — Page 10 Empty-Upload False Banner, `0`-Project `ORA-01403` Crash, Missing Tab 6/7 Validators & Stale `multi_curr_summary`:**
  - Clicking `Upload Connected Workbook & Apply Changes` with `:P10_EXCEL_FILE is null` ([p00010-customers-sites.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00010-customers-sites.apx#L4835-L4857)) loops `0` times without error and displays a green success banner (*"...applied across all 4 entities..."* — also stale 4-entity copy).
  - `download-connected-xlsx` (`#L4737-L4740`) lacks an authorization scheme and throws unhandled `ORA-01403: no data found` before header if `l_proj_id is null` (user with `all_projects_yn = 'N'` and `0` assigned projects).
  - `@payment-instr-ig` and `@acct-relates-ig` have no pre-save IG row validations; `lov_exists` ([02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L691)) skips `org_id` filtering whenever `l_eff_org_id is null`; and `sync_deltas` never refreshes `xxcr_stg_site_uses.multi_curr_summary` after Tab 5 edits or exclusions.
- **`M5` — `EXACT_NORMALIZED_ADDRESS` Similarity Score Skew (`69%` Instead of `100%`):**
  - In [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4145-L4148), `ADDRESS_SITE` sets `match_rule = 'EXACT_NORMALIZED_ADDRESS'` when `s1.norm_address_key = s2.norm_address_key`, yet still computes `jaro_winkler_similarity(upper(s1.tgt_address1), upper(s2.tgt_address1))` (producing scores as low as **`69%`** live on Project 1, unlike `SITE_USE` `#L4238` which assigns `100`).
- **`M6` — Page 90 Live Dictionary Cross-Project Totals & Stale Architecture / Validation Documentation:**
  - `live-dict-ig` ([p00090-about.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00090-about.apx#L18-L62)) executes `select count(*) from xxcr_stg_*` **without `where project_id = ...`** (summing rows across Project 1 + Project 41) and omits `XXCR_STG_EDIT_LOG` and `XXCR_AI_DUP_SUGGESTIONS`.
  - Tab 7 (`#L927-L937`) still documents retired `XXCR_SECURITY_PKG.AUTHENTICATE` + `XXCR_SEC_CONFIG` (`erpdev4tex.terex.com`) instead of `XX_TMS_SECURITY_PKG` (Prod EBS via App 400); Tab 5 (`#L1073-L1182`) omits `VAL-304`, `VAL-306`, `VAL-307`, and `VAL-404`; Tab 2 still claims all IG downloads are disabled (`ai-dup-review-ig` enables download).

### Low Findings
- **`L1` — [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md) Drift vs Live `APEXQ_AWS`:** Lists Project 1 `TGT_BSV` as `NULL` (live is `'311'`), omits today's `XXCR_APP_USERS` updates (`CAMERON.BURRY = DATA_STEWARD`, `CHRISTIAN.ADERBAUER = ROLLOUT_ADMIN`), and omits `XXCR_AI_PKG` / `XXCR_AI_DUP_SUGGESTIONS` from the architecture inventory.
- **`L2` — Static Success Banners Discarding `OUT` Counts:** Page 10/40 `run-auto-exclude-dups` and Page 40 `apply-ai-suggestions` discard `l_cnt` and print unconditional action-applied messages even when `0` rows changed.
- **`L3` — Legacy `XXCR_SEC_CONFIG` Table & SQL Formatting Drift:** `XXCR_SEC_CONFIG` (`1` row pointing to `erpdev4tex.terex.com`) is unused at runtime since Dec 3 TMS auth unification; new PL/SQL/SQL scripts (`14`, `15`) use leading `and`/`or` and spaced `=` predicates rather than the workspace's compact EBS `coding-standards` style.

---

## 5. Recommended Remediation Sequence

1. **Wave 1 — Core Data Integrity, SoD & Extraction Blockers (`C1`, `C2`, `C3`, `H1`, `H4`, `H6`):**
   - Skip no-op row `UPDATE`s in `process_excel_upload` and add column-diff guards to all 7 `XXCR_STG_*_BIU_TRG` triggers (`C1`).
   - Fix `find_duplicates` survivor ranking (`exact_match desc, similarity_score desc, surv_rnk asc`), pair-level `(stg_row_id, matched_stg_id)` `KEEP_BOTH_OVERRIDE` scoping, `EXACT_NORMALIZED_ADDRESS = 100` (`M5`), and `resolve_duplicate` `REUSE_EXISTING` guard + survivor chain/delta handling (`C2`).
   - Expand `XXCR_STG_SU_CODE_CK` + `enrich_project_api_data` site-use code allowlist (`C3`), add the 13 missing leading-column FK indexes (`H4`), enforce true SoD lattice meet in `XXCR_SECURITY_PKG` (`H1`), and fix Payment Instrument `get_row_editor` + Account-level `VAL-305` (`H6`).
2. **Wave 2 — GL/Tax Editability, Connected Excel & AI Duplicate Review Hardening (`H2`, `H3`, `H5`):**
   - Expose `TGT_TAX_CODE`, `TGT_GL_TAX_CONCAT`, and `TGT_GL_FREIGHT_CONCAT` across Page 10 Tab 3, Page 15 Drawer, `validate_site_use_row`, Connected `.xlsx` export/import, and all-4-account `VAL-302` + `l_bsv_pos` extract remap (`H2`).
   - Fix Connected `.xlsx` auto-excluded child delta false positives and scope/deduplicate/expand `9_EBS_LOVs` for the project's effective OU (`H3`).
   - Clean up `xxcr_ai_dup_suggestions` on re-extract, tighten Page 40 `apply-dup-resolutions` server-side condition, add `primaryKey: true` on `SUGGESTION_ID`, call `sync_deltas`, and harden `XXCR_AI_PKG` (`H5`).
3. **Wave 3 — Page 1 / 10 / 50 / 80 / 90 UX Guards & Documentation Sync (`M1`–`M6`, `L1`–`L3`):**
   - Add Page 1 BSV/Regex validations and pre-check the re-extract guard before `@ADG` LOV refresh (`M1`); unify `XX_TMS_ADMIN_AUDIT` App 600 login events into Page 80 Tab 4 and fix Tab 2 LOV/defaults & `@` rule (`M2`); lock `ACK_YN` to `WARNING` rows on Page 50 (`M3`); add `P10_EXCEL_FILE` required validation, `0`-project guard, and `multi_curr_summary` refresh (`M4`); and update Page 90 & [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md) (`M6`, `L1`–`L3`).

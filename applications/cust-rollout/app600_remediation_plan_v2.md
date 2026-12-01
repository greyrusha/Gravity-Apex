# App 600 (`CUST-ROLLOUT` / `XXCR_*`) Remediation Plan, v2

> **v2 (29-Nov-2026):** this version corrects the original plan ([app600_remediation_plan.md](app600_remediation_plan.md)) after checking it against the repo and live `APEXQ_AWS`. Every change is tagged **[v2]**. Summary of what changed:
> - **C1:** D2 maker-checker cannot use `updated_by` as it stands. It is only set on insert, never on update. Wave 1 now starts by making the staging audit columns reliable (new step W1-0).
> - **C2:** The H2 work count used `modified_yn`, which misses include/exclude changes, notes and duplicate exclusions. It now counts user changes since the last extract.
> - **C3:** H3 constraint change: the D1 cleanup must run first, plus a check for other existing over-grants.
> - **C4:** New error codes moved to `-20530`+. `-20410` was already used by `create_project`.
> - **C5:** M7 `cookiePath = /ords/r/gl_accounts/cust-rollout/` would drop sessions on the `f?p=` links (page 15 drawer, pages 20/30). Leave the path blank (the APEX default) instead.
> - **C6:** H4 TAX_CODE source corrected to the ZX tables. RECEIPT_METHOD simplified to use `ar_receipt_method_accounts_all.org_id`.
> - **C7:** The H5 data-loss parts move into Wave 1 (or uploads are frozen until Wave 2).
> - **C8:** M3 adds a cross-validation rule check, done set-based once per distinct combination.
> - **C9:** New pre-wave backup/rollback gate and deployment-window rule.
>
> Verified: the repo `sql/02_xxcr_packages.sql` and `sql/04_xxcr_multi_project_and_security.sql` package bodies match live AWS line for line, ignoring whitespace and comments. VAL-402 split: CUSTOMER 98 + SITE 279 + SITE_USE 247 = 624, plus CONTACT 3,844, total 4,468.

**Source Review:** [app600_review.md](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/app600_review.md) (`APEXQ_AWS`, `GL_ACCOUNTS`, `29-Nov-2026`)  
**Target Scope:** Oracle APEX `26.2` App `600` (`CUST-ROLLOUT`), `XXCR_ROLLOUT_PKG`, `XXCR_SECURITY_PKG`, and `XXCR_*` staging/security DDL (`Project 1: AU_AWP_17001_ROLLOUT`)  
**Workspace Root:** `C:\Dev\Gravity-Apex`

---

## 1. Executive Summary & Audit Verdict

Every **High (`H1`–`H5`)** and **Medium (`M1`–`M6`)** finding in [app600_review.md](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/app600_review.md) is **100% confirmed** in the live codebase, along with `6` Low tidy-up items. Before UAT cleansing begins on `Project 1`, the data-loss, Segregation of Duties (SoD), and Excel import defects (`H1`, `H2`, `H3`, `H5`, `M6`, `M1`) should be remediated.

Four environment and Oracle EBS R12.2 nuances directly shape the fixes and prevent regressions:

1. **`M7` — Internal HTTP `:7779` Cookie Constraint:** Users currently access ORDS over internal HTTP (`http://awndb010.terex.local:7779/ords/r/gl_accounts/cust-rollout/`). Setting `COOKIE_SECURE = 'Y'` (`secure: true`) before TLS/HTTPS is enabled on ORDS will cause browsers to drop the session cookie and lock everyone out (documented in [ebs-tca-rollout.md](file:///C:/Dev/Gravity-Apex/.agents/rules/ebs-tca-rollout.md#L7) and [HANDOFF.md](file:///C:/Dev/Gravity-Apex/HANDOFF.md#L61)). Turn off the Developer Toolbar outside dev now, and defer `secure: true` until ORDS moves to HTTPS. **[v2] Do not narrow `cookiePath` to `/ords/r/...`:** the app builds `f?p=&APP_ID.:15:...` links (page 15 drawer, redirect pages 20/30), which resolve to `/ords/f?p=...`, outside that path, so the browser would not send the session cookie. Blank the custom `/ords/` path so APEX derives its default, then regression-test every link type.
2. **`H4` — EBS OU-Striped vs. Global Tables & `TBD` Mode:** In Oracle EBS R12.2, `AR_COLLECTORS` is global (not org-striped) and `QP_LIST_HEADERS_B` is global unless `ORIG_ORG_ID`/MOAC pricing security is enabled. Additionally, `Project 1` operates in `TBD` early-cleansing mode (`tgt_org_id IS NULL`), so OU filtering in `lov_exists` must resolve `coalesce(tgt_org_id, src_org_id)` and scope any `src_*` fallback to the active `project_id`.
3. **`M3` — Target COA Dynamic Insertion:** If the Target Chart of Accounts (`tgt_coa_id`) has Dynamic Insertion enabled, valid new-BSV combinations will not exist in `gl_code_combinations@adg` until first use. Validation must check `gl_code_combinations@adg` first and fall back to active segment values in `fnd_flex_values@adg` (`WARNING` when Dynamic Insertion is enabled, `ERROR` when disabled).
4. **`H3` — `APEX.CONV` & Maker-Checker Scope:** `APEX.CONV` is a shared/service account holding a Project `1` `ROLLOUT_ADMIN` override in `xxcr_project_access`. Removing that override and enforcing Maker-Checker requires choosing between row-level vs. project-wide edit-vs-ack checks so solo UAT testing is not unnecessarily blocked.

---

## 2. Open Decisions Requiring User Sign-Off Before Execution

| # | Finding | Decision Needed | Options |
|---|---|---|---|
| **D1** | `H3` | `APEX.CONV` Project `1` override | **(Recommended)** Remove `APEX.CONV`'s Project `1` `ROLLOUT_ADMIN` row in `xxcr_project_access` (and confirm whether `APEX.CONV` should stay active as `DATA_STEWARD` or be disabled before UAT). |
| **D2** | `H3` | Maker-Checker enforcement granularity on `ACK_YN` | **Option A (Recommended):** Row-level check (`ack_by <> stg_row.user_updated_by`) on all roles plus project-wide block for `FINANCE_APPROVER` if they edited any staging row; optional audited `ROLLOUT_ADMIN` break-glass.<br>**Option B:** Strict project-wide block for all users—any user who modified any staging row since last extract/validate cannot acknowledge any warning.<br>**[v2] Prerequisite for either option:** step W1-0 (reliable user-edit audit columns). Today `updated_by` holds the extracting user forever. |
| **D3** | `M7` | Session cookie `secure` attribute | **(Recommended)** Keep `COOKIE_SECURE = 'N'` until ORDS `:7779` is served over HTTPS/TLS, and turn off the Developer Toolbar outside dev now. **[v2]** Blank the cookie path (APEX default) rather than `/ords/r/gl_accounts/cust-rollout/`; see C5. |
| **D4 [v2]** | `H5` | Excel uploads during UAT before Wave 2 | **(Recommended)** Pull the H5 data-loss fixes into Wave 1 (W1-6).<br>**Alternative:** freeze `UPLOAD_EXCEL` (button condition / authorization) until Wave 2 ships. |

---

## 3. Complete Verified Triage Matrix

### High Findings (`H1`–`H5`)

| # | Finding | Verified Code Location | Nuance / Notes | Target Wave |
|---|---|---|---|---|
| **H1** | `validate_project` deletes all `xxcr_val_errors` rows including `ack_yn = 'Y'` on every save | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4215-L4220) | Preserve acks only when `(entity_level, stg_row_id, error_code, column_name, invalid_value)` still matches identically | **Wave 1** |
| **H2** | `extract_project_data` silently wipes staging, dups, val errors, and orphans `xxcr_xls_deltas` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L1228-L1234), [p00001-home.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00001-home.apx#L1068-L1109) | Add server-side `p_force_discard_yn` guard + Page `1` confirm dialog with live work counts | **Wave 1** |
| **H3** | `save_project_access` permits `ROLLOUT_ADMIN` override; `APEX.CONV` holds Project `1` `ROLLOUT_ADMIN`; no maker-checker ack check | [04_xxcr_multi_project_and_security.sql](file:///C:/Dev/Gravity-Apex/sql/04_xxcr_multi_project_and_security.sql#L774-L825) | Confirm **D1** and **D2** before deployment | **Wave 1** |
| **H4** | `xxcr_ebs_ref_lovs.org_id` is `NULL` for all `2,610` rows; `lov_exists` accepts any project's `src_*` values | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L440-L585) | `AR_COLLECTORS` (global) & `QP_LIST_HEADERS_B` caveats; use `coalesce(tgt_org_id, src_org_id)` when `tgt_org_id` is `TBD` | **Wave 3** |
| **H5** | Excel upload: inconsistent blank handling, `$` wipes credit limit, unhandled `ORA-06502`, `p_target_sheet` applies to all tabs, Tabs 5–7 skip `xls_deltas`, `new_rows_added` always `0` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L5750-L6286) | Note `parse_num_clean` already exists at [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L595-L600) but isn't used in `process_excel_upload` | **[v2] Wave 1** (data-loss subset, W1-6) / **Wave 2** (rest) |

### Medium Findings (`M1`–`M7`)

| # | Finding | Verified Code Location | Nuance / Notes | Target Wave |
|---|---|---|---|---|
| **M1** | `Page 40` calls `resolve_duplicate` per row (each running full `find_duplicates` + `validate_project`); `Page 10` calls `cascade_exclusions` twice | [p00040-find-duplicates.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00040-find-duplicates.apx#L516-L528), [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4096-L4097) | Add `p_rescan in boolean default true` to `resolve_duplicate` and run once after loop | **Wave 1** |
| **M2** | `3,844` open `CONTACT` duplicates flood `VAL-402` (`4,468` warnings), making `ACK_ALL_WARNINGS` noisy | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4393-L4405) | Split `CONTACT` duplicates into `VAL-404` (`INFO` or separate filter) | **Wave 2** |
| **M3** | `valid_gl_9seg` only checks 9-segment regex; `VAL-302`/`remap_gl_bsv` hardcode Segment 1 | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L587-L593), [L4340-L4356](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4340-L4356) | Read `GL_BALANCING` segment dynamically; handle COA Dynamic Insertion vs. existing CCIDs | **Wave 3** |
| **M4** | `cascade_exclusions` Part A restores Sites/Site Uses/Contacts on account re-include, but omits Tabs 5–7 (`profile_amts`, `acct_relates`, `payment_instr`) excluded in Part E | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L3248-L3298), [L3400-L3433](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L3400-L3433) | Add matching Part A restore `UPDATE`s keyed on `[AUTO-EXCLUDED: Account]` | **Wave 2** |
| **M5** | `REUSE_EXISTING` overwrites `src_party_site_id`/`src_location_id` without syncing address fields or preserving source lineage | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L4083-L4094) | Preserve `src_party_site_id`, add `tgt_reuse_party_site_id`, and sync survivor `tgt_*` address + `src_addr_hash` | **Wave 2** |
| **M6** | Page `80` allows setting `xxcr_sec_config.enabled_yn = 'N'`, locking out everyone including `ROLLOUT_ADMIN` | [04_xxcr_multi_project_and_security.sql](file:///C:/Dev/Gravity-Apex/sql/04_xxcr_multi_project_and_security.sql#L827-L854) | Enforce anti-lockout guard in `save_ebs_origin` + UI disable/warning | **Wave 1** |
| **M7** | Session cookie `secure = 'N'`, path `/ords/`, Developer Toolbar enabled | [authentications.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/authentications.apx), [ebs-tca-rollout.md](file:///C:/Dev/Gravity-Apex/.agents/rules/ebs-tca-rollout.md#L7) | **Partial:** **[v2]** Blank the custom `/ords/` cookie path (do not use `/ords/r/...`; it breaks `f?p=` links), disable Developer Toolbar outside dev now; defer `secure: true` until HTTPS/TLS on ORDS (**D3**) | **Wave 3** |

### Low Findings (`L1`–`L7`)

| # | Finding | Verified Code Location | Disposition | Target Wave |
|---|---|---|---|---|
| **L1** | `sync_deltas` customer `modified_yn` ignores `tgt_trx_credit_limit` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L3446-L3463) | Add `tgt_trx_credit_limit` check & summary tag | **Wave 2** |
| **L2** | `seed_default_project` runs on every Page `1` load for any role | [p00001-home.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00001-home.apx) | Gate behind `is_admin` and run only as one-time/admin action | **Wave 2** |
| **L3** | Page `15` drawer save lacks lost-update detection | [p00015-edit-record.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/pages/p00015-edit-record.apx) | Add hidden `P15_UPDATED_AT` optimistic lock check on save | **Wave 2** |
| **L4** | `effective_role(null)` with `all_projects_yn = 'N'` uses `fetch first 1` without `ORDER BY` | [04_xxcr_multi_project_and_security.sql](file:///C:/Dev/Gravity-Apex/sql/04_xxcr_multi_project_and_security.sql#L551-L562) | Order deterministically by highest role privilege (`FINANCE_APPROVER` / `DATA_STEWARD` / `VIEWER`, then `project_id`) | **Wave 2** |
| **L5** | Auth schemes are `NOCACHE` and re-run `resolve_active_project` per component | [authorizations.apx](file:///C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout/shared-components/authorizations.apx) | Switch project/role auth schemes to `oncePerPageView` (after ensuring `P0_PROJECT_ID` is resolved consistently) | **Wave 2** |
| **L6** | `create_project` raises raw `ORA-06502` when `project_code > 50` chars | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql) | Validate length/format up front and raise friendly `ORA-20xxx` error | **Wave 2** |
| **L7** | Remaining ANSI joins in helper queries over `@ADG` | [02_xxcr_packages.sql](file:///C:/Dev/Gravity-Apex/sql/02_xxcr_packages.sql#L1268-L1330) | **Low priority:** STEP 0 already uses comma/`(+)` joins; convert any remaining ANSI `@ADG` helper queries only if execution plan review shows degradation | Deferred / Optional |

---

## 4. Detailed 3-Wave Implementation Plan

### Wave 1 — Data-Loss, SoD & Performance Blockers (`H1`, `H2`, `H3`, `M6`, `M1`, plus `H5` data-loss parts per D4)

#### A. Database & PL/SQL Changes (`02_xxcr_packages.sql`, `04_xxcr_multi_project_and_security.sql`, and new DDL migration `07_xxcr_hardening.sql`)
0. **[v2] W1-0 — Reliable user-edit audit columns (prerequisite for H2 and D2):**
   - Verified: `updated_by` on all 7 `xxcr_stg_*` tables is only a column default (the extracting user). The customer, site, site-use and contact `BIU` triggers don't set it, and no package `UPDATE` sets it. `updated_at` is set by 25 system `UPDATE`s (cascade, `sync_deltas`, bulk, dup scans), so it can't tell a user edit from a system one.
   - Add `user_updated_by varchar2(100)` and `user_updated_at timestamp with time zone` to all 7 `xxcr_stg_*` tables (`07_xxcr_hardening.sql`).
   - Set them **only on user-driven paths**: IG DML (a row-level trigger guarded by a package flag `xxcr_rollout_pkg.g_system_update`, set to `TRUE` around system `UPDATE`s), the page 15 drawer save, `process_excel_upload`, `bulk_manipulate_data`, `update_target_scope` and `resolve_duplicate`. Leave the cascade, `sync_deltas`, `find_duplicates` and `validate_project` updates unstamped.
   - Add `last_extract_at` to `xxcr_projects` (set at the end of `extract_project_data`) if it doesn't already exist.
1. **H1 — Preserve Finance Acknowledgements in `validate_project` (`02_xxcr_packages.sql`):**
   - Before `delete from xxcr_val_errors where project_id = p_project_id;`, bulk-collect existing `ack_yn = 'Y'` records into an associative collection / temp structure keyed by:
     `entity_level || '|' || stg_row_id || '|' || error_code || '|' || nvl(column_name,'~') || '|' || nvl(invalid_value,'~')`
     storing `ack_by` and `ack_at`.
   - After inserting all Stage 1–4 validation findings, reapply `ack_yn = 'Y'`, `ack_by`, and `ack_at` for rows matching the exact same key and `invalid_value` (if the underlying `invalid_value` changed, `ack_yn` stays `'N'`).
   - Run the staging-table status rollup (`xxcr_stg_contacts`, `xxcr_stg_site_uses`, `xxcr_stg_sites`, `xxcr_stg_customers`) *after* restoring acks so `WARNING` vs. `VALID` counts remain accurate.
2. **H2 — Re-Extract Protection (`02_xxcr_packages.sql`):**
   - Add `p_force_discard_yn in varchar2 default 'N'` to `xxcr_rollout_pkg.extract_project_data` and add helper `get_project_work_counts(p_project_id, p_mod_cnt out, p_dup_res_cnt out, p_ack_cnt out)`.
   - **[v2]** `p_mod_cnt` must **not** use `modified_yn`. That flag only compares `tgt_*` with `src_*` fields and misses include/exclude toggles, notes and duplicate exclusions. Count rows in all 7 `xxcr_stg_*` tables where `user_updated_at > nvl(last_extract_at, date '1900-01-01')` (W1-0), plus `xxcr_xls_deltas` rows for the project since the last extract.
   - When `p_force_discard_yn <> 'Y'` and any of `(p_mod_cnt + p_dup_res_cnt + p_ack_cnt) > 0`, raise **[v2] `-20530`** with the exact counts (`User-edited staging rows, Resolved duplicates, Acknowledged warnings`) instead of deleting data.
   - When `p_force_discard_yn = 'Y'` is explicitly confirmed, also purge or archive `xxcr_xls_deltas` / `xxcr_xls_imports` references for deleted staging IDs (or mark old `xxcr_xls_imports.status = 'SUPERSEDED'`) so no orphaned row IDs remain.
3. **H3 — SoD Override Guard & Maker-Checker Ack Enforcement (`04_xxcr_multi_project_and_security.sql` & `02_xxcr_packages.sql`):**
   - **[v2] Order matters:** (1) run the approved **D1** cleanup on `APEX.CONV` first; (2) run the pre-check below and resolve every row it returns; (3) only then replace `xxcr_proj_acc_role_ck`. `ALTER TABLE ... ADD CONSTRAINT` validates existing rows and fails with ORA-02293 while any `ROLLOUT_ADMIN` override exists.
     ```sql
     -- Overrides that would violate the new rules (role above global role, or ROLLOUT_ADMIN)
     select pa.project_id, pa.user_name, pa.project_role_code, u.role_code global_role
       from xxcr_project_access pa, xxcr_app_users u
      where u.user_name = pa.user_name
        and pa.enabled_yn = 'Y'
        and (pa.project_role_code = 'ROLLOUT_ADMIN'
             or decode(pa.project_role_code,'FINANCE_APPROVER',3,'DATA_STEWARD',2,'VIEWER',1,9)
              > decode(u.role_code,'ROLLOUT_ADMIN',4,'FINANCE_APPROVER',3,'DATA_STEWARD',2,'VIEWER',1,0));
     ```
     Note: FINANCE_APPROVER and DATA_STEWARD are SoD peers, not a hierarchy. Decide whether a global DATA_STEWARD may receive a project FINANCE_APPROVER grant; the ranking above treats it as an escalation.
   - Update `xxcr_project_access` check constraint (`xxcr_proj_acc_role_ck`) and `xxcr_security_pkg.save_project_access` to disallow `ROLLOUT_ADMIN` as a per-project override (`project_role_code in ('FINANCE_APPROVER', 'DATA_STEWARD', 'VIEWER')`) and block granting a project role higher than the user's global `xxcr_app_users.role_code`.
   - Add `xxcr_rollout_pkg.acknowledge_warning` / `acknowledge_all_warnings` API (replacing direct Page `50` table updates) enforcing **D2** Maker-Checker validation (**[v2]** `ack_by <> row.user_updated_by` / project-edit check on `user_updated_by`, never on `updated_by`) and logging to `xxcr_access_audit`.
4. **M6 — Auth Kill-Switch Anti-Lockout (`04_xxcr_multi_project_and_security.sql`):**
   - In `xxcr_security_pkg.save_ebs_origin`, reject `p_enabled_yn = 'N'` with **[v2] `ORA-20531`** (`Anti-Lockout Guard: EBS Authentication cannot be disabled from the UI; use SQLcl maintenance if intentionally taking App 600 offline.`). Note that `-20527` is free, but keep all new codes in one block (`-20530`+) so they're easy to find.
5. **M1 — Batch Duplicate Resolution & Eliminate Double Cascade (`02_xxcr_packages.sql`):**
   - Add `p_rescan in boolean default true` to `resolve_duplicate`. Only invoke `find_duplicates` and `validate_project` when `p_rescan` is `true`.
   - Remove redundant standalone `cascade_exclusions` calls where `sync_deltas` already runs `cascade_exclusions` immediately afterward.
6. **[v2] W1-6 — H5 data-loss subset (per D4), moved from Wave 2:**
   - `nvl(new, current)` on every column that currently assigns the cell directly. CUSTOMERS: `tgt_account_name`, `tgt_tax_reference`, `tgt_customer_class_code`, `tgt_payment_term_name`, `tgt_overall_credit_limit`. Apply the same audit to SITES (e.g. `tgt_address2`) and SITE_USES (GL concat columns).
   - Use `parse_num_clean` for all credit-limit cells. On `false`, keep the current value and log an `ERROR` delta.
   - Outer exception handler: set `xxcr_xls_imports.status = 'FAILED'` and `error_message = substr(sqlerrm,1,4000)`, then re-raise.
   - The `#CLEAR#` token, the per-row handler, the target-sheet fix, Tabs 5–7 delta logging and `new_rows_added` stay in Wave 2.

#### B. APEX UI Changes (`p00001-home.apx`, `p00040-find-duplicates.apx`, `p00050-validation-phase.apx`, `p00080-security-admin.apx`)
- **Page `1` (`p00001-home.apx`):** Add `P1_FORCE_DISCARD_YN` checkbox (default `N`) and display live `Modified / Resolved / Acked` counts; wire `EXTRACT_ADG` button through a confirmation dialog (`fireOnInit: false`) when existing staging work is present, passing `p_force_discard_yn => nvl(:P1_FORCE_DISCARD_YN, 'N')`.
- **Page `40` (`p00040-find-duplicates.apx`):** Inside the `resolve_duplicate` loop (`lines 516–528`), pass `p_rescan => false` and call `find_duplicates(l_proj_id)` + `validate_project(l_proj_id)` **once** after the loop finishes (when at least 1 row was resolved).
- **Page `50` (`p00050-validation-phase.apx`):** Route warning acknowledgements through `xxcr_rollout_pkg.acknowledge_warning` / `acknowledge_all_warnings` so Maker-Checker rules run consistently for both single-row IG saves and `ACK_ALL_WARNINGS`.
- **Page `80` (`p00080-security-admin.apx`):** Remove `ROLLOUT_ADMIN` from the Project Override Role LOV; lock or remove `'N'` from the EBS Auth Enabled toggle.

#### C. Wave 1 Verification Criteria
- Acknowledge a warning on Page `50`, edit an unrelated customer row on Page `10`, and verify the `ack_yn = 'Y'` row remains acknowledged while any warning whose `invalid_value` changed resets to `'N'`.
- Click Re-Extract on Page `1` with `P1_FORCE_DISCARD_YN = 'N'` on `Project 1` and verify **[v2] `ORA-20530`** blocks data loss and preserves all `1,626` customers / `6,094` sites / `7,142` site uses / `10,651` contacts.
- **[v2]** Exclude one site only (no `tgt_*` change), then try to re-extract. The guard must still block, which proves the count isn't based on `modified_yn`.
- **[v2]** Edit a row on page 10, then run `REVALIDATE`. `user_updated_by` must be the editor, and the system recalculation must not overwrite it.
- **[v2]** Upload a workbook with a blank Target Account Name and `"$1,000"` in Overall Credit Limit. Both existing values must be kept.
- Attempt to grant `ROLLOUT_ADMIN` via `save_project_access` and disable auth via `save_ebs_origin(..., 'N')`; verify both raise anti-escalation / anti-lockout errors.
- Resolve multiple duplicate rows on Page `40` and verify only `1` `find_duplicates` + `1` `validate_project` execution runs.

---

### Wave 2 — Excel Round-Trip, Cleansing Correctness & Low Tidy-Ups (`H5`, `M2`, `M4`, `M5`, `L1`–`L6`)

#### A. Database & PL/SQL Changes (`02_xxcr_packages.sql`, `04_xxcr_multi_project_and_security.sql`, `07_xxcr_hardening.sql`)
1. **H5 — Harden `process_excel_upload` (`02_xxcr_packages.sql`):**
   - Standardize **all 7 worksheet branches** (`CUSTOMERS`, `SITES`, `SITE_USES`, `CONTACTS`, `MULTI_CURR`, `ACCT_RELATES`, `PAYMENT_INSTR`) on one consistent rule:
     - **Blank cell** -> preserve existing `tgt_*` value (`nvl(..., cur_val)`).
     - **Explicit `#CLEAR#` token** -> clear column to `NULL`.
   - Replace inline `to_number(replace(..., ',', ''))` calls with `parse_num_clean` (which strips `,` and `$` and returns `false` for non-numeric junk such as `"TBD"` or `"abc"`), logging an `ERROR` row in `xxcr_xls_deltas` and skipping overwrite of the numeric limit instead of silently nulling it.
   - Fix `p_target_sheet <> 'AUTO'` handling: only process the sheet matching `p_target_sheet` (skipping non-matching sheets in the `.xlsx` workbook rather than forcing `l_mode` onto every tab).
   - Add `log_delta` instrumentation for `MULTI_CURR`, `ACCT_RELATES`, and `PAYMENT_INSTR`.
   - Wrap each row in a `begin ... exception when others then` block (truncating/logging error details to `xxcr_xls_deltas` with `change_type = 'ERROR'` and `applied_yn = 'N'`) and add an outer exception handler updating `xxcr_xls_imports.status = 'FAILED'` and `error_message` instead of leaving orphaned `PARSED` rows.
   - Track/report `new_rows_added` accurately (or document explicitly as update-only round-trip if row creation in Excel is not supported).
2. **M2 — De-Noise `VAL-402` Contact Duplicates (`02_xxcr_packages.sql`):**
   - Split `CONTACT` duplicate warnings out of `VAL-402` into `VAL-404` (severity `'INFO'` or dedicated filter on Page `50`) so `VAL-402` and `ACK_ALL_WARNINGS` focus on Customer, Site, and Site-Use duplicates.
3. **M4 — Complete `cascade_exclusions` Part A Restore (`02_xxcr_packages.sql`):**
   - Add matching restore `UPDATE` statements in Part A for `xxcr_stg_profile_amts`, `xxcr_stg_acct_relates`, and `xxcr_stg_payment_instr` keyed on `[AUTO-EXCLUDED: Account]` when parent Customer/Site Use returns to `include_yn = 'Y'`.
4. **M5 — Non-Destructive `REUSE_EXISTING` Site Lineage (`07_xxcr_hardening.sql` & `02_xxcr_packages.sql`):**
   - Add `tgt_reuse_party_site_id` / `tgt_reuse_location_id` columns to `xxcr_stg_sites` so `src_party_site_id` and `src_location_id` remain an immutable source snapshot.
   - Copy the survivor's `tgt_*` address fields and `src_addr_hash` cleanly on `REUSE_EXISTING` so `sync_deltas` does not flag a false `NEW_ADDRESS` divergence.
5. **Low Tidy-Ups (`L1`–`L6`):**
   - `L1`: Add `nvl(tgt_trx_credit_limit, -1) <> nvl(src_trx_credit_limit, -1)` to `sync_deltas` customer `modified_yn`.
   - `L2`: Remove unconditional `seed_default_project` from Page `1` load; restrict to admin-only / one-time setup.
   - `L3`: Add `P15_UPDATED_AT` optimistic locking check to `Page 15` save process (**[v2] `ORA-20532`** on concurrent edit; `-20410` is already raised by `create_project`).
   - `L4`: Add deterministic `order by decode(project_role_code,'FINANCE_APPROVER',1,'DATA_STEWARD',2,'VIEWER',3,9), project_id` to `effective_role(null)`.
   - `L5`: Set App `600` project/role authorization schemes in `authorizations.apx` to `oncePerPageView` (after validating `P0_PROJECT_ID` is resolved before authorization evaluation).
   - `L6`: Validate `length(trim(p_project_code)) <= 50` in `create_project` with a friendly **[v2] `ORA-20533`** message.

#### B. Wave 2 Verification Criteria
- Round-trip test an `.xlsx` upload containing: (a) blank cells -> existing values retained; (b) `#CLEAR#` -> cleared to `NULL`; (c) `"$1,500"` -> parsed as `1500`; (d) `"N/A"` in credit limit -> row rejected into `xxcr_xls_deltas` (`ERROR`), other valid rows applied; (e) oversized >30-char Action -> row-level `ERROR` logged, import finishes with status `'APPLIED'` (or `'APPLIED_WITH_ERRORS'`); (f) `MULTI_CURR`/`ACCT_RELATES`/`PAYMENT_INSTR` edits -> logged in `xxcr_xls_deltas`.
- Exclude then re-include a Customer on Page `10`; verify child rows across all 6 dependent tables (`sites`, `site_uses`, `contacts`, `profile_amts`, `acct_relates`, `payment_instr`) restore to `include_yn = 'Y'`.
- Run `validate_project(1)` and confirm `VAL-402` count drops from `4,468` to `624` (with `3,844` `CONTACT` duplicates cleanly separated under `VAL-404`).

---

### Wave 3 — Target OU/COA Validation & Cookie Hygiene (`H4`, `M3`, `M7`)

#### A. Database, `@ADG` LOVs & APEX Auth Changes
1. **H4 — OU-Aware Reference LOV Cache (`02_xxcr_packages.sql`, `xxcr-lovs.apx`):**
   - Populate `xxcr_ebs_ref_lovs.org_id` in `refresh_ebs_ref_lovs` for truly OU-striped EBS domains:
     - `ORDER_TYPE`: `oe_transaction_types_all.org_id`
     - `WAREHOUSE`: `org_organization_definitions.operating_unit`
     - `TAX_CODE` **[v2]**: from the E-Business Tax setup, `zx_rates_b@adg` (`active_flag = 'Y'`, effective dates) via `zx_regimes_b` / `zx_subscription_details` for the OU's or legal entity's configuration owner (`zx_party_tax_profile`, `party_type_code = 'OU'`). `hz_cust_site_uses_all.org_id` is not a tax-code source. Confirm against the existing `TAX_CODE` query in `refresh_ebs_ref_lovs` first.
     - `RECEIPT_METHOD` **[v2]**: `ar_receipt_method_accounts_all@adg.org_id` directly (it is org-striped); no `ce_bank_acct_uses_all` join is needed.
   - Keep global domains (`CUSTOMER_CLASS`, `PROFILE_CLASS`, `COLLECTOR`, `COUNTRY`, `CURRENCY`, `PAYMENT_TERM`, `FOB`, `FREIGHT_TERM`, `STATEMENT_CYCLE`, `AUTOCASH_RULE`, `GROUPING_RULE`, `DUNNING_SET`) with `org_id IS NULL` (for `PRICE_LIST`, verify `orig_org_id` usage in `qp_list_headers_b@adg` before striping).
   - Update `lov_exists(p_domain, p_val, p_project_id default null)` to filter by `(org_id is null or org_id = l_effective_org_id)` where `l_effective_org_id := coalesce(l_proj.tgt_org_id, l_proj.src_org_id)`, and restrict the historical `src_*` fallback strictly to `project_id = p_project_id` (or drop fallback once `tgt_org_id` is set).
   - Update dynamic Popup LOVs in `shared-components/lovs/lov-*.apx` to bind `:P0_PROJECT_ID` / effective OU so stewards only pick valid Target OU values.
2. **M3 — Dynamic `GL_BALANCING` Segment & COA Validation (`02_xxcr_packages.sql`):**
   - Add helper `get_balancing_segment_num(p_coa_id in number)` reading `fnd_segment_attribute_values@adg` where `segment_attribute_type = 'GL_BALANCING'` and `attribute_value = 'Y'`.
   - Update `remap_gl_bsv` and `VAL-302` to replace/check the **actual** balancing segment index rather than assuming Segment 1.
   - Add Target COA validation (`VAL-306`) when `tgt_coa_id` is populated: check `gl_code_combinations@adg` (`chart_of_accounts_id = tgt_coa_id`, `enabled_flag = 'Y'`, `summary_flag = 'N'`, active dates); if no CCID exists, verify whether `fnd_id_flex_structures@adg.dynamic_inserts_allowed_flag = 'Y'` and validate individual segments against `fnd_flex_values@adg` (`WARNING` for uncreated dynamic combination, `ERROR` when invalid segment or Dynamic Insertion = `'N'`).
   - **[v2] Cross-validation rules:** a new combination created by dynamic insertion must also pass the target COA's CVRs (`fnd_flex_vdation_rules@adg` / `fnd_flex_validation_rule_lines@adg`, include/exclude ranges). Otherwise a combination shown as `WARNING` fails at load. Flag a CVR violation as `ERROR`.
   - **[v2] Performance:** collect the **distinct** `tgt_gl_*_concat` values for the project into a local table first (7,142 site uses produce far fewer distinct combinations). Then resolve them in one set-based query over `@ADG` with `DRIVING_SITE`, comma joins and no `WITH ... MATERIALIZE`. Never run a per-row remote lookup inside `validate_project`. Use the per-row validator (`validate_site_use_row`) only for single grid/drawer rows.
3. **M7 — Session Cookie Path & Toolbar Hygiene (`authentications.apx`, `application.apx`):**
   - **[v2]** Do **not** set `cookiePath` to `/ords/r/gl_accounts/cust-rollout/`: the `f?p=` links (page 15 drawer, pages 20/30 redirects) resolve to `/ords/f?p=...`, outside that path, and would lose the session. Blank the custom `/ords/` path so APEX derives its default, and keep the unique cookie name `XXCR_APP600`, which already stops it clashing with App 500. Regression-test login, IG save, the drawer, Excel download/upload and the redirect pages.
   - Disable Developer Toolbar in runtime/non-dev deployment config.
   - **Deferred per D3:** Keep `COOKIE_SECURE = 'N'` while ORDS serves App `600` over internal HTTP `:7779`; switch to `secure: true` as part of ORDS HTTPS/TLS cutover.

#### B. Wave 3 Verification Criteria
- Confirm `xxcr_ebs_ref_lovs` stores non-null `org_id` for `ORDER_TYPE`, `WAREHOUSE`, `TAX_CODE`, and `RECEIPT_METHOD`, and that an `ORDER_TYPE` from a foreign OU fails `validate_site_use_row` / `VAL-304`.
- Confirm `get_balancing_segment_num(17001 COA)` resolves `SEGMENT1` dynamically and `VAL-306` catches an invalid segment value in `tgt_gl_rec_concat`.
- Verify login succeeds over internal HTTP `:7779` after the cookie path change, **[v2]** and that the page 15 drawer (`f?p=` link) opens in the same session without a re-login.

---

## 5. Mandatory Deployment & Verification Gate Checklist

For every wave deployed to `APEXQ_AWS`:
0. **[v2] Backup & Rollback Gate (before any change):**
   - Export app 600 (`apex export -applicationid 600`) and spool the current `XXCR_ROLLOUT_PKG` / `XXCR_SECURITY_PKG` source plus the XXCR DDL to `applications/cust-rollout/db/` with a date suffix. The 29-Nov-2026 baseline is already there: `xxcr_packages_aws_20261129.sql`, `xxcr_tables_ddl_aws_20261129.sql`.
   - Copy the affected data before running data-changing DDL or scripts, e.g. `create table xxcr_project_access_bk_<yyyymmdd> as select * from xxcr_project_access;` (and `xxcr_val_errors` before the first H1 deployment).
   - Rollback = re-import the previous app export + recompile the previous package source.
   - **Deployment window:** recompiling the packages discards package state in every connected session (ORA-04068 on the next call). Deploy outside UAT hours and ask users to log out first.
1. **SQLcl Connection Rule:** Always connect via `sqlcl_run('conn -name APEXQ_AWS')` — **never** use the MCP `connect` tool (which forces JDBC `autoCommit = true` and causes `ORA-17274` on `apex import`).
2. **PL/SQL Compilation Gate:** Run `set define off`, compile specs (`.pks`) before bodies (`.pkb`), and verify `0` rows in `USER_ERRORS` and `0` invalid `XXCR%` objects in `USER_OBJECTS`.
3. **APEXlang Validation Gate:** Run `apex validate -input "C:/Dev/Gravity-Apex/applications/cust-rollout/cust-rollout"` and confirm `Validation successful.` with **0 errors and 0 warnings**.
4. **APEX Import & SQL Parse Gate:** Import via `apex import -id 600` using `deployments/default.json` (`GL_ACCOUNTS`), verify all dynamic region/LOV queries via `DBMS_SQL.PARSE`, and run end-to-end functional checks per wave against `Project 1`.

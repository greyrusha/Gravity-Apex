# App 600 re-review after Waves 1–3 (APEXQ_AWS, 2026-11-29)

Scope: the live `XXCR_ROLLOUT_PKG`, `XXCR_SECURITY_PKG`, `XXCR_CTX_PKG` and staging triggers (pulled from `user_source`), the deployed App 600 metadata (`apex_application_*`), the repo `.apx` files, and read-only data checks on project 1. Nothing was executed that writes data: `validate_project`, the Excel upload and the ack paths were read, not run.

## 1. Verified fixed (live)

| Item | Live evidence |
|---|---|
| Compile state | All `XXCR%` objects VALID, `user_errors` empty |
| W1-0 audit columns | `USER_UPDATED_BY/AT` on all 7 `xxcr_stg_*` tables; triggers stamp only when `xxcr_ctx_pkg.is_system_update` is false; `xxcr_projects.last_extract_at` exists. 0 rows stamped so far (no user edits since deploy) |
| H1 ack preservation | `validate_project` snapshots acks keyed on entity/row/code/column/value and re-applies them before the status rollup |
| H2 re-extract guard | `extract_project_data` raises -20530 from `get_project_work_counts` unless `p_force_discard_yn = 'Y'`; system pass wrapped |
| H3 SoD | `xxcr_project_access` is empty; `XXCR_PROJ_ACC_ROLE_CK` is ENABLED VALIDATED for FINANCE_APPROVER/DATA_STEWARD/VIEWER only; backup `XXCR_PROJECT_ACCESS_BK_20261129` (1 row) |
| H4 OU-aware LOVs | `org_id` now set for ORDER_TYPE 162/162, RECEIPT_METHOD 190/190, TAX_CODE 1569/1569, WAREHOUSE 225/226 (only org 000 master is NULL, which is correct). `lov_exists` filters by `coalesce(tgt_org_id, src_org_id)` and the `src_*` fallback is limited to this project in TBD mode |
| VAL-304 | 14 findings, spot-checked against EBS: `AU-FINANCED` is end-dated 14-DEC-2019 in OU 14474 and `US-AFTERMARKET` belongs to OU 122. These are real findings, not false positives |
| M2 de-noise | VAL-402 down from 4,468 to 624; the 3,844 contact duplicates are now VAL-404 INFO and don't count in `val_error_count` |
| L5 auth caching | All 7 schemes are "Once per page view" in the deployed app |
| M7 cookie | Cookie name `XXCR_APP600`, custom path removed |
| C9 backups | `XXCR_VAL_ERRORS_BK_20261129` (4,504 rows) and `f600.sql` exist |

## 2. New or remaining issues

### R1 (High): acking more than one warning in the grid fails
Page 50 `save-val-errors-ig` calls `acknowledge_warning` once per changed row. Each call ends with `validate_project`, which **deletes and re-inserts every `xxcr_val_errors` row** for the project, so every `error_id` (identity) changes. The second changed row's `:ERROR_ID` no longer exists, so `acknowledge_warning` raises -20535 ("no longer exists, refresh the grid") and the IG save rolls back, including the first row. In practice only one ack per save works. It is also a full 4-stage validation per ticked row.

Fix: add `p_revalidate in boolean default true` to `acknowledge_warning`. The IG process passes `false`, and a following page process calls `validate_project` once. (Long term: make `validate_project` MERGE findings so `error_id` stays stable.)

### R2 (High): Finance Approver scope/remap actions lock the approver out of sign-off
`update_target_scope` and `bulk_manipulate_data` are authorized for FINANCE_APPROVER on page 1, but neither is wrapped in `begin_system_update`. Running either stamps `user_updated_by = <approver>` on every included site and site use (7,142 rows on project 1). After that:
- `user_edited_project` is true for that approver, so every `acknowledge_warning` / `acknowledge_all_warnings` call by them raises -20536. The person whose job is sign-off can no longer sign off on the project.
- The re-extract guard reports thousands of "user-edited rows" after a BSV remap.

Decision needed. My recommendation:
- Treat Target OU/BSV scope and the BSV remap as system updates (wrap them).
- The bulk payment term / warehouse / order type / price list / tax code fields are data edits, which is maker work. Either move them to `can-edit-data` (Data Steward) or accept that an approver who uses them can't sign off.

### R3 (Medium, latent): `resolve_active_project` can authorize against the wrong project
If the requested project isn't authorized for the user, `resolve_active_project` silently returns the user's lowest authorized project. Every `can_*` function goes through it, so `can_approve_finance(l_err.project_id)` in `acknowledge_warning` checks the role on a **different** project when the user has no access to `l_err.project_id`. This has no impact today because there is only one project, but it breaks project isolation as soon as a second project exists.

Fix: when `p_requested_id` is not null and not authorized, return NULL. Keep the "fall back to the first authorized project" behaviour only for the null/default case (page load).

### R4 (Medium): the Excel per-row error handler keeps half-applied rows
`process_excel_upload` now logs a ROW_ERROR delta and continues, but there is no savepoint per row. If a row's second or third UPDATE fails, the earlier UPDATEs for that row stay applied, and the import reports `APPLIED_WITH_ERRORS` for a row that was partly written. Fix: `savepoint row_sp` at the start of each row, and `rollback to row_sp` in the handler before `log_delta`.

### R5 (Low): import bookkeeping
- `new_rows_added` is still never assigned (`l_new_rows` stays 0), the same as in the first review.
- Re-extract marks only `status = 'APPLIED'` imports as SUPERSEDED. `APPLIED_WITH_ERRORS` imports stay as they are even though their deltas are deleted. Use `status in ('APPLIED','APPLIED_WITH_ERRORS')`.

### R6 (Low): the admin break-glass override isn't reachable
`acknowledge_warning` / `acknowledge_all_warnings` accept `p_admin_override_yn`, but no page passes it (no match for `admin_override` under `pages/`). HANDOFF.md says it is "wired on Page 50"; it isn't. Either add the checkbox for ROLLOUT_ADMIN or correct the handoff note.

### R7 (Low): `xxcr_ctx_pkg` depth handling
- In `extract_project_data`, the exception handler calls `end_system_update` even when the -20530 guard fired before `begin_system_update`, which decrements an outer caller's depth. Use a local `l_began boolean` flag.
- The depth is a package global on a pooled session. All the wrapped procedures have a handler today, but add `xxcr_ctx_pkg.reset_system_update` to the application's "Initialization PL/SQL Code" as a safety net, so a leaked depth can't silently stop user stamping for later requests on that connection.

### R8 (Low): VAL-306 and `XXCR_GL_VAL_WORK` aren't proven
- `XXCR_GL_VAL_WORK` is a permanent heap table keyed by `project_id`, not a GTT. Two validations of the same project at once (e.g. an ack and a Revalidate) can read each other's rows or delete them. An `ON COMMIT DELETE ROWS` GTT is safer.
- Project 1 is in TBD mode (`tgt_coa_id` NULL), so the new set-based COA/CVR check (VAL-306) has produced no rows and is **untested on data**. Test it on a copy with a target COA set before relying on it.

### R9 (Low): smaller points
- Maker-checker checks only the *last* editor of a row (`user_updated_by`). If A edits, then B edits, A can ack.
- `parse_num_clean` strips commas, so a European-format `1,5` becomes 15. This is fine for AU, but it matters for EU rollouts.
- In the upload, a blank cell now means "keep the current value" and `#CLEAR#` means "set to NULL". The workbook's instructions tab has to say so, or users will think clearing a cell worked.

## 3. What "system update" means (background for R2 and R7)

- Every `xxcr_stg_*` table has a BIU trigger. On UPDATE it writes the current APEX user into `USER_UPDATED_BY` and the time into `USER_UPDATED_AT`. That marks the row as edited by a person.
- The app's own background procedures (extract, `validate_project`, `apply_mapping_rules`, `cascade_exclusions`, `sync_deltas`, `find_duplicates`) call `xxcr_ctx_pkg.begin_system_update` first and `end_system_update` at the end. While that flag is set, the trigger records no user, because the change came from the app, not from anyone's edit.
- Two features read those columns:
  1. **Re-extract guard (H2).** It counts rows a person edited since `last_extract_at`.
  2. **Maker-checker (H3).** A Finance Approver who edited rows on the project can't acknowledge its warnings.
- **R2 in these terms:** `update_target_scope` and `bulk_manipulate_data` run without the flag. So a Finance Approver who sets Target OU/BSV or runs the bulk remap gets stamped as editor of about 7,142 site uses. Maker-checker then blocks their sign-off, and the guard reports thousands of "user edits".
- **Proposed split:**
  - Target OU/BSV scope and the BSV remap are a project setting the app applies mechanically, so they run as a system update.
  - The bulk payment term, warehouse, order type, price list and tax code fields are real data edits (maker work), so move them to the Data Steward role (`can-edit-data`).

## 4. Not verified
- No UI walk-through (login, page 1 confirm dialog, page 80) was done. The checks covered code and metadata only.
- R1 and R2 come from reading the code, not from running it, because those paths write data. Reproduce R1 on UAT by ticking two warnings in the page 50 grid and saving.

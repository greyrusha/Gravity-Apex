# App 600 "EBS Customer OU Rollout Workbench" review (APEXQ_AWS, 29-Nov-2026)

Scope: the full app export (11 pages, 31 processes), `XXCR_ROLLOUT_PKG` (5,800 lines), `XXCR_SECURITY_PKG`, and the XXCR tables, FKs and triggers, all in the GL_ACCOUNTS schema.
Live checks: read-only SELECTs only, plus one call to `generate_connected_xlsx(1)`. It is a pure function and returned a 4.1 MB file in 10.8 s.
Current data: project 1 `AU_AWP_17001_ROLLOUT` (OU 14474), with 1,626 customers, 6,094 sites, 7,142 site uses and 10,651 contacts.

## High

| # | Finding | Where | Evidence / scenario | Fix |
|---|---|---|---|---|
| H1 | **Finance sign-off is wiped on every save.** `validate_project` deletes all `xxcr_val_errors` rows, including `ack_yn='Y'`, then re-inserts them with `ack_yn='N'`. It runs after every grid save, drawer save, Excel upload, duplicate resolution, bulk change and target-scope change. | rollout_pkg ~4009 | The Finance Approver clicks ACK_ALL_WARNINGS on page 50. The next steward save resets all 4,468 warnings to unacknowledged. | Keep acks across runs. Before the delete, save the acknowledged keys (entity_level, stg_row_id, error_code, column_name, invalid_value), then re-apply `ack_yn/ack_by/ack_at` where the key and value are unchanged. Or switch to MERGE plus deleting only the rows that no longer fail. |
| H2 | **Re-extract silently destroys all work.** `extract_project_data` deletes the staging tables, duplicates and val errors. Child tables cascade through their FKs. The EXTRACT_ADG button is a plain submit with no confirmation. | rollout_pkg 1151-1156, P1 | All target edits, duplicate resolutions and acks are lost, and `xxcr_xls_deltas` is left pointing at deleted row IDs. | Add a confirm dialog that shows counts (modified rows, resolved dups, acks). Block the extract when work exists, unless the user ticks a "discard" checkbox. Longer term: refresh `src_*` by MERGE and keep `tgt_*`. |
| H3 | **SoD can be bypassed with per-project overrides.** `save_project_access` allows `ROLLOUT_ADMIN` as a project role. Live: **APEX.CONV** (global DATA_STEWARD) holds project ROLLOUT_ADMIN on project 1. | security_pkg 6538; `xxcr_project_access` row 1 | That user can edit data, run the extract, set target OU/BSV and acknowledge warnings, so maker and checker are the same person. APEX.CONV also looks like a shared account. | Don't allow an override above the global role, or at least never ROLLOUT_ADMIN. Remove the APEX.CONV grant. Add a maker-checker rule: the ack is rejected when `ack_by` updated any row on the project since the last validate. |
| H4 | **LOV validation is not OU-aware.** `xxcr_ebs_ref_lovs.org_id` is NULL for all 2,610 rows. `lov_exists` also accepts any value found in `src_*` columns of any project. | rollout_pkg 492-542 | Order types (162), price lists (815), warehouses (208) and collectors (116) from every OU pass validation. Errors only appear when loading into the target OU. | Populate `org_id` in `refresh_ebs_ref_lovs` for OU-striped domains (order type, warehouse, collector, receipt method, tax). Filter on the project's `tgt_org_id`. Drop the `src_*` fallback, or limit it to the same project and OU. |
| H5 | **Excel upload: blank cells behave inconsistently, and errors are unhandled.** | rollout_pkg 5660-5975 | (a) A blank cell clears account name, tax ref, customer class, payment term and overall credit limit (no `nvl`), but keeps party name, profile class, collector and so on. (b) `"$1,000"` becomes NULL and silently wipes the credit limit. (c) There is no exception handler: a cell longer than the local variable (e.g. Action > 30 chars) raises ORA-06502, aborts the import and leaves the status `PARSED`. (d) `P10_TARGET_SHEET` other than AUTO forces that mode on **every** sheet. (e) MULTI_CURR, RELATES and PAYMENT changes are not written to `xls_deltas`. (f) `new_rows_added` is always 0. | Pick one rule ("blank = keep" plus an explicit `#CLEAR#` token). Reject non-numeric limits per row. Add a per-row handler that logs to `xls_deltas` with change_type `ERROR`, plus an outer handler that sets the status to `FAILED`. Apply the target-sheet override only to the matching sheet. |

## Medium

| # | Finding | Where | Fix |
|---|---|---|---|
| M1 | **Repeated full rescans.** Page 40 SAVE calls `resolve_duplicate` once per resolved row, and each call runs `find_duplicates` and `validate_project` over the whole project. Resolving 200 rows means 200 full rescans, each doing O(n²) Jaro-Winkler self-joins. Page 10 runs cascade, `sync_deltas` (which cascades again), find_duplicates and validate after **every** grid save. | Add `p_rescan => false` to `resolve_duplicate` and rescan once after the loop. Drop the duplicate `cascade_exclusions` call. Not timed (these are DML procedures). |
| M2 | **Duplicate warnings are too noisy for sign-off to mean anything.** There are 3,844 open CONTACT duplicates (36% of contacts) and 4,468 VAL-402 warnings. | Exclude CONTACT from VAL-402, or give it its own code and show it separately. Then "Ack all" covers real customer and site duplicates. |
| M3 | **GL check is only a 9-segment regex.** There's no check that the combination or segment values exist in the target COA. `remap_gl_bsv` assumes the BSV is segment 1. That's true for ledger 17001 (SEGMENT1 Company is GL_BALANCING), but it's not checked against `tgt_coa_id`. | Validate against `gl_code_combinations@ADG` (with `chart_of_accounts_id = tgt_coa_id`, enabled, not end-dated), or validate segment values against `fnd_flex_values`. Read the balancing segment number from the flexfield qualifiers. |
| M4 | **Re-including an account doesn't restore everything.** `cascade_exclusions` part A restores sites, site uses and contacts, but not profile amounts, account relationships or payment instruments. Part E excludes them and nothing reverses it. | Add matching restore updates for the three tables, keyed on the `[AUTO-EXCLUDED: Account]` tag. |
| M5 | **REUSE_EXISTING on a site leaves a mismatched address.** It copies the survivor's `party_site_id` and `location_id` but keeps the duplicate row's own address fields, and overwrites its `src_party_site_id` lineage. | Copy the survivor's address too (or blank the `tgt_*` address), and keep the original `src_party_site_id` in a separate column. |
| M6 | **Disabling auth locks everyone out.** Page 80 can set `xxcr_sec_config.enabled_yn='N'`, which makes `app_enabled` false for every user, admins included. There's no anti-lockout guard, unlike `save_user`. | Block 'N' from the UI, or exempt ROLLOUT_ADMIN. |
| M7 | Session cookie: `p_use_secure_cookie_yn='N'`, and the cookie path is `/ords/`, so it's shared with every app on the instance. The app runs with the Developer Toolbar on. | Secure cookie = Y, path `/ords/r/<ws>/...` or leave it blank, and turn the toolbar off outside dev. |

## Low / tidy-up

- `sync_deltas`: customer `modified_yn` ignores `tgt_trx_credit_limit` changes.
- `seed_default_project` runs on every page 1 load, for any role, and inserts a hard-coded AU project when the table is empty. Move it to an admin-only, one-time step.
- Drawer save (P15) has no lost-update check, unlike the grids. Two people editing the same row: last one wins.
- `effective_role(null)` with no all-projects flag returns an arbitrary project role (`fetch first 1` without ORDER BY).
- Auth schemes are NOCACHE and each one calls `resolve_active_project`, which runs `effective_role` per project row (3 queries per row). That's fine with 1 project; use "once per page view" caching as the project count grows.
- `create_project`: a code longer than 50 characters raises a raw ORA-06502 instead of a friendly message.
- The extract uses ANSI joins over @ADG. The house rule prefers comma joins and `(+)`. The author's comment claims about 1.5 s for the activity step, but that isn't verified here.

## Checked and OK

- Every page process re-resolves the project server-side (`resolve_active_project`), so tampering with P0_PROJECT_ID can't reach an unauthorized project. Drawer loads and saves filter on `project_id`.
- EBS login: HTTPS-only origin regex, cookie and header injection guards, remote session closed, nothing persisted, provisioning re-checked after the EBS call, and the anti-lockout guard on users.
- The Excel upload checks the project code against the summary sheet (`B1`). Headers in the generated workbook match the upload keys, so a round-trip maps every column.
- The xlsx generator produces a valid file. The first Haiku finding ("uninitialised nested collection") was **false**: index-by-of-index-by auto-creates the inner table, and a live run succeeded.
- Address hash is consistent: 0 sites are flagged as changed while still having a source party site after the extract.

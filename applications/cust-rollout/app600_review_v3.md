# App 600 re-review #2: R1–R9 fixes (APEXQ_AWS, 2026-11-29)

Follows [app600_review_v2.md](app600_review_v2.md). I compared the live `XXCR_ROLLOUT_PKG` / `XXCR_SECURITY_PKG` source (recompiled 2026-11-30 01:08–01:10) line by line with the source I pulled for v2. I also checked the deployed App 600 metadata, the repo `.apx` files, and ran read-only data checks. Nothing that writes data was executed.

## 1. Status of v2 findings

| # | v2 finding | Status | Evidence |
|---|---|---|---|
| R1 | Grid ack of more than one row fails | **Fixed** | `acknowledge_warning` / `acknowledge_all_warnings` no longer call `validate_project`. They call the new `refresh_val_rollup`, which only recomputes `val_status` / `val_error_count` and never deletes findings, so `error_id`s stay stable. The page 50 IG process passes `p_revalidate => false`, and the following page process runs one `refresh_val_rollup` per submit |
| R2 | Finance Approver locked out of sign-off | **Fixed** | `update_target_scope` and the BSV phase of `bulk_manipulate_data` run as system updates. The bulk payment term / warehouse / order type phase runs as a user edit. Page 1 is split into "Apply GL BSV Remap" (Finance Approver) and "Apply Bulk Operational Defaults" (Data Steward), as recommended |
| R3 | `resolve_active_project` authorizes against the wrong project | **Fixed** | New `p_fallback_yn` (default `'N'`): an unauthorized requested project now returns NULL, so every `can_*` check is false. Page-load processes (pages 1, 10, 40) pass `'Y'` to pick a default project; submit processes use strict mode |
| R4 | Excel row half-applied on error | **Fixed** | `savepoint xxcr_xls_row_sp` at the start of each row, and `rollback to xxcr_xls_row_sp` in the row handler before logging the error |
| R5 | Import bookkeeping | **Fixed / documented** | Re-extract supersedes `APPLIED` and `APPLIED_WITH_ERRORS`. `new_rows_added` = 0 is now documented as by design (the upload updates existing rows only) |
| R6 | Admin override not reachable | **Fixed** | `P50_ADMIN_OVERRIDE_YN` checkbox, honoured only when `is_admin`, passed to both ack paths, and reset to N after use |
| R7 | System-update depth handling | **Fixed** | `l_began` flags in extract, validate, target scope, bulk and rollup. `xxcr_ctx_pkg.reset_system_update` is set as the app's DB session init **and** cleanup code (confirmed in `apex_applications`) |
| R8 | `XXCR_GL_VAL_WORK` / VAL-306 | **Partly** | The table is now a GTT (`SYS$TRANSACTION`, i.e. on commit delete rows) with index `_IX1`. VAL-306 is **still untested on data** because project 1 has no target COA (TBD mode) |
| R9 | Small points | **Partly** | The workbook summary sheet now explains blank = keep, `#CLEAR#` = NULL and update-only, and the tab reference is corrected to "Tab 8". Not changed: maker-checker still looks only at the last editor of a row, and `parse_num_clean` still strips commas (a problem only for EU-format numbers) |

## 2. Live sanity checks

- All `XXCR%` objects are VALID and `user_errors` is empty.
- `generate_connected_xlsx(1)` returns 4,125,630 bytes in 12.0 s, so the workbook still builds after the summary-sheet change.
- The project 1 findings are unchanged from v2: VAL-202 4, VAL-301 6, VAL-303 22, VAL-304 14, VAL-402 624, VAL-403 4, VAL-404 INFO 3,844. There are 0 acks.
- The customer rollup is consistent: 1,404 VALID, 216 WARNING, 6 ERROR.
- No staging row has `user_updated_at` set yet. Nobody has edited since the deploy, so the guard and maker-checker haven't been exercised on real edits.

## 3. Remaining items (all low)

1. **VAL-306 (target COA / cross-validation check):** test it on a copy of the project with `tgt_coa_id` and a target BSV set before UAT relies on it.
2. **Bulk defaults no longer covers price list and tax code.** The Data Steward process passes only payment term, warehouse and order type. If bulk price list or tax code is still wanted, add the two items. Otherwise it's fine as it is.
3. **Maker-checker is last-editor only (R9).** Accept it, or keep an edit history if auditors need "anyone who edited".
4. **Page 15 loads in strict mode.** If a user's access is revoked mid-session, the edit page shows a blank record rather than an error. This is cosmetic.

## 3a. Wave 4 fixes for section 3 (DEPLOYED to APEXQ_AWS 2026-11-30)

Deployment result:
- `11_xxcr_wave4_low_fixes.sql` ran cleanly: the table was created, all 7 triggers and the package body compiled, `show errors` reported "No errors", and there are 0 invalid `XXCR%` objects.
- Page 1 was imported on its own with `apex import -input . -files pages/p00001-home.apx`. `P1_BULK_PRICE_LIST` and `P1_BULK_TAX_CODE` are live and passed to the bulk process. The other pages and processes are unchanged (11 pages, 54 regions).
- Rollback copies of the pre-Wave-4 live source are in `db/xxcr_packages_aws_20261130_pre_wave4.sql` and `db/xxcr_stg_triggers_aws_20261130_pre_wave4.sql`.
- Not yet exercised: `XXCR_STG_EDIT_LOG` has 0 rows. It fills on the first user edit in the UI.


| Item | Fix | Where |
|---|---|---|
| 2. Bulk price list / tax code | Added `P1_BULK_PRICE_LIST` (`lov-ebs-price-lists`) and `P1_BULK_TAX_CODE` (`lov-ebs-tax-codes`, already OU-filtered) to the Bulk region, and passed both to the Data Steward process | `pages/p00001-home.apx` (pre-edit copy kept in `%TEMP%\a600b\p00001-home.apx.bak_before_r9`) |
| 3. Maker-checker last-editor only | New `XXCR_STG_EDIT_LOG` (project, entity, row, user, time), written by all 7 staging BIU triggers on user edits only (system updates are skipped). `get_row_editor` and `user_edited_project` read the history, so anyone who edited a row is blocked from acking it, not only the last editor. Re-extract clears the project's log | `sql/11_xxcr_wave4_low_fixes.sql` |
| R9 EU-format numbers | `parse_num_clean` no longer depends on the session NLS: `1,234.56`, `1.234,56`, `12,5`, `1 234,56`, `1,000`, `1.5E+06` all parse correctly, and text gives an ERROR delta. Tested read-only on APEXQ_AWS under both `.,` and `,.` NLS settings | `sql/11_xxcr_wave4_low_fixes.sql` |
| 1. VAL-306 | Not fixable here. It needs a project copy with `tgt_coa_id` / target BSV set, and running it writes data | UAT |
| 4. Page 15 strict load | Left as is on purpose. Falling back to another project on an edit page would open a record from the wrong project | none |

About the script:
- The package body in `11_` is the live 2026-11-30 01:10 body plus only the edits above (50 changed lines, checked by diff against the live source). The spec is unchanged.
- The body and triggers have **not been compiled**: DDL isn't run from this session, and the new table doesn't exist yet. Run the script in SQLcl as GL_ACCOUNTS. It ends with `show errors` and an invalid-object check.
- One remaining ambiguity: `1.234` with no comma is read as 1.234, not 1234.
- `sql/02_xxcr_packages.sql` hasn't been synced with these edits.

## 4. Not verified

- The UI paths were not clicked through. Run these 5 tests on UAT, because they write data:
  1. Tick 2+ warnings in the page 50 grid and save. Both should be acked.
  2. As Finance Approver: run the BSV remap, then ack a warning. It should be allowed.
  3. As Data Steward: run the bulk defaults. Then try to re-extract. It should be blocked with -20530.
  4. Upload an xlsx with one bad number in the middle of a row. That row should be fully unchanged and an ERROR delta logged.
  5. As admin with the override ticked: ack a row you edited yourself. It should be allowed and audited with `AdminOverride=Y`.
- The page 50 IG code (`p_revalidate => false`) was read from the repo `.apx`. The DML code isn't exposed in the dictionary view I queried. The neighbouring page 50 process, which uses `P50_ADMIN_OVERRIDE_YN`, does match the repo in the live app.

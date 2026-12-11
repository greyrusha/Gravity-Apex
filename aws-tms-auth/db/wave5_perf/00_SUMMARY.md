# Wave 5: live-SQL performance for apps 115/128 (EBS over @ADG)

**Date:** 2026-12-05 · **Environment:** `APEXQ_AWS` / `GL_ACCOUNTS` → `@ADG`.
**Baseline:** ledgers 1003, 5001 and 10001 at NOV-2026, with OCT-2026 as the holdout period.
**Scope decisions:** live SQL only (no caching, no new MVs, no EBS indexes). Hotspot pages plus the inventory recon job. Deploy to app 128 only.

Each target was diagnosed by one agent and then independently re-timed and parity-checked by a second, adversarial agent. All testing was read-only.

**Deployed to app 128 on 2026-12-06 (05:23–05:26 UTC):**
- Backup: `aws-tms-auth/backups/wave5_pre_patch_128/f128.sql` (full app 128 export, taken just before).
- Compiled the 5 `_V2` packages with `10_deploy_db_objects_128.sql`: all VALID, zero errors.
- Imported `30_app128_wave5_pages_patch.sql` (pages 41, 42, 61, 62 with the 9 package calls renamed). A full re-export diffs from the backup on exactly those 9 lines.
- Pages 20 and 30 stay on `XXME_EXC_CACHE_PKG` (their calls are unchanged in V2). App 115 is untouched: 0 `_v2` references.
- Smoke test as stored packages, V1 vs V2:
  - P61 details, NOV-2026, org 10923, `__TOTAL_ALL__`: 20,439 rows each, 24.4 s → 1.3 s.
  - P41 summary, DEC-2026: 40 rows each, identical apart from the refresh timestamp.
  - P42 drill, 707/5001/45204: 2 rows each, identical apart from the refresh timestamp; 2.2 s → 0.4 s.
- **APEX click-through & activity-log verification completed on 2026-12-06 (15:05–15:23 UTC, session `9638732192374`):** all 4 patched pages (41, 42, 61, 62) plus P1/P60 passed with **0 errors** across 63 logged requests and exact row-count parity — see `07_app128_browser_test_results.md`. Server-side highlights: P41 `DEC-2026` `RUN_SLA` 2.08 s cold / 1.26–1.30 s warm; P42 drill 0.66–0.94 s & Refresh 0.73 s; P61 new-org clicks (`331`, `735`) 0.99–1.25 s first / 0.52–0.75 s warm; P61 Org `031` (20,439 rows) 4.54 s cold / 3.41 s warm server AJAX (note: unpaginated 20,439-row HTML DOM render adds ~18–24 s client-side); P61 `EXPORT_SUMMARY` 1.80 s; P62 modal 1.31 s server total. Still pending: App 115 promotion and separate approval for the global recon job switch.
- **Recon job V2 steps 1–2 completed on 2026-12-06 (16:20–16:52 UTC):** `XXME_INV_RECON_PKG_V2` compiled VALID (0 errors) and passed all 6 manual capture comparisons with 0/0 diffs across every table (`1003 DEC` 116.09 s → 20.90 s back-to-back); scheduler job remains on V1 pending Step 3 approval — see `09_recon_v2_manual_capture_results.md`.
- **Recon job switched to V2 on 2026-12-06 at 12:19 ET (step 3, global: apps 115 and 128).** Ran `06_inv_recon_job_switch_scheduler.sql`; `job_action` is now `XXME_INV_RECON_PKG_V2.RUN_SCHEDULED_REFRESH`, schedule unchanged (04:00/12:00 ET). Back-to-back manual job runs (`dbms_scheduler.run_job`, background): V1 at 12:16 ET took **2 min 27 s** (runs 261–266); V2 at 12:20 ET took **1 min 36 s** (runs 267–272). All 6 scope pairs are identical in every snapshot table (0/0 diffs, DEC included). Both runs were warm (after the manual captures and the 12:00 job), so the first cold scheduled V2 run is 2026-12-07 04:00 ET; compare it with the V1 history of 4–13 min. The V2 step log is in `BINARY_OUTPUT` (`OUTPUT` is cut at 2,000 chars). Rollback: the commented `set_attribute` block in the switch script.
- Rollback: run `app128_patch/f128_pages_41_42_61_62_pre.sql`, then optionally the drop statements in `10_deploy_db_objects_128.sql`.

**Promoted to app 115 on 2026-12-06 (18:21 UTC / 13:21 ET):**
- Backups: `aws-tms-auth/backups/wave5_pre_patch_115/f115.sql` (full app 115 export) and `app115_patch/f115_pages_41_42_61_62_pre.sql` (untouched 4-page rollback export).
- Patch: `31_app115_wave5_pages_patch.sql` imported cleanly in 8.24 s (`ID offset: 0`, 0 errors). Full re-export (`app115_patch/post_export/f115.sql`) diffs from the pre-patch backup on **only** the export timestamp and the exact 9 renamed package calls on pages 41, 42, 61 and 62. Pages 20 and 30 remain on `xxme_exc_cache_pkg.init_ap_ar_page`; app 128 is untouched.
- Smoke test on live app 115 (20:07–20:17 UTC, session `5193938943369`, 26 requests, **0 errors**): P41 `DEC-2026` `RUN_SLA` 2.744 s + 0.167 s render (41 rows); P42 drill 0.967 s & Refresh 0.662 s (10 rows); P61 `NOV-2026` All summary 4.106 s (34 orgs), Org `331` 2.745 s (197 rows), Org `735` 1.546 s server AJAX (1,743 rows; webview DOM inspector timed out on unpaginated render — known/deferred); P62 modal `DEC-2026` Org `055` 2.081 s cold / 1.137 s warm (10 rows).
- Rollback: run `app115_patch/f115_pages_41_42_61_62_pre.sql` (V2 packages stay because app 128 and the recon job use them).

## Results

| Page / object | Verdict | Before → after (verifier's own runs) | Parity |
|---|---|---|---|
| **42** SLA Accounting Errors → `XXME_SLA_ERROR_DRILL_PKG_V2` | Confirmed | 1003 NOV: 7.0 s first / 1.8 s warm → 0.8–0.9 s. 5001: 2.3/0.6 → 0.6/0.35 s. OCT 1003: 7.4/1.8 → 0.8 s | NOV and OCT, all 3 ledgers, plus DEC non-zero cases |
| **41** Cost Mgmt SLA `RUN_SLA` → `XXME_SLA_SUMMARY_PKG_V2` | Confirmed | NOV/OCT: no gain (little data). DEC: 2.3–3.2 → 0.9–1.1 s. Synthetic month-end volume: 4.2–6.3 → 1.7–2.1 s (diagnose run: 11–26 → 4.5–6.7 s) | NOV, OCT, DEC |
| 41/42 wrapper → `XXME_EXC_CACHE_PKG_V2` | Confirmed | Delegates to the two packages above; differs from the original only in its 2 call targets | Diff-checked |
| **61/62** Inventory Pending details pane → `XXME_INV_PENDING_DTL_V3_PKG_V2` + `XXME_INV_PENDING_UI_PKG_V2` | Confirmed (F1–F5) | Total/ALL over all orgs: 1003 28 → 7.3–7.8 s (OCT 34 → 7.5 s); 5001 5.4 → 1.6 s; 10001 12.2 → 2.9 s. First click on a new org: 6.7–9.5 s → 0.4–0.5 s. Unknown period or org: 1.5 s → 0.01 s | 132/132 comparisons (rows, 2 hash sums, order checksum) |
| Inventory recon job → `XXME_INV_RECON_PKG_V2` (**shared by 115 and 128**) | F1, F2, F4, F5 confirmed; **F3 refuted and removed** | Remote reads, replay harness: 1003 DEC 26–32 → 10 s; 1003 NOV 23 → 16 s. All 6 captures: about 123–139 → 74–76 s | Exact at NOV, OCT and DEC, plus 3 holdout ledgers |
| 1 Dashboard, 10 GL, 20 AP Exceptions, 60 Period Status, 71 FA Close | **No change needed** (both agents agree) | 0.3–2.5 s today, including the first call in a session | n/a |

## Root causes fixed

- **P42:** the `accounting_entry_status_code IN ('I','RELATED_EVENT_ERROR')` filter is in no index. Adding `NVL(gl_transfer_status_code,'N')<>'Y'` lets `XLA_AE_HEADERS_N5` filter inside the index. This relies on an error header never having `gts='Y'`; that held for all AP/AR history.
- **P41:** the `XLA_EVENTS_N3` branch pulled every unprocessed 707 event for **all** ledgers (156K rows on 12-05) before filtering to the 19K in scope. Its cost grows with the month-end backlog.
- **P61/62:**
  - `WITH ... MATERIALIZE` made local temp tables on the APEX DB (standing rule 4).
  - The org id was inlined as a literal, so each new org hard-parsed up to 10 distributed statements.
  - The 10 category statements ran one after another.
  - Each branch joined the multi-table view `org_organization_definitions`.
- **Recon job:**
  - Single-row `FETCH` over the link costs about 5.4 ms per row. All 11 loops are now `BULK COLLECT LIMIT 1000`.
  - The on-hand OPEN statement multiplied the 212K-row MOQD aggregate ×5 against `CST_ITEM_COSTS` (118M rows) before grouping.

## Why the "no change" pages looked slow in the log

- The slow loads on 11-20 ran the **old inline SQL**, before the wave-3 packages were created (11-20 17:16).
- The 11-25 02:12 load (42.7 s) fell in the **EBS nightly Gather Statistics / ADOP window**.
- The 128/10 589 s and 128/20 778 s loads were dev or scripted sessions, or ran before the cache package existed. They don't reproduce.

## Not tested

- The `_V2` packages were not compiled as stored packages, because DDL was not allowed during the review. What was checked instead:
  - **Recon V2:** the whole body compiled as nested subprograms of an anonymous block. A negative control with an injected error failed as expected.
  - **P61 V2:** its code ran verbatim in an anonymous block.
  - **P41/42 V2:** the SQL texts were run, and the wrappers are byte-identical to the deployed bodies apart from the names.
- APEX end-to-end runs (collections, session state, IR rendering) were not done. Example: the P10 IR Ajax shows 2.8–7.3 s while `get_summary` takes 0.1–0.7 s, so the gap is APEX-side and was not measured.
- **Recon job:** the real job takes 5–13 min, far above the 2-min replay. Its 1003 DEC capture runs 154–298 s in the job against 26–32 s in the replay. So the saving at the job level is **not proven**: the code gain is real, but cold-cache and ADG load at 04:00 and 12:00 were not reproduced.

## Deploy plan (app 128 only, after approval)

1. **Back up app 128:** split export to `aws-tms-auth/backups/wave5_pre_patch_128/`.
2. **Create the new packages:** run `10_deploy_db_objects_128.sql`. It compiles the 5 new `_V2` packages and replaces nothing, so app 115 is unaffected. Expect status VALID and zero `user_errors`.
3. **Repoint app 128 components:**
   - **P41** process *Enable SLA Report*: `xxme_exc_cache_pkg` → `xxme_exc_cache_pkg_v2`.
   - **P42** process *Load SLA Accounting Errors Cache* and DA *Refresh SLA Errors* (action seq 5): → `xxme_exc_cache_pkg_v2`.
   - **P61** regions *Transaction Details* and *Pending Transactions by Inventory Organization*, plus processes *P61_SET_CONTEXT*, *Initialize AJAX Panes* and *Export Accepted Summary to XLSX*: → `xxme_inv_pending_ui_pkg_v2`.
   - **P62** *Capture Pending Transaction Snapshot*: → `xxme_inv_pending_ui_pkg_v2`.
4. **Re-measure in app 128:** activity log plus a browser pass. Then decide on promoting to 115.
5. **Recon job (separate approval, global change for 115 and 128):**
   - Compile `06_inv_recon_job_xxme_inv_recon_pkg_v2_verified.sql`.
   - Do one manual capture on non-prod and compare it with the latest V1 run.
   - Then run `06_inv_recon_job_switch_scheduler.sql`, which includes a pre-image and a rollback.

**Rollback:** repoint the 128 components back to the original package names. Drop statements for the new packages are in `10_deploy_db_objects_128.sql`.

## Side observations (out of scope)

- **FA:** all 3 TAX books return *PERIOD NOT FOUND* for NOV-2026. This may be data or setup; worth a look.
- **P60:** `get_inv_org_details` has no future-period short-circuit. Offset +3 still costs 1.2–1.4 s.
- **Recon job scheduler output:** `OUTPUT` is VARCHAR2(4000), so the V2 step log for 1003 can be cut off. Read `BINARY_OUTPUT` instead.

## Files

- `NN_<target>_FINDINGS.md`: full evidence per target.
- `NN_<target>_bench.sql`: read-only before/after harnesses.
- `*_v2.sql`: candidate packages.
- `06_inv_recon_job_xxme_inv_recon_pkg_v2_verified.sql`: **use this file, not the unverified `_v2.sql` next to it.**

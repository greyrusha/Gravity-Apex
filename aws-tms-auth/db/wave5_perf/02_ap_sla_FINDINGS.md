# Wave 5 perf, target `ap_sla`: Page 20 / 41 / 42 (apps 115/128)

Date: 2026-12-05. Instance: `APEXQ_AWS` (parsing schema `GL_ACCOUNTS`), EBS 12.2 over `@ADG`.
Workload: ledgers 1003 / 5001 / 10001. Main period NOV-2026, plus DEC-2026 (current period, busiest today), OCT-2026 and JAN-2027 (future).
Everything below was run read-only through SQLcl (`SELECT`s and read-only anonymous blocks). Nothing was compiled or deployed.

## 1. Summary

| Page | Component | Verdict | Warm time today, before → after |
|---|---|---|---|
| 20 Payables Accounting Exceptions | `XXME_EXC_CACHE_PKG.init_ap_ar_page` (no EBS read) + Refresh DA → `XXME_AP_AR_DETAIL_PKG.get_summary(200)` | **No change.** Fast (0.14–1.3 s). The 778 s outlier can't be reproduced. | 0.15–0.38 s (unchanged) |
| 41 Cost Management SLA (RUN_SLA) | `XXME_EXC_CACHE_PKG.refresh_cm_sla_summary` → `XXME_SLA_SUMMARY_PKG.get_summary` | **Fixed** in `XXME_SLA_SUMMARY_PKG_V2`. Time grows with the unprocessed Cost Management event backlog. | DEC-2026: 2.7–4.1 s → 1.1–1.2 s. Month-end size (300K events): 7.0–11.2 s → 2.7–4.5 s |
| 42 SLA Accounting Errors | `XXME_EXC_CACHE_PKG.load_sla_errors` → `XXME_SLA_ERROR_DRILL_PKG.get_errors` | **Fixed** in `XXME_SLA_ERROR_DRILL_PKG_V2`. Reproduced: 9–14 s for ledger 1003. | NOV 1003: 6.9–9.7 s → 1.2–1.5 s. OCT 1003 WIP: 13.6 s → 2.3 s |

Parity: every baseline/candidate pair matched exactly on rows, sum(event_count) and the row checksum, per ledger (section 6).

`no_change_needed = false`. The change is only for page 41 and page 42. Page 20 needs no package change.

## 2. Reported outliers (what the logs show)

`apex_workspace_activity_log.view_date` is the **start** of the request. Check: the p73 Ajax call at 14:46:39 took 137.87 s, and the next request in the same session started at 14:48:57.

| When (UTC) | App/page | Elapsed | Finding |
|---|---|---|---|
| 2026-11-24 15:11:44 | 128 / p20 Rendering, 0 rows, single-request session | 777.9 s | At that time page 20 in 128 was the **pre-cache** version: an IR directly on `TABLE(xxme_ap_ar_detail_pkg.get_summary(200,:P20_PERIOD_NAME,:P20_DB_LINK))` (see `aws-tms-auth/backups/wave3_pre_patch_apex/f128.sql` around line 3404). `XXME_EXC_CACHE_PKG` was created at 18:21 that day. The `XXME_AP_AR_DETAIL_PKG` body (2026-11-20 17:17) is the one still deployed, and the same cursor with the same parameters runs in 0.14–1.30 s today. The same afternoon other ADG pages were also slow: p73 Ajax took 63 s at 14:09 and 137.9 s at 14:46, and p1 took 66 s at 17:38. No APEX-side scheduler job ran between 13:20 and 15:40, except `XXIC_MARKUP_R_484` at 13:20 (1 m 41 s). **Conclusion:** most likely an ADG / DB-link stall, not the SQL. It can't be confirmed, because `V$` / ASH on ADG isn't accessible. No APEX debug data was kept for the session. |
| 2026-12-01 19:58:52 | 115 / p41 RUN_SLA | 57.9 s | First run after month-end. The Cost Management cursor cost scales with the **unprocessed 707 event backlog of all ledgers**: 300,329 CM events were created for 11-30 alone, and 153,653 for 11-27. On 11-24 RUN_SLA took 10–18 s, and on 12-05 (157K backlog) 2.7–5.3 s. A synthetic month-end-sized run (300K events, section 5) takes 7–26 s with the current cursor. No scheduler overlap: `XXIC_MARKUP_R_771` ended at 19:23 and `XXME_AI_USAGE_SYNC_JOB` takes 0 s. |
| 2026-12-01 20:01:27 | 115 / p42 Rendering, 19 rows | 65.7 s | The drill reads every SLA header of the ledger-month, not only the errors (section 4). With a cold cache and month-end load on the standby this multiplies. Today ledger 1003 still takes 6.5–9.7 s for NOV and 13.6–14.5 s for OCT WIP. |

## 3. Baseline (deployed code, run twice back to back)

The first two blocks call the deployed pipelined functions directly, from `SELECT ... FROM TABLE(pkg.fn(...))`. The other figures come from `02_ap_sla_bench.sql`, which runs the deployed SQL text the way the package runs it. "First" is the first execution in the session. The ADG buffer cache can't be flushed, so "first" is only partly cold.

**Page 20: `XXME_AP_AR_DETAIL_PKG.get_summary(200, period, 'ADG')`**. One statement covers all three ledgers.

| Period | Rows (1003 / 5001 / 10001) | First s | Warm s |
|---|---|---|---|
| NOV-2026 | 1 (0 / 0 / 1) | 1.30 | 0.38 |
| DEC-2026 | 8 (5 / 2 / 1), 739 events | 0.82 | 0.37 |
| bench NOV / DEC | same | 0.28 / 0.48, then 0.14 / 0.27 | 0.20 / 0.24, then 0.15 / 0.18 |

**Page 41: `XXME_SLA_SUMMARY_PKG.get_summary(period, 'ADG')`**. One statement covers all three ledgers.

| Period | Rows (1003 / 5001 / 10001) | First s | Warm s |
|---|---|---|---|
| NOV-2026 | 1 (0 / 1 / 0) | 1.83 | 0.45 |
| DEC-2026 | 38 (20 / 5 / 13), ~19.0K events | 6.44 | 2.80 |
| bench DEC-2026 (2 runs of bench) | 38 | 3.55 / 5.31 | 2.71 / 4.09 |
| OCT-2026 | 0 | 0.32 | 0.19 |
| JAN-2027 (future) | short-circuit, no remote cursor | n/a | n/a |

**Page 42: `XXME_SLA_ERROR_DRILL_PKG.get_errors(period, app, ledger, org, entity, 'ADG')`**. Per ledger.

| Case | Rows | First s | Warm s |
|---|---|---|---|
| NOV 707 1003 MTL (pipelined fn) | 0 | 9.09 | 2.01 |
| NOV 707 1003 MTL (bench, 2 runs) | 0 | 6.45 / 9.22 | 6.87 / 9.70 |
| NOV 707 5001 org 45204 MTL (pipelined fn; P41's error row) | 2 | 6.21 | 0.62 |
| NOV 707 5001 MTL (bench) | 2 | 2.58 / 3.56 | 2.65 / 2.94 |
| NOV 707 10001 MTL (pipelined fn / bench) | 0 | 3.14 / 1.41 / 1.79 | 0.55 / 1.36 / 1.44 |
| DEC 707 1003 MTL | 10 | 1.84 / 2.31 | 2.07 / 2.23 |
| DEC 707 5001 MTL | 12 | 0.77 / 0.76 | 0.71 / 0.77 |
| DEC 707 10001 MTL | 0 | 0.24 | 0.24 |
| OCT 707 1003 WIP | 0 | 14.45 | 13.61 |
| DEC 200 5001 AP_PAYMENTS | 0 | 6.34 | 0.16 |
| NOV 200 AP_INVOICES 1003 / 5001 / 10001 | 0 | 0.30–0.58 / 0.15–0.31 / 0.14–0.24 | 0.10–0.31 |

Volumes behind this, from an index-only count on `XLA_AE_HEADERS_N5`: Cost Management (707) headers per month are 2.72M (1003), 0.70M (5001) and 0.36M (10001) for NOV-2026, and 3.0M for 1003 in OCT-2026. Almost all of them are `GL_TRANSFER_STATUS_CODE='Y'`. Only 2–12 per ledger-month are 'N'.

## 4. Root causes

### RC1: Page 42 reads every header of the ledger-month (`XXME_SLA_ERROR_DRILL_PKG`, body lines 131–205)

```sql
WHERE xah.application_id = __APPLICATION_ID__ AND xah.ledger_id = __LEDGER_ID__
  AND xah.accounting_date >= __START_DATE__ AND xah.accounting_date < __END_DATE__ + 1
  AND xah.accounting_entry_status_code IN ('I', 'RELATED_EVENT_ERROR')
```

`ACCOUNTING_ENTRY_STATUS_CODE` isn't in any usable index. The cursor goes in through `XLA_AE_HEADERS_N5 (ACCOUNTING_DATE, LEDGER_ID, GL_TRANSFER_STATUS_CODE)` and visits the **table row of every header** in the month for the ledger, about 2.7–3.0M rows for 1003, just to find 0–12 error headers.

Piece timing, OCT-2026 ledger 1003, driving `count(*)` only:
- Without a transfer-status filter: 10.3 s first, 4.7 s warm.
- With `NVL(gts,'N') <> 'Y'`: 3.1 s first, 1.06 s warm. The remaining second is the `N5` range scan itself.

The cost depends on the ledger's volume, not on how many errors there are. That is why the page is slow for 1003 even when it returns 0 rows.

### RC2: Page 41 reads each unprocessed Cost Management event twice, for all ledgers (`XXME_SLA_SUMMARY_PKG`, body lines 85–172)

- Branch 1 (lines 85–99) uses `XLA_EVENTS_N3 (PROCESS_STATUS_CODE, EVENT_TYPE_CODE)`. It returns **every** unprocessed 707 event of **every** ledger: 156,699 on 12-05, of which only 19,019 belong to 1003/5001/10001. It then reads the table row to check `event_date`.
- `candidate_events` (lines 113–116) keeps only `EVENT_ID`.
- `event_evaluation` (lines 118–172) reads every candidate **again** through `XLA_EVENTS_U1` plus a table access, then `XLA_TRANSACTION_ENTITIES_U1`, before the ledger filter applies.

Piece timing, DEC-2026:
- Branch 1 alone: 0.32 s warm.
- Branch 1 joined straight to XTE (ledger filter, carrying `entity_id`): 0.54 s warm.
- Full deployed cursor: 2.7–4.1 s warm.

The cost scales with the all-ledger backlog, which peaks right after month-end. That is why RUN_SLA went from 10–18 s (11-24) to 57.9 s (12-01).

### RC3: Page 20, no SQL root cause

`init_ap_ar_page` (the "Initialize AP Exceptions Cache" process) never reads EBS. It only calls `apex_collection.collection_exists`, which explains the 1.1 s average on 115 p20.

The EBS read is the "Refresh AP Report" DA → `refresh_ap_ar_summary(200)` → `XXME_AP_AR_DETAIL_PKG.get_summary`. AP volumes are small: 1,809 unprocessed AP events in total, and about 60K headers per month for the three ledgers. The read takes 0.14–1.30 s. It has the same double-read shape as RC2, but at this size it doesn't matter. The 778 s is explained in section 2.

## 5. Fixes (new objects, App 128 only)

| File | Object | Change |
|---|---|---|
| `02_ap_sla_xxme_sla_error_drill_pkg_v2.sql` | `XXME_SLA_ERROR_DRILL_PKG_V2` (same spec as the original, reuses `XXME_SLA_ACCT_ERROR_OT/_NT`) | Adds `AND NVL(xah.gl_transfer_status_code,'N') <> 'Y'`. `N5` evaluates it in the index, so only untransferred headers get a table visit. Also: comma joins with `(+)`, a literal `application_id` on every XLA table, and `INDEX(xah XLA_AE_HEADERS_N5)`. Validation, literals, columns, `ORDER BY` and `NO_DATA_NEEDED` are unchanged. |
| `02_ap_sla_xxme_sla_summary_pkg_v2.sql` | `XXME_SLA_SUMMARY_PKG_V2` (same spec, reuses `XXME_SLA_SUMMARY_ROW_OT/_NT`) | The event branch carries `entity_id`, the dates and the statuses it already read. Only the small "final, not transferred" header branch looks events up through `XLA_EVENTS_U1`. `UNION` (distinct) replaces `DISTINCT event_id`. Every carried column depends on `EVENT_ID`, so it still gives one row per event. The query uses inline views instead of `WITH`, comma joins with `(+)`, and literal `707` on every XLA table. Classification, severity, `ORDER BY`, period checks and the future-period short-circuit are unchanged. |
| `02_ap_sla_xxme_exc_cache_pkg_v2.sql` | `XXME_EXC_CACHE_PKG_V2` (same spec as `XXME_EXC_CACHE_PKG`) | A byte-for-byte copy, except that `refresh_cm_sla_summary` calls `xxme_sla_summary_pkg_v2` and `load_sla_errors` calls `xxme_sla_error_drill_pkg_v2`. AP/AR procedures are unchanged and still use `XXME_AP_AR_DETAIL_PKG`. Verified with `diff`: only 4 lines differ. |
| `02_ap_sla_bench.sql` | read-only bench | Baseline and candidate SQL texts, extracted byte-for-byte from the deployed bodies and the V2 files. They are run the same way the packages run them. Output: per-ledger rows, events, checksum and seconds, plus the invariant query. |

No new types, indexes, MVs, jobs or caches were added. Compile order: summary_v2, drill_v2, cache_v2, spec before body, then `show errors`. **Not compiled. Approval required.**

**Why RC1 is safe.** SLA transfers only **final** headers to GL, so a header in `I` or `RELATED_EVENT_ERROR` status never has `GL_TRANSFER_STATUS_CODE='Y'`. Verified live (section 6):
- **All history**, apps 200 / 222 / 707, all ledgers: 2 + 90 + 1,669 error headers, **0** with `gts='Y'`.
- Sep–Dec 2026 for the three ledgers: 35 error headers. The candidate keeps all 35.

## 6. Before / after (back to back, same session) and parity

Pairs alternate which side runs first. Figures are first run / second run in seconds. Two bench runs per case: `bench_run1`, and the final run of `02_ap_sla_bench.sql` (18:05). Plus `bench_run2` for the extra cases.

**Page 41: `XXME_SLA_SUMMARY_PKG` → `_V2`**

| Case | Base s | Cand s | Parity (rows / events / chk per ledger) |
|---|---|---|---|
| DEC-2026, all 3 ledgers | 3.55 / 2.71; 5.31 / 4.09 | 1.28 / 1.14; 1.68 / 1.22 | match: 1003 20/2483 (later 2497), 5001 5/363, 10001 13/16180, chk identical in each pair |
| NOV-2026 | 0.22 / 0.24; 0.42 / 0.18 | 0.66 / 0.23; 1.19 / 0.31 | match (5001: 1 row / 2 events). Tiny workload, no gain, within noise |
| OCT-2026 | 0.32 / 0.19 | 1.07 / 0.27 | match (0 rows). Tiny workload, within noise (cand ran first, cold) |
| JAN-2027 (future) | skipped | skipped | same short-circuit |
| **Synthetic month-end scale**: same cursor shape, event branch on `XLA_EVENTS_N1` for all statuses of 11-30 (300,329 events) | 25.66 / 11.15; 10.66 / 6.96 | 6.68 / 4.52; 3.13 / 2.65 | match |
| Synthetic, 11-27..11-30 (475,688 events) | 23.27 / 13.86 | 15.14 (first, cold) / 8.84 | match |

**Page 42: `XXME_SLA_ERROR_DRILL_PKG` → `_V2`**

| Case | Base s | Cand s | Parity |
|---|---|---|---|
| NOV 707 **1003** MTL | 6.45 / 6.87; 9.22 / 9.70 | 1.60 / 1.15; 2.56 / 1.47 | match (0 rows) |
| NOV 707 **5001** MTL | 2.58 / 2.65; 3.56 / 2.94 | 0.62 / 0.68; 0.83 / 0.63 | match (2 rows, chk 656736869) |
| NOV 707 5001 org 45204 MTL (the P41 drill) | 4.14 / 4.10; 3.77 / 0.50 | 1.18 / 0.78; 0.83 / 0.33 | match (2 rows) |
| NOV 707 **10001** MTL | 1.41 / 1.36; 1.79 / 1.44 | 0.46 / 0.34; 0.47 / 0.38 | match (0 rows) |
| DEC 707 1003 MTL | 1.84 / 2.07; 2.31 / 2.23 | 0.36 / 0.27; 0.39 / 0.31 | match (10 rows, chk 3727766849) |
| DEC 707 1003 org 45203 MTL | 0.86 / 0.64 | 0.49 / 0.37 | match (10 rows) |
| DEC 707 5001 MTL | 0.77 / 0.71; 0.76 / 0.77 | 0.21 / 0.18; 0.19 / 0.20 | match (12 rows, chk 5557281911) |
| DEC 707 10001 MTL | 0.24 / 0.24; 0.24 / 0.25 | 0.10 / 0.09; 0.09 / 0.09 | match (0 rows) |
| OCT 707 1003 WIP | 14.45 / 13.61 | 3.24 / 2.30 | match (0 rows) |
| DEC 707 1003 RCV | 2.23 / 2.13 | 0.98 / 0.39 | match (0 rows) |
| NOV 200 AP_INVOICES 1003 / 5001 / 10001 | 0.14–0.58 | 0.07–0.20 | match (0 rows) |
| DEC 200 AP_PAYMENTS 1003 / 5001 / 10001 | 0.13–6.34 | 0.08–0.18 | match (0 rows) |

**Driving-set parity, all entities and orgs.** This is the invariant query at the end of `02_ap_sla_bench.sql`, for apps 200 / 222 / 707, ledgers 1003 / 5001 / 10001, 2026-09-01 to today. Error headers found vs kept by the candidate:

| App | Month | 1003 | 5001 | 10001 |
|---|---|---|---|---|
| 222 | Dec | 11 / 11 | - | - |
| 707 | Nov | - | 2 / 2 | - |
| 707 | Dec | 10 / 10 | 12 / 12 | - |

`err_with_gts_y` = 0 everywhere. All-history checks gave 0 out of 1,761 error headers.

**Page 20**: no candidate. The baseline is in section 3.

**Honest caveats**
- The P41 gain shows only when the backlog is large. For tiny periods (NOV/OCT today) both versions run in 0.2–1.2 s and the difference is noise.
- Most P42 cases return 0 rows today. Parity of the error set is therefore backed mainly by the 10/12/2-row cases and the driving-set invariant query, not by many rows.
- DEC-2026 data is live: event counts moved between bench runs (1003: 2483 → 2497). Parity was always compared inside one back-to-back pair.

## 7. Not tested

- **Compile and run of the V2 packages.** DDL is not allowed. The exact SQL texts were executed through the bench, but the PL/SQL wrappers and the APEX collection path were not run: no `show errors`, no page run in 128.
- **The real 12-01 month-end state.** The data has moved on. The 300K–476K scale runs are **synthetic** (all event statuses through `XLA_EVENTS_N1`), not a page parameter set. They show the per-event cost of the two cursor shapes, not the page output.
- **True cold cache.** The ADG cache can't be flushed. "First" means the first run in the session.
- **Load on ADG at month-end.** ADG-side waits can't be observed (`V$`/ASH via `@ADG` give ORA-00942).
- **AR (222) drill timings on P42.** Only the invariant was checked for 222. Page 30 (AR) is out of scope.
- **Other DB links.** Only `ADG` is approved by `normalize_db_link`.
- **APEX page-level timings in 128 after repointing.**

## 8. App 128 wiring

Deploy the three V2 files to `GL_ACCOUNTS`, in this order: summary_v2, drill_v2, cache_v2. Then repoint **in App 128 only**:

| Page | Component | Current code | Change to |
|---|---|---|---|
| 41 | Process "Enable SLA Report" (On Submit, button `RUN_SLA`) | `xxme_exc_cache_pkg.refresh_cm_sla_summary(...)` | `xxme_exc_cache_pkg_v2.refresh_cm_sla_summary(...)` (same parameters) |
| 42 | Process "Load SLA Accounting Errors Cache" (Before Header) | `xxme_exc_cache_pkg.load_sla_errors(...)` | `xxme_exc_cache_pkg_v2.load_sla_errors(...)` |
| 42 | DA "Refresh SLA Errors", action seq 5 (Execute Server-side Code, `p_force_refresh => 'Y'`) | `xxme_exc_cache_pkg.load_sla_errors(...)` | `xxme_exc_cache_pkg_v2.load_sla_errors(...)` |
| 20 | Process "Initialize AP Exceptions Cache" and DA "Refresh AP Report" (seq 5) | `xxme_exc_cache_pkg.*` | No change needed. Repointing to `_v2` is optional and behaves the same. |
| 41 | Static region "Warning" text ("approximately 30–60 seconds") | | Optional text update after UAT. |

Notes:
- **Shared components.** `XXME_EXC_CACHE_PKG` is shared by 115 and 128, and by page 30. That is why it was copied to `_V2` and not changed in place.
- **Possible clash.** If another wave5 target (e.g. AR page 30) also creates `XXME_EXC_CACHE_PKG_V2`, merge the two copies. Only `refresh_cm_sla_summary` and `load_sla_errors` differ in this one.
- **No scheduler jobs involved.** No component of this target runs from a job.
- **Promoting to 115 later.** Repoint the same three call sites in 115.

## 9. Files

- `C:/Dev/Gravity-Apex/aws-tms-auth/db/wave5_perf/02_ap_sla_xxme_sla_summary_pkg_v2.sql`
- `C:/Dev/Gravity-Apex/aws-tms-auth/db/wave5_perf/02_ap_sla_xxme_sla_error_drill_pkg_v2.sql`
- `C:/Dev/Gravity-Apex/aws-tms-auth/db/wave5_perf/02_ap_sla_xxme_exc_cache_pkg_v2.sql`
- `C:/Dev/Gravity-Apex/aws-tms-auth/db/wave5_perf/02_ap_sla_bench.sql` (read-only, about 4–5 min)
- `C:/Dev/Gravity-Apex/aws-tms-auth/db/wave5_perf/02_ap_sla_FINDINGS.md`

**Suggested prevention rule** (for the EBS rules file, not added here): when filtering `XLA_AE_HEADERS` on a non-final `ACCOUNTING_ENTRY_STATUS_CODE` over a date range, also add `NVL(gl_transfer_status_code,'N') <> 'Y'`, so that `XLA_AE_HEADERS_N5` filters in the index. Non-final headers are never transferred.

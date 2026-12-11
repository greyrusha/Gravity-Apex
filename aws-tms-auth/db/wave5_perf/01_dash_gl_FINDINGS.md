# Wave 5 perf: dash_gl (Page 1 Month End Dashboard, Page 10 General Ledger)

Target: `XXME_DASHBOARD_PKG.get_overview_cards` (Page 1 region `MONTH_END_OVERVIEW`) and
`XXME_GL_SUMMARY_PKG.get_summary` (Page 10 region `GL Readiness`), apps 115 and 128, schema
GL_ACCOUNTS, EBS over `@ADG`.

Tested on 2026-12-05 between 17:30 and 18:10 GMT with SQLcl against `APEXQ_AWS`. Only read-only statements were run.

## Verdict: no change needed

Both functions are fast today in every case I could build: warm runs for all three ledgers
take under 1 s. Outside the very first batch of the day (see "ADG noise" below), no single
call took more than 3.8 s. I could not reproduce the reported slow loads with any realistic
input. I did not write a `_V2` package, and 128 needs no
rewiring. `01_dash_gl_bench.sql` is a read-only harness that records the baseline and the
per-ledger checksums. Re-run it the next time the dashboard feels slow.

## Baseline (period NOV-2026, ledgers 1003 / 5001 / 10001)

Function level. One call returns all three ledgers, because both packages hard-code
`ledger_id IN (1003, 5001, 10001)`.

| Component | Period | Rows | 1st run (s) | Warm run (s) |
|---|---|---|---|---|
| get_overview_cards (fresh SQLcl session, includes DB link logon) | NOV-2026 | 5 | 2.56 / 3.11 / 3.80 (3 sessions) | 0.60 to 0.80 (6 runs) |
| get_overview_cards | DEC-2026 (current month, 739 AP + 55 AR exceptions) | 5 | 0.95 / 1.52 | 0.27 to 0.80 |
| get_summary | NOV-2026 | 3 | 0.48 / 0.59 | 0.38 to 0.60 |
| get_summary | DEC-2026 | 3 | 0.14 | 0.13 to 0.29 |

ADG noise: in the first batches of the day, some identical warm calls were slow:
get_overview_cards took 7.2 s (NOV) and 4.3 s (DEC), and get_summary took 4.0 s and 3.3 s
(NOV). In the same minutes, every piece of those calls timed on its own took under 1 s.
None of the more than 60 later calls went over 1 s warm.

Component level, NOV-2026: the exact SQL text the packages build, run per ledger and for
the 3-ledger set (B2 in the bench). Timings are first run / warm run in seconds, then rows.

| Statement (package source) | 1003 | 5001 | 10001 | 3-ledger set |
|---|---|---|---|---|
| P10 `period_count` (XXME_DB_SOURCE_PKG) | 0.02 / 0.01, 1 | 0.02 / 0.01, 1 | 0.02 / 0.01, 1 | 0.03 / 0.01, 1 |
| P10 get_summary main cursor | 0.16 / 0.22, 1 | 0.19 / 0.17, 1 | 0.18 / 0.16, 1 | 0.56 / 0.49, 3 |
| P1 step 1, period bounds (gl_period_statuses) | 0.03 / 0.02, 3 | 0.02 / 0.02, 3 | 0.03 / 0.02, 3 | 0.03 / 0.02, 3 |
| P1 step 2, GL card aggregate | 0.16 / 0.15, 1 | 0.17 / 0.18, 1 | 0.16 / 0.16, 1 | 0.51 / 0.46, 1 |
| P1 step 3, AP+AR XLA exception pass | 0.18 / 0.18, 0 | 0.14 / 0.11, 0 | 0.46 / 0.15, 1 | 0.33 / 0.20, 1 |

Reference checksums from the bench (B1/B2). These are the parity reference for any future change.
- get_overview_cards NOV-2026: 1003 sum=9 chk=4032137829; 5001 sum=1 chk=11184771779; 10001 sum=4 chk=10346714777; card chk=11249340197.
- get_summary NOV-2026: 1003 open=9 chk=2496591423; 5001 open=1 chk=2909761323; 10001 open=3 chk=3355198917.
- The same checksums came back on both runs and in every repeated session.

## What I tried in order to reproduce the slowness

| Condition | Result |
|---|---|
| 15 periods, JAN-2020 to JUN-2027 (past, current and future) | Cards: 1.45 to 2.70 s on the first call per period, 0.34 to 0.96 s on the second. Future periods take 0.10 to 0.36 s because of the short-circuit. get_summary: 0.13 to 0.69 s for every period. |
| NULL period, lower-case and padded period (`' nov-2026 '`), NULL db link | NULL fails fast with ORA-20001 (0.3 s). The padded value is normalised (0.67 s). |
| "All ledgers" / NULL ledger | Not applicable. Neither function takes a ledger parameter; the scope is hard-coded to the 3 ledgers. |
| Cold SQLcl session (DB link logon and first parse) | Cards 2.56 to 3.80 s. get_summary 0.59 s on its first call (after one `dual@ADG` logon). |
| **Mid-month volume replay** (B3): add back every AP/AR event dated in the window whose SLA header was created after the slow load, i.e. events that were still unprocessed then | 2026-11-20 18:19: 26,806 extra candidates (12,761 of them in the 3 ledgers), step 3 took **1.97 s / 0.87 s**. 2026-11-24 17:38: 33,760 candidates (16,939 in scope), **1.32 s / 1.16 s**. |
| Scheduler overlap (`all_scheduler_job_run_details`, Nov 19 to 30) | No overlap with any slow load. XXME_INV_RECON_REFRESH_JOB runs at 04:00/12:00 and finished by 12:08 (11-24) and 12:24 (11-30). The XXIC_MARKUP jobs run at xx:20. XXME_AI_USAGE_SYNC_JOB runs for 0 to 3 s. |
| EBS Create Accounting / Transfer to GL (`fnd_concurrent_requests@ADG`) on 11-20 | Many runs of 2 to 15 min, but none was running during the slow windows (14:46 to 15:03 and 18:19 to 18:48). |

## Root causes of the reported outliers (best evidence)

1. **115 p1, 11-20 14:05 to 15:02 (9.6 to 51.3 s): before the current code existed.**
   `XXME_DASHBOARD_PKG` and `XXME_DASHBOARD_CARD_OT` were created on 2026-11-20 at 17:16
   (`user_objects.created`). Those loads ran on the old 55-line inline region SQL, which made
   8 round trips. In addition, the 51.3 s load at 14:59:49 overlapped a 78 s Page 60 request
   in the same APEX session.
2. **Post-deploy p1 loads (11-20 18:19 to 20:05: 12 to 24 s; 11-24/25: 4.6 to 66 s, including 128 at 17:38, 66.3 s).**
   NOV-2026 was the default period then (`trunc(sysdate-7,'MM')`) and still in progress, with
   27k to 34k unprocessed SLA events. About half of those belonged to ledgers outside the
   scope: `xla_events` has no `ledger_id`, so they are dropped only after the
   `xla_transaction_entities` lookup. Replaying that volume today takes at most 2 s for the
   whole step-3 statement. The replay does more work than the real state did, because those
   events now have headers to read. The remaining 10 to 60 s were therefore environmental:
   the state or load of the ADG standby at that moment. I cannot confirm that, because
   neither `V$`/ASH on `@ADG` nor `V$SQL`/`DBA_HIST_*` on the APEX DB can be read (ORA-00942).
   The two 18:19:05/06 loads were also a double submit: two concurrent card refreshes in the
   same session.
3. **128 p10, 11-30 17:02:33, 589.1 s.** This was not a real page view. Evidence:
   - The APEX user is `GL_ACCOUNTS` (the parsing schema), and there was no login (no 4550 or LOGIN rows for that session).
   - The view is `Rendering` only. Every real p10 view is a 0.1 to 0.7 s `Rendering` followed by an `Ajax PLUGIN` IR fetch of 2.8 to 7.3 s.
   - A twin session `7546530790287` was created in the same second and took 0.7 s.
   - No debug messages exist.

   This is the pattern of a scripted `apex_session.create_session`/attach from a SQL session,
   where the logged elapsed time is the whole time the session stayed attached. A real p10
   view by ARTUR.RUSHEVICH at 17:09:51, inside that 589 s window, finished in 7.3 s.
   get_summary itself takes 0.13 to 0.69 s for every period tested. The "avg 119 s" for the
   week is this one entry averaged over 5 views.
4. **Small, inherent costs (no fix proposed):**
   - **First call per period is about 1 s slower than warm** (1.4 to 2.7 s against 0.3 to 0.9 s). In step 3 (`XXME_DASHBOARD_PKG` body, the `xla_ae_headers` branches of `candidate_events_raw`), every header of the month for the 3 ledgers is read through `XLA_AE_HEADERS_N5 (accounting_date, ledger_id, gl_transfer_status_code)`. The table must be visited for `accounting_entry_status_code`: NOV-2026 has 60,411 AP and 73,488 AR headers. That costs 0.3 to 0.45 s per application on cold blocks, against 0.2 s index-only. Making it index-only would mean assuming that `gl_transfer_status_code='Y'` implies `accounting_entry_status_code='F'`. That holds on current data (0 violating rows in NOV or DEC), but it changes the semantics, so it is not worth doing for less than 1 s.
   - **The events branch (`XLA_EVENTS_N3 (process_status_code, event_type_code)`) visits every unprocessed AP and AR event on every call** before it filters on `event_date`: about 1.8k AP and about 44k AR. The AR events are dated 2005 to 2037, mostly 2014 to 2021, and sit in about 3.2k blocks. Warm this costs 0.15 to 0.26 s. The only fix is to clean up the stale `U` events in EBS, which is a decision for the functional team. A new index is not allowed.

## Fixes

None. No package code was written. Both components are fast, and the slowness was not
reproduced (see above).

## Parity

Not applicable, because there is no candidate. The reference checksums above, from bench
sections B1 and B2, match between runs and between sessions. Use them to check any future
change.

## What was NOT tested

- The exact EBS data state of 11-20 and 11-24. The B3 replay approximates the candidate volume, not the state itself.
- Wait events on the ADG standby. There is no `V$`/ASH/AWR access on either database.
- Time spent inside the APEX engine and ORDS: the Cards region on Page 1 and the IR wrapper, count query and pagination on Page 10. The activity log shows the p10 IR Ajax at 2.8 to 7.3 s, while the function takes 0.13 to 0.69 s. That gap sits outside the package and was not measured.
- Concurrent multi-user load. Other wave-5 agents (for example `02_ap_sla_*`) were benchmarking against `@ADG` at the same time, which may have added noise in both directions.
- The `FEATURE_AI = INCLUDE` card path and `p_app_id = 128`. All runs used `p_app_id = 115`; the build-option lookup takes 0.14 s.
- Whether the 589 s session really was scripted. This is inferred from the activity-log pattern; no debug log exists.

## 128 wiring

None. Keep Page 1 `MONTH_END_OVERVIEW` on `XXME_DASHBOARD_PKG.get_overview_cards` and
Page 10 `GL Readiness` on `XXME_GL_SUMMARY_PKG.get_summary`. No shared component (job, type)
is affected.

## Suggested follow-up

Run `01_dash_gl_bench.sql` around 15 to 20 December, while DEC-2026 is building up
unprocessed SLA events, and at the same moment as a slow Page 1 load. If the B1/B3
timings are still under about 3 s while the page is slow, the time is being spent outside
the package (APEX/ORDS or ADG load), not in its SQL.

## Files

- `01_dash_gl_bench.sql`: read-only harness with sections B1 (functions), B2 (per-ledger components with checksums), B3 (mid-month replay) and B4 (period sweep). It ran in about 60 s on 2026-12-05.
- `01_dash_gl_FINDINGS.md`: this file.

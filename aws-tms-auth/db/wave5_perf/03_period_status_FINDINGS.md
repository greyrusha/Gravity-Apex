# Wave 5 perf: period_status (Page 60 Period Status)

Target: `XXME_PERIOD_STATUS_PKG.get_period_matrix` (region "Period Status Matrix") and
`XXME_PERIOD_STATUS_PKG.get_inv_org_details` (region "Inventory Organization Details"),
apps 115 and 128, schema GL_ACCOUNTS, EBS over `@ADG`.

Tested on 2026-12-05 between 18:10 and 18:45 GMT with SQLcl against `APEXQ_AWS`. Only read-only
statements were run. The APEX DB and the EBS standby use the same clock (GMT), so the timestamps
below can be compared directly.

The live package body matches the saved source in `scratchpad/src/XXME_PERIOD_STATUS_PKG.pkb`
once blank lines are ignored (diff of `all_source` against the file). Line numbers below refer to
that file. Live `all_source` line numbers are higher because the deployed body keeps its blank lines.

## Verdict: no change needed

Both functions are fast today in every case I tried. Warm runs take 0.1 to 0.5 s for the matrix
and 0.9 to 1.4 s for each ledger's inventory details. The slowest call I saw was 4.94 s,
a one-off that I could not reproduce. Every slow Page 60 load in the evidence (7.3 to 78 s)
ran **before** the current package existed and used the old inline region SQL. It also
coincided with EBS statistics gathering and with other long requests in the same APEX session.
I did not write a `_V2` package, and 128 needs no rewiring.
`03_period_status_bench.sql` is a read-only harness that records the baseline, the parity
checksums and the evidence. Re-run it the next time Page 60 feels slow.

## Baseline (period NOV-2026 = month offset -1 on 2026-12-05, ledgers 1003 / 5001 / 10001)

Function level: `select count(*), sum(pending), sum(ora_hash(all columns)) from table(fn(...))`.
Timings are first run / warm run in seconds. Three independent sessions were run.

| Component | Ledger | Rows | Session 18:10 (first / warm) | Bench run 1, 18:34 | Bench run 2, 18:38 | Checksum |
|---|---|---|---|---|---|---|
| get_period_matrix(-1) | all 3 (one call) | 5 | 1.05 / 0.48 | 0.45 / 0.28 | 0.26 / 0.13 | 9350018545 |
| get_inv_org_details(1003,-1,'N') | 1003 | 45 (pending 0) | 2.24 / 1.36 | 1.27 / 1.04 | 0.96 / 0.95 | 99943732865 |
| get_inv_org_details(5001,-1,'N') | 5001 | 15 (pending 0) | 1.39 / 1.22 | 1.01 / 1.07 | 0.92 / 0.93 | 37267785690 |
| get_inv_org_details(10001,-1,'N') | 10001 | 34 (pending 0) | 1.33 / 1.36 | 0.98 / 1.00 | 1.14 / 0.95 | 78336009073 |

The first matrix call at 18:10 includes opening the `@ADG` link (1.05 s).

Current month, DEC-2026 (offset 0). This data is live: the pending count for 1003 moved between
12 and 34 within 30 minutes as transactions arrived and were costed. Compare checksums only
back to back.

| Component | Rows | First / warm (s) | Checksum (last bench run) |
|---|---|---|---|
| get_period_matrix(0) | 5 | 0.89 / 0.42; bench 0.26 / 0.12 | 8626649094 |
| get_inv_org_details(1003,0) | 45 (pending 12 to 34) | 1.29 / 1.16; bench 0.98 / 0.90 | 97991953642 (pending 34) |
| get_inv_org_details(5001,0) | 15 (pending 1) | 1.28 / 1.24; bench 0.96 / 0.97 | 35109695069 |
| get_inv_org_details(10001,0) | 34 (pending 0) | 1.24 / 1.17; bench 0.95 / 1.11 | 78023144604 |

Component level (bench B2). These are the pieces of the exact literal SQL that `get_inv_org_details`
builds (pkb lines 163-344). Seconds per bench run.

| Piece (pkb lines) | NOV-2026 | DEC-2026 |
|---|---|---|
| MMTT branch (224-229) | 0.05 to 2.34 (2.34 on the very first cold call) | 0.04 to 0.64 |
| MMT branch, `N10` hint (231-237) | 0.07 to 0.63 | 0.08 to 0.20 (4 to 16 rows) |
| WCTI, 3 WSM branches, LCM (239-273) | 0.02 to 0.16 each | 0.02 to 0.16 each |
| SHIP branch, 3 sub-branches (275-333) | 0.12 to 1.60 | 0.32 to 0.90 (11 rows) |
| All events grouped, subquery `p` (221-336) | 0.49 to 1.20 | 0.43 to 1.41 |
| Org list + `org_acct_periods` only, no `p` | 0.15 to 0.42 (1.90 on its first hard parse) | 0.15 to 0.82 |
| Full statement | 0.91 to 1.52 | 0.91 to 2.66 (one run) |
| Matrix statement (pkb 408-522) | 0.03 to 0.63 | 0.24 to 0.50 |

## What I tried in order to reproduce the slowness

| Condition | Result |
|---|---|
| Period sweep: offsets -24 to +3 (DEC-2024 to MAR-2027), all 3 ledgers, hide flag alternating Y/N, 3 sweeps (252 inventory calls, 84 matrix calls) | Matrix 0.24 to 1.44 s. Inventory 0.90 to 2.04 s, plus one call of 4.94 s (10001, OCT-2026, hide=Y). Five reruns of that exact call took 1.11 to 1.43 s. |
| Cold sessions: a new SQLcl session each time, so the first call opens the DB link | Matrix first: 0.71, 0.79 and 3.36 s. Inventory (1003) first: 1.55, 1.70 and 1.93 s. Second call 0.43 to 1.53 s. |
| Concurrency: 3 sessions in parallel, each calling matrix + inventory for one ledger, NOV and DEC (as the page refreshes both regions together) | Matrix 0.75 to 1.11 s, inventory 1.08 to 1.23 s. No slowdown. |
| "All ledgers" / NULL ledger / ledger outside scope | Not a real option. The matrix is hard-coded to the 3 ledgers. `get_inv_org_details` returns 0 rows for NULL or 1001 in 0.10 to 0.26 s. A NULL offset and a NULL db link default to the current month and ADG (0.36 to 0.68 s). Offset 25 fails fast with ORA-20082 (0.3 s). |
| Scheduler overlap (`all_scheduler_job_run_details`, 11-19 to 11-25) | No APEX DB job was running during any Page 60 view over 2.5 s (B5 returns no rows). XXIC_MARKUP_R_* runs at xx:20 for 1.5 to 3.5 min, XXINV128_ORG_PERIOD_DAILY at 08:00 GMT, and XXME_INV_RECON_REFRESH_JOB at 17:00 GMT. |
| The old pre-wave-3 inline region SQL, run today with the same binds (bench B6, extracted from `aws-tms-auth/backups/wave3_pre_patch_apex/f115.sql`) | Matrix 0.25 to 0.95 s. Inventory 1003: 1.50 to 3.11 s first, 1.19 to 1.83 s warm. 5001: 0.60 to 1.00 s. 10001: 0.96 to 1.14 s. Even the old code is not slow on today's standby. |

## Root causes of the reported outliers (best evidence)

Source: `apex_workspace_activity_log`. The `reset_R_<region id>` rows are the two region
refreshes: `...851` / `...0003` is the matrix and `...852` / `...0008` is the inventory details
(`rows_queried` = rows + 1). The current `XXME_PERIOD_STATUS_PKG` body and the
`XXME_P60_*` types were created on **2026-11-20 between 17:16:16 and 17:16:17** (`user_objects`).

| Time (GMT) | App | Region | Seconds | Code that ran | Other activity at the time |
|---|---|---|---|---|---|
| 11-20 02:23:11 | 115 | matrix | 7.32 | old inline SQL | EBS Gather Schema Statistics: 228 requests, 02:01:46 to 02:47 (the last one ended 09:57) |
| 11-20 02:23:24 | 115 | inventory 1003 | 30.52 | old inline SQL | same |
| 11-20 02:23:57 | 115 | inventory 10001 | 9.56 | old inline SQL | same |
| 11-20 15:00:02 | 115 | matrix | **78.0** | old inline SQL | the same APEX session's Page 1 Ajax call at 14:59:49 took 51.3 s; Gather Schema Statistics running from 14:45:28 to 00:32 |
| 11-20 15:01:31 | 115 | inventory 5001 | 16.22 | old inline SQL | Gather Schema Statistics |
| 11-20 15:02:39 | 115 | matrix + inventory | 11.46 / 11.96 | old inline SQL | the same session's Page 1 Ajax call at 15:02:28 took 35.7 s |
| 11-20 15:02:51 | 115 | inventory 5001 | 4.71 | old inline SQL | |
| 11-20 18:42 to 18:43 | 115 | matrix / inventory | 1.26 / 4.46 | **current package** | |
| 11-24 12:36 | 115 | matrix / inventory 1003 / inventory 10001 | 3.36 / 3.61 / 2.81 | current package | |
| 11-24 18:57 to 18:59 | 128 | matrix x3 / inventory 1003 | 0.86, 5.1, 0.7 / 4.15 | current package | |

An EBS ADOP cycle ("Online Patching In Progress", request 1864254291) also ran from
11-19 10:47 to 11-21 08:22.

1. **Every slow load ran the pre-wave-3 code.** Before 17:16 on 11-20, Page 60 ran the 13 KB
   inline region SQL. It used bind expressions such as `add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))`
   in every branch, together with `org_organization_definitions@ADG` / `hr_operating_units@ADG`.
   Wave 3 replaced it with the packaged literal SQL. The weekly figures for 11-16 (average 12.6 s,
   maximum 78 s) and the 30-day p90 of 20.5 s are made up of those 8 pre-deploy refreshes.
2. **They coincided with EBS statistics gathering and an ADOP cycle.** Statistics gathered on the
   primary are applied on the ADG standby and invalidate the dependent cursors, so every remote
   statement is hard-parsed again. I believe this is why the same old SQL that runs in 0.25 to 3.1 s
   today took 7 to 30 s at 02:23. I cannot confirm it: there is no `V$`/ASH access on `@ADG`.
3. **The 78 s and 11 to 12 s refreshes at 15:00 to 15:02 overlapped long Page 1 calls in the same
   APEX session** (51.3 s and 35.7 s). The 01_dash_gl findings cover those Page 1 calls. So
   Page 60 was competing for the same standby, which was gathering statistics, at the same moment.
4. **After the deploy, nothing was slower than 5.1 s.** For 115 the region refreshes took 1.26 to
   4.46 s (average 3.1 s); for 128 they took 0.7 to 5.1 s. None of the 4 to 5 s refreshes
   overlapped another request. They are the first region refresh after navigating to the page,
   which includes APEX rendering and the first `@ADG` use in that pooled database session. My
   cold-session first calls took up to 3.4 s. I cannot split that time further without APEX
   debug output for those views.

## Where the ~1 s of get_inv_org_details goes (observation only, no fix)

- About half the time is the pending-events subquery `p` (pkb lines 221-336). Its SHIP branch
  (lines 275-333) takes 0.12 to 1.6 s. `p` is not limited to the ledger's organizations: it groups
  every organization's events for the month, and only then outer-joins to `mp`. Pushing the
  ledger's organization list into each branch might save 0.3 to 0.5 s per call. That is below the
  3 s threshold, and the result is already 10x faster than the user's proven correlated-subquery
  pattern (`inv_org_period_status.sql`, about 14 s), so I did not write it.
- The org list with `org_acct_periods` takes 0.15 to 0.2 s warm. The rest is the round trip over the link.
- The matrix (pkb 408-522) takes 0.1 to 0.5 s warm. Its inventory branch takes about 0.3 s.

## Fixes

None. No package code was written, and no `XXME_PERIOD_STATUS_PKG_V2` was created. That name is
still free: `all_objects` has only `XXME_PERIOD_STATUS_PKG` and its row types.

## Parity

There is no candidate, so there is nothing to compare against. Bench B1 runs each live function
back to back with the exact literal SQL text that the package builds (copied verbatim from the
body, same literal construction), for NOV-2026 and DEC-2026, the 3 ledgers and 2 runs each.
**PARITY OK on 32 of 32 comparisons in both bench runs**, on row count, pending sum and
`sum(ora_hash(...))` over all 12 (inventory) or 5 (matrix) columns. The NOV-2026 reference
checksums are in the baseline table. Use them, and the harness, to check any future change.

## What was NOT tested

- The exact standby state on 11-20, including any wait events. There is no `V$`/ASH/AWR access
  on `@ADG` or on the APEX DB (ORA-00942). The statistics-gathering explanation is based on the
  timing coincidence only.
- APEX-side time (rendering, ORDS pool, the first link logon in a pooled session) as distinct from
  the SQL. I timed only the package calls from SQLcl. I did not load the page in a browser.
- The pending path with real volume in a closed month. NOV-2026 has 0 pending events in all 3
  ledgers. DEC-2026 (live) had 15 to 37 events in 1 to 2 organizations.
- The Page 62 drill-down (out of scope) and `get_statuses` (not used by Page 60).

## 128 wiring

None needed. App 128 Page 60 calls the same `XXME_PERIOD_STATUS_PKG` functions as 115 and gets
the same timings: 0.7 to 5.1 s per region refresh in the activity log, about 1 s or less in
SQLcl. No shared component (job, type or MV) is involved.

## Files

- `aws-tms-auth/db/wave5_perf/03_period_status_bench.sql`: read-only harness. It contains B0 context, B1 function vs literal parity, B2 component timings, B3 period sweep, B4 edge parameters, B5 activity-log, scheduler and EBS-request evidence, and B6 the pre-wave-3 SQL for reference. The whole bench runs in about 2.5 min.

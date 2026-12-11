# 06 inv_recon_job: XXME_INV_RECON_REFRESH_JOB (Page 73 Inventory Reconciliation, apps 115/128)

Target: `XXME_INV_RECON_PKG.run_scheduled_refresh`. It runs daily at 04:00 and 12:00 America/New_York. Each run calls `run_reconciliation` → `execute_run_core` once per ledger and period it captures.
Verdict: **change recommended.** Candidate package `XXME_INV_RECON_PKG_V2` keeps the same signatures and writes to the same snapshot tables. On all 6 captures the job makes today, its remote reads take **74–76 s instead of 123–139 s (−40 to −45 %)**. For the 1003 open-period capture, the largest one, they take **14–16 s instead of 34–47 s**. Parity is exact on every statement, for every ledger and period tested.

Everything below was run read-only through SQLcl `APEXQ_AWS` on 2026-12-05, between 19:30 and 21:00 UTC. Nothing was compiled, written or committed.

## 1. What the job does today

* `run_scheduled_refresh` loops over ledgers 5001, 10001 and 1003. For each one it takes the latest open period (DEC-2026) and the latest closed period (NOV-2026, which is still recaptured because it ended less than 45 days ago). **That makes 6 captures per job run** since DEC-2026 opened.
* Each capture runs 13 dynamic remote statements plus the org-metadata cursor. Every statement's ref cursor is fetched **one row per FETCH**.
* There is no per-step log. `XXME_INV_RECON_RUN` keeps only `elapsed_seconds` per run, and `stage_message` is overwritten at each stage.

Per-run elapsed seconds from `XXME_INV_RECON_RUN`. The job totals come from `user_scheduler_job_run_details`.

| Job start (ET) | 5001 DEC | 5001 NOV | 10001 DEC | 10001 NOV (HYBRID) | 1003 DEC | 1003 NOV | Job total |
|---|---|---|---|---|---|---|---|
| 12-05 12:00 | 70.4 | 42.4 | 59.5 | 28.7 | **260.4** | 55.4 | **8 m 54 s** |
| 12-05 04:00 | 26.6 | 20.9 | 29.2 | 37.3 | 154.2 | 33.2 | 5 m 05 s |
| 12-04 12:00 | 145.1 | 52.0 | 137.3 | 71.9 | 298.1 | 91.1 | 13 m 18 s |
| 12-04 04:00 | 41.6 | 52.1 | 74.4 | 64.5 | 237.5 | 55.8 | 8 m 53 s |
| 12-03 12:00 | 215.9 | 69.3 | 95.1 | 176.9 | 164.6 | 86.9 | 13 m 31 s |

Overlap check: `all_scheduler_job_run_details` around 04:00 and 12:00 ET shows only `XXME_AI_USAGE_SYNC_JOB`, which runs in about 0 s, and `XXINV128_ORG_PERIOD_DAILY`, which runs at 03:00 ET and finishes before 04:00. No GL_ACCOUNTS job competes with the refresh. The local snapshot tables are small and indexed (13.7K `ORG_SNAP` rows, PK/N1 on `(run_id,ccid)`), so the local inserts and updates are not the cost.

## 2. Baseline: remote reads of `execute_run_core`, replayed with exact statement texts and fetch style

Harness: `06_inv_recon_job_bench.sql`, mode B. It uses the package's statement texts verbatim, fetches one row at a time, and does the same in-memory CCID bookkeeping, so the GL, JE and XLA chunks read the same CCIDs. B1 is the first run in the session and B2 is the warm repeat.

| Ledger | Period (mode) | Rows fetched | B1 first (s) | B2 warm (s) |
|---|---|---|---|---|
| 1003 | NOV-2026 (BOLINF, 32 closed orgs) | 1,466 | 30.79 | 32.89 |
| 5001 | NOV-2026 (BOLINF, 8 orgs) | 439 | 13.63 | 15.72 |
| 10001 | NOV-2026 (HYBRID, 18 closed + 1 open) | 579 | 17.57 | 17.28 |
| 1003 | DEC-2026 (LIVE_EBS, 32 open orgs) | 1,426 | 47.46 | 33.81 |
| 5001 | DEC-2026 (LIVE_EBS, 8) | 429 | 16.20 | 12.76 |
| 10001 | DEC-2026 (LIVE_EBS, 18) | 539 | 13.27 | 10.35 |
| **Job (6 captures)** | | **4,878** | **138.9** | **122.8** |

Heaviest steps in the baseline (B2, seconds):

| Step (package line) | 1003 NOV | 5001 NOV | 10001 NOV | 1003 DEC | 5001 DEC | 10001 DEC |
|---|---|---|---|---|---|---|
| On-hand open, MOQD (497–570) | – | – | 0.11 | **20.13** (first run 32.72) | 4.65 | 4.24 |
| On-hand closed, BOLINF + KFV (455–492) | 4.54 | 1.27 | 0.82 | – | – | – |
| WIP (582–649) | 9.25 | 7.53 | 3.09 | 7.01 | 5.57 | 2.73 |
| CPCS (792–802) | 10.57 | 3.45 | 8.31 | – | – | – |
| Configured accounts (1089–1142) | 2.14 | 0.66 | 1.15 | 1.99 | 0.69 | 1.10 |
| GL balances (1182–1215) | 2.30 | 0.71 | 1.26 | 1.96 | 0.71 | 1.12 |
| GL JE bridge (1440–1460) | 1.09 | 0.55 | 0.41 | 0.80 | 0.46 | 0.28 |

## 3. Root causes (line numbers refer to the live `XXME_INV_RECON_PKG` body)

1. **One network round trip per fetched row.** All 11 remote fetch loops in `execute_run_core` use `FETCH l_cur INTO <scalars>` on a ref cursor: lines 441, 660, 684, 810, 842, 869, 896, 1150, 1218, 1472 and 1532. PL/SQL does not array-fetch ref cursors, and over `@ADG` each FETCH is one round trip. Measured: 1,000 rows from `dual@adg` took **5.42 s single-row against 0.03 s with BULK COLLECT LIMIT 500** (`select level from dual@adg connect by level<=300` alone takes 1.66 s). The job fetches about 4,900 rows, so it spends **about 26 s on latency alone**, more if the link RTT is higher at job time. This is why steps that return few rows but take seconds, such as the configured accounts, GL balances and JE steps, scale with row count at about 6 ms per row.
2. **The on-hand open statement unpivots ×5 before costing (lines 497–570).** The `(select level k from dual connect by level<=5) e` join sits in the same block as the `CST_ITEM_COSTS` outer join. CST_ITEM_COSTS has 118M rows and 3.6M blocks. The MOQD aggregate is 212K rows for 1003 (120K distinct org/items) and is costed and multiplied by 5 before the group by. The plan is also fragile: the same x→CIC join under a different plan (hash join through `CST_ITEM_COSTS_N2`) took 65–80 s. The baseline takes 14–33 s for 1003, against **4.3–6.4 s** for the pre-aggregated form.
3. **The on-hand closed statement joins `GL_CODE_COMBINATIONS_KFV.concatenated_segments` (lines 455–492).** The KFV computes a 30-branch `DECODE(chart_of_accounts_id, …)` concatenation for every row of the chart before the join. For the three approved charts (50310, 50451, 50551) the KFV expression is exactly `SEGMENT1||'.'||…||'.'||SEGMENT9`: I read the view text from `all_views@adg` and checked `fnd_id_flex_segments`. The step takes 3.7–5.0 s for 1003.
4. **Not fixed: the WIP and CPCS reads are inherent.** WIP full-scans `WIP_PERIOD_BALANCES` (234K blocks; 4.1M of its 10.3M rows belong to 1003) and `WIP_DISCRETE_JOBS` (102K blocks) on every capture. CPCS reads 1.67M rows for 1003 NOV through the period index. Alternatives I tested:
   * pre-aggregating WPB per job: 10–40 % slower;
   * WPB through `WIP_PERIOD_BALANCES_U1` NL: 3–4× slower;
   * a CPCS org predicate disabled or an N1 hint: no faster than the warm baseline.

   All of these had exact parity. Gains would need different row counts (`source_rows` is stored in `ORG_SNAP`) or new indexes, so I left these statements unchanged.
5. **Why the job is about 4× slower than the harness.** The job's run time is about 517 s against about 123–139 s replayed. The factors exist only at job time:
   * The first capture per ledger (DEC) runs cold. It is 2–7× slower in the job than in the harness, while the NOV capture that follows it, which reuses the same WIP and org blocks, is only 1.4–3× slower.
   * ADG load at 04:00 and 12:00 ET.
   * Link latency.

   A cold-start test on ledgers the job never touches (7001 and 17001, DEC-2026, on-hand open only):

   | Run | Baseline | V2 |
   |---|---|---|
   | Cold | 8.78 s | 4.95 s |
   | Warm | 4.56 s | 1.48–1.65 s |

   So cold I/O roughly doubles each statement's cost, and the job's variance is mostly cold I/O and load that no SQL change removes. Fixes 1–3 still remove work at every temperature. Since 2026-12-01 the job does **6 captures instead of 3**: the open DEC plus the closed NOV, which is recaptured twice a day for 45 days after it ends. Run time roughly doubled at that point.

## 4. Fixes in `XXME_INV_RECON_PKG_V2` (`06_inv_recon_job_xxme_inv_recon_pkg_v2.sql`)

| Fix | Change | Before → after (B2 → C2 warm, seconds) |
|---|---|---|
| F1 | All 11 remote fetch loops in `execute_run_core` use `BULK COLLECT … LIMIT 1000` (`c_fetch_limit`). Row processing is unchanged and still per row; local inserts are unchanged. | cfg accounts: 1003 2.14→0.28, 5001 0.66→0.11, 10001 1.15→0.12. GL balances: 1003 2.30→0.29, 5001 0.71→0.14, 10001 1.26→0.17. JE: 1003 1.09→0.22, 5001 0.55→0.15, 10001 0.41→0.13. About 26 s per job of latency removed. |
| F2 | On-hand open: MOQD (org, sub, cost group, item) is joined to `CST_ITEM_COSTS` once (`leading(x) use_nl(cic)`, frozen cost type 1), summed per element at (org, sub, cost group), and only then joined to MSI/MP/CCGA, unpivoted ×5 and grouped to (org, ccid, sub). The CASE expressions for account, row count, null-cost and value are the same as before. | 1003 DEC 20.13→4.34 (first run 32.72→4.62), 5001 DEC 4.65→1.22, 10001 DEC 4.24→1.59 |
| F3 | On-hand closed: when `l_coa_id IN (50310,50451,50551)`, the KFV is replaced with `GL_CODE_COMBINATIONS` and the identical 9-segment `'.'` concatenation as an outer-joined inline view. Any other chart falls back to the original KFV statement. | 1003 NOV 4.54→0.92, 5001 NOV 1.27→0.43, 10001 NOV 0.82→0.49 |
| F4 | `submit_reconciliation` schedules `XXME_INV_RECON_PKG_V2.EXECUTE_QUEUED_RUN`. | n/a (wiring) |
| F5 | `log_step` writes a timestamped line through DBMS_OUTPUT for each stage, for each completion or failure, and for the refresh start and end. The refresh job has `STORE_OUTPUT=TRUE` (checked), so after the switch, per-step timings appear in `USER_SCHEDULER_JOB_RUN_DETAILS.OUTPUT`. No table or DDL change is needed. | n/a (instrumentation for the cold and load question above) |

Kept as they were: `check_access` (XX_TMS_SECURITY_PKG), `validate_scope` (approved ledgers 1003/5001/10001 only), `validate_id_list` on every literal ID list, `DRIVING_SITE` on every remote block, classic `(+)` joins, and no `WITH`/MATERIALIZE. No new SQL types are used, only PL/SQL-local collection types. `load_bucket_detail` (dormant) and the HTML renderers are byte-identical.

Capture totals (all remote steps, seconds):

| Ledger / period | B1 first | C1 first | B2 warm | C2 warm | Change (warm) |
|---|---|---|---|---|---|
| 1003 NOV-2026 | 30.79 | 21.49 | 32.89 | 20.18 | −39 % |
| 5001 NOV-2026 | 13.63 | 11.55 | 15.72 | 11.81 | −25 % |
| 10001 NOV-2026 | 17.57 | 14.21 | 17.28 | 14.98 | −13 % |
| 1003 DEC-2026 | 47.46 | 15.81 | 33.81 | 13.66 | −60 % |
| 5001 DEC-2026 | 16.20 | 7.59 | 12.76 | 7.31 | −43 % |
| 10001 DEC-2026 | 13.27 | 5.05 | 10.35 | 5.69 | −45 % |
| **Job (6 captures)** | **138.9** | **75.7** | **122.8** | **73.6** | **−40 %** |

In V2 the remaining time is mostly WIP (3–9 s per capture) and CPCS (3–10 s per NOV capture). See root cause 4.

## 5. Parity

Each bench step compares the row count, the sum of all numeric columns, and the sum of `dbms_utility.get_hash_value` over the whole row, with numerics rounded to 6 dp. Rounding is needed because 38-digit sums differ in the 39th–40th digit depending on summation order, and that applies to the baseline against itself too. The derived CCID lists ("snapshot+cfg ccids" and "bridge ccids") are compared the same way.

* **NOV-2026 for 1003, 5001 and 10001: every step MATCHES** C1=B1 and C2=B2. For 1003, for example, the on-hand closed result is 558 rows with hash 293977033627 in both modes, and the 315 CCIDs and 121 bridge CCIDs are identical.
* **DEC-2026 for 5001 and 10001: every step MATCHES.**
* **DEC-2026 for 1003: every step MATCHES**, except that pending MMT and WCTI differ between C1 and B1. Those statements are unchanged in V2, and B1 also differs from B2 for them: live transactions were costed between runs. C2=B2 matches on every step.
* Standalone SQL checksums (bench section 2: count, value sums and `sum(ora_hash(...))` of the two rewritten statements against their baseline) are identical for every scope I ran. For example, 1003 DEC on-hand open: 569 rows, oh_val 514207784.146…, row_hash 1178510929586 in both. 1003 NOV closed: 558 rows, row_hash 1160136428073 in both.
* Extra ledgers in the cold test (7001 and 17001, DEC-2026, on-hand open) match too.
* The 13 unchanged bench statements are verbatim copies of the live package. The 2 rewritten ones are verbatim copies of the V2 file; I checked this by script.

## 6. Not tested

* **V2 was not compiled as a stored package**, because DDL is not allowed. Instead the whole V2 body was compiled as nested subprograms of an anonymous block that only executes `NULL`: `PL/SQL procedure successfully completed`. A deliberately broken copy failed with `PLS-00201`, so the check does catch errors.
* **V2 was not run end to end.** It inserts into and updates the snapshot tables. Its local insert, update and roll-up logic is unchanged from V1 apart from looping over fetched arrays.
* The job's elapsed time after the switch, and its cold behaviour at 04:00 and 12:00 ET. Only one cold test was done, on ledgers 7001 and 17001. F5 will log real per-step times once the job calls V2.
* That DBMS_OUTPUT actually lands in `USER_SCHEDULER_JOB_RUN_DETAILS.OUTPUT`. `STORE_OUTPUT=TRUE` is confirmed, but V1 prints nothing, so there is nothing to compare against.
* Periods other than NOV-2026 and DEC-2026 (for example OCT-2026, which is closed and fully BOLINF). HYBRID mode was covered by 10001 NOV-2026.
* `load_bucket_detail` (dormant; it still fetches one row at a time) and `submit_reconciliation`, `execute_queued_run` and `prune_old_runs` (logic unchanged).
* F3 assumes that no segment value contains `'.'` and that charts 50310, 50451 and 50551 keep 9 segments. The KFV text confirms this today, and other charts fall back to the KFV. Check with `select text from all_views@adg where view_name='GL_CODE_COMBINATIONS_KFV'`.

## 7. 128 wiring, and what cannot be 128-only

* **The scheduler job is global.** `XXME_INV_RECON_REFRESH_JOB` is the only component that reads EBS for Page 73. It writes the shared `XXME_INV_RECON_*` tables that Page 73 of **both 115 and 128** reads. There is no 128-only switch. To use V2, set its `job_action` to `XXME_INV_RECON_PKG_V2.RUN_SCHEDULED_REFRESH` with `06_inv_recon_job_switch_scheduler.sql` (not run; it includes a rollback). The snapshots are identical by design, but this still changes a live component of 115.
* App 128 Page 73 has 4 components that call the package. None of them reads EBS, so repointing them is optional and only keeps 128 consistent with V2. For example, a future Refresh button that calls `submit_reconciliation` would then queue V2. Replace `xxme_inv_recon_pkg.` with `xxme_inv_recon_pkg_v2.` in:
  * process **Initialize Inventory Reconciliation Context** (Before Header): `get_latest_run_id`, `get_active_run_id`
  * process **POLL_RUN_STATUS** (Ajax callback): `get_run_status_json`
  * region **Summary KPIs** (Dynamic Content): `render_status_and_kpis_html`
  * region **Selected Account Context** (Dynamic Content): `render_selected_account_html`
* Deploy order: compile `06_inv_recon_job_xxme_inv_recon_pkg_v2.sql`, which creates the V2 spec and body and affects nothing until it is called. Then, optionally, run one manual `xxme_inv_recon_pkg_v2.run_reconciliation(1003,'DEC-2026',:id)` on non-prod and compare `ORG_SNAP`, `ACCT_SNAP` and `GL_BRIDGE` against the latest V1 run. After that, switch the job with approval, and finally repoint the 128 components.

## 8. Files

* `06_inv_recon_job_xxme_inv_recon_pkg_v2.sql`: complete V2 spec and body (`set define off`, `show errors`). Not run.
* `06_inv_recon_job_bench.sql`: read-only bench. Run it as `@06_inv_recon_job_bench.sql <ledger> <MON-YYYY>`. It prints B1/C1/B2/C2 seconds, row counts, parity flags and hashes, and the section 2 SQL checksums.
* `06_inv_recon_job_switch_scheduler.sql`: global job switch with pre-image and rollback. **Not run; needs approval.**
* `06_inv_recon_job_FINDINGS.md`: this file.

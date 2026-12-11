# Wave 5 perf: inv_pending (Page 61 Inventory Pending Transactions, Page 62 Pending Transaction Details)

Target: the EBS-reading code behind apps 115 and 128, Pages 61 and 62, schema GL_ACCOUNTS on
APEXQ_AWS, EBS 12.2 over `@ADG`:

- `XXME_INV_PENDING_UI_PKG`: `summary_sql`, `details_sql`, `set_context`, `initialize_panes`,
  `export_accepted_summary_xlsx` and `capture_p62_snapshot`
- `XXME_INV_PENDING_PERIOD_PKG.get_summary`
- `XXME_INV_PENDING_DTL_V3_PKG.get_details`
- `XXINV128_PERIOD_PENDING_PKG.get_required_details`
- `XXME_INV_PENDING_REQ_DTL_PKG`: no page calls it any more, and `XXINV128_PERIOD_PENDING_PKG`
  replaced it on Page 62

Tested on 2026-12-05 between 18:13 and 19:25 (DB time) with SQLcl against `APEXQ_AWS`. I ran only
read-only statements: SELECTs and anonymous blocks that read. Nothing was compiled. The live
package source in the scratchpad matches `user_source` character for character.

## Verdict

- **Slow part: the Page 61 "Transaction Details" pane** (`details_sql`, then
  `XXME_INV_PENDING_DTL_V3_PKG.get_details`). Warm runs take 1.2 to 4 s per drill. The first
  click on an organization takes 5 to 30 s. One cold run took 26.9 s (Moses Lake receiving). This
  matches the 13 to 27 s AJAX (PLUGIN) calls with about 2,600 rows logged on 11-24.
- **Fix:** a new `XXME_INV_PENDING_DTL_V3_PKG_V2`, plus `XXME_INV_PENDING_UI_PKG_V2`, whose
  `details_sql` points at it. Both are for 128 only. Drills now take 0.4 to 1.25 s, including the
  first click on a new organization. The only extra cost is one hard parse per period and
  category set, 1.1 to 2.2 s. Per ledger, warm, the fix is 3.3 to 4 times faster. Rows and
  checksums matched in **195 of 195** back-to-back comparisons.
- **No change needed:**
  - The Page 61 summary (`get_summary`) takes 0.2 to 4.1 s in every resolution and period I tried.
  - The Page 62 capture takes 0.15 to 0.18 s for the ownership check and 0.17 to 1.2 s for
    `get_required_details`.

  `XXME_INV_PENDING_UI_PKG_V2` keeps calling the existing `get_summary` and
  `XXINV128_PERIOD_PENDING_PKG` unchanged.

## Baseline (NOV-2026; ledgers 1003 TEREX US, 5001 TEREX UK 120, 10001 TEREX CH)

Page 61 takes no ledger parameter. The summary returns every inventory organization that has
pending rows: 34 organizations in 7 ledgers for NOV-2026. The detail pane works on one
organization at a time. So "per ledger" below means drilling **every organization of that ledger
that has pending rows**, with the Total button under resolution ALL (`__TOTAL_ALL__`). That is the
largest detail query a user can trigger.

| Component | Ledger | Rows | 1st run (s) | Warm (s) |
|---|---|---|---|---|
| P61 details, Total/ALL, all orgs of ledger (16 orgs) | 1003 | 29,797 | 94.3 (2.1 to 10.1 per org) | 28.1 / 28.7 / 29.6 / 30.1 |
| same (4 orgs) | 5001 | 452 | 51.1 (4.0 to 30.2 per org) | 5.6 / 5.7 / 5.8 / 5.9 |
| same (7 orgs) | 10001 | 3,072 | 37.9 (4.0 to 6.9 per org) | 12.0 / 12.3 / 12.4 / 13.0 |
| P61 details, largest org: 031 Moses Lake (10923) | 1003 | 20,439 | 5.6 (Receiving alone, cold: 26.9) | 3.5 to 4.0 |
| P61 details, 331 Omagh (7562) | 5001 | 197 | 7.2 | 1.3 to 1.6 |
| P61 details, 735 Roosendaal CH (21417) | 10001 | 1,743 | 8.2 | 2.8 to 3.1 |
| P61 summary `get_summary`, REQUIRED (all ledgers) | all | 0 | 2.6 | 0.2 to 1.8 |
| P61 summary, RECOMMENDED | all | 34 | 2.9 / 4.0 | 0.25 to 3.3 |
| P61 summary, ALL | all | 34 | 4.1 | 0.6 to 3.8 |
| P62 ownership check (capture_p62_snapshot) | 1003 | 1 | 0.18 | 0.15 |
| P62 `get_required_details` DEC-2026, org 42521 | 1003 | 10 | 0.96 | 0.18 |
| P62 `get_required_details` DEC-2026, org 45204 | 5001 | 1 | n/a | 0.18 |
| P62 `get_required_details` NOV-2026, org 21417 | 10001 | 0 | n/a | 0.17 |

Notes on the table:

- "1st run" for the per-ledger detail rows is the first time each organization's SQL was parsed
  (the 18:42 to 18:56 runs).
- The four warm figures per ledger come from four later runs (BC and CB order, 18:5x to 19:2x).
- NOV-2026 has no REQUIRED pending rows any more (the period is closed), so the Required
  branches were also run on DEC-2026, which has 1 to 26 rows per organization.

Summary branch timings (statement text taken from `get_summary`, NOV-2026, first and second run,
in seconds):

| Branch | 1st / 2nd run (s) |
|---|---|
| MMTT | 0.62 / 0.14 |
| MMT | 0.23 / 0.18 |
| WCTI | 0.46 / 0.28 |
| WSM | 0.21 / 0.13 |
| LCM | 0.19 / 0.13 |
| Shipping | 0.87 / 0.33 |
| **RTI** | **2.23 / 0.78** |
| MTI | 0.47 / 0.19 |
| WMTI | 0.33 / 0.14 |
| EAM | 0.19 / 0.13 |

RTI dominates the summary. There are 139,056 RTI rows, and no index leads with
`to_organization_id`, so RTI is always a full scan. That cost is the same in every version.

Which source dominates the details pane, per ledger:

- **1003:** Moses Lake RTI (20,273 rows), Huron WMTI (3,086) and Southaven MTI (1,561).
- **5001:** all of it is RTI (197 / 138 / 114 rows). The time is mostly fixed overhead per
  statement, not rows.
- **10001:** 735 Roosendaal CH RTI (1,347) and MTI (396), and 733 North Bend MTI (1,119).

## Root causes (`XXME_INV_PENDING_DTL_V3_PKG.pkb`, line numbers in the saved live source)

1. **The `WITH ... MATERIALIZE` CTEs turn every statement into a local, distributed join** (lines
   80 to 123). Both `cal` (`/*+ MATERIALIZE DRIVING_SITE(cp) */`, with `(:p_period_name IS NULL
   AND ...) OR cp.period_name = :p_period_name`) and `uncosted_mmt` (`MATERIALIZE`,
   `ROWNUM >= 1`) are materialised as temp tables **on the APEX database**. Each category
   statement then joins local temp tables to `@ADG` tables, so it runs on the APEX side:
   - remote rows are pulled across the link;
   - the scalar subqueries (`mtl_transaction_types`, `mtl_system_items_b`,
     `fnd_lookup_values_vl`; lines 193 to 209, 258 to 274, 322 to 339, 822 to 838 and others)
     become one remote call per distinct value.

   For Southaven MTI (1,561 rows) this takes 2.5 to 3.4 s, against 0.17 to 0.28 s fully remote.
   For Huron WMTI (3,086 rows) it takes 1.6 to 2.3 s, against 0.15 s.
2. **The organization is a literal, so every new organization is a hard parse** (line 980:
   `REPLACE(l_sql, '__ORG_ID__', ...)`). Each organization × category is new SQL text, so the
   first click on an organization hard parses up to 10 distributed statements. Each of them also
   carries the temp-table transformation. Measured first clicks were 4.9 to 30.2 s; the same
   drills warm took 1.2 to 3.6 s.
3. **The Total buttons run one statement per category, one after another** (lines 150 to 1002).
   `__TOTAL_ALL__` makes 10 round trips and `__TOTAL_REQUIRED__` makes 6, each with its own
   `cal` materialisation. An unknown period or organization still runs all of them: 1.5 to 2.1 s
   for 0 rows.
4. **Found while building the fix:** `org_organization_definitions` (a multi-table view) is joined
   in every branch. With the organization as a bind, that view made the RTI branch for Moses Lake
   take 4.6 to 9 s. Without the view, it took 0.6 to 1.0 s. See fix 3.

## Fixes (new objects, 128 only)

`04_inv_pending_xxme_inv_pending_dtl_v3_pkg_v2.sql` creates `XXME_INV_PENDING_DTL_V3_PKG_V2`.
It has the same `get_details` signature, returns the same `XXME_INV_PENDING_DTL_ROW_NT` /
`_OT` types and keeps `NO_DATA_NEEDED` handling.

1. **The GL period is resolved once in PL/SQL.** It is a plain equality on `gl_periods`, with the
   same filters and the same raw comparison as the old `cal`. The dates are inlined as
   `TO_DATE('YYYY-MM-DD','YYYY-MM-DD')` literals. There are no `WITH` clauses and no
   `MATERIALIZE`. `uncosted_mmt` is inlined as `mmt.costed_flag IN ('N','E')`, with the
   existing `INDEX(mmt MTL_MATERIAL_TRANSACTIONS_N10)` hint that both the old CTE and
   XXINV128 already use. Every object is `apps.<obj>@ADG`, so the whole statement, scalar
   subqueries included, runs on ADG.
2. **The organization is a bind** (`:b_org`, native `OPEN ... FOR ... USING`, one argument per
   occurrence). It is a plain equality with no OR, so pushdown still works and one cursor is
   shared by all organizations.
   - I tried `DBMS_SQL` bind-by-name first. It re-parsed the distributed statement on every call,
     adding about 150 ms per category, so I dropped it.
3. **The organization name is read once** with
   `select organization_name from org_organization_definitions@ADG where organization_id = :b_org`.
   - Each branch still joins `org_acct_periods`, so the period columns, the period date window and
     the multi-period behaviour stay the same.
   - No row returned means no output rows, as the old inner join did.
   - On 2026-12-05 there were no duplicate organization ids in `ood` and at most one overlapping
     `oap` row per organization, for both NOV and DEC.
4. **Each drill is one statement:** a `UNION ALL` over the categories, ordered by
   `display_seq, period_name, transaction_date`. That is the same order the old per-category
   loop produced.
5. **Each branch keeps the old filters:** status filters, `costed_flag`, destination type, the
   LCM and EAM flags on `mtl_parameters`, and the three shipping sub-branches with their
   `LEADING`/`USE_NL` hints and `DISTINCT`.

`04_inv_pending_xxme_inv_pending_ui_pkg_v2.sql` creates `XXME_INV_PENDING_UI_PKG_V2`. It is the
live UI package byte for byte, with two changes: the package name, and `details_sql` now
returning `table(xxme_inv_pending_dtl_v3_pkg_v2.get_details(...))`. All validation is unchanged:
run-id format, approved source ADG, period regex, resolution and category lists, the Page 62
org/ledger ownership check, and the 1003/5001/10001 scope.

## Before / after (same session, back to back; B = baseline, C = candidate)

| Case | Baseline (s) | Candidate (s) |
|---|---|---|
| Ledger 1003, NOV, 16 drills, warm (4 runs) | 28.1 to 30.1 | 7.3 to 8.0 |
| Ledger 5001, NOV, 4 drills, warm (4 runs) | 5.6 to 5.9 | 1.7 to 1.8 |
| Ledger 10001, NOV, 7 drills, warm (4 runs) | 12.0 to 13.0 | 3.0 to 3.2 |
| Ledger 1003, OCT (new period, 14 drills) | 31.5 | 6.9 |
| Ledger 5001, OCT (4 drills) | 10.4 | 1.7 |
| Ledger 10001, OCT (5 drills) | 10.1 | 3.3 (includes the one hard parse, 1.48 s) |
| Moses Lake 10923, Total/ALL, 20,439 rows | 3.5 to 4.0 | 1.0 to 1.25 |
| Moses Lake 10923, Pending Receiving, 20,273 rows | 1.6 to 2.3 (26.9 cold) | 0.59 to 0.88 |
| Huron 37224, Pending Shop Floor Move, 3,086 rows | 1.6 to 2.3 | 0.15 to 0.16 |
| Southaven 17370, Pending Material, 1,561 rows | 1.7 to 3.4 | 0.17 to 0.28 |
| Small org, Total/ALL, 1 to 50 rows | 1.2 to 1.5 | 0.38 to 0.45 |
| DEC-2026 Total/REQUIRED (42521, 42399, 45204) | 0.5 to 1.24 | 0.34 to 0.37 warm (0.7 to 1.4 on the first parse of the DEC text) |
| Unknown period / unknown org | 1.5 to 2.1 | 0.01 to 0.03 |
| Bench spot set (16 cases) | 22.0 / 22.9 | 4.9 / 4.9 |

The parse costs fall in different places. The baseline binds the period and inlines the
organization, so its hard parse cost comes with each **new organization**: up to 10 statements,
4.9 to 30.2 s on first clicks. The OCT runs reused cursors that NOV had already parsed, except for
42399 (4.4 s) and 27181 (6.3 s). The candidate binds the organization and inlines the period, so
it hard parses once per **period and category set**: 1.1 to 2.2 s, at most 13 texts per period.
After that, every organization and every user reuses the cursor.

Earlier warm baseline runs in the 18:4x and 18:5x sessions were slower than the ones above:
10001 14.4 s, 5001 8.0 s, 1003 33.0 s.

## Parity

For each case the bench compares three things: the row count; `SUM(ORA_HASH())` over all 12
output columns, dates formatted to the second; and an order checksum,
`SUM(ORA_HASH(type|period|date) * ROWNUM)`. Ties on `transaction_date` have no defined order in
either version.

- **195 of 195 comparisons matched** on all three: the final candidate across 13 runs (NOV and OCT
  ledger loops in both orders, the spot sets, and the bench file run twice).
- Per-ledger reference checksums, NOV-2026, Total/ALL:

  | Ledger | Orgs | Rows | Checksum |
  |---|---|---|---|
  | 1003 | 16 | 29,797 | 63860175650720 |
  | 5001 | 4 | 452 | 964332749515 |
  | 10001 | 7 | 3,072 | 6742718915638 |

- Branches checked against real rows: RTI, MTI, WMTI, shipping (DEC-2026: 42521 had 10 rows and
  45204 had 1), and the DEC Required set for 42399. The 42399 row count changed between runs
  (2, 26, 6, 10) while the cost manager was running. Every paired comparison still matched.
- **Branches with 0 rows in every test:** MMTT (Unprocessed Material), WCTI, WSM, LCM, EAM. No
  data exists for them today (MMTT, WCTI and WSM interfaces are empty, and there are no released
  EAM jobs). For these, parity is only 0 = 0 plus a code review: the filters are the old ones,
  with only `ood` removed and the dates inlined.
- Empty paths matched: an unknown organization (999999999) and an unknown period (NOV-2099).

## Reproducing the reported outliers

| Evidence | Finding |
|---|---|
| 115/128 P61 AJAX PLUGIN, 12.8 to 26.8 s, about 2,600 rows (11-24) | **Reproduced** as the details pane: first click on an organization 5 to 30 s, warm 1.2 to 4 s, cold Moses Lake receiving 26.9 s. Explained by root causes 1 to 3. |
| PLUGIN calls returning 45 rows, 17 and 27 s (11-24 18:50 and 20:10) | **Not reproduced.** They are probably the summary or a 45-row detail drill. The summary takes 0.2 to 4.1 s for REQUIRED, RECOMMENDED and ALL, for NOV, DEC and OCT, first or warm. The 11-24 data volume (NOV still open, Required categories populated) cannot be replayed. |
| 128 P61 rendering 167 s and 228 s, WAVE2_VERIFY (11-20 06:47) | **Not reproduced.** Two renderings ran at the same moment, before the UI, DTL_V3 and PERIOD bodies were recompiled at 11-20 17:16 to 17:17, so they ran different code. |
| Scheduler overlap | **No overlap.** `all_scheduler_job_run_details` covers 11-05 to 12-05. Nothing ran at 11-20 06:30 to 06:50 or at 11-24 17:40 to 20:15: XXIC_MARKUP runs at xx:20, the XXINV128_ORG_PERIOD_DAILY MV at 03:00 (6.5 min at most), and XXME_INV_RECON_REFRESH_JOB at 04:00 and 12:00 (only since 11-24). |
| 115 P61 average 7.5 s, p90 21.5 s | Consistent with a mix of warm and first-click detail drills. |

## Not tested

- **Compiling the two `_V2` packages.** DDL was not allowed. Instead, the bench's anonymous block
  runs exactly the code between `BEGIN SHARED` and `END SHARED`, and the `get_details` body with
  `PIPE ROW` replaced by a collection append, so that code did compile and run. Not executed:
  - the pipelined wrapper;
  - `XXME_INV_PENDING_UI_PKG_V2` (a copy of the live package with the name and one string
    changed).
- **APEX end to end.** I did not run IR region refreshes, `set_context`, `apex_collection` calls,
  the XLSX export (10.5 s logged on 11-20; its `get_summary` part takes 0.6 to 4 s) or
  `capture_p62_snapshot` (it writes a collection).
- **Concurrent users and ORDS pool sessions.** The cost of the first call in a new pooled session
  was measured only from fresh SQLcl sessions: candidate 0.41 s, baseline 1.24 s for the same
  drill.
- **Required branches with volume.** The MMTT, WCTI, WSM, LCM and EAM branches had no data.
- **Ledgers outside 1003/5001/10001**, which the summary also shows: 1001, 17001, 19002, 29147.

## 128 wiring

Compile in this order on APEXQ_AWS as GL_ACCOUNTS. No grants are needed: same schema, definer
rights, existing types.

1. `04_inv_pending_xxme_inv_pending_dtl_v3_pkg_v2.sql`
2. `04_inv_pending_xxme_inv_pending_ui_pkg_v2.sql`

Then, in **app 128 only**:

| Page | Component | New source |
|---|---|---|
| 61 | Region "Transaction Details" (static id `pending-details`), **required** | `return xxme_inv_pending_ui_pkg_v2.details_sql;` |
| 61 | Region "Pending Transactions by Inventory Organization" | `return xxme_inv_pending_ui_pkg_v2.summary_sql;` |
| 61 | Process "P61_SET_CONTEXT" (Ajax callback) | `xxme_inv_pending_ui_pkg_v2.set_context;` |
| 61 | Process "Initialize AJAX Panes" | `xxme_inv_pending_ui_pkg_v2.initialize_panes;` |
| 61 | Process "Export Accepted Summary to XLSX" | `xxme_inv_pending_ui_pkg_v2.export_accepted_summary_xlsx;` |
| 62 | Process "Capture Pending Transaction Snapshot" | `xxme_inv_pending_ui_pkg_v2.capture_p62_snapshot;` |

Only the first row changes behaviour. The other five run code identical to today's; repoint them
so that 128 uses one package consistently.

- **Rollback:** point the components back at `xxme_inv_pending_ui_pkg`.
- **No shared component changes.** No job, MV, LOV, type or EBS object is touched. App 115 keeps
  `XXME_INV_PENDING_UI_PKG` and `XXME_INV_PENDING_DTL_V3_PKG`.
- **Shared objects both apps use, unchanged:** `XXME_INV_PENDING_PERIOD_PKG`,
  `XXINV128_PERIOD_PENDING_PKG` and `XXME_DB_SOURCE_PKG`. The scheduler jobs
  (XXINV128_ORG_PERIOD_DAILY, XXME_INV_RECON_REFRESH_JOB) are not involved.

## Files

| File | Purpose |
|---|---|
| `04_inv_pending_xxme_inv_pending_dtl_v3_pkg_v2.sql` | New details package (spec and body, `set define off`, `show errors`). |
| `04_inv_pending_xxme_inv_pending_ui_pkg_v2.sql` | New UI package for 128. |
| `04_inv_pending_bench.sql` | Read-only bench: B1 summary reference, B2 P62 reference, B3 baseline vs candidate per ledger plus spot cases, with parity. Run it with `ORDER=BC`, then `ORDER=CB`. |

## Lessons for other `@ADG` packages

- `WITH x AS (SELECT /*+ MATERIALIZE */ ... FROM t@ADG)` materialises on the **local** database
  (no ORA-16000), but it forces the whole statement to run locally. Every remote scalar
  subquery then becomes a round trip per value.
- `DBMS_SQL` bind-by-name over a DB link re-parses on every call. Use native dynamic SQL with
  positional `USING`.
- Do not join `org_organization_definitions@ADG` inside a large remote query that has a bind on
  the organization. Read the name once instead.

# Wave 5 perf: fa_close (Page 71 Fixed Assets Month-End Close)

Target: region "Fixed Assets Close Status" on Page 71 of apps 115 and 128. The region runs
`select q.*, apex_page.get_url(...) bridge_url from table(xxme_fa_close_pkg.get_close_status(:P71_PERIOD_NAME,:P71_LEDGER_IDS,:P71_BOOK_CLASS)) q`
after the Before Header process `xxme_fa_close_pkg.normalize_p71_filters`. Schema GL_ACCOUNTS, EBS over `@ADG`.

I tested on 2026-12-05 between 18:40 and 19:15 GMT with SQLcl against `APEXQ_AWS`. I ran only
read-only statements. The APEX DB and the EBS standby clocks both show GMT (checked
`sysdate` against `sysdate@ADG`), so the timestamps below can be compared directly.

The live `get_close_status` is the saved `scratchpad/src/XXME_FA_CLOSE_PKG.pkb` (1366 non-blank lines
in `all_source`, the same as the file). Line numbers below refer to that file.

## Verdict: no change needed

`get_close_status` is fast in every case I tried. Warm calls take 0.7 to 1.2 s per ledger and
for all three ledgers together. The first call in a new session, which also opens the `@ADG`
link, takes 0.9 to 3.8 s. Four concurrent sessions take 1.4 to 2.0 s on the first call and about
1.1 s warm. I could not reproduce the slow loads in the evidence. Each one has an explanation
outside the SQL (see "Outliers"). I did not write a `_V2` package, and app 128 needs no rewiring.
`05_fa_close_bench.sql` is a read-only harness with the evidence queries, the baseline and the
parity checksums. Re-run it the next time Page 71 feels slow.

## Scope check

- Page 71 calls only `normalize_p71_filters` and `get_close_status` (`_app115_page_sources.txt` lines 379-386).
- `normalize_p71_filters` only reads and writes APEX session state. It does not touch EBS.
- `validate_p72_context`, `render_bridge`, `get_asset_details` and `get_gl_lines` serve Page 72
  (the modal "Fixed Assets Accounting Bridge"). That page is outside this target, and I did not time these functions.
- `P71_BOOK_CLASS` is a select list with CORPORATE and TAX. `P71_PERIOD_NAME` is the shared LOV
  `TMS_CLOSE_PERIODS` (1 future month, the current month and 4 prior months). `P71_LEDGER_IDS` defaults to `1003:5001:10001`.

## Baseline (NOV-2026, CORPORATE, the region call)

`select count(*), sums, sum(ora_hash(44 columns)) h1, sum(ora_hash(gl_batch_names)) h2 from table(get_close_status(...))`.
Times are in seconds. Session 1 ran at about 18:50 and the bench run at about 19:10.

| Ledgers | Rows | Session 1 (first / warm) | Bench run (first / warm) | fa_deprn_amount | gl_line_count | h1 | h2 |
|---|---|---|---|---|---|---|---|
| 1003 | 3 | 2.95 / 0.90 | 2.16 / 0.96 | 1667398.14 | 238 | 4865261767 | 9753069406 |
| 5001 | 1 | 1.29 / 0.95 | 1.13 / 1.07 | 519570.93 | 166 | 3096126872 | 560858423 |
| 10001 | 1 | 0.86 / 0.78 | 0.94 / 0.89 | 180095.61 | 6 | 1500485039 | 1569631338 |
| 1003:5001:10001 (page default) | 5 | 1.00 / 0.94 | 1.09 / 1.20 | 2367064.68 | 410 | 9461873678 | 11883559167 |

In both runs the first 1003 call is the first statement of its session, so it includes opening the link.
All five books are Closed and COMPLETE / MATCHED. FA, SLA and posted GL expense are equal for each book.
Data volume is small: 2,713 depreciation entities and SLA expense lines in total, and 410 GL lines.

### Piece level (bench section C, exact package SQL and binds, warm second pass)

| Piece (pkb lines) | 1003 | 5001 | 10001 | all 3 |
|---|---|---|---|---|
| F1 book controls + deprn periods + `fa_deprn_summary` (258-318) | 0.09 | 0.08 | 0.08 | 0.11 |
| F2 combined XLA scan, `FULL(te)` (390-468) | 0.56 | 0.54 | 0.54 | 0.56 |
| Shared-group loop, one probe per GL group (520-548) | 0.04 | 0.04 | 0.02 | 0.07 |
| F3 GL depreciation headers + batches (549-565) | 0.05 | 0.04 | 0.04 | 0.06 |
| F4 GL line mapping via `gl_import_references` (613-712) | 0.16 | 0.15 | 0.11 | 0.21 |
| Whole function, same session | 0.85 | 0.81 | 0.79 | 0.84 |

The first pass of a new session shows F2 at 1.35 to 1.57 s. That includes the remote parse and the link warm-up.

### Other parameter combinations (all 3 ledgers unless noted, warm unless noted)

| Period / class | Rows | Seconds |
|---|---|---|
| DEC-2026 (current, open, no depreciation yet) | 5 | 0.68 to 1.02 |
| OCT-2026 | 5 | 1.03 to 1.36 |
| SEP-2026 | 5 | 1.02 to 1.14 |
| AUG-2026, per ledger | 3 / 1 / 1 | 0.75 to 0.97 (first 1003 call 2.27) |
| JUL-2026, JAN-2026, per ledger | 3 / 1 / 1 | 0.70 to 1.03 |
| JAN-2027 (future) | 5 | 0.33 |
| null period (defaults to NOV-2026) | 5 | 0.97 to 1.03, checksum equal to NOV-2026 |
| TAX, NOV-2026 and DEC-2026 | 3 | 0.31 to 0.34 (per ledger 0.18 to 0.31) |
| null ledgers, null class, NOV-2026 | 8 | 0.98 to 1.02 |
| 4 concurrent sessions, NOV-2026, all 3 | 5 each | 1.44 to 2.00 first, 1.05 to 1.12 warm |

## Outliers in the evidence

Page 71 has 14 views on 115 (avg 7.16 s, p90 10.46 s, max 42.72 s) and 2 on 128, from 11-20 to 11-25.
These are the views over 3 s:

| When (GMT) | App | Seconds | What else was happening |
|---|---|---|---|
| 11-20 15:07:28 to 15:08:37 (5 views) | 115 | 7.3 to 10.8 | These ran **before** the current body was compiled (`last_ddl_time` 11-20 17:16). The SQL was the same: wave 2 and wave 3 differ only in the null-period default. The same APEX session was slow on every page then: Page 1 at 51 s and 35.7 s, Page 60 at 78 s, P32 load snapshot at 42.6 s, Page 72 at 10.7 s. The wave 2 code comments, written that day, record F2 at about 7.9 s and F4 at about 3.1 s. Today the same statements take 0.56 s and 0.21 s. The standby was slow, not the SQL. |
| 11-20 18:46:17 | 115 | 4.15 | A single view. |
| 11-24 12:35:26 | 115 | 5.73 | 261 EBS requests were running, including Create Accounting and Submit Accounting. No APEX scheduler job was running. NOV-2026 was still open. |
| 11-24 18:58:44 | 128 | 3.87 | A single view. |
| 11-25 02:12:05 | 115 | 42.72 | This was the first page after login, at the start of the EBS nightly maintenance window. 196 requests were running, 21 of them Gather Table or Gather Schema Statistics. **GL_JE_HEADERS** stats finished at 02:03:38. **GL_JE_LINES** (100 %, degree 4) ran from 02:01:42 to 02:24:02, and the GL schema gather ran from 02:02:11 to 09:12. Every Page 71 statement except F1 reads GL_JE_HEADERS, GL_JE_LINES or GL_IMPORT_REFERENCES, so their cursors were invalidated and re-parsed against stats that were still changing. The APEX DB scheduler had nothing running: the only job, XXIC_MARKUP, finished at 01:21. |

`XXME_INV_RECON_REFRESH_JOB` runs at 04:00 and 12:00 America/New_York (09:00 and 17:00 GMT in winter)
and `XXINV128_ORG_PERIOD_DAILY` at 03:00 New York. Neither overlaps any Page 71 outlier.

## Root causes

No SQL or package defect reproduces the reported slowness. The slow views were caused by the environment:
a standby that was slow for the whole APEX session on 11-20, and the EBS nightly statistics window on 11-25.

Watch item, not a defect: **F2 (pkb 390-468)** takes 60 to 70 % of the warm time. It forces
`FULL(te)` on the FA list partition `OFA` of `XLA_TRANSACTION_ENTITIES` (2.23M rows, 41,041 blocks,
about 321 MB) to find about 2.7K depreciation entities. Warm this costs about 0.5 s. With a cold standby buffer cache
it is the piece most likely to grow, which fits the 7.9 s recorded on 11-20. I found no exact-parity alternative
that uses existing indexes:
- `XLA_TRANSACTION_ENTITIES_N1` (`LEDGER_ID, ENTITY_CODE, NVL(SOURCE_ID_INT_1,-99), NVL(SOURCE_ID_INT_2,-99), ..., NVL(SOURCE_ID_CHAR_1,' ')`,
  local, 193 MB in OFA) can only range-scan the whole (ledger, DEPRECIATION) slice, because asset_id comes before period_counter.
- Driving from `fa_deprn_summary` assets with N1 full-key probes would miss entities that have no summary row.
  That changes `orphan_asset_lines`, a reconciliation check the page shows.
- Driving from `xla_ae_headers` would miss unaccounted events, which changes `UNACCOUNTED EVENTS`.

A probe I wrote (`LEADING(bc dp te) FULL(te)` without the rest of F2's hints) took 6 to 17 s. The optimizer
re-ran the partition scan for each outer row. Leave the F2 hint set as it is: it gives a single scan today.

## Fixes

None. I wrote no package script.

## Parity

No candidate exists, so there is nothing to compare. The checksums in the baseline table, and in bench
sections B and D, are the reference for any future candidate. In bench section B every checksum was identical
between the first and second run.

## Not tested

- Cold buffer cache on the ADG standby. I cannot flush it on a read-only standby. The first-in-session runs
  (2.2 to 3.8 s) are the coldest I could produce.
- Running inside the EBS nightly Gather Statistics window (about 02:00 GMT). The 11-25 outlier is explained by the
  request overlap only. I did not reproduce it.
- Remote execution plans. `V$SQL@ADG` is not accessible, so I diagnosed by timing each piece.
- A full page render in the browser for 115 or 128. I timed only the SQL. The region adds one
  `apex_page.get_url` per row, and there are 5 rows.
- Page 72 functions (`render_bridge`, `get_asset_details`, `get_gl_lines`).

## 128 wiring

None. Page 71 in 128 keeps calling `xxme_fa_close_pkg.get_close_status` and
`xxme_fa_close_pkg.normalize_p71_filters`. The page sources are byte-identical to 115. No shared component changes.

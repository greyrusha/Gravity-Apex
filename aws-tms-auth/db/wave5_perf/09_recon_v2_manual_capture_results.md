# Wave 5: Inventory Recon Job V2 — Steps 1 & 2 Compile and Manual Capture Results

**Executed:** 2026-12-06 11:20–11:52 ET (`16:20–16:52 UTC`)  
**Environment:** `APEXQ_AWS` (`GL_ACCOUNTS`, Oracle AI Database 26ai `23.26.1.0.0`) → EBS 12.2 over `@ADG`  
**Scope:** Approved Steps 1 and 2 only (`08_HANDOFF_recon_v2_steps_1_2.md`). Step 3 (scheduler switch) was **not** executed.

> **Deviation from handoff timing note:** Per explicit user direction at 11:44 ET, Step 2 ran immediately instead of waiting until 12:31 ET. All 9 captures completed by **11:52:50 ET** (~7 min before the `12:00:00 ET` scheduled job, zero job overlap). NOV-2026 V2 runs were compared against today's `04:00 ET` V1 runs (`241`, `243`, `245`), which do not drift (closed `BOLINF`/`HYBRID` periods).

---

## 1. Step 1 — Compile & Verification (`XXME_INV_RECON_PKG_V2`)

Compiled `06_inv_recon_job_xxme_inv_recon_pkg_v2_verified.sql` in `GL_ACCOUNTS@APEXQ_AWS` (`SET DEFINE OFF`, `AUTOCOMMIT OFF`):

| Object | Type | Status | Last DDL (UTC) | `USER_ERRORS` |
|---|---|---|---|---:|
| `XXME_INV_RECON_PKG` (V1) | PACKAGE | `VALID` | `2026-11-24 15:24:12` | Untouched |
| `XXME_INV_RECON_PKG` (V1) | PACKAGE BODY | `VALID` | `2026-11-24 17:02:11` | Untouched |
| `XXME_INV_RECON_PKG_V2` | PACKAGE | `VALID` | `2026-12-06 16:20:48` | `0` |
| `XXME_INV_RECON_PKG_V2` | PACKAGE BODY | `VALID` | `2026-12-06 16:20:50` | `0` |

- **Scheduler job verified unchanged** (both post-Step-1 and post-Step-2): `XXME_INV_RECON_REFRESH_JOB` remains `SCHEDULED`, action = `XXME_INV_RECON_PKG.RUN_SCHEDULED_REFRESH`, next run = `2026-12-06 12:00:00 AMERICA/NEW_YORK`.
- **Apps 115 & 128:** Neither application was modified.

---

## 2. Step 2 — Manual Captures & Parity Comparison (All 6 Scopes)

All 9 manual captures ended `COMPLETED` with zero errors. Every pair was verified with `08_compare_recon_runs.sql` (surrogate keys excluded, amounts rounded to 2 dp):

| Scope (Ledger / Period) | Mode | V1 `run_id` | V2 `run_id` | V1 Elapsed (s) | V2 Elapsed (s) | Speedup (V1 ÷ V2) | Row Counts (`ORG_STATUS / ORG_SNAP / ACCT_SNAP / GL_BRIDGE`) | Diffs (`only_in_old / only_in_new`, all 4 tables) | Notes |
|---|---|---:|---:|---:|---:|---:|---|---|---|
| **5001 / NOV-2026** | `BOLINF` | `241` *(04:00 job)* | `246` | 15.39 | 39.80 | 0.39× *(not like-for-like)* | `8 / 140 / 70 / 75` | `0/0 · 0/0 · 0/0 · 0/0` | Exact match; `246` was the first cold session run (ADG cache cold on WIP/pending/GL bridge) |
| **10001 / NOV-2026** | `HYBRID` | `243` *(04:00 job)* | `247` | 20.16 | 27.38 | 0.74× *(not like-for-like)* | `19 / 131 / 59 / 47` | `0/0 · 0/0 · 0/0 · 0/0` | Exact match; compared against 04:00 job run |
| **1003 / NOV-2026** | `BOLINF` | `245` *(04:00 job)* | `248` | 23.72 | 16.38 | **1.45×** | `32 / 645 / 144 / 141` | `0/0 · 0/0 · 0/0 · 0/0` | Exact match |
| **5001 / DEC-2026** | `LIVE_EBS` | `249` *(manual)* | `250` | 19.88 | **8.67** | **2.29×** (-56%) | `8 / 148 / 70 / 66` | `0/0 · 0/0 · 0/0 · 0/0` | Back-to-back; exact match, 0 live drift |
| **10001 / DEC-2026** | `LIVE_EBS` | `251` *(manual)* | `252` | 17.04 | **7.95** | **2.14×** (-53%) | `18 / 134 / 54 / 29` | `0/0 · 0/0 · 0/0 · 0/0` | Back-to-back; exact match, 0 live drift |
| **1003 / DEC-2026** | `LIVE_EBS` | `253` *(manual)* | `254` | 116.09 | **20.90** | **5.55×** (-82%) | `32 / 660 / 142 / 118` | `0/0 · 0/0 · 0/0 · 0/0` | Back-to-back; exact match, 0 live drift (-95.2 s) |

### Back-to-Back DEC-2026 Summary (Like-for-Like)
- **Combined 3-ledger DEC elapsed:** `153.01 s` (V1: `249 + 251 + 253`) → **`37.52 s`** (V2: `250 + 252 + 254`) — **4.08× faster (-75.5%)**.
- **DEC live drift:** **Zero** (`0` differing orgs in `ORG_STATUS`, `0/0` across all four tables on all three ledgers; no V1-vs-V1 control run was needed).
- **Verified `ACCT_SNAP` totals (identical V1 = V2 to 2 dp on every scope):**
  - `5001 NOV` (`241`/`246`): `70` accts · OH `106,730,159.46` · WIP `1,767,777.69` · Intransit `955,856.10` · GL End `110,302,303.50` · Var `-848,510.25`
  - `10001 NOV` (`243`/`247`): `59` accts · OH `47,696,227.65` · WIP `78,751.92` · Intransit `3,857,293.33` · GL End `51,439,915.07` · Var `192,357.83`
  - `1003 NOV` (`245`/`248`): `144` accts · OH `505,644,475.65` · WIP `1,706,855.22` · Intransit `21,844,450.00` · GL End `526,606,715.63` · Var `2,589,065.24`
  - `5001 DEC` (`249`/`250`): `70` accts · OH `109,672,149.20` · WIP `1,817,676.98` · Intransit `673,908.07` · GL End `112,982,243.16` · Var `-818,508.91`
  - `10001 DEC` (`251`/`252`): `54` accts · OH `47,929,327.89` · WIP `79,766.85` · Intransit `3,342,806.26` · GL End `51,507,747.66` · Var `-155,846.66`
  - `1003 DEC` (`253`/`254`): `142` accts · OH `513,137,610.28` · WIP `1,089,701.12` · Intransit `21,875,648.25` · GL End `533,454,812.88` · Var `2,648,146.77`

> **Timing caveat:** Manual captures run warm and outside the 04:00 / 12:00 ET scheduled job load (and the NOV V2 runs were compared against 04:00 ET job V1 runs rather than back-to-back V1, which is why the first cold session run `246` took longer than 04:00's `241`). The back-to-back DEC comparisons measure V2 against V1 under identical conditions (`153.01 s → 37.52 s`). Whether the scheduled job itself gets faster under 04:00 / 12:00 ET load is only proven after Step 3 from `user_scheduler_job_run_details` (reading full logs via `BINARY_OUTPUT`).

---

## 3. V2 Per-Stage `DBMS_OUTPUT` Log for `1003 DEC-2026` (`run=254`)

Verbatim `dbms_output` captured from `xxme_inv_recon_pkg_v2.run_reconciliation(1003, 'DEC-2026', :rid)`:

```text
2026-12-06 16:51:54.66 run=254 stage=Initializing orgs & period metadata
2026-12-06 16:51:54.96 run=254 stage=Extracting On-hand valuation
2026-12-06 16:52:06.65 run=254 stage=Extracting WIP balances
2026-12-06 16:52:13.05 run=254 stage=Extracting Intransit valuation
2026-12-06 16:52:13.75 run=254 stage=Checking TMS Period Close & pending transactions
2026-12-06 16:52:14.48 run=254 stage=Extracting GL balances & SLA/JE bridge
2026-12-06 16:52:15.56 run=254 stage=Finalizing reconciliation snapshot
2026-12-06 16:52:15.57 run=254 COMPLETED ledger=1003 period=DEC-2026 mode=LIVE_EBS elapsed_s=20.91 snap_lines=660 ccids=315
```

**Stage duration breakdown (`run=254`, total `20.91 s`):**
- Initializing orgs & period metadata: `0.30 s`
- Extracting On-hand valuation: `11.69 s` *(MOQD pre-aggregated before CST_ITEM_COSTS unpivot + BULK COLLECT)*
- Extracting WIP balances: `6.40 s`
- Extracting Intransit valuation: `0.70 s`
- Checking TMS Period Close & pending transactions: `0.73 s`
- Extracting GL balances & SLA/JE bridge: `1.08 s`
- Finalizing reconciliation snapshot: `0.01 s`

---

## 4. Old Runs Pruned by `prune_old_runs`

Each `run_reconciliation` call automatically invokes `prune_old_runs`, keeping the **5 newest `COMPLETED` runs** per `(ledger_id, period_name)` and cascading deletes to child snapshot tables. Total rows in `xxme_inv_recon_run` remained `45` (`OCT-2026` untouched).

Exact **9 runs pruned** during Step 2:

| Scope | New Runs Added | Pruned `run_id`(s) | Pruned Capture Time (UTC) |
|---|---|---|---|
| `5001 / NOV-2026` | `246` | `213` | `2026-12-04 09:00:47` |
| `10001 / NOV-2026` | `247` | `215` | `2026-12-04 09:02:54` |
| `1003 / NOV-2026` | `248` | `217` | `2026-12-04 09:07:57` |
| `5001 / DEC-2026` | `249`, `250` | `212`, `218` | `2026-12-04 09:00:05`, `2026-12-04 17:00:01` |
| `10001 / DEC-2026` | `251`, `252` | `214`, `220` | `2026-12-04 09:01:40`, `2026-12-04 17:03:19` |
| `1003 / DEC-2026` | `253`, `254` | `216`, `222` | `2026-12-04 09:03:59`, `2026-12-04 17:06:49` |

---

## 5. Recommendation for Step 3 (Scheduler Job Switch): **GO** (Pending User Approval)

**Verdict: GO** for running `06_inv_recon_job_switch_scheduler.sql` once approved.

**Reasons:**
1. **Clean compilation & isolation:** `XXME_INV_RECON_PKG_V2` compiled with 0 errors and ran cleanly as a stored package in `GL_ACCOUNTS`. V1 (`XXME_INV_RECON_PKG`) remains intact as instant rollback.
2. **Exact 100% parity across all 6 scopes:** `0/0` differences across `ORG_STATUS`, `ORG_SNAP`, `ACCT_SNAP`, and `GL_BRIDGE` on all 3 NOV scopes (`BOLINF`/`HYBRID`) and all 3 live DEC scopes (`LIVE_EBS`), with identical penny-level totals.
3. **Substantial live-SQL speedup:** Back-to-back DEC runs improved `4.08×` overall (`153.01 s → 37.52 s`), with the bottleneck `1003 DEC-2026` dropping **`5.55×`** (`116.09 s → 20.90 s`).
4. **Full observability & low-risk rollback:** V2 emits complete per-stage `dbms_output` timings (readable from `BINARY_OUTPUT` on `user_scheduler_job_run_details`), and `06_inv_recon_job_switch_scheduler.sql` captures a pre-image and includes a 1-statement rollback back to `XXME_INV_RECON_PKG.RUN_SCHEDULED_REFRESH`.

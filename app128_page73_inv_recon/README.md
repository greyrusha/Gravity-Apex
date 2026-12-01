# App 128 Page 73 — Inventory Reconciliation (Clean-Slate Rebuild)

Target environment: **`APEXQ_AWS`** (`GL_ACCOUNTS` schema, Oracle AI Database `23.26.1.0.0`, Oracle APEX `26.2.0`, Application `128`, EBS 12.2 DB link `@ADG`).

---

## 1. Architecture & Reconciliation Math

### Unified Valuation Equation (per Ledger, Period, GL `CCID`)
Every inventory valuation account is reconciled across **all three buckets** in one combined pass.

- **On-hand** uses `bolinf.trex_back_dated_inventory@ADG` for closed organizations. Open organizations use live, non-consigned quantities from `apps.mtl_onhand_quantities_detail@ADG` (`MOQD`) valued at standard cost by cost element. Expense subinventory values are tracked separately from asset valuation.
- **WIP:** `apps.wip_period_balances@ADG` cumulative through selected period end (`pl_*_in - pl_*_out - pl_*_var + tl_*_in - tl_*_out - tl_*_var`, including `tl_scrap`), excluding non-valuation WIP classes `4, 6, 7`, unpivoted across the 5 cost-element accounts on `wip_discrete_jobs`.
- **Intransit** uses `bolinf.trex_back_dated_intst_value@ADG` for closed organizations. Open organizations use `SHIPMENT` supply from `apps.mtl_supply@ADG` valued at the owning organization's standard item cost. Intransit accounting uses the interorganization account with the owning organization's account as fallback.
- **GL Ending Balance:** `apps.gl_balances@ADG` (`actual_flag = 'A'`, `translated_flag IS NULL`, functional currency): `(begin_balance_dr - begin_balance_cr) + (period_net_dr - period_net_cr)`.

$$\text{Subledger Total} = \text{On-hand} + \text{WIP} + \text{Intransit}$$
$$\text{Variance} = \text{Subledger Total} - \text{GL Ending Balance}$$

### Capture Modes, Org Health & Variance Bridge

- Each run captures the entire ledger and period into the local `XXME_INV_RECON_*` snapshot tables. Run-level `capture_mode` is `BOLINF` for closed organizations only, `LIVE_EBS` for open organizations only, or `HYBRID` when both are present. Each active organization's `source_mode` records `BOLINF` or `LIVE_EBS`.
- Operating Unit (`P73_OU_ID`) and Inventory Org (`P73_ORG_ID`) filters slice KPIs, Account Reconciliation, Org/Subinventory Breakdown, and Org Close & Data Health **locally without blocking shared accounts** and with zero EBS round-trips.
- Zero-stock GL residual accounts are captured from live `@ADG` inventory/WIP/intransit setup tables (`mtl_parameters`, `mtl_secondary_inventories`, `wip_accounting_classes`, `mtl_interorg_parameters`) so `XXME_INV_RECON_PKG` has **zero dependency on `XXINV128_VAL_ACCT_MV`**.
- Closed organizations compare BOLINF On-hand plus Intransit against `apps.cst_period_close_summary@ADG` (`rollback_value`). Open organizations report `OPEN_PERIOD` and show a provisional live snapshot from `MOQD` and `MTL_SUPPLY`. Pending transaction counts remain available for both modes.
- **Automated GL & SLA Variance Bridge:** `gl_je_lines`/`gl_je_headers` (grouped by `je_source`, `je_category`, `status`) and untransferred `xla_ae_headers` (`application_id = 707`, `gl_transfer_status_code = 'N'`) populate `XXME_INV_RECON_GL_BRIDGE` and drive `primary_driver` (`Within $1.00 Tolerance`, `Unposted INV JE`, `SLA Awaiting Transfer`, `Non-INV GL Activity`, `TMS Period Close Timing or Open Period`, `Zero-Stock GL Residual`).

### Background Capture & Retention

- `submit_reconciliation` queues a one-shot Scheduler job and returns the run ID. If a run is already queued or running for the ledger and period, it returns that ID and `p_already_running='Y'`. `get_active_run_id` and `get_run_status_json` support polling. The status renderer accepts the active run ID and displays its stage and elapsed time alongside the latest completed snapshot's KPIs. Queued and running rows older than 30 minutes are marked `FAILED` during stale-run checks.
- `XXME_INV_RECON_REFRESH_JOB` refreshes at **04:00 and 12:00 daily** in the Scheduler job's time zone. For each of ledgers `5001`, `10001`, and `1003`, it checks the latest current open period and the latest closed period. It captures the closed period when its end date is within the last 45 days or it has no completed run. Active scopes are skipped.
- Retention keeps the newest **five completed runs per ledger and period** by default and removes failed runs older than seven days. `run_reconciliation` remains available for synchronous captures and verification.

### Snapshot-Only Page 73

`04_page_00073.sql` implements the 3-tab snapshot-only UI (`Org & Subinventory Breakdown`, `GL & SLA Variance Bridge`, and `Org Close & Data Health` with `TMS Period Close` labels and `Data Source`), removing Tab 4 (`Bucket Detail`), `LOAD_DETAIL`, and `P73_DETAIL_BUCKET` so all interactive views read strictly from stored snapshots. Clicking **Refresh Snapshot** (top-right header of the filter region) calls `xxme_inv_recon_pkg.submit_reconciliation` to queue or attach to a background capture, displays `.inv73-progress-bar` live status, and polls `POLL_RUN_STATUS` (`ON_DEMAND` JSON) every 4 seconds until completion. On load, `BEFORE_HEADER` (`init-inv73-context`) defaults the period in priority order (`completed run` -> `closed period` -> `latest period <= trunc(sysdate)`) and populates both `P73_RUN_ID` and `P73_ACTIVE_RUN_ID`. `load_bucket_detail` remains dormant in `xxme_inv_recon_pkg`.

---

## 2. File Manifest

| File | Purpose |
|---|---|
| `01_ddl_tables.sql` | Idempotent Oracle 23ai/26ai DDL for `XXME_INV_RECON_RUN`, `_ORG_STATUS`, `_ACCT_SNAP`, `_ORG_SNAP`, `_GL_BRIDGE`, `_DTL_SNAP`, including upgrades for capture mode, source mode, and run stage |
| `02_xxme_inv_recon_pkg.pks` | `XXME_INV_RECON_PKG` package specification |
| `03_xxme_inv_recon_pkg.pkb` | Hybrid extraction, reconciliation bridge, background capture, polling, retention, HTML renderers, and dormant detail loader |
| `04_page_00073.sql` | APEX `26.2.0` Page 73 export for App 128 (`TMS GBS Control Tower`) with 3-tab snapshot-only UI, `Data Source` column, background capture trigger, and 4s `POLL_RUN_STATUS` polling |
| `05_verify_3_ledgers.sql` | Checks package and table metadata, captures `OCT-2026` and `NOV-2026` for all three ledgers, and verifies modes, CPCS, live totals, polling JSON, HTML, stale-run handling, and retention |
| `06_retire_legacy_xxinv128.sql` | Retires six legacy packages and the valuation MV after updating the daily LOV job to refresh only `XXINV128_ORG_PERIOD_MV` |
| `07_scheduler_job.sql` | Creates or replaces `XXME_INV_RECON_REFRESH_JOB` for twice-daily refresh and checks the job state |

---

## 3. Deployment Order (`APEXQ_AWS`, connected as `GL_ACCOUNTS`)

### Step 1. Deploy Tables & PL/SQL Package
Run in SQLcl connected to `APEXQ_AWS` (`GL_ACCOUNTS`):
```sql
@01_ddl_tables.sql
@02_xxme_inv_recon_pkg.pks
@03_xxme_inv_recon_pkg.pkb
```

### Step 2. Import Updated APEX Page 73
```sql
@04_page_00073.sql
```
Imports Page 73 (`Inventory Reconciliation`) into App 128 with top-right **Refresh Snapshot** header actions, `GL INV Posted` / `GL INV Unposted` / `Non-INV GL` headers, `TMS Period Close` UI labels, async capture queueing, 4s `POLL_RUN_STATUS` polling, `.inv73-progress-bar`, `Data Source` in Tab 3, and Tab 4 removed.

### Step 3. Run 3-Ledger Verification
```sql
@05_verify_3_ledgers.sql
```
The script creates snapshots and exercises retention in the target schema. It checks that the package specification and body are valid, with zero compilation errors and all six tables and three upgraded columns present. For ledgers `5001` (TEREX UK 120), `10001` (TEREX CH), and `1003` (TEREX US), it checks elapsed time and `BOLINF` capture mode for `OCT-2026`, including Org `326`'s TMS Period Close (`CPCS_MISMATCH`) difference. It checks `LIVE_EBS`, non-zero On-hand, WIP, Intransit, and GL balances, polling JSON, and HTML for `NOV-2026`. The expected modes depend on the inventory period flags at capture time. If `NOV-2026` has since closed, use a confirmed current open period for live-mode acceptance.

### Step 4. Enable Scheduled Refresh
```sql
@07_scheduler_job.sql
```

Confirm `XXME_INV_RECON_REFRESH_JOB` is `SCHEDULED` and inspect `next_run_date` for the intended schedule.

### Step 5. Verify the Snapshot-Only Page 73 UI
1. Open **App 128 → Page 73 (`Inventory Reconciliation`)** and verify the default period resolves (`completed run` -> `closed period` -> `latest period <= trunc(sysdate)`) and loads the latest stored capture automatically, showing the Health Banner, capture mode, and five KPI cards.
2. Switch **Account Reconciliation** IR views: `All Accounts`, `Variances Only` (`ABS_VARIANCE > 1`), `Shared Accounts`.
3. Select an **Operating Unit** and an **Inventory Org** — verify instant local slicing (`Selected Scope`, `Other Orgs`, KPI totals, Org & Subinventory Breakdown, Org Close & Data Health) with **zero blocking** on shared accounts.
4. Click an **Account** link in `Account Reconciliation` — verify `Selected Account Context` updates and Tabs 1–3 filter to that `CCID`.
5. Click **Refresh Snapshot** (in the top-right header of `Inventory Reconciliation`) and verify the page queues the job asynchronously, shows `.inv73-progress-bar` queued/running stage and elapsed time via 4s `POLL_RUN_STATUS` polling, auto-refreshes all snapshot regions on completion, and attaches an overlapping request to the same active run ID.
6. Verify the three drill-down tabs show stored reconciliation, org breakdown, and org close/data health results (`TMS Period Close`, `TREX vs TMS Close Diff`, and `Data Source` visible in Tab 3; Tab 4 removed). In Tab 3 (`Org Close & Data Health`), verify Pending Txns links open **Page 61** with `P61_PERIOD_NAME` and `P61_ORG_ID` pre-filled. Verify XLSX and CSV exports.

### Step 6. Retire Legacy Objects After Sign-Off
Once the new Page 73 is verified and approved:
```sql
@06_retire_legacy_xxinv128.sql
```
After dependency checks, the script drops six legacy `XXINV128_*` packages, points `XXINV128_ORG_PERIOD_DAILY` at `XXINV128_ORG_PERIOD_MV` alone, and then drops `XXINV128_VAL_ACCT_MV`.

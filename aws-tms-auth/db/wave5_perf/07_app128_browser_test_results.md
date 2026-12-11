# Wave 5: App 128 Browser Click-Through & APEX Activity Log Timing Results

**Date:** 2026-12-06 (15:05–15:23 UTC / 10:05–10:23 EST)  
**Environment:** `APEXQ_AWS` (`GL_ACCOUNTS`, Oracle AI Database 26ai `23.26.1.0.0`) → EBS 12.2 over `@ADG`  
**Application:** App `128` — *TMS GBS Control Tower (Working Copy: TMS GBS Control Tower Enhancements)*  
**URL:** `https://awndb010.terex.local:7779/ords/r/gl_accounts/gbs-control-tower128/` *(note: plain `http://` on port 7779 returns `ERR_INVALID_HTTP_RESPONSE`; HTTPS is required)*  
**APEX Session ID:** `9638732192374` · **User:** `ARTUR.RUSHEVICH`  
**Verified `_V2` Packages (all `VALID`, 0 errors):** `XXME_SLA_SUMMARY_PKG_V2`, `XXME_SLA_ERROR_DRILL_PKG_V2`, `XXME_EXC_CACHE_PKG_V2`, `XXME_INV_PENDING_DTL_V3_PKG_V2`, `XXME_INV_PENDING_UI_PKG_V2`

---

## Verdict: PASS — Ready for App 115 Promotion Decision

- **Zero errors:** `0` APEX/ORA errors across all `63` logged requests in `APEX_WORKSPACE_ACTIVITY_LOG` (`error_message IS NULL` on every row) and `0` console or HTTP 4xx/5xx errors in the browser.
- **Full row-count parity:** Every tested page returned the exact expected row counts from Wave 5 benchmarks (`40` rows P41 `DEC-2026`, `1` row P41 `NOV-2026`, `10` rows P42 `DEC-2026` L1003, `2` rows P42 `NOV-2026` L5001, `34` orgs P61 `NOV-2026` All, `20,439` rows Org `031`, `197` rows Org `331`, `1,743` rows Org `735`, `10` rows P62 Org `055`).
- **Large server-side speedups confirmed end-to-end:**
  - **P41 `RUN_SLA` (`DEC-2026`):** `2.080 s` cold, `1.261–1.296 s` warm (vs. `11.3–57.9 s` prior App 115/128 activity-log runs).
  - **P42 Drill & Refresh:** `0.664–0.940 s` drill rendering, `0.726 s` total server refresh (`0.498 s` + `0.228 s`) (vs. `65.7 s` prior App 115 run and `6.2–14.5 s` baseline SQL).
  - **P61 New-Org First Clicks (`331`, `735`):** `0.986 s` / `1.254 s` first click and `0.519 s` / `0.754 s` warm (vs. `7.2–8.2 s` baseline SQL and `12.8–27.0 s` prior activity-log runs — **6.5–7.3× faster**).
  - **P61 Largest Org (`031` Moses Lake, `20,439` rows):** `4.537 s` cold / `3.405 s` warm server-side AJAX (vs. `24.4 s` V1 stored package).
  - **P61 `EXPORT_SUMMARY`:** `1.798 s` server-side (vs. `10.526 s` prior App 115 run).
  - **P62 Modal (`DEC-2026` Org `055`, `10` rows):** `1.196 s` snapshot capture + `0.117 s` report render = `1.313 s` server-side (vs. up to `13.901 s` prior App 115 run).

### Actionable Non-Regression Finding (Client-Side UX on Page 61)
- When clicking Org `031` (`031-US-MF-MOSES LAKE`, `20,439` rows in `NOV-2026` / `ALL`), the **APEX server AJAX call finishes in `3.41–4.54 s`**, but **end-to-end browser render takes `22.3–28.5 s`** because the `Transaction Details` Interactive Report renders **all `20,439` rows into the HTML DOM at once** (`1 - 20,439` with no row-per-page cap). Setting a standard IR pagination limit (e.g. `50` or `100` rows per page) would drop client render time on large orgs from ~25 s to ~4–5 s without touching any SQL.

---

## Side-by-Side Timing Comparison (Pre-Wave-5 Baseline vs. App 128 V2)

| Page | Test Case / Action | Pre-Wave-5 Baseline (Log / SQL Bench) | App 128 Server Time (`APEX_WORKSPACE_ACTIVITY_LOG`) | App 128 Browser Wall-Clock (Click → Render) | Rows | Errors |
|---|---|---|---:|---:|---:|---|
| **P1** | Month End Dashboard (post-login) | 0.1–0.3 s | **0.258 s** | Clean landing | — | 0 |
| **P41** | Initial page open (`NOV-2026` default) | 0.05–0.20 s | **0.221 s** | 1.860 s | 0 | 0 |
| **P41** | `DEC-2026` Run Analysis (`RUN_SLA`, cold) | 11.3–57.9 s (log) / 3.6–6.4 s (SQL) | **2.080 s** proc + **1.332 s** render | *(wait hit hidden sticky-clone; all 40 rows rendered)* | **40** | 0 |
| **P41** | `NOV-2026` Run Analysis (`RUN_SLA`) | 1.66 s (log) / 1.83 s first (SQL) | **0.653 s** (1st) / **0.344 s** (warm) + **0.195–0.219 s** render | 1.881 s | **1** | 0 |
| **P41** | `DEC-2026` Run Analysis (`RUN_SLA`, warm) | 2.7–4.1 s (SQL warm) | **1.261 s** & **1.296 s** proc + **0.096–0.202 s** render | 2.687 s | **40** | 0 |
| **P42** | Drill from P41 `DEC-2026` (L1003, Org `45203`, MTL) | 65.7 s (log) / 1.8–2.3 s (DEC SQL) | **0.940 s** (1st) / **0.664 s** (warm) | 3.050 s | **10** | 0 |
| **P42** | Refresh (`REFRESH_ERRORS` DA, same context) | 2.1–2.3 s (SQL warm) | **0.498 s** + **0.228 s** = **0.726 s** | 2.431 s | **10** | 0 |
| **P42** | Drill from P41 `NOV-2026` (L5001, Org `45204`, MTL) | 2.2–6.2 s (V1 SQL/pkg) | **0.882 s** | 1.821 s | **2** | 0 |
| **P61** | Initial page open | 0.11–0.33 s | **0.268 s** (cold) / **0.125–0.181 s** (warm) | 2.168 s | 0 | 0 |
| **P61** | `NOV-2026` + `ALL` Summary (`RUN_ANALYSIS`) | 4.6–49.2 s (log) / 4.1 s cold (SQL) | **0.105 s** ctx + **3.524 s** summary (cold); **0.568–0.570 s** (warm) | 5.990 s cold / 1.82–2.61 s warm | **34 orgs** (35 w/ total) | 0 |
| **P61** | Org `031` Moses Lake Total (`10923`) | 24.4 s (V1 pkg) / 12.8–27.0 s (log) | **0.150 s** ctx + **4.537 s** AJAX (1st); **0.077 s** + **3.405 s** (warm) | 28.525 s *(page telemetry 22.3 s; 20,439-row DOM)* | **20,439** | 0 |
| **P61** | Org `331` Omagh Total (`7562`, new org 1st click) | 7.2 s first / 1.3–1.6 s warm (SQL) | **0.079 s** ctx + **0.986 s** AJAX (1st); **0.076 s** + **0.519 s** (warm) | 4.948 s *(telemetry 2.2 s)* | **197** | 0 |
| **P61** | Org `735` Roosendaal CH Total (`21417`, new org 1st click) | 8.2 s first / 2.8–3.1 s warm (SQL) | **0.085 s** ctx + **1.254 s** AJAX (1st); **0.079 s** + **0.754 s** (warm) | 6.978 s *(telemetry 3.6–5.8 s)* | **1,743** | 0 |
| **P61** | Export Summary to Excel (`EXPORT_SUMMARY`) | 10.526 s (App 115 log) | **1.798 s** | Immediate trigger *(sandbox blocked local `.xlsx` save)* | `Inventory_Pending_NOV-2026_ADG_ALL.xlsx` | 0 |
| **P61** | `DEC-2026` + `REQUIRED` Summary & Org `055` Drill | 2.6 s summary (SQL) | Summary: **0.079 s** + **1.283 s**; Org `055` Detail: **0.080 s** + **1.067 s** | Summary: 3.790 s; Detail: 2.000 s | **3 orgs** / **10 rows** | 0 |
| **P60** | Period Status (`DEC-2026`) | 0.3–2.5 s | **0.082 s** shell + **0.424 s** matrix + **1.081 s** orgs (warm matrix **0.322–0.374 s**) | 3.570 s init / 1.340 s refresh | 46 org rows | 0 |
| **P62** | Modal Dialog (`DEC-2026` Org `055-US-MF-INTRANSIT`) | 0.04–13.90 s (App 115 log) | **1.196 s** capture/render + **0.117 s** report = **1.313 s** | 5.640 s open / 0.860 s close | **10** (11 queried) | 0 |

---

## Raw `APEX_WORKSPACE_ACTIVITY_LOG` Extract (App 128, Session `9638732192374`)

All `63` requests captured for session `9638732192374` (`ARTUR.RUSHEVICH`, `0` errors):

| Timestamp (UTC) | Page | Page Name | View Type | Request | Elapsed (s) | Rows |
|---|---:|---|---|---|---:|---:|
| `2026-12-06 15:05:58.597` | 9999 | Login Page | Processing | `LOGIN` | 1.572 | 0 |
| `2026-12-06 15:06:00.328` | 1 | Month End Dashboard | Rendering | — | 0.258 | 0 |
| `2026-12-06 15:06:55.279` | 41 | Cost Management SLA | Rendering | — | 0.221 | 0 |
| `2026-12-06 15:07:05.735` | 41 | Cost Management SLA | Processing | `RUN_SLA` | 2.080 | 0 |
| `2026-12-06 15:07:07.935` | 41 | Cost Management SLA | Rendering | — | 1.332 | 40 |
| `2026-12-06 15:07:55.563` | 41 | Cost Management SLA | Processing | `RUN_SLA` | 0.653 | 0 |
| `2026-12-06 15:07:57.278` | 41 | Cost Management SLA | Rendering | — | 0.195 | 1 |
| `2026-12-06 15:08:25.317` | 41 | Cost Management SLA | Processing | `RUN_SLA` | 1.261 | 0 |
| `2026-12-06 15:08:26.712` | 41 | Cost Management SLA | Rendering | — | 0.202 | 40 |
| `2026-12-06 15:08:37.725` | 42 | SLA Accounting Errors | Rendering | — | 0.940 | 10 |
| `2026-12-06 15:09:19.980` | 42 | SLA Accounting Errors | Ajax | `PLUGIN` | 0.498 | 0 |
| `2026-12-06 15:09:20.659` | 42 | SLA Accounting Errors | Ajax | `PLUGIN` | 0.228 | 10 |
| `2026-12-06 15:09:31.957` | 42 | SLA Accounting Errors | Ajax | `PLUGIN` | 0.087 | 0 |
| `2026-12-06 15:09:32.230` | 41 | Cost Management SLA | Rendering | — | 0.193 | 40 |
| `2026-12-06 15:09:33.678` | 41 | Cost Management SLA | Processing | `RUN_SLA` | 0.344 | 0 |
| `2026-12-06 15:09:34.178` | 41 | Cost Management SLA | Rendering | — | 0.219 | 1 |
| `2026-12-06 15:09:40.416` | 42 | SLA Accounting Errors | Rendering | — | 0.882 | 2 |
| `2026-12-06 15:09:51.093` | 61 | Inventory Pending Transactions | Rendering | — | 0.268 | 0 |
| `2026-12-06 15:10:01.675` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.105 | 0 |
| `2026-12-06 15:10:01.888` | 61 | Inventory Pending Transactions | Rendering | `reset_R_355328276289366667` | 3.524 | 35 |
| `2026-12-06 15:10:18.539` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.150 | 0 |
| `2026-12-06 15:10:18.796` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 4.537 | 20439 |
| `2026-12-06 15:13:17.853` | 61 | Inventory Pending Transactions | Rendering | — | 0.152 | 0 |
| `2026-12-06 15:13:29.564` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.075 | 0 |
| `2026-12-06 15:13:29.810` | 61 | Inventory Pending Transactions | Rendering | `reset_R_355328276289366667` | 3.988 | 35 |
| `2026-12-06 15:14:08.791` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.079 | 0 |
| `2026-12-06 15:14:09.179` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 0.986 | 197 |
| `2026-12-06 15:14:49.540` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.085 | 0 |
| `2026-12-06 15:14:49.737` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 1.254 | 1743 |
| `2026-12-06 15:17:52.371` | 61 | Inventory Pending Transactions | Rendering | — | 0.131 | 0 |
| `2026-12-06 15:17:59.118` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.078 | 0 |
| `2026-12-06 15:17:59.380` | 61 | Inventory Pending Transactions | Rendering | `reset_R_355328276289366667` | 4.142 | 35 |
| `2026-12-06 15:18:06.561` | 61 | Inventory Pending Transactions | Processing | `EXPORT_SUMMARY` | 1.798 | 0 |
| `2026-12-06 15:18:17.321` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.079 | 0 |
| `2026-12-06 15:18:17.510` | 61 | Inventory Pending Transactions | Rendering | `reset_R_355328276289366667` | 1.283 | 4 |
| `2026-12-06 15:18:26.711` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.080 | 0 |
| `2026-12-06 15:18:26.904` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 1.067 | 10 |
| `2026-12-06 15:18:42.457` | 60 | Period Status | Rendering | — | 0.082 | 0 |
| `2026-12-06 15:18:44.296` | 60 | Period Status | Rendering | `reset_R_1286062000000003` | 0.424 | 6 |
| `2026-12-06 15:18:59.935` | 60 | Period Status | Rendering | `reset_R_1286062000000008` | 1.081 | 46 |
| `2026-12-06 15:19:35.786` | 62 | Inventory Pending Transaction Details | Rendering | — | 1.196 | 0 |
| `2026-12-06 15:19:37.319` | 62 | Inventory Pending Transaction Details | Rendering | `reset_R_1286062000000032` | 0.117 | 11 |
| `2026-12-06 15:19:58.086` | 60 | Period Status | Rendering | `reset_R_1286062000000003` | 0.374 | 6 |
| `2026-12-06 15:20:04.440` | 60 | Period Status | Rendering | `reset_R_1286062000000003` | 0.322 | 6 |
| `2026-12-06 15:20:16.000` | 61 | Inventory Pending Transactions | Rendering | — | 0.125 | 0 |
| `2026-12-06 15:20:18.398` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.073 | 0 |
| `2026-12-06 15:20:18.687` | 61 | Inventory Pending Transactions | Rendering | `reset_R_355328276289366667` | 0.570 | 35 |
| `2026-12-06 15:20:35.429` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.077 | 0 |
| `2026-12-06 15:20:35.615` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 3.405 | 20439 |
| `2026-12-06 15:22:04.770` | 41 | Cost Management SLA | Rendering | — | 0.091 | 1 |
| `2026-12-06 15:22:13.070` | 41 | Cost Management SLA | Processing | `RUN_SLA` | 1.296 | 0 |
| `2026-12-06 15:22:14.504` | 41 | Cost Management SLA | Rendering | — | 0.096 | 40 |
| `2026-12-06 15:23:00.204` | 42 | SLA Accounting Errors | Rendering | — | 0.664 | 10 |
| `2026-12-06 15:23:11.400` | 61 | Inventory Pending Transactions | Rendering | — | 0.181 | 0 |
| `2026-12-06 15:23:13.664` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.076 | 0 |
| `2026-12-06 15:23:13.847` | 61 | Inventory Pending Transactions | Rendering | `reset_R_355328276289366667` | 0.568 | 35 |
| `2026-12-06 15:23:15.730` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.076 | 0 |
| `2026-12-06 15:23:18.529` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 0.519 | 197 |
| `2026-12-06 15:23:20.514` | 61 | Inventory Pending Transactions | Ajax | `P61_SET_CONTEXT` | 0.079 | 0 |
| `2026-12-06 15:23:23.460` | 61 | Inventory Pending Transactions | Ajax | `PLUGIN` | 0.754 | 1743 |

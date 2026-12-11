# App 128 — Excel close requirements coverage matrix (v1)

**Date:** 2026-12-06 · **Roadmap phase:** 2 (report mapping) · **Companion:** `AWS_App128_Coverage_Matrix_v1.json`

**How this was tested:** Read-only tests on 6 Dec 2026 for period NOV-2026, ledgers 1003 / 5001 / 10001, SQLcl connection APEXQ_AWS, EBS via @ADG. No DML or DDL was run. Snapshot-loading procedures were not called.

Each of the 52 Excel close events is checked against what app 128 actually detects today. Wherever possible the status comes from a live read-only run; otherwise it comes from reading the package source (E15).

## Summary by module

| Module | Events | Covered | Covered (needs snapshot/run) | Partial | Missing | Out of scope | N/A |
|---|---:|---:|---:|---:|---:|---:|---:|
| Accounts Payable | 11 | 3 | 1 | 4 | 3 | 0 | 0 |
| Accounts Receivable | 6 | 2 | 1 | 1 | 2 | 0 | 0 |
| Inventory / Costing | 8 | 2 | 1 | 2 | 2 | 0 | 1 |
| Fixed Assets | 5 | 1 | 0 | 2 | 2 | 0 | 0 |
| Purchasing | 5 | 1 | 0 | 0 | 4 | 0 | 0 |
| Cash Management | 3 | 0 | 0 | 0 | 0 | 3 | 0 |
| General Ledger | 5 | 2 | 0 | 2 | 1 | 0 | 0 |
| Subledger-to-GL Reconciliation | 5 | 0 | 3 | 2 | 0 | 0 | 0 |
| Close Process | 4 | 0 | 0 | 3 | 1 | 0 | 0 |
| Total | 52 | 11 | 6 | 16 | 15 | 3 | 1 |

## Findings

- **F1. AP and AR reconciliation snapshots are out of date.** There is no AP or AR snapshot for NOV-2026. TEREX CH (10001) has never been loaded, and each snapshot covers a single company segment. Until period-end snapshots are loaded for every ledger and company, REC-01, REC-02, AP-R03 and AR-04 are Not Assessed. Loading snapshots needs to become a close step or a scheduled job.
- **F2. 35 inventory organizations have no NOV-2026 accounting period.** US 13, UK 7, CH 15. They are inventory-enabled orgs mapped to the ledger and not end-dated in HR (the package already skips end-dated orgs). They just have no org_acct_periods row for NOV-2026. **Decided 2026-12-06:** the master item org (000) and the item validation orgs (299, 595, 592) are excluded from scope. The other 31 (US 11, UK 6, CH 14) stay in scope, so with no NOV-2026 period they are Not Assessed (INV-NS) until a period is opened or they are excluded.
- **F3. App 128 severity labels differ from the Excel rules.** GL readiness labels unposted journals AMBER, but Excel GL-02 makes them Blockers. AP/AR exceptions use RED/AMBER, but Excel makes all four event types Blockers. Module status has to be computed from the Excel rules (phase 5), not taken from the package labels.
- **F4. GL readiness can't isolate Journal Import errors.** The package counts every GL interface row and returns future-dated and unverified counts as fixed 0.
- **F5. Inventory reconciliation tolerance is 1.00.** xxme_inv_recon_pkg uses a tolerance of 1.00. The Excel default materiality is 0 unless agreed. This needs a decision when materiality is set.
- **F6. The period status matrix returns HTML.** AI tools should read the structured functions (get_statuses, get_inv_org_details), not the HTML matrix cells.
- **F7. NOV-2026 is a useful live test case.** GL is open with 11 unposted journals and 1 unbalanced batch in CH. Payables is still open in CH with 1 unprocessed event. 1 CH inventory organization is still open. FA is closed and matched in all 5 corporate books.

## Coverage by Excel event

| Excel ID | Class | Condition | App 128 capability | Status | Evidence | Gap / note | Route |
|---|---|---|---|---|---|---|---|
| AP-01 | Blocker | Unaccounted invoice distributions | p20 Payables Exceptions; xxme_ap_ar_detail_pkg (app 200) | **Partial** | E5, E15 | Finds invoices whose accounting events are unprocessed or in error. Distributions that never got an accounting event (for example, not validated) are not found. | Wave 3 - complete the partials |
| AP-02 | Blocker | Unaccounted payments | p20; xxme_ap_ar_detail_pkg (app 200) | **Partial** | E5, E15 | Same event-based logic for payments. Payments with no accounting event are not found. | Wave 3 - complete the partials |
| AP-03 | Blocker | Untransferred XLA events | p20; exception type NOT TRANSFERRED TO GL | **Covered** | E5, E15 |  |  |
| AP-04 | Blocker | Unprocessed events | p20; exception type UNPROCESSED EVENT | **Covered** | E5, E15 | AP events with event status N are excluded by design. |  |
| AP-05 | Blocker (manual) | Invoices without distributions | none | **Missing** | E15 | Invoices without distributions are not checked. | Wave 3 - complete the partials |
| AP-06 | Blocker | Unconfirmed payment batches | none | **Missing** | E15 | Unconfirmed payment process requests are not checked. | Wave 3 - complete the partials |
| AP-07 | Blocker | Unrecognized AP close exception | p20 (4 fixed exception types) | **Partial** | E15 | There is no catch-all: the status logic must treat any unrecognised exception as a Blocker. | Phase 5 - status logic |
| AP-R01 | Review | Future-dated payments | none | **Missing** | E15 | Future-dated payments are not checked. | Wave 3 - complete the partials |
| AP-R02 | Review / context | Invoice holds with Accounting Allowed = No | p21 AP Active Holds; xxme_ap_holds_pkg | **Partial** | E7, E15 | Lists all current holds. It has no "Accounting Allowed = No" flag and no period-end date filter. | Wave 3 - complete the partials |
| AP-R03 | Review / optional | AP-to-GL variance | p22 AP Trial Balance, p24 AP/GL recon; xx_ap_trial_balance_pkg | **Covered (needs snapshot/run)** | E11 | Works only when a snapshot exists for the ledger, company and period end. None exists for NOV-2026 or for CH. | Close operations - load period-end snapshots |
| AP-NS | Not Assessed | Period status unavailable | p60 Period Status (Payables row); xxme_period_status_pkg | **Covered** | E3 |  |  |
| AR-01 | Blocker | Unaccounted AR transactions | p30 Receivables Exceptions; xxme_ap_ar_detail_pkg (app 222) | **Partial** | E6, E15 | Event-based. Transactions with no accounting event are not found, and Reporting Level / Context is not used. | Wave 3 - complete the partials |
| AR-02 | Blocker | AutoInvoice interface errors | none | **Missing** | E15 | AutoInvoice interface errors are not checked. An ADG-ready SQL exists. | Wave 1 - blockers with SQL ready |
| AR-03 | Blocker | Incomplete transactions | none | **Missing** | E15 | Incomplete transactions (not complete, so never accounted) are not checked. | Wave 3 - complete the partials |
| AR-04 | Blocker | AR-to-GL variance over materiality | p32-34 AR open balance + GL/AR recon; xxme_ar_recon_v2_pkg | **Covered (needs snapshot/run)** | E12 | AR-driven recon by receivable account (6 control accounts), not the Blitz "AR Aging to GL" method. Needs a snapshot; none exists for NOV-2026 or for CH. | Close operations - load period-end snapshots |
| AR-R01 | Review | Unapplied / unidentified receipts | p31 AR Unapplied Receipts; xxme_ar_unapplied_pkg | **Covered** | E8 | Current state only. |  |
| AR-NS | Not Assessed | Period status unavailable | p60 Period Status (Receivables row) | **Covered** | E3 |  |  |
| INV-01 | Blocker | Pending material transactions / interface backlog | p60 org details (pending count), p61-62 pending by category | **Covered** | E4 | Per-org detail on p61-62 is built in an APEX session and was not tested directly. |  |
| INV-02 | Blocker | Missing WIP accounting | p41-42 Cost Management SLA; p61 pending WIP costing | **Partial** | E15 | Finds WIP events in error or not transferred, and uncosted WIP. WIP transactions with no accounting at all are not found. Not tested live. | Wave 3 - complete the partials |
| INV-03 | Blocker | Missing receiving accounting | p41-42 Cost Management SLA; p61 pending receiving; p70 Receiving Create Accounting | **Partial** | E10, E15 | Same limitation for receiving transactions. Not tested live. | Wave 3 - complete the partials |
| INV-04 | Blocker | Pending inventory cost adjustments | none | **Missing** | E15 | Pending inventory cost adjustments are not checked. (The landed-cost interface count on p61 is a different thing.) | Wave 4 - build from scratch |
| INV-05 | Blocker | Pending WIP / ICP PII cost adjustments | - | **N/A** |  | ICP/PII costing is not used at Terex (decided 2026-12-06). |  |
| INV-R01 | Review | Uninvoiced receipts / accrual reconciliation | none | **Missing** |  | Covered by the Purchasing build (CST Uninvoiced Receipts / Accrual Reconciliation). | Wave 2 - Purchasing |
| INV-R02 | Review | Subinventory value vs GL | p73 Inventory Reconciliation; xxme_inv_recon_pkg | **Covered (needs snapshot/run)** | E13 | Needs a reconciliation run for the period (NOV-2026 runs exist). The package tolerance is 1.00, while the Excel default materiality is 0. |  |
| INV-NS | Not Assessed | Organization access or period status missing | p60 org details (status per org) | **Covered** | E3, E4 | 35 orgs that are not end-dated have no NOV-2026 period (E4). Master org 000 and validation orgs 299, 595, 592 are excluded; the other 31 are Not Assessed for NOV-2026. |  |
| FA-01 | Blocker | Unposted mass-additions backlog | none | **Missing** | E15 | Unposted mass additions are not checked. | Wave 4 - build from scratch |
| FA-02 | Blocker | Depreciation not run for the period | p71 FA Close Status (depreciation run per book); xxme_fa_close_pkg | **Covered** | E9 | Default book class is CORPORATE; tax books are only assessed if selected. |  |
| FA-03 | Blocker | FA-to-GL reconciliation variance over materiality | p71-72 FA-SLA-GL bridge | **Partial** | E9 | Compares depreciation expense (FA vs SLA vs GL). Cost and reserve balances are not compared to GL. | Wave 4 - build from scratch |
| FA-R01 | Review | Pending additions, adjustments or retirements | p71 (unaccounted / not final / not transferred FA events) | **Partial** | E9 | Finds unaccounted FA events. Pending additions, adjustments or retirements that are not yet processed are not found. | Wave 4 - build from scratch |
| FA-NS | Not Assessed | Mass-additions source unconfirmed | none | **Missing** |  | Until FA-01 is built, the FA gate is Not Assessed under this rule. | Wave 4 - build from scratch |
| PO-01 | Blocker | AP/PO accrual reconciliation variance over materiality | none | **Missing** |  | No accrual reconciliation report. Exact Blitz SQL exists. | Wave 2 - Purchasing |
| PO-02 | Blocker | Aged uninvoiced receipts above threshold | none | **Missing** |  | No uninvoiced receipts report. Exact Blitz SQL exists. | Wave 2 - Purchasing |
| PO-03 | Blocker (data) | Accrual snapshot older than period end | none | **Missing** |  | No accrual snapshot freshness check. | Wave 2 - Purchasing |
| PO-R01 | Review | PO period status anomaly | p60 Period Status (Purchasing row) | **Covered** | E3 |  |  |
| PO-R02 | Review | Open POs past need-by date | none | **Missing** |  | Review only. Exact Blitz SQL exists. | Wave 2 - Purchasing |
| CE-01 | Blocker | Unreconciled bank statement lines | - | **Out of scope for now** |  | Cash Management is out of scope for now (decided 2026-12-06). | Deferred (Cash Management) |
| CE-02 | Blocker | Bank-to-GL cash variance over materiality | - | **Out of scope for now** |  | Cash Management is out of scope for now. | Deferred (Cash Management) |
| CE-R01 | Review | Statement import errors / missing statements | - | **Out of scope for now** |  | Cash Management is out of scope for now. | Deferred (Cash Management) |
| GL-01 | Blocker | Subledger periods still Open | p60 Period Status (AP, AR, PO, INV rows); FA via p71 | **Covered** | E3, E9 | NOV-2026 would block GL close today: Payables open in CH and 1 CH inventory org open. |  |
| GL-02 | Blocker | Unposted journals | p10 GL Readiness, p11 Unposted Journals | **Covered** | E1, E2 | The package labels unposted journals AMBER. Under the Excel rule (conflict C3) they are Blockers, so the status logic must apply Excel. | Phase 5 - status logic |
| GL-03 | Blocker | Journals in error / Journal Import errors | p10 GL Readiness (error-status headers, unbalanced batches, interface rows) | **Partial** | E1, E15 | Error journals and unbalanced batches are found. GL interface rows are counted without an error split, so Journal Import errors can't be told apart. | Wave 3 - complete the partials |
| GL-04 | Blocker | Trial balance out of balance / suspense balances | none | **Missing** | E15 | No trial balance / suspense check. Exact Blitz SQL exists. | Wave 1 - blockers with SQL ready |
| GL-R01 | Review | Untranslated or unrevalued balances | p70 Most Recent Revaluations | **Partial** | E10 | Revaluation runs are shown. Translation is not checked. | Wave 3 - complete the partials |
| REC-01 | Blocker | AP liability does not tie to GL | p22/p24 AP/GL reconciliation | **Covered (needs snapshot/run)** | E11 | Same as AP-R03: needs a period-end snapshot for each ledger and company. | Close operations - load period-end snapshots |
| REC-02 | Blocker | AR closing balance does not tie to GL | p32-34 GL/AR reconciliation | **Covered (needs snapshot/run)** | E12 | Same as AR-04. | Close operations - load period-end snapshots |
| REC-03 | Blocker | Inventory value does not tie to GL | p73 Inventory Reconciliation | **Covered (needs snapshot/run)** | E13 | Needs a run for the period. Tolerance 1.00 vs Excel materiality 0. |  |
| REC-04 | Blocker | FA cost/reserve does not tie to GL | p71-72 FA bridge (depreciation expense only) | **Partial** | E9 | Cost and reserve balances are not tied to GL. | Wave 4 - build from scratch |
| REC-NS | Not Assessed | Control-account mapping unknown | AR control-account list (6 accounts); AP liability accounts from invoices; inventory own mapping | **Partial** | E12 | There is no single governed control-account mapping or materiality setup across modules. | Wave 4 - build from scratch |
| CP-01 | Blocker | Close-family concurrent request ended in Error | p70 Create Accounting Executions | **Partial** | E10, E15 | Errors are visible for Create Accounting programs only. Transfer to GL, Journal Import, Posting, Cost Manager, Depreciation and AutoInvoice are not covered. | Wave 1 - blockers with SQL ready |
| CP-02 | Blocker | Pending/Inactive request with no manager | none | **Missing** | E15 | Pending / Inactive requests with no manager are not checked. | Wave 1 - blockers with SQL ready |
| CP-R01 | Review | Close request completed with Warning | p70 Create Accounting Executions | **Partial** | E10 | Warnings are visible for Create Accounting programs only. | Wave 1 - blockers with SQL ready |
| CP-R02 | Watch | Close request running far longer than normal | p70 (run minutes for Create Accounting) | **Partial** | E10 | Run time is shown, but there is no "abnormally long" baseline and only Create Accounting is covered. | Wave 1 - blockers with SQL ready |

## Build route for gaps

- **Wave 1 - blockers with SQL ready:** AR-02, GL-04, CP-01, CP-02, CP-R01, CP-R02
- **Wave 2 - Purchasing:** INV-R01, PO-01, PO-02, PO-03, PO-R02
- **Wave 3 - complete the partials:** AP-01, AP-02, AP-05, AP-06, AP-R01, AP-R02, AR-01, AR-03, INV-02, INV-03, GL-03, GL-R01
- **Wave 4 - build from scratch:** INV-04, FA-01, FA-03, FA-R01, FA-NS, REC-04, REC-NS
- **Phase 5 - status logic:** AP-07, GL-02
- **Close operations - load period-end snapshots:** AP-R03, AR-04, REC-01, REC-02
- **Deferred (Cash Management):** CE-01, CE-02, CE-R01

## Test evidence

- **E1.** GL readiness (xxme_gl_summary_pkg.get_summary, NOV-2026): US 8 unposted / 0 error / 0 unbalanced; UK 1 / 0 / 0; CH 2 / 0 / 1 unbalanced batch; 0 GL interface rows. 1.96 s.
- **E2.** GL unposted journals (xxme_gl_unposted_pkg.get_journals, NOV-2026): 11 journals across 3 ledgers. 0.31 s.
- **E3.** Period status matrix (xxme_period_status_pkg.get_period_matrix, NOV-2026): GL open in all 3 ledgers; Payables closed US/UK, open CH; Receivables and Purchasing closed; Inventory US 32 closed, UK 8 closed, CH 18 closed + 1 open. 0.41 s. DEC-2026: all open.
- **E4.** Inventory org details (get_inv_org_details, NOV-2026): 0 pending transactions in every org; 35 orgs show "No Period" (US 13, UK 7, CH 15). 4.3 s.
- **E5.** AP accounting exceptions (xxme_ap_ar_detail_pkg.get_summary, app 200, NOV-2026): 1 row - TEREX CH, Terex Global GmbH, AP_INVOICES, UNPROCESSED EVENT, 1 event, severity RED. 1.27 s.
- **E6.** AR accounting exceptions (xxme_ap_ar_detail_pkg.get_summary, app 222, NOV-2026): 0 rows. 0.78 s.
- **E7.** AP holds, current state (xxme_ap_holds_pkg.get_holds): 346 hold rows on 281 invoices. 2.45 s.
- **E8.** AR unapplied receipts, current state (xxme_ar_unapplied_pkg.get_receipts): 962 rows. 1.65 s.
- **E9.** FA close status (xxme_fa_close_pkg.get_close_status, NOV-2026, CORPORATE books): 5 books (TX AWP WA, TX SD030 CORP, TX USA CORP, TX UK 120 CORP, TX CH CORP) closed, depreciation run = Y, 0 unaccounted / not final / not transferred events, 0 unposted GL, COMPLETE / MATCHED. 3.43 s.
- **E10.** Process monitor (xxme_process_monitor_pkg.get_ca_executions): Create Accounting runs for Payables, Receivables, Cost Management, Receiving and Cash Management, with statuses Normal, Warning and Error. 0.56 s. Revaluations NOV-2026: 13 / 19 / 30 rows for 1003 / 5001 / 10001, latest 04-DEC-26. 0.97 s.
- **E11.** AP trial balance snapshots (xx_ap_trial_balance_snap): 5001 company 120 as of 20-NOV-26 and 30-SEP-26; 1003 company 010 as of 30-SEP-26; none for 10001; none as of 30-NOV-26.
- **E12.** AR open balance snapshots (xxme_ar_recon_v2_snap): 5001 company 120 for OCT-2026 and SEP-2026; 1003 company 010 for SEP-2026; none for 10001; none for NOV-2026. 6 receivable control accounts configured.
- **E13.** Inventory reconciliation runs (xxme_inv_recon_run): NOV-2026 runs COMPLETED for 1003, 5001 and 10001 on 06-DEC-26 (runs 266-272); orgs with a close-summary difference: 1 / 1 / 2. Package tolerance 1.00.
- **E14.** Dashboard (xxme_dashboard_pkg.get_overview_cards, NOV-2026): General Ledger 12 (US 8, UK 1, CH 3); Payables SLA 1 (CH); Receivables SLA 0; Inventory/Cost SLA blank (on demand). 2.5 s.
- **E15.** Source review: AP/AR exceptions come from XLA events (process status U/I/R/D/E/Z; AP events with status N excluded) classified as Processing/Accounting Error, Accounting Not Final, Not Transferred to GL or Unprocessed Event. GL readiness counts every GL interface row (no error split) and returns future-dated and unverified counts as fixed 0. The process monitor reads only Create Accounting programs (XLAACCPB, CSTCRACC, CSTCRACCRCV) plus revaluations and reversals. No package reads FA mass additions, AR incomplete transactions, AP payment batches, AP distributions without accounting, hold-code accounting flags or GL trial balances.

## Not tested, and why

- Pages 41/42 (Cost Management SLA and SLA errors): built from an APEX session cache, so they can only be tested inside an APEX session.
- Pages 61/62 (inventory pending transaction detail): dynamic SQL that reads APEX session items. The per-org pending count on page 60 was tested instead (E4).
- AP and AR reconciliation functions: no snapshot exists for NOV-2026 (E11, E12), so there was nothing to reconcile. Loading a snapshot writes to tables, so it was not done.

## Status codes

- **Covered:** app 128 detects the condition, and it was confirmed by a live run or the source.
- **Covered (needs snapshot/run):** detected only after a snapshot or reconciliation run is loaded for the period. With no load, the result is Not Assessed.
- **Partial:** part of the condition is detected, or the classification differs from Excel.
- **Missing:** not detected at all, so the result is Not Assessed until it is built.
- **Out of scope for now / N/A:** per the 2026-12-06 decisions.

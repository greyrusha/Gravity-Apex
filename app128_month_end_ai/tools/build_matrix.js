// Builds ../phase2_mapping/AWS_App128_Coverage_Matrix_v1.md / .json from the Excel workbook + tested coverage data.
const fs = require('fs');
const readXlsx = require('./xlsx.js');
const path = require('path');
const ROOT = path.join(__dirname, '..');
const bl = readXlsx(path.join(ROOT, 'requirements', 'Period Close Blockers.xlsx'));

const MODULE_SHEETS = [
  ['AP', 'AP', 'Accounts Payable'], ['AR', 'AR', 'Accounts Receivable'], ['Inventory Costing', 'INV', 'Inventory / Costing'],
  ['Fixed Assets', 'FA', 'Fixed Assets'], ['Purchasing', 'PO', 'Purchasing'], ['Cash Management', 'CE', 'Cash Management'],
  ['General Ledger', 'GL', 'General Ledger'], ['Subledger GL Recon', 'REC', 'Subledger-to-GL Reconciliation'], ['Close Process', 'CP', 'Close Process']
];

// ---------- tested evidence (6 Dec 2026, period NOV-2026, read-only, SQLcl APEXQ_AWS -> @ADG) ----------
const EVIDENCE = {
  E1: 'GL readiness (xxme_gl_summary_pkg.get_summary, NOV-2026): US 8 unposted / 0 error / 0 unbalanced; UK 1 / 0 / 0; CH 2 / 0 / 1 unbalanced batch; 0 GL interface rows. 1.96 s.',
  E2: 'GL unposted journals (xxme_gl_unposted_pkg.get_journals, NOV-2026): 11 journals across 3 ledgers. 0.31 s.',
  E3: 'Period status matrix (xxme_period_status_pkg.get_period_matrix, NOV-2026): GL open in all 3 ledgers; Payables closed US/UK, open CH; Receivables and Purchasing closed; Inventory US 32 closed, UK 8 closed, CH 18 closed + 1 open. 0.41 s. DEC-2026: all open.',
  E4: 'Inventory org details (get_inv_org_details, NOV-2026): 0 pending transactions in every org; 35 orgs show "No Period" (US 13, UK 7, CH 15). 4.3 s.',
  E5: 'AP accounting exceptions (xxme_ap_ar_detail_pkg.get_summary, app 200, NOV-2026): 1 row - TEREX CH, Terex Global GmbH, AP_INVOICES, UNPROCESSED EVENT, 1 event, severity RED. 1.27 s.',
  E6: 'AR accounting exceptions (xxme_ap_ar_detail_pkg.get_summary, app 222, NOV-2026): 0 rows. 0.78 s.',
  E7: 'AP holds, current state (xxme_ap_holds_pkg.get_holds): 346 hold rows on 281 invoices. 2.45 s.',
  E8: 'AR unapplied receipts, current state (xxme_ar_unapplied_pkg.get_receipts): 962 rows. 1.65 s.',
  E9: 'FA close status (xxme_fa_close_pkg.get_close_status, NOV-2026, CORPORATE books): 5 books (TX AWP WA, TX SD030 CORP, TX USA CORP, TX UK 120 CORP, TX CH CORP) closed, depreciation run = Y, 0 unaccounted / not final / not transferred events, 0 unposted GL, COMPLETE / MATCHED. 3.43 s.',
  E10: 'Process monitor (xxme_process_monitor_pkg.get_ca_executions): Create Accounting runs for Payables, Receivables, Cost Management, Receiving and Cash Management, with statuses Normal, Warning and Error. 0.56 s. Revaluations NOV-2026: 13 / 19 / 30 rows for 1003 / 5001 / 10001, latest 04-DEC-26. 0.97 s.',
  E11: 'AP trial balance snapshots (xx_ap_trial_balance_snap): 5001 company 120 as of 20-NOV-26 and 30-SEP-26; 1003 company 010 as of 30-SEP-26; none for 10001; none as of 30-NOV-26.',
  E12: 'AR open balance snapshots (xxme_ar_recon_v2_snap): 5001 company 120 for OCT-2026 and SEP-2026; 1003 company 010 for SEP-2026; none for 10001; none for NOV-2026. 6 receivable control accounts configured.',
  E13: 'Inventory reconciliation runs (xxme_inv_recon_run): NOV-2026 runs COMPLETED for 1003, 5001 and 10001 on 06-DEC-26 (runs 266-272); orgs with a close-summary difference: 1 / 1 / 2. Package tolerance 1.00.',
  E14: 'Dashboard (xxme_dashboard_pkg.get_overview_cards, NOV-2026): General Ledger 12 (US 8, UK 1, CH 3); Payables SLA 1 (CH); Receivables SLA 0; Inventory/Cost SLA blank (on demand). 2.5 s.',
  E15: 'Source review: AP/AR exceptions come from XLA events (process status U/I/R/D/E/Z; AP events with status N excluded) classified as Processing/Accounting Error, Accounting Not Final, Not Transferred to GL or Unprocessed Event. GL readiness counts every GL interface row (no error split) and returns future-dated and unverified counts as fixed 0. The process monitor reads only Create Accounting programs (XLAACCPB, CSTCRACC, CSTCRACCRCV) plus revaluations and reversals. No package reads FA mass additions, AR incomplete transactions, AP payment batches, AP distributions without accounting, hold-code accounting flags or GL trial balances.'
};
const NOT_TESTED = [
  'Pages 41/42 (Cost Management SLA and SLA errors): built from an APEX session cache, so they can only be tested inside an APEX session.',
  'Pages 61/62 (inventory pending transaction detail): dynamic SQL that reads APEX session items. The per-org pending count on page 60 was tested instead (E4).',
  'AP and AR reconciliation functions: no snapshot exists for NOV-2026 (E11, E12), so there was nothing to reconcile. Loading a snapshot writes to tables, so it was not done.'
];

// ---------- coverage per Excel ID ----------
// status: COVERED | COVERED_NEEDS_SNAPSHOT | PARTIAL | MISSING | OUT_OF_SCOPE | NOT_APPLICABLE
const C = {
  'AP-01': ['PARTIAL', 'p20 Payables Exceptions; xxme_ap_ar_detail_pkg (app 200)', 'E5,E15', 'Finds invoices whose accounting events are unprocessed or in error. Distributions that never got an accounting event (for example, not validated) are not found.', 'W3'],
  'AP-02': ['PARTIAL', 'p20; xxme_ap_ar_detail_pkg (app 200)', 'E5,E15', 'Same event-based logic for payments. Payments with no accounting event are not found.', 'W3'],
  'AP-03': ['COVERED', 'p20; exception type NOT TRANSFERRED TO GL', 'E5,E15', '', ''],
  'AP-04': ['COVERED', 'p20; exception type UNPROCESSED EVENT', 'E5,E15', 'AP events with event status N are excluded by design.', ''],
  'AP-05': ['MISSING', 'none', 'E15', 'Invoices without distributions are not checked.', 'W3'],
  'AP-06': ['MISSING', 'none', 'E15', 'Unconfirmed payment process requests are not checked.', 'W3'],
  'AP-07': ['PARTIAL', 'p20 (4 fixed exception types)', 'E15', 'There is no catch-all: the status logic must treat any unrecognised exception as a Blocker.', 'P5'],
  'AP-R01': ['MISSING', 'none', 'E15', 'Future-dated payments are not checked.', 'W3'],
  'AP-R02': ['PARTIAL', 'p21 AP Active Holds; xxme_ap_holds_pkg', 'E7,E15', 'Lists all current holds. It has no "Accounting Allowed = No" flag and no period-end date filter.', 'W3'],
  'AP-R03': ['COVERED_NEEDS_SNAPSHOT', 'p22 AP Trial Balance, p24 AP/GL recon; xx_ap_trial_balance_pkg', 'E11', 'Works only when a snapshot exists for the ledger, company and period end. None exists for NOV-2026 or for CH.', 'OPS'],
  'AP-NS': ['COVERED', 'p60 Period Status (Payables row); xxme_period_status_pkg', 'E3', '', ''],
  'AR-01': ['PARTIAL', 'p30 Receivables Exceptions; xxme_ap_ar_detail_pkg (app 222)', 'E6,E15', 'Event-based. Transactions with no accounting event are not found, and Reporting Level / Context is not used.', 'W3'],
  'AR-02': ['MISSING', 'none', 'E15', 'AutoInvoice interface errors are not checked. An ADG-ready SQL exists.', 'W1'],
  'AR-03': ['MISSING', 'none', 'E15', 'Incomplete transactions (not complete, so never accounted) are not checked.', 'W3'],
  'AR-04': ['COVERED_NEEDS_SNAPSHOT', 'p32-34 AR open balance + GL/AR recon; xxme_ar_recon_v2_pkg', 'E12', 'AR-driven recon by receivable account (6 control accounts), not the Blitz "AR Aging to GL" method. Needs a snapshot; none exists for NOV-2026 or for CH.', 'OPS'],
  'AR-R01': ['COVERED', 'p31 AR Unapplied Receipts; xxme_ar_unapplied_pkg', 'E8', 'Current state only.', ''],
  'AR-NS': ['COVERED', 'p60 Period Status (Receivables row)', 'E3', '', ''],
  'INV-01': ['COVERED', 'p60 org details (pending count), p61-62 pending by category', 'E4', 'Per-org detail on p61-62 is built in an APEX session and was not tested directly.', ''],
  'INV-02': ['PARTIAL', 'p41-42 Cost Management SLA; p61 pending WIP costing', 'E15', 'Finds WIP events in error or not transferred, and uncosted WIP. WIP transactions with no accounting at all are not found. Not tested live.', 'W3'],
  'INV-03': ['PARTIAL', 'p41-42 Cost Management SLA; p61 pending receiving; p70 Receiving Create Accounting', 'E10,E15', 'Same limitation for receiving transactions. Not tested live.', 'W3'],
  'INV-04': ['MISSING', 'none', 'E15', 'Pending inventory cost adjustments are not checked. (The landed-cost interface count on p61 is a different thing.)', 'W4'],
  'INV-05': ['NOT_APPLICABLE', '-', '', 'ICP/PII costing is not used at Terex (decided 2026-12-06).', ''],
  'INV-R01': ['MISSING', 'none', '', 'Covered by the Purchasing build (CST Uninvoiced Receipts / Accrual Reconciliation).', 'W2'],
  'INV-R02': ['COVERED_NEEDS_SNAPSHOT', 'p73 Inventory Reconciliation; xxme_inv_recon_pkg', 'E13', 'Needs a reconciliation run for the period (NOV-2026 runs exist). The package tolerance is 1.00, while the Excel default materiality is 0.', ''],
  'INV-NS': ['COVERED', 'p60 org details (status per org)', 'E3,E4', '35 orgs that are not end-dated have no NOV-2026 period (E4). Master org 000 and validation orgs 299, 595, 592 are excluded; the other 31 are Not Assessed for NOV-2026.', ''],
  'FA-01': ['MISSING', 'none', 'E15', 'Unposted mass additions are not checked.', 'W4'],
  'FA-02': ['COVERED', 'p71 FA Close Status (depreciation run per book); xxme_fa_close_pkg', 'E9', 'Default book class is CORPORATE; tax books are only assessed if selected.', ''],
  'FA-03': ['PARTIAL', 'p71-72 FA-SLA-GL bridge', 'E9', 'Compares depreciation expense (FA vs SLA vs GL). Cost and reserve balances are not compared to GL.', 'W4'],
  'FA-R01': ['PARTIAL', 'p71 (unaccounted / not final / not transferred FA events)', 'E9', 'Finds unaccounted FA events. Pending additions, adjustments or retirements that are not yet processed are not found.', 'W4'],
  'FA-NS': ['MISSING', 'none', '', 'Until FA-01 is built, the FA gate is Not Assessed under this rule.', 'W4'],
  'PO-01': ['MISSING', 'none', '', 'No accrual reconciliation report. Exact Blitz SQL exists.', 'W2'],
  'PO-02': ['MISSING', 'none', '', 'No uninvoiced receipts report. Exact Blitz SQL exists.', 'W2'],
  'PO-03': ['MISSING', 'none', '', 'No accrual snapshot freshness check.', 'W2'],
  'PO-R01': ['COVERED', 'p60 Period Status (Purchasing row)', 'E3', '', ''],
  'PO-R02': ['MISSING', 'none', '', 'Review only. Exact Blitz SQL exists.', 'W2'],
  'CE-01': ['OUT_OF_SCOPE', '-', '', 'Cash Management is out of scope for now (decided 2026-12-06).', 'DEFERRED'],
  'CE-02': ['OUT_OF_SCOPE', '-', '', 'Cash Management is out of scope for now.', 'DEFERRED'],
  'CE-R01': ['OUT_OF_SCOPE', '-', '', 'Cash Management is out of scope for now.', 'DEFERRED'],
  'GL-01': ['COVERED', 'p60 Period Status (AP, AR, PO, INV rows); FA via p71', 'E3,E9', 'NOV-2026 would block GL close today: Payables open in CH and 1 CH inventory org open.', ''],
  'GL-02': ['COVERED', 'p10 GL Readiness, p11 Unposted Journals', 'E1,E2', 'The package labels unposted journals AMBER. Under the Excel rule (conflict C3) they are Blockers, so the status logic must apply Excel.', 'P5'],
  'GL-03': ['PARTIAL', 'p10 GL Readiness (error-status headers, unbalanced batches, interface rows)', 'E1,E15', 'Error journals and unbalanced batches are found. GL interface rows are counted without an error split, so Journal Import errors can\'t be told apart.', 'W3'],
  'GL-04': ['MISSING', 'none', 'E15', 'No trial balance / suspense check. Exact Blitz SQL exists.', 'W1'],
  'GL-R01': ['PARTIAL', 'p70 Most Recent Revaluations', 'E10', 'Revaluation runs are shown. Translation is not checked.', 'W3'],
  'REC-01': ['COVERED_NEEDS_SNAPSHOT', 'p22/p24 AP/GL reconciliation', 'E11', 'Same as AP-R03: needs a period-end snapshot for each ledger and company.', 'OPS'],
  'REC-02': ['COVERED_NEEDS_SNAPSHOT', 'p32-34 GL/AR reconciliation', 'E12', 'Same as AR-04.', 'OPS'],
  'REC-03': ['COVERED_NEEDS_SNAPSHOT', 'p73 Inventory Reconciliation', 'E13', 'Needs a run for the period. Tolerance 1.00 vs Excel materiality 0.', ''],
  'REC-04': ['PARTIAL', 'p71-72 FA bridge (depreciation expense only)', 'E9', 'Cost and reserve balances are not tied to GL.', 'W4'],
  'REC-NS': ['PARTIAL', 'AR control-account list (6 accounts); AP liability accounts from invoices; inventory own mapping', 'E12', 'There is no single governed control-account mapping or materiality setup across modules.', 'W4'],
  'CP-01': ['PARTIAL', 'p70 Create Accounting Executions', 'E10,E15', 'Errors are visible for Create Accounting programs only. Transfer to GL, Journal Import, Posting, Cost Manager, Depreciation and AutoInvoice are not covered.', 'W1'],
  'CP-02': ['MISSING', 'none', 'E15', 'Pending / Inactive requests with no manager are not checked.', 'W1'],
  'CP-R01': ['PARTIAL', 'p70 Create Accounting Executions', 'E10', 'Warnings are visible for Create Accounting programs only.', 'W1'],
  'CP-R02': ['PARTIAL', 'p70 (run minutes for Create Accounting)', 'E10', 'Run time is shown, but there is no "abnormally long" baseline and only Create Accounting is covered.', 'W1']
};
const WAVES = {
  W1: 'Wave 1 - blockers with SQL ready', W2: 'Wave 2 - Purchasing', W3: 'Wave 3 - complete the partials',
  W4: 'Wave 4 - build from scratch', P5: 'Phase 5 - status logic', OPS: 'Close operations - load period-end snapshots', DEFERRED: 'Deferred (Cash Management)'
};
const STATUS_LABEL = {
  COVERED: 'Covered', COVERED_NEEDS_SNAPSHOT: 'Covered (needs snapshot/run)', PARTIAL: 'Partial', MISSING: 'Missing',
  OUT_OF_SCOPE: 'Out of scope for now', NOT_APPLICABLE: 'N/A'
};

const rows = [];
for (const [sheet, code, modName] of MODULE_SHEETS) {
  const s = bl[sheet];
  for (const r of Object.keys(s).map(Number).sort((a, b) => a - b)) {
    const v = s[r];
    if (r < 6 || !v.A) continue;
    const cov = C[v.A];
    if (!cov) throw new Error('No coverage for ' + v.A);
    rows.push({
      excel_id: v.A, module_code: code, module: modName, classification: v.B, condition: v.C, evidence_rule: v.D,
      source_reports: v.E, remediation: v.F || '', timing: v.G || '', excel_notes: v.H || '',
      status: cov[0], app128_capability: cov[1], test_evidence: cov[2] ? cov[2].split(',') : [], gap_note: cov[3], route: cov[4] || ''
    });
  }
}
if (rows.length !== 52) throw new Error('Expected 52 rows, got ' + rows.length);
for (const k of Object.keys(C)) if (!rows.find(r => r.excel_id === k)) throw new Error('Unused coverage key ' + k);

const statuses = Object.keys(STATUS_LABEL);
const summary = MODULE_SHEETS.map(([, code, name]) => {
  const o = { module_code: code, module: name, total: 0 };
  for (const st of statuses) o[st] = 0;
  for (const r of rows.filter(x => x.module_code === code)) { o.total++; o[r.status]++; }
  return o;
});
const totals = { module: 'Total', total: rows.length };
for (const st of statuses) totals[st] = rows.filter(r => r.status === st).length;

const FINDINGS = [
  ['F1', 'AP and AR reconciliation snapshots are out of date', 'There is no AP or AR snapshot for NOV-2026. TEREX CH (10001) has never been loaded, and each snapshot covers a single company segment. Until period-end snapshots are loaded for every ledger and company, REC-01, REC-02, AP-R03 and AR-04 are Not Assessed. Loading snapshots needs to become a close step or a scheduled job.'],
  ['F2', '35 inventory organizations have no NOV-2026 accounting period', 'US 13, UK 7, CH 15. They are inventory-enabled orgs mapped to the ledger and not end-dated in HR (the package already skips end-dated orgs). They just have no org_acct_periods row for NOV-2026. **Decided 2026-12-06:** the master item org (000) and the item validation orgs (299, 595, 592) are excluded from scope. The other 31 (US 11, UK 6, CH 14) stay in scope, so with no NOV-2026 period they are Not Assessed (INV-NS) until a period is opened or they are excluded.'],
  ['F3', 'App 128 severity labels differ from the Excel rules', 'GL readiness labels unposted journals AMBER, but Excel GL-02 makes them Blockers. AP/AR exceptions use RED/AMBER, but Excel makes all four event types Blockers. Module status has to be computed from the Excel rules (phase 5), not taken from the package labels.'],
  ['F4', 'GL readiness can\'t isolate Journal Import errors', 'The package counts every GL interface row and returns future-dated and unverified counts as fixed 0.'],
  ['F5', 'Inventory reconciliation tolerance is 1.00', 'xxme_inv_recon_pkg uses a tolerance of 1.00. The Excel default materiality is 0 unless agreed. This needs a decision when materiality is set.'],
  ['F6', 'The period status matrix returns HTML', 'AI tools should read the structured functions (get_statuses, get_inv_org_details), not the HTML matrix cells.'],
  ['F7', 'NOV-2026 is a useful live test case', 'GL is open with 11 unposted journals and 1 unbalanced batch in CH. Payables is still open in CH with 1 unprocessed event. 1 CH inventory organization is still open. FA is closed and matched in all 5 corporate books.']
];

const json = {
  title: 'App 128 - Excel close requirements coverage matrix', version: 'v1', generated: new Date().toISOString(),
  basis: 'Read-only tests on 6 Dec 2026 for period NOV-2026, ledgers 1003 / 5001 / 10001, SQLcl connection APEXQ_AWS, EBS via @ADG. No DML or DDL was run. Snapshot-loading procedures were not called.',
  decisions_applied: ['Excel wins over app 120 on conflicts (review later)', 'FA and Purchasing in scope; Cash Management out for now', 'INV-05 N/A (no ICP/PII costing)', 'Master item org 000 and item validation orgs 299, 595, 592 excluded from the inventory close'],
  status_codes: STATUS_LABEL, build_routes: WAVES, summary, totals, findings: FINDINGS.map(([id, title, text]) => ({ id, title, text })),
  evidence: EVIDENCE, not_tested: NOT_TESTED, rows
};
fs.writeFileSync(path.join(ROOT, 'phase2_mapping', 'AWS_App128_Coverage_Matrix_v1.json'), JSON.stringify(json, null, 2));

// ---------- markdown ----------
const esc = s => String(s || '').replace(/\|/g, '/');
let md = '';
md += '# App 128 — Excel close requirements coverage matrix (v1)\n\n';
md += '**Date:** 2026-12-06 · **Roadmap phase:** 2 (report mapping) · **Companion:** `AWS_App128_Coverage_Matrix_v1.json`\n\n';
md += '**How this was tested:** ' + json.basis + '\n\n';
md += 'Each of the 52 Excel close events is checked against what app 128 actually detects today. Wherever possible the status comes from a live read-only run; otherwise it comes from reading the package source (E15).\n\n';
md += '## Summary by module\n\n| Module | Events | Covered | Covered (needs snapshot/run) | Partial | Missing | Out of scope | N/A |\n|---|---:|---:|---:|---:|---:|---:|---:|\n';
for (const o of summary.concat([totals])) md += `| ${o.module} | ${o.total} | ${o.COVERED} | ${o.COVERED_NEEDS_SNAPSHOT} | ${o.PARTIAL} | ${o.MISSING} | ${o.OUT_OF_SCOPE} | ${o.NOT_APPLICABLE} |\n`;
md += '\n## Findings\n\n';
for (const [id, title, text] of FINDINGS) md += `- **${id}. ${title}.** ${text}\n`;
md += '\n## Coverage by Excel event\n\n| Excel ID | Class | Condition | App 128 capability | Status | Evidence | Gap / note | Route |\n|---|---|---|---|---|---|---|---|\n';
for (const r of rows) md += `| ${r.excel_id} | ${esc(r.classification)} | ${esc(r.condition)} | ${esc(r.app128_capability)} | **${STATUS_LABEL[r.status]}** | ${r.test_evidence.join(', ')} | ${esc(r.gap_note)} | ${r.route ? esc(WAVES[r.route]) : ''} |\n`;
md += '\n## Build route for gaps\n\n';
for (const w of Object.keys(WAVES)) {
  const ids = rows.filter(r => r.route === w).map(r => r.excel_id);
  if (ids.length) md += `- **${WAVES[w]}:** ${ids.join(', ')}\n`;
}
md += '\n## Test evidence\n\n';
for (const [k, v] of Object.entries(EVIDENCE)) md += `- **${k}.** ${v}\n`;
md += '\n## Not tested, and why\n\n';
for (const t of NOT_TESTED) md += `- ${t}\n`;
md += '\n## Status codes\n\n';
md += '- **Covered:** app 128 detects the condition, and it was confirmed by a live run or the source.\n';
md += '- **Covered (needs snapshot/run):** detected only after a snapshot or reconciliation run is loaded for the period. With no load, the result is Not Assessed.\n';
md += '- **Partial:** part of the condition is detected, or the classification differs from Excel.\n';
md += '- **Missing:** not detected at all, so the result is Not Assessed until it is built.\n';
md += '- **Out of scope for now / N/A:** per the 2026-12-06 decisions.\n';
fs.writeFileSync(path.join(ROOT, 'phase2_mapping', 'AWS_App128_Coverage_Matrix_v1.md'), md);
console.log(JSON.stringify(totals));
console.log(summary.map(o => o.module_code + ' ' + statuses.map(s => o[s]).join('/')).join('\n'));

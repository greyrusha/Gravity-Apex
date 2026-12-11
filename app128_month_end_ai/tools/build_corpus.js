// Builds ../phase1_knowledge/AWS_App128_Knowledge_Corpus_v2.md / .json
// Sources: the two Excel workbooks, App120_Knowledge_Corpus_data.json, AWS_App128_Coverage_Matrix_v1.json
const fs = require('fs');
const readXlsx = require('./xlsx.js');
const path = require('path');
const ROOT = path.join(__dirname, '..');
const bl = readXlsx(path.join(ROOT, 'requirements', 'Period Close Blockers.xlsx'));
const sq = readXlsx(path.join(ROOT, 'requirements', 'Period Close Sequence.xlsx'));
const a120 = JSON.parse(fs.readFileSync(path.join(ROOT, 'reference', 'App120_Knowledge_Corpus_data.json'), 'utf8')).effective_items;
const matrix = JSON.parse(fs.readFileSync(path.join(ROOT, 'phase2_mapping', 'AWS_App128_Coverage_Matrix_v1.json'), 'utf8'));
const byId = Object.fromEntries(a120.map(i => [i.item_id, i]));

const items = [];
const add = o => items.push(Object.assign({ status: 'ACTIVE', mandatory: 'N', excel_ids: [], conflict_ids: [], app120_item_id: null }, o));

// ---------------- 1. Excel close events (52) ----------------
const MODS = [['AP', 'AP', 'Accounts Payable'], ['AR', 'AR', 'Accounts Receivable'], ['Inventory Costing', 'INV', 'Inventory / Costing'],
  ['Fixed Assets', 'FA', 'Fixed Assets'], ['Purchasing', 'PO', 'Purchasing'], ['Cash Management', 'CE', 'Cash Management'],
  ['General Ledger', 'GL', 'General Ledger'], ['Subledger GL Recon', 'REC', 'Subledger-to-GL Reconciliation'], ['Close Process', 'CP', 'Close Process']];
const effect = c => /^Blocker/i.test(c) ? 'Makes the module Red.' : /^(Review|Watch)/i.test(c) ? 'Can make the module Amber; not Red by itself.' : /^Not Assessed/i.test(c) ? 'Module is Not Assessed, never Green.' : '';
for (const [sheet, code, name] of MODS) {
  const s = bl[sheet];
  const scope = (s[2] && s[2].A) || '';
  for (const r of Object.keys(s).map(Number).sort((a, b) => a - b)) {
    const v = s[r];
    if (r < 6 || !v.A) continue;
    let status = 'ACTIVE', scopeNote = '';
    if (code === 'CE') { status = 'OUT_OF_SCOPE'; scopeNote = ' Status: Cash Management is out of scope for the current close assessment; report it as N/A, not Green.'; }
    if (v.A === 'INV-05') { status = 'NOT_APPLICABLE'; scopeNote = ' Status: not applicable at Terex (ICP/PII costing is not used); report N/A.'; }
    const text = `${v.A} (${name}) — ${v.B}. ${status === "ACTIVE" ? effect(v.B) : ""} Condition: ${v.C}. When it applies: ${v.D} Source report: ${v.E}. Remediation: ${v.F || '-'}${v.G ? ' Timing: ' + v.G + '.' : ''}${v.H ? ' Note: ' + v.H : ''} ${scope}${scopeNote}`;
    add({ item_key: 'EXCEL:' + v.A, title: `${v.A} ${v.C}`, module: code, knowledge_type: 'CLOSE_EVENT', source: 'EXCEL_BLOCKERS', excel_ids: [v.A], status, mandatory: 'Y', text: text.replace(/\.\./g, '.').replace(/\s+/g, ' ').trim() });
  }
}

// ---------------- 2. Close sequence steps (16) ----------------
const modCode = m => ({ 'All': 'ALL', 'Close Process': 'CP', 'Accounts Payable': 'AP', 'Accounts Receivable': 'AR', 'Inventory / Costing': 'INV', 'Fixed Assets': 'FA', 'Purchasing': 'PO', 'Cash Management': 'CE', 'Subledger-to-GL': 'REC', 'General Ledger': 'GL' }[m] || m);
const cs = sq['Close Sequence'];
for (const r of Object.keys(cs).map(Number).sort((a, b) => a - b)) {
  const v = cs[r];
  if (r < 6 || !v.A) continue;
  const oos = v.C === 'Cash Management';
  const text = `Close step ${v.A} of 16 — ${v.B} — ${v.C}: ${v.D}.${v.E ? ' Depends on step(s) ' + v.E + '.' : ''} Scope / reports: ${v.F}. Entry criteria: ${v.G}. Exit / completion: ${v.H}. Owner: ${v.I}. Evidence to retain: ${v.J}.${v.N ? ' Note: ' + v.N + '.' : ''}${oos ? ' Status: Cash Management is out of scope for now; mark this step N/A.' : ''}`;
  add({ item_key: 'STEP:' + v.A, title: `Close step ${v.A}: ${v.D}`, module: modCode(v.C), knowledge_type: 'CLOSE_STEP', source: 'EXCEL_SEQUENCE', status: oos ? 'OUT_OF_SCOPE' : 'ACTIVE', mandatory: 'Y', text: text.replace(/\.\./g, '.').replace(/\s+/g, ' ') });
}

// ---------------- 3. Module gates (9) ----------------
const gateCode = { 'AP': 'AP', 'AR': 'AR', 'Inventory / Costing': 'INV', 'Fixed Assets': 'FA', 'Purchasing': 'PO', 'Cash Management': 'CE', 'Subledger GL Recon': 'REC', 'General Ledger': 'GL', 'Close Process': 'CP' };
const mg = sq['Module Gates'];
for (const r of Object.keys(mg).map(Number).sort((a, b) => a - b)) {
  const v = mg[r];
  if (r < 6 || !v.A) continue;
  const code = gateCode[v.A];
  const oos = code === 'CE';
  const text = `Module gate — ${v.A}: Ready only when its evidence is complete. Primary evidence: ${v.B}. Exit criteria: ${v.C} Blocked when: ${v.E}. Evidence recorded in: ${v.D}. Any Blocker means not Ready; missing report or access means Not Assessed.${oos ? ' Status: out of scope for now; report N/A.' : ''}`;
  add({ item_key: 'GATE:' + code, title: `Module gate: ${v.A}`, module: code, knowledge_type: 'MODULE_GATE', source: 'EXCEL_SEQUENCE', status: oos ? 'OUT_OF_SCOPE' : 'ACTIVE', mandatory: 'Y', text: text.replace(/\.\./g, '.').replace(/\s+/g, ' ') });
}

// ---------------- 4. Scope inputs (1) ----------------
{
  const si = sq['Scope & Inputs'];
  const parts = [];
  for (const r of Object.keys(si).map(Number).sort((a, b) => a - b)) {
    const v = si[r];
    if (r < 6 || !v.A) continue;
    parts.push(`${v.A}${v.B ? ' = ' + v.B : ''} (${v.C}${v.D ? '; ' + v.D : ''})`);
  }
  add({ item_key: 'EXCEL:SCOPE_INPUTS', title: 'Close scope inputs', module: 'ALL', knowledge_type: 'SCOPE_POLICY', source: 'EXCEL_SEQUENCE', mandatory: 'Y',
    text: 'Before starting the close sequence, capture these inputs: ' + parts.join('; ') + '. Cash Management (bank accounts) is out of scope for now.' });
}

// ---------------- 5. Combined global policies (new) ----------------
const G = [
  ['POLICY:MODULE_STATUS', 'Module status: Red, Amber, Green, Not Assessed, N/A', ['C1', 'C6'],
    'Each close module gets one status for the selected scope. Red: at least one Blocker. Amber: Review items only. Green: no Blocker and every required check complete. Not Assessed: a required report, data, access or snapshot is missing, or the check is not built yet. N/A: the module or check is out of scope (Cash Management for now; ICP/PII cost adjustments, which Terex does not use). Not Assessed is never reported as Green. Statuses are per module and per scope (ledger, operating unit, inventory organization, asset book).'],
  ['POLICY:NOT_ASSESSED', 'Not Assessed: missing evidence is never Green', ['C6'],
    'If a required check cannot be run, the result is Not Assessed. That covers: the report is not built yet; the responsibility cannot see an operating unit, organization or book; a snapshot or reconciliation run is older than the period end; or the source failed, is queued or is partial. Name what is missing and what would make it assessable. An inaccessible scope can return no rows and look like a false Green, so no rows is not proof of no problems unless access is confirmed.'],
  ['POLICY:BLOCKER_MEANING', 'What a Blocker means', [],
    'A Blocker is a close-readiness classification from the period-close rules. It does not always mean Oracle will technically prevent the period close. Review items do not make a module Red by themselves. Watch items are tracked like Review items.'],
  ['POLICY:CLOSE_SCOPE', 'Close scope by module', [],
    'Close scope is ledger plus period (EBS period name, for example NOV-2026). AP and AR are assessed by operating unit or ledger and period. Inventory/Costing is assessed per inventory organization. The master item organization (000) and the item validation organizations (299, 595, 592) are not part of the inventory close and are excluded. Fixed Assets is assessed per asset book and that book\'s own period. Purchasing is assessed per operating unit and period. Subledger-to-GL reconciliation is per ledger and period. The working ledgers are TEREX US (1003, USD), TEREX UK 120 (5001, GBP) and TEREX CH (10001, EUR). Cash Management is out of scope for now. Payroll is excluded.'],
  ['POLICY:THRESHOLDS', 'Default thresholds and materiality', [],
    'Purchasing defaults: net accrual variance above 1,000 is a Blocker; uninvoiced receipt lines older than 30 days and above 100 per line are a Blocker. Subledger-to-GL reconciliation materiality defaults to 0 unless a tolerance has been agreed. Thresholds are editable, and every answer that applies one must state the threshold used.'],
  ['POLICY:CLOSE_ORDER', 'Close order', [],
    'Close order: capture scope (step 1) and verify access (2); run the close-process health check (3); assess and clear AP, AR and Inventory/Costing in parallel (4-6), Fixed Assets per book (7) and Purchasing (8); Cash Management (9) is out of scope for now; reconcile subledgers to GL (10) and clear variances (11); refresh close-process health (12); assess, clear and close the GL (13-15); save evidence and sign off (16). Do not start the GL close until prerequisite module gates are Green or Complete and subledger periods are closed.'],
  ['POLICY:EVIDENCE_RECORD', 'Close evidence to keep', [],
    'For each check, record the report or page used, the request ID where there is one, the review date and the owner. After remediation, re-run the relevant check and keep the final output for the close pack.'],
  ['POLICY:AR_RECON_METHOD', 'AR to GL reconciliation method', [],
    'The close rules reconcile AR to GL with AR Aging to GL Reconciliation, always with Period From = the first period of the financial year. If that report is missing, AR to GL Reconciliation is the fallback, but it ties only the period\'s Receivables activity. App 128 reconciles AR to GL from its AR open-balance snapshot by receivable control account. Say which method produced a figure.'],
  ['POLICY:FA_SCOPE', 'Fixed Assets is assessed per book', [],
    'Fixed Assets readiness is per asset book and the book\'s own period. It is not assessed through the inventory or subledger accounting period status. A book that is not named in scope is not assessed.'],
  ['POLICY:STATUS_SOURCE', 'Where module status comes from', ['C3', 'C5'],
    'Module statuses follow the Excel close rules. Severity labels inside individual reports (for example a report that labels unposted journals AMBER) do not change the close classification: apply the rule for the Excel event. When the application returns a computed module status, use it as given and explain the reasons.']
];
for (const [key, title, cids, text] of G) add({ item_key: key, title, module: 'ALL', knowledge_type: 'POLICY', source: 'COMBINED_POLICY', mandatory: 'Y', conflict_ids: cids, text });

// ---------------- 6. App 120 items: keep / revise / retire ----------------
const KEEP = [11, 12, 19, 46, 221, 229, 230, 232];
const REVISE = {
  2: ['Keep close modules and counts separate', 'ALL', [], [],
    'Treat each close module separately: General Ledger, Payables, Receivables, Inventory/Costing, Fixed Assets, Purchasing, Subledger-to-GL reconciliation and the close-process monitor (and Cash Management when it is in scope). Never combine counts from different modules into one blocker, exception or severity total. Preserve module, ledger, period and scope labels (operating unit, inventory organization, asset book). Compare modules side by side only when the user asks.'],
  14: ['Unposted General Ledger journals for the period', 'GL', ['GL-02'], ['C3'],
    'Scope: selected accounting period. Classification: Blocker (GL-02). Journals for the period that are still unposted are a close Blocker, even when a report labels them for review. Remediation: run Posting; load adjusting or top-side entries through journal upload and then post them. Future-dated journals are not counted.'],
  15: ['General Ledger interface backlog and Journal Import errors', 'GL', ['GL-03'], [],
    'Scope: selected accounting period. GL interface rows with an import error are a Blocker (GL-03, Journal Import errors): fix the cause and re-import. Interface rows without a proven error are a readiness backlog to review. The current GL readiness count includes every interface row, so an error cannot be proven from the count alone.'],
  17: ['Payables invoice holds', 'AP', ['AP-R02'], ['C4'],
    'Scope: current operational state. AP invoice holds whose hold code does not allow accounting, on invoices dated on or before the period end, are a Review item (AP-R02) and can make AP Amber. Payment-only holds and other holds do not drive the close verdict. Invoice holds do not generally block the period close. Always state that hold data is current state.'],
  18: ['Unapplied or unidentified Receivables receipts', 'AR', ['AR-R01'], ['C4'],
    'Scope: current operational state. Unapplied or unidentified receipts are a Review item for AR (AR-R01) and can make AR Amber. Apply them, but they are not a close Blocker by themselves. Always state that receipt data is current state, not selected-period evidence.'],
  223: ['Factual tool routing', 'ALL', [], [],
    'Use the smallest set of tools that answers the question. One module\'s readiness uses that module\'s tools. A broad close question uses period status, GL readiness, AP and AR accounting exceptions, inventory, fixed assets, close-process and reconciliation tools, plus the module status result. Use an existing reconciliation snapshot or run for the period before starting a new one, and use exact summary totals for reconciliation totals. Current AP holds and AR unapplied receipts are used for the Review checks (AP-R02, AR-R01) or when asked. For rules and definitions, search the close knowledge. When no tool covers a check, report it as Not Assessed.'],
  224: ['AP and AR unresolved accounting events', 'AP_AR', ['AP-01', 'AP-02', 'AP-03', 'AP-04', 'AR-01'], ['C1', 'C5'],
    'For the selected accounting period, every unresolved Payables or Receivables accounting event (processing or accounting error, accounting not final, not transferred to GL, or unprocessed) is a close Blocker in its own module (AP-01 to AP-04, AR-01) and makes that module Red. Keep Payables and Receivables counts separate and preserve ledger and operating-unit counts. Use the accounting event date for earliest date, latest date and age. Age may order the investigation but never downgrades a Blocker. A report\'s own RED or AMBER severity label does not override this rule.'],
  225: ['General Ledger readiness interpretation', 'GL', ['GL-01', 'GL-02', 'GL-03', 'GL-04', 'GL-R01'], ['C1', 'C3'],
    'For the selected ledger and period, these are Blockers: subledger periods still open (GL-01), unposted journals for the period (GL-02), journals in error status, Journal Import errors and unbalanced batches due for posting (GL-03), and an out-of-balance trial balance or suspense balance (GL-04). Untranslated or unrevalued foreign-currency balances are Review (GL-R01). GL interface rows with no proven error and future-dated unposted journals are not Blockers. Preserve each returned category exactly, and never call an unverified batch unbalanced.'],
  226: ['Inventory and Cost Management are part of the close', 'INV', ['INV-01', 'INV-02', 'INV-03', 'INV-04', 'INV-NS'], ['C2'],
    'Inventory and Cost Management are part of the close. They are assessed per inventory organization and period, because each organization keeps its own period. An organization is Green only when it has no pending material or interface transactions, no missing WIP or receiving accounting and no pending cost adjustments (INV-01 to INV-04). An organization the user cannot access, or whose period status cannot be confirmed, is Not Assessed (INV-NS). Report the result per organization and do not roll organizations into one count unless asked.'],
  227: ['Current AP holds and AR unapplied receipts', 'AP_AR', ['AP-R02', 'AR-R01'], ['C4'],
    'Current AP invoice holds and current AR unapplied or unidentified receipts are current-state data, not selected-period evidence, and they do not block the close by themselves. Two cases are Review items that can make the module Amber: holds that do not allow accounting on invoices dated on or before the period end (AP-R02), and unapplied or unidentified receipts (AR-R01). Other holds, such as payment-only holds, do not drive the close verdict. Always state that these figures are current state.'],
  228: ['Authoritative reconciliation totals and formulas', 'REC', ['REC-01', 'REC-02', 'REC-03', 'REC-04'], [],
    'For subledger-to-GL reconciliation totals, use the exact summary the reconciliation report shows. Never total rounded detail rows or substitute a broader snapshot total. AP variance = AP open accounted balance minus GL closing balance. AR: GL period net = Receivables + revaluation + non-Receivables activity; GL ending = GL beginning + period net; variance = AR open accounted balance minus GL ending. Amounts not transferred to GL are a timing diagnostic, not part of the variance. A missing GL balance is unknown, not zero. A variance above the agreed materiality is a Blocker (REC-01 to REC-04); default materiality is 0. A reconciliation with no snapshot or run for the period end is Not Assessed.'],
  231: ['Executive close summary', 'ALL', [], ['C1', 'C2', 'C4'],
    'A broad or executive close answer reports each module gate separately: AP, AR, Inventory/Costing (per organization), Fixed Assets (per book), Purchasing, Subledger-to-GL reconciliation, General Ledger and the close-process monitor. For each, give Red, Amber, Green or Not Assessed, the reason, and the ledger, period and data freshness. Lead with Blockers, then Review items, then Not Assessed checks. Never rank ledgers across modules or add counts from different modules. State that Cash Management is not part of the close assessment at present and that payroll is out of scope.']
};
const RETIRE = {
  1: 'Older version of item 221 (kept).', 3: 'Older version of item 231 (revised).', 4: 'Older version of item 225 (revised).',
  5: 'Conflict C5: RED/AMBER split of AP/AR events replaced by item 224 (revised).', 6: 'Conflict C2: replaced by item 226 (revised).',
  7: 'Duplicate of item 228 (revised).', 8: 'Duplicate of item 229 (kept).', 9: 'Duplicate of item 230 (kept).', 10: 'Duplicate of item 232 (kept).',
  13: 'Conflict C5: merged into item 224 (revised).', 16: 'Conflict C5: merged into item 224 (revised).'
};
const TOOL_REPLACE = {
  20: 'TOOL:AP_AGING', 21: 'TOOL:AP_AGING', 29: 'TOOL:AP_AGING', 30: 'TOOL:AP_AGING', 22: 'TOOL:APAR_EXCEPTIONS',
  23: 'TOOL:AP_GL_RECON', 24: 'TOOL:AP_GL_RECON', 25: 'TOOL:AP_GL_RECON', 26: 'TOOL:AP_GL_RECON', 27: 'TOOL:AP_SNAPSHOT', 28: 'TOOL:AP_SNAPSHOT',
  31: 'TOOL:AR_AGING', 32: 'TOOL:AR_AGING', 33: 'TOOL:AR_GL_RECON', 34: 'TOOL:AR_GL_RECON', 35: 'TOOL:AR_GL_RECON', 36: 'TOOL:AR_GL_RECON',
  37: 'TOOL:AR_GL_RECON', 38: 'TOOL:AR_GL_RECON', 39: 'TOOL:AR_SNAPSHOT', 40: 'TOOL:PERIOD_STATUS', 41: 'TOOL:AP_HOLDS', 42: 'TOOL:AR_UNAPPLIED',
  43: 'TOOL:GL_READINESS', 44: 'TOOL:CLOSE_KNOWLEDGE', 45: 'UAI:RECONCILIATION_TOTALS'
};
const disposition = [];
for (const it of a120) {
  const id = it.item_id;
  let d, reason, newKey = it.source_key;
  if (KEEP.includes(id)) { d = 'KEEP'; reason = 'Compatible with the Excel rules.'; }
  else if (REVISE[id]) { d = 'REVISE'; reason = REVISE[id][3].length ? 'Conflict ' + REVISE[id][3].join(', ') + ': rewritten to the Excel rule.' : 'Rewritten for app 128 scope and modules.'; }
  else if (RETIRE[id]) { d = 'RETIRE'; reason = RETIRE[id]; newKey = ''; }
  else if (TOOL_REPLACE[id]) { d = 'RETIRE'; reason = 'App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description ' + TOOL_REPLACE[id] + '.'; newKey = TOOL_REPLACE[id]; }
  else throw new Error('No disposition for app 120 item ' + id);
  disposition.push({ app120_item_id: id, source_key: it.source_key, title: it.title, domain: it.domain_name, type: it.knowledge_type, disposition: d, reason, v2_item_key: newKey });
  if (d === 'KEEP') add({ item_key: it.source_key, title: it.title, module: it.domain_name === 'CROSS_MODULE' || it.domain_name === 'MONTH_END' ? 'ALL' : it.domain_name, knowledge_type: it.knowledge_type, source: 'APP120_KEPT', app120_item_id: id, mandatory: it.is_mandatory || 'N', text: it.content });
  if (d === 'REVISE') { const [title, mod, xids, cids, text] = REVISE[id]; add({ item_key: it.source_key, title, module: mod, knowledge_type: it.knowledge_type, source: 'APP120_REVISED', app120_item_id: id, excel_ids: xids, conflict_ids: cids, mandatory: 'Y', text, review_flag: cids.length ? 'Excel wins; flagged for later review' : '' }); }
}
if (disposition.length !== 57) throw new Error('Expected 57 app 120 items');

// ---------------- 7. App 128 tool descriptions ----------------
const T = [
  ['TOOL:GL_READINESS', 'GL', ['GL-02', 'GL-03'], 'p10 GL Readiness — xxme_gl_summary_pkg.get_summary(period, db_link)',
    'Returns one row per ledger (1003, 5001, 10001) for the period: GL period status, unposted journal count, error-status journal count, unbalanced batch count, GL interface row count, earliest and latest unposted date, the package readiness label and a refresh timestamp. The package labels unposted journals AMBER; under the close rules they are Blockers (GL-02). The interface count includes every row, not only errors. Future-dated and unverified counts are currently always 0. Tested NOV-2026: 2 s.'],
  ['TOOL:GL_UNPOSTED', 'GL', ['GL-02'], 'p11 Unposted Journals — xxme_gl_unposted_pkg.get_journals(period, db_link)',
    'Returns one row per unposted journal for the period: ledger, batch, journal name, source, category, effective date, batch balance status, entered and accounted debits and credits, and severity. Use it for journal-level detail behind GL-02 and GL-03. Tested NOV-2026: 11 journals, 0.3 s.'],
  ['TOOL:PERIOD_STATUS', 'ALL', ['GL-01', 'AP-NS', 'AR-NS', 'PO-R01', 'INV-NS'], 'p60 Period Status — xxme_period_status_pkg.get_statuses / get_period_matrix / get_inv_org_details',
    'Returns the period status (Open, Closed, Future, Never Opened, Permanently Closed) for General Ledger, Payables, Receivables and Purchasing per ledger, and per inventory organization with its pending transaction count. A month offset selects the period (0 = current month, -1 = previous). Use it for GL-01 (subledger periods still open) and for the period-status Not Assessed checks. The matrix function returns HTML for display, so read the structured functions. Fixed Assets periods come from the FA close tool. Tested NOV-2026: under 1 s for the matrix, 4 s for the org details.'],
  ['TOOL:APAR_EXCEPTIONS', 'AP_AR', ['AP-01', 'AP-02', 'AP-03', 'AP-04', 'AR-01'], 'p20 / p30 Accounting Exceptions — xxme_ap_ar_detail_pkg.get_summary(application_id 200 or 222, period, db_link)',
    'Returns Payables (200) or Receivables (222) accounting-event exceptions for the period, per ledger, operating unit and entity: exception type (Processing/Accounting Error, Accounting Not Final, Not Transferred to GL, Unprocessed Event), event count, transaction count, earliest and latest date, oldest age and the package severity. All four types are Blockers under the close rules. Transactions that never got an accounting event are not included. Pages 20 and 30 show a session-cached copy. Tested NOV-2026: AP 1 CH unprocessed event, AR 0, about 1 s each.'],
  ['TOOL:AP_HOLDS', 'AP', ['AP-R02'], 'p21 AP Active Holds — xxme_ap_holds_pkg.get_holds(db_link)',
    'Current-state AP invoice holds: ledger, operating unit, invoice, supplier, dates, amounts, outstanding amount, hold code, reason, hold age and severity. Not tied to the selected period. It does not yet return whether the hold code allows accounting, so it can support AP-R02 only partly. Deduplicate invoices before totaling outstanding amounts. Tested: 346 hold rows on 281 invoices, 2.5 s.'],
  ['TOOL:AR_UNAPPLIED', 'AR', ['AR-R01'], 'p31 AR Unapplied Receipts — xxme_ar_unapplied_pkg.get_receipts(db_link)',
    'Current-state open unapplied and unidentified receipts: ledger, operating unit, receipt, customer, receipt and ledger currency, original, applied and unapplied amounts, accounted unapplied amount, age and severity. Not tied to the selected period. Keep receipt currency and ledger currency separate. Tested: 962 rows, 1.7 s.'],
  ['TOOL:AP_SNAPSHOT', 'AP', ['AP-R03', 'REC-01'], 'p22 AP Trial Balance snapshot — xx_ap_trial_balance_snap (loaded by xx_ap_trial_balance_pkg.populate_snapshot)',
    'A stored AP open-balance snapshot per ledger, company segment and as-of date, at invoice and liability-account level, with open accounted and entered amounts. It is historical, not live. Use only the exact ledger, company and as-of date shown. Amounts are ledger-functional; never total entered amounts across currencies. A period with no snapshot is Not Assessed. Current snapshots: 5001/120 as of 20-NOV-26 and 30-SEP-26, 1003/010 as of 30-SEP-26, none for 10001.'],
  ['TOOL:AP_AGING', 'AP', [], 'p23 AP Snapshot Analysis — xx_ap_trial_balance_pkg.get_ap_aging_by_supplier / get_ap_aging_by_year',
    'Supplier aging summary (current, 1 year, 2 years, 3+ years, unknown, total, invoice count) and invoice-level aging detail for a loaded AP snapshot. Analysis only; not a close event by itself.'],
  ['TOOL:AP_GL_RECON', 'AP', ['AP-R03', 'REC-01'], 'p24 GL AP Reconciliation — xx_ap_trial_balance_pkg.get_ap_gl_reconciliation',
    'One row per GL liability account for a loaded AP snapshot: AP open accounted amount, GL closing balance, period Payables, revaluation and non-Payables activity, YTD activity, variance (AP open minus GL closing) and AP not transferred to GL. A missing GL balance is unknown, not zero. A variance above materiality is a Blocker (REC-01). Needs a snapshot at the period end.'],
  ['TOOL:AR_SNAPSHOT', 'AR', ['AR-04', 'REC-02'], 'p32 AR Open Balance snapshot — xxme_ar_recon_v2_snap (loaded by xxme_ar_recon_v2_pkg.populate_snapshot)',
    'A stored AR open-item snapshot per ledger, company, period and aging definition, with accounted and entered balances as of the period end, receivable account and a control-account flag (6 receivable control accounts configured). Historical, not live. Aging headings come from the configured bucket. A period with no snapshot is Not Assessed. Current snapshots: 5001/120 OCT-2026 and SEP-2026, 1003/010 SEP-2026, none for 10001.'],
  ['TOOL:AR_AGING', 'AR', [], 'p33 AR Aging Analysis — xxme_ar_recon_v2_pkg.get_aging_by_customer / get_aging_detail',
    'Customer aging by configured bucket and open-item detail for a loaded AR snapshot. Analysis only; not a close event by itself.'],
  ['TOOL:AR_GL_RECON', 'AR', ['AR-04', 'REC-02'], 'p34 GL AR Reconciliation — xxme_ar_recon_v2_pkg.get_gl_reconciliation',
    'One row per receivable account with open AR for a loaded snapshot: AR open accounted amount, GL beginning balance, GL period net split into Receivables, revaluation and non-Receivables activity, GL ending balance, variance (AR open minus GL ending) and AR not transferred to GL (diagnostic only). Amounts are ledger-functional and debit-positive. A variance above materiality is a Blocker (REC-02, AR-04).'],
  ['TOOL:INV_PENDING', 'INV', ['INV-01'], 'p60 / p61 / p62 Inventory pending transactions — xxme_period_status_pkg.get_inv_org_details, xxme_inv_pending_ui_pkg_v2',
    'Per inventory organization and period: period status and pending transaction count, with detail by category (unprocessed material, uncosted material/WSM, pending WIP costing, WSM and landed-cost interfaces, shipping, receiving, pending material, shop-floor moves, incomplete work orders) split into required and recommended. Any required pending transaction is a Blocker for that organization (INV-01). Tested NOV-2026: 0 pending in every organization.'],
  ['TOOL:COST_SLA', 'INV', ['INV-02', 'INV-03'], 'p41 / p42 Cost Management SLA — xxme_exc_cache_pkg_v2, xxme_sla_summary_pkg_v2, xxme_sla_error_drill_pkg_v2',
    'Cost Management (inventory, WIP and receiving) accounting-event exceptions for the period, by ledger and organization: processing or accounting errors, accounting not final, not transferred to GL and unprocessed events, with error-level drill-down. Supports INV-02 and INV-03 partly: transactions with no accounting event are not included. Built from an APEX session cache; not tested outside APEX yet.'],
  ['TOOL:INV_GL_RECON', 'INV', ['INV-R02', 'REC-03'], 'p73 Inventory Reconciliation — xxme_inv_recon_pkg (runs in xxme_inv_recon_run and snapshot tables)',
    'Per ledger and period reconciliation run: subinventory and intransit value against GL inventory accounts, with GL/SLA variance bridge, per-organization close and data-health status (open period, close-summary difference, missing on-hand data) and run status. Package tolerance is 1.00. A period with no completed run is Not Assessed. Tested: NOV-2026 runs completed for all three ledgers on 06-DEC-26.'],
  ['TOOL:FA_CLOSE', 'FA', ['FA-02', 'FA-03', 'FA-R01', 'REC-04'], 'p71 Fixed Assets Close Status — xxme_fa_close_pkg.get_close_status(period, ledgers, book_class)',
    'One row per asset book (default CORPORATE books): book period status and close date, whether depreciation ran, depreciation amounts, unaccounted, not-final and not-transferred FA events, GL journals missing or unposted, FA vs GL expense difference, close status and reconciliation status. Use it for FA-02 (depreciation run) and the depreciation part of FA-03 / REC-04. It does not cover mass additions (FA-01) or cost and reserve balances. Tested NOV-2026: 5 books closed, depreciation run, matched, 3.4 s.'],
  ['TOOL:FA_BRIDGE', 'FA', ['FA-03', 'REC-04'], 'p72 Fixed Assets Accounting Bridge — xxme_fa_close_pkg.get_asset_details / get_gl_lines',
    'Asset-level depreciation compared with SLA expense lines and posted GL journal lines for one book and period, with mapping status per GL line. Use it to explain an FA-to-GL depreciation difference.'],
  ['TOOL:CLOSE_PROCESS', 'CP', ['CP-01', 'CP-R01', 'CP-R02', 'GL-R01'], 'p70 Month-End Process Monitor — xxme_process_monitor_pkg.get_ca_executions / get_revaluations / get_reversals',
    'Create Accounting runs (Payables, Receivables, Cost Management, Receiving) with request ID, status (Normal, Warning, Error), start and end times, run minutes, mode and transfer/post flags, plus the most recent revaluation and reversal runs per ledger. Covers CP-01 and CP-R01 for Create Accounting only; other close programs and pending/no-manager requests (CP-02) are not covered yet. Tested: under 1 s.'],
  ['TOOL:DASHBOARD', 'ALL', [], 'p1 Month End Dashboard — xxme_dashboard_pkg.get_overview_cards(period, db_link, app_id)',
    'Overview cards with counts by ledger: General Ledger issues, Payables SLA exceptions, Receivables SLA exceptions, Inventory/Cost Management SLA (on demand). Supporting context only; use the module tools for close decisions. Tested NOV-2026: GL 12, Payables 1, Receivables 0.'],
  ['TOOL:CLOSE_KNOWLEDGE', 'ALL', [], 'Planned (phase 4/5) — knowledge search over this corpus',
    'Searches the published close knowledge (close events, steps, gates, policies and tool descriptions) and returns the matching rules in plain accounting language. Use it before answering readiness, classification or "what should I do" questions. It explains rules; it never supplies current numbers.']
];
for (const [key, mod, xids, source, text] of T)
  add({ item_key: key, title: key.replace('TOOL:', '').replace(/_/g, ' ').toLowerCase().replace(/^./, c => c.toUpperCase()) + ' tool', module: mod, knowledge_type: 'TOOL_DESCRIPTION', source: 'APP128_TOOL', excel_ids: xids, text: text + ' Source: ' + source + '.', status: key === 'TOOL:CLOSE_KNOWLEDGE' ? 'PLANNED' : 'ACTIVE' });

// ---------------- 8. Coverage status per module (from the matrix) ----------------
const modName = { AP: 'Accounts Payable', AR: 'Accounts Receivable', INV: 'Inventory / Costing', FA: 'Fixed Assets', PO: 'Purchasing', CE: 'Cash Management', GL: 'General Ledger', REC: 'Subledger-to-GL Reconciliation', CP: 'Close Process' };
for (const code of Object.keys(modName)) {
  const rs = matrix.rows.filter(r => r.module_code === code);
  const pick = st => rs.filter(r => st.includes(r.status));
  const cov = pick(['COVERED']), snap = pick(['COVERED_NEEDS_SNAPSHOT']), part = pick(['PARTIAL']), miss = pick(['MISSING']), na = pick(['OUT_OF_SCOPE', 'NOT_APPLICABLE']);
  let t = `What app 128 can check today for ${modName[code]} (coverage matrix v1, 6 Dec 2026). `;
  if (code === 'CE') t += 'Cash Management is out of scope for now: CE-01, CE-02 and CE-R01 are reported as N/A.';
  else {
    if (cov.length) t += 'Checked: ' + cov.map(r => r.excel_id).join(', ') + '. ';
    if (snap.length) t += 'Checked only when a period-end snapshot or run is loaded (otherwise Not Assessed): ' + snap.map(r => r.excel_id).join(', ') + '. ';
    if (part.length) t += 'Partly checked: ' + part.map(r => `${r.excel_id} (${r.gap_note.replace(/\.$/, '')})`).join('; ') + '. ';
    if (miss.length) t += 'Not checked yet, so Not Assessed: ' + miss.map(r => `${r.excel_id} ${r.condition.toLowerCase()}`).join('; ') + '. ';
    if (na.length) t += 'N/A: ' + na.map(r => r.excel_id).join(', ') + '. ';
    t += 'A module with any Not Assessed required check cannot be Green.';
  }
  add({ item_key: 'COVERAGE:' + code, title: `App 128 coverage: ${modName[code]}`, module: code, knowledge_type: 'COVERAGE_STATUS', source: 'COVERAGE_MATRIX_V1', excel_ids: rs.map(r => r.excel_id), status: code === 'CE' ? 'OUT_OF_SCOPE' : 'ACTIVE', mandatory: 'Y', text: t.replace(/\s+/g, ' ').trim() });
}

// ---------------- conflict review log ----------------
const CONFLICTS = [
  ['C1', 'App 120 banned Red/Amber/Green labels (items 224, 225).', 'Excel: Red / Amber / Green / Not Assessed per module is the core rule.', 'Items 224 and 225 revised; POLICY:MODULE_STATUS added.'],
  ['C2', 'App 120 excluded Cost Management from the close (items 6, 226, 231).', 'Excel: Inventory/Costing is a module gate assessed per organization (step 6).', 'Item 226 revised, item 6 retired, item 231 revised.'],
  ['C3', 'App 120 treated due unposted GL journals as review backlog (items 4, 14, 225, 43).', 'Excel GL-02: unposted journals for the period are a Blocker.', 'Items 14 and 225 revised, item 4 retired, POLICY:STATUS_SOURCE added. The app 128 package still labels them AMBER (matrix finding F3).'],
  ['C4', 'App 120 kept AP holds and AR unapplied receipts out of readiness (items 3, 17, 18, 227).', 'Excel AP-R02 and AR-R01 are Review items that can make the module Amber.', 'Items 17, 18 and 227 revised, item 3 retired.'],
  ['C5', 'App 120 split AP/AR events into RED and AMBER (items 5, 13, 16, 22).', 'Excel AP-01 to AP-04 and AR-01: all unresolved accounting events are Blockers.', 'Item 224 revised; items 5, 13 and 16 retired; tool contract 22 retired.'],
  ['C6', 'App 120 had no Not Assessed status.', 'Excel: missing report, data or access means Not Assessed, never Green.', 'POLICY:NOT_ASSESSED and POLICY:MODULE_STATUS added.']
].map(([id, app120, excel, resolution]) => ({ id, app120, excel, resolution, decision: 'Excel wins (2026-12-06)', review: 'Open for later review' }));

// ---------------- checks, chunk sizes ----------------
for (const it of items) { it.chars = it.text.length; it.est_tokens = Math.ceil(it.chars / 4); }
const keys = new Set();
for (const it of items) { if (keys.has(it.item_key)) throw new Error('Duplicate key ' + it.item_key); keys.add(it.item_key); }
const count = (f) => items.filter(f).length;
const bySource = {}; for (const it of items) bySource[it.source] = (bySource[it.source] || 0) + 1;
const byStatus = {}; for (const it of items) byStatus[it.status] = (byStatus[it.status] || 0) + 1;
const maxChars = Math.max(...items.map(i => i.chars));
const overCap = items.filter(i => i.est_tokens > 400).map(i => i.item_key);

const out = {
  title: 'AWS App 128 — Month-End Close Knowledge Corpus', version: 'v2 (candidate)', generated: new Date().toISOString(),
  status: 'Candidate for review. Not embedded, not loaded into any database.',
  embedding_target: 'GL_ACCOUNTS.BGE_LARGE_EN_V15, VECTOR(1024, FLOAT32). One item = one chunk; BGE-large reads at most 512 tokens.',
  authority: 'Excel workbooks win over app 120 knowledge on conflict (decided 2026-12-06; conflicts logged for later review).',
  scope_decisions: ['App 128 first, then 115', 'FA and Purchasing in; Cash Management out for now', 'INV-05 N/A', 'Payroll excluded'],
  counts: { total_items: items.length, by_source: bySource, by_status: byStatus, app120_disposition: { KEEP: disposition.filter(d => d.disposition === 'KEEP').length, REVISE: disposition.filter(d => d.disposition === 'REVISE').length, RETIRE: disposition.filter(d => d.disposition === 'RETIRE').length } },
  chunking: { max_chars: maxChars, max_est_tokens: Math.ceil(maxChars / 4), items_over_400_est_tokens: overCap },
  conflict_review_log: CONFLICTS, app120_disposition: disposition, items
};
fs.writeFileSync(path.join(ROOT, 'phase1_knowledge', 'AWS_App128_Knowledge_Corpus_v2.json'), JSON.stringify(out, null, 2));

// ---------------- markdown ----------------
const e = s => String(s || '').replace(/\|/g, '/');
let md = '# AWS App 128 — Month-End Close Knowledge Corpus v2 (candidate)\n\n';
md += '**Date:** 2026-12-06 · **Roadmap phase:** 1 (knowledge baseline) · **Companion:** `AWS_App128_Knowledge_Corpus_v2.json` · **Status:** for your review; nothing has been embedded or loaded.\n\n';
md += '**Rule of authority:** where app 120 knowledge and the Excel workbooks conflict, Excel wins. Every conflict is logged below for later review.\n\n';
md += '## Contents at a glance\n\n| Source | Items |\n|---|---:|\n';
const SRC_LABEL = { EXCEL_BLOCKERS: 'Excel close events (Period Close Blockers)', EXCEL_SEQUENCE: 'Excel close steps, module gates, scope inputs (Period Close Sequence)', COMBINED_POLICY: 'New combined policies', APP120_KEPT: 'App 120 items kept as is', APP120_REVISED: 'App 120 items rewritten to the Excel rules', APP128_TOOL: 'App 128 tool descriptions', COVERAGE_MATRIX_V1: 'App 128 coverage per module' };
for (const [k, v] of Object.entries(bySource)) md += `| ${SRC_LABEL[k] || k} | ${v} |\n`;
md += `| **Total** | **${items.length}** |\n\n`;
md += `Item status: ${Object.entries(byStatus).map(([k, v]) => `${k} ${v}`).join(', ')}. Out-of-scope and N/A items stay in the corpus so the AI can say "not part of this close" instead of guessing.\n\n`;
md += `**Chunk size:** one item = one chunk. The longest item is ${maxChars} characters (about ${Math.ceil(maxChars / 4)} tokens), within BGE-large's 512-token limit. ${overCap.length ? 'Items over the 400-token target: ' + overCap.join(', ') + '.' : 'No item exceeds the 400-token target.'}\n\n`;
md += '## Conflict review log (Excel wins, open for later review)\n\n| ID | App 120 said | Excel says | What changed |\n|---|---|---|---|\n';
for (const c of CONFLICTS) md += `| ${c.id} | ${e(c.app120)} | ${e(c.excel)} | ${e(c.resolution)} |\n`;
md += `\n## App 120 items: what happened to each of the 57\n\nKeep ${out.counts.app120_disposition.KEEP}, revise ${out.counts.app120_disposition.REVISE}, retire ${out.counts.app120_disposition.RETIRE}.\n\n| Item | Title | Decision | Reason | v2 item |\n|---:|---|---|---|---|\n`;
for (const d of disposition.sort((a, b) => a.app120_item_id - b.app120_item_id)) md += `| ${d.app120_item_id} | ${e(d.title)} | **${d.disposition}** | ${e(d.reason)} | ${e(d.v2_item_key)} |\n`;
const SECTIONS = [['Policies', i => i.knowledge_type !== 'CLOSE_EVENT' && i.knowledge_type !== 'CLOSE_STEP' && i.knowledge_type !== 'MODULE_GATE' && i.knowledge_type !== 'TOOL_DESCRIPTION' && i.knowledge_type !== 'COVERAGE_STATUS'],
  ['Close events (Excel)', i => i.knowledge_type === 'CLOSE_EVENT'], ['Close steps (Excel)', i => i.knowledge_type === 'CLOSE_STEP'],
  ['Module gates (Excel)', i => i.knowledge_type === 'MODULE_GATE'], ['App 128 tool descriptions', i => i.knowledge_type === 'TOOL_DESCRIPTION'],
  ['App 128 coverage per module', i => i.knowledge_type === 'COVERAGE_STATUS']];
md += '\n## Items\n';
for (const [title, f] of SECTIONS) {
  md += `\n### ${title}\n`;
  for (const it of items.filter(f)) {
    md += `\n#### ${it.item_key} — ${it.title}\n\n`;
    const meta = [`module ${it.module}`, `type ${it.knowledge_type}`, `source ${it.source}`, `status ${it.status}`];
    if (it.excel_ids.length && it.knowledge_type !== 'COVERAGE_STATUS') meta.push('Excel ' + it.excel_ids.join(', '));
    if (it.app120_item_id) meta.push('app 120 item ' + it.app120_item_id);
    if (it.conflict_ids.length) meta.push('conflicts ' + it.conflict_ids.join(', '));
    meta.push(`${it.chars} chars`);
    md += '*' + meta.join(' · ') + '*\n\n' + it.text + '\n';
  }
}
fs.writeFileSync(path.join(ROOT, 'phase1_knowledge', 'AWS_App128_Knowledge_Corpus_v2.md'), md);
console.log(JSON.stringify(out.counts), JSON.stringify(out.chunking));

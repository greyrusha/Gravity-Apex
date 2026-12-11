# AWS App 128 — Month-End Close Knowledge Corpus v2 (candidate)

**Date:** 2026-12-06 · **Roadmap phase:** 1 (knowledge baseline) · **Companion:** `AWS_App128_Knowledge_Corpus_v2.json` · **Status:** for your review; nothing has been embedded or loaded.

**Rule of authority:** where app 120 knowledge and the Excel workbooks conflict, Excel wins. Every conflict is logged below for later review.

## Contents at a glance

| Source | Items |
|---|---:|
| Excel close events (Period Close Blockers) | 52 |
| Excel close steps, module gates, scope inputs (Period Close Sequence) | 26 |
| New combined policies | 10 |
| App 120 items rewritten to the Excel rules | 12 |
| App 120 items kept as is | 8 |
| App 128 tool descriptions | 20 |
| App 128 coverage per module | 9 |
| **Total** | **137** |

Item status: ACTIVE 129, NOT_APPLICABLE 1, OUT_OF_SCOPE 6, PLANNED 1. Out-of-scope and N/A items stay in the corpus so the AI can say "not part of this close" instead of guessing.

**Chunk size:** one item = one chunk. The longest item is 1078 characters (about 270 tokens), within BGE-large's 512-token limit. No item exceeds the 400-token target.

## Conflict review log (Excel wins, open for later review)

| ID | App 120 said | Excel says | What changed |
|---|---|---|---|
| C1 | App 120 banned Red/Amber/Green labels (items 224, 225). | Excel: Red / Amber / Green / Not Assessed per module is the core rule. | Items 224 and 225 revised; POLICY:MODULE_STATUS added. |
| C2 | App 120 excluded Cost Management from the close (items 6, 226, 231). | Excel: Inventory/Costing is a module gate assessed per organization (step 6). | Item 226 revised, item 6 retired, item 231 revised. |
| C3 | App 120 treated due unposted GL journals as review backlog (items 4, 14, 225, 43). | Excel GL-02: unposted journals for the period are a Blocker. | Items 14 and 225 revised, item 4 retired, POLICY:STATUS_SOURCE added. The app 128 package still labels them AMBER (matrix finding F3). |
| C4 | App 120 kept AP holds and AR unapplied receipts out of readiness (items 3, 17, 18, 227). | Excel AP-R02 and AR-R01 are Review items that can make the module Amber. | Items 17, 18 and 227 revised, item 3 retired. |
| C5 | App 120 split AP/AR events into RED and AMBER (items 5, 13, 16, 22). | Excel AP-01 to AP-04 and AR-01: all unresolved accounting events are Blockers. | Item 224 revised; items 5, 13 and 16 retired; tool contract 22 retired. |
| C6 | App 120 had no Not Assessed status. | Excel: missing report, data or access means Not Assessed, never Green. | POLICY:NOT_ASSESSED and POLICY:MODULE_STATUS added. |

## App 120 items: what happened to each of the 57

Keep 8, revise 12, retire 37.

| Item | Title | Decision | Reason | v2 item |
|---:|---|---|---|---|
| 1 | Evidence discipline and anti-speculation rule | **RETIRE** | Older version of item 221 (kept). |  |
| 2 | Keep accounting modules and counts separate | **REVISE** | Rewritten for app 128 scope and modules. | CORE:MODULE_SEPARATION |
| 3 | Executive month-end summary selection | **RETIRE** | Older version of item 231 (revised). |  |
| 4 | General Ledger readiness classification | **RETIRE** | Older version of item 225 (revised). |  |
| 5 | Payables and Receivables event severity | **RETIRE** | Conflict C5: RED/AMBER split of AP/AR events replaced by item 224 (revised). |  |
| 6 | Cost Management is a separate on-demand analysis | **RETIRE** | Conflict C2: replaced by item 226 (revised). |  |
| 7 | Use page-exact reconciliation totals | **RETIRE** | Duplicate of item 228 (revised). |  |
| 8 | Currency and amount aggregation | **RETIRE** | Duplicate of item 229 (kept). |  |
| 9 | Historical snapshot versus current operational state | **RETIRE** | Duplicate of item 230 (kept). |  |
| 10 | Use plain accounting language | **RETIRE** | Duplicate of item 232 (kept). |  |
| 11 | Unbalanced General Ledger batches due for posting | **KEEP** | Compatible with the Excel rules. | RULE_CODE:GL_UNBALANCED_DUE_BATCH |
| 12 | General Ledger journal headers in error status | **KEEP** | Compatible with the Excel rules. | RULE_CODE:GL_ERROR_STATUS_HEADER |
| 13 | Red-status Payables or Receivables accounting events for the selected period | **RETIRE** | Conflict C5: merged into item 224 (revised). |  |
| 14 | Due General Ledger journal entries that remain unposted | **REVISE** | Conflict C3: rewritten to the Excel rule. | RULE_CODE:GL_UNPOSTED_DUE_HEADER |
| 15 | General Ledger interface backlog | **REVISE** | Rewritten for app 128 scope and modules. | RULE_CODE:GL_INTERFACE_BACKLOG |
| 16 | Amber-status Payables or Receivables accounting events for the selected period | **RETIRE** | Conflict C5: merged into item 224 (revised). |  |
| 17 | Active Payables invoice holds | **REVISE** | Conflict C4: rewritten to the Excel rule. | RULE_CODE:AP_ACTIVE_HOLD |
| 18 | Unapplied or unidentified Receivables receipts | **REVISE** | Conflict C4: rewritten to the Excel rule. | RULE_CODE:AR_UNAPPLIED_RECEIPT |
| 19 | Future-dated unposted General Ledger journal entries | **KEEP** | Compatible with the Excel rules. | RULE_CODE:GL_FUTURE_UNPOSTED_HEADER |
| 20 | Business contract: get ap aging summary | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_AGING. | TOOL:AP_AGING |
| 21 | Business contract: get ap aging summary v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_AGING. | TOOL:AP_AGING |
| 22 | Business contract: get ap ar readiness | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:APAR_EXCEPTIONS. | TOOL:APAR_EXCEPTIONS |
| 23 | Business contract: get ap gl reconciliation | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_GL_RECON. | TOOL:AP_GL_RECON |
| 24 | Business contract: get ap gl reconciliation cache v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_GL_RECON. | TOOL:AP_GL_RECON |
| 25 | Business contract: get ap gl reconciliation v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_GL_RECON. | TOOL:AP_GL_RECON |
| 26 | Business contract: get ap reconciliation exact summary v1 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_GL_RECON. | TOOL:AP_GL_RECON |
| 27 | Business contract: get ap snapshot scope | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_SNAPSHOT. | TOOL:AP_SNAPSHOT |
| 28 | Business contract: get ap snapshot scope v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_SNAPSHOT. | TOOL:AP_SNAPSHOT |
| 29 | Business contract: get ap supplier detail | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_AGING. | TOOL:AP_AGING |
| 30 | Business contract: get ap supplier detail v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_AGING. | TOOL:AP_AGING |
| 31 | Business contract: get ar aging summary v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_AGING. | TOOL:AR_AGING |
| 32 | Business contract: get ar customer detail v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_AGING. | TOOL:AR_AGING |
| 33 | Business contract: get ar gl reconciliation cache v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_GL_RECON. | TOOL:AR_GL_RECON |
| 34 | Business contract: get ar gl reconciliation cache v3 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_GL_RECON. | TOOL:AR_GL_RECON |
| 35 | Business contract: get ar gl reconciliation v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_GL_RECON. | TOOL:AR_GL_RECON |
| 36 | Business contract: get ar gl reconciliation v3 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_GL_RECON. | TOOL:AR_GL_RECON |
| 37 | Business contract: get ar reconciliation bucket rules v3 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_GL_RECON. | TOOL:AR_GL_RECON |
| 38 | Business contract: get ar reconciliation exact summary v1 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_GL_RECON. | TOOL:AR_GL_RECON |
| 39 | Business contract: get ar snapshot scope v2 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_SNAPSHOT. | TOOL:AR_SNAPSHOT |
| 40 | Business contract: get close scope | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:PERIOD_STATUS. | TOOL:PERIOD_STATUS |
| 41 | Business contract: get current ap holds | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AP_HOLDS. | TOOL:AP_HOLDS |
| 42 | Business contract: get current ar unapplied | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:AR_UNAPPLIED. | TOOL:AR_UNAPPLIED |
| 43 | Business contract: get gl readiness | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:GL_READINESS. | TOOL:GL_READINESS |
| 44 | Business contract: get month end business rules | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description TOOL:CLOSE_KNOWLEDGE. | TOOL:CLOSE_KNOWLEDGE |
| 45 | Business contract: reconciliation total selection rules v1 | **RETIRE** | App 119/120 tool contract (app 120 pages and columns). Replaced by the app-128 tool description UAI:RECONCILIATION_TOTALS. | UAI:RECONCILIATION_TOTALS |
| 46 | Do not invent an overall ledger ranking across modules | **KEEP** | Compatible with the Excel rules. | CORE:NO_CROSS_MODULE_RANKING |
| 221 | Universal factual evidence discipline | **KEEP** | Compatible with the Excel rules. | UAI:EVIDENCE_DISCIPLINE |
| 223 | Universal factual-tool routing | **REVISE** | Rewritten for app 128 scope and modules. | UAI:TOOL_ROUTING |
| 224 | AP and AR unresolved accounting events | **REVISE** | Conflict C1, C5: rewritten to the Excel rule. | UAI:AP_AR_BLOCKERS |
| 225 | General Ledger readiness interpretation | **REVISE** | Conflict C1, C3: rewritten to the Excel rule. | UAI:GL_READINESS |
| 226 | Cost Management close boundary | **REVISE** | Conflict C2: rewritten to the Excel rule. | UAI:COST_BOUNDARY |
| 227 | Reference-only AP holds and AR unapplied receipts | **REVISE** | Conflict C4: rewritten to the Excel rule. | UAI:REFERENCE_ONLY |
| 228 | Authoritative reconciliation totals and formulas | **REVISE** | Rewritten for app 128 scope and modules. | UAI:RECONCILIATION_TOTALS |
| 229 | Currency-safe amount interpretation | **KEEP** | Compatible with the Excel rules. | UAI:CURRENCY |
| 230 | Historical snapshot and missing-source interpretation | **KEEP** | Compatible with the Excel rules. | UAI:SNAPSHOT_SCOPE |
| 231 | Factual executive close presentation | **REVISE** | Conflict C1, C2, C4: rewritten to the Excel rule. | UAI:EXECUTIVE_SUMMARY |
| 232 | Plain accounting language | **KEEP** | Compatible with the Excel rules. | UAI:PLAIN_LANGUAGE |

## Items

### Policies

#### EXCEL:SCOPE_INPUTS — Close scope inputs

*module ALL · type SCOPE_POLICY · source EXCEL_SEQUENCE · status ACTIVE · 1078 chars*

Before starting the close sequence, capture these inputs: Ledger (Yes; Ledger whose period will be closed.); Period (Yes; Example: SEP-2026. Use the EBS period name.); Operating Unit(s) (Yes; AP/AR and other OU-scoped modules.); Inventory Organization Code(s) (Yes, if INV in scope; Assess each org separately; verify responsibility access.); FA Book (Optional; Required only when Fixed Assets is in scope.); Bank Account(s) (Optional; Required only when Cash Management is in scope.); Accrual variance materiality = 1000 (Yes, if PO in scope; Skill default. Enter a different threshold only if agreed.); Uninvoiced age threshold (days) = 30 (Yes, if PO in scope; Skill default.); Uninvoiced minimum line amount = 100 (Yes, if PO in scope; Skill default.); Reconciliation materiality = 0 (Yes; Skill default. Use a tolerance only if agreed.); Close owner (Yes; Person coordinating the close.); Planned close date (Optional; Target date.); Payroll = Excluded (N/A; Payroll is intentionally excluded from these workbooks.). Cash Management (bank accounts) is out of scope for now.

#### POLICY:MODULE_STATUS — Module status: Red, Amber, Green, Not Assessed, N/A

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · conflicts C1, C6 · 525 chars*

Each close module gets one status for the selected scope. Red: at least one Blocker. Amber: Review items only. Green: no Blocker and every required check complete. Not Assessed: a required report, data, access or snapshot is missing, or the check is not built yet. N/A: the module or check is out of scope (Cash Management for now; ICP/PII cost adjustments, which Terex does not use). Not Assessed is never reported as Green. Statuses are per module and per scope (ledger, operating unit, inventory organization, asset book).

#### POLICY:NOT_ASSESSED — Not Assessed: missing evidence is never Green

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · conflicts C6 · 478 chars*

If a required check cannot be run, the result is Not Assessed. That covers: the report is not built yet; the responsibility cannot see an operating unit, organization or book; a snapshot or reconciliation run is older than the period end; or the source failed, is queued or is partial. Name what is missing and what would make it assessable. An inaccessible scope can return no rows and look like a false Green, so no rows is not proof of no problems unless access is confirmed.

#### POLICY:BLOCKER_MEANING — What a Blocker means

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 244 chars*

A Blocker is a close-readiness classification from the period-close rules. It does not always mean Oracle will technically prevent the period close. Review items do not make a module Red by themselves. Watch items are tracked like Review items.

#### POLICY:CLOSE_SCOPE — Close scope by module

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 677 chars*

Close scope is ledger plus period (EBS period name, for example NOV-2026). AP and AR are assessed by operating unit or ledger and period. Inventory/Costing is assessed per inventory organization. The master item organization (000) and the item validation organizations (299, 595, 592) are not part of the inventory close and are excluded. Fixed Assets is assessed per asset book and that book's own period. Purchasing is assessed per operating unit and period. Subledger-to-GL reconciliation is per ledger and period. The working ledgers are TEREX US (1003, USD), TEREX UK 120 (5001, GBP) and TEREX CH (10001, EUR). Cash Management is out of scope for now. Payroll is excluded.

#### POLICY:THRESHOLDS — Default thresholds and materiality

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 332 chars*

Purchasing defaults: net accrual variance above 1,000 is a Blocker; uninvoiced receipt lines older than 30 days and above 100 per line are a Blocker. Subledger-to-GL reconciliation materiality defaults to 0 unless a tolerance has been agreed. Thresholds are editable, and every answer that applies one must state the threshold used.

#### POLICY:CLOSE_ORDER — Close order

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 534 chars*

Close order: capture scope (step 1) and verify access (2); run the close-process health check (3); assess and clear AP, AR and Inventory/Costing in parallel (4-6), Fixed Assets per book (7) and Purchasing (8); Cash Management (9) is out of scope for now; reconcile subledgers to GL (10) and clear variances (11); refresh close-process health (12); assess, clear and close the GL (13-15); save evidence and sign off (16). Do not start the GL close until prerequisite module gates are Green or Complete and subledger periods are closed.

#### POLICY:EVIDENCE_RECORD — Close evidence to keep

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 204 chars*

For each check, record the report or page used, the request ID where there is one, the review date and the owner. After remediation, re-run the relevant check and keep the final output for the close pack.

#### POLICY:AR_RECON_METHOD — AR to GL reconciliation method

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 385 chars*

The close rules reconcile AR to GL with AR Aging to GL Reconciliation, always with Period From = the first period of the financial year. If that report is missing, AR to GL Reconciliation is the fallback, but it ties only the period's Receivables activity. App 128 reconciles AR to GL from its AR open-balance snapshot by receivable control account. Say which method produced a figure.

#### POLICY:FA_SCOPE — Fixed Assets is assessed per book

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · 198 chars*

Fixed Assets readiness is per asset book and the book's own period. It is not assessed through the inventory or subledger accounting period status. A book that is not named in scope is not assessed.

#### POLICY:STATUS_SOURCE — Where module status comes from

*module ALL · type POLICY · source COMBINED_POLICY · status ACTIVE · conflicts C3, C5 · 318 chars*

Module statuses follow the Excel close rules. Severity labels inside individual reports (for example a report that labels unposted journals AMBER) do not change the close classification: apply the rule for the Excel event. When the application returns a computed module status, use it as given and explain the reasons.

#### RULE_CODE:AP_ACTIVE_HOLD — Payables invoice holds

*module AP · type BUSINESS_RULE · source APP120_REVISED · status ACTIVE · Excel AP-R02 · app 120 item 17 · conflicts C4 · 358 chars*

Scope: current operational state. AP invoice holds whose hold code does not allow accounting, on invoices dated on or before the period end, are a Review item (AP-R02) and can make AP Amber. Payment-only holds and other holds do not drive the close verdict. Invoice holds do not generally block the period close. Always state that hold data is current state.

#### RULE_CODE:AR_UNAPPLIED_RECEIPT — Unapplied or unidentified Receivables receipts

*module AR · type BUSINESS_RULE · source APP120_REVISED · status ACTIVE · Excel AR-R01 · app 120 item 18 · conflicts C4 · 264 chars*

Scope: current operational state. Unapplied or unidentified receipts are a Review item for AR (AR-R01) and can make AR Amber. Apply them, but they are not a close Blocker by themselves. Always state that receipt data is current state, not selected-period evidence.

#### CORE:NO_CROSS_MODULE_RANKING — Do not invent an overall ledger ranking across modules

*module ALL · type DECISION_POLICY · source APP120_KEPT · status ACTIVE · app 120 item 46 · 447 chars*

There is no approved formula that weights General Ledger, Payables, and Receivables into one overall ledger-readiness score. If different modules point to different ledgers, report the least-ready ledger separately for each module and state that one overall least-ready ledger cannot be determined without user-supplied weighting or decision criteria. Never select an overall ledger by informally favoring one module or adding unlike event counts.

#### CORE:MODULE_SEPARATION — Keep close modules and counts separate

*module ALL · type SCOPE_POLICY · source APP120_REVISED · status ACTIVE · app 120 item 2 · 471 chars*

Treat each close module separately: General Ledger, Payables, Receivables, Inventory/Costing, Fixed Assets, Purchasing, Subledger-to-GL reconciliation and the close-process monitor (and Cash Management when it is in scope). Never combine counts from different modules into one blocker, exception or severity total. Preserve module, ledger, period and scope labels (operating unit, inventory organization, asset book). Compare modules side by side only when the user asks.

#### RULE_CODE:GL_ERROR_STATUS_HEADER — General Ledger journal headers in error status

*module GL · type BUSINESS_RULE · source APP120_KEPT · status ACTIVE · app 120 item 12 · 212 chars*

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A GL journal header in error status is a confirmed close blocker.

#### RULE_CODE:GL_FUTURE_UNPOSTED_HEADER — Future-dated unposted General Ledger journal entries

*module GL · type BUSINESS_RULE · source APP120_KEPT · status ACTIVE · app 120 item 19 · 269 chars*

Scope: Selected accounting period. Classification: Informational only. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: A future-dated unposted GL header is informational and must not be described as overdue.

#### RULE_CODE:GL_INTERFACE_BACKLOG — General Ledger interface backlog and Journal Import errors

*module GL · type BUSINESS_RULE · source APP120_REVISED · status ACTIVE · Excel GL-03 · app 120 item 15 · 333 chars*

Scope: selected accounting period. GL interface rows with an import error are a Blocker (GL-03, Journal Import errors): fix the cause and re-import. Interface rows without a proven error are a readiness backlog to review. The current GL readiness count includes every interface row, so an error cannot be proven from the count alone.

#### RULE_CODE:GL_UNBALANCED_DUE_BATCH — Unbalanced General Ledger batches due for posting

*module GL · type BUSINESS_RULE · source APP120_KEPT · status ACTIVE · app 120 item 11 · 203 chars*

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: An unbalanced due GL batch is a confirmed close blocker.

#### RULE_CODE:GL_UNPOSTED_DUE_HEADER — Unposted General Ledger journals for the period

*module GL · type BUSINESS_RULE · source APP120_REVISED · status ACTIVE · Excel GL-02 · app 120 item 14 · conflicts C3 · 322 chars*

Scope: selected accounting period. Classification: Blocker (GL-02). Journals for the period that are still unposted are a close Blocker, even when a report labels them for review. Remediation: run Posting; load adjusting or top-side entries through journal upload and then post them. Future-dated journals are not counted.

#### UAI:AP_AR_BLOCKERS — AP and AR unresolved accounting events

*module AP_AR · type CLASSIFICATION · source APP120_REVISED · status ACTIVE · Excel AP-01, AP-02, AP-03, AP-04, AR-01 · app 120 item 224 · conflicts C1, C5 · 574 chars*

For the selected accounting period, every unresolved Payables or Receivables accounting event (processing or accounting error, accounting not final, not transferred to GL, or unprocessed) is a close Blocker in its own module (AP-01 to AP-04, AR-01) and makes that module Red. Keep Payables and Receivables counts separate and preserve ledger and operating-unit counts. Use the accounting event date for earliest date, latest date and age. Age may order the investigation but never downgrades a Blocker. A report's own RED or AMBER severity label does not override this rule.

#### UAI:GL_READINESS — General Ledger readiness interpretation

*module GL · type CLASSIFICATION · source APP120_REVISED · status ACTIVE · Excel GL-01, GL-02, GL-03, GL-04, GL-R01 · app 120 item 225 · conflicts C1, C3 · 550 chars*

For the selected ledger and period, these are Blockers: subledger periods still open (GL-01), unposted journals for the period (GL-02), journals in error status, Journal Import errors and unbalanced batches due for posting (GL-03), and an out-of-balance trial balance or suspense balance (GL-04). Untranslated or unrevalued foreign-currency balances are Review (GL-R01). GL interface rows with no proven error and future-dated unposted journals are not Blockers. Preserve each returned category exactly, and never call an unverified batch unbalanced.

#### UAI:TOOL_ROUTING — Factual tool routing

*module ALL · type DECISION_POLICY · source APP120_REVISED · status ACTIVE · app 120 item 223 · 653 chars*

Use the smallest set of tools that answers the question. One module's readiness uses that module's tools. A broad close question uses period status, GL readiness, AP and AR accounting exceptions, inventory, fixed assets, close-process and reconciliation tools, plus the module status result. Use an existing reconciliation snapshot or run for the period before starting a new one, and use exact summary totals for reconciliation totals. Current AP holds and AR unapplied receipts are used for the Review checks (AP-R02, AR-R01) or when asked. For rules and definitions, search the close knowledge. When no tool covers a check, report it as Not Assessed.

#### UAI:RECONCILIATION_TOTALS — Authoritative reconciliation totals and formulas

*module REC · type MEASUREMENT · source APP120_REVISED · status ACTIVE · Excel REC-01, REC-02, REC-03, REC-04 · app 120 item 228 · 702 chars*

For subledger-to-GL reconciliation totals, use the exact summary the reconciliation report shows. Never total rounded detail rows or substitute a broader snapshot total. AP variance = AP open accounted balance minus GL closing balance. AR: GL period net = Receivables + revaluation + non-Receivables activity; GL ending = GL beginning + period net; variance = AR open accounted balance minus GL ending. Amounts not transferred to GL are a timing diagnostic, not part of the variance. A missing GL balance is unknown, not zero. A variance above the agreed materiality is a Blocker (REC-01 to REC-04); default materiality is 0. A reconciliation with no snapshot or run for the period end is Not Assessed.

#### UAI:CURRENCY — Currency-safe amount interpretation

*module ALL · type MEASUREMENT · source APP120_KEPT · status ACTIVE · app 120 item 229 · 454 chars*


Never total entered or receipt-currency amounts across different currencies. Ledger-functional accounted amounts may be aggregated only within the returned ledger and currency scope. Distinguish original entered amount, original accounted amount, and remaining accounted open balance. For AP holds, deduplicate invoices before totaling outstanding held amount. For AR unapplied receipts, keep receipt currency and ledger currency separately identified.


#### UAI:EVIDENCE_DISCIPLINE — Universal factual evidence discipline

*module ALL · type RESPONSE_POLICY · source APP120_KEPT · status ACTIVE · app 120 item 221 · 458 chars*


Current numeric evidence must come only from the approved factual tools for the selected database source, accounting period, ledger, and page scope. Always preserve returned source status and refresh timestamps. QUEUED, RUNNING, PARTIAL, FAILED, UNAVAILABLE, missing, and null values are not zero. Never invent a balance, count, classification, cause, priority, or recommendation that is not supported by factual evidence and applicable published guidance.


#### UAI:EXECUTIVE_SUMMARY — Executive close summary

*module ALL · type RESPONSE_POLICY · source APP120_REVISED · status ACTIVE · app 120 item 231 · conflicts C1, C2, C4 · 581 chars*

A broad or executive close answer reports each module gate separately: AP, AR, Inventory/Costing (per organization), Fixed Assets (per book), Purchasing, Subledger-to-GL reconciliation, General Ledger and the close-process monitor. For each, give Red, Amber, Green or Not Assessed, the reason, and the ledger, period and data freshness. Lead with Blockers, then Review items, then Not Assessed checks. Never rank ledgers across modules or add counts from different modules. State that Cash Management is not part of the close assessment at present and that payroll is out of scope.

#### UAI:COST_BOUNDARY — Inventory and Cost Management are part of the close

*module INV · type SCOPE_POLICY · source APP120_REVISED · status ACTIVE · Excel INV-01, INV-02, INV-03, INV-04, INV-NS · app 120 item 226 · conflicts C2 · 541 chars*

Inventory and Cost Management are part of the close. They are assessed per inventory organization and period, because each organization keeps its own period. An organization is Green only when it has no pending material or interface transactions, no missing WIP or receiving accounting and no pending cost adjustments (INV-01 to INV-04). An organization the user cannot access, or whose period status cannot be confirmed, is Not Assessed (INV-NS). Report the result per organization and do not roll organizations into one count unless asked.

#### UAI:REFERENCE_ONLY — Current AP holds and AR unapplied receipts

*module AP_AR · type SCOPE_POLICY · source APP120_REVISED · status ACTIVE · Excel AP-R02, AR-R01 · app 120 item 227 · conflicts C4 · 498 chars*

Current AP invoice holds and current AR unapplied or unidentified receipts are current-state data, not selected-period evidence, and they do not block the close by themselves. Two cases are Review items that can make the module Amber: holds that do not allow accounting on invoices dated on or before the period end (AP-R02), and unapplied or unidentified receipts (AR-R01). Other holds, such as payment-only holds, do not drive the close verdict. Always state that these figures are current state.

#### UAI:SNAPSHOT_SCOPE — Historical snapshot and missing-source interpretation

*module ALL · type SCOPE_POLICY · source APP120_KEPT · status ACTIVE · app 120 item 230 · 387 chars*


AP and AR snapshot tools describe local historical snapshots, not live EBS results. Use only the exact database source, period or as-of date, ledger, company, and configured aging scope returned by the tool. A missing snapshot, stale cache, partial preparation, or unavailable source must be reported explicitly and must never be treated as a zero balance or successful reconciliation.


#### UAI:PLAIN_LANGUAGE — Plain accounting language

*module ALL · type TERMINOLOGY · source APP120_KEPT · status ACTIVE · app 120 item 232 · 330 chars*


Use concise, plain accounting language for end users. Explain what a returned fact means without exposing tool names, package names, table names, vector identifiers, hidden IDs, credentials, or implementation details. Clearly distinguish factual evidence from published policy guidance and from any suggested investigation step.


### Close events (Excel)

#### EXCEL:AP-01 — AP-01 Unaccounted invoice distributions

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-01 · 576 chars*

AP-01 (Accounts Payable) — Blocker. Makes the module Red. Condition: Unaccounted invoice distributions. When it applies: AP Period Close Exceptions returns exception_type = Unaccounted Invoice Distributions with a non-zero count. Source report: AP Period Close Exceptions. Remediation: Run Create Accounting for Payables in Final mode. Timing: Before AP close. Note: Count/sum each invoice once; report rows can repeat invoice amount. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-02 — AP-02 Unaccounted payments

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-02 · 500 chars*

AP-02 (Accounts Payable) — Blocker. Makes the module Red. Condition: Unaccounted payments. When it applies: exception_type = Unaccounted Payments with a non-zero count. Source report: AP Period Close Exceptions. Remediation: Run Create Accounting for Payables in Final mode. Timing: Before AP close. Note: Count/sum each payment once across its history rows. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-03 — AP-03 Untransferred XLA events

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-03 · 461 chars*

AP-03 (Accounts Payable) — Blocker. Makes the module Red. Condition: Untransferred XLA events. When it applies: exception_type = Untransferred XLA Events. Source report: AP Period Close Exceptions. Remediation: Run Create Accounting with Transfer to GL = Yes, or Transfer Journal Entries to GL. Timing: Before AP close. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-04 — AP-04 Unprocessed events

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-04 · 417 chars*

AP-04 (Accounts Payable) — Blocker. Makes the module Red. Condition: Unprocessed events. When it applies: exception_type = Unprocessed Events. Source report: AP Period Close Exceptions. Remediation: Run Create Accounting for events not yet accounted. Timing: Before AP close. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-05 — AP-05 Invoices without distributions

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-05 · 518 chars*

AP-05 (Accounts Payable) — Blocker (manual). Makes the module Red. Condition: Invoices without distributions. When it applies: exception_type = Invoices Without Distributions. Source report: AP Period Close Exceptions. Remediation: Open each invoice and generate/validate distributions. Cannot be auto-run by Create Accounting. Timing: Before AP close. Note: Manual correction Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-06 — AP-06 Unconfirmed payment batches

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-06 · 471 chars*

AP-06 (Accounts Payable) — Blocker. Makes the module Red. Condition: Unconfirmed payment batches. When it applies: exception_type = Unconfirmed Payment Batches. Source report: AP Period Close Exceptions. Remediation: Confirm or cancel the Payment Process Request. Timing: Before AP close. Note: Count/sum each payment batch once. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-07 — AP-07 Unrecognized AP close exception

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-07 · 496 chars*

AP-07 (Accounts Payable) — Blocker. Makes the module Red. Condition: Unrecognized AP close exception. When it applies: Any exception type not explicitly classified by the skill. Source report: AP Period Close Exceptions. Remediation: Investigate; conservative default is Blocker. Timing: Before AP close. Note: Do not silently ignore new exception types. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-R01 — AP-R01 Future-dated payments

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-R01 · 492 chars*

AP-R01 (Accounts Payable) — Review. Can make the module Amber; not Red by itself. Condition: Future-dated payments. When it applies: exception_type = Future Dated Payments. Source report: AP Period Close Exceptions. Remediation: Confirm none should mature before close; expected for maturity-dated payments. Timing: Before AP close. Note: Review only Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-R02 — AP-R02 Invoice holds with Accounting Allowed = No

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-R02 · 639 chars*

AP-R02 (Accounts Payable) — Review / context. Can make the module Amber; not Red by itself. Condition: Invoice holds with Accounting Allowed = No. When it applies: AP Invoice on Hold filtered in-sheet to Accounting Allowed = No and invoice date on/before period end. Source report: AP Invoice on Hold. Remediation: Resolve accounting-blocking holds where required; payment-only holds do not drive the close verdict. Timing: Before AP close. Note: Invoice holds do not generally block period close. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-R03 — AP-R03 AP-to-GL variance

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-R03 · 631 chars*

AP-R03 (Accounts Payable) — Review / optional. Can make the module Amber; not Red by itself. Condition: AP-to-GL variance. When it applies: AP Trial Balance ending liability differs from the GL liability control balance. Source report: AP Trial Balance + GL Trial Balance - Detail. Remediation: Investigate the reconciling difference. AP skill treats non-zero within materiality as Amber when flagged expected. Timing: Before AP close. Note: Run only if requested/needed for reconciliation Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AP-NS — AP-NS Period status unavailable

*module AP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AP-NS · 571 chars*

AP-NS (Accounts Payable) — Not Assessed. Module is Not Assessed, never Green. Condition: Period status unavailable. When it applies: CAC Accounting Period Status missing or cannot confirm Open/Closed/Future status. Source report: CAC Accounting Period Status. Remediation: Record status as unavailable; do not treat this alone as Green. Timing: Before AP close. Note: A closed/future period makes a readiness verdict meaningless. Scope: Operating Unit or Ledger + Period Name. Primary reports: AP Period Close Exceptions; optional AP Invoice on Hold and AP Trial Balance.

#### EXCEL:AR-01 — AR-01 Unaccounted AR transactions

*module AR · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AR-01 · 580 chars*

AR-01 (Accounts Receivable) — Blocker. Makes the module Red. Condition: Unaccounted AR transactions. When it applies: AR Unaccounted Transaction Sweep (Sweep Now = No) returns unaccounted transactions. Source report: AR Unaccounted Transaction Sweep. Remediation: Run Create Accounting for Receivables; or sweep to next period if policy allows. Timing: Before AR close. Note: Use Reporting Level + Reporting Context, not a bare Operating Unit parameter. Scope: Operating Unit or Ledger + Period Name. Primary reports: AR Unaccounted Transaction Sweep and AR Autoinvoice Interface.

#### EXCEL:AR-02 — AR-02 AutoInvoice interface errors

*module AR · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AR-02 · 487 chars*

AR-02 (Accounts Receivable) — Blocker. Makes the module Red. Condition: AutoInvoice interface errors. When it applies: AR Autoinvoice Interface returns interface errors. Source report: AR Autoinvoice Interface. Remediation: Correct interface rows and resubmit AutoInvoice Import. Timing: Before AR close. Note: Report takes Operating Unit; no Period parameter. Scope: Operating Unit or Ledger + Period Name. Primary reports: AR Unaccounted Transaction Sweep and AR Autoinvoice Interface.

#### EXCEL:AR-03 — AR-03 Incomplete transactions

*module AR · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AR-03 · 423 chars*

AR-03 (Accounts Receivable) — Blocker. Makes the module Red. Condition: Incomplete transactions. When it applies: Transactions not complete and therefore not accounted. Source report: AR Unaccounted Transaction Sweep / AR analysis. Remediation: Complete the transactions. Timing: Before AR close. Scope: Operating Unit or Ledger + Period Name. Primary reports: AR Unaccounted Transaction Sweep and AR Autoinvoice Interface.

#### EXCEL:AR-04 — AR-04 AR-to-GL variance over materiality

*module AR · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AR-04 · 589 chars*

AR-04 (Accounts Receivable) — Blocker. Makes the module Red. Condition: AR-to-GL variance over materiality. When it applies: Optional AR to GL Reconciliation shows a variance over the agreed materiality. Source report: AR to GL Reconciliation (fallback) / AR Aging to GL Reconciliation. Remediation: Investigate the reconciling difference. Timing: Before AR close. Note: For AR Aging to GL Reconciliation always pass Period From = first period of financial year. Scope: Operating Unit or Ledger + Period Name. Primary reports: AR Unaccounted Transaction Sweep and AR Autoinvoice Interface.

#### EXCEL:AR-R01 — AR-R01 Unapplied / unidentified receipts

*module AR · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AR-R01 · 469 chars*

AR-R01 (Accounts Receivable) — Review. Can make the module Amber; not Red by itself. Condition: Unapplied / unidentified receipts. When it applies: Unapplied or unidentified receipt balances exist. Source report: AR analysis. Remediation: Apply receipts; not a close blocker by itself in this skill. Timing: Before AR close. Note: Review only Scope: Operating Unit or Ledger + Period Name. Primary reports: AR Unaccounted Transaction Sweep and AR Autoinvoice Interface.

#### EXCEL:AR-NS — AR-NS Period status unavailable

*module AR · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel AR-NS · 491 chars*

AR-NS (Accounts Receivable) — Not Assessed. Module is Not Assessed, never Green. Condition: Period status unavailable. When it applies: CAC Accounting Period Status missing or cannot confirm Open/Closed/Future status. Source report: CAC Accounting Period Status. Remediation: Record status as unavailable; do not treat this alone as Green. Timing: Before AR close. Scope: Operating Unit or Ledger + Period Name. Primary reports: AR Unaccounted Transaction Sweep and AR Autoinvoice Interface.

#### EXCEL:INV-01 — INV-01 Pending material transactions / interface backlog

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-01 · 640 chars*

INV-01 (Inventory / Costing) — Blocker. Makes the module Red. Condition: Pending material transactions / interface backlog. When it applies: INV Period Close Pending Transactions returns pending material transactions or interface backlog. Source report: INV Period Close Pending Transactions. Remediation: Resolve pending rows and resubmit the relevant interface manager. Timing: Per inventory org, before INV close. Note: Includes pending material and interface transactions identified by the report. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:INV-02 — INV-02 Missing WIP accounting

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-02 · 489 chars*

INV-02 (Inventory / Costing) — Blocker. Makes the module Red. Condition: Missing WIP accounting. When it applies: CAC Missing WIP Accounting Transactions returns rows for the org and period. Source report: CAC Missing WIP Accounting Transactions. Remediation: Run Cost Manager / create accounting for WIP. Timing: Per inventory org, before INV close. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:INV-03 — INV-03 Missing receiving accounting

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-03 · 498 chars*

INV-03 (Inventory / Costing) — Blocker. Makes the module Red. Condition: Missing receiving accounting. When it applies: CAC Missing Receiving Accounting Transactions returns rows for the org and period. Source report: CAC Missing Receiving Accounting Transactions. Remediation: Run Create Accounting for receiving. Timing: Per inventory org, before INV close. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:INV-04 — INV-04 Pending inventory cost adjustments

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-04 · 465 chars*

INV-04 (Inventory / Costing) — Blocker. Makes the module Red. Condition: Pending inventory cost adjustments. When it applies: CAC Inventory Pending Cost Adjustment returns rows. Source report: CAC Inventory Pending Cost Adjustment. Remediation: Process the pending cost adjustment. Timing: Per inventory org, before INV close. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:INV-05 — INV-05 Pending WIP / ICP PII cost adjustments

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status NOT_APPLICABLE · Excel INV-05 · 586 chars*

INV-05 (Inventory / Costing) — Blocker. Condition: Pending WIP / ICP PII cost adjustments. When it applies: CAC ICP PII WIP Pending Cost Adjustment returns rows. Source report: CAC ICP PII WIP Pending Cost Adjustment. Remediation: Process the pending cost adjustment. Timing: Per inventory org, before INV close. Note: Relevant where ICP PII/costing functionality applies. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope. Status: not applicable at Terex (ICP/PII costing is not used); report N/A.

#### EXCEL:INV-R01 — INV-R01 Uninvoiced receipts / accrual reconciliation

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-R01 · 626 chars*

INV-R01 (Inventory / Costing) — Review. Can make the module Amber; not Red by itself. Condition: Uninvoiced receipts / accrual reconciliation. When it applies: CST Uninvoiced Receipts or CST AP and PO Accrual Reconciliation returns aged/accrual items. Source report: CST Uninvoiced Receipts / CST AP and PO Accrual Reconciliation. Remediation: Period-end accrual; reconcile to GL. Timing: Before INV close. Note: Review in the Inventory skill; also covered by the Purchasing close skill. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:INV-R02 — INV-R02 Subinventory value vs GL

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-R02 · 598 chars*

INV-R02 (Inventory / Costing) — Review. Can make the module Amber; not Red by itself. Condition: Subinventory value vs GL. When it applies: CST Period Close Subinventory Value differs from GL inventory balance. Source report: CST Period Close Subinventory Value + GL Trial Balance - Detail. Remediation: Perform Inventory-to-GL tie-out and investigate differences. Timing: Before INV close. Note: Subledger-to-GL skill treats variance over materiality as Red. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:INV-NS — INV-NS Organization access or period status missing

*module INV · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel INV-NS · 619 chars*

INV-NS (Inventory / Costing) — Not Assessed. Module is Not Assessed, never Green. Condition: Organization access or period status missing. When it applies: Responsibility lacks org access, or CAC Accounting Period Status cannot confirm each org is Open/not Never Opened. Source report: CAC Accounting Period Status. Remediation: Resolve access/status before relying on a Green result. Timing: Per inventory org. Note: No rows under an inaccessible org can look like a false Green. Scope: Organization Code(s) + Period, assessed per inventory organization. Responsibility must have access to every organization in scope.

#### EXCEL:FA-01 — FA-01 Unposted mass-additions backlog

*module FA · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel FA-01 · 522 chars*

FA-01 (Fixed Assets) — Blocker. Makes the module Red. Condition: Unposted mass-additions backlog. When it applies: FA Unposted Mass Additions returns unposted additions; New lines are ready to post. Source report: FA Unposted Mass Additions. Remediation: Review and post via FA Mass Additions Upload / Post Mass Additions. Timing: Per book, before FA close. Note: Statuses include New, On Hold and Merged. Scope: Asset Book + Period. FA periods are per book; do not use CAC Accounting Period Status as the FA period check.

#### EXCEL:FA-02 — FA-02 Depreciation not run for the period

*module FA · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel FA-02 · 513 chars*

FA-02 (Fixed Assets) — Blocker. Makes the module Red. Condition: Depreciation not run for the period. When it applies: FA Depreciation by period shows latest depreciation period before the target period. Source report: FA Depreciation by period. Remediation: Run Depreciation for the target period. Timing: Per book, before FA close. Note: Latest period with depreciation rows indicates last run. Scope: Asset Book + Period. FA periods are per book; do not use CAC Accounting Period Status as the FA period check.

#### EXCEL:FA-03 — FA-03 FA-to-GL reconciliation variance over materiality

*module FA · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel FA-03 · 594 chars*

FA-03 (Fixed Assets) — Blocker. Makes the module Red. Condition: FA-to-GL reconciliation variance over materiality. When it applies: FA Journal Entry Reserve Ledger differs from GL asset/accumulated-depreciation accounts over materiality. Source report: FA Journal Entry Reserve Ledger + GL Trial Balance - Detail. Remediation: Investigate the difference. Timing: Per book, before FA close. Note: Optional in module skill; Red when over materiality in subledger reconciliation. Scope: Asset Book + Period. FA periods are per book; do not use CAC Accounting Period Status as the FA period check.

#### EXCEL:FA-R01 — FA-R01 Pending additions, adjustments or retirements

*module FA · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel FA-R01 · 421 chars*

FA-R01 (Fixed Assets) — Review. Can make the module Amber; not Red by itself. Condition: Pending additions, adjustments or retirements. When it applies: Transactions are not yet processed. Source report: FA analysis. Remediation: Process before close. Timing: Per book, before FA close. Note: Review only Scope: Asset Book + Period. FA periods are per book; do not use CAC Accounting Period Status as the FA period check.

#### EXCEL:FA-NS — FA-NS Mass-additions source unconfirmed

*module FA · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel FA-NS · 451 chars*

FA-NS (Fixed Assets) — Not Assessed. Module is Not Assessed, never Green. Condition: Mass-additions source unconfirmed. When it applies: FA Unposted Mass Additions is missing or its backlog cannot be confirmed. Source report: FA Unposted Mass Additions. Remediation: Report Not Assessed; do not report a false Green. Timing: Per book. Scope: Asset Book + Period. FA periods are per book; do not use CAC Accounting Period Status as the FA period check.

#### EXCEL:PO-01 — PO-01 AP/PO accrual reconciliation variance over materiality

*module PO · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel PO-01 · 539 chars*

PO-01 (Purchasing) — Blocker. Makes the module Red. Condition: AP/PO accrual reconciliation variance over materiality. When it applies: CST AP and PO Accrual Reconciliation net accrual variance exceeds materiality. Source report: CST AP and PO Accrual Reconciliation. Remediation: Investigate write-offs and mismatched invoices before close. Timing: Default > $1,000 net variance. Note: Threshold is configurable in the skill. Scope: Operating Unit + Period. Defaults: accrual materiality $1,000; uninvoiced age 30 days; minimum line $100.

#### EXCEL:PO-02 — PO-02 Aged uninvoiced receipts above threshold

*module PO · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel PO-02 · 531 chars*

PO-02 (Purchasing) — Blocker. Makes the module Red. Condition: Aged uninvoiced receipts above threshold. When it applies: Uninvoiced receipt lines older than the aging threshold and above the line amount floor. Source report: CST Uninvoiced Receipts. Remediation: Chase missing invoices or resolve the receipt; aged lines remain in accrual. Timing: Default > 30 days and > $100/line. Note: Thresholds are configurable. Scope: Operating Unit + Period. Defaults: accrual materiality $1,000; uninvoiced age 30 days; minimum line $100.

#### EXCEL:PO-03 — PO-03 Accrual snapshot older than period end

*module PO · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel PO-03 · 489 chars*

PO-03 (Purchasing) — Blocker (data). Makes the module Red. Condition: Accrual snapshot older than period end. When it applies: The accrual reload snapshot/load request predates period end. Source report: CST AP and PO Accrual Reconciliation. Remediation: Run the accrual load and re-assess. Until then, mark Not Assessable, never Green. Timing: Snapshot must cover period end. Scope: Operating Unit + Period. Defaults: accrual materiality $1,000; uninvoiced age 30 days; minimum line $100.

#### EXCEL:PO-R01 — PO-R01 PO period status anomaly

*module PO · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel PO-R01 · 439 chars*

PO-R01 (Purchasing) — Review. Can make the module Amber; not Red by itself. Condition: PO period status anomaly. When it applies: PO period already closed or prior period still open. Source report: CAC Accounting Period Status. Remediation: Resolve period statuses with GL/INV owner. Timing: Before PO close. Note: Review only Scope: Operating Unit + Period. Defaults: accrual materiality $1,000; uninvoiced age 30 days; minimum line $100.

#### EXCEL:PO-R02 — PO-R02 Open POs past need-by date

*module PO · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel PO-R02 · 454 chars*

PO-R02 (Purchasing) — Review. Can make the module Amber; not Red by itself. Condition: Open POs past need-by date. When it applies: PO Headers and Lines shows old open orders past need-by. Source report: PO Headers and Lines. Remediation: Close/cancel candidates as housekeeping. Timing: Before PO close. Note: Does not block close by itself Scope: Operating Unit + Period. Defaults: accrual materiality $1,000; uninvoiced age 30 days; minimum line $100.

#### EXCEL:CE-01 — CE-01 Unreconciled bank statement lines

*module CE · type CLOSE_EVENT · source EXCEL_BLOCKERS · status OUT_OF_SCOPE · Excel CE-01 · 519 chars*

CE-01 (Cash Management) — Blocker. Condition: Unreconciled bank statement lines. When it applies: CE Transactions Available for Reconciliation returns open statement lines. Source report: CE Transactions Available for Reconciliation. Remediation: Reconcile or clear the open lines. Timing: Before CE close. Scope: Bank Account(s) + Period/statement date range. Responsibility must access every bank account in scope. Status: Cash Management is out of scope for the current close assessment; report it as N/A, not Green.

#### EXCEL:CE-02 — CE-02 Bank-to-GL cash variance over materiality

*module CE · type CLOSE_EVENT · source EXCEL_BLOCKERS · status OUT_OF_SCOPE · Excel CE-02 · 533 chars*

CE-02 (Cash Management) — Blocker. Condition: Bank-to-GL cash variance over materiality. When it applies: CE General Ledger Reconciliation shows a bank/GL cash account variance over materiality. Source report: CE General Ledger Reconciliation. Remediation: Investigate the bank-to-GL difference. Timing: Before CE close. Scope: Bank Account(s) + Period/statement date range. Responsibility must access every bank account in scope. Status: Cash Management is out of scope for the current close assessment; report it as N/A, not Green.

#### EXCEL:CE-R01 — CE-R01 Statement import errors / missing statements

*module CE · type CLOSE_EVENT · source EXCEL_BLOCKERS · status OUT_OF_SCOPE · Excel CE-R01 · 543 chars*

CE-R01 (Cash Management) — Review. Condition: Statement import errors / missing statements. When it applies: CE Bank Statement and Reconciliation shows import errors or missing statements. Source report: CE Bank Statement and Reconciliation. Remediation: Import or correct the statement. Timing: Before CE close. Note: Review only Scope: Bank Account(s) + Period/statement date range. Responsibility must access every bank account in scope. Status: Cash Management is out of scope for the current close assessment; report it as N/A, not Green.

#### EXCEL:GL-01 — GL-01 Subledger periods still Open

*module GL · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel GL-01 · 484 chars*

GL-01 (General Ledger) — Blocker. Makes the module Red. Condition: Subledger periods still Open. When it applies: GL Period Status shows one or more subledger periods still Open for the period. Source report: GL Period Status. Remediation: Close AP, AR, Inventory/Costing and FA first; clear their blockers. Timing: Before GL close. Note: Month-end sequence puts subledgers before GL. Scope: Ledger + Period (+ Chart of Accounts if needed). Run after subledgers are closed/reconciled.

#### EXCEL:GL-02 — GL-02 Unposted journals

*module GL · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel GL-02 · 421 chars*

GL-02 (General Ledger) — Blocker. Makes the module Red. Condition: Unposted journals. When it applies: GL Journals returns journals with posted = No for the period. Source report: GL Journals. Remediation: Run Posting. For adjusting/top-side entries, load through GL Journal Upload and then post. Timing: Before GL close. Scope: Ledger + Period (+ Chart of Accounts if needed). Run after subledgers are closed/reconciled.

#### EXCEL:GL-03 — GL-03 Journals in error / Journal Import errors

*module GL · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel GL-03 · 406 chars*

GL-03 (General Ledger) — Blocker. Makes the module Red. Condition: Journals in error / Journal Import errors. When it applies: GL Journals or Journal Import output contains error journals. Source report: GL Journals / Journal Import. Remediation: Fix the cause and repost/reimport. Timing: Before GL close. Scope: Ledger + Period (+ Chart of Accounts if needed). Run after subledgers are closed/reconciled.

#### EXCEL:GL-04 — GL-04 Trial balance out of balance / suspense balances

*module GL · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel GL-04 · 510 chars*

GL-04 (General Ledger) — Blocker. Makes the module Red. Condition: Trial balance out of balance / suspense balances. When it applies: GL Trial Balance - Detail shows an unbalanced trial balance or suspense balance. Source report: GL Trial Balance - Detail. Remediation: Investigate suspense and unbalanced sources. Timing: Before GL close. Note: Optional report in skill; condition is still classified Blocker. Scope: Ledger + Period (+ Chart of Accounts if needed). Run after subledgers are closed/reconciled.

#### EXCEL:GL-R01 — GL-R01 Untranslated or unrevalued balances

*module GL · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel GL-R01 · 449 chars*

GL-R01 (General Ledger) — Review. Can make the module Amber; not Red by itself. Condition: Untranslated or unrevalued balances. When it applies: Foreign-currency ledgers have balances requiring translation or revaluation. Source report: GL analysis. Remediation: Run Translation or Revaluation if required. Timing: Before GL close. Note: Review only Scope: Ledger + Period (+ Chart of Accounts if needed). Run after subledgers are closed/reconciled.

#### EXCEL:REC-01 — REC-01 AP liability does not tie to GL

*module REC · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel REC-01 · 561 chars*

REC-01 (Subledger-to-GL Reconciliation) — Blocker. Makes the module Red. Condition: AP liability does not tie to GL. When it applies: AP Trial Balance liability ending balance differs from GL liability control account. Source report: AP Trial Balance + GL Trial Balance - Detail. Remediation: Investigate the AP/GL control-account difference. Timing: After AP readiness, before GL close. Note: Variance = subledger balance − GL balance. Scope: Ledger + Period. Default materiality = 0 unless the user specifies a tolerance. Any variance over materiality is Red.

#### EXCEL:REC-02 — REC-02 AR closing balance does not tie to GL

*module REC · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel REC-02 · 635 chars*

REC-02 (Subledger-to-GL Reconciliation) — Blocker. Makes the module Red. Condition: AR closing balance does not tie to GL. When it applies: AR closing/aging balance differs from GL closing balance for a receivable account. Source report: AR Aging to GL Reconciliation / AR to GL Reconciliation. Remediation: Investigate the AR/GL difference; use Customer Differences explainer if needed. Timing: After AR readiness, before GL close. Note: Fallback AR to GL Reconciliation ties period Receivables activity only. Scope: Ledger + Period. Default materiality = 0 unless the user specifies a tolerance. Any variance over materiality is Red.

#### EXCEL:REC-03 — REC-03 Inventory value does not tie to GL

*module REC · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel REC-03 · 583 chars*

REC-03 (Subledger-to-GL Reconciliation) — Blocker. Makes the module Red. Condition: Inventory value does not tie to GL. When it applies: CST Period Close Subinventory Value differs from GL inventory accounts over materiality. Source report: CST Period Close Subinventory Value + GL Trial Balance - Detail. Remediation: Investigate the Inventory/GL difference. Timing: After INV readiness, before GL close. Note: Include accrual reconciliation where relevant. Scope: Ledger + Period. Default materiality = 0 unless the user specifies a tolerance. Any variance over materiality is Red.

#### EXCEL:REC-04 — REC-04 FA cost/reserve does not tie to GL

*module REC · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel REC-04 · 545 chars*

REC-04 (Subledger-to-GL Reconciliation) — Blocker. Makes the module Red. Condition: FA cost/reserve does not tie to GL. When it applies: FA cost + reserve balances differ from GL asset/accumulated-depreciation accounts over materiality. Source report: FA Journal Entry Reserve Ledger + GL Trial Balance - Detail. Remediation: Investigate the FA/GL difference. Timing: After FA readiness, before GL close. Note: Per book. Scope: Ledger + Period. Default materiality = 0 unless the user specifies a tolerance. Any variance over materiality is Red.

#### EXCEL:REC-NS — REC-NS Control-account mapping unknown

*module REC · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel REC-NS · 501 chars*

REC-NS (Subledger-to-GL Reconciliation) — Not Assessed. Module is Not Assessed, never Green. Condition: Control-account mapping unknown. When it applies: The instance does not provide a known subledger control-account mapping. Source report: GL Trial Balance - Detail / setup. Remediation: State that the mapping is unknown; do not report a false tie. Timing: Before sign-off. Scope: Ledger + Period. Default materiality = 0 unless the user specifies a tolerance. Any variance over materiality is Red.

#### EXCEL:CP-01 — CP-01 Close-family concurrent request ended in Error

*module CP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel CP-01 · 603 chars*

CP-01 (Close Process) — Blocker. Makes the module Red. Condition: Close-family concurrent request ended in Error. When it applies: A Create Accounting, Transfer to GL, Journal Import, Posting, Cost Manager, Depreciation, AutoInvoice or other close-family request has Completed = Error. Source report: FND Concurrent Requests. Remediation: Open the request log, fix the cause and resubmit. Timing: Throughout close. Note: Module results may be stale until the error is cleared. Cross-module health check using FND Concurrent Requests with Requested By = <null>. Run first and repeat throughout the close.

#### EXCEL:CP-02 — CP-02 Pending/Inactive request with no manager

*module CP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel CP-02 · 485 chars*

CP-02 (Close Process) — Blocker. Makes the module Red. Condition: Pending/Inactive request with no manager. When it applies: A close-family request is Pending or Inactive because no concurrent manager is available. Source report: FND Concurrent Requests. Remediation: Check that the concurrent manager is up and the request can run. Timing: Throughout close. Cross-module health check using FND Concurrent Requests with Requested By = <null>. Run first and repeat throughout the close.

#### EXCEL:CP-R01 — CP-R01 Close request completed with Warning

*module CP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel CP-R01 · 504 chars*

CP-R01 (Close Process) — Review. Can make the module Amber; not Red by itself. Condition: Close request completed with Warning. When it applies: A close-family request has Completed = Warning. Source report: FND Concurrent Requests. Remediation: Check the log; usually proceed after confirming the warning is acceptable. Timing: Throughout close. Note: Amber, not Red by itself Cross-module health check using FND Concurrent Requests with Requested By = <null>. Run first and repeat throughout the close.

#### EXCEL:CP-R02 — CP-R02 Close request running far longer than normal

*module CP · type CLOSE_EVENT · source EXCEL_BLOCKERS · status ACTIVE · Excel CP-R02 · 510 chars*

CP-R02 (Close Process) — Watch. Can make the module Amber; not Red by itself. Condition: Close request running far longer than normal. When it applies: A close-family request is abnormally long-running. Source report: FND Concurrent Requests. Remediation: Check locks/contention before assuming it will finish. Timing: Throughout close. Note: Watch/Amber in the close-process monitor Cross-module health check using FND Concurrent Requests with Requested By = <null>. Run first and repeat throughout the close.

### Close steps (Excel)

#### STEP:1 — Close step 1: Capture scope and close parameters

*module ALL · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 382 chars*

Close step 1 of 16 — Prepare — All: Capture scope and close parameters. Scope / reports: Ledger, Period, OU(s), Inventory Org(s), FA Book if used, Bank Account(s) if used, materiality. Entry criteria: User has supplied scope. Exit / completion: All required inputs recorded; Payroll excluded unless separately requested. Owner: Close owner. Evidence to retain: Scope & Inputs sheet.

#### STEP:2 — Close step 2: Resolve responsibilities and verify scope access

*module ALL · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 403 chars*

Close step 2 of 16 — Prepare — All: Resolve responsibilities and verify scope access. Depends on step(s) 1. Scope / reports: One responsibility per module with access to the OU/Ledger/Org/Book/Bank Account. Entry criteria: Scope captured. Exit / completion: Every module passes its scope check; missing access marked Not Assessed. Owner: Close owner / EBS admin. Evidence to retain: Responsibility list.

#### STEP:3 — Close step 3: Run baseline close-process health check

*module CP · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 410 chars*

Close step 3 of 16 — Monitor — Close Process: Run baseline close-process health check. Depends on step(s) 2. Scope / reports: FND Concurrent Requests; Started within Days = 3; Requested By = <null>. Entry criteria: Responsibilities available. Exit / completion: No close-family Error or Pending/Inactive-no-manager; warnings reviewed. Owner: Concurrent program owner. Evidence to retain: Close_Process_Monitor.

#### STEP:4 — Close step 4: Assess AP and clear all AP blockers

*module AP · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 383 chars*

Close step 4 of 16 — Assess & clear — Accounts Payable: Assess AP and clear all AP blockers. Depends on step(s) 3. Scope / reports: OU/Ledger + Period; AP Period Close Exceptions. Entry criteria: AP responsibility and scope valid. Exit / completion: AP Green: no AP blockers; period is Open; evidence saved. Owner: AP owner. Evidence to retain: AP Close Readiness / AP report sheets.

#### STEP:5 — Close step 5: Assess AR and clear all AR blockers

*module AR · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 431 chars*

Close step 5 of 16 — Assess & clear — Accounts Receivable: Assess AR and clear all AR blockers. Depends on step(s) 3. Scope / reports: OU/Ledger + Period; AR Unaccounted Transaction Sweep + AR Autoinvoice Interface. Entry criteria: AR responsibility and scope valid. Exit / completion: AR Green: no unaccounted AR, AutoInvoice errors or incomplete transactions. Owner: AR owner. Evidence to retain: AR_Close_Readiness / AR reports.

#### STEP:6 — Close step 6: Assess each inventory org and clear all blockers

*module INV · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 446 chars*

Close step 6 of 16 — Assess & clear — Inventory / Costing: Assess each inventory org and clear all blockers. Depends on step(s) 3. Scope / reports: Organization Code(s) + Period. Entry criteria: Inventory/Cost responsibility has access to every org. Exit / completion: Each org Green: no pending transactions, missing accounting or pending cost adjustments. Owner: Inventory/Cost owner. Evidence to retain: INV_Close_Readiness / per-org evidence.

#### STEP:7 — Close step 7: Assess each named book and clear all FA blockers

*module FA · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 446 chars*

Close step 7 of 16 — Assess & clear — Fixed Assets: Assess each named book and clear all FA blockers. Depends on step(s) 3. Scope / reports: Book + Period. Entry criteria: An FA book is named and Assets responsibility can access it. Exit / completion: Per book: additions posted, depreciation run, FA/GL variance within materiality. Owner: FA owner. Evidence to retain: FA_Close_Readiness / FA reports. Note: N/A only when no FA book is in scope.

#### STEP:8 — Close step 8: Assess receipt accrual and clear blockers

*module PO · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 493 chars*

Close step 8 of 16 — Assess & clear — Purchasing: Assess receipt accrual and clear blockers. Depends on step(s) 3. Scope / reports: OU + Period; accrual and uninvoiced receipts reports. Entry criteria: Purchasing responsibility and scope valid. Exit / completion: Current accrual snapshot; variance and aged backlog within configured thresholds. Owner: Purchasing owner. Evidence to retain: PO_Close_Readiness / PO_Accrual_Recon / PO_Uninvoiced. Note: Optional unless PO/accruals are in scope.

#### STEP:9 — Close step 9: Assess bank reconciliation and clear blockers

*module CE · type CLOSE_STEP · source EXCEL_SEQUENCE · status OUT_OF_SCOPE · 541 chars*

Close step 9 of 16 — Assess & clear — Cash Management: Assess bank reconciliation and clear blockers. Depends on step(s) 3. Scope / reports: Bank Account(s) + Period/statement range. Entry criteria: CE responsibility has access to every bank account. Exit / completion: No unreconciled lines; bank/GL variance within materiality. Owner: Treasury / CE owner. Evidence to retain: CE_Recon_Readiness / Unreconciled_Lines / GL_Cash_Recon. Note: Optional unless CE is in scope. Status: Cash Management is out of scope for now; mark this step N/A.

#### STEP:10 — Close step 10: Tie AP, AR, Inventory and FA control balances to GL

*module REC · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 517 chars*

Close step 10 of 16 — Reconcile — Subledger-to-GL: Tie AP, AR, Inventory and FA control balances to GL. Depends on step(s) 4,5,6,7. Scope / reports: Ledger + Period; module balance reports + GL Trial Balance - Detail. Entry criteria: Included subledgers are Green or variances are understood. Exit / completion: All included balances tie within materiality; no unknown control-account mapping. Owner: Finance / GL owner. Evidence to retain: Subledger_GL_Recon. Note: Recommended; mark N/A only if explicitly excluded.

#### STEP:11 — Close step 11: Investigate and resolve reconciliation variances

*module REC · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 427 chars*

Close step 11 of 16 — Clear — Subledger-to-GL: Investigate and resolve reconciliation variances. Depends on step(s) 10. Scope / reports: Variance details and AR explainer if needed. Entry criteria: A variance exceeds materiality or mapping is unclear. Exit / completion: Variance cleared, or documented/resolved before GL close; re-run recon. Owner: Finance / module owners. Evidence to retain: Updated reconciliation evidence.

#### STEP:12 — Close step 12: Refresh close-program health before GL close

*module CP · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 426 chars*

Close step 12 of 16 — Monitor — Close Process: Refresh close-program health before GL close. Depends on step(s) 11. Scope / reports: FND Concurrent Requests for the close-family programs. Entry criteria: Accounting/transfer/depreciation/import jobs have been run. Exit / completion: No Error or Pending/Inactive-no-manager; warnings reviewed. Owner: Concurrent program owner. Evidence to retain: Updated Close_Process_Monitor.

#### STEP:13 — Close step 13: Run GL readiness assessment

*module GL · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 496 chars*

Close step 13 of 16 — Assess — General Ledger: Run GL readiness assessment. Depends on step(s) 12. Scope / reports: Ledger + Period; GL Period Status + GL Journals; optional GL Trial Balance - Detail. Entry criteria: Subledgers are closed/reconciled and close programs are healthy. Exit / completion: GL readiness list captured: open subledger periods, unposted/error journals, suspense/TB issues. Owner: GL owner. Evidence to retain: GL_Close_Readiness / GL_Period_Status / GL_Unposted_Journals.

#### STEP:14 — Close step 14: Post/correct journals and resolve GL blockers

*module GL · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 439 chars*

Close step 14 of 16 — Clear — General Ledger: Post/correct journals and resolve GL blockers. Depends on step(s) 13. Scope / reports: GL Journals and trial balance details. Entry criteria: Any unposted journal, error journal, suspense balance or open subledger period. Exit / completion: All journals posted, subledger periods closed, trial balance in balance; re-run GL assessment. Owner: GL owner. Evidence to retain: Updated GL evidence.

#### STEP:15 — Close step 15: Close the GL period

*module GL · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 389 chars*

Close step 15 of 16 — Close — General Ledger: Close the GL period. Depends on step(s) 14. Scope / reports: GL period-close function for Ledger + Period. Entry criteria: GL assessment is Green and all prerequisite module evidence is complete. Exit / completion: GL period status = Closed; close request/process completed normally. Owner: GL owner. Evidence to retain: Final GL close status.

#### STEP:16 — Close step 16: Save evidence and sign off the close

*module ALL · type CLOSE_STEP · source EXCEL_SEQUENCE · status ACTIVE · 412 chars*

Close step 16 of 16 — Sign off — All: Save evidence and sign off the close. Depends on step(s) 15. Scope / reports: All module dashboards, report sheets, request IDs and reconciliation evidence. Entry criteria: GL period closed. Exit / completion: All in-scope rows Complete; exceptions/Not Assessed explicitly documented; evidence archived. Owner: Controller / close owner. Evidence to retain: Final close pack.

### Module gates (Excel)

#### GATE:AP — Module gate: AP

*module AP · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 467 chars*

Module gate — AP: Ready only when its evidence is complete. Primary evidence: AP Period Close Exceptions. Exit criteria: No unaccounted distributions/payments/events, no invoices without distributions, no unconfirmed batches; AP period open; optional AP/GL tie-out within materiality. Blocked when: Any AP Blocker present. Evidence recorded in: AP Close Readiness / AP Period Close Exceptions. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:AR — Module gate: AR

*module AR · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 457 chars*

Module gate — AR: Ready only when its evidence is complete. Primary evidence: AR Unaccounted Transaction Sweep + AR Autoinvoice Interface. Exit criteria: No unaccounted AR, AutoInvoice errors or incomplete transactions; optional AR/GL tie-out within materiality. Blocked when: Any AR Blocker present. Evidence recorded in: AR_Close_Readiness / AR_Unaccounted / AR_AutoInvoice_Errors. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:INV — Module gate: Inventory / Costing

*module INV · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 519 chars*

Module gate — Inventory / Costing: Ready only when its evidence is complete. Primary evidence: INV Period Close Pending Transactions + missing accounting reports + pending cost adjustment reports. Exit criteria: Per org: no pending transactions, missing WIP/receiving accounting or pending cost adjustments. Blocked when: Any INV Blocker or inaccessible org. Evidence recorded in: INV_Close_Readiness / Pending_Transactions / Missing_Accounting. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:FA — Module gate: Fixed Assets

*module FA · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 431 chars*

Module gate — Fixed Assets: Ready only when its evidence is complete. Primary evidence: FA Depreciation by period + FA Unposted Mass Additions. Exit criteria: Per book: additions posted, depreciation run, optional FA/GL tie-out within materiality. Blocked when: Any FA Blocker. Evidence recorded in: FA_Close_Readiness / FA_Mass_Additions / FA_Depreciation. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:PO — Module gate: Purchasing

*module PO · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 481 chars*

Module gate — Purchasing: Ready only when its evidence is complete. Primary evidence: CST AP and PO Accrual Reconciliation + CST Uninvoiced Receipts. Exit criteria: Current accrual snapshot; variance within materiality; no aged uninvoiced receipts above thresholds. Blocked when: Variance/backlog over threshold or stale snapshot. Evidence recorded in: PO_Close_Readiness / PO_Accrual_Recon / PO_Uninvoiced. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:CE — Module gate: Cash Management

*module CE · type MODULE_GATE · source EXCEL_SEQUENCE · status OUT_OF_SCOPE · 481 chars*

Module gate — Cash Management: Ready only when its evidence is complete. Primary evidence: CE Transactions Available for Reconciliation + CE General Ledger Reconciliation. Exit criteria: No unreconciled statement lines; bank/GL variance within materiality. Blocked when: Any CE Blocker. Evidence recorded in: CE_Recon_Readiness / Unreconciled_Lines / GL_Cash_Recon. Any Blocker means not Ready; missing report or access means Not Assessed. Status: out of scope for now; report N/A.

#### GATE:REC — Module gate: Subledger GL Recon

*module REC · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 422 chars*

Module gate — Subledger GL Recon: Ready only when its evidence is complete. Primary evidence: AP/AR/INV/FA balance sources + GL Trial Balance - Detail. Exit criteria: Every included subledger ties to its GL control account within materiality. Blocked when: Any variance over materiality or unknown mapping. Evidence recorded in: Subledger_GL_Recon. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:GL — Module gate: General Ledger

*module GL · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 459 chars*

Module gate — General Ledger: Ready only when its evidence is complete. Primary evidence: GL Period Status + GL Journals (+ optional GL Trial Balance - Detail). Exit criteria: All subledger periods closed; all journals posted; no error journals; trial balance in balance. Blocked when: Any GL Blocker. Evidence recorded in: GL_Close_Readiness / GL_Period_Status / GL_Unposted_Journals. Any Blocker means not Ready; missing report or access means Not Assessed.

#### GATE:CP — Module gate: Close Process

*module CP · type MODULE_GATE · source EXCEL_SEQUENCE · status ACTIVE · 408 chars*

Module gate — Close Process: Ready only when its evidence is complete. Primary evidence: FND Concurrent Requests. Exit criteria: No close-family request in Error or Pending/Inactive with no manager; warnings reviewed. Blocked when: Any Error or Pending-no-manager request. Evidence recorded in: Close_Process_Monitor / Close_Requests. Any Blocker means not Ready; missing report or access means Not Assessed.

### App 128 tool descriptions

#### TOOL:GL_READINESS — Gl readiness tool

*module GL · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel GL-02, GL-03 · 576 chars*

Returns one row per ledger (1003, 5001, 10001) for the period: GL period status, unposted journal count, error-status journal count, unbalanced batch count, GL interface row count, earliest and latest unposted date, the package readiness label and a refresh timestamp. The package labels unposted journals AMBER; under the close rules they are Blockers (GL-02). The interface count includes every row, not only errors. Future-dated and unverified counts are currently always 0. Tested NOV-2026: 2 s. Source: p10 GL Readiness — xxme_gl_summary_pkg.get_summary(period, db_link).

#### TOOL:GL_UNPOSTED — Gl unposted tool

*module GL · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel GL-02 · 370 chars*

Returns one row per unposted journal for the period: ledger, batch, journal name, source, category, effective date, batch balance status, entered and accounted debits and credits, and severity. Use it for journal-level detail behind GL-02 and GL-03. Tested NOV-2026: 11 journals, 0.3 s. Source: p11 Unposted Journals — xxme_gl_unposted_pkg.get_journals(period, db_link).

#### TOOL:PERIOD_STATUS — Period status tool

*module ALL · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel GL-01, AP-NS, AR-NS, PO-R01, INV-NS · 688 chars*

Returns the period status (Open, Closed, Future, Never Opened, Permanently Closed) for General Ledger, Payables, Receivables and Purchasing per ledger, and per inventory organization with its pending transaction count. A month offset selects the period (0 = current month, -1 = previous). Use it for GL-01 (subledger periods still open) and for the period-status Not Assessed checks. The matrix function returns HTML for display, so read the structured functions. Fixed Assets periods come from the FA close tool. Tested NOV-2026: under 1 s for the matrix, 4 s for the org details. Source: p60 Period Status — xxme_period_status_pkg.get_statuses / get_period_matrix / get_inv_org_details.

#### TOOL:APAR_EXCEPTIONS — Apar exceptions tool

*module AP_AR · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AP-01, AP-02, AP-03, AP-04, AR-01 · 679 chars*

Returns Payables (200) or Receivables (222) accounting-event exceptions for the period, per ledger, operating unit and entity: exception type (Processing/Accounting Error, Accounting Not Final, Not Transferred to GL, Unprocessed Event), event count, transaction count, earliest and latest date, oldest age and the package severity. All four types are Blockers under the close rules. Transactions that never got an accounting event are not included. Pages 20 and 30 show a session-cached copy. Tested NOV-2026: AP 1 CH unprocessed event, AR 0, about 1 s each. Source: p20 / p30 Accounting Exceptions — xxme_ap_ar_detail_pkg.get_summary(application_id 200 or 222, period, db_link).

#### TOOL:AP_HOLDS — Ap holds tool

*module AP · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AP-R02 · 459 chars*

Current-state AP invoice holds: ledger, operating unit, invoice, supplier, dates, amounts, outstanding amount, hold code, reason, hold age and severity. Not tied to the selected period. It does not yet return whether the hold code allows accounting, so it can support AP-R02 only partly. Deduplicate invoices before totaling outstanding amounts. Tested: 346 hold rows on 281 invoices, 2.5 s. Source: p21 AP Active Holds — xxme_ap_holds_pkg.get_holds(db_link).

#### TOOL:AR_UNAPPLIED — Ar unapplied tool

*module AR · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AR-R01 · 405 chars*

Current-state open unapplied and unidentified receipts: ledger, operating unit, receipt, customer, receipt and ledger currency, original, applied and unapplied amounts, accounted unapplied amount, age and severity. Not tied to the selected period. Keep receipt currency and ledger currency separate. Tested: 962 rows, 1.7 s. Source: p31 AR Unapplied Receipts — xxme_ar_unapplied_pkg.get_receipts(db_link).

#### TOOL:AP_SNAPSHOT — Ap snapshot tool

*module AP · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AP-R03, REC-01 · 585 chars*

A stored AP open-balance snapshot per ledger, company segment and as-of date, at invoice and liability-account level, with open accounted and entered amounts. It is historical, not live. Use only the exact ledger, company and as-of date shown. Amounts are ledger-functional; never total entered amounts across currencies. A period with no snapshot is Not Assessed. Current snapshots: 5001/120 as of 20-NOV-26 and 30-SEP-26, 1003/010 as of 30-SEP-26, none for 10001. Source: p22 AP Trial Balance snapshot — xx_ap_trial_balance_snap (loaded by xx_ap_trial_balance_pkg.populate_snapshot).

#### TOOL:AP_AGING — Ap aging tool

*module AP · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · 299 chars*

Supplier aging summary (current, 1 year, 2 years, 3+ years, unknown, total, invoice count) and invoice-level aging detail for a loaded AP snapshot. Analysis only; not a close event by itself. Source: p23 AP Snapshot Analysis — xx_ap_trial_balance_pkg.get_ap_aging_by_supplier / get_ap_aging_by_year.

#### TOOL:AP_GL_RECON — Ap gl recon tool

*module AP · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AP-R03, REC-01 · 456 chars*

One row per GL liability account for a loaded AP snapshot: AP open accounted amount, GL closing balance, period Payables, revaluation and non-Payables activity, YTD activity, variance (AP open minus GL closing) and AP not transferred to GL. A missing GL balance is unknown, not zero. A variance above materiality is a Blocker (REC-01). Needs a snapshot at the period end. Source: p24 GL AP Reconciliation — xx_ap_trial_balance_pkg.get_ap_gl_reconciliation.

#### TOOL:AR_SNAPSHOT — Ar snapshot tool

*module AR · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AR-04, REC-02 · 540 chars*

A stored AR open-item snapshot per ledger, company, period and aging definition, with accounted and entered balances as of the period end, receivable account and a control-account flag (6 receivable control accounts configured). Historical, not live. Aging headings come from the configured bucket. A period with no snapshot is Not Assessed. Current snapshots: 5001/120 OCT-2026 and SEP-2026, 1003/010 SEP-2026, none for 10001. Source: p32 AR Open Balance snapshot — xxme_ar_recon_v2_snap (loaded by xxme_ar_recon_v2_pkg.populate_snapshot).

#### TOOL:AR_AGING — Ar aging tool

*module AR · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · 221 chars*

Customer aging by configured bucket and open-item detail for a loaded AR snapshot. Analysis only; not a close event by itself. Source: p33 AR Aging Analysis — xxme_ar_recon_v2_pkg.get_aging_by_customer / get_aging_detail.

#### TOOL:AR_GL_RECON — Ar gl recon tool

*module AR · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel AR-04, REC-02 · 484 chars*

One row per receivable account with open AR for a loaded snapshot: AR open accounted amount, GL beginning balance, GL period net split into Receivables, revaluation and non-Receivables activity, GL ending balance, variance (AR open minus GL ending) and AR not transferred to GL (diagnostic only). Amounts are ledger-functional and debit-positive. A variance above materiality is a Blocker (REC-02, AR-04). Source: p34 GL AR Reconciliation — xxme_ar_recon_v2_pkg.get_gl_reconciliation.

#### TOOL:INV_PENDING — Inv pending tool

*module INV · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel INV-01 · 581 chars*

Per inventory organization and period: period status and pending transaction count, with detail by category (unprocessed material, uncosted material/WSM, pending WIP costing, WSM and landed-cost interfaces, shipping, receiving, pending material, shop-floor moves, incomplete work orders) split into required and recommended. Any required pending transaction is a Blocker for that organization (INV-01). Tested NOV-2026: 0 pending in every organization. Source: p60 / p61 / p62 Inventory pending transactions — xxme_period_status_pkg.get_inv_org_details, xxme_inv_pending_ui_pkg_v2.

#### TOOL:COST_SLA — Cost sla tool

*module INV · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel INV-02, INV-03 · 519 chars*

Cost Management (inventory, WIP and receiving) accounting-event exceptions for the period, by ledger and organization: processing or accounting errors, accounting not final, not transferred to GL and unprocessed events, with error-level drill-down. Supports INV-02 and INV-03 partly: transactions with no accounting event are not included. Built from an APEX session cache; not tested outside APEX yet. Source: p41 / p42 Cost Management SLA — xxme_exc_cache_pkg_v2, xxme_sla_summary_pkg_v2, xxme_sla_error_drill_pkg_v2.

#### TOOL:INV_GL_RECON — Inv gl recon tool

*module INV · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel INV-R02, REC-03 · 509 chars*

Per ledger and period reconciliation run: subinventory and intransit value against GL inventory accounts, with GL/SLA variance bridge, per-organization close and data-health status (open period, close-summary difference, missing on-hand data) and run status. Package tolerance is 1.00. A period with no completed run is Not Assessed. Tested: NOV-2026 runs completed for all three ledgers on 06-DEC-26. Source: p73 Inventory Reconciliation — xxme_inv_recon_pkg (runs in xxme_inv_recon_run and snapshot tables).

#### TOOL:FA_CLOSE — Fa close tool

*module FA · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel FA-02, FA-03, FA-R01, REC-04 · 612 chars*

One row per asset book (default CORPORATE books): book period status and close date, whether depreciation ran, depreciation amounts, unaccounted, not-final and not-transferred FA events, GL journals missing or unposted, FA vs GL expense difference, close status and reconciliation status. Use it for FA-02 (depreciation run) and the depreciation part of FA-03 / REC-04. It does not cover mass additions (FA-01) or cost and reserve balances. Tested NOV-2026: 5 books closed, depreciation run, matched, 3.4 s. Source: p71 Fixed Assets Close Status — xxme_fa_close_pkg.get_close_status(period, ledgers, book_class).

#### TOOL:FA_BRIDGE — Fa bridge tool

*module FA · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel FA-03, REC-04 · 294 chars*

Asset-level depreciation compared with SLA expense lines and posted GL journal lines for one book and period, with mapping status per GL line. Use it to explain an FA-to-GL depreciation difference. Source: p72 Fixed Assets Accounting Bridge — xxme_fa_close_pkg.get_asset_details / get_gl_lines.

#### TOOL:CLOSE_PROCESS — Close process tool

*module CP · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · Excel CP-01, CP-R01, CP-R02, GL-R01 · 523 chars*

Create Accounting runs (Payables, Receivables, Cost Management, Receiving) with request ID, status (Normal, Warning, Error), start and end times, run minutes, mode and transfer/post flags, plus the most recent revaluation and reversal runs per ledger. Covers CP-01 and CP-R01 for Create Accounting only; other close programs and pending/no-manager requests (CP-02) are not covered yet. Tested: under 1 s. Source: p70 Month-End Process Monitor — xxme_process_monitor_pkg.get_ca_executions / get_revaluations / get_reversals.

#### TOOL:DASHBOARD — Dashboard tool

*module ALL · type TOOL_DESCRIPTION · source APP128_TOOL · status ACTIVE · 371 chars*

Overview cards with counts by ledger: General Ledger issues, Payables SLA exceptions, Receivables SLA exceptions, Inventory/Cost Management SLA (on demand). Supporting context only; use the module tools for close decisions. Tested NOV-2026: GL 12, Payables 1, Receivables 0. Source: p1 Month End Dashboard — xxme_dashboard_pkg.get_overview_cards(period, db_link, app_id).

#### TOOL:CLOSE_KNOWLEDGE — Close knowledge tool

*module ALL · type TOOL_DESCRIPTION · source APP128_TOOL · status PLANNED · 362 chars*

Searches the published close knowledge (close events, steps, gates, policies and tool descriptions) and returns the matching rules in plain accounting language. Use it before answering readiness, classification or "what should I do" questions. It explains rules; it never supplies current numbers. Source: Planned (phase 4/5) — knowledge search over this corpus.

### App 128 coverage per module

#### COVERAGE:AP — App 128 coverage: Accounts Payable

*module AP · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 889 chars*

What app 128 can check today for Accounts Payable (coverage matrix v1, 6 Dec 2026). Checked: AP-03, AP-04, AP-NS. Checked only when a period-end snapshot or run is loaded (otherwise Not Assessed): AP-R03. Partly checked: AP-01 (Finds invoices whose accounting events are unprocessed or in error. Distributions that never got an accounting event (for example, not validated) are not found); AP-02 (Same event-based logic for payments. Payments with no accounting event are not found); AP-07 (There is no catch-all: the status logic must treat any unrecognised exception as a Blocker); AP-R02 (Lists all current holds. It has no "Accounting Allowed = No" flag and no period-end date filter). Not checked yet, so Not Assessed: AP-05 invoices without distributions; AP-06 unconfirmed payment batches; AP-R01 future-dated payments. A module with any Not Assessed required check cannot be Green.

#### COVERAGE:AR — App 128 coverage: Accounts Receivable

*module AR · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 497 chars*

What app 128 can check today for Accounts Receivable (coverage matrix v1, 6 Dec 2026). Checked: AR-R01, AR-NS. Checked only when a period-end snapshot or run is loaded (otherwise Not Assessed): AR-04. Partly checked: AR-01 (Event-based. Transactions with no accounting event are not found, and Reporting Level / Context is not used). Not checked yet, so Not Assessed: AR-02 autoinvoice interface errors; AR-03 incomplete transactions. A module with any Not Assessed required check cannot be Green.

#### COVERAGE:INV — App 128 coverage: Inventory / Costing

*module INV · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 644 chars*

What app 128 can check today for Inventory / Costing (coverage matrix v1, 6 Dec 2026). Checked: INV-01, INV-NS. Checked only when a period-end snapshot or run is loaded (otherwise Not Assessed): INV-R02. Partly checked: INV-02 (Finds WIP events in error or not transferred, and uncosted WIP. WIP transactions with no accounting at all are not found. Not tested live); INV-03 (Same limitation for receiving transactions. Not tested live). Not checked yet, so Not Assessed: INV-04 pending inventory cost adjustments; INV-R01 uninvoiced receipts / accrual reconciliation. N/A: INV-05. A module with any Not Assessed required check cannot be Green.

#### COVERAGE:FA — App 128 coverage: Fixed Assets

*module FA · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 521 chars*

What app 128 can check today for Fixed Assets (coverage matrix v1, 6 Dec 2026). Checked: FA-02. Partly checked: FA-03 (Compares depreciation expense (FA vs SLA vs GL). Cost and reserve balances are not compared to GL); FA-R01 (Finds unaccounted FA events. Pending additions, adjustments or retirements that are not yet processed are not found). Not checked yet, so Not Assessed: FA-01 unposted mass-additions backlog; FA-NS mass-additions source unconfirmed. A module with any Not Assessed required check cannot be Green.

#### COVERAGE:PO — App 128 coverage: Purchasing

*module PO · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 382 chars*

What app 128 can check today for Purchasing (coverage matrix v1, 6 Dec 2026). Checked: PO-R01. Not checked yet, so Not Assessed: PO-01 ap/po accrual reconciliation variance over materiality; PO-02 aged uninvoiced receipts above threshold; PO-03 accrual snapshot older than period end; PO-R02 open pos past need-by date. A module with any Not Assessed required check cannot be Green.

#### COVERAGE:CE — App 128 coverage: Cash Management

*module CE · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status OUT_OF_SCOPE · 168 chars*

What app 128 can check today for Cash Management (coverage matrix v1, 6 Dec 2026). Cash Management is out of scope for now: CE-01, CE-02 and CE-R01 are reported as N/A.

#### COVERAGE:GL — App 128 coverage: General Ledger

*module GL · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 495 chars*

What app 128 can check today for General Ledger (coverage matrix v1, 6 Dec 2026). Checked: GL-01, GL-02. Partly checked: GL-03 (Error journals and unbalanced batches are found. GL interface rows are counted without an error split, so Journal Import errors can't be told apart); GL-R01 (Revaluation runs are shown. Translation is not checked). Not checked yet, so Not Assessed: GL-04 trial balance out of balance / suspense balances. A module with any Not Assessed required check cannot be Green.

#### COVERAGE:REC — App 128 coverage: Subledger-to-GL Reconciliation

*module REC · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 436 chars*

What app 128 can check today for Subledger-to-GL Reconciliation (coverage matrix v1, 6 Dec 2026). Checked only when a period-end snapshot or run is loaded (otherwise Not Assessed): REC-01, REC-02, REC-03. Partly checked: REC-04 (Cost and reserve balances are not tied to GL); REC-NS (There is no single governed control-account mapping or materiality setup across modules). A module with any Not Assessed required check cannot be Green.

#### COVERAGE:CP — App 128 coverage: Close Process

*module CP · type COVERAGE_STATUS · source COVERAGE_MATRIX_V1 · status ACTIVE · 583 chars*

What app 128 can check today for Close Process (coverage matrix v1, 6 Dec 2026). Partly checked: CP-01 (Errors are visible for Create Accounting programs only. Transfer to GL, Journal Import, Posting, Cost Manager, Depreciation and AutoInvoice are not covered); CP-R01 (Warnings are visible for Create Accounting programs only); CP-R02 (Run time is shown, but there is no "abnormally long" baseline and only Create Accounting is covered). Not checked yet, so Not Assessed: CP-02 pending/inactive request with no manager. A module with any Not Assessed required check cannot be Green.

# App 128 — Missing and Partial Reports / Tool Capabilities

This is the implementation backlog for gaps between the final Excel requirements and the currently verified app-115/128 capabilities. “Source SQL available” means the previous DTRXI4 extraction contains a candidate SQL file; it does **not** mean the SQL has been deployed or tested in app 128.

| Gap ID | Module | Status | Required Blitz report(s) | App-128 current coverage | Candidate SQL | Required action |
|---|---|---|---|---|---|---|
| GAP:AP_PERIOD_CLOSE_EXCEPTIONS | AP | PARTIAL | AP Period Close Exceptions | Page 20 AP exception cache | None located | Validate page-20 exception types against AP-01…AP-07. Build/replace the extractor for any missing exception type; preserve the page-20 tool interface. |
| GAP:AR_UNACCOUNTED_SWEEP | AR | MISSING_OR_UNVERIFIED | AR Unaccounted Transaction Sweep | Page 30 AR exception cache; no dedicated sweep page | None located | Implement or validate unaccounted/incomplete AR transaction extraction. Use Reporting Level + Reporting Context, not only OU. |
| GAP:AR_AUTOINVOICE | AR | SOURCE_SQL_AVAILABLE | AR Autoinvoice Interface | No dedicated AutoInvoice page identified | AR Autoinvoice Interface Summary_apex128_adg.sql | Deploy/register the ADG-adapted interface-error query as an app-128 report/tool. OU scope; interface errors are blockers. |
| GAP:CAC_INVENTORY_COST_ADJ | Inventory / Costing | MISSING | CAC Inventory Pending Cost Adjustment | No dedicated page/report identified | None located | Create an org/period-scoped pending-cost-adjustment extractor and tool. Return Not Assessed until deployed. |
| GAP:CAC_ICP_PII_WIP_COST_ADJ | Inventory / Costing | MISSING | CAC ICP PII WIP Pending Cost Adjustment | No dedicated page/report identified | None located | Create an org/period-scoped ICP PII/WIP pending-cost-adjustment extractor and tool where applicable. Return Not Assessed until deployed. |
| GAP:PO_ACCRUAL_RECON | Purchasing | SOURCE_SQL_AVAILABLE | CST AP and PO Accrual Reconciliation; CST Uninvoiced Receipts | Partial SLA/inventory reconciliation only; no dedicated Purchasing page | CST AP and PO Accrual Reconciliation.sql; CST Uninvoiced Receipts.sql | Add app-128 reports/tools, snapshot freshness check, and configurable thresholds ($1,000 / 30 days / $100 defaults). |
| GAP:FA_MASS_ADDITIONS | Fixed Assets | MISSING_OR_UNVERIFIED | FA Unposted Mass Additions | FA close status and bridge exist; explicit mass-addition backlog is not confirmed | None located | Validate xxme_fa_close_pkg.get_close_status for this gate. Add a book/period mass-additions backlog tool if absent. |
| GAP:FA_DEPRECIATION_STATUS | Fixed Assets | MISSING | FA Depreciation by period | FA close/bridge does not by itself prove depreciation-run status | FA Depreciation Reserve.sql (supporting only, not the status report) | Create book/period depreciation-run status tool. Do not substitute reserve balances for run status. |
| GAP:CE_RECONCILIATION | Cash Management | SOURCE_SQL_AVAILABLE | CE Transactions Available for Reconciliation; CE Bank Statement and Reconciliation; CE General Ledger Reconciliation | No Cash Management page identified | CE Transactions Available for Reconciliation.sql; CE Bank Statement and Reconciliation.sql; CE General Ledger Reconciliation.sql | Add app-128 reports/tools with bank-account and statement-date scope, plus bank/GL variance and materiality handling. |
| GAP:CLOSE_PROCESS_HEALTH | Close Process | SOURCE_SQL_AVAILABLE_PARTIAL | FND Concurrent Requests / Close Process Monitor | Page 70 covers Create Accounting, revaluations and reversals only | FND Concurrent Requests.sql | Extend page 70 to classify close-family Error, Warning, Pending/Inactive-no-manager and abnormal runtime. Preserve process family, request ID and timestamps. |
| GAP:CONTROL_ACCOUNT_MAPPING | Subledger GL Recon | PARTIAL | GL Trial Balance - Detail / setup | AP, AR, FA and Inventory reconciliations exist separately | GL Trial Balance - Detail.sql | Add a governed mapping/tolerance contract and cross-module reconciliation summary. Missing mapping or materiality means Not Assessed, not zero variance. |
| GAP:GL_TB_SUSPENSE | General Ledger | SOURCE_SQL_AVAILABLE | GL Trial Balance - Detail | GL summary/unposted journals exist; trial-balance/suspense assessment not confirmed | GL Trial Balance - Detail.sql | Add a ledger/period trial-balance tool for out-of-balance and suspense assessment before GL close. |
| GAP:PO_OPEN_ORDERS | Purchasing | SOURCE_SQL_AVAILABLE | PO Headers and Lines | No dedicated Purchasing page identified | PO Headers and Lines.sql | Add optional purchasing housekeeping tool; review only, not a close blocker. |
| GAP:REQUIRED_26_TOOL_CONTRACTS | AI / Knowledge | IN_PROGRESS | Not applicable; this is the target AI tool catalog | The 26 contracts are retained in the knowledge model. Some map to app-128 reports; others require verification, a dedicated knowledge tool, or report download/build. | None located | Do not drop any of the 26 contracts. For each one, either map it to app 128, download/create its missing report, or implement a governed knowledge-only tool. Validate all 26 before publishing the corpus. |

## Required 26 AI tool contract mapping

| Required contract | Target app-128 tool | Status | Note |
|---|---|---|---|
| `get-ap-aging-summary` | `get_ap_aging_summary` | MAPPED_SUPPORTED | App-128 AP supplier/invoice aging. |
| `get-ap-aging-summary-v2` | `get_ap_aging_summary` | MAPPED_SUPPORTED | App-128 AP supplier/invoice aging. |
| `get-ap-ar-readiness` | `get_ap_accounting_exceptions` | VERIFY_REQUIRED | Map AP/AR readiness semantics to app-128 exception caches. |
| `get-ap-reconciliation-exact-summary-v1` | `get_ap_gl_reconciliation` | MAPPED_SUPPORTED | App-128 AP/GL exact reconciliation. |
| `get-ap-snapshot-scope` | `get_ap_trial_balance` | MAPPED_SUPPORTED | App-128 AP snapshot scope/report. |
| `get-ap-snapshot-scope-v2` | `get_ap_trial_balance` | MAPPED_SUPPORTED | App-128 AP snapshot scope/report. |
| `get-ap-supplier-detail` | `get_ap_aging_summary` | MAPPED_SUPPORTED | App-128 supplier/invoice aging detail. |
| `get-ap-supplier-detail-v2` | `get_ap_aging_summary` | MAPPED_SUPPORTED | App-128 supplier/invoice aging detail. |
| `get-current-ap-holds` | `get_current_ap_holds` | MAPPED_SUPPORTED | App-128 current AP holds. |
| `get-ar-aging-summary-v2` | `get_ar_aging_summary` | MAPPED_SUPPORTED | App-128 AR customer/transaction aging. |
| `get-ar-customer-detail-v2` | `get_ar_aging_summary` | MAPPED_SUPPORTED | App-128 AR customer/transaction detail. |
| `get-ar-reconciliation-bucket-rules-v3` | `get_ar_gl_reconciliation` | VERIFY_REQUIRED | Preserve bucket rules in the app-128 AR reconciliation contract. |
| `get-ar-reconciliation-exact-summary-v1` | `get_ar_gl_reconciliation` | MAPPED_SUPPORTED | App-128 AR/GL exact reconciliation. |
| `get-ar-snapshot-scope-v2` | `get_ar_open_balance` | MAPPED_SUPPORTED | App-128 AR snapshot scope/open balance. |
| `get-current-ar-unapplied` | `get_current_ar_unapplied` | MAPPED_SUPPORTED | App-128 current unapplied receipts. |
| `get-close-scope` | `get_period_close_status` | MAPPED_SUPPORTED | App-128 period/ledger scope and status. |
| `get-month-end-business-rules` | `get_dashboard_overview` | KNOWLEDGE_TOOL_REQUIRED | Expose the combined knowledge rules through a dedicated knowledge retrieval tool; dashboard is supporting context only. |
| `reconciliation-total-selection-rules-v1` | `get_ap_gl_reconciliation` | KNOWLEDGE_TOOL_REQUIRED | Retain exact-total selection policy and route to AP/AR/FA/INV exact reconciliation tools; do not sum detail rows. |
| `get-ap-gl-reconciliation` | `get_ap_gl_reconciliation` | MAPPED_SUPPORTED | App-128 AP/GL reconciliation. |
| `get-ap-gl-reconciliation-cache-v2` | `get_ap_gl_reconciliation` | VERIFY_REQUIRED | Confirm cache/version semantics in app 128. |
| `get-ap-gl-reconciliation-v2` | `get_ap_gl_reconciliation` | MAPPED_SUPPORTED | App-128 AP/GL reconciliation. |
| `get-ar-gl-reconciliation-cache-v2` | `get_ar_gl_reconciliation` | VERIFY_REQUIRED | Confirm cache/version semantics in app 128. |
| `get-ar-gl-reconciliation-cache-v3` | `get_ar_gl_reconciliation` | VERIFY_REQUIRED | Confirm cache/version semantics in app 128. |
| `get-ar-gl-reconciliation-v2` | `get_ar_gl_reconciliation` | MAPPED_SUPPORTED | App-128 AR/GL reconciliation. |
| `get-ar-gl-reconciliation-v3` | `get_ar_gl_reconciliation` | MAPPED_SUPPORTED | App-128 AR/GL reconciliation. |
| `get-gl-readiness` | `get_gl_readiness` | MAPPED_SUPPORTED | App-128 GL readiness. |

## Rules that must not be answered Green with missing evidence

### GAP:AP_PERIOD_CLOSE_EXCEPTIONS — AP Period Close Exceptions — full close exception coverage

- **Status:** PARTIAL
- **Affected Excel IDs:** AP-01, AP-02, AP-03, AP-04, AP-05, AP-06, AP-07, AP-R01
- **Current app-128 coverage:** Page 20 AP exception cache
- **DTRXI4 evidence:** NOT FOUND
- **Action:** Validate page-20 exception types against AP-01…AP-07. Build/replace the extractor for any missing exception type; preserve the page-20 tool interface.

### GAP:AR_UNACCOUNTED_SWEEP — AR Unaccounted Transaction Sweep

- **Status:** MISSING_OR_UNVERIFIED
- **Affected Excel IDs:** AR-01, AR-03
- **Current app-128 coverage:** Page 30 AR exception cache; no dedicated sweep page
- **DTRXI4 evidence:** NOT FOUND
- **Action:** Implement or validate unaccounted/incomplete AR transaction extraction. Use Reporting Level + Reporting Context, not only OU.

### GAP:AR_AUTOINVOICE — AR AutoInvoice interface errors

- **Status:** SOURCE_SQL_AVAILABLE
- **Affected Excel IDs:** AR-02
- **Current app-128 coverage:** No dedicated AutoInvoice page identified
- **DTRXI4 evidence:** LIKELY EQUIVALENT: AR Autoinvoice Interface Summary (56)
- **Action:** Deploy/register the ADG-adapted interface-error query as an app-128 report/tool. OU scope; interface errors are blockers.

### GAP:CAC_INVENTORY_COST_ADJ — CAC Inventory Pending Cost Adjustment

- **Status:** MISSING
- **Affected Excel IDs:** INV-04
- **Current app-128 coverage:** No dedicated page/report identified
- **DTRXI4 evidence:** NOT FOUND
- **Action:** Create an org/period-scoped pending-cost-adjustment extractor and tool. Return Not Assessed until deployed.

### GAP:CAC_ICP_PII_WIP_COST_ADJ — CAC ICP PII WIP Pending Cost Adjustment

- **Status:** MISSING
- **Affected Excel IDs:** INV-05
- **Current app-128 coverage:** No dedicated page/report identified
- **DTRXI4 evidence:** NOT FOUND
- **Action:** Create an org/period-scoped ICP PII/WIP pending-cost-adjustment extractor and tool where applicable. Return Not Assessed until deployed.

### GAP:PO_ACCRUAL_RECON — AP/PO accrual reconciliation and aged uninvoiced receipts

- **Status:** SOURCE_SQL_AVAILABLE
- **Affected Excel IDs:** PO-01, PO-02, PO-03, INV-R01
- **Current app-128 coverage:** Partial SLA/inventory reconciliation only; no dedicated Purchasing page
- **DTRXI4 evidence:** EXACT MATCH: report IDs 293 and 313
- **Action:** Add app-128 reports/tools, snapshot freshness check, and configurable thresholds ($1,000 / 30 days / $100 defaults).

### GAP:FA_MASS_ADDITIONS — FA Unposted Mass Additions

- **Status:** MISSING_OR_UNVERIFIED
- **Affected Excel IDs:** FA-01, FA-NS
- **Current app-128 coverage:** FA close status and bridge exist; explicit mass-addition backlog is not confirmed
- **DTRXI4 evidence:** NOT FOUND
- **Action:** Validate xxme_fa_close_pkg.get_close_status for this gate. Add a book/period mass-additions backlog tool if absent.

### GAP:FA_DEPRECIATION_STATUS — FA depreciation-run status by period

- **Status:** MISSING
- **Affected Excel IDs:** FA-02
- **Current app-128 coverage:** FA close/bridge does not by itself prove depreciation-run status
- **DTRXI4 evidence:** NOT FOUND; FA Depreciation Reserve is not equivalent
- **Action:** Create book/period depreciation-run status tool. Do not substitute reserve balances for run status.

### GAP:CE_RECONCILIATION — CE bank statement and reconciliation readiness

- **Status:** SOURCE_SQL_AVAILABLE
- **Affected Excel IDs:** CE-01, CE-02, CE-R01
- **Current app-128 coverage:** No Cash Management page identified
- **DTRXI4 evidence:** EXACT MATCH: report IDs 300, 298 and 308
- **Action:** Add app-128 reports/tools with bank-account and statement-date scope, plus bank/GL variance and materiality handling.

### GAP:CLOSE_PROCESS_HEALTH — Close-family concurrent-request health

- **Status:** SOURCE_SQL_AVAILABLE_PARTIAL
- **Affected Excel IDs:** CP-01, CP-02, CP-R01, CP-R02
- **Current app-128 coverage:** Page 70 covers Create Accounting, revaluations and reversals only
- **DTRXI4 evidence:** EXACT MATCH: FND Concurrent Requests (44)
- **Action:** Extend page 70 to classify close-family Error, Warning, Pending/Inactive-no-manager and abnormal runtime. Preserve process family, request ID and timestamps.

### GAP:CONTROL_ACCOUNT_MAPPING — Control-account mapping and configurable materiality

- **Status:** PARTIAL
- **Affected Excel IDs:** REC-01, REC-02, REC-03, REC-04, REC-NS
- **Current app-128 coverage:** AP, AR, FA and Inventory reconciliations exist separately
- **DTRXI4 evidence:** EXACT MATCH: GL Trial Balance - Detail (332)
- **Action:** Add a governed mapping/tolerance contract and cross-module reconciliation summary. Missing mapping or materiality means Not Assessed, not zero variance.

### GAP:GL_TB_SUSPENSE — GL trial balance, suspense and out-of-balance assessment

- **Status:** SOURCE_SQL_AVAILABLE
- **Affected Excel IDs:** GL-04
- **Current app-128 coverage:** GL summary/unposted journals exist; trial-balance/suspense assessment not confirmed
- **DTRXI4 evidence:** EXACT MATCH: report ID 332
- **Action:** Add a ledger/period trial-balance tool for out-of-balance and suspense assessment before GL close.

### GAP:PO_OPEN_ORDERS — Open POs past need-by date

- **Status:** SOURCE_SQL_AVAILABLE
- **Affected Excel IDs:** PO-R02
- **Current app-128 coverage:** No dedicated Purchasing page identified
- **DTRXI4 evidence:** EXACT MATCH: report ID 94
- **Action:** Add optional purchasing housekeeping tool; review only, not a close blocker.

### GAP:REQUIRED_26_TOOL_CONTRACTS — Preserve all 26 required AI tool contracts

- **Status:** IN_PROGRESS
- **Affected Excel IDs:** 
- **Current app-128 coverage:** The 26 contracts are retained in the knowledge model. Some map to app-128 reports; others require verification, a dedicated knowledge tool, or report download/build.
- **DTRXI4 evidence:** Not applicable
- **Action:** Do not drop any of the 26 contracts. For each one, either map it to app 128, download/create its missing report, or implement a governed knowledge-only tool. Validate all 26 before publishing the corpus.


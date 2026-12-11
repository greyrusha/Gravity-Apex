# AWS App 128 — Combined Knowledge Baseline

**Status: CANDIDATE — pending BGE embedding and validation.** This file is the source for the combined app-128 knowledge corpus. It is not yet deployed or published.

## Corpus metadata

| Property | Value |
|---|---|
| Generated | 2026-12-07T02:02:11.071Z |
| Target application | 128 — TMS GBS Control Tower (Working Copy: TMS GBS Control Tower Enhancements) |
| Baseline application | 115 |
| Candidate knowledge items | 163 |
| Existing app-120 items retained | 31 |
| Canonical app-128 tool contracts | 23 |
| Required AI contracts carried forward | 26 |
| Excel-derived requirements | 77 |
| Global policies | 6 |
| Missing/partial capability groups | 14 |
| Retrieval tests | 77 |
| Target embedding model | `GL_ACCOUNTS.BGE_LARGE_EN_V15` |
| Target vector format | `VECTOR(1024,FLOAT32)` |
| Embedding status | Pending — do not mix with Qwen3 vectors |

## Source precedence

1. The two final Excel workbooks define business requirements and acceptance criteria.
2. App-128 reports/tools define the currently executable evidence; their limitations are explicit.
3. Reusable app-120 policy/rule knowledge supplies interpretation and response guidance.
4. Old app-120 tool contracts are not imported as facts; they are replaced by canonical app-128 contracts below.
5. If required evidence is missing, stale or inaccessible, the required answer is **Not Assessed**, never Green.

## Scope inputs

| Input | Required | Guidance |
|---|---|---|
| Ledger | Yes | Ledger whose period will be closed. |
| Period | Yes | Example: SEP-2026. Use the EBS period name. |
| Operating Unit(s) | Yes | AP/AR and other OU-scoped modules. |
| Inventory Organization Code(s) | Yes, if INV in scope | Assess each org separately; verify responsibility access. |
| FA Book | Optional | Required only when Fixed Assets is in scope. |
| Bank Account(s) | Optional | Required only when Cash Management is in scope. |
| Accrual variance materiality | Yes, if PO in scope | Skill default. Enter a different threshold only if agreed. |
| Uninvoiced age threshold (days) | Yes, if PO in scope | Skill default. |
| Uninvoiced minimum line amount | Yes, if PO in scope | Skill default. |
| Reconciliation materiality | Yes | Skill default. Use a tolerance only if agreed. |
| Close owner | Yes | Person coordinating the close. |
| Planned close date | Optional | Target date. |
| Payroll | N/A | Payroll is intentionally excluded from these workbooks. |

## Coverage summary

| Area | Existing app-128 evidence | Missing/partial report groups |
|---|---|---|
| Accounts Payable | get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status | GAP:AP_PERIOD_CLOSE_EXCEPTIONS |
| Accounts Receivable | get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status | GAP:AR_UNACCOUNTED_SWEEP, GAP:AR_AUTOINVOICE |
| General Ledger | get_gl_readiness, get_gl_unposted_journals, get_period_close_status | GAP:GL_TB_SUSPENSE |
| Inventory / Costing | get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status | GAP:CAC_INVENTORY_COST_ADJ, GAP:CAC_ICP_PII_WIP_COST_ADJ, GAP:PO_ACCRUAL_RECON |
| Fixed Assets | get_fa_close_status, get_fa_gl_bridge | GAP:FA_MASS_ADDITIONS, GAP:FA_DEPRECIATION_STATUS |
| Purchasing | get_sla_accounting_exceptions, get_inventory_gl_reconciliation | GAP:PO_ACCRUAL_RECON, GAP:PO_OPEN_ORDERS |
| Cash Management | None | GAP:CE_RECONCILIATION |
| Subledger-to-GL Reconciliation | get_ap_gl_reconciliation, get_ar_gl_reconciliation, get_inventory_gl_reconciliation, get_fa_gl_bridge | GAP:CONTROL_ACCOUNT_MAPPING |
| Close Process Monitor | get_process_monitor | GAP:CLOSE_PROCESS_HEALTH |

## Knowledge items

### AP / BUSINESS_RULE

#### CARRY:RULE_CODE:AP_ACTIVE_HOLD — Active Payables invoice holds

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AP active holds do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### AP / TOOL_CONTRACT

#### TOOL:get-ap-aging-summary — Required contract: get-ap-aging-summary

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-aging-summary

This tool contract is required in the target AI catalog and must not be dropped. Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown. Target mapping: get_ap_aging_summary. Mapping status: MAPPED_SUPPORTED. App-128 AP supplier/invoice aging. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-aging-summary-v2 — Required contract: get-ap-aging-summary-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-aging-summary-v2

This tool contract is required in the target AI catalog and must not be dropped. Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown. Target mapping: get_ap_aging_summary. Mapping status: MAPPED_SUPPORTED. App-128 AP supplier/invoice aging. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-ar-readiness — Required contract: get-ap-ar-readiness

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** VERIFY_REQUIRED
- **Mapped tools:** get-ap-ar-readiness
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Returns authoritative Payables and Receivables event counts as MODULE TOTAL and LEDGER rows. RED is a confirmed close-blocker count; AMBER is review backlog; ACTIONABLE equals RED plus AMBER. Preserve the returned labels and never report ACTIONABLE as RED. These are event counts, not monetary amounts. Target mapping: get_ap_accounting_exceptions. Mapping status: VERIFY_REQUIRED. Map AP/AR readiness semantics to app-128 exception caches. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-reconciliation-exact-summary-v1 — Required contract: get-ap-reconciliation-exact-summary-v1

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-reconciliation-exact-summary-v1

This tool contract is required in the target AI catalog and must not be dropped. Returns the single exact totals row displayed by the current Page 24 GL/AP reconciliation. For AP reconciliation totals, always use these fields instead of adding detail rows or using AP snapshot totals. Authoritative Page 24 GL/AP reconciliation totals from the current APEX session collection. AP_OPEN_ACCOUNTED_TOTAL, GL_CLOSING_BALANCE_TOTAL, and VARIANCE_TOTAL use the same unrounded stored values as the Page 24 KPI cards. VARIANCE_TOTAL is AP open minus GL closing. Do not recompute these totals from detail rows. Target mapping: get_ap_gl_reconciliation. Mapping status: MAPPED_SUPPORTED. App-128 AP/GL exact reconciliation. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-snapshot-scope — Required contract: get-ap-snapshot-scope

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-snapshot-scope

This tool contract is required in the target AI catalog and must not be dropped. Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data. Target mapping: get_ap_trial_balance. Mapping status: MAPPED_SUPPORTED. App-128 AP snapshot scope/report. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-snapshot-scope-v2 — Required contract: get-ap-snapshot-scope-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-snapshot-scope-v2

This tool contract is required in the target AI catalog and must not be dropped. Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data. Target mapping: get_ap_trial_balance. Mapping status: MAPPED_SUPPORTED. App-128 AP snapshot scope/report. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-supplier-detail — Required contract: get-ap-supplier-detail

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-supplier-detail

This tool contract is required in the target AI catalog and must not be dropped. Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding. Target mapping: get_ap_aging_summary. Mapping status: MAPPED_SUPPORTED. App-128 supplier/invoice aging detail. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-supplier-detail-v2 — Required contract: get-ap-supplier-detail-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-supplier-detail-v2

This tool contract is required in the target AI catalog and must not be dropped. Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding. Target mapping: get_ap_aging_summary. Mapping status: MAPPED_SUPPORTED. App-128 supplier/invoice aging detail. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-current-ap-holds — Required contract: get-current-ap-holds

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-current-ap-holds

This tool contract is required in the target AI catalog and must not be dropped. Returns a compact current-state AP active-hold exposure summary by ledger, operating unit, currency, and worst invoice severity. Use for active hold counts, unpaid held invoice counts, outstanding value, and aging. This is current state and does not use the Page 50 accounting period. Target mapping: get_current_ap_holds. Mapping status: MAPPED_SUPPORTED. App-128 current AP holds. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

### AP_AR / BUSINESS_RULE

#### CARRY:RULE_CODE:AP_AR_AMBER_ACCOUNTING_EVENT — Amber-status Payables or Receivables accounting events for the selected period

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: A period-bound AMBER AP or AR event requires review but is not a confirmed accounting failure.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:RULE_CODE:AP_AR_RED_ACCOUNTING_EVENT — Red-status Payables or Receivables accounting events for the selected period

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A period-bound RED AP or AR accounting event is a close blocker; preserve module and ledger counts.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### AP_AR / CLASSIFICATION

#### CARRY:POLICY:AP_AR_SEVERITY — Payables and Receivables event severity

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 94
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

For period-bound AP and AR accounting events, RED is the confirmed close-blocker count, AMBER is review backlog, and ACTIONABLE equals RED plus AMBER. Never report ACTIONABLE as RED. Keep Payables and Receivables totals separate and preserve ledger-level counts.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### AR / BUSINESS_RULE

#### CARRY:RULE_CODE:AR_UNAPPLIED_RECEIPT — Unapplied or unidentified Receivables receipts

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AR unapplied or unidentified receipts do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### AR / TOOL_CONTRACT

#### TOOL:get-ar-aging-summary-v2 — Required contract: get-ar-aging-summary-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ar-aging-summary-v2

This tool contract is required in the target AI catalog and must not be dropped. Returns complete configured aging-bucket totals plus the top 50 customers for the selected AR snapshot. Optionally provide customer name or number to restrict customer rows. Use for AR aging, overdue exposure, customer ranking, and control-account exceptions. AGING_BUCKET rows contain complete accounted open-balance totals by configured TMS bucket. CUSTOMER rows contain the top 50 customers by absolute accounted open balance, or matching customers when a filter is supplied. Every amount is ledger-functional ACCOUNTED_BALANCE_ASOF. Bucket headings are configuration-driven and must not be renamed or assumed. Target mapping: get_ar_aging_summary. Mapping status: MAPPED_SUPPORTED. App-128 AR customer/transaction aging. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-customer-detail-v2 — Required contract: get-ar-customer-detail-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ar-customer-detail-v2

This tool contract is required in the target AI catalog and must not be dropped. Returns up to 100 AR open-item rows for a customer, configured aging bucket heading, or transaction number in the selected snapshot. At least one identifying filter is required. Use for explicit customer or transaction-detail questions. Transaction-level AR detail. ACCOUNTED_BALANCE_ASOF is remaining ledger-functional balance. ENTERED_BALANCE_ASOF is remaining transaction-currency balance and must be grouped by CURRENCY_CODE before totaling. Use customer and transaction business identifiers; do not expose hidden IDs. Target mapping: get_ar_aging_summary. Mapping status: MAPPED_SUPPORTED. App-128 AR customer/transaction detail. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-reconciliation-bucket-rules-v3 — Required contract: get-ar-reconciliation-bucket-rules-v3

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** VERIFY_REQUIRED
- **Mapped tools:** get-ar-reconciliation-bucket-rules-v3
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Current GL/AR reconciliation rules. For every GL/AR reconciliation question, use the V3 reconciliation tool and do not use the older V2 live or cache reconciliation tools. GL_PERIOD_NET equals GL_PERIOD_RECEIVABLES_ACTIVITY plus GL_PERIOD_REVALUATION_ACTIVITY plus GL_PERIOD_NON_RECEIVABLES_ACTIVITY. GL_ENDING_BALANCE equals GL_BEGINNING_BALANCE plus GL_PERIOD_NET. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. AR_NOT_TRANSFERRED_AMOUNT is cumulative AR application 222 subledger accounting not transferred to GL through the snapshot as-of date; it is a timing diagnostic and is not subtracted from variance. All amounts are ledger-functional and debit-positive. Target mapping: get_ar_gl_reconciliation. Mapping status: VERIFY_REQUIRED. Preserve bucket rules in the app-128 AR reconciliation contract. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-reconciliation-exact-summary-v1 — Required contract: get-ar-reconciliation-exact-summary-v1

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ar-reconciliation-exact-summary-v1

This tool contract is required in the target AI catalog and must not be dropped. Returns the single exact totals row displayed by the current Page 34 GL/AR reconciliation. For AR reconciliation totals, always use these fields instead of adding detail rows or using the full AR snapshot total. Authoritative Page 34 GL/AR reconciliation totals from the current APEX session collection. AR_OPEN_ACCOUNTED_TOTAL includes only AR-driven receivable account combinations represented on Page 34; it is not the total of every Page 32 snapshot row. GL_ENDING_BALANCE_TOTAL and VARIANCE_TOTAL use the same unrounded stored values as the Page 34 KPI cards. VARIANCE_TOTAL is AR open minus GL ending. Do not recompute these totals from detail rows. Target mapping: get_ar_gl_reconciliation. Mapping status: MAPPED_SUPPORTED. App-128 AR/GL exact reconciliation. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-snapshot-scope-v2 — Required contract: get-ar-snapshot-scope-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ar-snapshot-scope-v2

This tool contract is required in the target AI catalog and must not be dropped. Selected AR Open Balance snapshot scope and mandatory interpretation rules. This is a local historical TMS snapshot, not a live result. Use only the exact database source, period, as-of date, ledger, company, and configured aging bucket shown. ACCOUNTED_BALANCE_ASOF is ledger-functional and is the correct measure for aggregation and GL reconciliation. ENTERED_BALANCE_ASOF is transaction-currency and may only be totaled within CURRENCY_CODE. Aging headings come from the configured TMS aging bucket and may vary. The finance-approved receivable natural-account list is shared across TMS entities; control-account status is not configured separately by ledger or company. GL/AR reconciliation is AR-driven and includes only account combinations having a non-zero AR open accounted balance. VARIANCE is AR open accounted amount minus GL ending balance; absolute variance below 0.01 is Balanced. A missing GL balance is unknown, not zero. Customer name, customer number, transaction number, dates, full account combination, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data. Target mapping: get_ar_open_balance. Mapping status: MAPPED_SUPPORTED. App-128 AR snapshot scope/open balance. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-current-ar-unapplied — Required contract: get-current-ar-unapplied

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-current-ar-unapplied

This tool contract is required in the target AI catalog and must not be dropped. Returns a compact current-state summary of open unapplied and unidentified AR receipts by ledger, operating unit, receipt currency, ledger currency, receipt status, and severity. Use for unapplied cash exposure and aging. This is current state and does not use the Page 50 accounting period. Target mapping: get_current_ar_unapplied. Mapping status: MAPPED_SUPPORTED. App-128 current unapplied receipts. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

### Accounts Payable / Blocker / review / not-assessed rule

#### EXCEL:AP-01 — AP-01: Unaccounted invoice distributions

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker: Unaccounted invoice distributions. Evidence: AP Period Close Exceptions returns exception_type = Unaccounted Invoice Distributions with a non-zero count.. Required source report(s): AP Period Close Exceptions. Remediation: Run Create Accounting for Payables in Final mode.. Timing/threshold: Before AP close. Notes: Count/sum each invoice once; report rows can repeat invoice amount. Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-02 — AP-02: Unaccounted payments

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker: Unaccounted payments. Evidence: exception_type = Unaccounted Payments with a non-zero count.. Required source report(s): AP Period Close Exceptions. Remediation: Run Create Accounting for Payables in Final mode.. Timing/threshold: Before AP close. Notes: Count/sum each payment once across its history rows. Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-03 — AP-03: Untransferred XLA events

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker: Untransferred XLA events. Evidence: exception_type = Untransferred XLA Events.. Required source report(s): AP Period Close Exceptions. Remediation: Run Create Accounting with Transfer to GL = Yes, or Transfer Journal Entries to GL.. Timing/threshold: Before AP close. Notes:  Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-04 — AP-04: Unprocessed events

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker: Unprocessed events. Evidence: exception_type = Unprocessed Events.. Required source report(s): AP Period Close Exceptions. Remediation: Run Create Accounting for events not yet accounted.. Timing/threshold: Before AP close. Notes:  Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-05 — AP-05: Invoices without distributions

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker (manual): Invoices without distributions. Evidence: exception_type = Invoices Without Distributions.. Required source report(s): AP Period Close Exceptions. Remediation: Open each invoice and generate/validate distributions. Cannot be auto-run by Create Accounting.. Timing/threshold: Before AP close. Notes: Manual correction Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-06 — AP-06: Unconfirmed payment batches

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker: Unconfirmed payment batches. Evidence: exception_type = Unconfirmed Payment Batches.. Required source report(s): AP Period Close Exceptions. Remediation: Confirm or cancel the Payment Process Request.. Timing/threshold: Before AP close. Notes: Count/sum each payment batch once. Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-07 — AP-07: Unrecognized AP close exception

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Blocker: Unrecognized AP close exception. Evidence: Any exception type not explicitly classified by the skill.. Required source report(s): AP Period Close Exceptions. Remediation: Investigate; conservative default is Blocker.. Timing/threshold: Before AP close. Notes: Do not silently ignore new exception types. Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-NS — AP-NS: Period status unavailable

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** AP, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status

Not Assessed: Period status unavailable. Evidence: CAC Accounting Period Status missing or cannot confirm Open/Closed/Future status.. Required source report(s): CAC Accounting Period Status. Remediation: Record status as unavailable; do not treat this alone as Green.. Timing/threshold: Before AP close. Notes: A closed/future period makes a readiness verdict meaningless.

#### EXCEL:AP-R01 — AP-R01: Future-dated payments

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** AP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS

Review: Future-dated payments. Evidence: exception_type = Future Dated Payments.. Required source report(s): AP Period Close Exceptions. Remediation: Confirm none should mature before close; expected for maturity-dated payments.. Timing/threshold: Before AP close. Notes: Review only Capability limitation: GAP:AP_PERIOD_CLOSE_EXCEPTIONS (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AP-R02 — AP-R02: Invoice holds with Accounting Allowed = No

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** AP, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status

Review / context: Invoice holds with Accounting Allowed = No. Evidence: AP Invoice on Hold filtered in-sheet to Accounting Allowed = No and invoice date on/before period end.. Required source report(s): AP Invoice on Hold. Remediation: Resolve accounting-blocking holds where required; payment-only holds do not drive the close verdict.. Timing/threshold: Before AP close. Notes: Invoice holds do not generally block period close.

#### EXCEL:AP-R03 — AP-R03: AP-to-GL variance

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** AP, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_ap_accounting_exceptions, get_current_ap_holds, get_ap_trial_balance, get_ap_aging_summary, get_ap_gl_reconciliation, get_period_close_status

Review / optional: AP-to-GL variance. Evidence: AP Trial Balance ending liability differs from the GL liability control balance.. Required source report(s): AP Trial Balance + GL Trial Balance - Detail. Remediation: Investigate the reconciling difference. AP skill treats non-zero within materiality as Amber when flagged expected.. Timing/threshold: Before AP close. Notes: Run only if requested/needed for reconciliation

### Accounts Receivable / Blocker / review / not-assessed rule

#### EXCEL:AR-01 — AR-01: Unaccounted AR transactions

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AR, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AR_UNACCOUNTED_SWEEP

Blocker: Unaccounted AR transactions. Evidence: AR Unaccounted Transaction Sweep (Sweep Now = No) returns unaccounted transactions.. Required source report(s): AR Unaccounted Transaction Sweep. Remediation: Run Create Accounting for Receivables; or sweep to next period if policy allows.. Timing/threshold: Before AR close. Notes: Use Reporting Level + Reporting Context, not a bare Operating Unit parameter. Capability limitation: GAP:AR_UNACCOUNTED_SWEEP (MISSING_OR_UNVERIFIED). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AR-02 — AR-02: AutoInvoice interface errors

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AR, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AR_AUTOINVOICE

Blocker: AutoInvoice interface errors. Evidence: AR Autoinvoice Interface returns interface errors.. Required source report(s): AR Autoinvoice Interface. Remediation: Correct interface rows and resubmit AutoInvoice Import.. Timing/threshold: Before AR close. Notes: Report takes Operating Unit; no Period parameter. Capability limitation: GAP:AR_AUTOINVOICE (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AR-03 — AR-03: Incomplete transactions

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AR, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:AR_UNACCOUNTED_SWEEP

Blocker: Incomplete transactions. Evidence: Transactions not complete and therefore not accounted.. Required source report(s): AR Unaccounted Transaction Sweep / AR analysis. Remediation: Complete the transactions.. Timing/threshold: Before AR close. Notes:  Capability limitation: GAP:AR_UNACCOUNTED_SWEEP (MISSING_OR_UNVERIFIED). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:AR-04 — AR-04: AR-to-GL variance over materiality

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AR, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status

Blocker: AR-to-GL variance over materiality. Evidence: Optional AR to GL Reconciliation shows a variance over the agreed materiality.. Required source report(s): AR to GL Reconciliation (fallback) / AR Aging to GL Reconciliation. Remediation: Investigate the reconciling difference.. Timing/threshold: Before AR close. Notes: For AR Aging to GL Reconciliation always pass Period From = first period of financial year.

#### EXCEL:AR-NS — AR-NS: Period status unavailable

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** AR, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status

Not Assessed: Period status unavailable. Evidence: CAC Accounting Period Status missing or cannot confirm Open/Closed/Future status.. Required source report(s): CAC Accounting Period Status. Remediation: Record status as unavailable; do not treat this alone as Green.. Timing/threshold: Before AR close. Notes: 

#### EXCEL:AR-R01 — AR-R01: Unapplied / unidentified receipts

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** AR, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_ar_accounting_exceptions, get_current_ar_unapplied, get_ar_open_balance, get_ar_aging_summary, get_ar_gl_reconciliation, get_period_close_status

Review: Unapplied / unidentified receipts. Evidence: Unapplied or unidentified receipt balances exist.. Required source report(s): AR analysis. Remediation: Apply receipts; not a close blocker by itself in this skill.. Timing/threshold: Before AR close. Notes: Review only

### COST / SCOPE_POLICY

#### CARRY:POLICY:COST_MANAGEMENT_BOUNDARY — Cost Management is a separate on-demand analysis

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 94
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Cost Management does not share one enterprise accounting period because inventory organizations maintain periods separately. Exclude Cost Management SLA exceptions from broad month-end summaries unless the user explicitly asks about Cost Management. Add a short disclaimer that Cost Management is assessed separately and suggest running AI Analysis from the Cost Management page. Do not imply that Cost Management was checked when it was not.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / DECISION_POLICY

#### CARRY:CORE:NO_CROSS_MODULE_RANKING — Do not invent an overall ledger ranking across modules

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

There is no approved formula that weights General Ledger, Payables, and Receivables into one overall ledger-readiness score. If different modules point to different ledgers, report the least-ready ledger separately for each module and state that one overall least-ready ledger cannot be determined without user-supplied weighting or decision criteria. Never select an overall ledger by informally favoring one module or adding unlike event counts.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / MEASUREMENT

#### CARRY:POLICY:CURRENCY_AND_AMOUNTS — Currency and amount aggregation

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 90
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Aggregate only ledger-functional accounted amounts across transactions in the same ledger scope. Do not total entered or transaction-currency amounts across currencies. Distinguish original invoice amount from remaining open balance. Preserve debit-positive or credit-positive sign conventions returned by the relevant tool.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / POLICY

#### POLICY:EVIDENCE_AND_SCOPE — Evidence, freshness and scope discipline

- **Source:** COMBINED_POLICY
- **Mandatory:** Yes
- **Priority:** 100
- **Categories:** ALL, CLOSE, EXECUTIVE
- **Review status:** APPROVED_CANDIDATE

Current numbers must come from factual tools. Knowledge explains classifications and navigation; it never supplies current numbers. Preserve ledger, period, OU, inventory organization, asset book, bank account, currency, source status, cache status, snapshot timestamp and refresh timestamp. Snapshot data and current operational state are different. Never sum entered amounts across currencies and never present a missing value, queued/running/failed request, or inaccessible scope as zero.

#### POLICY:MISSING_CAPABILITIES — Behavior when a required report or tool is missing

- **Source:** COMBINED_POLICY
- **Mandatory:** Yes
- **Priority:** 100
- **Categories:** ALL, CLOSE, EXECUTIVE
- **Review status:** APPROVED_CANDIDATE

Use the canonical app-128 tool catalog to determine whether evidence exists. If a required capability is missing, unverified, stale, unauthorized or not applicable to the requested scope, state Not Assessed, name the missing evidence, and provide the approved remediation or implementation gap. Do not invent a result, substitute an unrelated report, or treat a technically empty report as complete evidence.

#### POLICY:RED_AMBER_GREEN — Module and overall close readiness aggregation

- **Source:** COMBINED_POLICY
- **Mandatory:** Yes
- **Priority:** 100
- **Categories:** ALL, CLOSE, EXECUTIVE
- **Review status:** APPROVED_CANDIDATE

Red means at least one confirmed Blocker. Amber means no Blocker but one or more Review/Watch items requiring attention. Green means no Blocker and all required checks are complete, with scope access and evidence freshness confirmed. Not Assessed means a required report, tool, period status, responsibility or scope is unavailable. Not Assessed is never Green, and missing rows under an inaccessible scope must not be interpreted as zero exceptions. Overall close status is the worst applicable module status, with module counts kept separate.

#### POLICY:CLOSE_SEQUENCE — Close sequence and dependency control

- **Source:** COMBINED_POLICY
- **Mandatory:** Yes
- **Priority:** 99
- **Categories:** ALL, CLOSE, EXECUTIVE
- **Review status:** APPROVED_CANDIDATE

Capture ledger, period, OU, inventory organizations, optional FA book/bank accounts, materiality and owner first. Verify responsibilities and scope access. Run baseline close-process health. Assess AP, AR and Inventory/Costing in parallel; assess FA per named book and optional PO/CE. Reconcile AP, AR, Inventory and FA to GL before GL close. Refresh close-process health, assess GL, clear GL blockers, then close GL and archive evidence. A downstream Green cannot be claimed while a prerequisite is Blocked or Not Assessed.

#### POLICY:THRESHOLDS — Configurable materiality and purchasing thresholds

- **Source:** COMBINED_POLICY
- **Mandatory:** Yes
- **Priority:** 97
- **Categories:** PO, REC, CLOSE
- **Review status:** APPROVED_CANDIDATE

Default purchasing thresholds are net accrual variance greater than 1,000, uninvoiced receipt age greater than 30 days, and uninvoiced line amount greater than 100. Default reconciliation materiality is zero unless the user specifies an approved tolerance. Threshold values, currency and scope must be echoed in the answer. A stale accrual snapshot is Not Assessable, never Green.

#### POLICY:BGE_EMBEDDING — BGE corpus generation and model consistency

- **Source:** COMBINED_POLICY
- **Mandatory:** No
- **Priority:** 95
- **Categories:** ADMIN
- **Review status:** APPROVED_CANDIDATE

This AWS candidate corpus must be embedded with GL_ACCOUNTS.BGE_LARGE_EN_V15, producing VECTOR(1024,FLOAT32). Both document chunks and query embeddings must use this same model. Do not mix BGE vectors with Qwen3 vectors. Embedding generation is pending until validation completes. Preserve chunk hashes, model name, embedding timestamp and active/inactive status for every chunk.

### CROSS_MODULE / PRIORITY_POLICY

#### CARRY:POLICY:EXECUTIVE_SUMMARY — Executive month-end summary selection

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 95
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

For broad close-readiness or executive-summary questions, lead with confirmed period-close blockers. Then identify readiness items requiring review. Do not promote current operational AP holds or AR unapplied receipts into close priorities merely because they are old, large, or numerous. Include those operational topics only when explicitly requested or when returned evidence proves a close impact.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / RESPONSE_POLICY

#### CARRY:CORE:EVIDENCE_DISCIPLINE — Evidence discipline and anti-speculation rule

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 100
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Use retrieved knowledge only to interpret authoritative application results. Numeric facts, ledger status, counts, dates, balances, and exceptions must come from live tools for the selected scope. Never invent missing facts, infer a problem from age or volume alone, or present an unsupported cause as fact. State when evidence is unavailable. Explicit live-tool classifications take precedence over general guidance.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / SCOPE_POLICY

#### CARRY:CORE:MODULE_SEPARATION — Keep accounting modules and counts separate

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 99
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Treat General Ledger, Payables, Receivables, and Cost Management as separate accounting modules. Never combine counts from different modules into one blocker count, one exception count, or one severity total. Preserve module, ledger, period, and scope labels. Compare modules side by side only when the user asks for a comparison.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:POLICY:SNAPSHOT_VS_CURRENT — Historical snapshot versus current operational state

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 90
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

A selected AP or AR snapshot is historical and bounded by database source, as-of date, ledger, company, and configured aging definition. Current AP holds and current AR unapplied receipts are operational current-state data and are not automatically tied to the selected accounting period. Never blur these scopes.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / TERMINOLOGY

#### CARRY:POLICY:PLAIN_LANGUAGE — Use plain accounting language

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 90
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Write for accounting end users. Translate internal codes and implementation labels into plain business language. Do not expose database object names, package names, tool names, source keys, technical event codes such as AP_AR_RED_ACCOUNTING_EVENT, API details, or credentials. Preserve the business meaning, module, severity, ledger, and period.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### CROSS_MODULE / TOOL_CONTRACT

#### TOOL:get-close-scope — Required contract: get-close-scope

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-close-scope

This tool contract is required in the target AI catalog and must not be dropped. Approved Accounting Period and MTS ledgers, currencies, and calendars included in the Month-End Control Tower. Target mapping: get_period_close_status. Mapping status: MAPPED_SUPPORTED. App-128 period/ledger scope and status. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-month-end-business-rules — Required contract: get-month-end-business-rules

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** KNOWLEDGE_TOOL_REQUIRED
- **Mapped tools:** get-month-end-business-rules
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Retrieve authoritative close-impact and priority rules before answering month-end close, readiness, or executive-summary questions. Returns authoritative month-end business guidance in plain accounting language. Apply the close classification and priority guidance exactly as returned. Do not expose internal identifiers, database column names, tool names, or implementation terminology. Target mapping: get_dashboard_overview. Mapping status: KNOWLEDGE_TOOL_REQUIRED. Expose the combined knowledge rules through a dedicated knowledge retrieval tool; dashboard is supporting context only. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:reconciliation-total-selection-rules-v1 — Required contract: reconciliation-total-selection-rules-v1

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** KNOWLEDGE_TOOL_REQUIRED
- **Mapped tools:** reconciliation-total-selection-rules-v1
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Mandatory reconciliation total rule: when the Page 24 AP cache is ready, answer AP reconciliation-total questions with GET_AP_RECONCILIATION_EXACT_SUMMARY_V1. When the Page 34 AR cache is ready, answer AR reconciliation-total questions with GET_AR_RECONCILIATION_EXACT_SUMMARY_V1. Never substitute a snapshot-wide total and never independently sum rounded detail values. Detail tools remain valid for account-level explanations and rankings. Target mapping: get_ap_gl_reconciliation. Mapping status: KNOWLEDGE_TOOL_REQUIRED. Retain exact-total selection policy and route to AP/AR/FA/INV exact reconciliation tools; do not sum detail rows. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

### Cash Management / Blocker / review / not-assessed rule

#### EXCEL:CE-01 — CE-01: Unreconciled bank statement lines

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** CE, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Capability gaps:** GAP:CE_RECONCILIATION

Blocker: Unreconciled bank statement lines. Evidence: CE Transactions Available for Reconciliation returns open statement lines.. Required source report(s): CE Transactions Available for Reconciliation. Remediation: Reconcile or clear the open lines.. Timing/threshold: Before CE close. Notes:  Capability limitation: GAP:CE_RECONCILIATION (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:CE-02 — CE-02: Bank-to-GL cash variance over materiality

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** CE, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Capability gaps:** GAP:CE_RECONCILIATION

Blocker: Bank-to-GL cash variance over materiality. Evidence: CE General Ledger Reconciliation shows a bank/GL cash account variance over materiality.. Required source report(s): CE General Ledger Reconciliation. Remediation: Investigate the bank-to-GL difference.. Timing/threshold: Before CE close. Notes:  Capability limitation: GAP:CE_RECONCILIATION (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:CE-R01 — CE-R01: Statement import errors / missing statements

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** CE, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Capability gaps:** GAP:CE_RECONCILIATION

Review: Statement import errors / missing statements. Evidence: CE Bank Statement and Reconciliation shows import errors or missing statements.. Required source report(s): CE Bank Statement and Reconciliation. Remediation: Import or correct the statement.. Timing/threshold: Before CE close. Notes: Review only Capability limitation: GAP:CE_RECONCILIATION (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

### Close Process Monitor / Blocker / review / not-assessed rule

#### EXCEL:CP-01 — CP-01: Close-family concurrent request ended in Error

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** CP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_process_monitor
- **Capability gaps:** GAP:CLOSE_PROCESS_HEALTH

Blocker: Close-family concurrent request ended in Error. Evidence: A Create Accounting, Transfer to GL, Journal Import, Posting, Cost Manager, Depreciation, AutoInvoice or other close-family request has Completed = Error.. Required source report(s): FND Concurrent Requests. Remediation: Open the request log, fix the cause and resubmit.. Timing/threshold: Throughout close. Notes: Module results may be stale until the error is cleared. Capability limitation: GAP:CLOSE_PROCESS_HEALTH (SOURCE_SQL_AVAILABLE_PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:CP-02 — CP-02: Pending/Inactive request with no manager

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** CP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_process_monitor
- **Capability gaps:** GAP:CLOSE_PROCESS_HEALTH

Blocker: Pending/Inactive request with no manager. Evidence: A close-family request is Pending or Inactive because no concurrent manager is available.. Required source report(s): FND Concurrent Requests. Remediation: Check that the concurrent manager is up and the request can run.. Timing/threshold: Throughout close. Notes:  Capability limitation: GAP:CLOSE_PROCESS_HEALTH (SOURCE_SQL_AVAILABLE_PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:CP-R01 — CP-R01: Close request completed with Warning

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** CP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_process_monitor
- **Capability gaps:** GAP:CLOSE_PROCESS_HEALTH

Review: Close request completed with Warning. Evidence: A close-family request has Completed = Warning.. Required source report(s): FND Concurrent Requests. Remediation: Check the log; usually proceed after confirming the warning is acceptable.. Timing/threshold: Throughout close. Notes: Amber, not Red by itself Capability limitation: GAP:CLOSE_PROCESS_HEALTH (SOURCE_SQL_AVAILABLE_PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:CP-R02 — CP-R02: Close request running far longer than normal

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** CP, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_process_monitor
- **Capability gaps:** GAP:CLOSE_PROCESS_HEALTH

Watch: Close request running far longer than normal. Evidence: A close-family request is abnormally long-running.. Required source report(s): FND Concurrent Requests. Remediation: Check locks/contention before assuming it will finish.. Timing/threshold: Throughout close. Notes: Watch/Amber in the close-process monitor Capability limitation: GAP:CLOSE_PROCESS_HEALTH (SOURCE_SQL_AVAILABLE_PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

### Close Sequence / Sequence step

#### EXCEL:SEQ-01 — Close sequence step 1: Capture scope and close parameters

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Prepare; module All; action Capture scope and close parameters. Depends on: none. Scope/reports: Ledger, Period, OU(s), Inventory Org(s), FA Book if used, Bank Account(s) if used, materiality. Entry criteria: User has supplied scope. Exit/completion criteria: All required inputs recorded; Payroll excluded unless separately requested. Owner: Close owner. Evidence to retain: Scope & Inputs sheet. Notes: 

#### EXCEL:SEQ-02 — Close sequence step 2: Resolve responsibilities and verify scope access

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Prepare; module All; action Resolve responsibilities and verify scope access. Depends on: 1. Scope/reports: One responsibility per module with access to the OU/Ledger/Org/Book/Bank Account. Entry criteria: Scope captured. Exit/completion criteria: Every module passes its scope check; missing access marked Not Assessed. Owner: Close owner / EBS admin. Evidence to retain: Responsibility list. Notes: 

#### EXCEL:SEQ-03 — Close sequence step 3: Run baseline close-process health check

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Monitor; module Close Process; action Run baseline close-process health check. Depends on: 2. Scope/reports: FND Concurrent Requests; Started within Days = 3; Requested By = <null>. Entry criteria: Responsibilities available. Exit/completion criteria: No close-family Error or Pending/Inactive-no-manager; warnings reviewed. Owner: Concurrent program owner. Evidence to retain: Close_Process_Monitor. Notes: 

#### EXCEL:SEQ-04 — Close sequence step 4: Assess AP and clear all AP blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess & clear; module Accounts Payable; action Assess AP and clear all AP blockers. Depends on: 3. Scope/reports: OU/Ledger + Period; AP Period Close Exceptions. Entry criteria: AP responsibility and scope valid. Exit/completion criteria: AP Green: no AP blockers; period is Open; evidence saved. Owner: AP owner. Evidence to retain: AP Close Readiness / AP report sheets. Notes: 

#### EXCEL:SEQ-05 — Close sequence step 5: Assess AR and clear all AR blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess & clear; module Accounts Receivable; action Assess AR and clear all AR blockers. Depends on: 3. Scope/reports: OU/Ledger + Period; AR Unaccounted Transaction Sweep + AR Autoinvoice Interface. Entry criteria: AR responsibility and scope valid. Exit/completion criteria: AR Green: no unaccounted AR, AutoInvoice errors or incomplete transactions. Owner: AR owner. Evidence to retain: AR_Close_Readiness / AR reports. Notes: 

#### EXCEL:SEQ-06 — Close sequence step 6: Assess each inventory org and clear all blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess & clear; module Inventory / Costing; action Assess each inventory org and clear all blockers. Depends on: 3. Scope/reports: Organization Code(s) + Period. Entry criteria: Inventory/Cost responsibility has access to every org. Exit/completion criteria: Each org Green: no pending transactions, missing accounting or pending cost adjustments. Owner: Inventory/Cost owner. Evidence to retain: INV_Close_Readiness / per-org evidence. Notes: 

#### EXCEL:SEQ-07 — Close sequence step 7: Assess each named book and clear all FA blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess & clear; module Fixed Assets; action Assess each named book and clear all FA blockers. Depends on: 3. Scope/reports: Book + Period. Entry criteria: An FA book is named and Assets responsibility can access it. Exit/completion criteria: Per book: additions posted, depreciation run, FA/GL variance within materiality. Owner: FA owner. Evidence to retain: FA_Close_Readiness / FA reports. Notes: N/A only when no FA book is in scope

#### EXCEL:SEQ-08 — Close sequence step 8: Assess receipt accrual and clear blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess & clear; module Purchasing; action Assess receipt accrual and clear blockers. Depends on: 3. Scope/reports: OU + Period; accrual and uninvoiced receipts reports. Entry criteria: Purchasing responsibility and scope valid. Exit/completion criteria: Current accrual snapshot; variance and aged backlog within configured thresholds. Owner: Purchasing owner. Evidence to retain: PO_Close_Readiness / PO_Accrual_Recon / PO_Uninvoiced. Notes: Optional unless PO/accruals are in scope

#### EXCEL:SEQ-09 — Close sequence step 9: Assess bank reconciliation and clear blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess & clear; module Cash Management; action Assess bank reconciliation and clear blockers. Depends on: 3. Scope/reports: Bank Account(s) + Period/statement range. Entry criteria: CE responsibility has access to every bank account. Exit/completion criteria: No unreconciled lines; bank/GL variance within materiality. Owner: Treasury / CE owner. Evidence to retain: CE_Recon_Readiness / Unreconciled_Lines / GL_Cash_Recon. Notes: Optional unless CE is in scope

#### EXCEL:SEQ-10 — Close sequence step 10: Tie AP, AR, Inventory and FA control balances to GL

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Reconcile; module Subledger-to-GL; action Tie AP, AR, Inventory and FA control balances to GL. Depends on: 4,5,6,7. Scope/reports: Ledger + Period; module balance reports + GL Trial Balance - Detail. Entry criteria: Included subledgers are Green or variances are understood. Exit/completion criteria: All included balances tie within materiality; no unknown control-account mapping. Owner: Finance / GL owner. Evidence to retain: Subledger_GL_Recon. Notes: Recommended; mark N/A only if explicitly excluded

#### EXCEL:SEQ-11 — Close sequence step 11: Investigate and resolve reconciliation variances

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Clear; module Subledger-to-GL; action Investigate and resolve reconciliation variances. Depends on: 10. Scope/reports: Variance details and AR explainer if needed. Entry criteria: A variance exceeds materiality or mapping is unclear. Exit/completion criteria: Variance cleared, or documented/resolved before GL close; re-run recon. Owner: Finance / module owners. Evidence to retain: Updated reconciliation evidence. Notes: 

#### EXCEL:SEQ-12 — Close sequence step 12: Refresh close-program health before GL close

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Monitor; module Close Process; action Refresh close-program health before GL close. Depends on: 11. Scope/reports: FND Concurrent Requests for the close-family programs. Entry criteria: Accounting/transfer/depreciation/import jobs have been run. Exit/completion criteria: No Error or Pending/Inactive-no-manager; warnings reviewed. Owner: Concurrent program owner. Evidence to retain: Updated Close_Process_Monitor. Notes: 

#### EXCEL:SEQ-13 — Close sequence step 13: Run GL readiness assessment

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Assess; module General Ledger; action Run GL readiness assessment. Depends on: 12. Scope/reports: Ledger + Period; GL Period Status + GL Journals; optional GL Trial Balance - Detail. Entry criteria: Subledgers are closed/reconciled and close programs are healthy. Exit/completion criteria: GL readiness list captured: open subledger periods, unposted/error journals, suspense/TB issues. Owner: GL owner. Evidence to retain: GL_Close_Readiness / GL_Period_Status / GL_Unposted_Journals. Notes: 

#### EXCEL:SEQ-14 — Close sequence step 14: Post/correct journals and resolve GL blockers

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Clear; module General Ledger; action Post/correct journals and resolve GL blockers. Depends on: 13. Scope/reports: GL Journals and trial balance details. Entry criteria: Any unposted journal, error journal, suspense balance or open subledger period. Exit/completion criteria: All journals posted, subledger periods closed, trial balance in balance; re-run GL assessment. Owner: GL owner. Evidence to retain: Updated GL evidence. Notes: 

#### EXCEL:SEQ-15 — Close sequence step 15: Close the GL period

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Close; module General Ledger; action Close the GL period. Depends on: 14. Scope/reports: GL period-close function for Ledger + Period. Entry criteria: GL assessment is Green and all prerequisite module evidence is complete. Exit/completion criteria: GL period status = Closed; close request/process completed normally. Owner: GL owner. Evidence to retain: Final GL close status. Notes: 

#### EXCEL:SEQ-16 — Close sequence step 16: Save evidence and sign off the close

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Phase Sign off; module All; action Save evidence and sign off the close. Depends on: 15. Scope/reports: All module dashboards, report sheets, request IDs and reconciliation evidence. Entry criteria: GL period closed. Exit/completion criteria: All in-scope rows Complete; exceptions/Not Assessed explicitly documented; evidence archived. Owner: Controller / close owner. Evidence to retain: Final close pack. Notes: 

### Fixed Assets / Blocker / review / not-assessed rule

#### EXCEL:FA-01 — FA-01: Unposted mass-additions backlog

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** FA, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_fa_close_status, get_fa_gl_bridge
- **Capability gaps:** GAP:FA_MASS_ADDITIONS

Blocker: Unposted mass-additions backlog. Evidence: FA Unposted Mass Additions returns unposted additions; New lines are ready to post.. Required source report(s): FA Unposted Mass Additions. Remediation: Review and post via FA Mass Additions Upload / Post Mass Additions.. Timing/threshold: Per book, before FA close. Notes: Statuses include New, On Hold and Merged. Capability limitation: GAP:FA_MASS_ADDITIONS (MISSING_OR_UNVERIFIED). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:FA-02 — FA-02: Depreciation not run for the period

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** FA, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_fa_close_status, get_fa_gl_bridge
- **Capability gaps:** GAP:FA_DEPRECIATION_STATUS

Blocker: Depreciation not run for the period. Evidence: FA Depreciation by period shows latest depreciation period before the target period.. Required source report(s): FA Depreciation by period. Remediation: Run Depreciation for the target period.. Timing/threshold: Per book, before FA close. Notes: Latest period with depreciation rows indicates last run. Capability limitation: GAP:FA_DEPRECIATION_STATUS (MISSING). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:FA-03 — FA-03: FA-to-GL reconciliation variance over materiality

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** FA, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_fa_close_status, get_fa_gl_bridge

Blocker: FA-to-GL reconciliation variance over materiality. Evidence: FA Journal Entry Reserve Ledger differs from GL asset/accumulated-depreciation accounts over materiality.. Required source report(s): FA Journal Entry Reserve Ledger + GL Trial Balance - Detail. Remediation: Investigate the difference.. Timing/threshold: Per book, before FA close. Notes: Optional in module skill; Red when over materiality in subledger reconciliation.

#### EXCEL:FA-NS — FA-NS: Mass-additions source unconfirmed

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** FA, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_fa_close_status, get_fa_gl_bridge
- **Capability gaps:** GAP:FA_MASS_ADDITIONS

Not Assessed: Mass-additions source unconfirmed. Evidence: FA Unposted Mass Additions is missing or its backlog cannot be confirmed.. Required source report(s): FA Unposted Mass Additions. Remediation: Report Not Assessed; do not report a false Green.. Timing/threshold: Per book. Notes:  Capability limitation: GAP:FA_MASS_ADDITIONS (MISSING_OR_UNVERIFIED). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:FA-R01 — FA-R01: Pending additions, adjustments or retirements

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** FA, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_fa_close_status, get_fa_gl_bridge

Review: Pending additions, adjustments or retirements. Evidence: Transactions are not yet processed.. Required source report(s): FA analysis. Remediation: Process before close.. Timing/threshold: Per book, before FA close. Notes: Review only

### GL / BUSINESS_RULE

#### CARRY:RULE_CODE:GL_ERROR_STATUS_HEADER — General Ledger journal headers in error status

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A GL journal header in error status is a confirmed close blocker.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:RULE_CODE:GL_FUTURE_UNPOSTED_HEADER — Future-dated unposted General Ledger journal entries

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Informational only. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: A future-dated unposted GL header is informational and must not be described as overdue.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:RULE_CODE:GL_INTERFACE_BACKLOG — General Ledger interface backlog

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: GL interface rows or groups are readiness backlog unless returned data explicitly proves a blocking error.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:RULE_CODE:GL_UNBALANCED_DUE_BATCH — Unbalanced General Ledger batches due for posting

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: An unbalanced due GL batch is a confirmed close blocker.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:RULE_CODE:GL_UNPOSTED_DUE_HEADER — Due General Ledger journal entries that remain unposted

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 80
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: An unposted due GL header is readiness backlog requiring review, not by itself a confirmed accounting failure.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### GL / CLASSIFICATION

#### CARRY:POLICY:GL_CLASSIFICATION — General Ledger readiness classification

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 95
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

For the current GL readiness contract, error-status journal headers and unbalanced due batches are confirmed GL close blockers. Unverified due batches are a distinct review category and must never be called unbalanced. Due unposted journal headers and interface backlog require review unless explicit evidence proves a blocking error. Future-dated unposted journals are informational and are not overdue. Preserve every returned qualifier exactly.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### GL / TOOL_CONTRACT

#### TOOL:get-ap-gl-reconciliation — Required contract: get-ap-gl-reconciliation

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-gl-reconciliation

This tool contract is required in the target AI catalog and must not be dropped. Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures. Target mapping: get_ap_gl_reconciliation. Mapping status: MAPPED_SUPPORTED. App-128 AP/GL reconciliation. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-gl-reconciliation-cache-v2 — Required contract: get-ap-gl-reconciliation-cache-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** VERIFY_REQUIRED
- **Mapped tools:** get-ap-gl-reconciliation-cache-v2
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Returns the exact GL/AP reconciliation rows already generated and displayed on Page 24. When this tool is available, use it instead of get_ap_gl_reconciliation_v2 so the remote GL reconciliation is not run again. Use for reconciliation totals, balances, variances, account ranking, period activity, and YTD activity. Exact Page 24 reconciliation results from the current APEX session, one row per full GL liability account. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. These cached rows match the report the user just viewed. Target mapping: get_ap_gl_reconciliation. Mapping status: VERIFY_REQUIRED. Confirm cache/version semantics in app 128. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ap-gl-reconciliation-v2 — Required contract: get-ap-gl-reconciliation-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ap-gl-reconciliation-v2

This tool contract is required in the target AI catalog and must not be dropped. Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures. Target mapping: get_ap_gl_reconciliation. Mapping status: MAPPED_SUPPORTED. App-128 AP/GL reconciliation. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-gl-reconciliation-cache-v2 — Required contract: get-ar-gl-reconciliation-cache-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** VERIFY_REQUIRED
- **Mapped tools:** get-ar-gl-reconciliation-cache-v2
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Returns the exact GL/AR reconciliation rows already generated on Page 34. Prefer this tool whenever it is available so the remote GL query is not run again. Use for totals, variance ranking, balance comparison, and full-account analysis. Exact Page 34 session results, one row per AR-driven full receivable account. All balances are ledger-functional. VARIANCE_AMOUNT equals AR open accounted amount minus GL ending balance. Absolute variance below 0.01 is Balanced. Null GL ending balance is unknown, not zero. Target mapping: get_ar_gl_reconciliation. Mapping status: VERIFY_REQUIRED. Confirm cache/version semantics in app 128. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-gl-reconciliation-cache-v3 — Required contract: get-ar-gl-reconciliation-cache-v3

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** VERIFY_REQUIRED
- **Mapped tools:** get-ar-gl-reconciliation-cache-v3
- **Capability gaps:** GAP:REQUIRED_26_TOOL_CONTRACTS

This tool contract is required in the target AI catalog and must not be dropped. Current complete Page 34 GL/AR reconciliation cache. Prefer this tool for every reconciliation question after Page 34 has run. Includes AR not transferred and all three period activity buckets. Exact Page 34 V3 session results. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is cumulative and diagnostic only. VARIANCE_AMOUNT is AR open accounted amount minus GL ending balance. Null GL ending balance is unknown, not zero. Target mapping: get_ar_gl_reconciliation. Mapping status: VERIFY_REQUIRED. Confirm cache/version semantics in app 128. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-gl-reconciliation-v2 — Required contract: get-ar-gl-reconciliation-v2

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ar-gl-reconciliation-v2

This tool contract is required in the target AI catalog and must not be dropped. Runs live GL/AR reconciliation for the selected snapshot. Call only when the user explicitly asks to reconcile AR to GL or analyze variances and no Page 34 cached result is available. The remote GL portion normally takes approximately 20 to 30 seconds. AR-driven reconciliation with one row per full receivable account having a non-zero AR open accounted balance. All balances are ledger-functional. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. Absolute variance below 0.01 is Balanced. Null GL ending balance means no matching GL balance was returned and is not zero. Target mapping: get_ar_gl_reconciliation. Mapping status: MAPPED_SUPPORTED. App-128 AR/GL reconciliation. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-ar-gl-reconciliation-v3 — Required contract: get-ar-gl-reconciliation-v3

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-ar-gl-reconciliation-v3

This tool contract is required in the target AI catalog and must not be dropped. Current complete live GL/AR reconciliation. Use for all GL/AR reconciliation or variance questions when the Page 34 V3 cache is unavailable. Includes AR not transferred and the Receivables, Revaluation, and Non-Receivables period buckets. One AR-driven row per full receivable account with non-zero open AR. All amounts are ledger-functional and debit-positive. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is diagnostic only and is not part of the variance formula. Null GL ending balance means no matching GL balance was returned and is not zero. Target mapping: get_ar_gl_reconciliation. Mapping status: MAPPED_SUPPORTED. App-128 AR/GL reconciliation. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

#### TOOL:get-gl-readiness — Required contract: get-gl-readiness

- **Source:** REQUIRED_TOOL_CONTRACT
- **Mandatory:** Yes
- **Priority:** 70
- **Categories:** (none)
- **Review status:** MAPPED_SUPPORTED
- **Mapped tools:** get-gl-readiness

This tool contract is required in the target AI catalog and must not be dropped. Returns current General Ledger readiness metrics plus an authoritative classification statement. Preserve ERROR STATUS, UNVERIFIED, and UNBALANCED as distinct categories. Only error-status headers and unbalanced due batches are confirmed GL close blockers; never describe unbalanced batches as unverified. Target mapping: get_gl_readiness. Mapping status: MAPPED_SUPPORTED. App-128 GL readiness. If the underlying report or knowledge tool is not yet available in app 128, return Not Assessed and record the implementation gap. Do not claim execution or invent facts.

### General Ledger / Blocker / review / not-assessed rule

#### EXCEL:GL-01 — GL-01: Subledger periods still Open

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** GL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_gl_readiness, get_gl_unposted_journals, get_period_close_status

Blocker: Subledger periods still Open. Evidence: GL Period Status shows one or more subledger periods still Open for the period.. Required source report(s): GL Period Status. Remediation: Close AP, AR, Inventory/Costing and FA first; clear their blockers.. Timing/threshold: Before GL close. Notes: Month-end sequence puts subledgers before GL.

#### EXCEL:GL-02 — GL-02: Unposted journals

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** GL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_gl_readiness, get_gl_unposted_journals, get_period_close_status

Blocker: Unposted journals. Evidence: GL Journals returns journals with posted = No for the period.. Required source report(s): GL Journals. Remediation: Run Posting. For adjusting/top-side entries, load through GL Journal Upload and then post.. Timing/threshold: Before GL close. Notes: 

#### EXCEL:GL-03 — GL-03: Journals in error / Journal Import errors

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** GL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_gl_readiness, get_gl_unposted_journals, get_period_close_status

Blocker: Journals in error / Journal Import errors. Evidence: GL Journals or Journal Import output contains error journals.. Required source report(s): GL Journals / Journal Import. Remediation: Fix the cause and repost/reimport.. Timing/threshold: Before GL close. Notes: 

#### EXCEL:GL-04 — GL-04: Trial balance out of balance / suspense balances

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** GL, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_gl_readiness, get_gl_unposted_journals, get_period_close_status
- **Capability gaps:** GAP:GL_TB_SUSPENSE

Blocker: Trial balance out of balance / suspense balances. Evidence: GL Trial Balance - Detail shows an unbalanced trial balance or suspense balance.. Required source report(s): GL Trial Balance - Detail. Remediation: Investigate suspense and unbalanced sources.. Timing/threshold: Before GL close. Notes: Optional report in skill; condition is still classified Blocker. Capability limitation: GAP:GL_TB_SUSPENSE (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:GL-R01 — GL-R01: Untranslated or unrevalued balances

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** GL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_gl_readiness, get_gl_unposted_journals, get_period_close_status

Review: Untranslated or unrevalued balances. Evidence: Foreign-currency ledgers have balances requiring translation or revaluation.. Required source report(s): GL analysis. Remediation: Run Translation or Revaluation if required.. Timing/threshold: Before GL close. Notes: Review only

### Inventory / Costing / Blocker / review / not-assessed rule

#### EXCEL:INV-01 — INV-01: Pending material transactions / interface backlog

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** INV, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status

Blocker: Pending material transactions / interface backlog. Evidence: INV Period Close Pending Transactions returns pending material transactions or interface backlog.. Required source report(s): INV Period Close Pending Transactions. Remediation: Resolve pending rows and resubmit the relevant interface manager.. Timing/threshold: Per inventory org, before INV close. Notes: Includes pending material and interface transactions identified by the report.

#### EXCEL:INV-02 — INV-02: Missing WIP accounting

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** INV, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status

Blocker: Missing WIP accounting. Evidence: CAC Missing WIP Accounting Transactions returns rows for the org and period.. Required source report(s): CAC Missing WIP Accounting Transactions. Remediation: Run Cost Manager / create accounting for WIP.. Timing/threshold: Per inventory org, before INV close. Notes: 

#### EXCEL:INV-03 — INV-03: Missing receiving accounting

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** INV, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status

Blocker: Missing receiving accounting. Evidence: CAC Missing Receiving Accounting Transactions returns rows for the org and period.. Required source report(s): CAC Missing Receiving Accounting Transactions. Remediation: Run Create Accounting for receiving.. Timing/threshold: Per inventory org, before INV close. Notes: 

#### EXCEL:INV-04 — INV-04: Pending inventory cost adjustments

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** INV, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:CAC_INVENTORY_COST_ADJ

Blocker: Pending inventory cost adjustments. Evidence: CAC Inventory Pending Cost Adjustment returns rows.. Required source report(s): CAC Inventory Pending Cost Adjustment. Remediation: Process the pending cost adjustment.. Timing/threshold: Per inventory org, before INV close. Notes:  Capability limitation: GAP:CAC_INVENTORY_COST_ADJ (MISSING). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:INV-05 — INV-05: Pending WIP / ICP PII cost adjustments

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** INV, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:CAC_ICP_PII_WIP_COST_ADJ

Blocker: Pending WIP / ICP PII cost adjustments. Evidence: CAC ICP PII WIP Pending Cost Adjustment returns rows.. Required source report(s): CAC ICP PII WIP Pending Cost Adjustment. Remediation: Process the pending cost adjustment.. Timing/threshold: Per inventory org, before INV close. Notes: Relevant where ICP PII/costing functionality applies. Capability limitation: GAP:CAC_ICP_PII_WIP_COST_ADJ (MISSING). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:INV-NS — INV-NS: Organization access or period status missing

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** INV, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status

Not Assessed: Organization access or period status missing. Evidence: Responsibility lacks org access, or CAC Accounting Period Status cannot confirm each org is Open/not Never Opened.. Required source report(s): CAC Accounting Period Status. Remediation: Resolve access/status before relying on a Green result.. Timing/threshold: Per inventory org. Notes: No rows under an inaccessible org can look like a false Green.

#### EXCEL:INV-R01 — INV-R01: Uninvoiced receipts / accrual reconciliation

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** INV, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status
- **Capability gaps:** GAP:PO_ACCRUAL_RECON

Review: Uninvoiced receipts / accrual reconciliation. Evidence: CST Uninvoiced Receipts or CST AP and PO Accrual Reconciliation returns aged/accrual items.. Required source report(s): CST Uninvoiced Receipts / CST AP and PO Accrual Reconciliation. Remediation: Period-end accrual; reconcile to GL.. Timing/threshold: Before INV close. Notes: Review in the Inventory skill; also covered by the Purchasing close skill. Capability limitation: GAP:PO_ACCRUAL_RECON (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:INV-R02 — INV-R02: Subinventory value vs GL

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** INV, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_sla_accounting_exceptions, get_sla_accounting_errors, get_inventory_pending_transactions, get_inventory_pending_details, get_inventory_gl_reconciliation, get_period_close_status

Review: Subinventory value vs GL. Evidence: CST Period Close Subinventory Value differs from GL inventory balance.. Required source report(s): CST Period Close Subinventory Value + GL Trial Balance - Detail. Remediation: Perform Inventory-to-GL tie-out and investigate differences.. Timing/threshold: Before INV close. Notes: Subledger-to-GL skill treats variance over materiality as Red.

### MONTH_END / CLASSIFICATION

#### CARRY:UAI:AP_AR_BLOCKERS — AP and AR unresolved accounting events

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** AP, AR, CLOSE
- **Review status:** REVIEWED_CANDIDATE

For the selected accounting period, every unresolved PROCESSING/ACCOUNTING ERROR, ACCOUNTING NOT FINAL, NOT TRANSFERRED TO GL, and UNPROCESSED EVENT is a close blocker in its own module. Keep Payables and Receivables counts separate. Use XLA event date for earliest date, latest date, and any age discussion. Age may help order investigation but must never downgrade blocker status. Do not use RED, AMBER, GREEN, INFORMATIONAL, or ACTIONABLE labels.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:UAI:GL_READINESS — General Ledger readiness interpretation

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 97
- **Categories:** CLOSE, GL
- **Review status:** REVIEWED_CANDIDATE

Preserve General Ledger categories exactly as returned. Error-status journal headers and unbalanced due batches are close blockers. Unverified batches remain a distinct review category and must never be called unbalanced. Unposted due headers and interface rows are factual readiness backlogs. Future unposted headers remain distinct. Do not use color labels or combine unlike categories.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### MONTH_END / DECISION_POLICY

#### CARRY:UAI:TOOL_ROUTING — Universal factual-tool routing

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 99
- **Categories:** ALL
- **Review status:** REVIEWED_CANDIDATE

Use the smallest factual tool set that answers the question. AP-only readiness questions use get_ap_readiness. AR-only readiness questions use get_ar_readiness. Combined AP and AR readiness questions use both. Broad close questions use factual close scope, GL, AP, AR, and executive evidence. Use a valid page cache before a live reconciliation. Use the exact-summary tool for reconciliation totals and detail tools only for account-level explanation. AP holds and AR unapplied tools are called only when explicitly requested.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### MONTH_END / MEASUREMENT

#### CARRY:UAI:RECONCILIATION_TOTALS — Authoritative reconciliation totals and formulas

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 94
- **Categories:** RECONCILIATION
- **Review status:** REVIEWED_CANDIDATE

For Page 24 AP-to-GL totals use get_ap_reconciliation_exact_summary_v1. For Page 34 AR-to-GL totals use get_ar_reconciliation_exact_summary_v1. Never total rounded detail rows or substitute the broader snapshot total. AP variance equals AP open accounted total minus GL closing balance. AR period net equals Receivables plus revaluation plus non-Receivables activity; GL ending equals beginning plus period net; AR variance equals AR open accounted total minus GL ending. AR not transferred is diagnostic only. A missing GL balance is unknown, not zero. The deterministic balance tolerance is 0.01.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:UAI:CURRENCY — Currency-safe amount interpretation

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 93
- **Categories:** AP, AR, RECONCILIATION
- **Review status:** REVIEWED_CANDIDATE

Never total entered or receipt-currency amounts across different currencies. Ledger-functional accounted amounts may be aggregated only within the returned ledger and currency scope. Distinguish original entered amount, original accounted amount, and remaining accounted open balance. For AP holds, deduplicate invoices before totaling outstanding held amount. For AR unapplied receipts, keep receipt currency and ledger currency separately identified.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### MONTH_END / RESPONSE_POLICY

#### CARRY:UAI:EVIDENCE_DISCIPLINE — Universal factual evidence discipline

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 100
- **Categories:** ALL
- **Review status:** REVIEWED_CANDIDATE

Current numeric evidence must come only from the approved factual tools for the selected database source, accounting period, ledger, and page scope. Always preserve returned source status and refresh timestamps. QUEUED, RUNNING, PARTIAL, FAILED, UNAVAILABLE, missing, and null values are not zero. Never invent a balance, count, classification, cause, priority, or recommendation that is not supported by factual evidence and applicable published guidance.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:UAI:EXECUTIVE_SUMMARY — Factual executive close presentation

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 91
- **Categories:** CLOSE, EXECUTIVE
- **Review status:** REVIEWED_CANDIDATE

An executive close answer presents factual GL, Payables, and Receivables evidence by module and ledger without inventing a cross-module ranking or adding event counts across modules. Include database source, period, freshness, and source status. Exclude AP holds and AR unapplied receipts unless explicitly requested. Always include the Cost Management boundary statement and Page 41 direction.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### MONTH_END / SCOPE_POLICY

#### CARRY:UAI:COST_BOUNDARY — Cost Management close boundary

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 96
- **Categories:** CLOSE, COST, EXECUTIVE
- **Review status:** REVIEWED_CANDIDATE

Inventory and Cost Management close is important but is not part of the consolidated GL, Payables, and Receivables result because Cost Management periods are maintained by inventory organization. Every broad or executive close answer must state this exclusion and direct the user to the dedicated Inventory/Cost Management SLA Page 41 analysis.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:UAI:REFERENCE_ONLY — Reference-only AP holds and AR unapplied receipts

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 95
- **Categories:** CLOSE, EXECUTIVE
- **Review status:** REVIEWED_CANDIDATE

Current AP holds and current AR unapplied or unidentified receipts are operational reference information. They are excluded from close-readiness evidence, blocker conclusions, executive summaries, and priority rankings. Use them only when the user explicitly asks about AP holds or AR unapplied receipts, and state that they are current-state rather than selected-period evidence.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

#### CARRY:UAI:SNAPSHOT_SCOPE — Historical snapshot and missing-source interpretation

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 92
- **Categories:** AP, AR
- **Review status:** REVIEWED_CANDIDATE

AP and AR snapshot tools describe local historical snapshots, not live EBS results. Use only the exact database source, period or as-of date, ledger, company, and configured aging scope returned by the tool. A missing snapshot, stale cache, partial preparation, or unavailable source must be reported explicitly and must never be treated as a zero balance or successful reconciliation.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### MONTH_END / TERMINOLOGY

#### CARRY:UAI:PLAIN_LANGUAGE — Plain accounting language

- **Source:** APP120_EXISTING
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL
- **Review status:** REVIEWED_CANDIDATE

Use concise, plain accounting language for end users. Explain what a returned fact means without exposing tool names, package names, table names, vector identifiers, hidden IDs, credentials, or implementation details. Clearly distinguish factual evidence from published policy guidance and from any suggested investigation step.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### Module Gates / Module gate

#### EXCEL:AP — Module gate: AP

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: AP Period Close Exceptions. Gate/exit criteria: No unaccounted distributions/payments/events, no invoices without distributions, no unconfirmed batches; AP period open; optional AP/GL tie-out within materiality.. Evidence location: AP Close Readiness / AP Period Close Exceptions. Blocked when: Any AP Blocker present. Sign-off by: . Notes: 

#### EXCEL:AR — Module gate: AR

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: AR Unaccounted Transaction Sweep + AR Autoinvoice Interface. Gate/exit criteria: No unaccounted AR, AutoInvoice errors or incomplete transactions; optional AR/GL tie-out within materiality.. Evidence location: AR_Close_Readiness / AR_Unaccounted / AR_AutoInvoice_Errors. Blocked when: Any AR Blocker present. Sign-off by: . Notes: 

#### EXCEL:Cash Management — Module gate: Cash Management

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: CE Transactions Available for Reconciliation + CE General Ledger Reconciliation. Gate/exit criteria: No unreconciled statement lines; bank/GL variance within materiality.. Evidence location: CE_Recon_Readiness / Unreconciled_Lines / GL_Cash_Recon. Blocked when: Any CE Blocker. Sign-off by: . Notes: 

#### EXCEL:Close Process — Module gate: Close Process

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: FND Concurrent Requests. Gate/exit criteria: No close-family request in Error or Pending/Inactive with no manager; warnings reviewed.. Evidence location: Close_Process_Monitor / Close_Requests. Blocked when: Any Error or Pending-no-manager request. Sign-off by: . Notes: 

#### EXCEL:Fixed Assets — Module gate: Fixed Assets

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: FA Depreciation by period + FA Unposted Mass Additions. Gate/exit criteria: Per book: additions posted, depreciation run, optional FA/GL tie-out within materiality.. Evidence location: FA_Close_Readiness / FA_Mass_Additions / FA_Depreciation. Blocked when: Any FA Blocker. Sign-off by: . Notes: 

#### EXCEL:General Ledger — Module gate: General Ledger

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: GL Period Status + GL Journals (+ optional GL Trial Balance - Detail). Gate/exit criteria: All subledger periods closed; all journals posted; no error journals; trial balance in balance.. Evidence location: GL_Close_Readiness / GL_Period_Status / GL_Unposted_Journals. Blocked when: Any GL Blocker. Sign-off by: . Notes: 

#### EXCEL:Inventory / Costing — Module gate: Inventory / Costing

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: INV Period Close Pending Transactions + missing accounting reports + pending cost adjustment reports. Gate/exit criteria: Per org: no pending transactions, missing WIP/receiving accounting or pending cost adjustments.. Evidence location: INV_Close_Readiness / Pending_Transactions / Missing_Accounting. Blocked when: Any INV Blocker or inaccessible org. Sign-off by: . Notes: 

#### EXCEL:Purchasing — Module gate: Purchasing

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: CST AP and PO Accrual Reconciliation + CST Uninvoiced Receipts. Gate/exit criteria: Current accrual snapshot; variance within materiality; no aged uninvoiced receipts above thresholds.. Evidence location: PO_Close_Readiness / PO_Accrual_Recon / PO_Uninvoiced. Blocked when: Variance/backlog over threshold or stale snapshot. Sign-off by: . Notes: 

#### EXCEL:Subledger GL Recon — Module gate: Subledger GL Recon

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 90
- **Categories:** ALL, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_dashboard_overview, get_period_close_status, get_gl_readiness, get_ap_accounting_exceptions, get_ar_accounting_exceptions, get_sla_accounting_exceptions, get_inventory_gl_reconciliation, get_fa_gl_bridge, get_process_monitor

Primary evidence: AP/AR/INV/FA balance sources + GL Trial Balance - Detail. Gate/exit criteria: Every included subledger ties to its GL control account within materiality.. Evidence location: Subledger_GL_Recon. Blocked when: Any variance over materiality or unknown mapping. Sign-off by: . Notes: 

### Purchasing / Blocker / review / not-assessed rule

#### EXCEL:PO-01 — PO-01: AP/PO accrual reconciliation variance over materiality

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** PO, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_inventory_gl_reconciliation
- **Capability gaps:** GAP:PO_ACCRUAL_RECON

Blocker: AP/PO accrual reconciliation variance over materiality. Evidence: CST AP and PO Accrual Reconciliation net accrual variance exceeds materiality.. Required source report(s): CST AP and PO Accrual Reconciliation. Remediation: Investigate write-offs and mismatched invoices before close.. Timing/threshold: Default > $1,000 net variance. Notes: Threshold is configurable in the skill. Capability limitation: GAP:PO_ACCRUAL_RECON (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:PO-02 — PO-02: Aged uninvoiced receipts above threshold

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** PO, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_inventory_gl_reconciliation
- **Capability gaps:** GAP:PO_ACCRUAL_RECON

Blocker: Aged uninvoiced receipts above threshold. Evidence: Uninvoiced receipt lines older than the aging threshold and above the line amount floor.. Required source report(s): CST Uninvoiced Receipts. Remediation: Chase missing invoices or resolve the receipt; aged lines remain in accrual.. Timing/threshold: Default > 30 days and > $100/line. Notes: Thresholds are configurable. Capability limitation: GAP:PO_ACCRUAL_RECON (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:PO-03 — PO-03: Accrual snapshot older than period end

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** PO, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_inventory_gl_reconciliation
- **Capability gaps:** GAP:PO_ACCRUAL_RECON

Blocker (data): Accrual snapshot older than period end. Evidence: The accrual reload snapshot/load request predates period end.. Required source report(s): CST AP and PO Accrual Reconciliation. Remediation: Run the accrual load and re-assess. Until then, mark Not Assessable, never Green.. Timing/threshold: Snapshot must cover period end. Notes:  Capability limitation: GAP:PO_ACCRUAL_RECON (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:PO-R01 — PO-R01: PO period status anomaly

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** PO, CLOSE
- **Review status:** MAPPED
- **Mapped tools:** get_sla_accounting_exceptions, get_inventory_gl_reconciliation

Review: PO period status anomaly. Evidence: PO period already closed or prior period still open.. Required source report(s): CAC Accounting Period Status. Remediation: Resolve period statuses with GL/INV owner.. Timing/threshold: Before PO close. Notes: Review only

#### EXCEL:PO-R02 — PO-R02: Open POs past need-by date

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** PO, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_sla_accounting_exceptions, get_inventory_gl_reconciliation
- **Capability gaps:** GAP:PO_OPEN_ORDERS

Review: Open POs past need-by date. Evidence: PO Headers and Lines shows old open orders past need-by.. Required source report(s): PO Headers and Lines. Remediation: Close/cancel candidates as housekeeping.. Timing/threshold: Before PO close. Notes: Does not block close by itself Capability limitation: GAP:PO_OPEN_ORDERS (SOURCE_SQL_AVAILABLE). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

### RECONCILIATION / MEASUREMENT

#### CARRY:POLICY:RECONCILIATION_TOTALS — Use page-exact reconciliation totals

- **Source:** APP120_EXISTING
- **Mandatory:** No
- **Priority:** 92
- **Categories:** (none)
- **Review status:** REVIEWED_CANDIDATE

When the selected AP or AR reconciliation page cache is available, use its exact summary result for reconciliation totals. Do not substitute a broader snapshot total and do not independently add rounded detail rows. A missing GL balance is unknown, not zero. Preserve the documented variance direction for the selected module.

AP128 migration note: This is retained as candidate guidance. Use the Excel rule and the canonical app-128 tool catalog for current scope and evidence; app-120 tool names and app-120-only behavior must not be assumed.

### Subledger-to-GL Reconciliation / Blocker / review / not-assessed rule

#### EXCEL:REC-01 — REC-01: AP liability does not tie to GL

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** REC, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_gl_reconciliation, get_ar_gl_reconciliation, get_inventory_gl_reconciliation, get_fa_gl_bridge
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING

Blocker: AP liability does not tie to GL. Evidence: AP Trial Balance liability ending balance differs from GL liability control account.. Required source report(s): AP Trial Balance + GL Trial Balance - Detail. Remediation: Investigate the AP/GL control-account difference.. Timing/threshold: After AP readiness, before GL close. Notes: Variance = subledger balance − GL balance. Capability limitation: GAP:CONTROL_ACCOUNT_MAPPING (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:REC-02 — REC-02: AR closing balance does not tie to GL

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** REC, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_gl_reconciliation, get_ar_gl_reconciliation, get_inventory_gl_reconciliation, get_fa_gl_bridge
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING

Blocker: AR closing balance does not tie to GL. Evidence: AR closing/aging balance differs from GL closing balance for a receivable account.. Required source report(s): AR Aging to GL Reconciliation / AR to GL Reconciliation. Remediation: Investigate the AR/GL difference; use Customer Differences explainer if needed.. Timing/threshold: After AR readiness, before GL close. Notes: Fallback AR to GL Reconciliation ties period Receivables activity only. Capability limitation: GAP:CONTROL_ACCOUNT_MAPPING (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:REC-03 — REC-03: Inventory value does not tie to GL

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** REC, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_gl_reconciliation, get_ar_gl_reconciliation, get_inventory_gl_reconciliation, get_fa_gl_bridge
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING

Blocker: Inventory value does not tie to GL. Evidence: CST Period Close Subinventory Value differs from GL inventory accounts over materiality.. Required source report(s): CST Period Close Subinventory Value + GL Trial Balance - Detail. Remediation: Investigate the Inventory/GL difference.. Timing/threshold: After INV readiness, before GL close. Notes: Include accrual reconciliation where relevant. Capability limitation: GAP:CONTROL_ACCOUNT_MAPPING (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:REC-04 — REC-04: FA cost/reserve does not tie to GL

- **Source:** EXCEL_BASELINE
- **Mandatory:** Yes
- **Priority:** 98
- **Categories:** REC, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_gl_reconciliation, get_ar_gl_reconciliation, get_inventory_gl_reconciliation, get_fa_gl_bridge
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING

Blocker: FA cost/reserve does not tie to GL. Evidence: FA cost + reserve balances differ from GL asset/accumulated-depreciation accounts over materiality.. Required source report(s): FA Journal Entry Reserve Ledger + GL Trial Balance - Detail. Remediation: Investigate the FA/GL difference.. Timing/threshold: After FA readiness, before GL close. Notes: Per book. Capability limitation: GAP:CONTROL_ACCOUNT_MAPPING (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

#### EXCEL:REC-NS — REC-NS: Control-account mapping unknown

- **Source:** EXCEL_BASELINE
- **Mandatory:** No
- **Priority:** 90
- **Categories:** REC, CLOSE
- **Review status:** HAS_CAPABILITY_GAP
- **Mapped tools:** get_ap_gl_reconciliation, get_ar_gl_reconciliation, get_inventory_gl_reconciliation, get_fa_gl_bridge
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING

Not Assessed: Control-account mapping unknown. Evidence: The instance does not provide a known subledger control-account mapping.. Required source report(s): GL Trial Balance - Detail / setup. Remediation: State that the mapping is unknown; do not report a false tie.. Timing/threshold: Before sign-off. Notes:  Capability limitation: GAP:CONTROL_ACCOUNT_MAPPING (PARTIAL). If the required evidence has not been deployed/validated, answer Not Assessed and name the missing evidence; never return Green or infer zero from missing data.

### TOOL / TOOL_CONTRACT

#### APP128:TOOL:get_ai_usage — Business contract: get_ai_usage

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ai_usage
- **App-128 source:** `xxme_ai_usage_log and xxme_ai_usage_pkg`
- **Parameters:** days, application_id

Tool get_ai_usage is available on app-128 page 75 (Usage by Page & User / AI Call History). Purpose: Operational AI usage, not financial close evidence. Scope: AI operational monitoring. Parameters: days, application_id. Freshness: archived AI web-service log timestamps. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_ap_accounting_exceptions — Business contract: get_ap_accounting_exceptions

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** PARTIAL_VERIFY
- **Mapped tools:** get_ap_accounting_exceptions
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS
- **App-128 source:** `APEX collection P20_AP_EXC populated by xxme_exc_cache_pkg`
- **Parameters:** period_name, db_link, run_period, has_cache

Tool get_ap_accounting_exceptions is available on app-128 page 20 (Payables Exceptions). Purpose: Equivalent app surface exists, but each Blitz AP Period Close Exceptions exception type must be validated before claiming full coverage. Scope: OU/ledger + period. Parameters: period_name, db_link, run_period, has_cache. Freshness: d003 / refresh timestamp and cache status. Coverage status: PARTIAL_VERIFY. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:AP_PERIOD_CLOSE_EXCEPTIONS. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_ap_aging_summary — Business contract: get_ap_aging_summary

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ap_aging_summary
- **App-128 source:** `xx_ap_trial_balance_pkg.get_ap_aging_by_supplier / get_ap_aging_by_year`
- **Parameters:** ledger_id, as_of_date, company_segment, db_link, aging_as_of_date, selected_vendor_id

Tool get_ap_aging_summary is available on app-128 page 23 (Supplier Aging Summary / Invoice Aging Detail). Purpose: Supplier and invoice aging for a loaded snapshot. Scope: AP snapshot + supplier. Parameters: ledger_id, as_of_date, company_segment, db_link, aging_as_of_date, selected_vendor_id. Freshness: selected AP snapshot. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_ap_gl_reconciliation — Business contract: get_ap_gl_reconciliation

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ap_gl_reconciliation
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING
- **App-128 source:** `xx_ap_trial_balance_pkg.get_ap_gl_reconciliation`
- **Parameters:** ledger_id, snapshot_date, company_segment, db_link, gl_as_of_date

Tool get_ap_gl_reconciliation is available on app-128 page 24 (GL AP Reconciliation Report / Reconciliation Invoice Detail). Purpose: Use the exact reconciliation summary; do not sum detail rows for totals. Scope: AP snapshot to GL period + company. Parameters: ledger_id, snapshot_date, company_segment, db_link, gl_as_of_date. Freshness: AP snapshot and GL as-of period. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CONTROL_ACCOUNT_MAPPING. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_ap_trial_balance — Business contract: get_ap_trial_balance

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ap_trial_balance
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING
- **App-128 source:** `xx_ap_trial_balance_snap; loaded by xx_ap_trial_balance_pkg.populate_snapshot`
- **Parameters:** as_of_date, ledger_id, company_segment, db_link

Tool get_ap_trial_balance is available on app-128 page 22 (AP Trial Balance). Purpose: Historical snapshot, not current operational state. Scope: Ledger + company + as-of date. Parameters: as_of_date, ledger_id, company_segment, db_link. Freshness: snapshot loaded_on / loaded_by / as_of_date. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CONTROL_ACCOUNT_MAPPING. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_ar_accounting_exceptions — Business contract: get_ar_accounting_exceptions

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** PARTIAL_VERIFY
- **Mapped tools:** get_ar_accounting_exceptions
- **Capability gaps:** GAP:AR_UNACCOUNTED_SWEEP, GAP:AR_AUTOINVOICE
- **App-128 source:** `APEX collection P30_AR_EXC populated by xxme_exc_cache_pkg`
- **Parameters:** period_name, db_link, run_period, has_cache

Tool get_ar_accounting_exceptions is available on app-128 page 30 (Receivables Exceptions). Purpose: App exception cache exists; the Blitz Unaccounted Transaction Sweep and AutoInvoice error semantics must be verified. Scope: OU/ledger + period. Parameters: period_name, db_link, run_period, has_cache. Freshness: d003 / refresh timestamp and cache status. Coverage status: PARTIAL_VERIFY. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:AR_UNACCOUNTED_SWEEP, GAP:AR_AUTOINVOICE. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_ar_aging_summary — Business contract: get_ar_aging_summary

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ar_aging_summary
- **App-128 source:** `xxme_ar_recon_v2_pkg.get_aging_by_customer / get_aging_detail`
- **Parameters:** db_link, ledger_id, company_segment, period_name, aging_bucket_id, customer_id, bucket_sequence

Tool get_ar_aging_summary is available on app-128 page 33 (Customer Aging Summary / Customer Aging Detail). Purpose: Customer and transaction aging. Scope: AR snapshot + customer + bucket. Parameters: db_link, ledger_id, company_segment, period_name, aging_bucket_id, customer_id, bucket_sequence. Freshness: selected AR snapshot. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_ar_gl_reconciliation — Business contract: get_ar_gl_reconciliation

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ar_gl_reconciliation
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING
- **App-128 source:** `xxme_ar_recon_v2_pkg.get_gl_reconciliation`
- **Parameters:** db_link, ledger_id, company_segment, period_name, aging_bucket_id

Tool get_ar_gl_reconciliation is available on app-128 page 34 (GL AR Reconciliation Report / Receivable Account Detail). Purpose: Exact reconciliation summary and account/customer detail. Scope: AR snapshot to GL + company + aging bucket. Parameters: db_link, ledger_id, company_segment, period_name, aging_bucket_id. Freshness: selected AR snapshot and GL period. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CONTROL_ACCOUNT_MAPPING. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_ar_open_balance — Business contract: get_ar_open_balance

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_ar_open_balance
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING
- **App-128 source:** `xxme_ar_recon_v2_snap; loaded by xxme_ar_recon_v2_pkg.populate_snapshot`
- **Parameters:** db_link, ledger_id, company_segment, period_name, aging_bucket_id

Tool get_ar_open_balance is available on app-128 page 32 (AR Open Balance). Purpose: Historical open-item snapshot. Scope: AR snapshot + customer/control account. Parameters: db_link, ledger_id, company_segment, period_name, aging_bucket_id. Freshness: snapshot as_of_date / loaded metadata. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CONTROL_ACCOUNT_MAPPING. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_current_ap_holds — Business contract: get_current_ap_holds

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_current_ap_holds
- **App-128 source:** `TABLE(xxme_ap_holds_pkg.get_holds(:P21_DB_LINK))`
- **Parameters:** db_link

Tool get_current_ap_holds is available on app-128 page 21 (AP Active Holds). Purpose: Current reference information; not a close blocker by itself. Scope: Current-state operating-unit holds. Parameters: db_link. Freshness: refresh_timestamp returned by tool. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_current_ar_unapplied — Business contract: get_current_ar_unapplied

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_current_ar_unapplied
- **App-128 source:** `TABLE(xxme_ar_unapplied_pkg.get_receipts(:P31_DB_LINK))`
- **Parameters:** db_link

Tool get_current_ar_unapplied is available on app-128 page 31 (AR Unapplied Receipts). Purpose: Review/reference only; not a close blocker by itself. Scope: Current-state receipts. Parameters: db_link. Freshness: refresh_timestamp returned by tool. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_dashboard_overview — Business contract: get_dashboard_overview

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_dashboard_overview
- **App-128 source:** `TABLE(xxme_dashboard_pkg.get_overview_cards(:P1_PERIOD_NAME,:P1_DB_LINK,:APP_ID))`
- **Parameters:** period_name, db_link, application_id

Tool get_dashboard_overview is available on app-128 page 1 (MONTH_END_OVERVIEW). Purpose: High-level navigation/context only; detailed factual tools remain authoritative. Scope: Approved application scope. Parameters: period_name, db_link, application_id. Freshness: dashboard query time. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_fa_close_status — Business contract: get_fa_close_status

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** PARTIAL_VERIFY
- **Mapped tools:** get_fa_close_status
- **Capability gaps:** GAP:FA_MASS_ADDITIONS, GAP:FA_DEPRECIATION_STATUS
- **App-128 source:** `TABLE(xxme_fa_close_pkg.get_close_status(:P71_PERIOD_NAME,:P71_LEDGER_IDS,:P71_BOOK_CLASS))`
- **Parameters:** period_name, ledger_ids, book_class, book_type_code, db_link

Tool get_fa_close_status is available on app-128 page 71 (Fixed Assets Close Status). Purpose: FA close/bridge exists; explicit mass-additions backlog and depreciation-run gates must be validated. Scope: Ledger + asset book + period. Parameters: period_name, ledger_ids, book_class, book_type_code, db_link. Freshness: close status query time. Coverage status: PARTIAL_VERIFY. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:FA_MASS_ADDITIONS, GAP:FA_DEPRECIATION_STATUS. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_fa_gl_bridge — Business contract: get_fa_gl_bridge

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_fa_gl_bridge
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING
- **App-128 source:** `xxme_fa_close_pkg.render_bridge / get_asset_details / get_gl_lines`
- **Parameters:** ledger_id, book_type_code, period_name, db_link

Tool get_fa_gl_bridge is available on app-128 page 72 (FA to SLA to GL Bridge / Asset Details / Actual GL Journal Lines). Purpose: FA-to-SLA-to-GL bridge, asset details and GL journal lines. Scope: Asset book + period + asset/CCID. Parameters: ledger_id, book_type_code, period_name, db_link. Freshness: selected FA period. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CONTROL_ACCOUNT_MAPPING. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_gl_readiness — Business contract: get_gl_readiness

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_gl_readiness
- **App-128 source:** `TABLE(xxme_gl_summary_pkg.get_summary(:P10_PERIOD_NAME, :P10_DB_LINK))`
- **Parameters:** period_name, db_link

Tool get_gl_readiness is available on app-128 page 10 (GL Readiness). Purpose: Returns period status, unposted due headers, error headers, unbalanced batches and interface backlog. Scope: Ledger + period. Parameters: period_name, db_link. Freshness: refresh_timestamp returned by tool. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_gl_unposted_journals — Business contract: get_gl_unposted_journals

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_gl_unposted_journals
- **App-128 source:** `TABLE(xxme_gl_unposted_pkg.get_journals(...))`
- **Parameters:** period_name, db_link

Tool get_gl_unposted_journals is available on app-128 page 11 (Unposted Journals). Purpose: Journal/batch/header detail, balance status and severity. Scope: Ledger + period. Parameters: period_name, db_link. Freshness: refresh_timestamp returned by tool. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_inventory_gl_reconciliation — Business contract: get_inventory_gl_reconciliation

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_inventory_gl_reconciliation
- **Capability gaps:** GAP:CONTROL_ACCOUNT_MAPPING
- **App-128 source:** `xxme_inv_recon_pkg and reconciliation snapshot tables`
- **Parameters:** ledger_id, period_name, run_id, ou_id, org_id, ccid

Tool get_inventory_gl_reconciliation is available on app-128 page 73 (Org & Subinventory Breakdown / GL & SLA Variance Bridge / Account Reconciliation / Org Close & Data Health). Purpose: On-hand + WIP + in-transit valuation to GL/SLA reconciliation. Scope: Inventory organization/subinventory/account + period. Parameters: ledger_id, period_name, run_id, ou_id, org_id, ccid. Freshness: reconciliation run_id and run status. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CONTROL_ACCOUNT_MAPPING. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_inventory_pending_details — Business contract: get_inventory_pending_details

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_inventory_pending_details
- **App-128 source:** `APEX collection populated by xxme_inv_pending_ui_pkg_v2.capture_p62_snapshot`
- **Parameters:** snapshot_id, period_name, org_id, org_name, month_offset, ledger_id

Tool get_inventory_pending_details is available on app-128 page 62 (Required Pending Transaction Details). Purpose: Detail rows for a selected pending-transaction summary. Scope: Selected inventory organization + period. Parameters: snapshot_id, period_name, org_id, org_name, month_offset, ledger_id. Freshness: captured snapshot. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_inventory_pending_transactions — Business contract: get_inventory_pending_transactions

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_inventory_pending_transactions
- **App-128 source:** `xxme_inv_pending_ui_pkg_v2.summary_sql`
- **Parameters:** period_name, db_link, resolution

Tool get_inventory_pending_transactions is available on app-128 page 61 (Pending Transactions by Inventory Organization). Purpose: Per-organization pending transaction assessment. Scope: Inventory organization + period. Parameters: period_name, db_link, resolution. Freshness: analysis/snapshot timestamp. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_period_close_status — Business contract: get_period_close_status

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_period_close_status
- **App-128 source:** `xxme_period_status_pkg.get_period_matrix / get_inv_org_details`
- **Parameters:** month_offset, db_link, ledger_id

Tool get_period_close_status is available on app-128 page 60 (Period Status Matrix / Inventory Organization Details). Purpose: Period and org access status must be checked before Green. Scope: Ledger + period + inventory organization. Parameters: month_offset, db_link, ledger_id. Freshness: period status query time / period dates. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools.

#### APP128:TOOL:get_process_monitor — Business contract: get_process_monitor

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** PARTIAL_VERIFY
- **Mapped tools:** get_process_monitor
- **Capability gaps:** GAP:CLOSE_PROCESS_HEALTH
- **App-128 source:** `xxme_process_monitor_pkg.get_ca_executions / get_revaluations / get_reversals`
- **Parameters:** ledgers, applications, view, period_name, db_link

Tool get_process_monitor is available on app-128 page 70 (Create Accounting Executions / Most Recent Revaluations / Most Recent Reversals). Purpose: Only Create Accounting, revaluation and reversal families are confirmed; a close-family concurrent-request monitor is still needed. Scope: Ledger + process family. Parameters: ledgers, applications, view, period_name, db_link. Freshness: execution timestamps returned by tool. Coverage status: PARTIAL_VERIFY. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:CLOSE_PROCESS_HEALTH. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_sla_accounting_errors — Business contract: get_sla_accounting_errors

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_sla_accounting_errors
- **Capability gaps:** GAP:AP_PERIOD_CLOSE_EXCEPTIONS, GAP:AR_UNACCOUNTED_SWEEP
- **App-128 source:** `xxme_exc_cache_pkg_v2.load_sla_errors`
- **Parameters:** period_name, application_id, ledger_id, org_id, entity_code, exception_type, db_link, force_refresh

Tool get_sla_accounting_errors is available on app-128 page 42 (SLA Accounting Errors). Purpose: Detailed accounting errors. Scope: SLA source transaction/accounting error. Parameters: period_name, application_id, ledger_id, org_id, entity_code, exception_type, db_link, force_refresh. Freshness: cache timestamp. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:AP_PERIOD_CLOSE_EXCEPTIONS, GAP:AR_UNACCOUNTED_SWEEP. If a required gap is unresolved, return Not Assessed rather than inferring facts.

#### APP128:TOOL:get_sla_accounting_exceptions — Business contract: get_sla_accounting_exceptions

- **Source:** APP128_TOOL_CATALOG
- **Mandatory:** No
- **Priority:** 60
- **Categories:** (none)
- **Review status:** SUPPORTED
- **Mapped tools:** get_sla_accounting_exceptions
- **Capability gaps:** GAP:PO_ACCRUAL_RECON
- **App-128 source:** `xxme_exc_cache_pkg_v2.refresh_cm_sla_summary and APEX collection`
- **Parameters:** period_name, db_link, run_period, run_sla

Tool get_sla_accounting_exceptions is available on app-128 page 41 (Subledger Accounting). Purpose: SLA accounting exception summary; not automatically equivalent to every CAC exception report. Scope: Ledger + subledger + period. Parameters: period_name, db_link, run_period, run_sla. Freshness: run period/SLA and cache timestamp. Coverage status: SUPPORTED. Use this tool only for its documented scope and preserve source/cache status. Do not sum detail rows to replace exact-summary tools. Related limitations/gaps: GAP:PO_ACCRUAL_RECON. If a required gap is unresolved, return Not Assessed rather than inferring facts.


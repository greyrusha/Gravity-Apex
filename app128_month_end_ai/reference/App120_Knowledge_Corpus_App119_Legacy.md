# Application 119 — Legacy Knowledge Corpus

This is a separate export of the older `XXME_AI_KNOWLEDGE_CHUNKS` corpus (`MONTH_END_CONTROL_TOWER` / `RAG_V1`). It is **not currently the active app-120 retrieval corpus**. Keep it as a comparison/reference baseline; do not merge it blindly into app 120.

## Export facts

| Property | Value |
|---|---|
| Exported | 2026-12-06T22:02:45.506Z |
| Source database | QTRXAPX, SQLcl connection `26AI` |
| Active chunks | 46 |
| Mandatory chunks | 3 |

## AP

### Chunk 17: Active Payables invoice holds

- **Source key:** `RULE:80`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `6BA1F6F15A13B8618196EC6F1CEC9FAB996DFE9891F0C70BB8C05C41B5CAF149`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:28.298-04:00

Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AP active holds do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.

#### Metadata

```json
{"display_sequence":80}
```

### Chunk 20: Business contract: get ap aging summary

- **Source key:** `TOOL:get-ap-aging-summary`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `DD5BF44A333CAAF9AB87DF6DCC135320BE78012C3882C5F4F01BFAC0B2DAC96A`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:35.097-04:00

Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown.

#### Metadata

```json
{"tool_static_id":"get-ap-aging-summary","execution_point":"ON_DEMAND"}
```

### Chunk 21: Business contract: get ap aging summary v2

- **Source key:** `TOOL:get-ap-aging-summary-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `DD5BF44A333CAAF9AB87DF6DCC135320BE78012C3882C5F4F01BFAC0B2DAC96A`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:38.692-04:00

Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown.

#### Metadata

```json
{"tool_static_id":"get-ap-aging-summary-v2","execution_point":"ON_DEMAND"}
```

### Chunk 22: Business contract: get ap ar readiness

- **Source key:** `TOOL:get-ap-ar-readiness`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `974FF17670D9CBF730859AE7D0FAD0A6F20ED819C47CD389BBDD70D5AD80CE83`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:40.148-04:00

Returns authoritative Payables and Receivables event counts as MODULE TOTAL and LEDGER rows. RED is a confirmed close-blocker count; AMBER is review backlog; ACTIONABLE equals RED plus AMBER. Preserve the returned labels and never report ACTIONABLE as RED. These are event counts, not monetary amounts.

#### Metadata

```json
{"tool_static_id":"get-ap-ar-readiness","execution_point":"ON_DEMAND"}
```

### Chunk 26: Business contract: get ap reconciliation exact summary v1

- **Source key:** `TOOL:get-ap-reconciliation-exact-summary-v1`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `47A6929D85CE79534AD8BD10EE3D0D44F74599DDE1B9E464496BC9F4CB588E0E`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:51.578-04:00

Returns the single exact totals row displayed by the current Page 24 GL/AP reconciliation. For AP reconciliation totals, always use these fields instead of adding detail rows or using AP snapshot totals. Authoritative Page 24 GL/AP reconciliation totals from the current APEX session collection. AP_OPEN_ACCOUNTED_TOTAL, GL_CLOSING_BALANCE_TOTAL, and VARIANCE_TOTAL use the same unrounded stored values as the Page 24 KPI cards. VARIANCE_TOTAL is AP open minus GL closing. Do not recompute these totals from detail rows.

#### Metadata

```json
{"tool_static_id":"get-ap-reconciliation-exact-summary-v1","execution_point":"ON_DEMAND"}
```

### Chunk 27: Business contract: get ap snapshot scope

- **Source key:** `TOOL:get-ap-snapshot-scope`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `EE0EF4CE6A50F67369E4C484904E14E443227DD45D93F0CD41F5E569DA84D487`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:55.895-04:00

Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.

#### Metadata

```json
{"tool_static_id":"get-ap-snapshot-scope","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

### Chunk 28: Business contract: get ap snapshot scope v2

- **Source key:** `TOOL:get-ap-snapshot-scope-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `EE0EF4CE6A50F67369E4C484904E14E443227DD45D93F0CD41F5E569DA84D487`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:02.095-04:00

Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.

#### Metadata

```json
{"tool_static_id":"get-ap-snapshot-scope-v2","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

### Chunk 29: Business contract: get ap supplier detail

- **Source key:** `TOOL:get-ap-supplier-detail`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `1C8F64612F70646CD9529F0AD33594F0E03A8A1CC537DED4E8DC9CD380E58C28`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:05.274-04:00

Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding.

#### Metadata

```json
{"tool_static_id":"get-ap-supplier-detail","execution_point":"ON_DEMAND"}
```

### Chunk 30: Business contract: get ap supplier detail v2

- **Source key:** `TOOL:get-ap-supplier-detail-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `1C8F64612F70646CD9529F0AD33594F0E03A8A1CC537DED4E8DC9CD380E58C28`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:08.497-04:00

Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding.

#### Metadata

```json
{"tool_static_id":"get-ap-supplier-detail-v2","execution_point":"ON_DEMAND"}
```

### Chunk 41: Business contract: get current ap holds

- **Source key:** `TOOL:get-current-ap-holds`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `FDD2EA5AFB58A967E32F76FB45A3AA3A5357FC85517EBE09DDDCF119D4A5E1D0`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:39.599-04:00

Returns a compact current-state AP active-hold exposure summary by ledger, operating unit, currency, and worst invoice severity. Use for active hold counts, unpaid held invoice counts, outstanding value, and aging. This is current state and does not use the Page 50 accounting period.

#### Metadata

```json
{"tool_static_id":"get-current-ap-holds","execution_point":"ON_DEMAND"}
```

## AP_AR

### Chunk 13: Red-status Payables or Receivables accounting events for the selected period

- **Source key:** `RULE:40`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `DD2D4422D41442383782074CFE375C0A36F54E247441220FC61A2FCA2ED39E3D`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:21.442-04:00

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A period-bound RED AP or AR accounting event is a close blocker; preserve module and ledger counts.

#### Metadata

```json
{"display_sequence":40}
```

### Chunk 16: Amber-status Payables or Receivables accounting events for the selected period

- **Source key:** `RULE:70`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `F0B1CD06EC1B7C0CD12D744FD89886F0D3B9696AD8033CDF55F6A395543F04E1`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:26.594-04:00

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: A period-bound AMBER AP or AR event requires review but is not a confirmed accounting failure.

#### Metadata

```json
{"display_sequence":70}
```

### Chunk 5: Payables and Receivables event severity

- **Source key:** `POLICY:AP_AR_SEVERITY`
- **Source type:** CURATED
- **Knowledge type:** CLASSIFICATION
- **Mandatory:** No
- **Priority:** 94
- **Content SHA-256:** `E4557A447615836552432353238B5DEE2C8A0893AD8BF8E6BF353805B952DC86`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:10.022-04:00

For period-bound AP and AR accounting events, RED is the confirmed close-blocker count, AMBER is review backlog, and ACTIONABLE equals RED plus AMBER. Never report ACTIONABLE as RED. Keep Payables and Receivables totals separate and preserve ledger-level counts.

## AR

### Chunk 18: Unapplied or unidentified Receivables receipts

- **Source key:** `RULE:90`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `54E110788B4D587A54A1655F8D723FB307C9BF0EAF48FD8B14DAD35D27F30F77`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:30.215-04:00

Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AR unapplied or unidentified receipts do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.

#### Metadata

```json
{"display_sequence":90}
```

### Chunk 31: Business contract: get ar aging summary v2

- **Source key:** `TOOL:get-ar-aging-summary-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `DA60683873E9DAE3A8604EC4BCB57AB000B8BB94B1D47CA952113EB70D029979`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:11.856-04:00

Returns complete configured aging-bucket totals plus the top 50 customers for the selected AR snapshot. Optionally provide customer name or number to restrict customer rows. Use for AR aging, overdue exposure, customer ranking, and control-account exceptions. AGING_BUCKET rows contain complete accounted open-balance totals by configured TMS bucket. CUSTOMER rows contain the top 50 customers by absolute accounted open balance, or matching customers when a filter is supplied. Every amount is ledger-functional ACCOUNTED_BALANCE_ASOF. Bucket headings are configuration-driven and must not be renamed or assumed.

#### Metadata

```json
{"tool_static_id":"get-ar-aging-summary-v2","execution_point":"ON_DEMAND"}
```

### Chunk 32: Business contract: get ar customer detail v2

- **Source key:** `TOOL:get-ar-customer-detail-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `4D590085E22193D7E7FF52EC0681A4F80B8A422C92A8B5E2F9EFF35F9672F895`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:14.591-04:00

Returns up to 100 AR open-item rows for a customer, configured aging bucket heading, or transaction number in the selected snapshot. At least one identifying filter is required. Use for explicit customer or transaction-detail questions. Transaction-level AR detail. ACCOUNTED_BALANCE_ASOF is remaining ledger-functional balance. ENTERED_BALANCE_ASOF is remaining transaction-currency balance and must be grouped by CURRENCY_CODE before totaling. Use customer and transaction business identifiers; do not expose hidden IDs.

#### Metadata

```json
{"tool_static_id":"get-ar-customer-detail-v2","execution_point":"ON_DEMAND"}
```

### Chunk 37: Business contract: get ar reconciliation bucket rules v3

- **Source key:** `TOOL:get-ar-reconciliation-bucket-rules-v3`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `1B65878034B6BD68E6DDAADF2B4DFBCE03ABDAF8E7CBD41EEED864E4312418D3`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:28.366-04:00

Current GL/AR reconciliation rules. For every GL/AR reconciliation question, use the V3 reconciliation tool and do not use the older V2 live or cache reconciliation tools. GL_PERIOD_NET equals GL_PERIOD_RECEIVABLES_ACTIVITY plus GL_PERIOD_REVALUATION_ACTIVITY plus GL_PERIOD_NON_RECEIVABLES_ACTIVITY. GL_ENDING_BALANCE equals GL_BEGINNING_BALANCE plus GL_PERIOD_NET. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. AR_NOT_TRANSFERRED_AMOUNT is cumulative AR application 222 subledger accounting not transferred to GL through the snapshot as-of date; it is a timing diagnostic and is not subtracted from variance. All amounts are ledger-functional and debit-positive.

#### Metadata

```json
{"tool_static_id":"get-ar-reconciliation-bucket-rules-v3","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

### Chunk 38: Business contract: get ar reconciliation exact summary v1

- **Source key:** `TOOL:get-ar-reconciliation-exact-summary-v1`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `1E0E9D35263B09D18E515D39AC346C946F3B4C317F82A08C22D950FFD2CCD095`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:32.345-04:00

Returns the single exact totals row displayed by the current Page 34 GL/AR reconciliation. For AR reconciliation totals, always use these fields instead of adding detail rows or using the full AR snapshot total. Authoritative Page 34 GL/AR reconciliation totals from the current APEX session collection. AR_OPEN_ACCOUNTED_TOTAL includes only AR-driven receivable account combinations represented on Page 34; it is not the total of every Page 32 snapshot row. GL_ENDING_BALANCE_TOTAL and VARIANCE_TOTAL use the same unrounded stored values as the Page 34 KPI cards. VARIANCE_TOTAL is AR open minus GL ending. Do not recompute these totals from detail rows.

#### Metadata

```json
{"tool_static_id":"get-ar-reconciliation-exact-summary-v1","execution_point":"ON_DEMAND"}
```

### Chunk 39: Business contract: get ar snapshot scope v2

- **Source key:** `TOOL:get-ar-snapshot-scope-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `F364780145EF24DE1273C4B9497D83F3857219AD8EA5F608FD26A4FB96949193`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:37.607-04:00

Selected AR Open Balance snapshot scope and mandatory interpretation rules. This is a local historical TMS snapshot, not a live result. Use only the exact database source, period, as-of date, ledger, company, and configured aging bucket shown. ACCOUNTED_BALANCE_ASOF is ledger-functional and is the correct measure for aggregation and GL reconciliation. ENTERED_BALANCE_ASOF is transaction-currency and may only be totaled within CURRENCY_CODE. Aging headings come from the configured TMS aging bucket and may vary. The finance-approved receivable natural-account list is shared across TMS entities; control-account status is not configured separately by ledger or company. GL/AR reconciliation is AR-driven and includes only account combinations having a non-zero AR open accounted balance. VARIANCE is AR open accounted amount minus GL ending balance; absolute variance below 0.01 is Balanced. A missing GL balance is unknown, not zero. Customer name, customer number, transaction number, dates, full account combination, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.

#### Metadata

```json
{"tool_static_id":"get-ar-snapshot-scope-v2","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

### Chunk 42: Business contract: get current ar unapplied

- **Source key:** `TOOL:get-current-ar-unapplied`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `E2CF60D71546DADEF0476E0E7CFEF362558D30636F363A7162D803EB2E864B9F`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:41.157-04:00

Returns a compact current-state summary of open unapplied and unidentified AR receipts by ledger, operating unit, receipt currency, ledger currency, receipt status, and severity. Use for unapplied cash exposure and aging. This is current state and does not use the Page 50 accounting period.

#### Metadata

```json
{"tool_static_id":"get-current-ar-unapplied","execution_point":"ON_DEMAND"}
```

## COST

### Chunk 6: Cost Management is a separate on-demand analysis

- **Source key:** `POLICY:COST_MANAGEMENT_BOUNDARY`
- **Source type:** CURATED
- **Knowledge type:** SCOPE_POLICY
- **Mandatory:** No
- **Priority:** 94
- **Content SHA-256:** `4C0A45D7ACD1F5D46C5A75B4BFF81B0216F69AB6AEBCA59862803D75C34CB37B`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:11.723-04:00

Cost Management does not share one enterprise accounting period because inventory organizations maintain periods separately. Exclude Cost Management SLA exceptions from broad month-end summaries unless the user explicitly asks about Cost Management. Add a short disclaimer that Cost Management is assessed separately and suggest running AI Analysis from the Cost Management page. Do not imply that Cost Management was checked when it was not.

## CROSS_MODULE

### Chunk 46: Do not invent an overall ledger ranking across modules

- **Source key:** `CORE:NO_CROSS_MODULE_RANKING`
- **Source type:** CURATED
- **Knowledge type:** DECISION_POLICY
- **Mandatory:** Yes
- **Priority:** 98
- **Content SHA-256:** `7363EE3B491EECCFE343340B7EEA8C3E0654950D24E299F96F0FD5119078E710`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:05.193-04:00

There is no approved formula that weights General Ledger, Payables, and Receivables into one overall ledger-readiness score. If different modules point to different ledgers, report the least-ready ledger separately for each module and state that one overall least-ready ledger cannot be determined without user-supplied weighting or decision criteria. Never select an overall ledger by informally favoring one module or adding unlike event counts.

### Chunk 8: Currency and amount aggregation

- **Source key:** `POLICY:CURRENCY_AND_AMOUNTS`
- **Source type:** CURATED
- **Knowledge type:** MEASUREMENT
- **Mandatory:** No
- **Priority:** 90
- **Content SHA-256:** `2E55C2F7C8C4604076D89142EAF438D068A95D8FCF187EB2E6E518857840B071`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:14.442-04:00

Aggregate only ledger-functional accounted amounts across transactions in the same ledger scope. Do not total entered or transaction-currency amounts across currencies. Distinguish original invoice amount from remaining open balance. Preserve debit-positive or credit-positive sign conventions returned by the relevant tool.

### Chunk 3: Executive month-end summary selection

- **Source key:** `POLICY:EXECUTIVE_SUMMARY`
- **Source type:** CURATED
- **Knowledge type:** PRIORITY_POLICY
- **Mandatory:** No
- **Priority:** 95
- **Content SHA-256:** `E975B9C8AE779A67F9912FAAC090EA0DD8CEC4C44C649FC7EDAD932CD3E29848`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:06.836-04:00

For broad close-readiness or executive-summary questions, lead with confirmed period-close blockers. Then identify readiness items requiring review. Do not promote current operational AP holds or AR unapplied receipts into close priorities merely because they are old, large, or numerous. Include those operational topics only when explicitly requested or when returned evidence proves a close impact.

### Chunk 1: Evidence discipline and anti-speculation rule

- **Source key:** `CORE:EVIDENCE_DISCIPLINE`
- **Source type:** CURATED
- **Knowledge type:** RESPONSE_POLICY
- **Mandatory:** Yes
- **Priority:** 100
- **Content SHA-256:** `F07089F3E2102791B3AFAE9D5735251B39EB4F31FB59579A26C08C95F9413CF6`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:01.497-04:00

Use retrieved knowledge only to interpret authoritative application results. Numeric facts, ledger status, counts, dates, balances, and exceptions must come from live tools for the selected scope. Never invent missing facts, infer a problem from age or volume alone, or present an unsupported cause as fact. State when evidence is unavailable. Explicit live-tool classifications take precedence over general guidance.

### Chunk 2: Keep accounting modules and counts separate

- **Source key:** `CORE:MODULE_SEPARATION`
- **Source type:** CURATED
- **Knowledge type:** SCOPE_POLICY
- **Mandatory:** Yes
- **Priority:** 99
- **Content SHA-256:** `2286FA54CC8C2C4CD7E3628C0A55E070DDB9D761928D783833A441FD883DFFA0`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:03.120-04:00

Treat General Ledger, Payables, Receivables, and Cost Management as separate accounting modules. Never combine counts from different modules into one blocker count, one exception count, or one severity total. Preserve module, ledger, period, and scope labels. Compare modules side by side only when the user asks for a comparison.

### Chunk 9: Historical snapshot versus current operational state

- **Source key:** `POLICY:SNAPSHOT_VS_CURRENT`
- **Source type:** CURATED
- **Knowledge type:** SCOPE_POLICY
- **Mandatory:** No
- **Priority:** 90
- **Content SHA-256:** `BDCCE5F87F31646C8AA862E36C1DF73F265FC50EE18DA51D6880B253E49DB4E4`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:15.959-04:00

A selected AP or AR snapshot is historical and bounded by database source, as-of date, ledger, company, and configured aging definition. Current AP holds and current AR unapplied receipts are operational current-state data and are not automatically tied to the selected accounting period. Never blur these scopes.

### Chunk 10: Use plain accounting language

- **Source key:** `POLICY:PLAIN_LANGUAGE`
- **Source type:** CURATED
- **Knowledge type:** TERMINOLOGY
- **Mandatory:** No
- **Priority:** 90
- **Content SHA-256:** `82FE8FAC1A7F5D82F55AEDFB0B53CC5C9BB71CEC1E22A30877421C582D5CEAD1`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:17.614-04:00

Write for accounting end users. Translate internal codes and implementation labels into plain business language. Do not expose database object names, package names, tool names, source keys, technical event codes such as AP_AR_RED_ACCOUNTING_EVENT, API details, or credentials. Preserve the business meaning, module, severity, ledger, and period.

### Chunk 40: Business contract: get close scope

- **Source key:** `TOOL:get-close-scope`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `1135D2D465CF07075528894E77AC7CBAC6FCCE50F62F5E7E1C272056B21B6BA7`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:38.283-04:00

Approved Accounting Period and MTS ledgers, currencies, and calendars included in the Month-End Control Tower.

#### Metadata

```json
{"tool_static_id":"get-close-scope","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

### Chunk 44: Business contract: get month end business rules

- **Source key:** `TOOL:get-month-end-business-rules`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `5681B7D12C2B7DC4D444CFDDA009AAF2A0FDA5C425AAE801B987483E9BC2C479`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:43.841-04:00

Retrieve authoritative close-impact and priority rules before answering month-end close, readiness, or executive-summary questions. Returns authoritative month-end business guidance in plain accounting language. Apply the close classification and priority guidance exactly as returned. Do not expose internal identifiers, database column names, tool names, or implementation terminology.

#### Metadata

```json
{"tool_static_id":"get-month-end-business-rules","execution_point":"ON_DEMAND"}
```

### Chunk 45: Business contract: reconciliation total selection rules v1

- **Source key:** `TOOL:reconciliation-total-selection-rules-v1`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `9D802F221D01CAD83FBF490629997E6827E250F82CB19D9B633AA997724FE723`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:45.943-04:00

Mandatory reconciliation total rule: when the Page 24 AP cache is ready, answer AP reconciliation-total questions with GET_AP_RECONCILIATION_EXACT_SUMMARY_V1. When the Page 34 AR cache is ready, answer AR reconciliation-total questions with GET_AR_RECONCILIATION_EXACT_SUMMARY_V1. Never substitute a snapshot-wide total and never independently sum rounded detail values. Detail tools remain valid for account-level explanations and rankings.

#### Metadata

```json
{"tool_static_id":"reconciliation-total-selection-rules-v1","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

## GL

### Chunk 11: Unbalanced General Ledger batches due for posting

- **Source key:** `RULE:10`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `828412B73453EB7538AB8AF6E342A4047CBDDE15540FA8D1680E755853BD0583`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:18.709-04:00

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: An unbalanced due GL batch is a confirmed close blocker.

#### Metadata

```json
{"display_sequence":10}
```

### Chunk 19: Future-dated unposted General Ledger journal entries

- **Source key:** `RULE:100`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `4CC0C18663CBD366E1FBA28CCE555407A98A37CF882DEDF67A3CEF6C2AF5F571`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:31.543-04:00

Scope: Selected accounting period. Classification: Informational only. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: A future-dated unposted GL header is informational and must not be described as overdue.

#### Metadata

```json
{"display_sequence":100}
```

### Chunk 12: General Ledger journal headers in error status

- **Source key:** `RULE:20`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `5E7EACF299159C61FFAA0C7F756716EB3E417F108FE0CEAD06EFFFB2B9BF8BDE`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:19.911-04:00

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A GL journal header in error status is a confirmed close blocker.

#### Metadata

```json
{"display_sequence":20}
```

### Chunk 14: Due General Ledger journal entries that remain unposted

- **Source key:** `RULE:50`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `265DF96B49E55240014804F8CBBE9A746048566757A60615E55EAA2A01973A8D`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:23.049-04:00

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: An unposted due GL header is readiness backlog requiring review, not by itself a confirmed accounting failure.

#### Metadata

```json
{"display_sequence":50}
```

### Chunk 15: General Ledger interface backlog

- **Source key:** `RULE:60`
- **Source type:** BUSINESS_RULE
- **Knowledge type:** BUSINESS_RULE
- **Mandatory:** No
- **Priority:** 80
- **Content SHA-256:** `CDDAC0FCB65CF75218EAFD3E09E743BCDCECCB303A17A908EEBF16DD3541BBEA`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:24.924-04:00

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: GL interface rows or groups are readiness backlog unless returned data explicitly proves a blocking error.

#### Metadata

```json
{"display_sequence":60}
```

### Chunk 4: General Ledger readiness classification

- **Source key:** `POLICY:GL_CLASSIFICATION`
- **Source type:** CURATED
- **Knowledge type:** CLASSIFICATION
- **Mandatory:** No
- **Priority:** 95
- **Content SHA-256:** `1664C59AAEFCDEBE34A9B098601947490D33028EC37E2565144F429805DD3FF5`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:08.595-04:00

For the current GL readiness contract, error-status journal headers and unbalanced due batches are confirmed GL close blockers. Unverified due batches are a distinct review category and must never be called unbalanced. Due unposted journal headers and interface backlog require review unless explicit evidence proves a blocking error. Future-dated unposted journals are informational and are not overdue. Preserve every returned qualifier exactly.

### Chunk 23: Business contract: get ap gl reconciliation

- **Source key:** `TOOL:get-ap-gl-reconciliation`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `3AA1D7F30DAC444D58C78AFB22B73F9B05EA74CAA4BFA4C81E9DC0524E8330C3`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:42.942-04:00

Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures.

#### Metadata

```json
{"tool_static_id":"get-ap-gl-reconciliation","execution_point":"ON_DEMAND"}
```

### Chunk 24: Business contract: get ap gl reconciliation cache v2

- **Source key:** `TOOL:get-ap-gl-reconciliation-cache-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `A090A1B25BF171FE62B26DEF54CA2D1D276934735DFE0A2873C2FB79B42AF29F`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:46.190-04:00

Returns the exact GL/AP reconciliation rows already generated and displayed on Page 24. When this tool is available, use it instead of get_ap_gl_reconciliation_v2 so the remote GL reconciliation is not run again. Use for reconciliation totals, balances, variances, account ranking, period activity, and YTD activity. Exact Page 24 reconciliation results from the current APEX session, one row per full GL liability account. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. These cached rows match the report the user just viewed.

#### Metadata

```json
{"tool_static_id":"get-ap-gl-reconciliation-cache-v2","execution_point":"ON_DEMAND"}
```

### Chunk 25: Business contract: get ap gl reconciliation v2

- **Source key:** `TOOL:get-ap-gl-reconciliation-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `3AA1D7F30DAC444D58C78AFB22B73F9B05EA74CAA4BFA4C81E9DC0524E8330C3`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:49.011-04:00

Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures.

#### Metadata

```json
{"tool_static_id":"get-ap-gl-reconciliation-v2","execution_point":"ON_DEMAND"}
```

### Chunk 33: Business contract: get ar gl reconciliation cache v2

- **Source key:** `TOOL:get-ar-gl-reconciliation-cache-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `831A46E7F7DE8D686BBC94F8A741E59E9BF80E9EB473246880AFA0C6529ECFAA`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:17.088-04:00

Returns the exact GL/AR reconciliation rows already generated on Page 34. Prefer this tool whenever it is available so the remote GL query is not run again. Use for totals, variance ranking, balance comparison, and full-account analysis. Exact Page 34 session results, one row per AR-driven full receivable account. All balances are ledger-functional. VARIANCE_AMOUNT equals AR open accounted amount minus GL ending balance. Absolute variance below 0.01 is Balanced. Null GL ending balance is unknown, not zero.

#### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-cache-v2","execution_point":"ON_DEMAND"}
```

### Chunk 34: Business contract: get ar gl reconciliation cache v3

- **Source key:** `TOOL:get-ar-gl-reconciliation-cache-v3`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `F18C26A09268BDFE9DD7971E3EA5E4D7CBFAA2FA7579CC3C1930DA1E4C524671`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:19.153-04:00

Current complete Page 34 GL/AR reconciliation cache. Prefer this tool for every reconciliation question after Page 34 has run. Includes AR not transferred and all three period activity buckets. Exact Page 34 V3 session results. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is cumulative and diagnostic only. VARIANCE_AMOUNT is AR open accounted amount minus GL ending balance. Null GL ending balance is unknown, not zero.

#### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-cache-v3","execution_point":"ON_DEMAND"}
```

### Chunk 35: Business contract: get ar gl reconciliation v2

- **Source key:** `TOOL:get-ar-gl-reconciliation-v2`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `C0CAE84118F6A730F2267E3D76B3CAA9B0C0BFE58552A752064B23CC21EB221C`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:21.874-04:00

Runs live GL/AR reconciliation for the selected snapshot. Call only when the user explicitly asks to reconcile AR to GL or analyze variances and no Page 34 cached result is available. The remote GL portion normally takes approximately 20 to 30 seconds. AR-driven reconciliation with one row per full receivable account having a non-zero AR open accounted balance. All balances are ledger-functional. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. Absolute variance below 0.01 is Balanced. Null GL ending balance means no matching GL balance was returned and is not zero.

#### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-v2","execution_point":"ON_DEMAND"}
```

### Chunk 36: Business contract: get ar gl reconciliation v3

- **Source key:** `TOOL:get-ar-gl-reconciliation-v3`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `FF3B6091E9F6F6F2D75F1F6A16E849F01A161471FA6EA1512439316EABB39DBB`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:24.710-04:00

Current complete live GL/AR reconciliation. Use for all GL/AR reconciliation or variance questions when the Page 34 V3 cache is unavailable. Includes AR not transferred and the Receivables, Revaluation, and Non-Receivables period buckets. One AR-driven row per full receivable account with non-zero open AR. All amounts are ledger-functional and debit-positive. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is diagnostic only and is not part of the variance formula. Null GL ending balance means no matching GL balance was returned and is not zero.

#### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-v3","execution_point":"ON_DEMAND"}
```

### Chunk 43: Business contract: get gl readiness

- **Source key:** `TOOL:get-gl-readiness`
- **Source type:** TOOL_CONTRACT
- **Knowledge type:** TOOL_CONTRACT
- **Mandatory:** No
- **Priority:** 60
- **Content SHA-256:** `B1026FA1AF502784CE2D45E8A7819DE7989342363F3BC3AAF35BE2DC7FC0F512`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:52:42.355-04:00

Returns current General Ledger readiness metrics plus an authoritative classification statement. Preserve ERROR STATUS, UNVERIFIED, and UNBALANCED as distinct categories. Only error-status headers and unbalanced due batches are confirmed GL close blockers; never describe unbalanced batches as unverified.

#### Metadata

```json
{"tool_static_id":"get-gl-readiness","execution_point":"ON_DEMAND"}
```

## RECONCILIATION

### Chunk 7: Use page-exact reconciliation totals

- **Source key:** `POLICY:RECONCILIATION_TOTALS`
- **Source type:** CURATED
- **Knowledge type:** MEASUREMENT
- **Mandatory:** No
- **Priority:** 92
- **Content SHA-256:** `48F1C781CAE285C0CC18835718172158184241881AE8120091AE13514F3B236B`
- **Active embedding model:** qwen3-embedding-0.6b
- **Embedded at:** 2026-09-21T21:51:13.171-04:00

When the selected AP or AR reconciliation page cache is available, use its exact summary result for reconciliation totals. Do not substitute a broader snapshot total and do not independently add rounded detail rows. A missing GL balance is unknown, not zero. Preserve the documented variance direction for the selected module.


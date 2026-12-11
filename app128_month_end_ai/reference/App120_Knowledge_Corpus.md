# Application 120 — Knowledge Corpus

**TMS Month End Control Tower — Universal AI Working Copy**

This document is a human-readable export of the **currently effective, published app-120 knowledge corpus**. It is intended as the baseline for review, version control, and migration to the AWS deployment.

## Export facts

| Property | Value |
|---|---|
| Exported | 2026-12-06T22:02:45.506Z |
| Source database | QTRXAPX, SQLcl connection `26AI` |
| APEX workspace | TMSAI |
| Application | 120 |
| Effective published items | 57 |
| Active embedded chunks | 57 |
| Mandatory items | 14 |
| Embedding model at export | qwen3-embedding-0.6b |
| Vector dimensions at export | 1,024 |

> **Migration note:** Embeddings are deliberately excluded. They are model-specific derived artifacts. Re-chunk if the target strategy differs, then generate fresh embeddings with the AWS embedding model before retrieval.

## Source breakdown

| Source | Items |
|---|---:|
| APEX_TOOL_CONTRACT | 26 |
| KM_CURATED | 22 |
| MONTH_END_RULES | 9 |

## Knowledge-type breakdown

| Type | Items |
|---|---:|
| BUSINESS_RULE | 9 |
| CLASSIFICATION | 4 |
| DECISION_POLICY | 2 |
| MEASUREMENT | 4 |
| PRIORITY_POLICY | 1 |
| RESPONSE_POLICY | 3 |
| SCOPE_POLICY | 6 |
| TERMINOLOGY | 2 |
| TOOL_CONTRACT | 26 |

## Contents

- **AP** (10)
  - [Active Payables invoice holds](#item-17-active-payables-invoice-holds)
  - [Business contract: get ap aging summary](#item-20-business-contract-get-ap-aging-summary)
  - [Business contract: get ap aging summary v2](#item-21-business-contract-get-ap-aging-summary-v2)
  - [Business contract: get ap ar readiness](#item-22-business-contract-get-ap-ar-readiness)
  - [Business contract: get ap reconciliation exact summary v1](#item-26-business-contract-get-ap-reconciliation-exact-summary-v1)
  - [Business contract: get ap snapshot scope](#item-27-business-contract-get-ap-snapshot-scope)
  - [Business contract: get ap snapshot scope v2](#item-28-business-contract-get-ap-snapshot-scope-v2)
  - [Business contract: get ap supplier detail](#item-29-business-contract-get-ap-supplier-detail)
  - [Business contract: get ap supplier detail v2](#item-30-business-contract-get-ap-supplier-detail-v2)
  - [Business contract: get current ap holds](#item-41-business-contract-get-current-ap-holds)
- **AP_AR** (3)
  - [Amber-status Payables or Receivables accounting events for the selected period](#item-16-amber-status-payables-or-receivables-accounting-events-for-the-selected-period)
  - [Red-status Payables or Receivables accounting events for the selected period](#item-13-red-status-payables-or-receivables-accounting-events-for-the-selected-period)
  - [Payables and Receivables event severity](#item-5-payables-and-receivables-event-severity)
- **AR** (7)
  - [Unapplied or unidentified Receivables receipts](#item-18-unapplied-or-unidentified-receivables-receipts)
  - [Business contract: get ar aging summary v2](#item-31-business-contract-get-ar-aging-summary-v2)
  - [Business contract: get ar customer detail v2](#item-32-business-contract-get-ar-customer-detail-v2)
  - [Business contract: get ar reconciliation bucket rules v3](#item-37-business-contract-get-ar-reconciliation-bucket-rules-v3)
  - [Business contract: get ar reconciliation exact summary v1](#item-38-business-contract-get-ar-reconciliation-exact-summary-v1)
  - [Business contract: get ar snapshot scope v2](#item-39-business-contract-get-ar-snapshot-scope-v2)
  - [Business contract: get current ar unapplied](#item-42-business-contract-get-current-ar-unapplied)
- **COST** (1)
  - [Cost Management is a separate on-demand analysis](#item-6-cost-management-is-a-separate-on-demand-analysis)
- **CROSS_MODULE** (10)
  - [Do not invent an overall ledger ranking across modules](#item-46-do-not-invent-an-overall-ledger-ranking-across-modules)
  - [Currency and amount aggregation](#item-8-currency-and-amount-aggregation)
  - [Executive month-end summary selection](#item-3-executive-month-end-summary-selection)
  - [Evidence discipline and anti-speculation rule](#item-1-evidence-discipline-and-anti-speculation-rule)
  - [Keep accounting modules and counts separate](#item-2-keep-accounting-modules-and-counts-separate)
  - [Historical snapshot versus current operational state](#item-9-historical-snapshot-versus-current-operational-state)
  - [Use plain accounting language](#item-10-use-plain-accounting-language)
  - [Business contract: get close scope](#item-40-business-contract-get-close-scope)
  - [Business contract: get month end business rules](#item-44-business-contract-get-month-end-business-rules)
  - [Business contract: reconciliation total selection rules v1](#item-45-business-contract-reconciliation-total-selection-rules-v1)
- **GL** (14)
  - [General Ledger journal headers in error status](#item-12-general-ledger-journal-headers-in-error-status)
  - [Future-dated unposted General Ledger journal entries](#item-19-future-dated-unposted-general-ledger-journal-entries)
  - [General Ledger interface backlog](#item-15-general-ledger-interface-backlog)
  - [Unbalanced General Ledger batches due for posting](#item-11-unbalanced-general-ledger-batches-due-for-posting)
  - [Due General Ledger journal entries that remain unposted](#item-14-due-general-ledger-journal-entries-that-remain-unposted)
  - [General Ledger readiness classification](#item-4-general-ledger-readiness-classification)
  - [Business contract: get ap gl reconciliation](#item-23-business-contract-get-ap-gl-reconciliation)
  - [Business contract: get ap gl reconciliation cache v2](#item-24-business-contract-get-ap-gl-reconciliation-cache-v2)
  - [Business contract: get ap gl reconciliation v2](#item-25-business-contract-get-ap-gl-reconciliation-v2)
  - [Business contract: get ar gl reconciliation cache v2](#item-33-business-contract-get-ar-gl-reconciliation-cache-v2)
  - [Business contract: get ar gl reconciliation cache v3](#item-34-business-contract-get-ar-gl-reconciliation-cache-v3)
  - [Business contract: get ar gl reconciliation v2](#item-35-business-contract-get-ar-gl-reconciliation-v2)
  - [Business contract: get ar gl reconciliation v3](#item-36-business-contract-get-ar-gl-reconciliation-v3)
  - [Business contract: get gl readiness](#item-43-business-contract-get-gl-readiness)
- **MONTH_END** (11)
  - [AP and AR unresolved accounting events](#item-224-ap-and-ar-unresolved-accounting-events)
  - [General Ledger readiness interpretation](#item-225-general-ledger-readiness-interpretation)
  - [Universal factual-tool routing](#item-223-universal-factual-tool-routing)
  - [Authoritative reconciliation totals and formulas](#item-228-authoritative-reconciliation-totals-and-formulas)
  - [Currency-safe amount interpretation](#item-229-currency-safe-amount-interpretation)
  - [Universal factual evidence discipline](#item-221-universal-factual-evidence-discipline)
  - [Factual executive close presentation](#item-231-factual-executive-close-presentation)
  - [Cost Management close boundary](#item-226-cost-management-close-boundary)
  - [Reference-only AP holds and AR unapplied receipts](#item-227-reference-only-ap-holds-and-ar-unapplied-receipts)
  - [Historical snapshot and missing-source interpretation](#item-230-historical-snapshot-and-missing-source-interpretation)
  - [Plain accounting language](#item-232-plain-accounting-language)
- **RECONCILIATION** (1)
  - [Use page-exact reconciliation totals](#item-7-use-page-exact-reconciliation-totals)

## AP

### BUSINESS_RULE

#### Item 17: Active Payables invoice holds

- **Source key:** `RULE_CODE:AP_ACTIVE_HOLD`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 17, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.492+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `302938B2148257827094806A791DBB7274473A378BC8AC0AD9606D7769E92C0A`
- **Source locator:** `AP_ACTIVE_HOLD`

##### Knowledge

Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AP active holds do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.

##### Metadata

```json
{"rule_code":"AP_ACTIVE_HOLD","question_scope":"CURRENT_STATE","condition_type":"AP_HOLD","close_impact":"OPERATIONAL_ONLY","priority_eligible":"N","display_sequence":80,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 17; SHA-256 `302938B2148257827094806A791DBB7274473A378BC8AC0AD9606D7769E92C0A`

```text
Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AP active holds do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.
```

### TOOL_CONTRACT

#### Item 20: Business contract: get ap aging summary

- **Source key:** `TOOL:get-ap-aging-summary`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 20, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.494+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `BD871E84880012B49B8A611794A9FFFFA2DDFD8D0952D578FF38CB2946B50371`
- **Source locator:** `get-ap-aging-summary`

##### Knowledge

Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown.

##### Metadata

```json
{"tool_static_id":"get-ap-aging-summary","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 20; SHA-256 `BD871E84880012B49B8A611794A9FFFFA2DDFD8D0952D578FF38CB2946B50371`

```text
Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown.
```

#### Item 21: Business contract: get ap aging summary v2

- **Source key:** `TOOL:get-ap-aging-summary-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 21, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.494+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `30619C2C01F45746064A6094E19F632EC7D16AEFB36CF3C1AF38428281EED955`
- **Source locator:** `get-ap-aging-summary-v2`

##### Knowledge

Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown.

##### Metadata

```json
{"tool_static_id":"get-ap-aging-summary-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 21; SHA-256 `30619C2C01F45746064A6094E19F632EC7D16AEFB36CF3C1AF38428281EED955`

```text
Returns package-defined AP aging totals plus the largest suppliers for the selected Page 22 snapshot. Optionally provide P_SUPPLIER_NAME to restrict the supplier rows. Use for AP aging, overdue exposure, supplier ranking, and bucket comparisons. The existing package defines the bucket measures from original accounted invoice amounts in ledger functional currency, not remaining open balances. Two record types for the selected local AP snapshot: AGING_BUCKET rows are complete totals by package bucket; SUPPLIER rows are the top 50 suppliers by absolute original accounted invoice amount, or matching suppliers when P_SUPPLIER_NAME is supplied. The package uses ACCT_INVOICE_AMOUNT in ledger functional currency for these measures; they are not remaining open balances. Buckets are Current, 1 Year, 2 Years, 3+ Years, and Unknown.
```

#### Item 22: Business contract: get ap ar readiness

- **Source key:** `TOOL:get-ap-ar-readiness`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 22, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.495+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `2DA8E380D863E1E38C56EA5B3F1AD45E2616A2EFE52178F9763E19EEB03C25DF`
- **Source locator:** `get-ap-ar-readiness`

##### Knowledge

Returns authoritative Payables and Receivables event counts as MODULE TOTAL and LEDGER rows. RED is a confirmed close-blocker count; AMBER is review backlog; ACTIONABLE equals RED plus AMBER. Preserve the returned labels and never report ACTIONABLE as RED. These are event counts, not monetary amounts.

##### Metadata

```json
{"tool_static_id":"get-ap-ar-readiness","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 22; SHA-256 `2DA8E380D863E1E38C56EA5B3F1AD45E2616A2EFE52178F9763E19EEB03C25DF`

```text
Returns authoritative Payables and Receivables event counts as MODULE TOTAL and LEDGER rows. RED is a confirmed close-blocker count; AMBER is review backlog; ACTIONABLE equals RED plus AMBER. Preserve the returned labels and never report ACTIONABLE as RED. These are event counts, not monetary amounts.
```

#### Item 26: Business contract: get ap reconciliation exact summary v1

- **Source key:** `TOOL:get-ap-reconciliation-exact-summary-v1`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 26, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.497+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `A0FFF6EB69801BA6D76C6CE1929B617E8C1799B083D6A6FEC22C3D7ACCA32B4E`
- **Source locator:** `get-ap-reconciliation-exact-summary-v1`

##### Knowledge

Returns the single exact totals row displayed by the current Page 24 GL/AP reconciliation. For AP reconciliation totals, always use these fields instead of adding detail rows or using AP snapshot totals. Authoritative Page 24 GL/AP reconciliation totals from the current APEX session collection. AP_OPEN_ACCOUNTED_TOTAL, GL_CLOSING_BALANCE_TOTAL, and VARIANCE_TOTAL use the same unrounded stored values as the Page 24 KPI cards. VARIANCE_TOTAL is AP open minus GL closing. Do not recompute these totals from detail rows.

##### Metadata

```json
{"tool_static_id":"get-ap-reconciliation-exact-summary-v1","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 26; SHA-256 `A0FFF6EB69801BA6D76C6CE1929B617E8C1799B083D6A6FEC22C3D7ACCA32B4E`

```text
Returns the single exact totals row displayed by the current Page 24 GL/AP reconciliation. For AP reconciliation totals, always use these fields instead of adding detail rows or using AP snapshot totals. Authoritative Page 24 GL/AP reconciliation totals from the current APEX session collection. AP_OPEN_ACCOUNTED_TOTAL, GL_CLOSING_BALANCE_TOTAL, and VARIANCE_TOTAL use the same unrounded stored values as the Page 24 KPI cards. VARIANCE_TOTAL is AP open minus GL closing. Do not recompute these totals from detail rows.
```

#### Item 27: Business contract: get ap snapshot scope

- **Source key:** `TOOL:get-ap-snapshot-scope`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 27, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.498+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `EFE4D25020D0322CE34E58C62D0C3E7C07F1DE887BFDA64077974A74B9E9EA3A`
- **Source locator:** `get-ap-snapshot-scope`

##### Knowledge

Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.

##### Metadata

```json
{"tool_static_id":"get-ap-snapshot-scope","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

##### Stored chunk representation

**Chunk 1** — ID 27; SHA-256 `EFE4D25020D0322CE34E58C62D0C3E7C07F1DE887BFDA64077974A74B9E9EA3A`

```text
Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.
```

#### Item 28: Business contract: get ap snapshot scope v2

- **Source key:** `TOOL:get-ap-snapshot-scope-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 28, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.499+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `F13019870E41A418D9D489D4699218D50F0099FE50072915674F5F8D60AD5011`
- **Source locator:** `get-ap-snapshot-scope-v2`

##### Knowledge

Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.

##### Metadata

```json
{"tool_static_id":"get-ap-snapshot-scope-v2","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

##### Stored chunk representation

**Chunk 1** — ID 28; SHA-256 `F13019870E41A418D9D489D4699218D50F0099FE50072915674F5F8D60AD5011`

```text
Selected AP Trial Balance snapshot scope and mandatory interpretation rules. This is a local historical snapshot, not a live EBS result. Use only the exact database source, as-of date, ledger, and company shown. Accounted/open/reconciliation amounts are ledger-functional and credit-positive. Never total entered amounts across currencies. Snapshot invoice detail can repeat open values at GL liability CCID plus XLA entity plus transaction currency grain. Aging buckets come from XX_AP_TRIAL_BALANCE_PKG. Reconciliation variance is AP open minus GL closing; absolute variance below 0.01 is balanced. A missing GL balance is unknown, not zero. Supplier name, supplier number, site code, invoice number, dates, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.
```

#### Item 29: Business contract: get ap supplier detail

- **Source key:** `TOOL:get-ap-supplier-detail`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 29, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.499+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `3C676F60B794F26149E4CA84AA56E58A86CA52BF756FBAD461AA84AD39EC1AD6`
- **Source locator:** `get-ap-supplier-detail`

##### Knowledge

Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding.

##### Metadata

```json
{"tool_static_id":"get-ap-supplier-detail","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 29; SHA-256 `3C676F60B794F26149E4CA84AA56E58A86CA52BF756FBAD461AA84AD39EC1AD6`

```text
Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding.
```

#### Item 30: Business contract: get ap supplier detail v2

- **Source key:** `TOOL:get-ap-supplier-detail-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 30, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.500+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `B1A881A33AD1438F63DC59EC139FF69F558F1B4D09A3A6215A944FC1C4278D07`
- **Source locator:** `get-ap-supplier-detail-v2`

##### Knowledge

Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding.

##### Metadata

```json
{"tool_static_id":"get-ap-supplier-detail-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 30; SHA-256 `B1A881A33AD1438F63DC59EC139FF69F558F1B4D09A3A6215A944FC1C4278D07`

```text
Returns up to 100 invoice-level aging rows for a named supplier in the selected Page 22 snapshot. Provide P_SUPPLIER_NAME or P_SUPPLIER_NUMBER. Optionally provide P_AGING_BUCKET using Current, 1 Year, 2 Years, 3+ Years, or Unknown. Call only for explicit supplier or invoice-detail questions. Invoice-level aging detail for the requested supplier within the selected local AP snapshot. OPEN_ACCOUNTED_AMOUNT is remaining ledger-functional balance. INVOICE_AMOUNT is original entered-currency value and ACCT_INVOICE_AMOUNT is original ledger-functional value. Never describe original amounts as outstanding.
```

#### Item 41: Business contract: get current ap holds

- **Source key:** `TOOL:get-current-ap-holds`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 41, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.505+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `2A9716E062860C2952BDF86ABCCB41584528CFCCAD1F76242EBDEC1556B03338`
- **Source locator:** `get-current-ap-holds`

##### Knowledge

Returns a compact current-state AP active-hold exposure summary by ledger, operating unit, currency, and worst invoice severity. Use for active hold counts, unpaid held invoice counts, outstanding value, and aging. This is current state and does not use the Page 50 accounting period.

##### Metadata

```json
{"tool_static_id":"get-current-ap-holds","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 41; SHA-256 `2A9716E062860C2952BDF86ABCCB41584528CFCCAD1F76242EBDEC1556B03338`

```text
Returns a compact current-state AP active-hold exposure summary by ledger, operating unit, currency, and worst invoice severity. Use for active hold counts, unpaid held invoice counts, outstanding value, and aging. This is current state and does not use the Page 50 accounting period.
```

## AP_AR

### BUSINESS_RULE

#### Item 16: Amber-status Payables or Receivables accounting events for the selected period

- **Source key:** `RULE_CODE:AP_AR_AMBER_ACCOUNTING_EVENT`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 16, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.491+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `58C87B28BE4CF90A28F526A951695C49F488AEBDAA7522C838F896BFC1335CE2`
- **Source locator:** `AP_AR_AMBER_ACCOUNTING_EVENT`

##### Knowledge

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: A period-bound AMBER AP or AR event requires review but is not a confirmed accounting failure.

##### Metadata

```json
{"rule_code":"AP_AR_AMBER_ACCOUNTING_EVENT","question_scope":"PERIOD_CLOSE","condition_type":"SUBLEDGER_ACCOUNTING_EVENT","close_impact":"READINESS_BACKLOG","priority_eligible":"Y","display_sequence":70,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 16; SHA-256 `58C87B28BE4CF90A28F526A951695C49F488AEBDAA7522C838F896BFC1335CE2`

```text
Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: A period-bound AMBER AP or AR event requires review but is not a confirmed accounting failure.
```

#### Item 13: Red-status Payables or Receivables accounting events for the selected period

- **Source key:** `RULE_CODE:AP_AR_RED_ACCOUNTING_EVENT`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 13, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.490+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `050F8E8732B50427808C2F5099970D36733C4CDB1BA8B00B93FDD77B0BDC0756`
- **Source locator:** `AP_AR_RED_ACCOUNTING_EVENT`

##### Knowledge

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A period-bound RED AP or AR accounting event is a close blocker; preserve module and ledger counts.

##### Metadata

```json
{"rule_code":"AP_AR_RED_ACCOUNTING_EVENT","question_scope":"PERIOD_CLOSE","condition_type":"SUBLEDGER_ACCOUNTING_EVENT","close_impact":"BLOCKER","priority_eligible":"Y","display_sequence":40,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 13; SHA-256 `050F8E8732B50427808C2F5099970D36733C4CDB1BA8B00B93FDD77B0BDC0756`

```text
Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A period-bound RED AP or AR accounting event is a close blocker; preserve module and ledger counts.
```

### CLASSIFICATION

#### Item 5: Payables and Receivables event severity

- **Source key:** `POLICY:AP_AR_SEVERITY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 5, version 1
- **Mandatory:** No
- **Priority:** 94
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.480+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `3C364FA098C5940F7E24FD8ABD44EE2CBB0E5B05301D192CCD0AEEAE8BC20F38`

##### Knowledge

For period-bound AP and AR accounting events, RED is the confirmed close-blocker count, AMBER is review backlog, and ACTIONABLE equals RED plus AMBER. Never report ACTIONABLE as RED. Keep Payables and Receivables totals separate and preserve ledger-level counts.

##### Stored chunk representation

**Chunk 1** — ID 5; SHA-256 `3C364FA098C5940F7E24FD8ABD44EE2CBB0E5B05301D192CCD0AEEAE8BC20F38`

```text
For period-bound AP and AR accounting events, RED is the confirmed close-blocker count, AMBER is review backlog, and ACTIONABLE equals RED plus AMBER. Never report ACTIONABLE as RED. Keep Payables and Receivables totals separate and preserve ledger-level counts.
```

## AR

### BUSINESS_RULE

#### Item 18: Unapplied or unidentified Receivables receipts

- **Source key:** `RULE_CODE:AR_UNAPPLIED_RECEIPT`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 18, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.493+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `DC845C5C9EB953454E1C4B52229CF78AAD96B6D84F144C07DBE494B278703E18`
- **Source locator:** `AR_UNAPPLIED_RECEIPT`

##### Knowledge

Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AR unapplied or unidentified receipts do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.

##### Metadata

```json
{"rule_code":"AR_UNAPPLIED_RECEIPT","question_scope":"CURRENT_STATE","condition_type":"AR_UNAPPLIED_RECEIPT","close_impact":"OPERATIONAL_ONLY","priority_eligible":"N","display_sequence":90,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 18; SHA-256 `DC845C5C9EB953454E1C4B52229CF78AAD96B6D84F144C07DBE494B278703E18`

```text
Scope: Current operational state. Classification: Operational item; not a close blocker by itself. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: AR unapplied or unidentified receipts do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven.
```

### TOOL_CONTRACT

#### Item 31: Business contract: get ar aging summary v2

- **Source key:** `TOOL:get-ar-aging-summary-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 31, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.500+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `BBCB2290F8210696A706E760D2BF58275A0121C618EB44453CA0E9E7F9C0115F`
- **Source locator:** `get-ar-aging-summary-v2`

##### Knowledge

Returns complete configured aging-bucket totals plus the top 50 customers for the selected AR snapshot. Optionally provide customer name or number to restrict customer rows. Use for AR aging, overdue exposure, customer ranking, and control-account exceptions. AGING_BUCKET rows contain complete accounted open-balance totals by configured TMS bucket. CUSTOMER rows contain the top 50 customers by absolute accounted open balance, or matching customers when a filter is supplied. Every amount is ledger-functional ACCOUNTED_BALANCE_ASOF. Bucket headings are configuration-driven and must not be renamed or assumed.

##### Metadata

```json
{"tool_static_id":"get-ar-aging-summary-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 31; SHA-256 `BBCB2290F8210696A706E760D2BF58275A0121C618EB44453CA0E9E7F9C0115F`

```text
Returns complete configured aging-bucket totals plus the top 50 customers for the selected AR snapshot. Optionally provide customer name or number to restrict customer rows. Use for AR aging, overdue exposure, customer ranking, and control-account exceptions. AGING_BUCKET rows contain complete accounted open-balance totals by configured TMS bucket. CUSTOMER rows contain the top 50 customers by absolute accounted open balance, or matching customers when a filter is supplied. Every amount is ledger-functional ACCOUNTED_BALANCE_ASOF. Bucket headings are configuration-driven and must not be renamed or assumed.
```

#### Item 32: Business contract: get ar customer detail v2

- **Source key:** `TOOL:get-ar-customer-detail-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 32, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.501+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `5929A9345250B7449DA28C6A31802C83249F00CA904412143EEEFD4E658388B3`
- **Source locator:** `get-ar-customer-detail-v2`

##### Knowledge

Returns up to 100 AR open-item rows for a customer, configured aging bucket heading, or transaction number in the selected snapshot. At least one identifying filter is required. Use for explicit customer or transaction-detail questions. Transaction-level AR detail. ACCOUNTED_BALANCE_ASOF is remaining ledger-functional balance. ENTERED_BALANCE_ASOF is remaining transaction-currency balance and must be grouped by CURRENCY_CODE before totaling. Use customer and transaction business identifiers; do not expose hidden IDs.

##### Metadata

```json
{"tool_static_id":"get-ar-customer-detail-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 32; SHA-256 `5929A9345250B7449DA28C6A31802C83249F00CA904412143EEEFD4E658388B3`

```text
Returns up to 100 AR open-item rows for a customer, configured aging bucket heading, or transaction number in the selected snapshot. At least one identifying filter is required. Use for explicit customer or transaction-detail questions. Transaction-level AR detail. ACCOUNTED_BALANCE_ASOF is remaining ledger-functional balance. ENTERED_BALANCE_ASOF is remaining transaction-currency balance and must be grouped by CURRENCY_CODE before totaling. Use customer and transaction business identifiers; do not expose hidden IDs.
```

#### Item 37: Business contract: get ar reconciliation bucket rules v3

- **Source key:** `TOOL:get-ar-reconciliation-bucket-rules-v3`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 37, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.504+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `F69F13080874155726566F19079D12D2DECCB1534F0DDD8AE4C7EF7E81906CEF`
- **Source locator:** `get-ar-reconciliation-bucket-rules-v3`

##### Knowledge

Current GL/AR reconciliation rules. For every GL/AR reconciliation question, use the V3 reconciliation tool and do not use the older V2 live or cache reconciliation tools. GL_PERIOD_NET equals GL_PERIOD_RECEIVABLES_ACTIVITY plus GL_PERIOD_REVALUATION_ACTIVITY plus GL_PERIOD_NON_RECEIVABLES_ACTIVITY. GL_ENDING_BALANCE equals GL_BEGINNING_BALANCE plus GL_PERIOD_NET. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. AR_NOT_TRANSFERRED_AMOUNT is cumulative AR application 222 subledger accounting not transferred to GL through the snapshot as-of date; it is a timing diagnostic and is not subtracted from variance. All amounts are ledger-functional and debit-positive.

##### Metadata

```json
{"tool_static_id":"get-ar-reconciliation-bucket-rules-v3","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

##### Stored chunk representation

**Chunk 1** — ID 37; SHA-256 `F69F13080874155726566F19079D12D2DECCB1534F0DDD8AE4C7EF7E81906CEF`

```text
Current GL/AR reconciliation rules. For every GL/AR reconciliation question, use the V3 reconciliation tool and do not use the older V2 live or cache reconciliation tools. GL_PERIOD_NET equals GL_PERIOD_RECEIVABLES_ACTIVITY plus GL_PERIOD_REVALUATION_ACTIVITY plus GL_PERIOD_NON_RECEIVABLES_ACTIVITY. GL_ENDING_BALANCE equals GL_BEGINNING_BALANCE plus GL_PERIOD_NET. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. AR_NOT_TRANSFERRED_AMOUNT is cumulative AR application 222 subledger accounting not transferred to GL through the snapshot as-of date; it is a timing diagnostic and is not subtracted from variance. All amounts are ledger-functional and debit-positive.
```

#### Item 38: Business contract: get ar reconciliation exact summary v1

- **Source key:** `TOOL:get-ar-reconciliation-exact-summary-v1`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 38, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.504+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `17CE65B6CAE7FE137B38C569DC03D86E040DA003630CE8BDDC1B114665102A8D`
- **Source locator:** `get-ar-reconciliation-exact-summary-v1`

##### Knowledge

Returns the single exact totals row displayed by the current Page 34 GL/AR reconciliation. For AR reconciliation totals, always use these fields instead of adding detail rows or using the full AR snapshot total. Authoritative Page 34 GL/AR reconciliation totals from the current APEX session collection. AR_OPEN_ACCOUNTED_TOTAL includes only AR-driven receivable account combinations represented on Page 34; it is not the total of every Page 32 snapshot row. GL_ENDING_BALANCE_TOTAL and VARIANCE_TOTAL use the same unrounded stored values as the Page 34 KPI cards. VARIANCE_TOTAL is AR open minus GL ending. Do not recompute these totals from detail rows.

##### Metadata

```json
{"tool_static_id":"get-ar-reconciliation-exact-summary-v1","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 38; SHA-256 `17CE65B6CAE7FE137B38C569DC03D86E040DA003630CE8BDDC1B114665102A8D`

```text
Returns the single exact totals row displayed by the current Page 34 GL/AR reconciliation. For AR reconciliation totals, always use these fields instead of adding detail rows or using the full AR snapshot total. Authoritative Page 34 GL/AR reconciliation totals from the current APEX session collection. AR_OPEN_ACCOUNTED_TOTAL includes only AR-driven receivable account combinations represented on Page 34; it is not the total of every Page 32 snapshot row. GL_ENDING_BALANCE_TOTAL and VARIANCE_TOTAL use the same unrounded stored values as the Page 34 KPI cards. VARIANCE_TOTAL is AR open minus GL ending. Do not recompute these totals from detail rows.
```

#### Item 39: Business contract: get ar snapshot scope v2

- **Source key:** `TOOL:get-ar-snapshot-scope-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 39, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.504+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `ADDB03B54FE3D22B3C6ACFDEB99D19C38A8756874A17595285CE26CC9E1BD090`
- **Source locator:** `get-ar-snapshot-scope-v2`

##### Knowledge

Selected AR Open Balance snapshot scope and mandatory interpretation rules. This is a local historical TMS snapshot, not a live result. Use only the exact database source, period, as-of date, ledger, company, and configured aging bucket shown. ACCOUNTED_BALANCE_ASOF is ledger-functional and is the correct measure for aggregation and GL reconciliation. ENTERED_BALANCE_ASOF is transaction-currency and may only be totaled within CURRENCY_CODE. Aging headings come from the configured TMS aging bucket and may vary. The finance-approved receivable natural-account list is shared across TMS entities; control-account status is not configured separately by ledger or company. GL/AR reconciliation is AR-driven and includes only account combinations having a non-zero AR open accounted balance. VARIANCE is AR open accounted amount minus GL ending balance; absolute variance below 0.01 is Balanced. A missing GL balance is unknown, not zero. Customer name, customer number, transaction number, dates, full account combination, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.

##### Metadata

```json
{"tool_static_id":"get-ar-snapshot-scope-v2","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

##### Stored chunk representation

**Chunk 1** — ID 39; SHA-256 `ADDB03B54FE3D22B3C6ACFDEB99D19C38A8756874A17595285CE26CC9E1BD090`

```text
Selected AR Open Balance snapshot scope and mandatory interpretation rules. This is a local historical TMS snapshot, not a live result. Use only the exact database source, period, as-of date, ledger, company, and configured aging bucket shown. ACCOUNTED_BALANCE_ASOF is ledger-functional and is the correct measure for aggregation and GL reconciliation. ENTERED_BALANCE_ASOF is transaction-currency and may only be totaled within CURRENCY_CODE. Aging headings come from the configured TMS aging bucket and may vary. The finance-approved receivable natural-account list is shared across TMS entities; control-account status is not configured separately by ledger or company. GL/AR reconciliation is AR-driven and includes only account combinations having a non-zero AR open accounted balance. VARIANCE is AR open accounted amount minus GL ending balance; absolute variance below 0.01 is Balanced. A missing GL balance is unknown, not zero. Customer name, customer number, transaction number, dates, full account combination, and report amounts returned by these bounded tools are authorized operational report columns. Never expose bank, tax, address, contact, password, API-key, or credential data.
```

#### Item 42: Business contract: get current ar unapplied

- **Source key:** `TOOL:get-current-ar-unapplied`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 42, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.506+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `0DD819DFE1BDAE39B1AA5019BCBA8D7F5AD6162ED52CD83958B06078CA47E675`
- **Source locator:** `get-current-ar-unapplied`

##### Knowledge

Returns a compact current-state summary of open unapplied and unidentified AR receipts by ledger, operating unit, receipt currency, ledger currency, receipt status, and severity. Use for unapplied cash exposure and aging. This is current state and does not use the Page 50 accounting period.

##### Metadata

```json
{"tool_static_id":"get-current-ar-unapplied","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 42; SHA-256 `0DD819DFE1BDAE39B1AA5019BCBA8D7F5AD6162ED52CD83958B06078CA47E675`

```text
Returns a compact current-state summary of open unapplied and unidentified AR receipts by ledger, operating unit, receipt currency, ledger currency, receipt status, and severity. Use for unapplied cash exposure and aging. This is current state and does not use the Page 50 accounting period.
```

## COST

### SCOPE_POLICY

#### Item 6: Cost Management is a separate on-demand analysis

- **Source key:** `POLICY:COST_MANAGEMENT_BOUNDARY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 6, version 1
- **Mandatory:** No
- **Priority:** 94
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.480+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `AB565C7F151DCAF29E1B76EA99D8AE7B635E8AF5B157657F63BE4E7B777CE0EB`

##### Knowledge

Cost Management does not share one enterprise accounting period because inventory organizations maintain periods separately. Exclude Cost Management SLA exceptions from broad month-end summaries unless the user explicitly asks about Cost Management. Add a short disclaimer that Cost Management is assessed separately and suggest running AI Analysis from the Cost Management page. Do not imply that Cost Management was checked when it was not.

##### Stored chunk representation

**Chunk 1** — ID 6; SHA-256 `AB565C7F151DCAF29E1B76EA99D8AE7B635E8AF5B157657F63BE4E7B777CE0EB`

```text
Cost Management does not share one enterprise accounting period because inventory organizations maintain periods separately. Exclude Cost Management SLA exceptions from broad month-end summaries unless the user explicitly asks about Cost Management. Add a short disclaimer that Cost Management is assessed separately and suggest running AI Analysis from the Cost Management page. Do not imply that Cost Management was checked when it was not.
```

## CROSS_MODULE

### DECISION_POLICY

#### Item 46: Do not invent an overall ledger ranking across modules

- **Source key:** `CORE:NO_CROSS_MODULE_RANKING`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 46, version 1
- **Mandatory:** Yes
- **Priority:** 98
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.509+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `AA39247EA1A1695661B8FDA670901EDF3421C84C03346543A130C8E52EEAF4B3`

##### Knowledge

There is no approved formula that weights General Ledger, Payables, and Receivables into one overall ledger-readiness score. If different modules point to different ledgers, report the least-ready ledger separately for each module and state that one overall least-ready ledger cannot be determined without user-supplied weighting or decision criteria. Never select an overall ledger by informally favoring one module or adding unlike event counts.

##### Stored chunk representation

**Chunk 1** — ID 46; SHA-256 `AA39247EA1A1695661B8FDA670901EDF3421C84C03346543A130C8E52EEAF4B3`

```text
There is no approved formula that weights General Ledger, Payables, and Receivables into one overall ledger-readiness score. If different modules point to different ledgers, report the least-ready ledger separately for each module and state that one overall least-ready ledger cannot be determined without user-supplied weighting or decision criteria. Never select an overall ledger by informally favoring one module or adding unlike event counts.
```

### MEASUREMENT

#### Item 8: Currency and amount aggregation

- **Source key:** `POLICY:CURRENCY_AND_AMOUNTS`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 8, version 1
- **Mandatory:** No
- **Priority:** 90
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.482+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `842F21DC499F6BFCF07C033B108F886944CF025DD23B43655BFCA0C5A28B5292`

##### Knowledge

Aggregate only ledger-functional accounted amounts across transactions in the same ledger scope. Do not total entered or transaction-currency amounts across currencies. Distinguish original invoice amount from remaining open balance. Preserve debit-positive or credit-positive sign conventions returned by the relevant tool.

##### Stored chunk representation

**Chunk 1** — ID 8; SHA-256 `842F21DC499F6BFCF07C033B108F886944CF025DD23B43655BFCA0C5A28B5292`

```text
Aggregate only ledger-functional accounted amounts across transactions in the same ledger scope. Do not total entered or transaction-currency amounts across currencies. Distinguish original invoice amount from remaining open balance. Preserve debit-positive or credit-positive sign conventions returned by the relevant tool.
```

### PRIORITY_POLICY

#### Item 3: Executive month-end summary selection

- **Source key:** `POLICY:EXECUTIVE_SUMMARY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 3, version 1
- **Mandatory:** No
- **Priority:** 95
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.479+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `4D1425549FFD6F80042EB1440305B5F72D90E15E0112105D819BEAF5CCF00AA8`

##### Knowledge

For broad close-readiness or executive-summary questions, lead with confirmed period-close blockers. Then identify readiness items requiring review. Do not promote current operational AP holds or AR unapplied receipts into close priorities merely because they are old, large, or numerous. Include those operational topics only when explicitly requested or when returned evidence proves a close impact.

##### Stored chunk representation

**Chunk 1** — ID 3; SHA-256 `4D1425549FFD6F80042EB1440305B5F72D90E15E0112105D819BEAF5CCF00AA8`

```text
For broad close-readiness or executive-summary questions, lead with confirmed period-close blockers. Then identify readiness items requiring review. Do not promote current operational AP holds or AR unapplied receipts into close priorities merely because they are old, large, or numerous. Include those operational topics only when explicitly requested or when returned evidence proves a close impact.
```

### RESPONSE_POLICY

#### Item 1: Evidence discipline and anti-speculation rule

- **Source key:** `CORE:EVIDENCE_DISCIPLINE`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 1, version 1
- **Mandatory:** Yes
- **Priority:** 100
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.398+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `5935A7FBBEB137406DB3C98153CE5898E63EE655B5D894ADAC1EA3E261C6BB4F`

##### Knowledge

Use retrieved knowledge only to interpret authoritative application results. Numeric facts, ledger status, counts, dates, balances, and exceptions must come from live tools for the selected scope. Never invent missing facts, infer a problem from age or volume alone, or present an unsupported cause as fact. State when evidence is unavailable. Explicit live-tool classifications take precedence over general guidance.

##### Stored chunk representation

**Chunk 1** — ID 1; SHA-256 `5935A7FBBEB137406DB3C98153CE5898E63EE655B5D894ADAC1EA3E261C6BB4F`

```text
Use retrieved knowledge only to interpret authoritative application results. Numeric facts, ledger status, counts, dates, balances, and exceptions must come from live tools for the selected scope. Never invent missing facts, infer a problem from age or volume alone, or present an unsupported cause as fact. State when evidence is unavailable. Explicit live-tool classifications take precedence over general guidance.
```

### SCOPE_POLICY

#### Item 2: Keep accounting modules and counts separate

- **Source key:** `CORE:MODULE_SEPARATION`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 2, version 1
- **Mandatory:** Yes
- **Priority:** 99
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.478+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `8B3CFF5CAB737714A470B88359DD2AA44DBC36382C65C75BA1E68569587D7783`

##### Knowledge

Treat General Ledger, Payables, Receivables, and Cost Management as separate accounting modules. Never combine counts from different modules into one blocker count, one exception count, or one severity total. Preserve module, ledger, period, and scope labels. Compare modules side by side only when the user asks for a comparison.

##### Stored chunk representation

**Chunk 1** — ID 2; SHA-256 `8B3CFF5CAB737714A470B88359DD2AA44DBC36382C65C75BA1E68569587D7783`

```text
Treat General Ledger, Payables, Receivables, and Cost Management as separate accounting modules. Never combine counts from different modules into one blocker count, one exception count, or one severity total. Preserve module, ledger, period, and scope labels. Compare modules side by side only when the user asks for a comparison.
```

#### Item 9: Historical snapshot versus current operational state

- **Source key:** `POLICY:SNAPSHOT_VS_CURRENT`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 9, version 1
- **Mandatory:** No
- **Priority:** 90
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.482+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `EA871AD4343548107283AD6A2410DAE00A1969CB39BE20B0A69124CB02B34AA6`

##### Knowledge

A selected AP or AR snapshot is historical and bounded by database source, as-of date, ledger, company, and configured aging definition. Current AP holds and current AR unapplied receipts are operational current-state data and are not automatically tied to the selected accounting period. Never blur these scopes.

##### Stored chunk representation

**Chunk 1** — ID 9; SHA-256 `EA871AD4343548107283AD6A2410DAE00A1969CB39BE20B0A69124CB02B34AA6`

```text
A selected AP or AR snapshot is historical and bounded by database source, as-of date, ledger, company, and configured aging definition. Current AP holds and current AR unapplied receipts are operational current-state data and are not automatically tied to the selected accounting period. Never blur these scopes.
```

### TERMINOLOGY

#### Item 10: Use plain accounting language

- **Source key:** `POLICY:PLAIN_LANGUAGE`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 10, version 1
- **Mandatory:** No
- **Priority:** 90
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.483+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `42DD67FC0E5FF1EB5630FD01217A870D854310580810B8EE294C3E8DF2A87C1E`

##### Knowledge

Write for accounting end users. Translate internal codes and implementation labels into plain business language. Do not expose database object names, package names, tool names, source keys, technical event codes such as AP_AR_RED_ACCOUNTING_EVENT, API details, or credentials. Preserve the business meaning, module, severity, ledger, and period.

##### Stored chunk representation

**Chunk 1** — ID 10; SHA-256 `42DD67FC0E5FF1EB5630FD01217A870D854310580810B8EE294C3E8DF2A87C1E`

```text
Write for accounting end users. Translate internal codes and implementation labels into plain business language. Do not expose database object names, package names, tool names, source keys, technical event codes such as AP_AR_RED_ACCOUNTING_EVENT, API details, or credentials. Preserve the business meaning, module, severity, ledger, and period.
```

### TOOL_CONTRACT

#### Item 40: Business contract: get close scope

- **Source key:** `TOOL:get-close-scope`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 40, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.505+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `F8F3237ADA3028950919E931C4A6ACFD74D88335A34EB626531EE3C7A7085F7F`
- **Source locator:** `get-close-scope`

##### Knowledge

Approved Accounting Period and MTS ledgers, currencies, and calendars included in the Month-End Control Tower.

##### Metadata

```json
{"tool_static_id":"get-close-scope","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

##### Stored chunk representation

**Chunk 1** — ID 40; SHA-256 `F8F3237ADA3028950919E931C4A6ACFD74D88335A34EB626531EE3C7A7085F7F`

```text
Approved Accounting Period and MTS ledgers, currencies, and calendars included in the Month-End Control Tower.
```

#### Item 44: Business contract: get month end business rules

- **Source key:** `TOOL:get-month-end-business-rules`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 44, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.507+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `3DB759257A826A2E9865C197D1361F36F962D140B1D563649EEBE96A2DADED14`
- **Source locator:** `get-month-end-business-rules`

##### Knowledge

Retrieve authoritative close-impact and priority rules before answering month-end close, readiness, or executive-summary questions. Returns authoritative month-end business guidance in plain accounting language. Apply the close classification and priority guidance exactly as returned. Do not expose internal identifiers, database column names, tool names, or implementation terminology.

##### Metadata

```json
{"tool_static_id":"get-month-end-business-rules","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 44; SHA-256 `3DB759257A826A2E9865C197D1361F36F962D140B1D563649EEBE96A2DADED14`

```text
Retrieve authoritative close-impact and priority rules before answering month-end close, readiness, or executive-summary questions. Returns authoritative month-end business guidance in plain accounting language. Apply the close classification and priority guidance exactly as returned. Do not expose internal identifiers, database column names, tool names, or implementation terminology.
```

#### Item 45: Business contract: reconciliation total selection rules v1

- **Source key:** `TOOL:reconciliation-total-selection-rules-v1`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 45, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.508+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `0A45E07133EC8F0D771B86BE64F98F6EB98677F1F63096AB3B3C65ADAD98C8E3`
- **Source locator:** `reconciliation-total-selection-rules-v1`

##### Knowledge

Mandatory reconciliation total rule: when the Page 24 AP cache is ready, answer AP reconciliation-total questions with GET_AP_RECONCILIATION_EXACT_SUMMARY_V1. When the Page 34 AR cache is ready, answer AR reconciliation-total questions with GET_AR_RECONCILIATION_EXACT_SUMMARY_V1. Never substitute a snapshot-wide total and never independently sum rounded detail values. Detail tools remain valid for account-level explanations and rankings.

##### Metadata

```json
{"tool_static_id":"reconciliation-total-selection-rules-v1","execution_point":"AUGMENT_SYSTEM_PROMPT"}
```

##### Stored chunk representation

**Chunk 1** — ID 45; SHA-256 `0A45E07133EC8F0D771B86BE64F98F6EB98677F1F63096AB3B3C65ADAD98C8E3`

```text
Mandatory reconciliation total rule: when the Page 24 AP cache is ready, answer AP reconciliation-total questions with GET_AP_RECONCILIATION_EXACT_SUMMARY_V1. When the Page 34 AR cache is ready, answer AR reconciliation-total questions with GET_AR_RECONCILIATION_EXACT_SUMMARY_V1. Never substitute a snapshot-wide total and never independently sum rounded detail values. Detail tools remain valid for account-level explanations and rankings.
```

## GL

### BUSINESS_RULE

#### Item 12: General Ledger journal headers in error status

- **Source key:** `RULE_CODE:GL_ERROR_STATUS_HEADER`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 12, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.489+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `4A1ACDCB1E4BCF1EE6156E60F58552127810C008A1768AAFAD4A24CC74058E35`
- **Source locator:** `GL_ERROR_STATUS_HEADER`

##### Knowledge

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A GL journal header in error status is a confirmed close blocker.

##### Metadata

```json
{"rule_code":"GL_ERROR_STATUS_HEADER","question_scope":"PERIOD_CLOSE","condition_type":"GL_ERROR_HEADER","close_impact":"BLOCKER","priority_eligible":"Y","display_sequence":20,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 12; SHA-256 `4A1ACDCB1E4BCF1EE6156E60F58552127810C008A1768AAFAD4A24CC74058E35`

```text
Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: A GL journal header in error status is a confirmed close blocker.
```

#### Item 19: Future-dated unposted General Ledger journal entries

- **Source key:** `RULE_CODE:GL_FUTURE_UNPOSTED_HEADER`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 19, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.493+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `A117674ECD01A0F18BCA5944F5EDC223BC67A23E63DEB3052EC8AA05697A0196`
- **Source locator:** `GL_FUTURE_UNPOSTED_HEADER`

##### Knowledge

Scope: Selected accounting period. Classification: Informational only. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: A future-dated unposted GL header is informational and must not be described as overdue.

##### Metadata

```json
{"rule_code":"GL_FUTURE_UNPOSTED_HEADER","question_scope":"PERIOD_CLOSE","condition_type":"GL_FUTURE_UNPOSTED_HEADER","close_impact":"INFORMATIONAL","priority_eligible":"N","display_sequence":100,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 19; SHA-256 `A117674ECD01A0F18BCA5944F5EDC223BC67A23E63DEB3052EC8AA05697A0196`

```text
Scope: Selected accounting period. Classification: Informational only. Priority: Do not include as a close priority unless explicitly requested or proven to affect close. Guidance: A future-dated unposted GL header is informational and must not be described as overdue.
```

#### Item 15: General Ledger interface backlog

- **Source key:** `RULE_CODE:GL_INTERFACE_BACKLOG`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 15, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.491+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `9404CB443C2C363FA2599C17143BED61A4B48DA2E1E0DDCC38FF331F922B196B`
- **Source locator:** `GL_INTERFACE_BACKLOG`

##### Knowledge

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: GL interface rows or groups are readiness backlog unless returned data explicitly proves a blocking error.

##### Metadata

```json
{"rule_code":"GL_INTERFACE_BACKLOG","question_scope":"PERIOD_CLOSE","condition_type":"GL_INTERFACE_BACKLOG","close_impact":"READINESS_BACKLOG","priority_eligible":"Y","display_sequence":60,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 15; SHA-256 `9404CB443C2C363FA2599C17143BED61A4B48DA2E1E0DDCC38FF331F922B196B`

```text
Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: GL interface rows or groups are readiness backlog unless returned data explicitly proves a blocking error.
```

#### Item 11: Unbalanced General Ledger batches due for posting

- **Source key:** `RULE_CODE:GL_UNBALANCED_DUE_BATCH`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 11, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.488+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `420DAFF42E441EA74A4AEF911CB78B3A9494E379AC7A3EC02CCE5B4A412F1881`
- **Source locator:** `GL_UNBALANCED_DUE_BATCH`

##### Knowledge

Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: An unbalanced due GL batch is a confirmed close blocker.

##### Metadata

```json
{"rule_code":"GL_UNBALANCED_DUE_BATCH","question_scope":"PERIOD_CLOSE","condition_type":"GL_UNBALANCED_BATCH","close_impact":"BLOCKER","priority_eligible":"Y","display_sequence":10,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 11; SHA-256 `420DAFF42E441EA74A4AEF911CB78B3A9494E379AC7A3EC02CCE5B4A412F1881`

```text
Scope: Selected accounting period. Classification: Confirmed close blocker. Priority: May be included in close priorities when relevant. Guidance: An unbalanced due GL batch is a confirmed close blocker.
```

#### Item 14: Due General Ledger journal entries that remain unposted

- **Source key:** `RULE_CODE:GL_UNPOSTED_DUE_HEADER`
- **Source:** Oracle month-end business rules (`MONTH_END_RULES`)
- **Ownership / edit mode:** APP_OWNED / GOVERNED_SOURCE
- **Revision:** 14, version 1
- **Mandatory:** No
- **Priority:** 80
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.490+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `893A8E6FD59EC4BA0B5179B3BC647D23994767920A4F18E280FD3C6B3065148B`
- **Source locator:** `GL_UNPOSTED_DUE_HEADER`

##### Knowledge

Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: An unposted due GL header is readiness backlog requiring review, not by itself a confirmed accounting failure.

##### Metadata

```json
{"rule_code":"GL_UNPOSTED_DUE_HEADER","question_scope":"PERIOD_CLOSE","condition_type":"GL_UNPOSTED_HEADER","close_impact":"READINESS_BACKLOG","priority_eligible":"Y","display_sequence":50,"enabled_flag":"Y"}
```

##### Stored chunk representation

**Chunk 1** — ID 14; SHA-256 `893A8E6FD59EC4BA0B5179B3BC647D23994767920A4F18E280FD3C6B3065148B`

```text
Scope: Selected accounting period. Classification: Readiness item requiring review. Priority: May be included in close priorities when relevant. Guidance: An unposted due GL header is readiness backlog requiring review, not by itself a confirmed accounting failure.
```

### CLASSIFICATION

#### Item 4: General Ledger readiness classification

- **Source key:** `POLICY:GL_CLASSIFICATION`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 4, version 1
- **Mandatory:** No
- **Priority:** 95
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.479+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `9279E9CC703C0CDB1AD1081C2217C0FE4439C279583C217EFCF8FE374BD6DE05`

##### Knowledge

For the current GL readiness contract, error-status journal headers and unbalanced due batches are confirmed GL close blockers. Unverified due batches are a distinct review category and must never be called unbalanced. Due unposted journal headers and interface backlog require review unless explicit evidence proves a blocking error. Future-dated unposted journals are informational and are not overdue. Preserve every returned qualifier exactly.

##### Stored chunk representation

**Chunk 1** — ID 4; SHA-256 `9279E9CC703C0CDB1AD1081C2217C0FE4439C279583C217EFCF8FE374BD6DE05`

```text
For the current GL readiness contract, error-status journal headers and unbalanced due batches are confirmed GL close blockers. Unverified due batches are a distinct review category and must never be called unbalanced. Due unposted journal headers and interface backlog require review unless explicit evidence proves a blocking error. Future-dated unposted journals are informational and are not overdue. Preserve every returned qualifier exactly.
```

### TOOL_CONTRACT

#### Item 23: Business contract: get ap gl reconciliation

- **Source key:** `TOOL:get-ap-gl-reconciliation`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 23, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.496+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `A8D8159FE0E619D4AD3AA3D4B48C1469427C1D986D6A1D52D5A0FF6917EC9DD1`
- **Source locator:** `get-ap-gl-reconciliation`

##### Knowledge

Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures.

##### Metadata

```json
{"tool_static_id":"get-ap-gl-reconciliation","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 23; SHA-256 `A8D8159FE0E619D4AD3AA3D4B48C1469427C1D986D6A1D52D5A0FF6917EC9DD1`

```text
Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures.
```

#### Item 24: Business contract: get ap gl reconciliation cache v2

- **Source key:** `TOOL:get-ap-gl-reconciliation-cache-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 24, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.496+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `ACED7144C22F1D6C9C60D222296CB27B9B1B8B23963F0125463453E2C95BDBFE`
- **Source locator:** `get-ap-gl-reconciliation-cache-v2`

##### Knowledge

Returns the exact GL/AP reconciliation rows already generated and displayed on Page 24. When this tool is available, use it instead of get_ap_gl_reconciliation_v2 so the remote GL reconciliation is not run again. Use for reconciliation totals, balances, variances, account ranking, period activity, and YTD activity. Exact Page 24 reconciliation results from the current APEX session, one row per full GL liability account. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. These cached rows match the report the user just viewed.

##### Metadata

```json
{"tool_static_id":"get-ap-gl-reconciliation-cache-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 24; SHA-256 `ACED7144C22F1D6C9C60D222296CB27B9B1B8B23963F0125463453E2C95BDBFE`

```text
Returns the exact GL/AP reconciliation rows already generated and displayed on Page 24. When this tool is available, use it instead of get_ap_gl_reconciliation_v2 so the remote GL reconciliation is not run again. Use for reconciliation totals, balances, variances, account ranking, period activity, and YTD activity. Exact Page 24 reconciliation results from the current APEX session, one row per full GL liability account. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. These cached rows match the report the user just viewed.
```

#### Item 25: Business contract: get ap gl reconciliation v2

- **Source key:** `TOOL:get-ap-gl-reconciliation-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 25, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.497+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `CFFA4FBB2F9C95A90C75937DF0DCD7141387E06379532B20107D64D27A4DCA50`
- **Source locator:** `get-ap-gl-reconciliation-v2`

##### Knowledge

Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures.

##### Metadata

```json
{"tool_static_id":"get-ap-gl-reconciliation-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 25; SHA-256 `CFFA4FBB2F9C95A90C75937DF0DCD7141387E06379532B20107D64D27A4DCA50`

```text
Runs AP-to-GL reconciliation for the selected Page 22 snapshot. Call only when the user explicitly asks to reconcile AP to GL or analyze reconciliation variances; the remote GL portion can take 30 to 40 seconds. Returns one row per full liability account. One row per full GL liability account for the selected snapshot. AP and GL balances are ledger-functional and credit-positive. VARIANCE_AMOUNT is AP open minus GL closing. Absolute variance below 0.01 is Balanced. Null GL closing balance means no GL balance was returned and is not zero. Period activity and YTD activity are separate measures.
```

#### Item 33: Business contract: get ar gl reconciliation cache v2

- **Source key:** `TOOL:get-ar-gl-reconciliation-cache-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 33, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.501+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `3EE493B13E9D4F546F5CA40F318BC5C52BABEDD2E0ED49F672BEF2DE96BAA431`
- **Source locator:** `get-ar-gl-reconciliation-cache-v2`

##### Knowledge

Returns the exact GL/AR reconciliation rows already generated on Page 34. Prefer this tool whenever it is available so the remote GL query is not run again. Use for totals, variance ranking, balance comparison, and full-account analysis. Exact Page 34 session results, one row per AR-driven full receivable account. All balances are ledger-functional. VARIANCE_AMOUNT equals AR open accounted amount minus GL ending balance. Absolute variance below 0.01 is Balanced. Null GL ending balance is unknown, not zero.

##### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-cache-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 33; SHA-256 `3EE493B13E9D4F546F5CA40F318BC5C52BABEDD2E0ED49F672BEF2DE96BAA431`

```text
Returns the exact GL/AR reconciliation rows already generated on Page 34. Prefer this tool whenever it is available so the remote GL query is not run again. Use for totals, variance ranking, balance comparison, and full-account analysis. Exact Page 34 session results, one row per AR-driven full receivable account. All balances are ledger-functional. VARIANCE_AMOUNT equals AR open accounted amount minus GL ending balance. Absolute variance below 0.01 is Balanced. Null GL ending balance is unknown, not zero.
```

#### Item 34: Business contract: get ar gl reconciliation cache v3

- **Source key:** `TOOL:get-ar-gl-reconciliation-cache-v3`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 34, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.502+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `D6CCE378063075978560B5076A03DE78303D794677291AF223018DAAC63A928E`
- **Source locator:** `get-ar-gl-reconciliation-cache-v3`

##### Knowledge

Current complete Page 34 GL/AR reconciliation cache. Prefer this tool for every reconciliation question after Page 34 has run. Includes AR not transferred and all three period activity buckets. Exact Page 34 V3 session results. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is cumulative and diagnostic only. VARIANCE_AMOUNT is AR open accounted amount minus GL ending balance. Null GL ending balance is unknown, not zero.

##### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-cache-v3","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 34; SHA-256 `D6CCE378063075978560B5076A03DE78303D794677291AF223018DAAC63A928E`

```text
Current complete Page 34 GL/AR reconciliation cache. Prefer this tool for every reconciliation question after Page 34 has run. Includes AR not transferred and all three period activity buckets. Exact Page 34 V3 session results. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is cumulative and diagnostic only. VARIANCE_AMOUNT is AR open accounted amount minus GL ending balance. Null GL ending balance is unknown, not zero.
```

#### Item 35: Business contract: get ar gl reconciliation v2

- **Source key:** `TOOL:get-ar-gl-reconciliation-v2`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 35, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.502+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `2BBF778B642C55C73B003D8599C0AEEA49897296C364B95EB10918931007B85C`
- **Source locator:** `get-ar-gl-reconciliation-v2`

##### Knowledge

Runs live GL/AR reconciliation for the selected snapshot. Call only when the user explicitly asks to reconcile AR to GL or analyze variances and no Page 34 cached result is available. The remote GL portion normally takes approximately 20 to 30 seconds. AR-driven reconciliation with one row per full receivable account having a non-zero AR open accounted balance. All balances are ledger-functional. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. Absolute variance below 0.01 is Balanced. Null GL ending balance means no matching GL balance was returned and is not zero.

##### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-v2","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 35; SHA-256 `2BBF778B642C55C73B003D8599C0AEEA49897296C364B95EB10918931007B85C`

```text
Runs live GL/AR reconciliation for the selected snapshot. Call only when the user explicitly asks to reconcile AR to GL or analyze variances and no Page 34 cached result is available. The remote GL portion normally takes approximately 20 to 30 seconds. AR-driven reconciliation with one row per full receivable account having a non-zero AR open accounted balance. All balances are ledger-functional. VARIANCE_AMOUNT equals AR_OPEN_ACCOUNTED_AMOUNT minus GL_ENDING_BALANCE. Absolute variance below 0.01 is Balanced. Null GL ending balance means no matching GL balance was returned and is not zero.
```

#### Item 36: Business contract: get ar gl reconciliation v3

- **Source key:** `TOOL:get-ar-gl-reconciliation-v3`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 36, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.503+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `D66D2925A0A738B1328DE81A5B2E87EAB6E3871033E330FBA70857EBC180CD5C`
- **Source locator:** `get-ar-gl-reconciliation-v3`

##### Knowledge

Current complete live GL/AR reconciliation. Use for all GL/AR reconciliation or variance questions when the Page 34 V3 cache is unavailable. Includes AR not transferred and the Receivables, Revaluation, and Non-Receivables period buckets. One AR-driven row per full receivable account with non-zero open AR. All amounts are ledger-functional and debit-positive. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is diagnostic only and is not part of the variance formula. Null GL ending balance means no matching GL balance was returned and is not zero.

##### Metadata

```json
{"tool_static_id":"get-ar-gl-reconciliation-v3","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 36; SHA-256 `D66D2925A0A738B1328DE81A5B2E87EAB6E3871033E330FBA70857EBC180CD5C`

```text
Current complete live GL/AR reconciliation. Use for all GL/AR reconciliation or variance questions when the Page 34 V3 cache is unavailable. Includes AR not transferred and the Receivables, Revaluation, and Non-Receivables period buckets. One AR-driven row per full receivable account with non-zero open AR. All amounts are ledger-functional and debit-positive. The three period activity buckets sum to GL_PERIOD_NET. AR_NOT_TRANSFERRED_AMOUNT is diagnostic only and is not part of the variance formula. Null GL ending balance means no matching GL balance was returned and is not zero.
```

#### Item 43: Business contract: get gl readiness

- **Source key:** `TOOL:get-gl-readiness`
- **Source:** Application 119 APEX agent tool contracts (`APEX_TOOL_CONTRACT`)
- **Ownership / edit mode:** APEX_OWNED / TOOL_DEFINITION
- **Revision:** 43, version 1
- **Mandatory:** No
- **Priority:** 60
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.506+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `9DD3308A3F410956325684239C0196BED568B4075D99F1D22F3173F9309A5BE5`
- **Source locator:** `get-gl-readiness`

##### Knowledge

Returns current General Ledger readiness metrics plus an authoritative classification statement. Preserve ERROR STATUS, UNVERIFIED, and UNBALANCED as distinct categories. Only error-status headers and unbalanced due batches are confirmed GL close blockers; never describe unbalanced batches as unverified.

##### Metadata

```json
{"tool_static_id":"get-gl-readiness","execution_point":"ON_DEMAND"}
```

##### Stored chunk representation

**Chunk 1** — ID 43; SHA-256 `9DD3308A3F410956325684239C0196BED568B4075D99F1D22F3173F9309A5BE5`

```text
Returns current General Ledger readiness metrics plus an authoritative classification statement. Preserve ERROR STATUS, UNVERIFIED, and UNBALANCED as distinct categories. Only error-status headers and unbalanced due batches are confirmed GL close blockers; never describe unbalanced batches as unverified.
```

## MONTH_END

### CLASSIFICATION

#### Item 224: AP and AR unresolved accounting events

- **Source key:** `UAI:AP_AR_BLOCKERS`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 223, version 1
- **Mandatory:** Yes
- **Priority:** 98
- **Question categories:** AP,AR,CLOSE
- **Category sequence(s):** AP:40,AR:40,CLOSE:40
- **Published:** 2026-09-28T23:53:22.374-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `58142C3A275E3DF365B609C69A2114BE6C1F7CC2478E899E54EBCA114FBEAF0C`

##### Knowledge

For the selected accounting period, every unresolved PROCESSING/ACCOUNTING ERROR, ACCOUNTING NOT FINAL, NOT TRANSFERRED TO GL, and UNPROCESSED EVENT is a close blocker in its own module. Keep Payables and Receivables counts separate. Use XLA event date for earliest date, latest date, and any age discussion. Age may help order investigation but must never downgrade blocker status. Do not use RED, AMBER, GREEN, INFORMATIONAL, or ACTIONABLE labels.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 223; SHA-256 `58142C3A275E3DF365B609C69A2114BE6C1F7CC2478E899E54EBCA114FBEAF0C`

```text
For the selected accounting period, every unresolved PROCESSING/ACCOUNTING ERROR, ACCOUNTING NOT FINAL, NOT TRANSFERRED TO GL, and UNPROCESSED EVENT is a close blocker in its own module. Keep Payables and Receivables counts separate. Use XLA event date for earliest date, latest date, and any age discussion. Age may help order investigation but must never downgrade blocker status. Do not use RED, AMBER, GREEN, INFORMATIONAL, or ACTIONABLE labels.
```

#### Item 225: General Ledger readiness interpretation

- **Source key:** `UAI:GL_READINESS`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 224, version 1
- **Mandatory:** Yes
- **Priority:** 97
- **Question categories:** CLOSE,GL
- **Category sequence(s):** CLOSE:45,GL:45
- **Published:** 2026-09-28T23:53:23.327-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `14AA8EC7A143D42E06A0DF0F1188C282379BDAFE6B8474CED229EE9966127E06`

##### Knowledge

Preserve General Ledger categories exactly as returned. Error-status journal headers and unbalanced due batches are close blockers. Unverified batches remain a distinct review category and must never be called unbalanced. Unposted due headers and interface rows are factual readiness backlogs. Future unposted headers remain distinct. Do not use color labels or combine unlike categories.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 224; SHA-256 `14AA8EC7A143D42E06A0DF0F1188C282379BDAFE6B8474CED229EE9966127E06`

```text
Preserve General Ledger categories exactly as returned. Error-status journal headers and unbalanced due batches are close blockers. Unverified batches remain a distinct review category and must never be called unbalanced. Unposted due headers and interface rows are factual readiness backlogs. Future unposted headers remain distinct. Do not use color labels or combine unlike categories.
```

### DECISION_POLICY

#### Item 223: Universal factual-tool routing

- **Source key:** `UAI:TOOL_ROUTING`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 222, version 1
- **Mandatory:** Yes
- **Priority:** 99
- **Question categories:** ALL
- **Category sequence(s):** ALL:20
- **Published:** 2026-09-28T23:53:21.024-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `1C5ECFBAA696EFCB221B6DC772C367A79C1D411D2E429898675B4AD442FC58FE`

##### Knowledge

Use the smallest factual tool set that answers the question. AP-only readiness questions use get_ap_readiness. AR-only readiness questions use get_ar_readiness. Combined AP and AR readiness questions use both. Broad close questions use factual close scope, GL, AP, AR, and executive evidence. Use a valid page cache before a live reconciliation. Use the exact-summary tool for reconciliation totals and detail tools only for account-level explanation. AP holds and AR unapplied tools are called only when explicitly requested.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 222; SHA-256 `1C5ECFBAA696EFCB221B6DC772C367A79C1D411D2E429898675B4AD442FC58FE`

```text
Use the smallest factual tool set that answers the question. AP-only readiness questions use get_ap_readiness. AR-only readiness questions use get_ar_readiness. Combined AP and AR readiness questions use both. Broad close questions use factual close scope, GL, AP, AR, and executive evidence. Use a valid page cache before a live reconciliation. Use the exact-summary tool for reconciliation totals and detail tools only for account-level explanation. AP holds and AR unapplied tools are called only when explicitly requested.
```

### MEASUREMENT

#### Item 228: Authoritative reconciliation totals and formulas

- **Source key:** `UAI:RECONCILIATION_TOTALS`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 228, version 2
- **Mandatory:** Yes
- **Priority:** 94
- **Question categories:** RECONCILIATION
- **Category sequence(s):** RECONCILIATION:60
- **Published:** 2026-09-28T23:55:08.850-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `FA3ECEAADFF0C71F4E7EA757785BF08208292A95F903561A54CB525569EA0E1F`

##### Knowledge

For Page 24 AP-to-GL totals use get_ap_reconciliation_exact_summary_v1. For Page 34 AR-to-GL totals use get_ar_reconciliation_exact_summary_v1. Never total rounded detail rows or substitute the broader snapshot total. AP variance equals AP open accounted total minus GL closing balance. AR period net equals Receivables plus revaluation plus non-Receivables activity; GL ending equals beginning plus period net; AR variance equals AR open accounted total minus GL ending. AR not transferred is diagnostic only. A missing GL balance is unknown, not zero. The deterministic balance tolerance is 0.01.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 228; SHA-256 `FA3ECEAADFF0C71F4E7EA757785BF08208292A95F903561A54CB525569EA0E1F`

```text
For Page 24 AP-to-GL totals use get_ap_reconciliation_exact_summary_v1. For Page 34 AR-to-GL totals use get_ar_reconciliation_exact_summary_v1. Never total rounded detail rows or substitute the broader snapshot total. AP variance equals AP open accounted total minus GL closing balance. AR period net equals Receivables plus revaluation plus non-Receivables activity; GL ending equals beginning plus period net; AR variance equals AR open accounted total minus GL ending. AR not transferred is diagnostic only. A missing GL balance is unknown, not zero. The deterministic balance tolerance is 0.01.
```

#### Item 229: Currency-safe amount interpretation

- **Source key:** `UAI:CURRENCY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 229, version 1
- **Mandatory:** Yes
- **Priority:** 93
- **Question categories:** AP,AR,RECONCILIATION
- **Category sequence(s):** AP:70,AR:70,RECONCILIATION:70
- **Published:** 2026-09-28T23:55:10.030-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `CF758B68F5DE2F1DC490FD7E420309F986F4B4E4B81389DB0C84851ACA066F35`

##### Knowledge

Never total entered or receipt-currency amounts across different currencies. Ledger-functional accounted amounts may be aggregated only within the returned ledger and currency scope. Distinguish original entered amount, original accounted amount, and remaining accounted open balance. For AP holds, deduplicate invoices before totaling outstanding held amount. For AR unapplied receipts, keep receipt currency and ledger currency separately identified.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 229; SHA-256 `CF758B68F5DE2F1DC490FD7E420309F986F4B4E4B81389DB0C84851ACA066F35`

```text
Never total entered or receipt-currency amounts across different currencies. Ledger-functional accounted amounts may be aggregated only within the returned ledger and currency scope. Distinguish original entered amount, original accounted amount, and remaining accounted open balance. For AP holds, deduplicate invoices before totaling outstanding held amount. For AR unapplied receipts, keep receipt currency and ledger currency separately identified.
```

### RESPONSE_POLICY

#### Item 221: Universal factual evidence discipline

- **Source key:** `UAI:EVIDENCE_DISCIPLINE`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 221, version 1
- **Mandatory:** Yes
- **Priority:** 100
- **Question categories:** ALL
- **Category sequence(s):** ALL:10
- **Published:** 2026-09-28T23:53:19.677-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `6C42A298722F1322DFF19C32A72DAA8DF2152F0C472039FF0885E5786AFFFB70`

##### Knowledge

Current numeric evidence must come only from the approved factual tools for the selected database source, accounting period, ledger, and page scope. Always preserve returned source status and refresh timestamps. QUEUED, RUNNING, PARTIAL, FAILED, UNAVAILABLE, missing, and null values are not zero. Never invent a balance, count, classification, cause, priority, or recommendation that is not supported by factual evidence and applicable published guidance.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 221; SHA-256 `6C42A298722F1322DFF19C32A72DAA8DF2152F0C472039FF0885E5786AFFFB70`

```text
Current numeric evidence must come only from the approved factual tools for the selected database source, accounting period, ledger, and page scope. Always preserve returned source status and refresh timestamps. QUEUED, RUNNING, PARTIAL, FAILED, UNAVAILABLE, missing, and null values are not zero. Never invent a balance, count, classification, cause, priority, or recommendation that is not supported by factual evidence and applicable published guidance.
```

#### Item 231: Factual executive close presentation

- **Source key:** `UAI:EXECUTIVE_SUMMARY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 231, version 1
- **Mandatory:** Yes
- **Priority:** 91
- **Question categories:** CLOSE,EXECUTIVE
- **Category sequence(s):** CLOSE:80,EXECUTIVE:80
- **Published:** 2026-09-28T23:55:12.314-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `C912E1CAC66393C3630A02868DE8FB5495B129790A1BF1B964ED4580F77F8DA2`

##### Knowledge

An executive close answer presents factual GL, Payables, and Receivables evidence by module and ledger without inventing a cross-module ranking or adding event counts across modules. Include database source, period, freshness, and source status. Exclude AP holds and AR unapplied receipts unless explicitly requested. Always include the Cost Management boundary statement and Page 41 direction.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 231; SHA-256 `C912E1CAC66393C3630A02868DE8FB5495B129790A1BF1B964ED4580F77F8DA2`

```text
An executive close answer presents factual GL, Payables, and Receivables evidence by module and ledger without inventing a cross-module ranking or adding event counts across modules. Include database source, period, freshness, and source status. Exclude AP holds and AR unapplied receipts unless explicitly requested. Always include the Cost Management boundary statement and Page 41 direction.
```

### SCOPE_POLICY

#### Item 226: Cost Management close boundary

- **Source key:** `UAI:COST_BOUNDARY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 225, version 1
- **Mandatory:** Yes
- **Priority:** 96
- **Question categories:** CLOSE,COST,EXECUTIVE
- **Category sequence(s):** CLOSE:50,COST:50,EXECUTIVE:50
- **Published:** 2026-09-28T23:53:24.235-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `16C77D2FBAC292F92A29047B8FB39BA455D830F975B5BDC065ECE1D283324FD8`

##### Knowledge

Inventory and Cost Management close is important but is not part of the consolidated GL, Payables, and Receivables result because Cost Management periods are maintained by inventory organization. Every broad or executive close answer must state this exclusion and direct the user to the dedicated Inventory/Cost Management SLA Page 41 analysis.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 225; SHA-256 `16C77D2FBAC292F92A29047B8FB39BA455D830F975B5BDC065ECE1D283324FD8`

```text
Inventory and Cost Management close is important but is not part of the consolidated GL, Payables, and Receivables result because Cost Management periods are maintained by inventory organization. Every broad or executive close answer must state this exclusion and direct the user to the dedicated Inventory/Cost Management SLA Page 41 analysis.
```

#### Item 227: Reference-only AP holds and AR unapplied receipts

- **Source key:** `UAI:REFERENCE_ONLY`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 226, version 1
- **Mandatory:** Yes
- **Priority:** 95
- **Question categories:** CLOSE,EXECUTIVE
- **Category sequence(s):** CLOSE:55,EXECUTIVE:55
- **Published:** 2026-09-28T23:53:25.298-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `D99D92CFF9866E0E1EE4CE3B1211DACF028AA55E8A285EC26BF468591FDD38D8`

##### Knowledge

Current AP holds and current AR unapplied or unidentified receipts are operational reference information. They are excluded from close-readiness evidence, blocker conclusions, executive summaries, and priority rankings. Use them only when the user explicitly asks about AP holds or AR unapplied receipts, and state that they are current-state rather than selected-period evidence.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 226; SHA-256 `D99D92CFF9866E0E1EE4CE3B1211DACF028AA55E8A285EC26BF468591FDD38D8`

```text
Current AP holds and current AR unapplied or unidentified receipts are operational reference information. They are excluded from close-readiness evidence, blocker conclusions, executive summaries, and priority rankings. Use them only when the user explicitly asks about AP holds or AR unapplied receipts, and state that they are current-state rather than selected-period evidence.
```

#### Item 230: Historical snapshot and missing-source interpretation

- **Source key:** `UAI:SNAPSHOT_SCOPE`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 230, version 1
- **Mandatory:** Yes
- **Priority:** 92
- **Question categories:** AP,AR
- **Category sequence(s):** AP:75,AR:75
- **Published:** 2026-09-28T23:55:11.196-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `6636DB6F7A8A14EA80E7A5610BB3A2DF53EE03626BDE24A642A6743D7BE9B58F`

##### Knowledge

AP and AR snapshot tools describe local historical snapshots, not live EBS results. Use only the exact database source, period or as-of date, ledger, company, and configured aging scope returned by the tool. A missing snapshot, stale cache, partial preparation, or unavailable source must be reported explicitly and must never be treated as a zero balance or successful reconciliation.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 230; SHA-256 `6636DB6F7A8A14EA80E7A5610BB3A2DF53EE03626BDE24A642A6743D7BE9B58F`

```text
AP and AR snapshot tools describe local historical snapshots, not live EBS results. Use only the exact database source, period or as-of date, ledger, company, and configured aging scope returned by the tool. A missing snapshot, stale cache, partial preparation, or unavailable source must be reported explicitly and must never be treated as a zero balance or successful reconciliation.
```

### TERMINOLOGY

#### Item 232: Plain accounting language

- **Source key:** `UAI:PLAIN_LANGUAGE`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 232, version 1
- **Mandatory:** Yes
- **Priority:** 90
- **Question categories:** ALL
- **Category sequence(s):** ALL:30
- **Published:** 2026-09-28T23:55:13.181-04:00 by TMSAI
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `3527B04FEB84B1C05001C205D12B776E0EED1FFB1D08A4101C7A08AA2E165F2A`

##### Knowledge

Use concise, plain accounting language for end users. Explain what a returned fact means without exposing tool names, package names, table names, vector identifiers, hidden IDs, credentials, or implementation details. Clearly distinguish factual evidence from published policy guidance and from any suggested investigation step.

##### Metadata

```json
{"design_version":"UNIVERSAL_AI_V1","application_id":120}
```

##### Stored chunk representation

**Chunk 1** — ID 232; SHA-256 `3527B04FEB84B1C05001C205D12B776E0EED1FFB1D08A4101C7A08AA2E165F2A`

```text
Use concise, plain accounting language for end users. Explain what a returned fact means without exposing tool names, package names, table names, vector identifiers, hidden IDs, credentials, or implementation details. Clearly distinguish factual evidence from published policy guidance and from any suggested investigation step.
```

## RECONCILIATION

### MEASUREMENT

#### Item 7: Use page-exact reconciliation totals

- **Source key:** `POLICY:RECONCILIATION_TOTALS`
- **Source:** Knowledge Manager curated knowledge (`KM_CURATED`)
- **Ownership / edit mode:** KM_OWNED / DIRECT
- **Revision:** 7, version 1
- **Mandatory:** No
- **Priority:** 92
- **Question categories:** (none)
- **Category sequence(s):** (none)
- **Published:** 2026-09-22T11:14:51.481+01:00 by RAG_V1_BACKFILL
- **Embedding status/model:** ACTIVE / qwen3-embedding-0.6b
- **Active chunks:** 1
- **Content SHA-256:** `C1DC94C81A5670C362E98033D49EDAF1A8A9F165214CD47C18BC38D342B4C1FF`

##### Knowledge

When the selected AP or AR reconciliation page cache is available, use its exact summary result for reconciliation totals. Do not substitute a broader snapshot total and do not independently add rounded detail rows. A missing GL balance is unknown, not zero. Preserve the documented variance direction for the selected module.

##### Stored chunk representation

**Chunk 1** — ID 7; SHA-256 `C1DC94C81A5670C362E98033D49EDAF1A8A9F165214CD47C18BC38D342B4C1FF`

```text
When the selected AP or AR reconciliation page cache is available, use its exact summary result for reconciliation totals. Do not substitute a broader snapshot total and do not independently add rounded detail rows. A missing GL balance is unknown, not zero. Preserve the documented variance direction for the selected module.
```


# Terex Month-End AI Playbook (Extracted from App 120 — Review & Edit Draft)

**Extracted On:** 2026-11-22  
**Source Database / App:** `26AI` (`TMSAI`) — Application `120` (*TMS Month End Control Tower - Universal AI Working Copy*)  
**Target Application:** `APEXQ_AWS` (`GL_ACCOUNTS`) — App `128` (Working Copy) → App `115` (*TMS GBS Control Tower*)  
**Status:** Extracted Baseline for Finance / Controller Review & Editing  
**Related Scoping Doc:** [APP115_WAVE4_AI_SCOPING_AND_ARCHITECTURE.md](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/APP115_WAVE4_AI_SCOPING_AND_ARCHITECTURE.md)

---

## 1. Purpose & How This Playbook Will Be Used

This document is the **single editable source of truth** extracted from local Application `120` on `26AI` (`TMSAI`) across four sources:
1. `APEX_APPL_AI_AGENTS` (`month-end-analyst` system prompt in App `120`)
2. `XXME_AI_KM_EFFECTIVE_V` + `XXME_AI_KM_BINDINGS_V1` (the `UNIVERSAL_AI_V1` governed knowledge items `UAI:*` bound to `app_id = 120`, plus `CORE:NO_CROSS_MODULE_RANKING`)
3. `XXME_AI_MONTH_END_RULES` (the legacy 10-row Oracle business-rule table)
4. `APEX_APPL_AI_AGENT_TOOLS` (`application_id = 120` scope, formula, and grain rules inside `data_description` / `on_demand_description`)

Once you review, correct, and expand this Markdown file, it will be chunked and seeded directly into the ONNX-backed RAG knowledge tables in `GL_ACCOUNTS@APEXQ_AWS` for App `115`.

### Key Classification Distinction to Keep Clear During Review
When reviewing what stops a close vs. what is merely backlog, separate three distinct concepts in plain English:
1. **Oracle EBS Technical System Lock:** Conditions where Oracle EBS itself prevents closing the period in the Close/Control form (e.g., open Inventory/Receiving/WIP exceptions blocking an Inventory Org close, or unposted/untransferred subledger accounting preventing an AP/AR period close without sweep).
2. **Terex Finance Policy Gate (Human / Controller Sign-Off):** Conditions where EBS *technically allows* closing the period (for example, closing a GL period even when unposted/error/unbalanced journals still exist), yet Terex Finance policy requires review, approval, or sign-off before declaring the period closed.
3. **Readiness Backlog / Informational / Operational Reference:** Open work or live current-state items (e.g., future-dated GL journals, active AP holds, unapplied AR receipts) that are tracked for operational review rather than blocking period close.

---

## 2. App 120 Published Knowledge Corpus (`UNIVERSAL_AI_V1` — Verbatim Extract)

The 11 active `UAI:*` items below are bound to App `120` in `XXME_AI_KM_BINDINGS_V1` (all marked `IS_MANDATORY = Y`, `LIFECYCLE_STATUS = ACTIVE`). Item text is preserved **verbatim** so you can edit rules directly in place.

### 2.1 `UAI:EVIDENCE_DISCIPLINE` — Universal factual evidence discipline
- **Item / Rev / Priority:** `Item 221` · `Rev 1` · `Priority 100` (`RESPONSE_POLICY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `ALL / ALL` (`seq 10`)
> Current numeric evidence must come only from the approved factual tools for the selected database source, accounting period, ledger, and page scope. Always preserve returned source status and refresh timestamps. QUEUED, RUNNING, PARTIAL, FAILED, UNAVAILABLE, missing, and null values are not zero. Never invent a balance, count, classification, cause, priority, or recommendation that is not supported by factual evidence and applicable published guidance.

### 2.2 `UAI:TOOL_ROUTING` — Universal factual-tool routing
- **Item / Rev / Priority:** `Item 223` · `Rev 1` · `Priority 99` (`DECISION_POLICY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `ALL / ALL` (`seq 20`)
> Use the smallest factual tool set that answers the question. AP-only readiness questions use get_ap_readiness. AR-only readiness questions use get_ar_readiness. Combined AP and AR readiness questions use both. Broad close questions use factual close scope, GL, AP, AR, and executive evidence. Use a valid page cache before a live reconciliation. Use the exact-summary tool for reconciliation totals and detail tools only for account-level explanation. AP holds and AR unapplied tools are called only when explicitly requested.

### 2.3 `UAI:PLAIN_LANGUAGE` — Plain accounting language
- **Item / Rev / Priority:** `Item 232` · `Rev 1` · `Priority 90` (`TERMINOLOGY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `ALL / ALL` (`seq 30`)
> Use concise, plain accounting language for end users. Explain what a returned fact means without exposing tool names, package names, table names, vector identifiers, hidden IDs, credentials, or implementation details. Clearly distinguish factual evidence from published policy guidance and from any suggested investigation step.

### 2.4 `UAI:AP_AR_BLOCKERS` — AP and AR unresolved accounting events *(Review Flag #3)*
- **Item / Rev / Priority:** `Item 224` · `Rev 1` · `Priority 98` (`CLASSIFICATION`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `AP_AR / CLOSE`, `AP / AP`, `AR / AR` (`seq 40`)
> For the selected accounting period, every unresolved PROCESSING/ACCOUNTING ERROR, ACCOUNTING NOT FINAL, NOT TRANSFERRED TO GL, and UNPROCESSED EVENT is a close blocker in its own module. Keep Payables and Receivables counts separate. Use XLA event date for earliest date, latest date, and any age discussion. Age may help order investigation but must never downgrade blocker status. Do not use RED, AMBER, GREEN, INFORMATIONAL, or ACTIONABLE labels.

### 2.5 `UAI:GL_READINESS` — General Ledger readiness interpretation *(Review Flag #1)*
- **Item / Rev / Priority:** `Item 225` · `Rev 1` · `Priority 97` (`CLASSIFICATION`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `GL / CLOSE`, `GL / GL` (`seq 45`)
> Preserve General Ledger categories exactly as returned. Error-status journal headers and unbalanced due batches are close blockers. Unverified batches remain a distinct review category and must never be called unbalanced. Unposted due headers and interface rows are factual readiness backlogs. Future unposted headers remain distinct. Do not use color labels or combine unlike categories.

### 2.6 `UAI:COST_BOUNDARY` — Cost Management close boundary *(Review Flag #4)*
- **Item / Rev / Priority:** `Item 226` · `Rev 1` · `Priority 96` (`SCOPE_POLICY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `COST / CLOSE`, `COST / EXECUTIVE`, `COST / COST` (`seq 50`)
> Inventory and Cost Management close is important but is not part of the consolidated GL, Payables, and Receivables result because Cost Management periods are maintained by inventory organization. Every broad or executive close answer must state this exclusion and direct the user to the dedicated Inventory/Cost Management SLA Page 41 analysis.

### 2.7 `UAI:REFERENCE_ONLY` — Reference-only AP holds and AR unapplied receipts
- **Item / Rev / Priority:** `Item 227` · `Rev 1` · `Priority 95` (`SCOPE_POLICY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `AP_AR / CLOSE`, `AP_AR / EXECUTIVE` (`seq 55`)
> Current AP holds and current AR unapplied or unidentified receipts are operational reference information. They are excluded from close-readiness evidence, blocker conclusions, executive summaries, and priority rankings. Use them only when the user explicitly asks about AP holds or AR unapplied receipts, and state that they are current-state rather than selected-period evidence.

### 2.8 `UAI:RECONCILIATION_TOTALS` — Authoritative reconciliation totals and formulas
- **Item / Rev / Priority:** `Item 228` · `Rev 2` · `Priority 94` (`MEASUREMENT`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `RECON / RECONCILIATION` (`seq 60`)
> For Page 24 AP-to-GL totals use get_ap_reconciliation_exact_summary_v1. For Page 34 AR-to-GL totals use get_ar_reconciliation_exact_summary_v1. Never total rounded detail rows or substitute the broader snapshot total. AP variance equals AP open accounted total minus GL closing balance. AR period net equals Receivables plus revaluation plus non-Receivables activity; GL ending equals beginning plus period net; AR variance equals AR open accounted total minus GL ending. AR not transferred is diagnostic only. A missing GL balance is unknown, not zero. The deterministic balance tolerance is 0.01.

### 2.9 `UAI:CURRENCY` — Currency-safe amount interpretation
- **Item / Rev / Priority:** `Item 229` · `Rev 1` · `Priority 93` (`MEASUREMENT`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `ALL / AP`, `ALL / AR`, `ALL / RECONCILIATION` (`seq 70`)
> Never total entered or receipt-currency amounts across different currencies. Ledger-functional accounted amounts may be aggregated only within the returned ledger and currency scope. Distinguish original entered amount, original accounted amount, and remaining accounted open balance. For AP holds, deduplicate invoices before totaling outstanding held amount. For AR unapplied receipts, keep receipt currency and ledger currency separately identified.

### 2.10 `UAI:SNAPSHOT_SCOPE` — Historical snapshot and missing-source interpretation
- **Item / Rev / Priority:** `Item 230` · `Rev 1` · `Priority 92` (`SCOPE_POLICY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `ALL / AP`, `ALL / AR` (`seq 75`)
> AP and AR snapshot tools describe local historical snapshots, not live EBS results. Use only the exact database source, period or as-of date, ledger, company, and configured aging scope returned by the tool. A missing snapshot, stale cache, partial preparation, or unavailable source must be reported explicitly and must never be treated as a zero balance or successful reconciliation.

### 2.11 `UAI:EXECUTIVE_SUMMARY` — Factual executive close presentation
- **Item / Rev / Priority:** `Item 231` · `Rev 1` · `Priority 91` (`RESPONSE_POLICY`, `IS_MANDATORY = Y`)
- **App 120 Bindings:** `ALL / CLOSE`, `ALL / EXECUTIVE` (`seq 80`)
> An executive close answer presents factual GL, Payables, and Receivables evidence by module and ledger without inventing a cross-module ranking or adding event counts across modules. Include database source, period, freshness, and source status. Exclude AP holds and AR unapplied receipts unless explicitly requested. Always include the Cost Management boundary statement and Page 41 direction.

### 2.12 Standalone Curated Rule: `CORE:NO_CROSS_MODULE_RANKING` *(Not bound to App 120 in `XXME_AI_KM_BINDINGS_V1`, carried from `KM_CURATED` Item 46)*
- **Item / Rev / Priority:** `Item 46` · `Rev 1` · `Priority 98` (`DECISION_POLICY`, `IS_MANDATORY = Y`)
> There is no approved formula that weights General Ledger, Payables, and Receivables into one overall ledger-readiness score. If different modules point to different ledgers, report the least-ready ledger separately for each module and state that one overall least-ready ledger cannot be determined without user-supplied weighting or decision criteria. Never select an overall ledger by informally favoring one module or adding unlike event counts.

---

## 3. App 120 Embedded Accounting & Reconciliation Rules (System Prompt & Tool Contracts)

Extracted verbatim from App `120`'s `month-end-analyst` system prompt (`APEX_APPL_AI_AGENTS`) and its 20 active agent tools (`APEX_APPL_AI_AGENT_TOOLS`):

### 3.1 Approved Close Scope & Operational Boundaries
- **Approved Ledgers:** `1003` (`TEREX US`), `5001` (`TEREX UK 120`), `10001` (`TEREX CH`) (returned dynamically via `xxme_v_ledgers` / `TMS_APPROVED_LEDGERS`).
- **Authorized vs. Restricted Data:**
  - *Authorized operational report columns:* Supplier name, supplier number, site code, invoice number, customer name, customer number, transaction number, dates, full GL account combination (`account_segments`), and report amounts.
  - *Restricted (never expose):* Bank details, tax details, addresses, contact details, passwords, API keys, credentials, hidden internal IDs, package names, table names, vector identifiers, or unrestricted SQL.
- **Advisory Disclaimer:** AI guidance is advisory and must be verified in the dashboard and TMS/EBS before any close decision.

### 3.2 AP Trial Balance Snapshot & GL Reconciliation (`Pages 22–24`)
- **Data Nature:** Local historical snapshot (`XX_AP_TRIAL_BALANCE_SNAP`), not a live EBS result, bounded by `db_link`, `as_of_date`, `ledger_id`, and `company_segment`.
- **Measure & Sign Conventions:**
  - Accounted / open / reconciliation amounts are in ledger-functional currency and **credit-positive**.
  - `OPEN_ACCOUNTED_AMOUNT` = remaining ledger-functional open balance.
  - `INVOICE_AMOUNT` = original entered-currency value; `ACCT_INVOICE_AMOUNT` = original ledger-functional value (never describe original amounts as outstanding).
  - *Grain caveat:* Snapshot invoice detail can repeat open values at `GL liability CCID + XLA entity + transaction currency` grain.
- **AP Aging (`Page 23` — *SEE REVIEW FLAG #2 BELOW*):**
  - App `120`'s tool contract currently states buckets (`Current`, `1 Year`, `2 Years`, `3+ Years`, `Unknown`) measure `ACCT_INVOICE_AMOUNT`, **whereas App `115` was already fixed (`P0-2`) to age `OPEN_ACCOUNTED_AMOUNT`**.
- **GL/AP Reconciliation Formula (`Page 24`):**
  - Exact session totals (`get_ap_reconciliation_exact_summary_v1` over `P24_GL_AP_RECON`) take precedence over summing detail rows or using full snapshot totals.
  - `VARIANCE_AMOUNT = AP_OPEN_ACCOUNTED_AMOUNT - GL_CLOSING_BALANCE`.
  - `abs(variance) < 0.01` = `Balanced`; `NULL` GL closing balance = `GL BALANCE NOT RETURNED` (unknown, not zero).
  - Period activity (`gl_period_payables_activity`, `gl_period_revaluation_activity`, `gl_period_non_payables_activity`) and YTD/inception-to-date activity (`gl_ytd_*`) are separate measures; `AP_NOT_TRANSFERRED_AMOUNT` is diagnostic.

### 3.3 AR Open Balance Snapshot & GL Reconciliation (`Pages 32–34`)
- **Data Nature:** Local historical snapshot (`XXME_AR_RECON_V2_SNAP`), bounded by `db_link_name`, `period_name`, `as_of_date`, `ledger_id`, `company_segment`, and `aging_bucket_id`.
- **Measure & Sign Conventions:**
  - `ACCOUNTED_BALANCE_ASOF` is ledger-functional and **debit-positive** (correct measure for aggregation and GL reconciliation).
  - `ENTERED_BALANCE_ASOF` is transaction-currency and may only be totaled within `CURRENCY_CODE`.
  - Aging headings come from the configured TMS aging bucket (`ar_aging_bucket_lines_*`) and must never be renamed or assumed.
- **Control Account Scope:**
  - Finance-approved receivable natural-account list (`XXME_AR_RECON_V2_CTRL_ACCTS`) is shared across TMS entities (`Control Account` vs. `Outside Control Account`).
  - GL/AR reconciliation is **AR-driven** and includes only account combinations having a non-zero AR open accounted balance. Consequently, `Page 34` `AR_OPEN_ACCOUNTED_TOTAL` represents only reconciled AR-driven accounts and differs from the broader `Page 32` snapshot total.
- **V3 GL/AR Reconciliation Formula (`Page 34`):**
  - Exact session totals (`get_ar_reconciliation_exact_summary_v1` over `P34_GL_AR_RECON`) take precedence over detail rows or snapshot totals.
  - `GL_PERIOD_NET = GL_PERIOD_RECEIVABLES_ACTIVITY + GL_PERIOD_REVALUATION_ACTIVITY + GL_PERIOD_NON_RECEIVABLES_ACTIVITY`.
  - `GL_ENDING_BALANCE = GL_BEGINNING_BALANCE + GL_PERIOD_NET`.
  - `VARIANCE_AMOUNT = AR_OPEN_ACCOUNTED_AMOUNT - GL_ENDING_BALANCE` (`abs(variance) < 0.01` = `Balanced`; `NULL` GL ending balance = `GL BALANCE NOT RETURNED`, unknown, not zero).
  - `AR_NOT_TRANSFERRED_AMOUNT` is cumulative AR (`application_id = 222`) subledger accounting not transferred to GL through the snapshot as-of date; it is a timing diagnostic only and is **not** subtracted from variance.

### 3.4 Current Operational Exposure (`Pages 21 & 31`)
- **AP Active Holds (`get_current_ap_holds`):** Live current-state exposure by source, ledger, operating unit, and currency; invoice amounts must be deduplicated before totaling outstanding held amount.
- **AR Unapplied / Unidentified Receipts (`get_current_ar_unapplied`):** Live current-state exposure by source, ledger, operating unit, receipt status, receipt currency, and ledger currency (never combine unlike currencies).

---

## 4. Legacy `XXME_AI_MONTH_END_RULES` Table Reference (`10` Rules)

Extracted from `TMSAI.XXME_AI_MONTH_END_RULES` on `26AI` (originally used by App `119`'s `get_month_end_business_rules` tool and migrated into `RULE_CODE:*` items `11–19` in Knowledge Manager):

| Seq | Rule Code | Scope | Condition Type | Close Impact | Priority Eligible | Enabled | Rule Text |
|---:|---|---|---|---|---|---|---|
| 10 | `GL_UNBALANCED_DUE_BATCH` | `PERIOD_CLOSE` | `GL_UNBALANCED_BATCH` | `BLOCKER` | `Y` | `Y` | An unbalanced due GL batch is a confirmed close blocker. |
| 20 | `GL_ERROR_STATUS_HEADER` | `PERIOD_CLOSE` | `GL_ERROR_HEADER` | `BLOCKER` | `Y` | `Y` | A GL journal header in error status is a confirmed close blocker. |
| 30 | `GL_UNVERIFIED_DUE_BATCH` | `PERIOD_CLOSE` | `GL_UNVERIFIED_BATCH` | `BLOCKER` | `Y` | `Y` | An unverified due GL batch is a confirmed close blocker. |
| 40 | `AP_AR_RED_ACCOUNTING_EVENT` | `PERIOD_CLOSE` | `SUBLEDGER_ACCOUNTING_EVENT` | `BLOCKER` | `Y` | `Y` | A period-bound RED AP or AR accounting event is a close blocker; preserve module and ledger counts. |
| 50 | `GL_UNPOSTED_DUE_HEADER` | `PERIOD_CLOSE` | `GL_UNPOSTED_HEADER` | `READINESS_BACKLOG` | `Y` | `Y` | An unposted due GL header is readiness backlog requiring review, not by itself a confirmed accounting failure. |
| 60 | `GL_INTERFACE_BACKLOG` | `PERIOD_CLOSE` | `GL_INTERFACE_BACKLOG` | `READINESS_BACKLOG` | `Y` | `Y` | GL interface rows or groups are readiness backlog unless returned data explicitly proves a blocking error. |
| 70 | `AP_AR_AMBER_ACCOUNTING_EVENT` | `PERIOD_CLOSE` | `SUBLEDGER_ACCOUNTING_EVENT` | `READINESS_BACKLOG` | `Y` | `Y` | A period-bound AMBER AP or AR event requires review but is not a confirmed accounting failure. |
| 80 | `AP_ACTIVE_HOLD` | `CURRENT_STATE` | `AP_HOLD` | `OPERATIONAL_ONLY` | `N` | `Y` | AP active holds do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven. |
| 90 | `AR_UNAPPLIED_RECEIPT` | `CURRENT_STATE` | `AR_UNAPPLIED_RECEIPT` | `OPERATIONAL_ONLY` | `N` | `Y` | AR unapplied or unidentified receipts do not prevent month-end close based only on severity, age, amount, or volume. Include only when requested or explicit close impact is proven. |
| 100 | `GL_FUTURE_UNPOSTED_HEADER` | `PERIOD_CLOSE` | `GL_FUTURE_UNPOSTED_HEADER` | `INFORMATIONAL` | `N` | `Y` | A future-dated unposted GL header is informational and must not be described as overdue. |

---

## 5. Flagged Items & Open Sections for Controller Review / Edit (App 115)

### Review Flag #1 — GL Close Behavior vs. Policy (`UAI:GL_READINESS` & Legacy Table Contradiction)
- **What App `120` currently says:**
  - `UAI:GL_READINESS` already treats `unposted_due_headers` and `interface_rows` as **readiness backlog** (not close blockers), **but** it still calls `error_status_headers` and `unbalanced_due_batches` *"close blockers"*.
  - Furthermore, the legacy `XXME_AI_MONTH_END_RULES` row `GL_UNVERIFIED_DUE_BATCH` (Seq `30`) contradicts `UAI:GL_READINESS` by marking `unverified_due_batches` as `BLOCKER` (`UAI:GL_READINESS` calls it a *"distinct review category"*).
- **Reality in Oracle EBS General Ledger:** Technically, Oracle EBS allows closing a GL period even with unposted, unverified, unbalanced, or error-status journals still sitting open (unlike Inventory or Subledger periods).
- **Action / Edit Needed:** Confirm your desired wording for App `115`:
  - *[ ] Should `UNPOSTED_DUE_HEADERS`, `ERROR_STATUS_HEADERS`, `UNBALANCED_DUE_BATCHES`, `UNVERIFIED_DUE_BATCHES`, and `GL_INTERFACE` rows all be framed as **"Does not technically prevent GL period close in EBS, but requires Controller review / clearance before sign-off"** (and if so, which ones are Finance Policy Sign-Off Gates vs. Review Backlog)?*

### Review Flag #2 — Stale AP Aging Contract Caught (`get_ap_aging_summary_v2`)
- **What App `120` currently says:** In App `120`, the tool contract states AP supplier aging uses original `ACCT_INVOICE_AMOUNT` (*"not remaining open balances"*).
- **Reality in App `115`:** In Wave 1/P0-2 (see [APP115_WAVE3_BACKLOG_AND_DESIGN.md](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/APP115_WAVE3_BACKLOG_AND_DESIGN.md#L28)), `XX_AP_TRIAL_BALANCE_PKG.get_ap_aging_by_supplier` and `Page 23` were fixed to age **`OPEN_ACCOUNTED_AMOUNT`** (remaining open accounted balance) instead of `ACCT_INVOICE_AMOUNT`.
- **Action / Edit Needed:** Update the App `115` Playbook and tool contract to specify **`OPEN_ACCOUNTED_AMOUNT`**, and confirm the exact bucket labels returned in App `115` (`Current`, `1 Year`, `2 Years`, `3+ Years`, `4+ Years` / `Unknown`).

### Review Flag #3 — AP & AR Subledger Close Rules (`UAI:AP_AR_BLOCKERS`)
- **What App `120` currently says:** Treats all 4 unresolved XLA event categories (`PROCESSING/ACCOUNTING ERROR`, `ACCOUNTING NOT FINAL`, `NOT TRANSFERRED TO GL`, `UNPROCESSED EVENT`) as close blockers in their own module.
- **Action / Edit Needed:** Confirm how App `115` should describe AP (`200`) and AR (`222`) period close rules in Terex EBS:
  - *[ ] Which of these 4 categories genuinely block AP/AR period close (until accounted/transferred or swept to next period), vs. policy-only exceptions?*
  - *[ ] What is Terex's guidance on sweeping unaccounted AP/AR events to the next period vs. fixing before period close?*

### Review Flag #4 — New App 115 Modules Missing from App 120 (Add Your Rules Here)
App `115` covers four major operational modules that did **not** exist (or were excluded) in local App `120`:

1. **Period Status Matrix & Close Sequence (`Page 60`):**
   - *Draft placeholder — please edit/confirm:* Define Terex's expected module close order across Operating Units, Inventory Orgs, and Ledgers (e.g., Inventory / Receiving / WIP → Purchasing → Payables / Receivables → Fixed Assets → GL) and whether a prior period still `OPEN` prevents current-period close readiness.
2. **Inventory Pending Transactions & Costing (`Pages 60–62` + `Page 41–42`):**
   - *Draft placeholder — please edit/confirm:* Replace `UAI:COST_BOUNDARY` (which told the AI to ignore Cost Management and refuse to analyze it on Page `50`) with explicit rules for App `115`: e.g., which pending/uncosted inventory, receiving, or WIP interface rows actually block an Inventory Organization period close in EBS, and how org-level inventory close relates to ledger-level close readiness.
3. **Month-End Process Monitor (`Page 70` — Create Accounting, Revaluations, Accrual Reversals):**
   - *Draft placeholder — please edit/confirm:* Define when missing/errored `Create Accounting`, missing or unposted monthly `FX Revaluation`, or missing/unposted `Accrual Reversals` block Finance close sign-off per ledger.
4. **Fixed Assets Month-End Close & Accounting Bridge (`Pages 71–72`):**
   - *Draft placeholder — please edit/confirm:* Define FA close readiness rules (e.g., Depreciation run completion, Mass Additions backlog, Create Accounting / Transfer to GL, and how to interpret `Page 72` FA-to-GL Accounting Bridge variances).
5. *(Optional for App `128`)* **Inventory Reconciliation (`Page 73`):**
   - *Placeholder:* Add once `Page 73` is ready for promotion from App `128` to App `115`.

# Agent Handoff — App 128 Combined Knowledge and Missing Reports

**Purpose:** independent review of the combined AWS app-128 knowledge baseline, report/tool mapping, missing-report backlog, and readiness for ONNX/BGE embedding. Do not deploy, publish, or run DML/DDL as part of this review.

## 1. Context and objective

- **App 115** is the baseline application on AWS.
- **App 128** is the working copy and intended development target: `TMS GBS Control Tower (Working Copy: TMS GBS Control Tower Enhancements)`.
- The two final Excel workbooks define business requirements and acceptance criteria for EBS close readiness.
- App 120 on the separate `26AI` database was investigated earlier; its good implementation patterns and knowledge are reused selectively.
- The target embedding model is Oracle database ONNX model `GL_ACCOUNTS.BGE_LARGE_EN_V15`, declared as `VECTOR(1024,FLOAT32)`.
- The desired end state is an AWS-ready knowledge/tool layer grounded in actual app-115/128 reports, with all missing pieces explicitly identified and no fabricated evidence.

## 2. Environment and access

| Purpose | Connection / location | Notes |
|---|---|---|
| AWS APEX apps 115/128 and BGE model | SQLcl saved connection `APEXQ_AWS` | Session user `GL_ACCOUNTS`; database/container `QTRXAPX`; use read-only statements only. |
| App 120 source investigation | SQLcl saved connection `26AI` | Workspace `TMSAI`; app 120 is `TMS Month End Control Tower - Universal AI Working Copy`. |
| Business requirements | `C:\Ergo\Period Close Blockers.xlsx` | 10 sheets; 52 module event rows. |
| Close sequence | `C:\Ergo\Period Close Sequence.xlsx` | 16 close steps, 9 module gates. |
| Extracted Blitz SQL candidates | `C:\Ergo\blitz-excel-skill-reports\sql\` | 69 SQL files; some are exact, equivalent, or supporting-only. Do not assume they are app-128-ready. |
| Prior extraction mapping | `C:\Ergo\blitz-excel-skill-reports\reports_available.csv` and `reports_not_found_in_DTRXI4.csv` | Match confidence must be reviewed. |

SQLcl invocation pattern used:

```bash
cd "$TEMP/opencode"
export MSYS_NO_PATHCONV=1
timeout 110 sql -S -name APEXQ_AWS @script.sql 2>&1 | sed -r 's/\x1B\[[0-9;]*[mK]//g' | grep -v '^WARNING'
```

## 3. Main artifacts to review

| File | Size (bytes) | SHA-256 |
|---|---:|---|
| `C:\Ergo\Period Close Blockers.xlsx` | 24001 | `d16dfb27bbd76b823e842f468806eb648474081bb1eb64064c50270052e4ee48` |
| `C:\Ergo\Period Close Sequence.xlsx` | 16254 | `c9f24dfb54b2dfd1e9bc8f9746d0c30e944011cdf10c29dd5e27b95049604a22` |
| `C:\Ergo\App120_Knowledge_Corpus.md` | 112673 | `bc304ad23f2c98a517bf99e1b7bcbf257b6af6be01c126791b88c450bdb0b63c` |
| `C:\Ergo\App120_Knowledge_Corpus_App119_Legacy.md` | 44133 | `35c7b1268c41a551dc4661a1ea43f34cf6b754ffd62a5d1a95f50c8bb6c2b836` |
| `C:\Ergo\App120_Knowledge_Corpus_data.json` | 143787 | `cedcb196e9f294aa6c86412e1138c9363fcfef650bf5a32222627c1458098a92` |
| `C:\Ergo\App115_128_Excel_Knowledge_Tool_Traceability.md` | 45044 | `ff16314f6bb21b06c352b60da834591d094b4cf0ddacf00c58ac906b2fc77054` |
| `C:\Ergo\App115_128_Excel_Knowledge_Tool_Traceability.json` | 194222 | `43fa653fca1a81b693b09c8fb68c695780a2a467412d7159a0905b499cbd5a41` |
| `C:\Ergo\AWS_App128_Combined_Knowledge.md` | 155181 | `a7edf162740f072201a7b7456f73ffdfbc3ef54e76a4304be2c7cdd434bb9737` |
| `C:\Ergo\AWS_App128_Combined_Knowledge_data.json` | 318434 | `e26c86df93902d0ee921035bade7b9f97b23c2c2d2175afb9aba6c6cc21b3479` |
| `C:\Ergo\AWS_App128_Report_Tool_Map.md` | 7011 | `f8c6cd6ca6b920be6a1aa858f188f9583b8444d978fe7d01ef2fe5a6983ed671` |
| `C:\Ergo\AWS_App128_Report_Tool_Map.json` | 15560 | `796cb4db634b23a9bf954995587207f98ab0d96ea1a41d310a0980e9f6782a03` |
| `C:\Ergo\AWS_App128_Missing_Reports.md` | 14782 | `fe7c8d75b4f6d0012766e24d9b0f788fc549260bab1c25ce690b3b7a0dd69ac7` |

### Primary review order

1. `AWS_App128_Combined_Knowledge.md` — the candidate human-readable knowledge baseline.
2. `AWS_App128_Combined_Knowledge_data.json` — structured source for chunking/embedding; includes all items, tests, tools, and gaps.
3. `AWS_App128_Report_Tool_Map.md` / `.json` — canonical app-128 reports/tools and parameters.
4. `AWS_App128_Missing_Reports.md` — missing/partial reports and required 26-tool mapping.
5. `App115_128_Excel_Knowledge_Tool_Traceability.md` / `.json` — earlier requirement traceability and corpus disposition.
6. `App120_Knowledge_Corpus.md` — app-120 baseline knowledge source; app-119 legacy is separate and must not be merged blindly.

## 4. What was verified

- App 128 is a working copy of app 115; both are owned by `GL_ACCOUNTS` in workspace `GL_ACCOUNTS`.
- App 128 has report coverage for GL, AP, AR, SLA/Cost, Inventory, Fixed Assets, process monitoring, and AP/AR/FA/Inventory reconciliation.
- App 128 has no shared APEX AI configs, agents, tools, or RAG sources in `APEX_APPL_AI_CONFIGS`, `APEX_APPL_AI_AGENTS`, `APEX_APPL_AI_AGENT_TOOLS`, or `APEX_APPL_AI_CONFIG_RAG_SRCS`.
- The business report packages in `GL_ACCOUNTS` exist and are valid: GL summary/unposted, AP holds/trial balance, AR recon/unapplied, inventory pending/recon, FA close, process monitor, period status, and exception-cache packages.
- App-128 page 50 and knowledge pages reference `XXME_AI_CHAT_PKG`, `XXME_AI_EXEC_CONTEXT_PKG`, `XXME_AI_KM_PKG`, and Knowledge Manager objects that are not accessible in `GL_ACCOUNTS`.
- APEX activity logs show HTTP 403 errors for configured AWS Bedrock service `aws-bedrock-gpt-6-1-sol`. This must be fixed separately from the missing PL/SQL components.
- ONNX model `GL_ACCOUNTS.BGE_LARGE_EN_V15` is a native ONNX embedding model, input `DATA`, target `VECTOR(1024,FLOAT32)`. A read-only `VECTOR_EMBEDDING` test returned 1,024 dimensions. First call was about 54 seconds; warm calls about 2.5 seconds.
- Existing Qwen3 vectors must not be reused. Both document and query embeddings must use BGE, even though both models use 1,024 dimensions.

## 5. Combined corpus contents

| Component | Count |
|---|---:|
| Total candidate knowledge items | 163 |
| Retained app-120 policy/business-rule items | 31 |
| Canonical app-128 tool contracts | 23 |
| Required AI tool contracts carried forward | 26 |
| Excel-derived rules/gates/steps | 77 |
| Global policies | 6 |
| Missing/partial capability groups | 14 |
| Retrieval tests | 77 |

Source breakdown of `knowledge_items`:

- `APP120_EXISTING`: 31
- `APP128_TOOL_CATALOG`: 23
- `REQUIRED_TOOL_CONTRACT`: 26
- `EXCEL_BASELINE`: 77
- `COMBINED_POLICY`: 6

Required 26-contract statuses:

- `MAPPED_SUPPORTED`: 19
- `VERIFY_REQUIRED`: 5
- `KNOWLEDGE_TOOL_REQUIRED`: 2

Missing/partial capability statuses:

- `PARTIAL`: 2
- `MISSING_OR_UNVERIFIED`: 2
- `SOURCE_SQL_AVAILABLE`: 5
- `MISSING`: 3
- `SOURCE_SQL_AVAILABLE_PARTIAL`: 1
- `IN_PROGRESS`: 1

## 6. Business rules that must be preserved

- Red = at least one Blocker. Amber = Review items only. Green = no Blocker and all required checks complete.
- Missing report, data, responsibility, or scope access = **Not Assessed**, never a false Green.
- A skill “Blocker” is a close-readiness classification, not necessarily a technical EBS close restriction.
- Snapshot facts and current operational facts are different. Preserve cache/source freshness, ledger, period, OU, org, book, bank account, and currency.
- Knowledge explains facts; it does not supply current numbers. Never sum detail rows when an exact-summary tool exists.
- Purchasing defaults: net accrual variance > 1,000; uninvoiced age > 30 days; line amount > 100. Reconciliation materiality defaults to zero unless agreed.
- FA is assessed per asset book and book period. Inventory is assessed per inventory organization. Cash Management is per bank account/statement period.
- Close sequence: scope/access → close-process baseline → AP/AR/INV parallel, FA, optional PO/CE → subledger-to-GL reconciliation → close-process refresh → GL readiness/clear/close → evidence/sign-off.
- Payroll is out of scope.

## 7. Required 26 AI tool contracts

All 26 original app-120 tool contracts were retained as first-class `REQUIRED_TOOL_CONTRACT` knowledge items. Do not drop a contract just because its app-128 report is missing. The mapping is in `AWS_App128_Missing_Reports.md` and the `required_tool_contracts` array in the combined JSON.

| Required contract | Target app-128 tool | Status |
|---|---|---|
| `get-ap-aging-summary` | `get_ap_aging_summary` | MAPPED_SUPPORTED |
| `get-ap-aging-summary-v2` | `get_ap_aging_summary` | MAPPED_SUPPORTED |
| `get-ap-ar-readiness` | `get_ap_accounting_exceptions` | VERIFY_REQUIRED |
| `get-ap-reconciliation-exact-summary-v1` | `get_ap_gl_reconciliation` | MAPPED_SUPPORTED |
| `get-ap-snapshot-scope` | `get_ap_trial_balance` | MAPPED_SUPPORTED |
| `get-ap-snapshot-scope-v2` | `get_ap_trial_balance` | MAPPED_SUPPORTED |
| `get-ap-supplier-detail` | `get_ap_aging_summary` | MAPPED_SUPPORTED |
| `get-ap-supplier-detail-v2` | `get_ap_aging_summary` | MAPPED_SUPPORTED |
| `get-current-ap-holds` | `get_current_ap_holds` | MAPPED_SUPPORTED |
| `get-ar-aging-summary-v2` | `get_ar_aging_summary` | MAPPED_SUPPORTED |
| `get-ar-customer-detail-v2` | `get_ar_aging_summary` | MAPPED_SUPPORTED |
| `get-ar-reconciliation-bucket-rules-v3` | `get_ar_gl_reconciliation` | VERIFY_REQUIRED |
| `get-ar-reconciliation-exact-summary-v1` | `get_ar_gl_reconciliation` | MAPPED_SUPPORTED |
| `get-ar-snapshot-scope-v2` | `get_ar_open_balance` | MAPPED_SUPPORTED |
| `get-current-ar-unapplied` | `get_current_ar_unapplied` | MAPPED_SUPPORTED |
| `get-close-scope` | `get_period_close_status` | MAPPED_SUPPORTED |
| `get-month-end-business-rules` | `get_dashboard_overview` | KNOWLEDGE_TOOL_REQUIRED |
| `reconciliation-total-selection-rules-v1` | `get_ap_gl_reconciliation` | KNOWLEDGE_TOOL_REQUIRED |
| `get-ap-gl-reconciliation` | `get_ap_gl_reconciliation` | MAPPED_SUPPORTED |
| `get-ap-gl-reconciliation-cache-v2` | `get_ap_gl_reconciliation` | VERIFY_REQUIRED |
| `get-ap-gl-reconciliation-v2` | `get_ap_gl_reconciliation` | MAPPED_SUPPORTED |
| `get-ar-gl-reconciliation-cache-v2` | `get_ar_gl_reconciliation` | VERIFY_REQUIRED |
| `get-ar-gl-reconciliation-cache-v3` | `get_ar_gl_reconciliation` | VERIFY_REQUIRED |
| `get-ar-gl-reconciliation-v2` | `get_ar_gl_reconciliation` | MAPPED_SUPPORTED |
| `get-ar-gl-reconciliation-v3` | `get_ar_gl_reconciliation` | MAPPED_SUPPORTED |
| `get-gl-readiness` | `get_gl_readiness` | MAPPED_SUPPORTED |

Notable contracts requiring more than a straight mapping:

- `get-month-end-business-rules`: needs a dedicated governed knowledge retrieval tool; a dashboard card is not a substitute.
- `reconciliation-total-selection-rules-v1`: needs governed routing to exact AP/AR/FA/Inventory reconciliation totals; do not sum detail rows.
- AP/AR readiness and cache/version variants need semantic verification against app-128 exception caches and reconciliation packages.

## 8. Missing/partial capability groups

| Gap | Module | Status | Candidate source SQL |
|---|---|---|---|
| GAP:AP_PERIOD_CLOSE_EXCEPTIONS | AP | PARTIAL | None located |
| GAP:AR_UNACCOUNTED_SWEEP | AR | MISSING_OR_UNVERIFIED | None located |
| GAP:AR_AUTOINVOICE | AR | SOURCE_SQL_AVAILABLE | AR Autoinvoice Interface Summary_apex128_adg.sql |
| GAP:CAC_INVENTORY_COST_ADJ | Inventory / Costing | MISSING | None located |
| GAP:CAC_ICP_PII_WIP_COST_ADJ | Inventory / Costing | MISSING | None located |
| GAP:PO_ACCRUAL_RECON | Purchasing | SOURCE_SQL_AVAILABLE | CST AP and PO Accrual Reconciliation.sql; CST Uninvoiced Receipts.sql |
| GAP:FA_MASS_ADDITIONS | Fixed Assets | MISSING_OR_UNVERIFIED | None located |
| GAP:FA_DEPRECIATION_STATUS | Fixed Assets | MISSING | FA Depreciation Reserve.sql (supporting only, not the status report) |
| GAP:CE_RECONCILIATION | Cash Management | SOURCE_SQL_AVAILABLE | CE Transactions Available for Reconciliation.sql; CE Bank Statement and Reconciliation.sql; CE General Ledger Reconciliation.sql |
| GAP:CLOSE_PROCESS_HEALTH | Close Process | SOURCE_SQL_AVAILABLE_PARTIAL | FND Concurrent Requests.sql |
| GAP:CONTROL_ACCOUNT_MAPPING | Subledger GL Recon | PARTIAL | GL Trial Balance - Detail.sql |
| GAP:GL_TB_SUSPENSE | General Ledger | SOURCE_SQL_AVAILABLE | GL Trial Balance - Detail.sql |
| GAP:PO_OPEN_ORDERS | Purchasing | SOURCE_SQL_AVAILABLE | PO Headers and Lines.sql |
| GAP:REQUIRED_26_TOOL_CONTRACTS | AI / Knowledge | IN_PROGRESS | None located |

Important cautions:

- `AR Autoinvoice Interface Summary_apex128_adg.sql` exists and is the strongest app-128 candidate, but it still needs read-only deployment/registration and validation.
- `CAC Missing WIP Accounting Transactions` and `CAC Missing Receiving Accounting Transactions` were only possible matches to account-summary reports; do not claim equivalence without testing.
- `FA Depreciation by period`, `FA Unposted Mass Additions`, `AP Period Close Exceptions`, `AR Unaccounted Transaction Sweep`, `AR to GL Reconciliation`, `AR Aging to GL Reconciliation`, `CAC Inventory Pending Cost Adjustment`, and `CAC ICP PII WIP Pending Cost Adjustment` had no DTRXI4 match in the prior extraction.
- `FA Depreciation Reserve` is supporting data only, not a depreciation-run status report.

## 9. Review questions

1. Does every retained app-120 knowledge item remain valid under the Excel rules, or should any be revised/retired?
2. Are all 26 required tool contracts mapped to the correct app-128 capability and correct parameter/scope semantics?
3. Which `VERIFY_REQUIRED` mappings can be proven by read-only queries against app-128 packages/collections?
4. For every missing report, is the candidate DTRXI4 SQL truly equivalent, partially equivalent, or unsuitable? Document the evidence.
5. Which app-128 reports should become AI tools, and what exact output schema/freshness/empty/error behavior should each tool expose?
6. Are the global Red/Amber/Green/Not Assessed rules correctly represented in retrieval, including partial module scope and unknown control-account mapping?
7. Does the combined knowledge avoid claiming that missing/unverified reports are available?
8. Is the corpus chunked appropriately for BGE? Current model input is `VARCHAR2(32767)`, but prior app-120 code truncated to 4,000 characters; choose and test a deliberate chunk size/overlap.
9. Are all 77 retrieval tests meaningful, and what additional negative/ambiguous/multi-module tests are needed?
10. What minimal AI/KM/chat/retrieval packages must be deployed to `GL_ACCOUNTS` before app-128 page 50 and pages 96–99 can run?

## 10. Recommended next actions

1. Perform this review read-only; do not overwrite the current candidate files.
2. Produce a review report with `ACCEPT / REVISE / REJECT` per knowledge source, tool mapping, and gap.
3. Create a verified implementation backlog separating: (a) missing SQL/report builds, (b) APEX tool registration, (c) AI/KM deployment, (d) Bedrock IAM/credential remediation.
4. After review, write a new versioned corpus file rather than modifying the current one in place.
5. Chunk the accepted corpus and generate BGE embeddings into a separate candidate table/schema. Keep them inactive until all required tests pass.
6. Run read-only retrieval tests and end-to-end app-128 tests, including missing-report, stale-snapshot, inaccessible-org, multi-currency, and Not Assessed scenarios.

## 11. Constraints

- Do not run DML/DDL against `APEXQ_AWS` or `26AI` during review.
- Do not expose or copy credentials, API keys, Cloudflare headers, or secrets from APEX AI service configuration.
- Do not overwrite user files in place. Create versioned sibling files.
- Do not treat app-119 legacy corpus as part of app-120/app-128 active baseline; it is reference only.
- Do not claim a report/tool exists merely because a page name or similar Blitz report exists. Verify underlying package semantics and scope.
- All database findings above were obtained with read-only queries; candidate SQL files were not executed.

## 12. Generator/temporary working files

Temporary working directory: `C:\Users\artur.rushevich\AppData\Local\Temp\opencode\`.

Useful generators/scripts:

- `build_combined_knowledge.js` — generates the combined knowledge MD/JSON, report/tool map, and missing reports.
- `app120_26_tools.json` — the required 26-contract inventory.
- `build_traceability.js` — earlier Excel/corpus/app-128 traceability artifact.
- `extract_corpus_json.sql`, `extract_chunks_json.sql`, `extract_legacy_json.sql`, `build_corpus_md.js` — app-120/app-119 extraction.
- `app128_tool_inventory.sql`, `app128_tool_compact_run.sql`, `app128_package_specs.sql` — app-128 report/package extraction.
- `inspect_xlsx.js` — read-only XLSX extraction used to inspect the two workbooks.

When regenerating, review the output as a new version rather than replacing the reviewed baseline.


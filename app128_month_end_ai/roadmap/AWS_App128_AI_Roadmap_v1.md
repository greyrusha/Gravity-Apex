# App 115/128 on AWS — AI Month-End Control Tower: Roadmap v1

**Date:** 2026-12-06 · **Status:** draft for review · Nothing in this roadmap has been built or deployed.

## 1. Goal

App 115 on AWS becomes a complete, AI-enabled Month-End Control Tower for the close procedure defined in the two Excel workbooks. It covers every close step, module gate and blocker in them. App 128 is where it's built and tested first. App 115 is updated only once 128 passes acceptance.

| Decision | Choice |
|---|---|
| Where to build | App 128 first. App 115 stays the baseline until promotion. |
| Scope | The two workbooks only (Period Close Blockers, Period Close Sequence). Payroll is out. **Fixed Assets and Purchasing are in. Cash Management is out for now** (decided 2026-12-06): close step 9 and the CE gate show N/A, never Green. **INV-05 (ICP/PII pending cost adjustments) is N/A:** Terex doesn't use ICP/PII costing. **The master item org (000) and the item validation orgs (299, 595, 592) are excluded** from the inventory close. |
| Requirements authority | **The Excel workbooks.** Where app 120 knowledge disagrees with them, the Excel rule wins *(decided 2026-12-06)*. Each conflict is logged, so it can be reviewed again later. |
| App 120 | A source of knowledge content only. Its AI runtime is not copied. The AI is designed around app 128's own reports. |
| AI provider | AWS Bedrock. The current HTTP 403 is fixed first. |
| Embedding model | `GL_ACCOUNTS.BGE_LARGE_EN_V15` (1024 dimensions). All content is re-embedded, and no Qwen vectors are reused. |
| Deployment | Claude runs the scripts through SQLcl, one script at a time and only after your approval. Each script has a pre-check, a post-check and a rollback. |

## 2. Starting point

| Asset | What it is |
|---|---|
| **Period Close Blockers.xlsx** | 52 close events in 9 areas: AP 11, AR 6, Inventory/Costing 8, Fixed Assets 5, Purchasing 5, Cash Management 3, GL 5, Subledger-to-GL recon 5, Close Process 4. Each event is Blocker, Review or Not Assessed, and names its source Blitz report. |
| **Period Close Sequence.xlsx** | 16 ordered close steps, 9 module gates with exit criteria, scope inputs (ledger, period, OUs, inventory orgs, FA book, bank accounts) and thresholds (PO $1,000 / 30 days / $100; reconciliation materiality 0). |
| **App 120 knowledge** (`App120_Knowledge_Corpus.md`) | 57 published items. 26 are tool descriptions, originally from app 119. 22 are curated policies, and 9 are month-end rules. Each item is one short chunk. **They cover only GL, AP and AR**, plus AP/AR-to-GL reconciliation. |
| **App 128 reports** (`AWS_App128_Report_Tool_Map.md`) | 23 report capabilities on pages 1, 10–11, 20–24, 30–34, 41–42, 60–62 and 70–75. *Taken from the earlier extraction and not yet re-tested.* |
| **Blitz SQL candidates** (`blitz-excel-skill-reports\sql\`) | Exact or likely SQL matches for 16 Excel source reports, and possible matches for 3 more. None of this SQL has been run yet. |
| **AI layer in 128** | Pages 50 and 96–99 exist, but the packages behind them (`XXME_AI_CHAT_PKG`, `XXME_AI_EXEC_CONTEXT_PKG`, `XXME_AI_KM_PKG`) aren't in `GL_ACCOUNTS`. There are no APEX AI agents, tools or RAG sources, and Bedrock returns 403. |

## 3. What reading app 120 against the Excel files shows

App 120's knowledge can't be loaded as it is. Six of its rules contradict the Excel workbooks:

| # | App 120 says | Excel says | Action |
|---|---|---|---|
| C1 | Never use RED/AMBER/GREEN labels (items 224, 225). | Red / Amber / Green / Not Assessed per module is the core rule. | **Revise** both items |
| C2 | Cost Management is outside the close result; send the user to page 41 (items 6, 226, 231). | Inventory/Costing is a full module gate, assessed per org (step 6). | **Revise** all three |
| C3 | Due unposted GL journals are only a review backlog (items 4, 14, 225, 43). | GL-02: unposted journals for the period are a **Blocker**. | **Revise** |
| C4 | AP holds and AR unapplied receipts are reference only and kept out of readiness (items 3, 227, 17, 18). | AP-R02 (holds with Accounting Allowed = No) and AR-R01 (unapplied receipts) are **Review** items and can make a module Amber. | **Revise** |
| C5 | AP/AR events are split into RED and AMBER (items 5, 13, 16, 22). | AP-01..04 and AR-01/03: unaccounted, untransferred and unprocessed events are all **Blockers**. | **Revise / retire** |
| C6 | No "Not Assessed" status, only "missing is not zero". | A missing report, data or access means **Not Assessed, never Green**. | **Add** as a new policy |

It also has duplicates and stale items:
- Items 1–10 are older versions of items 221–232.
- Four tool descriptions are word-for-word repeats: the v1/v2 pairs for AP aging, AP snapshot scope, AP supplier detail and AP-GL recon.
- The AR V2 tools are superseded by V3 (item 37).
- Item 223 routes questions to `get_ap_readiness` / `get_ar_readiness`, which aren't among the 26 tools.

**What carries over almost unchanged:** evidence discipline (no invented facts; numbers come only from tools), currency rules, snapshot versus current state, plain accounting language, no ranking across modules, and the exact reconciliation totals and formulas. The formulas only carry over once checked against the 128 packages.

**What is entirely new:** Inventory/Costing, Fixed Assets, Purchasing, Cash Management (out of scope for now), the close-process monitor, the GL trial balance / suspense check, subledger-to-GL materiality and the 16-step sequence. App 120 has no knowledge for any of these.

## 4. Roadmap at a glance

| Phase | Delivers | DB changes | Can start |
|---|---|---|---|
| **1. Knowledge baseline** | Curated corpus v2: Excel rules, app 120 policies after revision, app-128 tool descriptions | None | Now |
| **2. Report mapping** | Every Excel source report mapped to app 128 with a tested status | None (read-only tests) | Now |
| **3. Bedrock fix** | A working call from app 128 to Bedrock | APEX credential only, plus AWS IAM | Now (needs AWS admin) |
| **4. Knowledge store** | Corpus embedded with BGE in `GL_ACCOUNTS`, plus retrieval tests, **and the Knowledge Manager pages 96–99 for review, edit, test and publish** (pulled forward from phase 5 on 2026-12-06) | New tables, package, 4 APEX pages | After 1. Handed off: `AGENT_HANDOFF_App128_KB_Build_v1.md` |
| **5. AI runtime and tools** | Working AI chat in 128: covered reports as tools, knowledge search, status logic | Packages, APEX AI setup | After 2, 3, 4 |
| **6. Gap builds** | Missing reports built in 4 waves, each added as a tool when done | Packages and pages | Wave 1 after 2 |
| **7. Acceptance and promotion** | Full close test in 128, then 128 promoted to 115 | App import | After 5 and the blocker waves |

Phases 1, 2 and 3 run in parallel now. Phases 4 and 6 (wave 1) follow. Phase 5 starts with the covered reports, and each new report from phase 6 joins as it's finished.

## 5. Phase 1: Knowledge baseline (no DB changes)

1. **Excel rules to knowledge items.** Create one item per close event (52), close step (16) and module gate (9). Add one for scope inputs and one for thresholds. Each item keeps its Excel ID (AP-01, GL-04, …), module, class, source report and remediation. The three Cash Management events stay in the corpus, marked out of scope, so the AI says Cash Management isn't part of this close instead of guessing.
2. **App 120 sort.** Mark each of the 57 items keep, revise or retire, using section 3. Expected result: about 12–15 policies kept or revised, duplicates retired, and all 26 tool descriptions retired. They're replaced by step 3.
3. **App-128 tool descriptions.** Write one per app-128 report, based on its package: what it returns, scope, parameters, freshness field, and what it means when it's empty or fails (Not Assessed). The 26 app-120 descriptions serve only as a checklist so nothing is lost.
4. **Global policies.** RAG / Not Assessed, numbers only from tools, exact totals, per-module scope (FA per book, INV per org, CE per bank account), payroll excluded.

**Deliverable:** `AWS_App128_Knowledge_Corpus_v2.md` and `.json`. These are new files, so the current ones aren't touched. **Done when:** you sign off the corpus.

## 6. Phase 2: Report mapping (Excel to app 128)

> **Update 2026-12-06:** phase 2 has been done. `AWS_App128_Coverage_Matrix_v1.md` / `.json` holds the tested status for each of the 52 Excel events and replaces the initial table below. Phase 1's output is `AWS_App128_Knowledge_Corpus_v2.md` / `.json`.

Initial mapping, kept for reference (the coverage matrix replaces it):

| Excel source report | Excel IDs | App 128 today | Initial status | Blitz SQL |
|---|---|---|---|---|
| AP Period Close Exceptions | AP-01..07, AP-R01 | p20 Payables Exceptions | **Partial**: check each exception type | none |
| AP Invoice on Hold | AP-R02 | p21 AP Active Holds | **Partial**: needs Accounting Allowed = No + period-end filter | exact |
| AP Trial Balance | AP-R03, REC-01 | p22 AP TB, p24 AP/GL recon | Covered (verify) | exact |
| AR Unaccounted Transaction Sweep | AR-01, AR-03 | p30 Receivables Exceptions | **Partial**: incomplete transactions not confirmed | none |
| AR Autoinvoice Interface | AR-02 | none | **Missing** | ADG version ready |
| AR (Aging) to GL Reconciliation | AR-04, REC-02 | p32–34 AR open balance + AR/GL recon | Covered (verify): 128 method differs from Blitz | none |
| AR unapplied receipts | AR-R01 | p31 AR Unapplied | Covered (verify) | — |
| CAC Accounting Period Status | AP-NS, AR-NS, INV-NS, PO-R01 | p60 Period Status Matrix | **Partial**: confirm AP/AR/PO periods, not only INV | exact |
| INV Period Close Pending Transactions | INV-01 | p61–62 Pending Transactions | Covered (verify) | likely |
| CAC Missing WIP Accounting Transactions | INV-02 | p41–42 SLA (possible) | **Partial**: not proven equivalent | possible |
| CAC Missing Receiving Accounting Transactions | INV-03 | p41–42 SLA (possible) | **Partial**: not proven equivalent | possible |
| CAC Inventory Pending Cost Adjustment | INV-04 | none | **Missing** | none |
| CAC ICP PII WIP Pending Cost Adjustment | INV-05 | none | *N/A: ICP/PII costing not used* | none |
| CST Uninvoiced Receipts | PO-02, INV-R01 | none | **Missing** | exact |
| CST AP and PO Accrual Reconciliation | PO-01, PO-03, INV-R01 | none | **Missing** | exact |
| CST Period Close Subinventory Value | INV-R02, REC-03 | p73 Inventory GL recon | Covered (verify) | exact |
| FA Unposted Mass Additions | FA-01, FA-NS | p71 FA Close Status (maybe) | **Unconfirmed** | none |
| FA Depreciation by period | FA-02 | none confirmed | **Missing** | none (Reserve is not equivalent) |
| FA Journal Entry Reserve Ledger | FA-03, REC-04 | p72 FA→SLA→GL bridge | Covered (verify) | exact |
| PO Headers and Lines | PO-R02 | none | **Missing** (review only) | exact |
| CE Transactions Available for Reconciliation | CE-01 | none | *Out of scope for now* | exact |
| CE General Ledger Reconciliation | CE-02 | none | *Out of scope for now* | exact |
| CE Bank Statement and Reconciliation | CE-R01 | none | *Out of scope for now* | exact |
| GL Period Status | GL-01 | p60, p10 | **Partial**: confirm subledger period statuses | possible |
| GL Journals / Journal Import | GL-02, GL-03 | p10 GL Readiness, p11 Unposted Journals | Covered (verify) | exact |
| GL Trial Balance - Detail | GL-04 (+ GL side of REC) | none standalone | **Missing** | exact |
| Translation / revaluation check | GL-R01 | p70 revaluations | **Partial** | — |
| FND Concurrent Requests | CP-01, CP-02, CP-R01, CP-R02 | p70 Process Monitor (Create Accounting, revaluation, reversals only) | **Partial** | exact |
| Control-account mapping | REC-NS | none | **Missing**: needs design | — |

So far, out of 29 rows: 7 covered (to verify), 10 partial or unconfirmed, 8 missing, 3 Cash Management rows out of scope for now, and 1 N/A (INV-05).

**Deliverable:** `AWS_App128_Coverage_Matrix_v1.md` and `.json`, with the test evidence for each row (query, row count, timing). **Done when:** every Excel ID has a tested status.

## 7. Phase 3: Bedrock fix

- **AWS side** (owner: your AWS admin): the credential's user or role has `bedrock:InvokeModel` on the model, model access is enabled in that region, and the region matches the APEX setting.
- **APEX side:** check the AI service and web credential in the 128 workspace. Names only; no secrets get copied.
- **Done when:** a test prompt from app 128 gets a response, and it's logged on page 75.

## 8. Phase 4: Knowledge store in GL_ACCOUNTS (BGE)

- **Tables** (new, versioned): knowledge items (source, module, Excel IDs, version, status); chunks (text, `VECTOR(1024, FLOAT32)`, model, corpus version, active flag); retrieval tests and results.
- **Chunking:** one item per chunk. Every app 120 item and Excel row is already short. BGE-large reads at most 512 tokens, so cap chunks at about 400 tokens. Longer items are split with overlap.
- **Embedding:** `VECTOR_EMBEDDING(GL_ACCOUNTS.BGE_LARGE_EN_V15 USING text AS data)`. Make a warm-up call first, because the first call takes about 54 seconds.
- **Search:** top-k by cosine distance, with a module filter. The corpus will be a few hundred chunks, so exact search is enough and no vector index is needed at first.
- **Tests:** review the 77 existing tests. Add tests for each conflict C1–C6, for Not Assessed, for payroll being out of scope, and for "number" questions, which must go to a tool rather than to knowledge.
- **Done when:** the tests pass and the new corpus version is switched to active. It's loaded inactive until then.

## 9. Phase 5: AI runtime and tools in app 128

1. **Choose the runtime.** Either APEX built-in AI (agents, tools, RAG sources), if the AWS APEX version supports it, or custom PL/SQL behind pages 50 and 96–99. This is decided after checking the APEX version.
2. **Tools.** Each report marked Covered in phase 2 becomes a tool. Each tool returns ledger, period, scope and a freshness timestamp, and on missing access or data it returns Not Assessed. One extra tool searches the knowledge base.
3. **Status logic in PL/SQL, not in the AI.** Module Red/Amber/Green/Not Assessed and the 16-step status are computed from tool results using the Excel rules. The AI explains the status but never decides it.
4. **Knowledge Manager.** ~~Pages 96–99 point at the new knowledge tables.~~ Moved to phase 4 (decided 2026-12-06); see `AGENT_HANDOFF_App128_KB_Build_v1.md`.
5. **Done when:** the chat answers the acceptance scenarios correctly for the covered scope.

## 10. Phase 6: Gap builds (development route)

Each item is built as a package and page in 128, follows the EBS query rules (`apps.` + `@ADG`, `DRIVING_SITE`, comma joins, no `WITH`+`MATERIALIZE`), and is tested read-only against ADG for 1003, 5001 and 10001. It's then added as a tool and a knowledge item. Until an item is built, its tool returns **Not Assessed**.

| Wave | Items | Why this order |
|---|---|---|
| **1: blockers with SQL ready** | AR AutoInvoice (AR-02); GL Trial Balance / suspense (GL-04); close-process health on p70 (CP-01/02, R01/R02) | Blockers with working SQL; fastest to close the gaps |
| **2: new module area with SQL** | Purchasing accrual + uninvoiced receipts (PO-01..03, INV-R01); open POs (PO-R02, review only) | A whole module is missing; SQL exists |
| **3: complete the partials** | AP exception types on p20 (AP-01..07); AR sweep + incomplete transactions (AR-01/03); AP holds Accounting Allowed = No (AP-R02); period status for all applications (NS rows, GL-01); missing WIP/receiving accounting (INV-02/03) | Extend reports that already exist |
| **4: build from scratch** | FA mass additions (FA-01); FA depreciation run status (FA-02); pending inventory cost adjustments (INV-04); control-account mapping and materiality setup (REC-NS) | No SQL source; needs design |
| *Deferred* | Cash Management (CE-01, CE-02, CE-R01) | Out of scope for now. The SQL exists, so it can become a later wave. |

## 11. Phase 7: Acceptance and promotion

- Run the 16-step close sequence in app 128 for one period across ledgers 1003, 5001 and 10001.
- Scenarios: a missing report gives Not Assessed; a stale snapshot; an inaccessible inventory org; multi-currency; a payroll question; a number question goes to a tool; each conflict C1–C6 is answered by the Excel rule.
- Promote 128 to 115: export 128, back up 115, import, then rerun the smoke tests.

## 12. Decisions needed

| Decision | Needed by |
|---|---|
| ~~Excel wins over app 120 on conflicts C1–C6~~ **Decided 2026-12-06: Excel wins.** Conflicts C1–C6 stay on a review log, to be revisited later. | Done |
| ~~Are FA, Purchasing and Cash Management in scope?~~ **Decided 2026-12-06: FA and Purchasing in; Cash Management out for now.** | Done |
| ~~Does ICP PII costing apply (INV-05)?~~ **Decided 2026-12-06: no. INV-05 is N/A.** | Done |
| Reconciliation materiality per module (default 0) | Phase 6, wave 4 |
| APEX built-in AI versus custom PL/SQL runtime | Phase 5 |
| ~~Who in AWS fixes the Bedrock IAM permissions~~ **Decided 2026-12-06: your AWS admin.** | Done |

## 13. Sources used

Paths are relative to `C:\dev\gravity-apex\app128_month_end_ai\`. The work moved there from `C:\Ergo` on 2026-12-06.

- `requirements\Period Close Blockers.xlsx`, `requirements\Period Close Sequence.xlsx` (read in full)
- `reference\App120_Knowledge_Corpus.md` (all 57 items read)
- `reference\AWS_App128_Report_Tool_Map.md`, `reference\AWS_App128_Missing_Reports.md`, `handoffs\AGENT_HANDOFF_App128_Knowledge_Review.md`
- `reference\blitz-excel-skill-reports\reports_available.csv`, `reports_not_found_in_DTRXI4.csv`, `sql\`

The app-128 coverage in section 6 comes from the earlier extraction; phase 2 re-tested it (`phase2_mapping\AWS_App128_Coverage_Matrix_v1.md`).

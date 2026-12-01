# App 115 — Wave 4 AI, RAG & ONNX Scoping and Architecture

**Date:** 2026-11-23  
**Status:** Architecture Locked & Browser `PDF.js` POC Verified on `APEXQ_AWS` — Pending ONNX Schema & Controller Playbook Review  
**Related Docs:** [APP115_WAVE3_BACKLOG_AND_DESIGN.md](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/APP115_WAVE3_BACKLOG_AND_DESIGN.md) · [TEREX_MONTH_END_AI_PLAYBOOK.md](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/TEREX_MONTH_END_AI_PLAYBOOK.md) · [TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.xml](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.xml) · [TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.csv](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.csv)

---

## 1. Environment & Reference Context

| Role | Connection / Workspace | Database & APEX Version | Applications | Notes |
|---|---|---|---|---|
| **Local Reference Lab** | `26AI` (`azdsspw1101t.terex.local:1521/freepdb1`), workspace `TMSAI` | Oracle AI Database `23.26.2.0.0`, APEX `26.2.0` (`2026.04.07`) | **App `119`** (*TMS Month End Control Tower - Vector RAG Lab*, `32` pages, updated `17-OCT-26`)<br>**App `120`** (*TMS Month End Control Tower - Universal AI Working Copy*, `32` pages, updated `07-OCT-26`) | Foundational POC apps containing APEX 26.2 AI Agents, RAG/KM workflows, and `XXME_AI_*` PL/SQL packages. |
| **AWS Target** | `APEXQ_AWS` (`QTRXAPX`), workspace `GL_ACCOUNTS` | Oracle AI Database `23.26.1.0.0`, APEX `26.2.0` (`2026.04.07`) | **App `115`** (*TMS GBS Control Tower*, Live, `32` pages)<br>**App `128`** (*TMS GBS Control Tower Enhancements*, Working Copy, `34` pages incl. `Page 73` & POC `Page 88`) | EBS 12.2 Active Data Guard via `@ADG` → `PTRXI` (read-only). Wave 3 complete; `FEATURE_AI` build option currently `Exclude`; `AWS Bedrock GPT-6.1 Sol` active in workspace. |

---

## 2. Executive Recommendation

**Take the domain intelligence, accounting guardrails, tool contract shape, and Page 50 UX patterns from local App `120` — rebuild the AI infrastructure, agent configuration, and RAG/vector layer cleanly from scratch for App `115` with a separate ONNX schema inside the `GL_ACCOUNTS` workspace.**

Do **not** lift-and-shift App `120`'s `XXME_AI_*` PL/SQL packages or its cloned agent/tool setup:
1. **8× Agent & Tool Duplication:** App `120` clones the same agent **8 times** (`19` tools × `8` agents = `152` tool definitions) solely for multi-LLM shootout benchmarking.
2. **Hardcoded `APP_ID` Gates:** `XXME_AI_RAG_PKG` checks `APP_ID = 119`; `XXME_AI_KM_RETRIEVAL_V2_PKG` checks `APP_ID = 120` and `b.app_id = 120`; `XXME_AI_CLOSE_PREP_V1_PKG` restricts execution to `p_app_id = 120`; App `120` Page `1` calls `enqueue(120, ...)`; and readiness tool SQL hardcodes `where app_id = 120`.
3. **Hardcoded Local HTTP Embedding Stack:** `XXME_AI_RAG_CONFIG` points `VECTOR_PROVIDER_STATIC_ID` to `'month-end-qwen3-embeddings'` (`http://127.0.0.1:11436/v1/embeddings`, model `qwen3-embedding-0.6b`). `XXME_AI_KM_PKG` hardcodes `'month-end-qwen3-embeddings'`, `c_embedding_model = 'qwen3-embedding-0.6b'`, column `embedding_qwen3`, and `1024`-dimension assertions (`vector_dimension_count(...) = 1024`), and its package body is currently `INVALID` on `26AI`.
4. **Dual-Stack Context Overlap:** Page `50` still runs the older `XXME_AI_EXEC_CONTEXT_PKG` AJAX session snapshot (`LOAD_EXEC_CONTEXT` → `P50_EXEC_CLOSE_SNAPSHOT`) alongside App `120`'s newer `XXME_AI_CLOSE_PREP_V1_PKG` background `DBMS_SCHEDULER` cache tables (`XXME_AI_*_READY_CACHE_V1`).
5. **Security / Auth Model Drift:** App `119`/`120` guard admin pages (`92–95`, plus write operations on `97–99`) with `'POC Administrator'`, whereas AWS Apps `115` and `128` standardized on `EBS Credentials` and `TMS Application Access` (`xx_tms_security_pkg.can_access(:APP_USER, :APP_ID)`) managed via App `400` (*TMS Administration Console*).

---

## 3. Reference Baseline: Local Apps 119 vs. 120 (`26AI` / `TMSAI`)

### 3.1 Architecture Comparison

| Dimension | App `119` (`Vector RAG Lab`) | App `120` (`Universal AI Working Copy`) |
|---|---|---|
| **System Prompt Style** | Explicit `RED`/`AMBER`/`GREEN` severity & close-blocker classification rules; calls `get_month_end_business_rules`. | Provider-neutral, plain accounting language; explicitly forbids `RED`/`AMBER`/`GREEN`/`INFORMATIONAL`/`ACTIONABLE` labels. |
| **Readiness / Executive Data Source** | Live package calls (`xxme_gl_summary_pkg`, `xxme_ap_ar_detail_pkg`) + Page `50` session collection (`P50_EXEC_CLOSE_SNAPSHOT`). | Pre-computed DB cache (`XXME_AI_CLOSE_PREP_V1_PKG` enqueued on Page `1` → `XXME_AI_*_READY_CACHE_V1`). |
| **RAG / Knowledge Retrieval** | `xxme_ai_rag_pkg.retrieve_context` over `XXME_AI_KNOWLEDGE_CHUNKS` (`RAG_V1`, gated to `APP_ID = 119`). | `xxme_ai_km_retrieval_v2_pkg.retrieve_context` over governed Knowledge Manager tables (`XXME_AI_KM_*`, gated to `APP_ID = 120`). |
| **AI Tool Count** | **29 tools** per agent (includes legacy v1 AP/AR tools, combined `get_ap_ar_readiness`, `get_month_end_business_rules`, and helper rule prompts). | **19 tools** per agent (cleaned up to v2/v3 AP/AR tools, split `get_ap_readiness` + `get_ar_readiness`, governed KM V2 retrieval). |

### 3.2 Dedicated AI Pages & Cross-Page Touchpoints (Present in Both `119` & `120`)

| Page | Name | Mode | Auth (in `119`/`120`) | Purpose |
|---:|---|---|---|---|
| **50** | `AI Month-End Analyst` | Normal | *(none)* | Main chat UI (`Ask the Month-End Analyst`, `Conversation History`, `AI Context`, `AR Snapshot Context`). Runs `Normalize AI Context`, `Isolate AI Conversation Scope` (`P50_AI_SCOPE_STATE`), `LOAD_EXEC_CONTEXT`, and 2-stage DA chat (`xxme_ai_chat_pkg.add_question` → spinner → `generate_answer`). |
| **92** | `AI Conversation Review` | Normal | `POC Administrator` | Filters `XXME_AI_P50_BENCH_LOG` runs; validates and stages two exact-match runs into `XXME_AI_COMPARE_SELECTION`. |
| **93** | `AI Conversation Detail` | Modal Dialog | `POC Administrator` | Displays full detail for a single recorded run (`P93_RUN_ID`). |
| **94** | `AI Provider Comparison` | Modal Dialog | `POC Administrator` | Side-by-side comparison of two exact-match runs across AI providers from `XXME_AI_COMPARE_SELECTION`. |
| **95** | `Purge AI Conversation History` | Modal Dialog | `POC Administrator` | Previews and deletes `XXME_AI_P50_BENCH_LOG` rows by app + date range, logging purges to `XXME_AI_P50_PURGE_AUDIT`. |
| **96** | `AI Knowledge Manager` | Normal | *(none)* | Browse/filter effective knowledge (`XXME_AI_KM_EFFECTIVE_V`) and launch `Teach New Knowledge` (Page `97`). |
| **97** | `Knowledge Workspace` | Normal | *(none; write procs check `POC Administrator`)* | View effective knowledge, diff drafts, create/edit `DIRECT` or `GOVERNED_SOURCE` drafts, create source requests, or retire items via `XXME_AI_KM_PKG`. |
| **98** | `Knowledge Test and Publish` | Normal | *(none; procs check `POC Administrator`)* | Validate/chunk/embed candidate (`prepare_revision`), run & save top-K test evidence (`run_revision_test`), and publish (`publish_revision`). |
| **99** | `Knowledge History and Source Requests` | Normal | *(none; procs check `POC Administrator`)* | Revision history, persisted test evidence, audit timeline, rollback drafts (`create_rollback_draft`), and Oracle rule request approval/sync (`approve_source_request`, `apply_month_end_rule_request`). |

**Cross-Page AI Hooks:**
- **Application Item:** `G_AI_SERVICE_ID` (selected provider for the session).
- **Navigation Menu:** Links to Pages `50`, `92`, and `96`.
- **Page `1` (`Month End Dashboard`):** `P1_AI_SERVICE_ID` Select List + DA `Select AI Provider` (`:G_AI_SERVICE_ID := :P1_AI_SERVICE_ID; xxme_ai_chat_pkg.new_conversation;`). In App `120` only, process `Set Dashboard Database Source` also calls `xxme_ai_close_prep_v1_pkg.enqueue(120, :G_DB_LINK, :P1_PERIOD_NAME, ...)`.
- **Contextual AP/AR Launch Buttons (open Page `50` with snapshot scope):** Pages `22` (`ANALYZE_WITH_AI`), `23` (`ANALYZE_AGING_WITH_AI`), `24` (`ANALYZE_RECON_WITH_AI`), `32` (`AR_AI_ANALYST`), `33` (`ANALYZE_AGING_AI`), `34` (`ANALYZE_RECON_AI`).
- **App `119` Remnant:** Page `42` carries an extra hidden item `P42_AI_RESPONSE` (absent in App `120`).

### 3.3 APEX 26.2 Shared AI Components (`TMSAI` Workspace)

- **Workspace Generative AI Services (`APEX_WORKSPACE_AI_SERVICES` — 9 defined, 7 actively mapped):** `OpenAI` (`gpt-5.6-sol`, builder/default), `Claude` (`claude-sonnet-5`), `Gemini` (`gemini-3.5-flash`), `DeepSeek` (`deepseek-flash`), `Personal OCIGenAI` (`cohere.command-a-03-2025`), `Local LLM` (`gemma-4-31b-it-qat`), `MLX Local` (`Qwen3.8-Flash-Next-MLX-Serve-mixed-4-8bit`), plus 2 sample EBA services (`EBA_GENAI_OCI`, `EBA_GENAI_OPENAI`).
- **Workspace Vector Providers (`APEX_WORKSPACE_VECTOR_PROVIDER` — 5 defined):** `month-end-qwen3-embeddings` (`qwen3-embedding-0.6b` at `http://127.0.0.1:11436/v1/embeddings`, active in `XXME_AI_RAG_CONFIG`), `month-end-embeddings` (`embeddinggemma` at `127.0.0.1:11435`), `month-end-qwen3-4b-embeddings` (`qwen3-embedding-4b` at `127.0.0.1:11437`), plus 2 sample EBA providers (`EBA_VECTOR_OCI`, `EBA_VECTOR_OPENAI`).
- **Application AI Agents (`APEX_APPL_AI_AGENTS`):** 8 identical static IDs in both apps (`month-end-analyst` plus `-claude`, `-deepseek`, `-gemini`, `-local-llm`, `-mlx-local`, `-oci`, `-openai`), dynamically selected in `XXME_AI_CHAT_PKG` from `G_AI_SERVICE_ID`.
- **AI Agent Tools (`APEX_APPL_AI_AGENT_TOOLS`):**
  - *Prompt Context (`AUGMENT_SYSTEM_PROMPT`):* `get_close_scope`, `retrieve_month_end_knowledge` (`119`: `xxme_ai_rag_pkg`; `120`: `xxme_ai_km_retrieval_v2_pkg`), conditional `get_ap_snapshot_scope_v2` & `get_ar_snapshot_scope_v2` (`119` also adds `get_ap_snapshot_scope`, `get_ar_reconciliation_bucket_rules_v3`, `reconciliation_total_selection_rules_v1`).
  - *On-Demand Readiness & Rules:* `get_executive_close_summary` (`119`: `P50_EXEC_CLOSE_SNAPSHOT`; `120`: `XXME_AI_*_READY_CACHE_V1`), `get_gl_readiness` (`119`: live `xxme_gl_summary_pkg`; `120`: `xxme_ai_gl_ready_cache_v1`), `get_ap_ar_readiness` (`119` only) vs. `get_ap_readiness` & `get_ar_readiness` (`120` only), `get_month_end_business_rules` (`119` only).
  - *On-Demand Current Ops:* `get_current_ap_holds`, `get_current_ar_unapplied`.
  - *On-Demand AP/AR Snapshots & Reconciliations:* `get_ap_aging_summary_v2`, `get_ap_supplier_detail_v2`, `get_ap_gl_reconciliation_v2`, `get_ap_gl_reconciliation_cache_v2`, `get_ap_reconciliation_exact_summary_v1`, `get_ar_aging_summary_v2`, `get_ar_customer_detail_v2`, `get_ar_gl_reconciliation_v3`, `get_ar_gl_reconciliation_cache_v3`, `get_ar_reconciliation_exact_summary_v1` (plus 5 legacy v1/v2 AP/AR tools present in `119` only).

### 3.4 Backing `TMSAI` Database Objects

- **Packages:** `XXME_AI_CHAT_PKG` (`VALID`), `XXME_AI_EXEC_CONTEXT_PKG` (`VALID`), `XXME_AI_RAG_PKG` (`VALID`), `XXME_AI_KM_RETRIEVAL_V2_PKG` (`VALID`), `XXME_AI_CLOSE_PREP_V1_PKG` (`VALID`), `XXME_AI_KM_PKG` (`INVALID`), plus lab/eval packages `XXME_AI_RAG_QWEN3_EVAL_PKG`, `XXME_AI_RAG_QWEN3_4B_EVAL_PKG`, `XXME_AI_RAG_SMOKE_PKG` (all `INVALID`).
- **Tables & Views:**
  - *Chat / Benchmark / Audit:* `XXME_AI_P50_BENCH_LOG`, `XXME_AI_P50_PURGE_AUDIT`, `XXME_AI_P50_RAG_TRACE`, `XXME_AI_P50_BENCHMARK_V`.
  - *RAG V1 & Rules:* `XXME_AI_RAG_CONFIG`, `XXME_AI_KNOWLEDGE_CHUNKS`, `XXME_AI_MONTH_END_RULES`, `XXME_AI_MONTH_END_RULES_V`, `XXME_AI_RAG_SMOKE_RESULT`, `XXME_AI_RAG_VECTOR_EVAL`.
  - *Knowledge Manager V2:* `XXME_AI_KM_SOURCES`, `XXME_AI_KM_ITEMS`, `XXME_AI_KM_REVISIONS`, `XXME_AI_KM_CHUNKS`, `XXME_AI_KM_TESTS`, `XXME_AI_KM_EVENTS`, `XXME_AI_KM_SOURCE_REQUESTS`, `XXME_AI_KM_BINDINGS_V1`, `XXME_AI_KM_RULE_MIGRATION_V1`, `XXME_AI_KM_EFFECTIVE_V`.
  - *Close-Prep Cache V1 (`120`):* `XXME_AI_CLOSE_PREP_REQUESTS_V1`, `XXME_AI_CLOSE_SCOPE_CACHE_V1`, `XXME_AI_GL_READY_CACHE_V1`, `XXME_AI_AP_READY_CACHE_V1`, `XXME_AI_AR_READY_CACHE_V1`, `XXME_AI_CLOSE_PREP_STATUS_V1`.

---

## 4. Current State of AWS App 115 / App 128 (`APEXQ_AWS` / `GL_ACCOUNTS`)

1. **Post–Wave 3 Operational Foundation:**
   - Security and user provisioning use central `EBS Credentials` (`xx_tms_security_pkg.authenticate_ebs`), `TMS Application Access` (`xx_tms_security_pkg.can_access(:APP_USER, :APP_ID)`), and App `400` (*TMS Administration Console*).
   - All live dashboards/reports run via tuned PL/SQL packages over `@ADG` or local MVs/snapshots (`XXME_DASHBOARD_PKG`, `XXME_AR_RECON_V2_PKG`, `XX_AP_TRIAL_BALANCE_PKG`, `XXME_PERIOD_STATUS_PKG`, `XXME_INV_PENDING_UI_PKG`, `XXME_PROCESS_MONITOR_PKG`, `XXME_FA_CLOSE_PKG`, `XXME_DB_SOURCE_PKG`, `XXME_GL_SUMMARY_PKG`, `XXME_AP_AR_DETAIL_PKG`, `XXME_AP_AR_KPI_PKG`, `XXME_SLA_SUMMARY_PKG`), with `0` inline `@ADG` SQL in APEX pages/LOVs, shared LOVs (`TMS_APPROVED_LEDGERS`, `TMS_CLOSE_PERIODS`), `Value Protected` hidden items, portable `TMS_SET_APPEARANCE`, and `Page 73` (*Inventory Reconciliation*) kept exclusive to Working Copy App `128`.
2. **Disabled POC-120 UI Shells Already in App `115` & App `128`:**
   - Both apps already contain `Pages 50` and `92–99` (with `TMS Application Access` auth scheme), AP/AR launch hooks on Pages `22–24` and `32–34`, and `Interactive Report AI Notice` regions (`Pages 11, 20, 22–24, 30, 32–34, 41, 42, 61`) gated behind `Build Option: FEATURE_AI = Exclude` (*"AWS POC 120 phase 1: AI pages, controls, and background preparation are installed but disabled"*).
   - Wave 3 Item 10 also cleaned up stale template references on `Pages 98–99` (`@/optional-floating`).
3. **Zero Production AI Agent Deployment Yet (Parked `Page 88` Browser `PDF.js` POC in App `128`):**
   - **Active Workspace AI Service (`APEXQ_AWS`):** `AWS Bedrock GPT-6.1 Sol` (`aws-bedrock-gpt-6-1-sol`, endpoint `https://bedrock-runtime.us-east-1.amazonaws.com/openai/v1`, `GENERIC_OPENAI` / `RESPONSES` API, model `us.openai.gpt-6.1-sol`, `IS_DEFAULT_FOR_NEW_APPS = Yes`).
   - **Verified AWS DB Capabilities (`23.26.1.0.0`):** `JAVAVM` (`Java 11.0.30` / `SYS.DBMS_JAVA`), `DBMS_VECTOR`, `CTXSYS.DBMS_VECTOR_CHAIN`, and `APEX_ZIP` are installed, `VALID`, and executable by `GL_ACCOUNTS` (`SYS.DBMS_MLE` is `VALID` in `SYS`, without schema grants to `GL_ACCOUNTS`).
   - **Operational App `115` AI Status:** `GL_ACCOUNTS@APEXQ_AWS` currently has **zero** `XXME_AI_*` objects and **zero** APEX AI Agents or Vector Providers attached to App `115` (`32` pages, untouched).
   - **Parked `PDF.js` POC in Working Copy App `128` (`34` pages):** **Page `88`** (`PDF Page Extraction POC`, alias `PDF-PAGE-EXTRACTION-POC`, `TMS Application Access`), local static files `pdfjs/pdf.min.js` (`352,645` bytes) + `pdfjs/pdf.worker.min.js` (`1,375,838` bytes), isolated tables `XXPDF_POC_DOCS` / `XXPDF_POC_PAGES` / `XXPDF_POC_CHUNKS`, `XXPDF_POC_PKG`, and clean teardown script [xxpdf_poc_drop.sql](file:///c:/Dev/Gravity-Apex/aws-tms-auth/sql/xxpdf_poc_drop.sql).

---

## 5. App 115 Wave 4: Reuse vs. Rebuild vs. Drop Matrix

| Area | Decision | Rationale & Target Design for App `115` |
|---|---|---|
| **Page 50 UX & Contextual Hooks (`22–24, 32–34`)** | **Reuse & Refactor in Place** | Keep the Page `50` UI shell, suggested-question chips, `Normalize AI Context` (mutually exclusive AP vs. AR scope), and `Isolate AI Conversation Scope` (`P50_AI_SCOPE_STATE` session auto-reset). Remove the redundant `LOAD_EXEC_CONTEXT` (`XXME_AI_EXEC_CONTEXT_PKG`) AJAX snapshot loader and the multi-provider switcher (`G_AI_SERVICE_ID` / `P1_AI_SERVICE_ID`) unless multi-LLM selection is explicitly desired. |
| **System Prompt & Finance Guardrails** | **Reuse from App `120`** | Carry forward App `120`'s provider-neutral prompt rules: plain accounting language (no synthetic `RED`/`AMBER`/`GREEN`), `NULL`/`QUEUED`/`RUNNING`/`FAILED`/`UNAVAILABLE` ≠ zero, never sum entered amounts across currencies, exclude live AP holds / AR unapplied from close blockers unless requested, and force exact-summary tools for reconciliation totals. |
| **APEX 26.2 AI Agent & Tools** | **Rebuild Clean (1 Canonical Agent)** | Build **1 canonical AI Agent** (not 8 benchmark clones). Reuse App `120`'s 19-tool contract design (especially `get_*_reconciliation_exact_summary_v1` and session cache preferences over live queries), update tool SQL to target App `115`'s Wave 3 packages, and expand tool coverage to App `115`'s newer modules (`XXME_DASHBOARD_PKG`, `Page 60` Period Status, `Page 70` Process Monitor, `Pages 71–72` Fixed Assets, and later `Page 73` in App `128`). |
| **Close-Prep Background Cache (`XXME_AI_CLOSE_PREP_V1_PKG`)** | **Drop by Default (Re-evaluate Only if Needed)** | App `120` added the `DBMS_SCHEDULER` pre-warm queue to mask slow pre-Wave-3 `@ADG` queries. Wave 3's `XXME_DASHBOARD_PKG` and tuned `XXME_GL_SUMMARY_PKG` / `XXME_AP_AR_DETAIL_PKG` should be tested directly first; only introduce async caching if specific AI tool latency requires it. |
| **RAG / Vector Layer (`XXME_AI_RAG_PKG`, `XXME_AI_KM_PKG`, `XXME_AI_KM_RETRIEVAL_V2_PKG`)** | **Rebuild Clean for ONNX Schema** | Drop local HTTP endpoint, `qwen3` column/model coupling, `1024`-dim hardcoding, and `APP_ID` locks. Keep only App `120`'s **hybrid retrieval model**: deterministic mandatory rules injected first, followed by semantic top-K vector chunks (`VECTOR_DISTANCE(..., COSINE)`). |
| **Conversation Audit & Purge (`Pages 92–95`)** | **Simplify (`92, 93, 95` Only; Drop `94`)** | Replace `POC Administrator` checks with App `400` / `XX_TMS_SECURITY_PKG` admin authorization. Keep lightweight conversation audit (`92`, `93`) and audited purge (`95`); drop `Page 94` (`AI Provider Comparison`) unless multi-provider benchmarking is retained. |
| **Knowledge Manager (`Pages 96–99`)** | **Simplify for Phase 1** | Drop `GOVERNED_SOURCE` sync against non-existent `XXME_AI_MONTH_END_RULES`. Start with a lean 1–2 page admin workflow (curate → chunk/embed via ONNX → retrieval test → publish/retire, authorized via `XX_TMS_SECURITY_PKG`), adding full multi-version rollback/approval later only if needed. |

---

## 6. Separate ONNX Schema & Two-Track Knowledge Architecture (`GL_ACCOUNTS` Workspace)

Modeled directly on the proven **App `100` (`VISION_AI` / `AIPDB`)** reference design, hosting the ONNX model in a **separate dedicated schema** (e.g., `XXAI_ONNX`) inside the `GL_ACCOUNTS` workspace on `APEXQ_AWS` (`23.26.1.0.0`) provides clean isolation and workspace-wide reuse:

1. **Model Isolation & Shared Memory Weights (`BGE_LARGE_EN_V15`):**
   - Load **`BGE_LARGE_EN_V15`** (`1,024`-dimensional normalized `FLOAT32` vectors, with ONNX model weights shared in memory for concurrent inference) via `DBMS_VECTOR.LOAD_ONNX_MODEL` inside the dedicated ONNX schema so internal `DM$*` mining-model tables and model storage stay separated from `GL_ACCOUNTS` operational tables (`XXME_*`, `XX_TMS_*`, `XXINV128_*`, `CNV_*`).
   - All applications in the `GL_ACCOUNTS` workspace (`115`, `128`, `300`, `500`, `600`, `700`) can share one central embedding service without duplicating model storage.
2. **Asymmetric Query Wrapper (`EMBED_BGE_QUERY`) & `AUTHID DEFINER` API:**
   - Expose thin `AUTHID DEFINER` functions in the ONNX schema: `EMBED_BGE_PASSAGE(p_text IN CLOB) RETURN VECTOR` (embeds document passages without instruction prefix) and **`EMBED_BGE_QUERY(p_question IN CLOB) RETURN VECTOR`** (prepends BGE's retrieval instruction prefix to user questions before calling `VECTOR_EMBEDDING`).
   - Grant `EXECUTE` to `GL_ACCOUNTS`, and configure the APEX 26.2 Workspace Vector Provider using **`type: customPlsql`** calling `<ONNX_SCHEMA>.EMBED_BGE_QUERY` (rather than raw `databaseOnnxModel`, which would omit BGE's asymmetric query prefix).
   - Eliminates local sidecar dependencies (`127.0.0.1:11436`), HTTP round-trip latency, and external ACL/wallet configuration for embeddings.
3. **Model-Agnostic Storage in `GL_ACCOUNTS`:**
   - Store chunk vectors in a **generic `VECTOR` column** (e.g., `embedding_vec VECTOR(1024, FLOAT32)` or unconstrained `VECTOR`, never `embedding_qwen3`) alongside `embedding_model` and `embedding_dim` metadata so upgrading models later requires only a re-embed run, not DDL or PL/SQL rewrites.
4. **Hybrid Retrieval, Server-Side Citation Validation & Optional 26ai `ANNOTATIONS`:**
   - Preserve App `120`'s finance safety order and combine it with App `100`'s hybrid ranking: inject mandatory close rules deterministically first, then rank unstructured chunks via **BGE cosine similarity (`VECTOR_DISTANCE(..., COSINE)`) + Oracle Text keyword ranking + exact EBS identifier priority**.
   - Validate all returned citation IDs and numeric fact IDs server-side against the bounded evidence packet supplied for each request, and retain audit traces in `GL_ACCOUNTS`.
   - Complement RAG knowledge chunks with Oracle 26ai `ANNOTATIONS (ai_context ...)` on local snapshot/MV tables (`XX_AP_TRIAL_BALANCE_SNAP`, `XXME_AR_RECON_V2_SNAP`, `XXINV128_ORG_PERIOD_MV`, etc.) if natural-language / Select AI table querying is added later.

### 6.5 Proven Two-Track Ingestion & Live Browser `PDF.js` POC Benchmark

App `100` (`VISION_AI`) demonstrated via its live Receivables manual probe that `DBMS_VECTOR_CHAIN.UTL_TO_TEXT` flattens PDFs into a single CLOB (~`2.2M` chars with **zero form-feed separators** and unmappable positioned HTML) and therefore **cannot** open original PDFs reliably at physical `#page=N` citations. While App `100` solved that with Oracle JVM + Apache PDFBox (`RlPdfIngest.java` / `RL_INGEST`), the **App `128` Page `88` POC** proved an even lighter architecture for `APEXQ_AWS`:

- **Why Browser `PDF.js` (APEX Static Application Files) Won for `APEXQ_AWS`:**
  1. **Zero Server-Side PDF Tooling or RAM:** Eliminates managing PDFBox/FontBox JARs via `loadjava` and uses **`0` bytes** of Oracle JVM `JAVA_POOL_SIZE` / PGA for PDF stream decompression — all PDF parsing runs inside the Application Admin's browser Web Worker (`page.cleanup()` + `pdfDoc.destroy()`).
  2. **Zero Public Internet Access at Runtime:** `pdfjs/pdf.min.js` and `pdfjs/pdf.worker.min.js` (`pdfjs-dist@4.10.38`, renamed `.mjs` → `.js` so ORDS serves `text/javascript` MIME) are hosted inside APEX Static Application Files and resolved cleanly via `new URL(..., document.baseURI).href`.
  3. **Natural Operational Fit:** Maintaining EBS manuals and Terex finance SOP PDFs is an Application Admin task inside APEX rather than an unattended headless folder job.
- **Measured Live Benchmark on `APEXQ_AWS` (`2026-11-23`, App `128` Page `88`):**
  - **Input:** `f10570.pdf` (`7.69 MB`), `1,164` physical pages (`12` blank pages preserved accurately, `0` low-text pages), `1,973,085` characters extracted.
  - **Browser `PDF.js` Extraction:** **`4,606 ms` (`4.61 sec`, `~253 pages/sec`)** with zero AWS server parsing load.
  - **Oracle 26ai PL/SQL Page-Bounded Chunking (`XXPDF_POC_PKG`):** **`250 ms` (`0.25 sec`)** → **`2,302` chunks** (`xxpdf_poc_chunks`), each strictly confined within a single physical `page_num`.
  - **Citation Verification:** Searching chunks and clicking **`Open PDF at Page N ↗`** (`STREAM_PDF` + `P88_VIEW_DOC_ID` + `#page=N`) opened the stored PDF BLOB inline at the exact physical page.

| Knowledge Track | Source Material | Ingestion & Storage Path | App `115` Citation Target |
|---|---|---|---|
| **Track 1 — Reference PDF Library** | Oracle EBS 12.2 manuals & Terex Accounting SOP PDFs *(how-to, exception remediation, SLA guidance)* | **Browser `PDF.js`** (physical `page_num` `1..N` + PDF BLOB) → background `DBMS_SCHEDULER` job embeds chunks via `<ONNX_SCHEMA>.EMBED_BGE_PASSAGE` + Oracle Text index. *(Optional alternative: Oracle 12.2 HTML manual chapters ingested natively via `APEX_ZIP` + `DBMS_VECTOR_CHAIN.UTL_TO_TEXT`.)* | Opens stored PDF directly at exact **`#page=N`** physical page (validated against request evidence packet). |
| **Track 2 — Close Playbook & Live Analytics Fusion** | Curated Terex Month-End Playbook ([TEREX_MONTH_END_AI_PLAYBOOK.md](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/TEREX_MONTH_END_AI_PLAYBOOK.md)) + live/snapshot Wave 3 packages | Direct section/rule ingestion into knowledge tables + **1 canonical APEX 26.2 `aiAgent` (`gbs-close-analyst`)** running on `aws-bedrock-gpt-6-1-sol` combining `XXME_AI_TOOLS_PKG` (Tier 1 close gate + Tier 2 module drilldowns) with ONNX hybrid RAG. | Cites Playbook Rule IDs and deep-links to App `115` screens (`Pages 11, 22–24, 32–34, 41, 60–62, 70–72`), unlike App `100` which keeps Dashboard Ask AI and Knowledge Search separate. |

---

## 7. Rollout Strategy, Locked Decisions & Parked POC Status

### Safe Rollout Path
1. **Prove in Working Copy App `128` First:** Keep **Page `88`** parked in **App `128`** for continued PDF testing until the separate ONNX schema (`BGE_LARGE_EN_V15`) is provisioned on `APEXQ_AWS`. Then deploy `XXME_AI_TOOLS_PKG`, ONNX hybrid retrieval + Knowledge tables, canonical `gbs-close-analyst` agent (`aws-bedrock-gpt-6-1-sol`), and refactored AI pages in **App `128`** (`FEATURE_AI = Include` in `128` only) while live **App `115`** remains `FEATURE_AI = Exclude`.
2. **Promote to App `115`:** Once verified end-to-end in App `128`, merge/import via APEXlang ([aws-tms-auth/apex/app115/gbs-control-tower](file:///c:/Dev/Gravity-Apex/aws-tms-auth/apex/app115/gbs-control-tower)) and flip `FEATURE_AI` for App `115` (leaving `Page 73` exclusive to `128` unless promoted separately).

### Architecture Decision Tracker
1. **AWS LLM Provider — LOCKED:** **`AWS Bedrock GPT-6.1 Sol`** (`aws-bedrock-gpt-6-1-sol`, model `us.openai.gpt-6.1-sol` via OpenAI `Responses` API — already active in `GL_ACCOUNTS@APEXQ_AWS`).
2. **Target ONNX Model & Pattern — LOCKED:** Separate ONNX schema in `GL_ACCOUNTS` running **`BGE_LARGE_EN_V15`** (`1,024`-dim `FLOAT32`, shared weights in memory) + **`EMBED_BGE_QUERY`** asymmetric wrapper registered as an APEX `customPlsql` Vector Provider.
3. **PDF Ingestion Pipeline — LOCKED & VERIFIED:** **Browser `PDF.js` (APEX Static Application Files)** → Oracle 26ai page-bounded chunking (proven on `App 128` `Page 88` at `1,164` pages in `4.61 s`). `Page 88` + `XXPDF_POC_*` remain parked in `App 128` for ongoing testing (`xxpdf_poc_drop.sql` ready for teardown when superseded).
4. **Playbook Rules & Phase 1 Module Scope — IN CONTROLLER REVIEW:** Review and annotate close blockers, GL sign-off vs. EBS technical locks, AP aging (`OPEN_ACCOUNTED_AMOUNT`), AP/AR sweep policies, and Wave 3 modules (`Page 60` Period Status, `Pages 61–62` Inventory Pending, `Page 70` Process Monitor, `Pages 71–72` Fixed Assets) in [TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.xml](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.xml) (or [TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.csv](file:///c:/Dev/Gravity-Apex/aws-tms-auth/docs/TEREX_MONTH_END_AI_PLAYBOOK_REVIEW.csv)).

# App 100 Overview — EBS Operations Intelligence

App 100 is an Oracle APEX application for exploring Oracle E-Business Suite (EBS) Vision data, looking up EBS documentation and technical definitions, and coordinating local demo work. The installation uses Oracle APEX 26.2 on Oracle AI Database 26ai. Its workspace and parsing schema are both `VISION_AI`, and the application database is `AIPDB`.

| Area | What users can do |
| --- | --- |
| Payables (63), Receivables (64), Finance (65) | Explore read-only Vision invoices, payments, holds, billing, receipts, accounts, budgets and journals within the assigned reporting scope. Open record details or ask for an explanation of the filtered dashboard. |
| Knowledge Search (37) and header Help | Search authorized Oracle manuals, Oracle eTRM, Vision examples and company documents from one place. Filter by source or document and ask for a cited answer. |
| Oracle Knowledge (32), Company Knowledge (33), Oracle eTRM (36) | Search a specific source. Open a manual or company PDF at its cited physical page, or inspect an eTRM object, package or archived source passage. |
| Procedure Templates (34), My Drafts (35), Workflows (40) | Preview templates, maintain authorized local drafts, and track demo tasks, reviews and notifications. Workflow confirmations record local progress. |

The dashboard presets select historical activity. AP and AR statuses and outstanding amounts describe current source state. Finance uses the approved ledger, currency and budget selection. The reports support inquiry and review. Historical closing balances and certified AP/AR-to-GL reconciliation are outside their scope. [Reporting scope and dashboard behavior](../demo-roles/README.md)

## Accessing Oracle APEX

### Run App 100 in a browser

1. Open the application entry link. Use this URL as your bookmark so APEX can start a fresh session. [Open EBS Operations Intelligence](https://ai.rushevich.com/ords/f?p=100)
2. Sign in with your assigned **EBS Vision demo credentials**. The app checks the credentials and active responsibilities through EBS's seeded REST security services. App 100 applies its own admission, page and reporting-scope checks on the server. [Authentication flow](../handoffs/app100-ebs-apex-auth/README.md) · [Demo admission policy](../demo-roles/retire-legacy-users/README.md)
3. Open an area from the authorized navigation. The finance personas land on the dashboard listed below. Use **Sign Out** to end the application session.

| Demo account | Starting area or role |
| --- | --- |
| `DEMO.AP` | Payables |
| `DEMO.AR` | Receivables |
| `DEMO.GL` | Finance |
| `DEMO.CONTROLLER` | Home with Payables, Receivables and Finance links |
| `DEMO.VISION` | Demo administrator and presenter with maintenance access |

### Open App Builder for development

Open the configured APEX workspace sign-in page on the ORDS instance whose base URL is `https://ai.rushevich.com/ords/`. Enter **`VISION_AI`** as the workspace and sign in with your authorized **APEX development account**. In **App Builder**, select **100 — EBS Operations Intelligence**. Use **Page Designer** for page definitions and **Shared Components** for navigation, authentication and authorization. The EBS demo accounts are for the application runtime. App Builder uses workspace credentials. [Oracle APEX workspace sign-in](https://docs.oracle.com/en/database/oracle/apex/26.2/htmig/creating-workspace-and-adding-apex-users.html)

### Inspect the application database from the project workstation

The established SQLcl launcher is `/Users/rusha/.local/bin/ai_vision.sh`. It connects to `VISION_AI` in `AIPDB`. This is the route used to inspect App 100 metadata, PL/SQL packages, the ONNX model and its local vector stores. App 100 reads reporting data through the existing `VISION` database link using the established read-only EBS identity. EBS REST authentication and the reporting database link serve different functions. [Established SQLcl workflow](local-source-assembly.md) · [Application and link configuration](current-checkpoint.md#migration-update--2026-09-29)

## ONNX Implementation in Oracle AI Database

**`VISION_AI.BGE_LARGE_EN_V15` is App 100's local text embedding model.** ONNX is the format Oracle AI Database uses to run the model. BGE maps an English question or passage to a normalized, 1,024-dimensional `FLOAT32` vector. Text with related meaning can have similar vectors even when it uses different words. The database uses that similarity to find candidate evidence for Knowledge Search and cited answers. Answer generation is a separate call to OpenAI. [Oracle ONNX model documentation](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-onnx-models-oracle-ai-database-end-end-example.html) · [App 100 model verification](../oracle-foundation/MIGRATION-VERIFICATION.md)

| Component | App 100 implementation |
| --- | --- |
| Model execution | Oracle executes `VECTOR_EMBEDDING` in `AIPDB`. `EMBED_BGE_QUERY` adds the BGE retrieval instruction to the question. Document inputs use the same model without the query instruction. The integrated model graph handles tokenization. The recorded deployment enables sharing of ONNX model weights in memory for concurrent inference. |
| PDF ingestion | APEX stores the uploaded PDF as a BLOB. `RL_INGEST` queues it and Oracle Scheduler drives PDFBox extraction inside Oracle JVM. The worker creates text chunks within physical page boundaries, stores BGE vectors in `RL_BGE_UNITS`, and synchronizes the Oracle Text index. The original PDF, page mapping, text and vectors stay in `VISION_AI`. Image-only or low-text pages may carry a coverage warning. OCR is outside the current pipeline. |
| eTRM indexing | BGE embeds table and view descriptions in `VETRM_OBJECTS` and selected package evidence in `VETRM_PACKAGE_EVIDENCE`. Exact package and column names, registered relationships, archived source, and line references are retained so search and citations can use those details directly. The Vision dictionary describes the installed 12.2.15 release. Oracle's archived code evidence is labeled 12.2.2 with the original line ranges. |
| Retrieval | Server-side PL/SQL applies the source, document and reader scope and combines cosine similarity with keyword relevance. The manual path combines Oracle Text and vector ranks at the page level. eTRM gives priority to exact identifiers and uses semantic ranking for natural-language queries. Code-behavior questions can retrieve specific archived passages for citation. |

The same embedding model runs at indexing time and question time. The example below shows the query wrapper used by the retrieval packages. The dimension count is `1024`.

```sql
select vector_dimension_count(
         embed_bge_query('How do I validate a Payables invoice?')
       ) as dimensions
from dual;
```

[PDF ingestion](../oracle-foundation/reference-library/shared-ingest/README.md) · [Manual ranking and source links](../oracle-foundation/reference-library/shared-ingest/rl_library.sql) · [eTRM index and search](../oracle-foundation/etrm/search.sql) · [eTRM rollout and evidence](project-plan.md#dedicated-oracle-etrm-page-and-cited-answers) · [ONNX runtime verification](../oracle-foundation/reference-library/bge-comparison/PERFORMANCE-RESEARCH.md)

## How App 100's AI Features Use ONNX

### Knowledge Search and cited answers

1. **Choose a question and source.** Knowledge Search and header Help default to **All Available Sources**. Oracle Knowledge, Company Knowledge and Oracle eTRM also provide source-specific entry points. The server checks Knowledge Read and applies each source's access rules before retrieving material.
2. **Retrieve evidence locally.** Oracle embeds the question with BGE and compares it with stored vectors. Keyword ranking and exact eTRM identifiers complement the similarity results. **Search** returns excerpts and source links from the database without calling OpenAI.
3. **Generate an answer on request.** **Ask AI** or **Get an AI Answer** uses the same retrieval path to build a bounded evidence packet. The server sends the question and selected text excerpts to OpenAI through the configured APEX Web Credential. App 100's Knowledge and eTRM answer paths use **GPT-6 Luna at medium reasoning**. Embeddings and source indexes stay in Oracle. For documented procedures the answer policy prioritizes Oracle manuals. For object definitions and implementation details it uses eTRM evidence with its source release.
4. **Validate and open citations.** The server validates the structured response and checks citation IDs against the evidence supplied for that request. A citation can open a physical PDF page, a local object definition or an archived code line range. The audit trail retains the raw response and validation diagnostics. Readers can open the citation to check the model's interpretation against the source.

For example, search for **How does Payables Invoice Validation work?** to see locally ranked excerpts. Select **Ask AI** for a sourced explanation, then open a manual citation for the procedure or an eTRM citation for a related package or registered program. [Combined search and Help rollout](project-plan.md#combined-knowledge-search-and-header-help) · [Knowledge retrieval code](../oracle-foundation/etrm/knowledge.sql) · [Answer and citation code](../oracle-foundation/etrm/ai.sql)

### Dashboard Ask AI and draft assistance

| Feature | Evidence and model path |
| --- | --- |
| **Dashboard Ask AI** | Reviewed SQL recomputes facts for the authorized dashboard, activity period, view and filters, including an optional server-verified record. The hosted model explains those facts and cites their IDs. This path uses reporting facts directly and runs independently of ONNX search. The app rechecks access around the model call and the displayed amounts come from the SQL facts. |
| **Procedure and workflow draft assistance** | An authorized maintainer requests a proposal. The assistant selects curated excerpts by module from `KT_AI_PASSAGES` and sends them with the current draft context to its hosted model. This path uses the curated excerpts directly. The maintainer reviews the structured suggestions and chooses what to apply to the local draft. |

Reviewed SQL and PL/SQL own reporting calculations and filters. App 100's AI can explain data, cite evidence and propose local draft edits. Its permissions exclude arbitrary SQL generation or execution, EBS transactions and approvals. [Dashboard Ask AI implementation](../demo-roles/context-ai/README.md) · [Draft assistant implementation](../oracle-foundation/ai-deployment/live/README.md)

## Verification

On 23 November 2026, the established SQLcl connection confirmed App 100's name, workspace, parsing schema, page inventory, and APEX version `26.2.0`. It identified `BGE_LARGE_EN_V15` as an ONNX embedding model and returned 1,024 dimensions for the sample query. The browser entry link returned HTTP 403 from the review environment. The browser instructions above reflect the recorded deployment and prior signed-in acceptance. [November deployment and acceptance records](project-plan.md#9-november-2026--app-100-etrm-search-feasibility)

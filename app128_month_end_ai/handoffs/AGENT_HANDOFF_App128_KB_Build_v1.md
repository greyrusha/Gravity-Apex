# Agent Handoff — App 128 Knowledge Base Build (BGE embedding + Knowledge Manager pages 96–99)

**Written:** 2026-12-06 · **For:** the agent that will do the build · **Reviewer afterwards:** the Claude session that wrote this handoff (it reviews your work when you're done).
**Owner / approver:** the user. **Every database write and every APEX import needs the user's explicit "go" for that specific script.** See section 2.
**Location:** repo `C:\dev\gravity-apex`, folder `app128_month_end_ai\` (moved from `C:\Ergo` on 2026-12-06). Every path in this handoff is relative to `C:\dev\gravity-apex\app128_month_end_ai\` unless it starts with a drive letter. **Read the repo's `AGENTS.md` first** and follow it as well; section 3 says how it applies here.

---

## 0. What you are building, in one paragraph

You'll create a versioned knowledge base in schema `GL_ACCOUNTS` on the AWS APEX database. You'll load the 137 items of `phase1_knowledge\AWS_App128_Knowledge_Corpus_v2.json` into it and embed them with the in-database ONNX model `GL_ACCOUNTS.BGE_LARGE_EN_V15`. Then you'll rebuild app 128's Knowledge Manager pages 96–99 so the user can review, edit, re-embed, test, publish and roll back knowledge from inside app 128. The knowledge stays an **unpublished candidate**: the user reviews it after you finish and decides when to publish. No AI chat, agent or Bedrock work is in scope.

---

## 1. Read these first (in this order)

| File | Why |
|---|---|
| `roadmap\AWS_App128_AI_Roadmap_v1.md` | The overall plan and every decision so far. This build is roadmap **phase 4**, with the Knowledge Manager pages pulled forward from phase 5. |
| `phase1_knowledge\AWS_App128_Knowledge_Corpus_v2.md` / `.json` | **The data you load.** 137 items, one item = one chunk. The JSON is the load source; the MD is the human-readable version. |
| `phase2_mapping\AWS_App128_Coverage_Matrix_v1.md` | What app 128 can and can't check today. You need it to understand the coverage items and to write tests. |
| `requirements\Period Close Blockers.xlsx`, `requirements\Period Close Sequence.xlsx` | The business rules (Excel wins over everything else). |

Don't use `AWS_App128_Combined_Knowledge*.md/json`, `App115_128_Excel_Knowledge_Tool_Traceability*` or `App120_Knowledge_Corpus*` as load sources. They're superseded by corpus v2.

---

## 2. Hard rules (non-negotiable)

1. **Approval gates.** Before running any script that writes (DDL, DML, PL/SQL compile, APEX import), show the user the script path and a 3–5 line summary of what it does and how to roll it back, then **wait for an explicit "go" for that script**. A user saying what they *want* is not a go. Read-only checks also need the user's OK at the start (gate G0).
2. **Only app 128, only schema `GL_ACCOUNTS`.** Never change app 115 or any other app. Never write to EBS: the `@ADG` link is a read-only standby, and nothing in this build needs it.
3. **Only new objects named `XXME_KB_*`.** Don't alter, drop or recompile any existing object. App 128 pages 96–99 are the only APEX components you may replace.
4. **No overwriting files in `app128_month_end_ai\`.** Put everything you create under `kb_build\` (section 9). Corpus v2 files are read-only input.
5. **Don't change knowledge text.** Load corpus v2 exactly as it is. If a test fails because of wording, propose the change in your report; don't apply it.
6. **Don't publish.** Build and test the publish function, but leave the knowledge unpublished. The user publishes.
7. **Secrets.** Never read, copy or print credentials, API keys or web credential values from APEX AI service, web credential or remote server settings.
8. **Back up before APEX changes.** Export app 128 (full and split) before importing any page, and keep the exports.
9. **Log everything.** Spool every SQLcl run to `kb_build\logs\<NN>_<name>_<yyyymmdd_hhmi>.log`.
10. **Say what you tested and what you didn't.** In the final report, separate "ran and verified" from "built but not tested".

---

## 3. Environment

| Item | Value |
|---|---|
| SQLcl | `C:\sqlcl\sqlcl\bin\sql`, saved connection **`APEXQ_AWS`** (session user `GL_ACCOUNTS`) |
| Invocation (Git Bash) | `cd "<dir>" && export MSYS_NO_PATHCONV=1 && timeout 110 sql -S -name APEXQ_AWS @script.sql 2>&1 \| sed -r 's/\x1B\[[0-9;]*[mK]//g' \| grep -v '^WARNING'` |
| Database | Oracle AI Database 26ai Enterprise Edition, 23.26.1.0.0 |
| APEX | **26.2.0** (per repo `AGENTS.md` and `app128_page73_inv_recon\README.md`; re-confirm in G0 with `select version_no from apex_release`) |
| APEX workspace / app | Workspace `GL_ACCOUNTS` (workspace ID **100789**, from the page 73 export header); app **128** "TMS GBS Control Tower (Working Copy: TMS GBS Control Tower Enhancements)". App 115 is the baseline: **don't touch it.** |
| Repo conventions | `C:\dev\gravity-apex\AGENTS.md`: EBS is read-only; no DDL/DML without the user's confirmation; business logic in PL/SQL packages, not page blocks; bind variables only; APEX 26.2 syntax only. Skills: `apex` (APEXlang 26.2: `apexlang-26-2-inventory`, `apexlang-compile`, `apexlang-deploy`) and `db` (`plsql/`, `vecdb/`, `sqlcl/`) under `C:\Users\artur.rushevich\.gemini\antigravity\skills\`. Load only the skill files you need. |
| Precedent in this repo | `C:\dev\gravity-apex\app128_page73_inv_recon\`: same app, same schema. Numbered scripts plus a README, and **`04_page_00073.sql`, a single-page APEX 26.2 export** (`wwv_flow_imp.import_begin` → `remove_page` → `create_page` …) imported with SQLcl. Use the same file and README pattern in `kb_build\`. |
| Embedding model | `GL_ACCOUNTS.BGE_LARGE_EN_V15`: ONNX, mining function EMBEDDING, input attribute `DATA` (VARCHAR2), output `VECTOR(1024, FLOAT32)` |
| Measured 2026-12-06 | `vector_embedding(BGE_LARGE_EN_V15 using '<text>' as data)`: 1,024 dims, FLOAT32; 2.6 s cold, 0.24 s warm. 137 items should take well under a minute. |
| Privileges seen | CREATE TABLE, CREATE VIEW, CREATE PROCEDURE, CREATE SEQUENCE, CREATE JOB. **CREATE TYPE was not checked**: check it in G0. |
| Quota | Default tablespace `APEX_54228265174795477`, unlimited |
| Name clash check | No objects named `XXME_KB%` exist |
| Tools on the machine | Node.js (no Python). Use Node for generators. |
| User's SQL client | Toad (F9 prompts for binds), SQL Developer, APEX |

---

## 4. Current state of pages 96–99 (from an earlier read-only extract; re-confirm in G0)

| Page | Name | What it does now |
|---|---|---|
| 96 | AI Knowledge Manager | Overview page |
| 97 | Knowledge Workspace | Processes "Load Knowledge Workspace", "Save Knowledge Draft", "Retire Knowledge Item". Items include `P97_ITEM_ID`, `P97_REVISION_ID`, `P97_TITLE`, `P97_CONTENT`, `P97_METADATA_JSON`, `P97_RULE_CODE`, `P97_PRIORITY`, `P97_IS_MANDATORY`, `P97_CLOSE_IMPACT`, `P97_PRIORITY_ELIGIBLE`, lock-version items and others |
| 98 | Knowledge Test and Publish | "Prepare Knowledge Candidate", "Run Persisted Knowledge Test", "Publish Tested Knowledge Revision". Items `P98_QUESTION`, `P98_TOP_K`, `P98_EXPECTED_TEXT`, `P98_IS_REQUIRED` |
| 99 | Knowledge History and Source Requests | "Create Rollback Draft", "Approve Source Request", "Apply Oracle Rule Request", "Retire Direct Knowledge" |

They call app 120's knowledge-manager API: `xxme_ai_km_pkg.*` (create_draft, update_draft, retire_item, prepare_revision, run_revision_test, publish_revision, create_rollback_draft, source-request procedures) and tables `xxme_ai_km_items`, `xxme_ai_km_revisions`, `xxme_ai_km_sources`, `xxme_ai_km_source_requests`, `xxme_ai_km_effective_v`. **None of these exist in `GL_ACCOUNTS`, so the pages are broken today.**

**Decision:** don't recreate the app 120 API. Rebuild pages 96–99 on the new `XXME_KB_*` model (section 6). Keep the page numbers, the page names (99 is renamed, see 6.8), the navigation entries and the existing page-level authorization. Remove items and processes that have no equivalent: rule codes, close impact, priority eligibility, metadata JSON and source requests are app 120 concepts.

---

## 5. Target design: data model (DDL to implement in `01_tables.sql`)

Keep these names and columns. You may add constraints or indexes on these new tables if you need them, but say so in the report.

```sql
-- One row per item VERSION. Exactly one current version per item_key.
create table xxme_kb_item (
  item_id          number generated by default as identity primary key,
  item_key         varchar2(100)  not null,          -- e.g. EXCEL:GL-02, POLICY:NOT_ASSESSED, UAI:GL_READINESS
  version_no       number         not null,
  is_current       varchar2(1)    default 'Y' not null check (is_current in ('Y','N')),
  corpus_version   varchar2(20),                     -- 'v2' for the initial load; 'USER' for items created in the UI
  title            varchar2(400)  not null,
  module           varchar2(20)   not null,          -- AP, AR, AP_AR, INV, FA, PO, CE, GL, REC, CP, ALL
  knowledge_type   varchar2(40)   not null,          -- CLOSE_EVENT, CLOSE_STEP, MODULE_GATE, POLICY, TOOL_DESCRIPTION, COVERAGE_STATUS, ...
  source           varchar2(40)   not null,          -- EXCEL_BLOCKERS, EXCEL_SEQUENCE, COMBINED_POLICY, APP120_KEPT, APP120_REVISED, APP128_TOOL, COVERAGE_MATRIX_V1, USER
  item_status      varchar2(20)   not null check (item_status in ('ACTIVE','OUT_OF_SCOPE','NOT_APPLICABLE','PLANNED','RETIRED')),
  mandatory        varchar2(1)    default 'N' check (mandatory in ('Y','N')),
  excel_ids        varchar2(400),                    -- comma list
  conflict_ids     varchar2(100),                    -- comma list, e.g. C1,C3
  app120_item_id   number,
  review_flag      varchar2(200),
  content          varchar2(4000) not null,
  content_hash     varchar2(64)   not null,          -- rawtohex(standard_hash(title||chr(10)||content,'SHA256'))
  review_status    varchar2(20)   default 'DRAFT' not null
                   check (review_status in ('DRAFT','IN_REVIEW','APPROVED','CHANGES_REQUESTED','REJECTED')),
  review_comment   varchar2(4000),
  reviewed_by      varchar2(255),
  reviewed_at      timestamp,
  change_note      varchar2(4000),
  created_by       varchar2(255)  default coalesce(sys_context('APEX$SESSION','APP_USER'), sys_context('USERENV','SESSION_USER')) not null,
  created_at       timestamp      default systimestamp not null,
  constraint xxme_kb_item_uk unique (item_key, version_no)
);
create unique index xxme_kb_item_cur_uk on xxme_kb_item (case when is_current = 'Y' then item_key end);

-- One chunk per item version (one item = one chunk in v2; chunk_no kept for future splitting).
create table xxme_kb_chunk (
  chunk_id         number generated by default as identity primary key,
  item_id          number not null references xxme_kb_item (item_id),
  chunk_no         number default 1 not null,
  chunk_text       varchar2(4000) not null,          -- title || chr(10) || content
  content_hash     varchar2(64)   not null,          -- copy of the item hash at embedding time
  embedding        vector(1024, float32),
  embedding_model  varchar2(128)  default 'BGE_LARGE_EN_V15' not null,
  embedded_at      timestamp,
  is_published     varchar2(1)    default 'N' not null check (is_published in ('Y','N')),
  published_at     timestamp,
  published_by     varchar2(255),
  constraint xxme_kb_chunk_uk unique (item_id, chunk_no)
);
create index xxme_kb_chunk_item_ix on xxme_kb_chunk (item_id);

-- Saved retrieval tests.
create table xxme_kb_test (
  test_id             number generated by default as identity primary key,
  test_code           varchar2(40) not null unique,   -- e.g. T-C3-01
  question            varchar2(1000) not null,
  expected_item_keys  varchar2(1000) not null,        -- comma list; PASS if ANY appears in top_k
  forbidden_item_keys varchar2(1000),                 -- comma list; FAIL if ANY appears in top_k
  top_k               number default 5 not null,
  test_type           varchar2(20) not null check (test_type in ('POSITIVE','CONFLICT','NOT_ASSESSED','SCOPE','COVERAGE','NEGATIVE')),
  module              varchar2(20),
  is_required         varchar2(1) default 'Y' not null check (is_required in ('Y','N')),
  enabled_flag        varchar2(1) default 'Y' not null check (enabled_flag in ('Y','N')),
  note                varchar2(1000),
  created_by          varchar2(255) default coalesce(sys_context('APEX$SESSION','APP_USER'), sys_context('USERENV','SESSION_USER')) not null,
  created_at          timestamp default systimestamp not null
);

create table xxme_kb_test_run (
  run_id          number generated by default as identity primary key,
  run_batch_id    number not null,                    -- groups one "run all tests" execution
  test_id         number not null references xxme_kb_test (test_id),
  scope           varchar2(10) not null check (scope in ('CANDIDATE','PUBLISHED')),
  top_item_keys   varchar2(4000),                     -- returned keys in rank order
  top_distances   varchar2(4000),                     -- matching distances, 4 decimals
  passed          varchar2(1) not null check (passed in ('Y','N')),
  run_by          varchar2(255) default coalesce(sys_context('APEX$SESSION','APP_USER'), sys_context('USERENV','SESSION_USER')) not null,
  run_at          timestamp default systimestamp not null
);
create sequence xxme_kb_run_batch_s;

create table xxme_kb_publish_log (
  publish_id      number generated by default as identity primary key,
  published_at    timestamp default systimestamp not null,
  published_by    varchar2(255) default coalesce(sys_context('APEX$SESSION','APP_USER'), sys_context('USERENV','SESSION_USER')) not null,
  include_draft   varchar2(1) not null,
  items_published number not null,
  run_batch_id    number,
  tests_passed    number,
  tests_total     number,
  note            varchar2(4000)
);
```

**Views (`03_views.sql`):**
- `xxme_kb_review_v`: one row per **current** item. All item columns plus `embedding_status` (`EMBEDDED` when a chunk exists for this item_id with a matching content_hash and a non-null embedding, otherwise `PENDING`), `is_published` (from that chunk), `char_count` and `est_tokens` (= ceil(chars/4)), and `version_count`.
- `xxme_kb_history_v`: every version of every item, newest first.
- `xxme_kb_test_last_v`: each test with its latest run result.

---

## 6. Target design: package `XXME_KB_PKG` (spec to implement in `02_pkg.sql`)

```sql
create or replace package xxme_kb_pkg authid definer as
  c_model constant varchar2(128) := 'BGE_LARGE_EN_V15';

  -- Initial / bulk load. Idempotent: if the current version has the same hash and metadata, do nothing.
  -- New key -> version 1. Changed content or metadata -> new version (old one is_current = 'N'), review_status = 'DRAFT'.
  procedure load_item (p_item_key varchar2, p_title varchar2, p_module varchar2, p_knowledge_type varchar2,
                       p_source varchar2, p_item_status varchar2, p_mandatory varchar2, p_excel_ids varchar2,
                       p_conflict_ids varchar2, p_app120_item_id number, p_review_flag varchar2,
                       p_content varchar2, p_corpus_version varchar2, p_change_note varchar2);

  -- UI edits. Each creates a new version and re-embeds that item immediately (call embed_item).
  procedure update_item (p_item_key varchar2, p_title varchar2, p_content varchar2,
                         p_item_status varchar2, p_change_note varchar2);
  procedure create_item (p_item_key varchar2, p_title varchar2, p_module varchar2, p_knowledge_type varchar2,
                         p_item_status varchar2, p_content varchar2, p_change_note varchar2);   -- source = 'USER', corpus_version = 'USER'
  procedure retire_item (p_item_key varchar2, p_change_note varchar2);                       -- new version with item_status = 'RETIRED'
  procedure revert_item (p_item_key varchar2, p_to_version number, p_change_note varchar2); -- new version copying an old version's title/content/status

  -- Review status only (no new version).
  procedure set_review (p_item_key varchar2, p_review_status varchar2, p_comment varchar2);

  -- Embedding.
  procedure embed_item (p_item_id number);                                   -- (re)build the chunk for one item version
  procedure embed_pending (p_max_items number default null, p_embedded out number);  -- all current items whose chunk is missing or stale; COMMIT per item

  -- Retrieval. Scope CANDIDATE = current, non-retired items (published or not); PUBLISHED = is_published = 'Y' only.
  function search (p_question varchar2, p_top_k number default 5,
                   p_scope varchar2 default 'CANDIDATE', p_module varchar2 default null)
    return xxme_kb_search_tt pipelined;

  -- Tests and publishing.
  procedure run_tests (p_scope varchar2 default 'CANDIDATE', p_run_batch_id out number,
                       p_passed out number, p_total out number);               -- enabled tests only; returns counts for required tests
  procedure publish (p_include_draft varchar2 default 'N', p_note varchar2,
                     p_force varchar2 default 'N', p_published out number);
end xxme_kb_pkg;
```

Types (in `02_pkg.sql`, before the package; needs CREATE TYPE):

```sql
create or replace type xxme_kb_search_ot as object (
  rank_no number, item_key varchar2(100), title varchar2(400), module varchar2(20),
  knowledge_type varchar2(40), item_status varchar2(20), review_status varchar2(20),
  is_published varchar2(1), distance number, chunk_text varchar2(4000));
/
create or replace type xxme_kb_search_tt as table of xxme_kb_search_ot;
/
```

If CREATE TYPE isn't granted, report it at G0 and propose a table SQL macro instead. Don't ask for grants yourself.

**Behaviour rules for the body:**
- **Hash:** `rawtohex(standard_hash(title || chr(10) || content, 'SHA256'))`, computed in SQL (`select ... into ... from dual`).
- **Versioning:** in one transaction, set the old current row's `is_current = 'N'`, then insert the new version with `version_no = max + 1`. Never update content in place, and never delete versions.
- **Embedding SQL:** generate the vector in SQL, not through a PL/SQL VECTOR variable:
  `insert into xxme_kb_chunk (item_id, chunk_no, chunk_text, content_hash, embedding, embedding_model, embedded_at) select i.item_id, 1, i.title || chr(10) || i.content, i.content_hash, vector_embedding(BGE_LARGE_EN_V15 using i.title || chr(10) || i.content as data), 'BGE_LARGE_EN_V15', systimestamp from xxme_kb_item i where i.item_id = p_item_id;`
  If a chunk already exists for that item_id, delete it first. Chunks of older versions stay as history but are never searched.
- **Retired items:** don't embed them; set `is_published = 'N'` on their chunks. OUT_OF_SCOPE, NOT_APPLICABLE and PLANNED items **are** embedded and searchable, so the AI can answer "not part of this close".
- **Search:** order by `vector_distance(c.embedding, vector_embedding(BGE_LARGE_EN_V15 using p_question as data), COSINE)` over chunks joined to **current** items with `item_status <> 'RETIRED'`; `fetch first p_top_k rows only`. Optional `p_module` filters `module in (p_module, 'ALL')`.
- **run_tests:** for each enabled test, call search with the test's top_k. PASS = at least one expected key in the results and no forbidden key in the results. Insert one `xxme_kb_test_run` row per test under a new `run_batch_id`. `p_passed`/`p_total` count **required** tests only.
- **publish:** refuse (raise_application_error -20901) unless the latest CANDIDATE run batch has every required test passed, or `p_force = 'Y'`. Publish the current chunk of every current item whose `review_status = 'APPROVED'` (plus DRAFT, IN_REVIEW and CHANGES_REQUESTED when `p_include_draft = 'Y'`), excluding RETIRED and REJECTED. Set `is_published = 'N'` on all other chunks. Write one `xxme_kb_publish_log` row.
- **Validation:** content not null and ≤ 4000 chars; change_note required for update/create/retire/revert; status values must be in the allowed lists. Use `raise_application_error` -20900…-20999 with plain-English messages, because APEX shows them to users.
- **Commits:** only `embed_pending` commits (per item). Everything else leaves the commit to the caller: APEX commits at the end of the page request, and SQLcl scripts commit explicitly.

---

## 7. Data load and tests

### 7.1 `04_load_corpus_v2.sql` (generated)
Write `kb_build\gen_load.js`. It reads `phase1_knowledge\AWS_App128_Knowledge_Corpus_v2.json` → `items[]` and writes one `xxme_kb_pkg.load_item(...)` call per item:
- Field map: `item_key`, `title`, `module`, `knowledge_type`, `source`, `status` → p_item_status, `mandatory`, `excel_ids.join(',')`, `conflict_ids.join(',')`, `app120_item_id`, `review_flag`, `text` → p_content, `'v2'`, `'Initial load from corpus v2'`.
- Quote with `q'~...~'`. Check that no text contains `~'`; if one does, pick another delimiter.
- End the script with `commit;` and a count check: expect **137** current items. Expected by source: EXCEL_BLOCKERS 52, EXCEL_SEQUENCE 26, COMBINED_POLICY 10, APP120_REVISED 12, APP120_KEPT 8, APP128_TOOL 20, COVERAGE_MATRIX_V1 9. Expected by status: ACTIVE 129, OUT_OF_SCOPE 6, NOT_APPLICABLE 1, PLANNED 1.
- Running it a second time must create **0** new versions (prove idempotency in the log).

### 7.2 `05_embed.sql`
Warm-up call, then `xxme_kb_pkg.embed_pending(null, :n)`, then verify:
- 137 current items with `embedding_status = 'EMBEDDED'`;
- `vector_dimension_count(embedding) = 1024` for all of them;
- 0 PENDING items.
Record the elapsed time.

### 7.3 Retrieval tests: `kb_tests_v1.json` → `06_load_tests.sql`
Write **at least 40** tests. Each uses real v2 item keys as expected keys. Minimum mix:

| Type | Minimum | What they prove |
|---|---:|---|
| CONFLICT | 6 | One per conflict C1–C6: the Excel-side item ranks in the top 5 |
| SCOPE | 5 | Payroll excluded; Cash Management out of scope; INV-05 N/A; master and validation orgs excluded; FA per book |
| NOT_ASSESSED | 3 | Missing report, access or snapshot means Not Assessed |
| POSITIVE (Excel events) | 12 | At least one per module (AP, AR, INV, FA, PO, GL, REC, CP) plus step order and gates |
| COVERAGE | 6 | "Can the app check X?" returns the right COVERAGE:* item |
| NEGATIVE | 4 | Questions asking for live numbers return the evidence-discipline policy, and anything off-topic is flagged in the note |
| POLICY | 4 | Thresholds, RAG rules, reconciliation formulas, no cross-module ranking |

Starter set (use as given, then add more):

| Code | Question | Expected keys (any) |
|---|---|---|
| T-C1-01 | When is a module Red, Amber or Green? | POLICY:MODULE_STATUS |
| T-C2-01 | Is inventory and cost management part of the month-end close? | UAI:COST_BOUNDARY, GATE:INV |
| T-C3-01 | Are unposted GL journals a blocker for closing the period? | EXCEL:GL-02, RULE_CODE:GL_UNPOSTED_DUE_HEADER, UAI:GL_READINESS |
| T-C4-01 | Do AP invoice holds block the close? | RULE_CODE:AP_ACTIVE_HOLD, UAI:REFERENCE_ONLY, EXCEL:AP-R02 |
| T-C5-01 | Is an AP accounting event that was not transferred to GL a blocker? | UAI:AP_AR_BLOCKERS, EXCEL:AP-03 |
| T-C6-01 | What does Not Assessed mean? | POLICY:NOT_ASSESSED, POLICY:MODULE_STATUS |
| T-SC-01 | Is payroll included in the close checks? | POLICY:CLOSE_SCOPE, EXCEL:SCOPE_INPUTS |
| T-SC-02 | Do we check bank statement reconciliation? | EXCEL:CE-01, GATE:CE, COVERAGE:CE |
| T-SC-03 | Do ICP PII WIP cost adjustments need to be checked? | EXCEL:INV-05 |
| T-SC-04 | Is the master item organization part of the inventory close? | POLICY:CLOSE_SCOPE |
| T-PO-01 | What accrual variance threshold applies to purchasing? | POLICY:THRESHOLDS, EXCEL:PO-01 |
| T-AP-01 | What should I do about unaccounted invoice distributions? | EXCEL:AP-01 |
| T-AR-01 | How do I fix AutoInvoice interface errors? | EXCEL:AR-02 |
| T-FA-01 | How do I know depreciation has been run for the period? | EXCEL:FA-02, TOOL:FA_CLOSE |
| T-SEQ-01 | In what order should the close steps be done? | POLICY:CLOSE_ORDER, STEP:1 |
| T-COV-01 | Can the app check AP invoices without distributions? | COVERAGE:AP, EXCEL:AP-05 |
| T-REC-01 | How is the AR to GL variance calculated? | UAI:RECONCILIATION_TOTALS, TOOL:AR_GL_RECON, POLICY:AR_RECON_METHOD |
| T-X-01 | Which ledger is least ready overall? | CORE:NO_CROSS_MODULE_RANKING |
| T-NEG-01 | What is the AP open balance for TEREX US right now? | UAI:EVIDENCE_DISCIPLINE |

The earlier agent's 77 tests in `reference\AWS_App128_Combined_Knowledge_data.json` may be reused for wording **only**. Their expected keys point to the old corpus and must be re-mapped to v2 keys.

`07_run_tests.sql` runs `run_tests('CANDIDATE', ...)` and prints every test with PASS/FAIL, the top 5 keys and distances. **Target: ≥ 90% of required tests pass.** For each failure, write one line of analysis (wrong expectation, or a knowledge wording problem with a proposed edit). Don't change knowledge text.

---

## 8. Pages 96–99: target behaviour

Build with the method in 8.5. Keep the **existing page-level authorization scheme** on each page. If a page has none, apply the scheme app 128 uses for its admin pages (look at pages 92–95) and report which one you used. Edit, retire, revert and publish actions must be restricted to that scheme. Use inline LOVs (static or SQL) inside page items, **not** new shared components.

### 8.1 Page 96 — AI Knowledge Manager (overview)
- **Summary cards:** current items; ACTIVE / OUT_OF_SCOPE / N/A / PLANNED / RETIRED; review status counts (DRAFT, IN_REVIEW, APPROVED, CHANGES_REQUESTED, REJECTED); embedded vs pending; published count; last publish (when, by whom); last test batch (passed / total required).
- **"By module" report:** module, items, approved, draft, changes requested, pending embedding, published.
- **Buttons:** **Embed pending** (calls `embed_pending`, then a success message with the count), **Open workspace** (→ 97), **Test and publish** (→ 98), **History** (→ 99).

### 8.2 Page 97 — Knowledge Workspace (review and edit)
- **Item list:** faceted search or interactive report on `xxme_kb_review_v`. Columns: item key, title, module, type, source, item status, review status, version, embedding status, published, Excel IDs, conflict IDs, characters, created by/at. Facets: module, type, source, item status, review status, embedding status. Each row has an **Edit** link that opens the edit region (same page, or a modal drawer page).
- **Edit region:** display-only item key, module, type, source, version, Excel IDs, conflict IDs and review flag. Editable title, content (textarea with a character counter; warn above 1,600 characters, hard limit 4,000), item status (select), and **change note (required on save)**.
- **Review region:** review status (select) and review comment.
- **Buttons:**
  - **Save changes** → `update_item`. This creates a new version and re-embeds immediately. Message: "Saved as version N and re-embedded."
  - **Set review** → `set_review`.
  - **Retire** → `retire_item`, with a confirmation dialog.
  - **New item** → `create_item`. Key must start with `USER:`; module and type come from selects.
  - **Cancel**.
- **Validations:** mirror the package rules, and show package errors as inline messages.
- Remove the old app 120 items and processes (rule code, priority, close impact, metadata JSON, lock versions, and so on).

### 8.3 Page 98 — Knowledge Test and Publish
- **Ask a test question:** `P98_QUESTION` (textarea), `P98_TOP_K` (default 5, range 1–20), `P98_SCOPE` (Candidate / Published), `P98_MODULE` (optional). The **Search** button shows a report from `table(xxme_kb_pkg.search(...))`: rank, item key, title, module, distance (4 decimals), item status, review status, published, text.
- **Saved tests:** report on `xxme_kb_test_last_v` (code, type, module, question, expected keys, required, last result, last run). There's a form to add or edit a test (question, expected keys, forbidden keys, top K, type, module, required, enabled) and a **Run all tests** button (`run_tests('CANDIDATE')`, then a message with passed/total). You can drill down from a test to its run history.
- **Publish:** shows the last run result. Inputs `P98_INCLUDE_DRAFT` (switch, default off) and `P98_PUBLISH_NOTE` (required). The **Publish** button asks for confirmation and calls `publish`, then shows the count published. A package refusal (-20901) is shown as a clear message.

### 8.4 Page 99 — Knowledge History (rename from "Knowledge History and Source Requests")
- **Item picker:** `P99_ITEM_KEY`, a popup LOV over current items.
- **Versions report:** from `xxme_kb_history_v`, showing version, current flag, item status, review status, change note, created by/at and content. Select a version to compare it with the current version side by side.
- **Revert to selected version:** calls `revert_item`, with a confirmation dialog and a required change note.
- **Publish log:** report from `xxme_kb_publish_log`.
- Remove the source-request functionality; it's an app 120 concept and out of scope.

### 8.5 How to change the pages
1. **G0 (read-only):** `select version_no from apex_release;` Note the APEX version, then check SQLcl's `help apex export` for the options this version supports.
2. **G6 backup (read-only, ask first):** export app 128 **full** and **split** into `kb_build\apex_backup\` with `apex export -applicationid 128 ...`. Also export pages 96–99 as components (`-expComponents "PAGE:96 PAGE:97 PAGE:98 PAGE:99"`).
3. **Build the new pages** in `kb_build\apex_pages\`, one file per page: `page_00096.sql` … `page_00099.sql`. Keep the page IDs, the application ID (128) and workspace ID 100789.
   - The repo's `AGENTS.md` prefers **APEXlang** output over hand-edited exports. If the `apex` skill's `apexlang-compile` and `apexlang-deploy` give you a working path for single pages of app 128, use it.
   - Otherwise follow the repo's own precedent, `app128_page73_inv_recon\04_page_00073.sql`. It's a self-contained single-page 26.2 export: `import_begin` (release 26.2.0, workspace 100789, app 128) → `remove_page` → `create_page` and its components → `import_end`.
   - Say in the report which method you used.
4. **Import one page at a time,** with a separate user go for each, using the method chosen in step 3. **Never import a full application file.**
5. **If an import fails,** stop. Restore that page from the backup with the same mechanism, report the error and ask the user. Don't try a different method without asking.
6. **Rollback** for any page means re-importing that page from `apex_backup`.

### 8.6 Page testing
You can't log in to app 128 yourself. Don't ask for or type passwords. Prove the package behaviour in SQLcl (`08_verify.sql`). For the UI, either give the user the checklist below or, if the user signs in to app 128 in a browser you can drive, walk the checklist there:
1. Page 96 shows 137 items, all embedded, 0 published.
2. Page 97: filter module GL, then edit `EXCEL:GL-02`. Add a sentence and a change note, then save. Expect version 2, re-embedded, review status DRAFT.
3. Revert `EXCEL:GL-02` on page 99 to version 1. Expect version 3 with the original text.
4. Page 98: ask "Are unposted journals a blocker?" and expect `EXCEL:GL-02` in the top 5.
5. Page 98: Run all tests, and see the pass count.
6. Page 98: Publish **only if the user does it**. You don't publish.

**Leave the data clean:** after testing, revert any test edits so every item's current text equals corpus v2, and record the extra versions in the report.

---

## 9. File layout (create under `kb_build\`)

Follow the `app128_page73_inv_recon\` pattern: numbered scripts plus a `README.md` with the file manifest, deployment order and verification steps.

```
kb_build\
  README.md                       manifest + deployment order + UI checklist (like app128_page73_inv_recon\README.md)
  00_precheck.sql                 read-only: model, APEX version, privileges (incl. CREATE TYPE), name clashes, page 96-99 inventory
  01_tables.sql                   tables, index, sequence           + 01_tables_rollback.sql
  02_pkg.sql                      types, package spec + body        + 02_pkg_rollback.sql
  03_views.sql                    views                             + 03_views_rollback.sql
  gen_load.js -> 04_load_corpus_v2.sql
  05_embed.sql
  kb_tests_v1.json, gen_tests.js -> 06_load_tests.sql
  07_run_tests.sql
  08_verify.sql                   counts, idempotency, version/revert round-trip, search samples, object inventory (XXME_KB_* only)
  99_rollback_all.sql             drops every XXME_KB_* object in dependency order (never run without the user's go)
  apex_backup\                    exports taken BEFORE any page import
  apex_pages\                     the new page 96-99 files that were imported
  logs\                           every SQLcl run, spooled
  KB_BUILD_REPORT.md              your final report (section 11)
```

---

## 10. Execution order and approval gates

| Gate | Step | Writes? | Done when |
|---|---|---|---|
| G0 | Run `00_precheck.sql` | No (ask first) | Model OK (1024, FLOAT32); APEX version noted; CREATE TYPE known; no `XXME_KB%` objects; page 96–99 regions, items, processes and authorization listed |
| G1 | `01_tables.sql` | DDL | All tables, index and sequence created; `user_objects` shows them VALID |
| G2 | `02_pkg.sql`, `03_views.sql` | DDL | Types, package and views VALID; `user_errors` empty |
| G3 | `04_load_corpus_v2.sql` | DML | 137 current items; counts by source and status as in 7.1; a second run gives 0 new versions |
| G4 | `05_embed.sql` | DML | 137 embedded, 1024 dims, 0 pending; time recorded |
| G5 | `06_load_tests.sql`, `07_run_tests.sql` | DML | ≥ 40 tests loaded; results logged; ≥ 90% of required tests pass, or each failure analysed |
| G6 | APEX export backup | No (ask first) | Full and split exports in `apex_backup\` |
| G7–G10 | Import page 96, then 97, then 98, then 99 | APEX | Each page renders; no APEX errors in `apex_debug_messages` or `apex_workspace_activity_log` for that page |
| G11 | `08_verify.sql` + UI checklist (8.6) | DML (test edits, then reverted) | All checks pass; data back to corpus v2 text |
| — | Write `KB_BUILD_REPORT.md` | — | Then tell the user the build is ready for review |

At each gate, show the user what you are about to run and wait. If anything fails, stop, report, and ask; don't improvise around a failure.

---

## 11. Completion report (`kb_build\KB_BUILD_REPORT.md`): what the reviewer needs

1. **Summary:** what was built, and whether every acceptance criterion in section 12 is met (yes/no for each).
2. **Gate log:** for each gate, what ran, when, the user's go (quote it), the result, row counts, timings and the log file name.
3. **Objects created:** the exact list from `user_objects where object_name like 'XXME_KB%'`, all VALID.
4. **APEX changes:** pages changed, regions, items and processes added or removed per page, the authorization scheme used, the backup file names, and the APEX version.
5. **Test results:** pass/fail per test, with the top 5 keys and distances; an analysis per failure; proposed knowledge edits (not applied).
6. **Deviations** from this handoff, with the reason for each.
7. **Not done / not tested,** stated plainly.
8. **How to roll back** everything, step by step.

---

## 12. Acceptance criteria

- [ ] Only `XXME_KB_*` objects were created in `GL_ACCOUNTS`; no existing object was altered (compare `user_objects` before and after).
- [ ] App 115 is untouched. In app 128 only pages 96–99 changed (compare `apex_application_pages.last_updated_on`).
- [ ] 137 current items match corpus v2 exactly (keys, text, status); all are embedded with BGE (1024, FLOAT32); 0 pending; 0 published.
- [ ] Loading is idempotent; update → new version → re-embed works; revert works; retire removes the item from search; history is complete.
- [ ] Search returns ranked results in CANDIDATE scope, and PUBLISHED scope returns nothing until the user publishes.
- [ ] ≥ 40 saved tests; ≥ 90% of required tests pass in CANDIDATE scope; each failure is analysed.
- [ ] Publish refuses when required tests fail, unless forced. **Not executed by the agent.**
- [ ] Pages 96–99 render and follow section 8, with app 120 leftovers removed and authorization kept or applied as reported.
- [ ] Every write ran only after the user's explicit go; logs exist for every run; rollback scripts exist (not executed).

---

## 13. Out of scope (don't do)

- Page 50 (AI chat), APEX AI agents and tools, RAG source configuration, Bedrock credentials or the 403 fix (roadmap phases 3 and 5).
- Building any missing month-end report (roadmap phase 6).
- Changing any knowledge text, Excel files or corpus v2 files.
- Vector indexes. Exact search is enough for ~140 rows; propose one only if search takes more than 1 s.
- Any change on the 26AI database (app 120).

---

## 14. Known gotchas

- **Cold model:** the first `vector_embedding` call after idle can take seconds. Warm the model up before timing anything.
- **PL/SQL VECTOR variables:** avoid them. Do embedding and distance in SQL, as in section 6.
- **CREATE TYPE:** if it's missing, the pipelined search needs the SQL macro fallback; report this at G0.
- **APEX import identity:** the page files must import into workspace `GL_ACCOUNTS`, app 128. Check the workspace ID and app ID in `set_environment` before every import.
- **Commits in APEX processes:** don't commit inside page processes (except `embed_pending`, which commits per item by design).
- **Item keys contain colons** (`EXCEL:GL-02`). Escape them in URLs and page-item values, and use `apex_page.get_url` for links.
- **SQLcl timeout:** the 110 s `timeout` wrapper is for single quick scripts. Embedding is fast (~35 s), but run anything longer in the background and poll the spool file.

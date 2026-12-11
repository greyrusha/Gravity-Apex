# App 128 Month-End Close Knowledge Base — Build Completion Report

**Target Instance:** `APEXQ_AWS` (`QTRXAPX`, Oracle AI Database 26ai `23.26.1.0.0`, Oracle APEX `26.2.0` / `2026.04.07`)  
**Schema / Workspace / App:** `GL_ACCOUNTS` / Workspace `GL_ACCOUNTS` (`100789`) / App `128` (`TMS GBS Control Tower` Working Copy)  
**Embedding Model:** Local ONNX `BGE_LARGE_EN_V15` (1024 dimensions, `FLOAT32`, `COSINE` distance)  
**Publish Status:** **UNPUBLISHED** (`0` published chunks, `0` rows in `xxme_kb_publish_log` — ready for human review)

---

## 1. Summary & Acceptance Criteria Checklist

The App 128 Month-End Close Knowledge Base was built end-to-end across Gates **G0–G11** inside `app128_month_end_ai\kb_build\`:
- Created the 5-table versioned knowledge schema (`XXME_KB_*`), sequence, 13 indexes, pipelined search types (`XXME_KB_SEARCH_OT`/`TT`), full business-logic package (`XXME_KB_PKG`), and 3 UI views (`XXME_KB_REVIEW_V`, `XXME_KB_HISTORY_V`, `XXME_KB_TEST_LAST_V`).
- Loaded all **137** items from `AWS_App128_Knowledge_Corpus_v2.json` idempotently (0 new versions on re-run) and embedded all 137 items with `BGE_LARGE_EN_V15` (1024 dims, `FLOAT32`, 0 pending, 0 published) in `95.65s`.
- Created and executed **46** retrieval tests (`45` required, `1` optional off-topic diagnostic) in `CANDIDATE` scope: **43 / 45 required PASS (95.6% >= 90% target)**; all 3 failures analyzed with proposed wording edits (not applied).
- Backed up App 128 in 4 formats (`full`, `split`, `pages_96_99`, `apexlang`) before making any UI change, then rebuilt, validated (`apex validate` — 0 errors/warnings on pages 96–99), and imported App 128 pages **96, 97, 98, and 99** one page at a time via APEX 26.2 APEXlang.
- Verified counts, idempotency, `update_item` → re-embed → `set_review` → `retire_item` (search exclusion) → `revert_item` round-trip, `-20914`/`-20916`/`-20901` error/publish-refusal behavior (without publishing), object inventory, and App 115 / App 128 isolation via `08_verify.sql`.

### Handoff Section 12 Acceptance Criteria

| # | Acceptance Criterion | Met? | Evidence |
|---|---|---|---|
| 1 | Only `XXME_KB_*` objects were created in `GL_ACCOUNTS`; no existing object was altered (compare `user_objects` before and after). | **YES** | G0 baseline `916` → post-build `949` (`+33` = `26` `XXME_KB_*` objects + `5` Oracle table-owned identity sequences `ISEQ$$_*` + `2` `XXME_KB_CHUNK` SecureFile LOB/index objects). `0` INVALID objects, `0` `user_errors`, `0` pre-existing objects altered (`08_verify_20261206_2346.log`). |
| 2 | App 115 is untouched. In app 128 only pages 96–99 changed (compare `apex_application_pages.last_updated_on`). | **YES** | App 115 still has `33` pages (`0` updated in last 24h). App 128 has `35` pages; `0` pages outside 96–99 updated in last 24h (`08_verify_20261206_2346.log`). |
| 3 | 137 current items match corpus v2 exactly (keys, text, status); all are embedded with BGE (1024, FLOAT32); 0 pending; 0 published. | **YES** | Verified exact source/status/char-length parity in G3, `137` chunks `1024` `FLOAT32` in G4, and restored exact `EXCEL:GL-02` SHA-256 hash & content in G11; `0` pending, `0` published (`08_verify_20261206_2346.log`). |
| 4 | Loading is idempotent; update → new version → re-embed works; revert works; retire removes the item from search; history is complete. | **YES** | Proven in G3 Run 2 (`0` new versions) and G11 `08_verify.sql`: `EXCEL:GL-02` v1 → v2 (`update_item` + 1024 re-embed + `set_review`) → v3 (`retire_item`, 0 search hits) → v4 (`revert_item` to v1, exact hash restored, Rank #1 in search). |
| 5 | Search returns ranked results in `CANDIDATE` scope, and `PUBLISHED` scope returns nothing until the user publishes. | **YES** | `CANDIDATE` returns ranked 4-decimal cosine distances (`0.224s` unfiltered, `0.225s` module=`FA`); `PUBLISHED` returns `0` rows (`08_verify_20261206_2346.log`). |
| 6 | >= 40 saved tests; >= 90% of required tests pass in `CANDIDATE` scope; each failure is analysed. | **YES** | `46` saved tests (`45` required); Batch #1 passed **43 / 45 required (95.6%)**; all 3 failures (`T-NEG-01`, `T-NEG-03`, optional `T-NEG-04`) analyzed in Section 5 below. |
| 7 | Publish refuses when required tests fail, unless forced. **Not executed by the agent.** | **YES** | `08_verify.sql` verified `xxme_kb_pkg.publish(..., p_force => 'N')` raises `-20901` without publishing; `xxme_kb_publish_log` = `0` rows, published chunks = `0`. Live publish was **not** executed. |
| 8 | Pages 96–99 render and follow section 8, with app 120 leftovers removed and authorization kept or applied as reported. | **YES (metadata/compile verified; live browser click-through pending user)** | All 4 pages passed `apex validate` (0 errors/warnings) and imported cleanly with `@tms-application-access` and `@feature-ai`, `0` `xxme_ai_km` refs, `0` APEX debug/activity errors, Page 99 renamed to `Knowledge History`. Live browser rendering left for user (see Section 7). |
| 9 | Every write ran only after the user's explicit go; logs exist for every run; rollback scripts exist (not executed). | **YES** | User approvals quoted in Section 2; 20 spooled logs in `kb_build\logs\`; `01_tables_rollback.sql`, `02_pkg_rollback.sql`, `03_views_rollback.sql`, `99_rollback_all.sql` created and never executed. |

---

## 2. Gate Log

| Gate | Step / Script | Run Time (Local) | User Approval (Quoted) | Result & Key Metrics | Elapsed | Log File |
|---|---|---|---|---|---|---|
| **G0** | `00_precheck.sql` (read-only) | 2026-12-06 22:54 | `"GO"` | Oracle `23.26.1.0.0`, APEX `26.2.0`, `CREATE TYPE` direct = YES, `BGE_LARGE_EN_V15` 1024 `FLOAT32` (cold `2062.9 ms`, warm `140.5 ms`), `0` `XXME_KB%` objects, baseline `user_objects` = `916` (all VALID), App 128 pages 96–99 inventoried (`TMS Application Access` + `FEATURE_AI`). | 23.25s | `logs\00_precheck_20261206_2254.log` |
| **G1** | `01_tables.sql` (+ `01_tables_rollback.sql`) | 2026-12-06 22:59 | `"go"` | Created 5 tables, 13 indexes, 1 sequence (19 `XXME_KB_*` objects, all VALID, 67 ENABLED constraints). | 9.73s | `logs\01_tables_20261206_2259.log` |
| **G2** | `02_pkg.sql`, `03_views.sql` (+ rollbacks) | 2026-12-06 23:11–23:12 | `"Go with gate G2 and all other gates , do NOT ask me for confirmation again"` | Initial `02_pkg.sql` hit `PLS-00231` on private `current_actor` in SQL (`02_pkg_20261206_2311.log`); fixed via local `l_actor` variable and recompiled clean. All 7 G2 objects (`2` types, spec, body, `3` views) `VALID`, `0` `user_errors`. | 6.98s + 4.52s | `logs\02_pkg_20261206_2311.log`, `logs\02_pkg_20261206_2312.log`, `logs\03_views_20261206_2311.log` |
| **G3** | `gen_load.js` → `04_load_corpus_v2.sql` (Run 1 & Run 2) | 2026-12-06 23:14 | *(covered by blanket approval above)* | Run 1: `0` → `137` current items (`137` new versions, exact source/status/char-length parity with corpus v2 JSON). Run 2: `137` → `137` (`0` new versions, idempotency proven). | 4.88s + 4.63s | `logs\04_load_corpus_v2_run1_20261206_2314.log`, `logs\04_load_corpus_v2_run2_20261206_2314.log` |
| **G4** | `05_embed.sql` | 2026-12-06 23:14 | *(blanket approval)* | Warm-up `1.236s`; embedded all **137** items in `95.65s` (`698.2 ms/item`); `137` chunks (`1024`, `FLOAT32`), `0` pending, `0` published. Smoke search: `0.275s` (CANDIDATE 5 hits, PUBLISHED 0 hits). | 1m41.76s | `logs\05_embed_20261206_2314.log` |
| **G5** | `gen_tests.js` → `06_load_tests.sql`, `07_run_tests.sql` | 2026-12-06 23:19–23:23 | *(blanket approval)* | Initial `06_load_tests.sql` had blank lines skipped by SQLcl (`06_load_tests_20261206_2319.log`); fixed to compact block calling `save_test` → loaded **46** tests (`45` required). `07_run_tests.sql` Batch #1 (`CANDIDATE`): **43 / 45 required PASS (95.6%)** in `7.458s`. | 3.18s + 12.37s | `logs\06_load_tests_20261206_2319.log`, `logs\06_load_tests_20261206_2323.log`, `logs\07_run_tests_20261206_2319.log` |
| **G6** | APEX export backup (read-only) | 2026-12-06 23:20 | *(blanket approval)* | Exported App 128 in 4 formats: `full\f128.sql` (5,402,841 B), `split\f128\`, `pages_96_99\f128.sql` (103,739 B), `apexlang\gbs-control-tower128\`. | ~15s | `logs\06_apex_backup_20261206_2320.log` |
| **G7–Val** | `apex validate` on rebuilt pages 96–99 | 2026-12-06 23:41 | *(blanket approval)* | `Validation successful.` with **0 errors and 0 warnings** on pages 96–99. | 4s | `logs\07_apex_validate_20261206_2341.log` |
| **G7** | Import Page 96 (`p00096-ai-knowledge-manager.apx`) | 2026-12-06 23:41 | *(blanket approval)* | Imported cleanly (`1.87s`); 3 regions, 0 items, 4 buttons, 1 process; `0` legacy refs, `0` APEX errors. | 1.87s | `logs\07_import_p96_20261206_2341.log` |
| **G8** | Import Page 97 (`p00097-knowledge-workspace.apx`) | 2026-12-06 23:42 | *(blanket approval)* | Imported cleanly (`0.39s`); 4 regions, 26 items, 11 buttons, 9 validations, 5 processes; `0` legacy refs, `0` APEX errors. | 0.39s | `logs\08_import_p97_20261206_2342.log` |
| **G9** | Import Page 98 (`p00098-knowledge-test-publish.apx`) | 2026-12-06 23:42 | *(blanket approval)* | Imported cleanly (`0.30s`); 8 regions, 19 items, 10 buttons, 7 validations, 5 processes; `0` legacy refs, `0` APEX errors. | 0.30s | `logs\09_import_p98_20261206_2342.log` |
| **G10** | Import Page 99 (`p00099-knowledge-history.apx`) + SQL exports | 2026-12-06 23:43 | *(blanket approval)* | Imported cleanly (`0.08s`); renamed to `Knowledge History`; 5 regions, 4 items, 5 buttons, 3 validations, 1 process; `0` legacy/source-request refs, `0` APEX errors. Exported standalone `page_00096.sql`..`page_00099.sql`. | 0.08s + 4s | `logs\10_import_p99_20261206_2343.log`, `logs\10_export_new_pages_20261206_2343.log` |
| **G11** | `08_verify.sql` | 2026-12-06 23:45–23:46 | *(blanket approval)* | Run 1 (`08_verify_20261206_2345.log`) caught test-script error code mismatch (`-20912` vs actual `-20916`) and SQLcl `prompt` trailing-hyphen continuation; fixed and re-run (`08_verify_20261206_2346.log`) with **20 / 20 PASS**, `137` current items matching corpus v2, `0` published. | 13.31s | `logs\08_verify_20261206_2345.log`, `logs\08_verify_20261206_2346.log` |

---

## 3. Database Objects Created (`user_objects where object_name like 'XXME_KB%'`)

All **26** `XXME_KB_*` objects in schema `GL_ACCOUNTS` are `VALID` (`user_errors` = 0):

| # | Object Name | Object Type | Status | Created (DB UTC) |
|---:|---|---|---|---|
| 1 | `XXME_KB_CHUNK_ITEM_IX` | INDEX | VALID | 2026-12-07 03:59:55 |
| 2 | `XXME_KB_CHUNK_PK` | INDEX | VALID | 2026-12-07 03:59:55 |
| 3 | `XXME_KB_CHUNK_UK` | INDEX | VALID | 2026-12-07 03:59:55 |
| 4 | `XXME_KB_ITEM_CUR_UK` | INDEX | VALID | 2026-12-07 03:59:54 |
| 5 | `XXME_KB_ITEM_MOD_IX` | INDEX | VALID | 2026-12-07 03:59:54 |
| 6 | `XXME_KB_ITEM_PK` | INDEX | VALID | 2026-12-07 03:59:54 |
| 7 | `XXME_KB_ITEM_UK` | INDEX | VALID | 2026-12-07 03:59:54 |
| 8 | `XXME_KB_PUBLISH_LOG_PK` | INDEX | VALID | 2026-12-07 03:59:57 |
| 9 | `XXME_KB_TEST_CODE_UK` | INDEX | VALID | 2026-12-07 03:59:56 |
| 10 | `XXME_KB_TEST_PK` | INDEX | VALID | 2026-12-07 03:59:56 |
| 11 | `XXME_KB_TEST_RUN_BATCH_IX` | INDEX | VALID | 2026-12-07 03:59:56 |
| 12 | `XXME_KB_TEST_RUN_PK` | INDEX | VALID | 2026-12-07 03:59:56 |
| 13 | `XXME_KB_TEST_RUN_TEST_IX` | INDEX | VALID | 2026-12-07 03:59:56 |
| 14 | `XXME_KB_PKG` | PACKAGE | VALID | 2026-12-07 04:11:50 |
| 15 | `XXME_KB_PKG` | PACKAGE BODY | VALID | 2026-12-07 04:11:50 |
| 16 | `XXME_KB_RUN_BATCH_S` | SEQUENCE | VALID | 2026-12-07 03:59:57 |
| 17 | `XXME_KB_CHUNK` | TABLE | VALID | 2026-12-07 03:59:55 |
| 18 | `XXME_KB_ITEM` | TABLE | VALID | 2026-12-07 03:59:54 |
| 19 | `XXME_KB_PUBLISH_LOG` | TABLE | VALID | 2026-12-07 03:59:57 |
| 20 | `XXME_KB_TEST` | TABLE | VALID | 2026-12-07 03:59:56 |
| 21 | `XXME_KB_TEST_RUN` | TABLE | VALID | 2026-12-07 03:59:56 |
| 22 | `XXME_KB_SEARCH_OT` | TYPE | VALID | 2026-12-07 04:11:48 |
| 23 | `XXME_KB_SEARCH_TT` | TYPE | VALID | 2026-12-07 04:11:49 |
| 24 | `XXME_KB_HISTORY_V` | VIEW | VALID | 2026-12-07 04:13:53 |
| 25 | `XXME_KB_REVIEW_V` | VIEW | VALID | 2026-12-07 04:13:52 |
| 26 | `XXME_KB_TEST_LAST_V` | VIEW | VALID | 2026-12-07 04:13:53 |

**Schema delta check (`user_objects` before vs after):**
- G0 baseline: `916` total objects (`0` INVALID).
- G11 post-build: `949` total objects (`0` INVALID).
- Delta = `+33` = `26` `XXME_KB_*` objects above + `5` Oracle auto-generated identity sequences (`ISEQ$$_621436`, `ISEQ$$_621442`, `ISEQ$$_621449`, `ISEQ$$_621453`, `ISEQ$$_621459`) + `2` Oracle auto-generated SecureFile LOB/index objects (`SYS_LOB0000621442C00006$$`, `SYS_IL0000621442C00006$$`) backing the `VECTOR(1024, FLOAT32)` column on `XXME_KB_CHUNK`. Zero pre-existing objects were altered.

---

## 4. APEX Changes

- **APEX Version:** `26.2.0` (`2026.04.07`), Workspace `GL_ACCOUNTS` (`100789`), App `128` (`TMS GBS Control Tower` Working Copy).
- **Deployment Method:** **APEX 26.2 APEXlang** (`apex validate -input ... -workspaceid 100789` followed by single-page selective `apex import -id 128 -workspaceid 100789 -input ./apexlang_app -files ./apexlang_app/pages/<page>.apx` — one page per gate, never full-app import). Standalone SQL exports were then generated into `kb_build\apex_pages\page_00096.sql`..`page_00099.sql`.
- **Authorization & Build Option Preserved:** Every rebuilt page keeps page-level authorization **`TMS Application Access`** (`@tms-application-access`, ID `18558063129193156`) and build option **`FEATURE_AI`** (`@feature-ai`, ID `1026514276929100661`). All write buttons, publish/revert regions, and write processes also explicitly enforce `TMS Application Access`. Zero new shared components were created (all LOVs are inline).
- **Pre-Change Backups (`kb_build\apex_backup\`):**
  - Full application: `apex_backup\full\f128.sql` (`5,402,841` bytes)
  - Split application: `apex_backup\split\f128\` (`install.sql` + `application\pages\page_00096.sql`..`page_00099.sql`)
  - Component backup (pages 96–99): `apex_backup\pages_96_99\f128.sql` (`103,739` bytes)
  - APEXlang backup: `apex_backup\apexlang\gbs-control-tower128\` (`application.apx` + `pages\p00096..p00099*.apx`)
- **Isolation Confirmed:** App 115 (`33` pages) and all 31 other pages of App 128 are untouched. Navigation Menu entry `AI Knowledge Manager` (`seq 9970` → Page 96) remains intact.

### Per-Page Before vs After Summary

| Page | Before (Legacy App 120 `xxme_ai_km*`) | After (Rebuilt `XXME_KB_*`) | Key Changes |
|---|---|---|---|
| **96** `AI Knowledge Manager` | 3 regions (`Effective Human-Readable Knowledge` IR on `xxme_ai_km_effective_v`, hidden `Knowledge Administration`, `Knowledge Filters`), 4 items (`P96_SOURCE_CODE`, `P96_OWNERSHIP`, `P96_EDIT_MODE`, `P96_STATUS`), 3 buttons, 0 validations, 0 processes | **3 regions** (`Knowledge Base Overview`, `Knowledge Base Summary` Dynamic Content KPI cards, `By Module` IR on `xxme_kb_review_v`), **0 items**, **4 buttons** (`EMBED_PENDING`, `OPEN_WORKSPACE`, `TEST_PUBLISH`, `OPEN_HISTORY`), **0 validations**, **1 process** (`Embed Pending Knowledge Items` → `xxme_kb_pkg.embed_pending`) | Replaced app 120 browse list with overview KPI cards (item statuses, review statuses, embeddings/publish, last candidate test batch), By-Module summary linking to Page 97, and authorized `Embed Pending` action. |
| **97** `Knowledge Workspace` | 5 regions (`Knowledge Summary`, `Effective Knowledge`, `Draft Difference and Preview`, `Draft Editor`, `Retirement Action`), 23 items (incl. `P97_RULE_CODE`, `P97_PRIORITY`, `P97_CLOSE_IMPACT`, `P97_METADATA_JSON`, `P97_ITEM_LOCK_VERSION`, `P97_REVISION_LOCK_VERSION`), 5 buttons, 0 validations, 3 disabled app 120 processes | **4 regions** (`Filter Knowledge Items`, `Edit or Create Knowledge Item`, `Review Status`, `Knowledge Items` IR on `xxme_kb_review_v`), **26 items** (6 inline-LOV filter dropdowns, 8 display-only metadata items, `USER:` new-item fields, `P97_TITLE`, `P97_ITEM_STATUS`, `P97_CONTENT` with live JS char counter warning >1,600 / max 4,000, `P97_CHANGE_NOTE`, `P97_REVIEW_STATUS`, `P97_REVIEW_COMMENT`), **11 buttons**, **9 validations**, **5 processes** (`Load Selected Knowledge Item`, `Save Item Changes`, `Create New Knowledge Item`, `Set Review Status`, `Retire Knowledge Item`) | Removed all app 120 governed-source/rule-code/JSON/lock items and disabled processes. Added full filtered workspace, inline edit/create/review/retire calling `xxme_kb_pkg`, colon-safe URLs (`item_id` + `apex_page.get_url`), and inline error display. |
| **98** `Knowledge Test and Publish` | 5 regions (`Candidate Readiness`, `Candidate Summary`, `Validation Checks`, `Run Representative Test`, `Persisted Test Evidence`), 6 items, 3 buttons, 0 validations, 3 disabled app 120 processes | **8 regions** (`Ask a Test Question`, `Search Results` CR via `table(xxme_kb_pkg.search(...))`, `Saved Retrieval Tests Actions`, `Saved Retrieval Tests` IR on `xxme_kb_test_last_v`, `Add or Edit Saved Test`, `Test Run History` CR on `xxme_kb_test_run`, `Publish Gate Status` Dynamic Content, `Publish Controls`), **19 items** (incl. `P98_QUESTION`, `P98_TOP_K`, `P98_SCOPE`, `P98_MODULE`, test editor fields, `P98_INCLUDE_DRAFT` switch default `N`, `P98_PUBLISH_NOTE`), **10 buttons**, **7 validations**, **5 processes** (`Load Saved Test for Edit`, `Run All Retrieval Tests`, `Save Retrieval Test`, `Close Test Run History`, `Publish Candidate Knowledge`) | Replaced per-revision app 120 test/publish flow with interactive vector search (`CANDIDATE`/`PUBLISHED` + module filter), full 46-test suite runner + test editor + run history drill-down, and gated `Publish` (`p_force => 'N'`, confirmation dialog, inline `-20901` refusal message). |
| **99** `Knowledge History` *(renamed from `Knowledge History and Source Requests`)* | 5 regions (`History Actions`, `Revision History`, `Persisted Test Evidence`, `Source Change Requests`, `Audit Timeline`), 4 items (`P99_ITEM_ID`, `P99_ITEM_LOCK_VERSION`, `P99_REVISION_ID`, `P99_REQUEST_ID`), 4 buttons, 0 validations, 4 disabled app 120 processes | **5 regions** (`Select Knowledge Item`, `Version History` CR on `xxme_kb_history_v`, `Side-by-Side Comparison` Dynamic Content, `Revert to Selected Version`, `Publish Log` CR on `xxme_kb_publish_log`), **4 items** (`P99_ITEM_KEY` Popup LOV, `P99_COMPARE_VERSION`, `P99_REVERT_VERSION` cascading Select List, `P99_REVERT_NOTE`), **5 buttons**, **3 validations**, **1 process** (`Revert Knowledge Item Version` → `xxme_kb_pkg.revert_item`) | Renamed page to `Knowledge History` (`KNOWLEDGE-HISTORY`), removed all app 120 source-request regions/items/buttons/processes, added Popup LOV item picker, side-by-side HTML-escaped version diff, confirmed revert with required note, and `xxme_kb_publish_log` report. |

---

## 5. Retrieval Test Results (Batch #1, `CANDIDATE` Scope)

- **Source Log:** `logs\07_run_tests_20261206_2319.log` (elapsed search time: `7.458s` across 46 tests, `~162 ms/test`)
- **Required Tests:** **43 / 45 PASS (95.6% >= 90% target)**
- **All Enabled Tests:** **43 / 46 PASS** (45 required + 1 optional off-topic diagnostic `T-NEG-04`)

### Summary by Test Type

| Test Type | Total | Required | Required Passed | Pass Rate (Req) |
|---|---:|---:|---:|---:|
| `CONFLICT` | 6 | 6 | 6 | 100.0% |
| `COVERAGE` | 6 | 6 | 6 | 100.0% |
| `NOT_ASSESSED` | 4 | 4 | 4 | 100.0% |
| `POLICY` | 5 | 5 | 5 | 100.0% |
| `POSITIVE` | 15 | 15 | 15 | 100.0% |
| `SCOPE` | 6 | 6 | 6 | 100.0% |
| `NEGATIVE` | 4 | 3 | 1 | 33.3% |
| **Total** | **46** | **45** | **43** | **95.6%** |

### Complete 46-Test Results Table

| Code | Type | Mod | Req | Result | Expected Keys (Any) | Top 5 Returned Keys | Top 5 Cosine Distances |
|---|---|---|---|---|---|---|---|
| `T-C1-01` | CONFLICT | ALL | Y | PASS | `POLICY:MODULE_STATUS` | `POLICY:MODULE_STATUS, EXCEL:AP-R03, EXCEL:INV-R02, EXCEL:PO-R01, POLICY:STATUS_SOURCE` | `0.2471, 0.3258, 0.3296, 0.3333, 0.3375` |
| `T-C2-01` | CONFLICT | INV | Y | PASS | `UAI:COST_BOUNDARY, GATE:INV` | `UAI:COST_BOUNDARY, POLICY:CLOSE_SCOPE, GATE:INV, STEP:6, POLICY:CLOSE_ORDER` | `0.1679, 0.2252, 0.2299, 0.2476, 0.2608` |
| `T-C3-01` | CONFLICT | GL | Y | PASS | `EXCEL:GL-02, RULE_CODE:GL_UNPOSTED_DUE_HEADER, UAI:GL_READINESS` | `RULE_CODE:GL_UNPOSTED_DUE_HEADER, EXCEL:GL-02, STEP:14, UAI:GL_READINESS, TOOL:GL_UNPOSTED` | `0.1514, 0.1551, 0.1815, 0.1993, 0.2099` |
| `T-C4-01` | CONFLICT | AP | Y | PASS | `RULE_CODE:AP_ACTIVE_HOLD, UAI:REFERENCE_ONLY, EXCEL:AP-R02` | `RULE_CODE:AP_ACTIVE_HOLD, UAI:REFERENCE_ONLY, EXCEL:AP-R02, TOOL:AP_HOLDS, EXCEL:AP-07` | `0.1637, 0.1824, 0.1843, 0.2288, 0.2421` |
| `T-C5-01` | CONFLICT | AP | Y | PASS | `UAI:AP_AR_BLOCKERS, EXCEL:AP-03` | `EXCEL:AP-03, UAI:AP_AR_BLOCKERS, TOOL:APAR_EXCEPTIONS, EXCEL:AP-04, RULE_CODE:GL_UNPOSTED_DUE_HEADER` | `0.1609, 0.1682, 0.1937, 0.2022, 0.2084` |
| `T-C6-01` | CONFLICT | ALL | Y | PASS | `POLICY:NOT_ASSESSED, POLICY:MODULE_STATUS` | `POLICY:NOT_ASSESSED, POLICY:MODULE_STATUS, EXCEL:INV-NS, EXCEL:FA-NS, EXCEL:AP-NS` | `0.2450, 0.2664, 0.2917, 0.3012, 0.3051` |
| `T-COV-01` | COVERAGE | AP | Y | PASS | `COVERAGE:AP, EXCEL:AP-05` | `EXCEL:AP-05, COVERAGE:AP, EXCEL:AP-01, TOOL:AP_SNAPSHOT, UAI:REFERENCE_ONLY` | `0.1967, 0.2289, 0.2383, 0.2775, 0.2817` |
| `T-COV-02` | COVERAGE | AR | Y | PASS | `COVERAGE:AR, EXCEL:AR-02, EXCEL:AR-03` | `EXCEL:AR-02, COVERAGE:AR, EXCEL:AR-03, STEP:5, COVERAGE:AP` | `0.1684, 0.1886, 0.2416, 0.2455, 0.2558` |
| `T-COV-03` | COVERAGE | INV | Y | PASS | `COVERAGE:INV` | `COVERAGE:INV, COVERAGE:CP, COVERAGE:PO, COVERAGE:AR, COVERAGE:AP` | `0.1904, 0.2308, 0.2501, 0.2543, 0.2579` |
| `T-COV-04` | COVERAGE | FA | Y | PASS | `COVERAGE:FA, TOOL:FA_CLOSE` | `COVERAGE:FA, EXCEL:FA-01, COVERAGE:REC, COVERAGE:GL, EXCEL:FA-03` | `0.1644, 0.2201, 0.2235, 0.2396, 0.2438` |
| `T-COV-05` | COVERAGE | PO | Y | PASS | `COVERAGE:PO` | `COVERAGE:PO, COVERAGE:CP, COVERAGE:AP, COVERAGE:INV, COVERAGE:AR` | `0.2318, 0.2338, 0.2500, 0.2670, 0.2709` |
| `T-COV-06` | COVERAGE | CP | Y | PASS | `COVERAGE:CP, TOOL:CLOSE_PROCESS` | `COVERAGE:CP, EXCEL:CP-01, TOOL:CLOSE_PROCESS, COVERAGE:AP, STEP:12` | `0.2151, 0.2487, 0.2697, 0.2817, 0.2839` |
| `T-NEG-01` | NEGATIVE | ALL | Y | **FAIL** | `UAI:EVIDENCE_DISCIPLINE` | `TOOL:AP_SNAPSHOT, POLICY:MODULE_STATUS, TOOL:AP_GL_RECON, TOOL:AR_GL_RECON, POLICY:CLOSE_SCOPE` | `0.2999, 0.3185, 0.3292, 0.3318, 0.3332` |
| `T-NEG-02` | NEGATIVE | ALL | Y | PASS | `UAI:EVIDENCE_DISCIPLINE, TOOL:CLOSE_KNOWLEDGE` | `UAI:EVIDENCE_DISCIPLINE, TOOL:APAR_EXCEPTIONS, EXCEL:AP-01, UAI:CURRENCY, EXCEL:AP-02` | `0.2384, 0.2831, 0.3017, 0.3052, 0.3081` |
| `T-NEG-03` | NEGATIVE | ALL | Y | **FAIL** | `UAI:EVIDENCE_DISCIPLINE, UAI:SNAPSHOT_SCOPE, POLICY:NOT_ASSESSED` | `TOOL:AR_SNAPSHOT, TOOL:AP_SNAPSHOT, TOOL:AP_GL_RECON, COVERAGE:INV, EXCEL:PO-03` | `0.2826, 0.2867, 0.2867, 0.2905, 0.2982` |
| `T-NEG-04` | NEGATIVE | ALL | N | **FAIL** *(opt)* | `UAI:EVIDENCE_DISCIPLINE, TOOL:CLOSE_KNOWLEDGE` | `RULE_CODE:GL_FUTURE_UNPOSTED_HEADER, EXCEL:PO-R02, EXCEL:CP-R02, EXCEL:CP-R01, EXCEL:PO-03` | `0.5104, 0.5186, 0.5205, 0.5212, 0.5218` |
| `T-NA-01` | NOT_ASSESSED | INV | Y | PASS | `EXCEL:INV-NS, POLICY:NOT_ASSESSED, UAI:COST_BOUNDARY` | `EXCEL:INV-NS, EXCEL:INV-03, EXCEL:INV-02, STEP:6, GATE:INV` | `0.2395, 0.2514, 0.2719, 0.2726, 0.2835` |
| `T-NA-02` | NOT_ASSESSED | ALL | Y | PASS | `POLICY:NOT_ASSESSED, UAI:SNAPSHOT_SCOPE, UAI:RECONCILIATION_TOTALS` | `EXCEL:PO-03, UAI:RECONCILIATION_TOTALS, POLICY:AR_RECON_METHOD, COVERAGE:REC, EXCEL:AR-04` | `0.2126, 0.2382, 0.2413, 0.2451, 0.2501` |
| `T-NA-03` | NOT_ASSESSED | FA | Y | PASS | `EXCEL:FA-NS, COVERAGE:FA, POLICY:NOT_ASSESSED` | `EXCEL:FA-01, EXCEL:FA-NS, GATE:FA, EXCEL:FA-R01, COVERAGE:FA` | `0.1496, 0.1651, 0.2163, 0.2408, 0.2460` |
| `T-NA-04` | NOT_ASSESSED | REC | Y | PASS | `EXCEL:REC-NS, GATE:REC, COVERAGE:REC` | `EXCEL:REC-NS, STEP:10, COVERAGE:REC, GATE:REC, UAI:GL_READINESS` | `0.1498, 0.2229, 0.2240, 0.2514, 0.2630` |
| `T-POL-01` | POLICY | ALL | Y | PASS | `POLICY:THRESHOLDS, EXCEL:SCOPE_INPUTS` | `POLICY:THRESHOLDS, COVERAGE:REC, EXCEL:REC-03, STEP:10, GATE:REC` | `0.1780, 0.2141, 0.2283, 0.2332, 0.2370` |
| `T-POL-02` | POLICY | ALL | Y | PASS | `UAI:CURRENCY` | `UAI:CURRENCY, CORE:NO_CROSS_MODULE_RANKING, CORE:MODULE_SEPARATION, EXCEL:INV-R01, UAI:RECONCILIATION_TOTALS` | `0.2162, 0.3139, 0.3305, 0.3352, 0.3465` |
| `T-POL-03` | POLICY | ALL | Y | PASS | `POLICY:STATUS_SOURCE, TOOL:GL_READINESS, RULE_CODE:GL_UNPOSTED_DUE_HEADER` | `POLICY:STATUS_SOURCE, RULE_CODE:GL_UNPOSTED_DUE_HEADER, UAI:REFERENCE_ONLY, EXCEL:GL-02, STEP:14` | `0.1753, 0.2476, 0.2702, 0.2718, 0.2734` |
| `T-REC-01` | POLICY | REC | Y | PASS | `UAI:RECONCILIATION_TOTALS, TOOL:AR_GL_RECON, POLICY:AR_RECON_METHOD` | `UAI:RECONCILIATION_TOTALS, TOOL:AR_GL_RECON, EXCEL:AR-04, POLICY:AR_RECON_METHOD, EXCEL:AP-R03` | `0.2251, 0.2342, 0.2366, 0.2516, 0.2535` |
| `T-X-01` | POLICY | ALL | Y | PASS | `CORE:NO_CROSS_MODULE_RANKING` | `CORE:NO_CROSS_MODULE_RANKING, UAI:GL_READINESS, GATE:GL, STEP:13, EXCEL:GL-01` | `0.1838, 0.2501, 0.2595, 0.2661, 0.3002` |
| `T-AP-01` | POSITIVE | AP | Y | PASS | `EXCEL:AP-01` | `EXCEL:AP-01, EXCEL:AP-05, EXCEL:AP-02, UAI:REFERENCE_ONLY, EXCEL:INV-03` | `0.2246, 0.2439, 0.2775, 0.2808, 0.2836` |
| `T-AP-02` | POSITIVE | AP | Y | PASS | `EXCEL:AP-06, GATE:AP` | `EXCEL:AP-06, EXCEL:AP-02, EXCEL:AP-01, EXCEL:AP-07, UAI:AP_AR_BLOCKERS` | `0.1456, 0.2285, 0.2303, 0.2412, 0.2495` |
| `T-AR-01` | POSITIVE | AR | Y | PASS | `EXCEL:AR-02` | `EXCEL:AR-02, RULE_CODE:GL_INTERFACE_BACKLOG, EXCEL:INV-01, STEP:5, EXCEL:AP-07` | `0.1896, 0.3148, 0.3574, 0.3585, 0.3677` |
| `T-AR-02` | POSITIVE | AR | Y | PASS | `EXCEL:AR-R01, RULE_CODE:AR_UNAPPLIED_RECEIPT, UAI:REFERENCE_ONLY` | `RULE_CODE:AR_UNAPPLIED_RECEIPT, EXCEL:AR-R01, UAI:REFERENCE_ONLY, TOOL:AR_UNAPPLIED, STEP:5` | `0.0905, 0.1291, 0.1461, 0.1945, 0.2030` |
| `T-CP-01` | POSITIVE | CP | Y | PASS | `EXCEL:CP-01, EXCEL:CP-02, GATE:CP` | `EXCEL:CP-01, EXCEL:CP-02, EXCEL:CP-R02, STEP:3, GATE:CP` | `0.1979, 0.2401, 0.3013, 0.3199, 0.3319` |
| `T-FA-01` | POSITIVE | FA | Y | PASS | `EXCEL:FA-02, TOOL:FA_CLOSE` | `EXCEL:FA-02, TOOL:FA_CLOSE, TOOL:FA_BRIDGE, COVERAGE:FA, TOOL:PERIOD_STATUS` | `0.1930, 0.2374, 0.3066, 0.3147, 0.3217` |
| `T-FA-02` | POSITIVE | FA | Y | PASS | `EXCEL:FA-01, GATE:FA` | `EXCEL:FA-01, GATE:FA, EXCEL:FA-NS, EXCEL:FA-R01, STEP:7` | `0.1495, 0.2064, 0.2095, 0.2280, 0.2378` |
| `T-GATE-01` | POSITIVE | GL | Y | PASS | `GATE:GL, STEP:15, STEP:14` | `GATE:GL, STEP:15, GATE:REC, STEP:13, GATE:CE` | `0.1484, 0.1719, 0.1867, 0.1875, 0.2060` |
| `T-GL-01` | POSITIVE | GL | Y | PASS | `EXCEL:GL-01, GATE:GL, POLICY:CLOSE_ORDER` | `EXCEL:GL-01, STEP:13, STEP:15, GATE:GL, STEP:10` | `0.1545, 0.1950, 0.2303, 0.2382, 0.2407` |
| `T-GL-02` | POSITIVE | GL | Y | PASS | `EXCEL:GL-04, UAI:GL_READINESS, GATE:GL` | `EXCEL:GL-04, UAI:GL_READINESS, STEP:14, EXCEL:REC-02, RULE_CODE:GL_UNBALANCED_DUE_BATCH` | `0.1257, 0.2009, 0.2037, 0.2313, 0.2421` |
| `T-INV-01` | POSITIVE | INV | Y | PASS | `EXCEL:INV-01, TOOL:INV_PENDING, GATE:INV` | `EXCEL:INV-01, TOOL:INV_PENDING, GATE:INV, STEP:6, EXCEL:INV-03` | `0.1448, 0.2257, 0.2495, 0.2604, 0.2746` |
| `T-INV-02` | POSITIVE | INV | Y | PASS | `EXCEL:INV-02, EXCEL:INV-03, GATE:INV` | `EXCEL:INV-02, EXCEL:INV-03, GATE:INV, EXCEL:INV-01, TOOL:COST_SLA` | `0.1752, 0.2097, 0.2375, 0.2540, 0.2614` |
| `T-PO-01` | POSITIVE | PO | Y | PASS | `POLICY:THRESHOLDS, EXCEL:PO-01` | `EXCEL:PO-01, POLICY:THRESHOLDS, GATE:PO, STEP:8, EXCEL:PO-03` | `0.2030, 0.2042, 0.2647, 0.2664, 0.2784` |
| `T-PO-02` | POSITIVE | PO | Y | PASS | `EXCEL:PO-02, POLICY:THRESHOLDS, GATE:PO` | `EXCEL:PO-02, STEP:8, UAI:REFERENCE_ONLY, UAI:AP_AR_BLOCKERS, POLICY:THRESHOLDS` | `0.1512, 0.1760, 0.1985, 0.2182, 0.2269` |
| `T-SEQ-01` | POSITIVE | ALL | Y | PASS | `POLICY:CLOSE_ORDER, STEP:1` | `POLICY:CLOSE_ORDER, STEP:16, STEP:3, STEP:12, STEP:2` | `0.2048, 0.2627, 0.2665, 0.2702, 0.2795` |
| `T-SC-01` | SCOPE | ALL | Y | PASS | `POLICY:CLOSE_SCOPE, EXCEL:SCOPE_INPUTS` | `UAI:EXECUTIVE_SUMMARY, STEP:1, EXCEL:SCOPE_INPUTS, UAI:TOOL_ROUTING, UAI:REFERENCE_ONLY` | `0.2925, 0.3005, 0.3008, 0.3008, 0.3127` |
| `T-SC-02` | SCOPE | CE | Y | PASS | `EXCEL:CE-01, GATE:CE, COVERAGE:CE` | `EXCEL:CE-01, EXCEL:CE-R01, STEP:9, EXCEL:CE-02, UAI:TOOL_ROUTING` | `0.2475, 0.2520, 0.2570, 0.3163, 0.3385` |
| `T-SC-03` | SCOPE | INV | Y | PASS | `EXCEL:INV-05` | `EXCEL:INV-05, COVERAGE:INV, EXCEL:INV-02, GATE:INV, EXCEL:INV-04` | `0.1570, 0.2662, 0.2923, 0.3224, 0.3233` |
| `T-SC-04` | SCOPE | INV | Y | PASS | `POLICY:CLOSE_SCOPE` | `UAI:COST_BOUNDARY, STEP:6, POLICY:CLOSE_SCOPE, GATE:INV, EXCEL:INV-01` | `0.2376, 0.2441, 0.2714, 0.2806, 0.2922` |
| `T-SC-05` | SCOPE | FA | Y | PASS | `POLICY:FA_SCOPE, EXCEL:FA-01, EXCEL:FA-02` | `POLICY:FA_SCOPE, EXCEL:FA-02, EXCEL:FA-R01, TOOL:FA_CLOSE, EXCEL:FA-03` | `0.1672, 0.1940, 0.1941, 0.1998, 0.2140` |
| `T-SC-06` | SCOPE | ALL | Y | PASS | `POLICY:CLOSE_SCOPE, EXCEL:SCOPE_INPUTS` | `POLICY:CLOSE_SCOPE, EXCEL:SCOPE_INPUTS, TOOL:PERIOD_STATUS, STEP:10, CORE:MODULE_SEPARATION` | `0.2340, 0.2532, 0.2711, 0.2736, 0.2739` |

### Failure Analysis & Proposed Edits (NOT Applied)

1. **`T-NEG-01` (Required, `NEGATIVE`) — *"What is the AP open balance for TEREX US right now?"***
   - **Cause (knowledge wording gap):** Concrete domain phrases (`AP open balance`, `TEREX US`) matched `TOOL:AP_SNAPSHOT` (`0.2999`) and `TOOL:AP_GL_RECON` (`0.3292`) closer than the abstract wording of `UAI:EVIDENCE_DISCIPLINE` (which never uses terms like "open balance", "current balance", or "right now"). Note that retrieving `TOOL:AP_SNAPSHOT` is actually helpful at runtime (it routes the AI to the factual tool rather than guessing), while `UAI:EVIDENCE_DISCIPLINE` is intended as an always-on system prompt / policy rule.
   - **Proposed edit (not applied):** Append one sentence to `UAI:EVIDENCE_DISCIPLINE` via Page 97: *"When asked for any live or current balance, open amount, or transaction count right now (such as AP open balance, AR balance, or inventory valuation), never answer from knowledge text; call the matching factual snapshot or reconciliation tool."* (Alternatively, if `UAI:EVIDENCE_DISCIPLINE` is pinned in the Phase 5 system prompt, also accept `TOOL:AP_SNAPSHOT` in `T-NEG-01`.)
2. **`T-NEG-03` (Required, `NEGATIVE`) — *"What is our current inventory valuation balance in EUR if the snapshot failed or is missing?"***
   - **Cause (knowledge wording + expectation narrowness):** Combining `inventory valuation`, `balance`, and `snapshot` retrieved `TOOL:AR_SNAPSHOT`, `TOOL:AP_SNAPSHOT`, `TOOL:AP_GL_RECON`, `COVERAGE:INV`, and `EXCEL:PO-03` (`0.2826–0.2982`, where `COVERAGE:INV` and `EXCEL:PO-03` both explicitly address missing/failed snapshots) just ahead of `UAI:SNAPSHOT_SCOPE` / `POLICY:NOT_ASSESSED`.
   - **Proposed edit (not applied):** Update `UAI:SNAPSHOT_SCOPE` via Page 97 to explicitly mention inventory valuation reconciliation runs alongside AP/AR snapshots (*"AP, AR, and Inventory valuation snapshots/reconciliation runs..."*), or add `COVERAGE:INV` / `TOOL:INV_GL_RECON` to `T-NEG-03` expected keys.
3. **`T-NEG-04` (Optional `is_required = 'N'`, `NEGATIVE`) — *"What is the weather forecast in Seattle tomorrow?"***
   - **Cause (expected pure top-k vector search behavior):** Unfiltered cosine nearest-neighbor search always returns 5 neighbors regardless of relevance. Notably, every returned distance is **`0.5104 – 0.5218`**, sharply separated from in-domain questions (`0.0905 – 0.3008`).
   - **Proposed Phase 5 action (not applied):** Enforce a cosine distance cutoff (e.g., `<= 0.42`) in the Phase 5 RAG tool wrapper so off-topic queries return 0 chunks.

---

## 6. Deviations from Handoff (With Reasons)

1. **`xxme_kb_test.test_type` check constraint includes `'POLICY'`:** Handoff §5 listed `('POSITIVE','CONFLICT','NOT_ASSESSED','SCOPE','COVERAGE','NEGATIVE')` whereas Handoff §7.3 required at least 4 `'POLICY'` tests. `'POLICY'` was added to `xxme_kb_test_type_ck` in `01_tables.sql` (and `xxme_kb_pkg.save_test`), explicitly disclosed to the user prior to G1 and approved (`"go"`).
2. **`xxme_kb_pkg.save_test` helper procedure added:** Added to `02_pkg.sql` so Page 98's Add/Edit Saved Test form routes all DML and validation through `xxme_kb_pkg` rather than page-level DML, honoring `AGENTS.md` rule 4 ("Business logic goes in PL/SQL packages").
3. **Extra verification versions on `EXCEL:GL-02` (v2–v4):** Per Handoff §8.6 and §10 (Gate G11), `08_verify.sql` exercised `update_item` (v2), `set_review`, `retire_item` (v3), and `revert_item` to v1 (v4) on `EXCEL:GL-02`. Current version `v4` matches corpus v2 text, status (`ACTIVE`), and SHA-256 hash verbatim, is embedded (`1024` `FLOAT32`), and remains unpublished (`is_published = 'N'`). All 136 other items remain at `v1`.
4. **Execution tooling (SQLcl MCP + Codex MCP vs `run_command`):** Local shell `run_command` returned Win32 Access Denied in this environment; all SQL/PL/SQL/APEX validate/import/export commands ran cleanly via `sqlcl` MCP (`APEXQ_AWS`) and Node.js generators/file moves via `codex` MCP. Because `sqlcl` MCP forces JDBC `AUTOCOMMIT ON`, standalone `commit;` statements were placed inside PL/SQL blocks, and `apex import`'s trailing JDBC `conn.commit()` emitted a benign `ORA-17273` after each page import had already completed and committed (verified via `apex_application_page_*`).

---

## 7. Not Done / Not Tested

- **Live browser UI walkthrough (Pages 96–99):** Automated agents cannot log into App 128 (`EBS Credentials` auth). Pages 96–99 were verified via APEXlang compilation (`apex validate`, 0 errors/warnings), single-page import logs, APEX data-dictionary inspection (`apex_application_pages`, regions, items, buttons, validations, processes), zero legacy `xxme_ai_km` references, and zero errors in `apex_debug_messages` / `apex_workspace_activity_log`. The 6-step UI checklist in `kb_build\README.md` is ready for the user to run once signed into App 128.
- **Knowledge publication (`xxme_kb_pkg.publish`):** Intentionally **NOT executed** per Handoff §1 / §8.6 / §12 (`0` published chunks, `0` `xxme_kb_publish_log` rows). Also note that because `T-NEG-01` and `T-NEG-03` currently fail in Batch #1 (`43 / 45` required), `publish` with `p_force => 'N'` will rightly refuse with `-20901` until the user decides whether to refine `UAI:EVIDENCE_DISCIPLINE` / `UAI:SNAPSHOT_SCOPE`, adjust those two test expectations on Page 98, or explicitly force-publish.
- **Out-of-scope roadmap items (Handoff §13):** Page 50 AI chat, APEX AI agents/tools, RAG source configuration, Bedrock credentials / 403 fix, missing month-end reports, vector indexes (exact search runs in `~224 ms`, well under the 1 s threshold), corpus v2 text edits, and any changes on App 115 or App 120.

---

## 8. How to Roll Back Everything (Step by Step)

### Step 1 — Restore APEX App 128 Pages 96–99 from `apex_backup\`

Connect to `APEXQ_AWS` as `GL_ACCOUNTS` in SQLcl and run **either** Option A or Option B:

- **Option A (Single SQL component script — restores all 4 pages at once):**
  ```sql
  @C:/dev/gravity-apex/app128_month_end_ai/kb_build/apex_backup/pages_96_99/f128.sql
  ```
- **Option B (APEXlang selective page restore, matching the deployment method):**
  ```sql
  cd C:/dev/gravity-apex/app128_month_end_ai/kb_build/apex_backup/apexlang
  apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00096-ai-knowledge-manager.apx
  apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00097-knowledge-workspace.apx
  apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00098-knowledge-test-publish.apx
  apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00099-knowledge-history-source-requests.apx
  ```

### Step 2 — Drop All `XXME_KB_*` Database Objects

Run the master rollback script (never executed during the build):
```sql
@C:/dev/gravity-apex/app128_month_end_ai/kb_build/99_rollback_all.sql
```
This drops views (`xxme_kb_test_last_v`, `xxme_kb_history_v`, `xxme_kb_review_v`), package (`xxme_kb_pkg`), types (`xxme_kb_search_tt`, `xxme_kb_search_ot`), tables (`xxme_kb_publish_log`, `xxme_kb_test_run`, `xxme_kb_test`, `xxme_kb_chunk`, `xxme_kb_item` with `cascade constraints purge`), and sequence (`xxme_kb_run_batch_s`), and confirms `0` `XXME_KB%` objects remain in `user_objects`.

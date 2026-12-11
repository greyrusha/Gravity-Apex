# App 128 Month-End Close Knowledge Base (`kb_build`)

Complete database, embedding, retrieval-test, and Oracle APEX 26.2 APEXlang build for the App 128 Month-End Close Knowledge Base on AWS (`APEXQ_AWS`, schema `GL_ACCOUNTS`, Workspace `GL_ACCOUNTS` ID `100789`, Application `128`).

## Current State

- **Database:** 26 `XXME_KB_*` objects created in `GL_ACCOUNTS` (5 tables, 13 indexes, 1 sequence, 2 types, 1 package spec, 1 package body, 3 views) — all `VALID`, 0 `user_errors`. No pre-existing objects altered.
- **Knowledge Corpus:** 137 current items loaded from `phase1_knowledge\AWS_App128_Knowledge_Corpus_v2.json` — all 137 embedded with local ONNX model `BGE_LARGE_EN_V15` (1024 dimensions, `FLOAT32`), 0 pending, **0 published** (`is_published = 'N'`, `xxme_kb_publish_log` = 0 rows).
- **Retrieval Test Suite:** 46 saved tests (`45` required, `1` optional off-topic diagnostic). Batch #1 (`CANDIDATE`): **43 / 45 required PASS (95.6% >= 90% target)**.
- **APEX Pages:** Pages **96, 97, 98, 99** rebuilt in APEX 26.2 APEXlang and imported one page at a time into App 128 (`TMS Application Access` authorization scheme and `FEATURE_AI` build option preserved; all legacy `xxme_ai_km*` app 120 leftovers removed; Page 99 renamed to `Knowledge History`). App 115 and all other 31 pages of App 128 are untouched.

> **Important:** Knowledge is intentionally left **UNPUBLISHED** for human review. Publish from Page 98 only after reviewing items and deciding how to handle the two negative-test findings (`T-NEG-01`, `T-NEG-03`).

---

## File Manifest

| File / Directory | Purpose |
|---|---|
| `README.md` | This manifest, deployment order, rollback steps, and UI verification checklist |
| `KB_BUILD_REPORT.md` | Full completion report (all 8 sections of Handoff §11 & §12 acceptance checklist) |
| `00_precheck.sql` | Read-only pre-flight check (Oracle/APEX versions, privileges incl. `CREATE TYPE`, `BGE_LARGE_EN_V15` warm-up, object baseline, App 128 pages 96–99 inventory) |
| `01_tables.sql` | Gate G1 DDL: 5 `XXME_KB_*` tables, 13 indexes, 1 sequence (`xxme_kb_run_batch_s`) |
| `01_tables_rollback.sql` | Rollback for Gate G1 tables & sequence (not executed) |
| `02_pkg.sql` | Gate G2 DDL: `xxme_kb_search_ot`, `xxme_kb_search_tt`, `xxme_kb_pkg` spec + body |
| `02_pkg_rollback.sql` | Rollback for Gate G2 package & types (not executed) |
| `03_views.sql` | Gate G2 DDL: `xxme_kb_review_v`, `xxme_kb_history_v`, `xxme_kb_test_last_v` |
| `03_views_rollback.sql` | Rollback for Gate G2 views (not executed) |
| `gen_load.js` | Node.js generator reading `AWS_App128_Knowledge_Corpus_v2.json` → `04_load_corpus_v2.sql` |
| `04_load_corpus_v2.sql` | Gate G3 DML: idempotent load of all 137 corpus v2 items via `xxme_kb_pkg.load_item` |
| `05_embed.sql` | Gate G4 DML: warm-up + `xxme_kb_pkg.embed_pending` + 1024-dim `FLOAT32` check + smoke search |
| `kb_tests_v1.json` | 46 structured retrieval test definitions mapped to v2 item keys |
| `gen_tests.js` | Node.js generator reading `kb_tests_v1.json` → `06_load_tests.sql` |
| `06_load_tests.sql` | Gate G5 DML: idempotent load of 46 tests via `xxme_kb_pkg.save_test` |
| `07_run_tests.sql` | Gate G5 execution: runs `xxme_kb_pkg.run_tests('CANDIDATE', ...)` and prints per-test results |
| `08_verify.sql` | Gate G11 verification: counts, idempotency, `EXCEL:GL-02` update/review/retire/revert round-trip, `-20901` publish refusal without publishing, search samples, DB & APEX audit |
| `99_rollback_all.sql` | Full DB rollback script dropping all `XXME_KB_*` objects in dependency order (**never executed**) |
| `apex_backup\` | Pre-change backups of App 128 (`full\f128.sql`, `split\f128\`, `pages_96_99\f128.sql`, `apexlang\gbs-control-tower128\`) |
| `apex_pages\` | Standalone single-page SQL exports (`page_00096.sql`..`page_00099.sql`) and APEXlang project (`apexlang_app\pages\p00096..p00099*.apx`) |
| `logs\` | Spooled SQLcl logs for every single gate and run |

---

## Deployment Order (Reference)

All steps were executed against `APEXQ_AWS` (`GL_ACCOUNTS`, Workspace `100789`, App `128`):

1. **G0 (Read-Only):** `@00_precheck.sql`
2. **G1 (DDL):** `@01_tables.sql`
3. **G2 (DDL):** `@02_pkg.sql`, `@03_views.sql`
4. **G3 (DML):** `node gen_load.js` → `@04_load_corpus_v2.sql` (run twice to verify 0 new versions on run 2)
5. **G4 (DML):** `@05_embed.sql`
6. **G5 (DML):** `node gen_tests.js` → `@06_load_tests.sql` → `@07_run_tests.sql`
7. **G6 (Read-Only Backup):** `apex export` full, split, `PAGE:96..99`, and `APEXLANG` into `apex_backup\`
8. **G7–G10 (APEX Single-Page Imports):**
   - `apex validate -input ./apexlang_app -workspaceid 100789`
   - `apex import -id 128 -workspaceid 100789 -input ./apexlang_app -files ./apexlang_app/pages/p00096-ai-knowledge-manager.apx`
   - `apex import -id 128 -workspaceid 100789 -input ./apexlang_app -files ./apexlang_app/pages/p00097-knowledge-workspace.apx`
   - `apex import -id 128 -workspaceid 100789 -input ./apexlang_app -files ./apexlang_app/pages/p00098-knowledge-test-publish.apx`
   - `apex import -id 128 -workspaceid 100789 -input ./apexlang_app -files ./apexlang_app/pages/p00099-knowledge-history.apx`
9. **G11 (Verification):** `@08_verify.sql`

---

## Rollback Procedure

1. **Restore APEX App 128 pages 96–99** from `apex_backup\` (choose one method):
   - **SQL component restore (single command):**
     `@C:/dev/gravity-apex/app128_month_end_ai/kb_build/apex_backup/pages_96_99/f128.sql`
   - **APEXlang single-page restore (SQLcl):**
     ```sql
     cd C:/dev/gravity-apex/app128_month_end_ai/kb_build/apex_backup/apexlang
     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00096-ai-knowledge-manager.apx
     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00097-knowledge-workspace.apx
     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00098-knowledge-test-publish.apx
     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00099-knowledge-history-source-requests.apx
     ```
2. **Drop all `XXME_KB_*` database objects** (only after user approval):
   ```sql
   @C:/dev/gravity-apex/app128_month_end_ai/kb_build/99_rollback_all.sql
   ```
   (Or drop incrementally in reverse order with `03_views_rollback.sql` → `02_pkg_rollback.sql` → `01_tables_rollback.sql`.)

---

## UI Verification Checklist (For Reviewer Signed Into App 128)

Because automated agents do not log into App 128, walk through these 6 checks once signed in:

1. **Page 96 (`AI Knowledge Manager`):** Confirm Summary Cards show **137** current items (`129 ACTIVE, 6 OUT_OF_SCOPE, 1 N/A, 1 PLANNED, 0 RETIRED`), **137 Embedded**, **0 Pending**, **0 Published**, `Never published`, and `43 / 45 (95.6%)` for Batch #1. Confirm the **By Module** report lists all 11 modules and links cleanly to Page 97.
2. **Page 97 (`Knowledge Workspace`):** Filter `Module = GL`, click **Edit** on `EXCEL:GL-02` (currently at version 4 after G11 verification revert), add a test sentence and change note, and click **Save Changes**. Confirm the live character counter works, inline success message says `"Saved as version 5 and re-embedded."`, and review status resets to `DRAFT`.
3. **Page 99 (`Knowledge History`):** Open `EXCEL:GL-02` via the Popup LOV (or click **View History** on Page 97). Confirm all versions render, click **Compare / Select** on version 1 to inspect side-by-side against current, enter a change note, and click **Revert to Selected Version** to version 1. Confirm version 6 is created with the original corpus v2 text and re-embedded.
4. **Page 98 (`Knowledge Test and Publish` — Search):** Ask `"Are unposted journals a blocker?"` in `Candidate` scope (`Top K = 5`). Expect `EXCEL:GL-02` in the top 5 with 4-decimal cosine distance. Switch to `Published` scope and confirm **0 rows** are returned.
5. **Page 98 (`Knowledge Test and Publish` — Test Suite):** Click **Run All Tests** and confirm the new batch completes and reports the pass count; click **Runs** on any test row to inspect run history, and click **Edit** on any test to confirm the editor loads cleanly.
6. **Page 98 (`Knowledge Test and Publish` — Publish Gate):** Confirm the Publish Gate Status shows `BLOCKED (43/45)`. Optionally test clicking **Publish** with a publish note to confirm the `-20901` refusal displays inline without publishing — and **only publish live** when you are ready after reviewing the corpus and required tests.

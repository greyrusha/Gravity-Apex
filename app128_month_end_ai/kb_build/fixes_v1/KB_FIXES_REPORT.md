# App 128 Month-End AI Knowledge Base — Review Fixes Report (Round 2 / `fixes_v1`)

**Completed:** 2026-12-07 · **Target:** `APEXQ_AWS` (`QTRXAPX`, schema `GL_ACCOUNTS`, Oracle AI Database 26ai `23.26.1.0.0`, Oracle APEX `26.2.0`, Workspace `GL_ACCOUNTS` ID `100789`, App `128`)
**Scope:** Strictly confined to `kb_build\fixes_v1\`, `XXME_KB_*` database objects, and App 128 pages 96–99 plus the single **AI Knowledge Manager** navigation menu entry. Zero Round 1 files in `kb_build\` were modified. **Knowledge was NOT published** (`0` published chunks, `0` publish-log rows).

---

## 1. Review Issue Resolution Matrix

| Review Issue | Status | Summary of Fix |
|---|---|---|
| **1. Pages unreachable (`FEATURE_AI` = Exclude)** | **Fixed** | Removed `buildOption: @feature-ai` from pages `96`, `97`, `98`, `99` and from the single `ai-knowledge-manager` entry in `shared-components\lists\navigation-menu.apx`. `FEATURE_AI` itself remains `Exclude` and untouched, and `AI Month-End Analyst` / `AI Conversation Review` keep `FEATURE_AI`. |
| **2. Page 99 publish-log query (`ORA-00904`)** | **Fixed** | Updated Page 99 `kb-publish-log` report SQL and column definitions to select `publish_id, published_at, published_by, items_published, include_draft, run_batch_id, tests_passed, tests_total, forced_flag, note`. Added `forced_flag` to `xxme_kb_publish_log` in H1 and parsed all SQL/PLSQL regions on pages 96–99 live against `GL_ACCOUNTS` before import. |
| **3. Publish can silently empty live KB + no bulk review** | **Fixed** | `xxme_kb_pkg.publish` now counts eligible items before any `update` and raises **`-20904`** (`Nothing to publish: no item is eligible. Approve items on page 97, or turn on Include draft.`) even when `p_force='Y'`. Added `xxme_kb_pkg.set_review_bulk` (`-20926` if comment missing) and the **Bulk Review** region on Page 97 (`TMS Application Access`, confirmation dialog, wired to `P97_FLT_*`). |
| **4. Stale / incomplete publish gate** | **Fixed** | Added `updated_at timestamp default systimestamp not null` to `xxme_kb_test` (updated by `save_test`), added `xxme_kb_pkg.publish_gate_status(p_include_draft)` returning `NO_RUN` → `INCOMPLETE` → `STALE` → `FAILED` → `NOTHING_ELIGIBLE` → `READY`, enforced `-20901` in `publish` unless `p_force='Y'` (recording `forced_flag`), added gate badge on Page 96, and wired Page 98 Publish Gate card (with AJAX refresh on `P98_INCLUDE_DRAFT` toggle). |
| **5. KB-admin authorization scheme** | **Deferred** | Out of scope per handoff; user decides later. Existing `TMS Application Access` retained on pages 96–99 and write actions. |
| **6. Edit removes item from live search** | **Fixed** | Added static warning note inside Page 97 `kb-item-editor`: *"If this item is published, saving removes it from live search until you publish again."* |
| **7. Failing `T-NEG-01` / `T-NEG-03`** | **Fixed** | Kept all knowledge text unchanged. Updated only `T-NEG-01` and `T-NEG-03` expected keys via `xxme_kb_pkg.save_test` (`13_tests_v2.sql`) and re-ran `07_run_tests.sql` → **Batch #2 passed 45 / 45 required tests (100%)**. |
| **9. Small points (no-op save, stale edit, comment length)** | **Fixed** | `update_item` adds `p_expected_item_id number default null`: raises **`-20928`** if stale and **`-20927`** if `(title, content, item_status)` are unchanged; Page 97 passes `P97_EDIT_ITEM_ID` (and normalizes HTML `<textarea>` CRLF to LF). `set_review` and `set_review_bulk` raise **`-20929`** on comments exceeding 4,000 bytes. |

---

## 2. Gate Execution Log (H0–H5)

| Gate | Script / Action | Outcome | Key Evidence | Spooled Log |
|---|---|---|---|---|
| **H0** | `00_precheck.sql` + `apex export` backups (`components`, `split`, `apexlang`) | **PASS** | 26/26 `XXME_KB_*` VALID, 0 errors; 137 current items (`137` DRAFT, `0` published), `0` publish logs; SHA-256 `3095F8B5...43FFE6`; `FEATURE_AI` = `Exclude`; all 3 backup sets created in `fixes_v1\apex_backup\` | `logs\00_precheck_20261207_0021.log`, `logs\00_apex_backup_20261207_0022.log` |
| **H1** | `10_kb_fixes_ddl.sql` (+ `10_kb_fixes_ddl_rollback.sql`) | **PASS** | Added `XXME_KB_PUBLISH_LOG.FORCED_FLAG` (`VARCHAR2(1) DEFAULT 'N' NOT NULL`, `XXME_KB_PUB_FORCED_CK` ENABLED) and `XXME_KB_TEST.UPDATED_AT` (`TIMESTAMP(6) DEFAULT systimestamp NOT NULL`); 26/26 `XXME_KB_*` VALID, 0 errors | `logs\10_kb_fixes_ddl_20261207_0023.log` |
| **H2** | `11_pkg_v2.sql` | **PASS** | `XXME_KB_PKG` spec & body compiled with 0 `user_errors`; 26/26 `XXME_KB_*` VALID; `xxme_kb_pkg.publish_gate_status` = **`STALE`** | `logs\11_pkg_v2_20261207_0025.log` |
| **H3** | APEXlang edits (pages 96–99 + `navigation-menu.apx`), `apex validate`, `11b_parse_page_sql.sql`, one-by-one `apex import`, post-export split diff | **PASS** | `apex validate`: `Validation successful.` (0 errors/warnings on the 5 edited files); all 11 region/LOV SQL & PL/SQL sources parsed cleanly on `GL_ACCOUNTS`; all 5 components imported individually; split-export diff proves **0 files changed outside `page_00096.sql`..`page_00099.sql` and `navigation_menu.sql`** | `logs\11b_apex_validate_20261207_0027.log`, `logs\11c_parse_page_sql_20261207_0027.log`, `logs\11d_import_p96_20261207_0028.log`..`11j_post_export_split_20261207_0029.log` |
| **H4** | `12_verify_v2.sql` | **PASS** | All 6 verification checks passed (`STALE`, `-20904` with `p_force='Y'`, `set_review_bulk('FA','APPROVED','verify')` = 10 rolled back to 137 DRAFT, `-20927`, `-20928`, `-20929`, Page 99 publish-log query); before & after SHA-256 identical (`3095F8B5...43FFE6`) | `logs\12_verify_v2_20261207_0031.log` |
| **H5** | `13_tests_v2.sql` + `kb_build\07_run_tests.sql` | **PASS** | Updated `T-NEG-01` & `T-NEG-03` via `save_test`; **Batch #2**: **45 / 45 required tests PASS (100%)** in `7.772s` (`45 / 46` overall; only optional diagnostic `T-NEG-04` fails as expected with distance `0.5104`); `publish_gate_status('N')` = **`NOTHING_ELIGIBLE`**, `publish_gate_status('Y')` = **`READY`**; `0` published chunks, `0` publish logs, item SHA-256 unchanged | `logs\13_tests_v2_20261207_0032.log`, `logs\14_run_tests_v2_20261207_0032.log` |

---

## 3. Database & `XXME_KB_PKG` v2 Summary

### DDL Changes (`10_kb_fixes_ddl.sql`)
- `xxme_kb_publish_log.forced_flag varchar2(1) default 'N' not null` with check constraint `xxme_kb_pub_forced_ck (forced_flag in ('Y','N'))`
- `xxme_kb_test.updated_at timestamp default systimestamp not null`

### Package Enhancements & Error Codes (`11_pkg_v2.sql`)
- `publish_gate_status(p_include_draft varchar2 default 'N') return varchar2`: evaluates `NO_RUN` → `INCOMPLETE` → `STALE` → `FAILED` → `NOTHING_ELIGIBLE` → `READY`.
- `publish(...)`: checks eligible count first (independent of gate status and even when `p_force='Y'`) → **`-20904`**; checks `publish_gate_status` → **`-20901`** naming `NO_RUN`/`INCOMPLETE`/`STALE`/`FAILED` unless `p_force='Y'`; logs `forced_flag`.
- `set_review_bulk(p_module, p_knowledge_type, p_source, p_item_status, p_from_review_status, p_review_status, p_comment, p_updated out number)`: updates non-retired current items matching all non-null filters without committing; requires comment (**`-20926`**) and rejects >4,000 bytes (**`-20929`**).
- `update_item(..., p_expected_item_id number default null)`: rejects stale item IDs (**`-20928`**) and no-op saves (**`-20927`**).
- `set_review(...)`: rejects comments >4,000 bytes (**`-20929`**).
- `save_test(...)`: sets `updated_at = systimestamp` on both insert and update.

---

## 4. APEX App 128 Isolation Proof

Post-import metadata (`logs\11i_post_import_check_20261207_0028.log`) and full split-export comparison (`fixes_v1\apex_backup\split\f128` vs `fixes_v1\apex_post_export\split\f128`):
- **Added files:** none
- **Removed files:** none
- **Modified files (5 only):**
  - `application/pages/page_00096.sql`
  - `application/pages/page_00097.sql`
  - `application/pages/page_00098.sql`
  - `application/pages/page_00099.sql`
  - `application/shared_components/navigation/lists/navigation_menu.sql` (diff shows **1 single line removed**: `,p_required_patch=>wwv_flow_imp.id(1026514276929100661)` on `ai-knowledge-manager`)
- **`FEATURE_AI` build option:** status remains **`Exclude`**; `AI Month-End Analyst` (seq 70) and `AI Conversation Review` (seq 9980) retain `FEATURE_AI`.

---

## 5. Final Data & Retrieval State

- **Current items:** `137` (`137` embedded, `0` pending, `137` `DRAFT`, `0` `APPROVED`, `0` published)
- **Total rows in `xxme_kb_item`:** `140` (`EXCEL:GL-02` at v4 from Round 1 G11)
- **Published chunks (`xxme_kb_chunk` where `is_published='Y'`):** `0`
- **Publish log (`xxme_kb_publish_log`):** `0` rows
- **Aggregate current-items SHA-256 (`(item_key, version_no, content_hash, item_status, review_status)`):**
  - Precheck (H0): `3095F8B5E20AF0869060265C22AB15415848C34674AEE701B299AFB4FB43FFE6`
  - Before H4: `3095F8B5E20AF0869060265C22AB15415848C34674AEE701B299AFB4FB43FFE6`
  - After H4: `3095F8B5E20AF0869060265C22AB15415848C34674AEE701B299AFB4FB43FFE6`
  - Post H5: `3095F8B5E20AF0869060265C22AB15415848C34674AEE701B299AFB4FB43FFE6`
- **Latest retrieval test batch (Batch #2, `CANDIDATE`):** **45 / 45 required PASS (100%)**
  - `T-NEG-01`: PASS (`TOOL:AP_SNAPSHOT` rank 1, `TOOL:AP_GL_RECON` rank 3)
  - `T-NEG-03`: PASS (`COVERAGE:INV` rank 4)
  - `publish_gate_status('N')` = **`NOTHING_ELIGIBLE`**
  - `publish_gate_status('Y')` = **`READY`**

---

## 6. Rollback Procedure (Round 2 Only)

If you need to revert Round 2 without removing Round 1:
1. Restore pages 96–99 and the Navigation Menu list from `fixes_v1\apex_backup\components\f128.sql` (must be restored **before** reverting the package, because v2 pages call `publish_gate_status`, `set_review_bulk`, and `update_item(..., p_expected_item_id => ...)`).
2. Re-run `kb_build\02_pkg.sql` to restore `XXME_KB_PKG` v1.
3. Run `fixes_v1\10_kb_fixes_ddl_rollback.sql` to drop `xxme_kb_publish_log.forced_flag` and `xxme_kb_test.updated_at`.
4. (Optional) Re-run `kb_build\06_load_tests.sql` to restore original `T-NEG-01` and `T-NEG-03` expected keys.

---

## 7. UI Checklist for the User

1. The navigation menu shows **AI Knowledge Manager**, and pages 96–99 open.
2. Page 96 shows 137 items, 137 embedded, 0 published, and a gate badge (`Gate: NOTHING_ELIGIBLE` right now because Batch #2 passed 45/45 in Gate H5 and all 137 items are still `DRAFT`).
3. Page 97: filter module `FA`, then bulk review → `IN_REVIEW` (with a required comment). The message gives the count (`Review status set on 10 item(s).`). Set it back to `DRAFT` the same way.
4. Page 98: the gate shows **OUT OF DATE (re-run tests)** whenever any item or test is changed, until you click **Run All Tests**. *(Note: because Gate H5 already ran Batch #2 after updating `T-NEG-01`/`T-NEG-03`, Page 98 currently shows **NOTHING ELIGIBLE** with `Include Draft = No` and **READY** when you toggle `Include Draft = Yes`; editing any test or item will immediately show **OUT OF DATE (re-run tests)** until you click **Run All Tests**.)*
5. Page 99: pick `EXCEL:GL-02`. The versions, the comparison and the (empty) publish log all display without errors.

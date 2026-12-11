# Agent Handoff — App 128 KB build: review fixes (round 2)

**Written:** 2026-12-07 · **For:** the agent that did the KB build (`kb_build\`) · **Reviewer afterwards:** the Claude session that reviewed your build.
**Read first:** `handoffs\REVIEW_KB_Build_v1.md` (the issue list), then this file. All of `handoffs\AGENT_HANDOFF_App128_KB_Build_v1.md` still applies, especially section 2 (hard rules), unless this file says otherwise. **Exception:** its rule 1 (approval gates) doesn't apply to this round. See section 2 below.
**Paths** are relative to `C:\dev\gravity-apex\app128_month_end_ai\`.

---

## 1. What to fix

| Review issue | Fix in this round |
|---|---|
| 1 Pages unreachable (`FEATURE_AI` = Exclude) | Remove the build option from pages 96–99 **and** from the "AI Knowledge Manager" navigation menu entry (→ page 96). **Don't change `FEATURE_AI` itself**, its status, or any other component that uses it. |
| 2 Page 99 publish-log query | Query existing columns, plus the new `forced_flag` (section 3). |
| 3 Publish can empty the live KB | `publish` refuses when nothing is eligible. Add a bulk review action on page 97. |
| 4 Stale publish gate | `publish` refuses when the latest test batch is out of date or incomplete. |
| 6 Edit removes item from live search | Add a note on page 97 (no logic change). |
| 7 Failing T-NEG-01 / T-NEG-03 | Add the factual tool keys to both tests (the user decided yes; section 6). |
| 9 Small points | No-op save, stale-edit check, review comment length (section 4). |

**Don't do:** issue 5 (KB-admin authorization scheme: the user decides later), any knowledge text change, publishing, anything on app 115, any `FEATURE_AI` status change, any Bedrock or page 50 work.

---

## 2. Hard rules for this round

1. **No approval gates in this round.** Run H0 to H5 in order without asking the user. Still back up before any import, log every run, stop on any failure (section 5) and never publish.
2. **No overwriting.** Every file goes under the new folder `kb_build\fixes_v1\`. Leave existing `kb_build\` files as they are. New script numbers start at 10.
3. **Only `XXME_KB_*` objects and app 128 pages 96–99, plus the one navigation menu entry.** If APEXlang can't import that single shared component on its own, stop and ask. Don't import the full app.
4. **Leave the data clean.** Run write tests inside one anonymous block that ends with `rollback;`. The SQLcl MCP session uses autocommit, so a block is the unit that must roll back. Afterwards prove that counts and hashes are unchanged.
5. **Don't publish.**

---

## 3. Database changes

### `10_kb_fixes_ddl.sql` (+ `10_kb_fixes_ddl_rollback.sql`)

```sql
alter table xxme_kb_publish_log add (forced_flag varchar2(1) default 'N' not null
  constraint xxme_kb_pub_forced_ck check (forced_flag in ('Y','N')));
alter table xxme_kb_test add (updated_at timestamp default systimestamp not null);
```
The rollback drops both columns.

### `11_pkg_v2.sql`: full new copy of `02_pkg.sql` with these changes

Keep every existing signature working. Add parameters only with defaults.

1. **New function** `publish_gate_status (p_include_draft varchar2 default 'N') return varchar2`. It returns the first status that applies, in this order:
   - `NO_RUN`: no CANDIDATE batch exists.
   - `INCOMPLETE`: the latest CANDIDATE batch has no run row for at least one test that is now `enabled_flag='Y' and is_required='Y'`.
   - `STALE`: the batch's `min(run_at)` is earlier than `greatest(max(xxme_kb_item.created_at), max(xxme_kb_test.created_at), max(xxme_kb_test.updated_at))`.
   - `FAILED`: at least one required test in that batch failed.
   - `NOTHING_ELIGIBLE`: 0 items would be published with this `p_include_draft` (same rule as the publish update).
   - `READY`: none of the above.
   - **Expected right now:** `STALE`. Batch 1 ran before the G11 versions of `EXCEL:GL-02` were created.
2. **`publish`** does its checks **before any update**:
   - It first counts the eligible items itself. Don't rely on the status function here, because STALE or FAILED would be returned first. If the count is 0, raise **-20904** "Nothing to publish: no item is eligible. Approve items on page 97, or turn on Include draft." This applies even when `p_force = 'Y'`.
   - Then it calls `publish_gate_status`.
   - `NO_RUN`, `INCOMPLETE`, `STALE`, `FAILED` → raise **-20901** (keep the code) with a message naming the reason, unless `p_force = 'Y'`.
   - Write `forced_flag = l_force` in the log row.
3. **New procedure** `set_review_bulk (p_module, p_knowledge_type, p_source, p_item_status, p_from_review_status varchar2 default null, p_review_status varchar2, p_comment varchar2, p_updated out number)`.
   - It applies to current items with `item_status <> 'RETIRED'` that match every filter given (null = any) and sets the same columns as `set_review`.
   - The comment is required (**-20926**). It doesn't commit.
4. **`update_item`**:
   - New last parameter `p_expected_item_id number default null`. If it's given and isn't the current `item_id`, raise **-20928** "This item changed since you opened it (now version N). Reload it and reapply your change."
   - If title, content and item status all equal the current version, raise **-20927** "No changes to save."
5. **`set_review` and `set_review_bulk`:** a comment over 4,000 bytes raises **-20929** with a plain message.
6. **`save_test`:** set `updated_at = systimestamp` on update.

Rollback note: to roll back, restore the pages first (section 5), then re-run `kb_build\02_pkg.sql`. The v2 pages call the new procedures.

---

## 4. Pages (APEXlang)

Copy `kb_build\apex_pages\apexlang_app\` to `kb_build\fixes_v1\apexlang_app\` and edit only there.

| Page | Changes |
|---|---|
| 96 | Remove `buildOption: @feature-ai`. In the "Last Candidate Test Batch" card, show `publish_gate_status('N')` as a badge (READY green; everything else amber with the status text). |
| 97 | Remove the build option. Pass `P97_EDIT_ITEM_ID` to `update_item` as `p_expected_item_id`. Add a static note in the edit region: "If this item is published, saving removes it from live search until you publish again." Add a **Bulk review** region: review status (select), comment (required), and a button **Apply to filtered items** with a confirmation dialog. It calls `set_review_bulk` with the page's `P97_FLT_*` values and shows "Review status set on N item(s)." It needs the `TMS Application Access` scheme, like the other write actions. |
| 98 | Remove the build option. The Publish Gate card uses `publish_gate_status(nvl(:P98_INCLUDE_DRAFT,'N'))` for its label: READY, NO RUN, INCOMPLETE, OUT OF DATE (re-run tests), BLOCKED (n/m), NOTHING ELIGIBLE. The Publish process shows -20901 and -20904 inline, as now. |
| 99 | Remove the build option. Publish Log query: `publish_id, published_at, published_by, items_published, include_draft, run_batch_id, tests_passed, tests_total, forced_flag, note`. Update the column definitions to match. |
| Nav menu | In `shared-components\lists\navigation-menu.apx`, remove the build option from the "AI Knowledge Manager" entry only. The diff of that file must show exactly that change. |

Run `apex validate` on the copy. Then also parse every SQL and PL/SQL region source on pages 96–99 against the database: run each query once with `where 1=0` or a null bind. `apex validate` doesn't catch a missing column; that's how issue 2 got through.

---

## 5. Gates

| Gate | Step | Writes? | Done when |
|---|---|---|---|
| H0 | `fixes_v1\00_precheck.sql`: object status, current counts, `FEATURE_AI` status, the pages' and nav entry's build option. Export pages 96–99 and the navigation menu to `fixes_v1\apex_backup\`. | No | Backup files exist |
| H1 | `10_kb_fixes_ddl.sql` | DDL | Columns exist; all `XXME_KB_*` VALID |
| H2 | `11_pkg_v2.sql` | DDL | Package VALID, 0 `user_errors`; `select xxme_kb_pkg.publish_gate_status from dual` = `STALE` |
| H3 | Import page 96, 97, 98, 99, then the nav menu file, one at a time | APEX | Each import clean; a fresh export shows no change outside those five components |
| H4 | `12_verify_v2.sql` (section 7) | DML in rollback blocks only | All checks pass; data unchanged |
| H5 | `13_tests_v2.sql` (section 6), then `07_run_tests.sql` again | DML | New batch logged; `publish_gate_status` shows the result |
| — | `fixes_v1\KB_FIXES_REPORT.md` and the UI checklist for the user | — | Then tell the user the fixes are ready for review |

If anything fails, stop, restore from `fixes_v1\apex_backup\`, report and ask.

---

## 6. Test-key change (T-NEG-01 / T-NEG-03), decided by the user

Keep the knowledge text as it is. Add the factual tool keys to the two failing tests:
- T-NEG-01: `TOOL:AP_SNAPSHOT, TOOL:AP_GL_RECON`
- T-NEG-03: `TOOL:INV_GL_RECON, COVERAGE:INV`

The "never invent numbers" rule (`UAI:EVIDENCE_DISCIPLINE`) goes into the phase 5 system prompt instead.

`13_tests_v2.sql` uses `xxme_kb_pkg.save_test` for those two tests only: append the keys and change nothing else. Then run all tests once (H5) and report the new batch result.

---

## 7. `12_verify_v2.sql`: what it must prove

1. Before and after the script: 137 current items, the same hashes, 0 published chunks, 0 publish-log rows.
2. `publish_gate_status('N')` = `STALE` (before H5). `publish(p_include_draft=>'N', p_note=>'x', p_force=>'Y')` raises **-20904** and writes nothing.
3. In one block ending with `rollback`:
   - `set_review_bulk(p_module=>'FA', p_review_status=>'APPROVED', p_comment=>'verify')` returns the FA item count.
   - The number of APPROVED current items then equals that count. Don't call `publish` in this block.
   - After the rollback, every item is DRAFT again.
4. `update_item` with unchanged values raises **-20927**. `update_item` on `EXCEL:GL-02` with `p_expected_item_id => <item_id of version 1>` raises **-20928**. Neither creates a version.
5. A review comment of 4,001 bytes raises **-20929**.
6. The page 99 publish-log query runs without error.

---

## 8. UI checklist for the user (put it in the report)

1. The navigation menu shows **AI Knowledge Manager**, and pages 96–99 open.
2. Page 96 shows 137 items, 137 embedded, 0 published, and a gate badge.
3. Page 97: filter module FA, then bulk review → IN_REVIEW. The message gives the count. Set it back to DRAFT the same way.
4. Page 98: the gate shows **OUT OF DATE** until you click Run all tests.
5. Page 99: pick `EXCEL:GL-02`. The versions, the comparison and the (empty) publish log all display without errors.

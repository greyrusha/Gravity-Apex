# Review of the App 128 KB build (handoff v1)

**Reviewed:** 2026-12-07, by the Claude session that wrote the handoff. **Input:** `kb_build\` (scripts, logs, `KB_BUILD_REPORT.md`) plus read-only checks on `APEXQ_AWS`. Nothing was written to the database during the review. No package procedure that writes was called.

## Verdict

The database side is good and matches corpus v2 exactly. Two defects stop the pages from being usable, and the publish step needs guards before anyone publishes.

## Verified live (read-only, 2026-12-07)

| Check | Result |
|---|---|
| Objects | 26 `XXME_KB_*` objects, all VALID; schema 949 objects, 0 invalid, 0 `user_errors` |
| Corpus parity | All 137 current items: SHA-256 of title + text and the status match corpus v2 exactly (recomputed in Node and compared with `content_hash`) |
| Counts | By source 52/26/10/12/8/20/9 and by status 129/6/1/1, as the handoff expects |
| Embedding | 137 embedded, 1024 dims, one format (FLOAT32), 0 pending, 0 published, 0 publish-log rows |
| Versions | Only `EXCEL:GL-02` has extra versions (v1–v4 from the G11 test); v4 is current and equals the corpus text |
| Tests | 46 tests (45 required); batch 1: 43/45 required passed; every expected key exists as an item |
| Search | Warm 0.23 s, first call 2.2 s (cold model); PUBLISHED scope returns 0 rows |
| Isolation | A fresh split export of app 128 (84 files) is identical to the pre-change backup except pages 96–99. App 115 page 99 still has its old name |
| Pages in DB | The live pages 96–99 equal `kb_build\apex_pages\page_0009x.sql` (only the import wrapper differs) |
| Secrets | The backup exports contain no credential values (the Bedrock credential is exported with prompt-on-install) |

## Issues

| # | Severity | Issue | Fix |
|---|---|---|---|
| 1 | **Blocker** | Build option **`FEATURE_AI` is `Exclude` in app 128** ("AI pages ... installed but disabled"). Pages 96–99 and the "AI Knowledge Manager" menu entry use it, so none of the four pages can be opened. The report doesn't mention this, and "pages render" was never tested. | Don't switch `FEATURE_AI` on: it also turns on page 50 and the AI controls on pages 1, 11, 20, 22–24, 30, 32–34, 41, 42, 61, which need Bedrock. Instead, either take the build option off pages 96–99 and their menu entry, or give them a new build option (e.g. `FEATURE_AI_KB`, Include). |
| 2 | **Bug** | Page 99 "Publish Log" selects `pl.test_batch_id` and `pl.forced_flag`. Neither column exists (`ORA-00904`, reproduced). The region fails as soon as the page renders. `apex validate` doesn't parse SQL against the DB, so it passed. | Change the query to `run_batch_id, tests_passed, tests_total`. Optionally add a `forced_flag` column to `xxme_kb_publish_log` and set it in `publish`, so forced publishes are visible. |
| 3 | High | **Publish can silently empty the live knowledge.** All 137 items are DRAFT, and there's no bulk approve. Publish with "Include draft" off first unpublishes everything, then publishes 0 items. | `publish` should refuse (-20904) when 0 items are eligible. Add a bulk "Approve selected / approve module" action on page 97 (via a package procedure). |
| 4 | High | **The publish gate can be stale.** It uses the latest test batch even if items or tests changed after that run. | Refuse unless the latest CANDIDATE batch is newer than the last item change (`max(created_at)`, `reviewed_at`) and covers every enabled required test. |
| 5 | Medium | **Anyone who can open app 128 can edit, retire, revert and publish.** The only authorization scheme is `TMS Application Access`, which is app-level access. This follows the handoff, which said to keep the page scheme. | Before promotion to app 115, add a KB-admin authorization scheme for the write buttons and processes. That needs a new shared component, so the user decides. |
| 6 | Medium (design, from the handoff) | Editing a published item removes it from PUBLISHED search until the next publish, because only the current version can be published. | Expected behaviour. Show it on page 97 ("this item will leave live search until you republish"). |
| 7 | Decision | T-NEG-01 and T-NEG-03 fail, so publish is blocked (43/45). The analysis is sound: retrieval finds the factual tools (`TOOL:AP_SNAPSHOT`, `TOOL:AP_GL_RECON`), which is the right routing. Evidence discipline belongs in the phase 5 system prompt, not in retrieval. | Recommended: add the tool keys to those two tests' expected keys (`TOOL:AP_SNAPSHOT, TOOL:AP_GL_RECON` for NEG-01; `TOOL:INV_GL_RECON, COVERAGE:INV` for NEG-03), and pin `UAI:EVIDENCE_DISCIPLINE` in the phase 5 prompt. The alternative is the wording edits the agent proposed. |
| 8 | Low | Report accuracy. Criterion 2 is evidenced by `last_updated_on`, but that column is null for **every** page in both apps, so the check proves nothing (the export diff above does). Criterion 8 is marked YES, but no page was ever rendered. | None needed now; the isolation is verified above. |
| 9 | Low | Smaller points. No test uses forbidden keys. No test covers the validation orgs 299/595/592. Saving without a change still creates a version and re-embeds. Page 97 has no stale-edit check (another tab's newer version is overwritten). A review comment over 4,000 bytes raises a raw ORA error. | Fix with items 2–4 when convenient. |

## Not tested by this review

- Any page in a browser: they're unreachable until issue 1 is fixed.
- `update_item`, `revert_item`, `publish`, `run_tests` (they write; the agent's G11 log covers the first two).

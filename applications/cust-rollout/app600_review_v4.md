# App 600 review #4: live AWS state after the 36-month and TMS-auth deploys (APEXQ_AWS, 2026-12-10)

Follows [app600_review_v3.md](app600_review_v3.md). Everything below was read live on `APEXQ_AWS` (GL_ACCOUNTS): `user_objects`/`user_source`, the APEX dictionary, the activity/access/web-service logs, and a fresh APEXlang export of app 600 diffed against the repo. The review itself wrote nothing; the B1/B2 fix was deployed afterwards with the user's go-ahead (see below).

## 1. Bugs

| # | Severity | Finding | Evidence |
|---|---|---|---|
| B1 | **High** | **Wave 4 package fixes were silently undone on 1 Dec.** The 36-month change compiled `sql/02_xxcr_packages.sql`, which never had the Wave 4 edits. Live now: `get_row_editor` / `user_edited_project` ignore `XXCR_STG_EDIT_LOG` (the 7 triggers still write it, nothing reads it), so maker-checker is back to last-editor only; re-extract no longer clears the log; `parse_num_clean` strips commas again, so `12,5` becomes 125 and `1.234,56` becomes 1.23456 | Live body = `sql/02` exactly (0 diff lines). Live vs `sql/11_xxcr_wave4_low_fixes.sql` differs only in the 8 Wave 4 hunks plus the 24→36 edits |
| B2 | **High** | **`XXCR_ROLLOUT_PKG` body is INVALID.** The `XXCR_SECURITY_PKG` spec recompile on 3 Dec 16:44 invalidated it, and no call has recompiled it since. The first user action will compile 7,000 lines (with `@ADG` references) inside their request. If ADG is unreachable at that moment, the body stays invalid and every page that calls it fails with ORA-04063 | `status = INVALID`, `user_errors` empty, last app 600 page view 3 Dec 15:52 |
| B3 | Medium | **Repo is behind live.** `applications/cust-rollout/cust-rollout` still has the old login (`xxcr_security_pkg.authenticate`, cookie `XXCR_APP600`, the "Oracle APEX Accounts" scheme), the old page 80 and login text, and no `genAI` / session-management settings. A full `apex import` from there reverts the TMS unification and turns AI off. `sql/04` differs from live by 585 lines. The live versions are in `aws-auth-unification/` (security pkg identical; APEXlang differs only in `application.apx` genAI/session settings and page 15 item order) | APEXlang export diff |
| B4 | Medium (latent) | **Demoting a user doesn't demote their project overrides.** `effective_role` returns the `XXCR_PROJECT_ACCESS` role before it looks at the global role. `save_project_access` checks the rank only when the override is saved, so a FINANCE_APPROVER override stays FINANCE_APPROVER after `save_user` demotes that person to VIEWER globally | `xxcr_security_pkg` body lines 105–123. There are 0 override rows today, so nobody is affected yet |
| B5 | Low | **Page 1 "Create Project" shows a raw ORA-20410** when code, name or source OU is blank. The three items aren't marked required and there's no page validation | Activity log, 3 Dec 15:34 (ARTUR.RUSHEVICH) |
| B6 | Low / doc | **HANDOFF.md is stale.** It says "0 open bugs", gives `http://awndb010…:7779` as the runtime URL and says the cookie is not secure. All 5 TMS apps (115/128/300/400/600) now have `secure = Yes`, path `/ords/`. Over plain `http://` the browser drops a Secure cookie, so anyone still on an `http://…:7779` bookmark will loop back to the login page | `apex_application_auth` |

### Status of B3–B6 (2026-12-10, after "fix b3-b6")
- **B3 fixed (repo only).** `applications/cust-rollout/cust-rollout` now holds the live APEXlang export: every file is identical to live except `deployments/default.json`, where the repo's deploy config (workspace + parsing schema) was kept. `workspace-components/` (Bedrock service and credential stub, no secret) is new. The `sql/04` package spec and body are line-identical to live `user_source`. Backups of the previous repo copies are in the session scratchpad. `apex validate` on the synced app (plus the B5 edit) reported "Validation successful."
- **B4 DEPLOYED 2026-12-10 18:50:19** (user go-ahead). Compiled in 10 s, no errors, 0 invalid `XXCR%` objects, `XXCR_ROLLOUT_PKG` still VALID, deployed body line-identical to the script. `effective_role(1, …)` still returns ROLLOUT_ADMIN for the 3 admins and NULL for the disabled APEX.CONV and an unknown user. The capping path itself isn't exercised: there are 0 override rows, and testing it writes data. UAT test: give a FINANCE_APPROVER a project override, demote them to VIEWER, then check page 80 and their role. Original note: [sql/14_xxcr_sec_role_cap.sql](../../sql/14_xxcr_sec_role_cap.sql) is the live security body plus 6 hunks. A new `role_rank` / `cap_role` caps the override role in both `effective_role` branches. When `save_user` demotes someone, it caps any stored override above the new role, adds a note to the row and puts a count in the audit. Body only: the spec is unchanged, so `XXCR_ROLLOUT_PKG` is not invalidated. Rollback: [db/xxcr_security_pkg_body_aws_20261210_pre_b4.sql](db/xxcr_security_pkg_body_aws_20261210_pre_b4.sql). Not compiled yet.
- **B5 DEPLOYED 2026-12-10** (page 1 only, `apex import -input . -files pages/p00001-home.apx`, "Import successful."). `apex_application_page_val` shows the 3 NOT NULL validations on `CREATE_PROJECT` (sequences 10/20/30); the 3 items use "Required - Floating". A full re-export matches the repo for every file except `deployments/default.json` (kept on purpose), 11 pages, 54 regions. The repo page 1 was replaced with the re-export (same content, exporter ordering). Not clicked through in a browser. Original note: `pages/p00001-home.apx` has 3 `itemIsNotNull` validations that run only on `@btn-create-project`, so the other buttons on the page are unaffected. It also uses the required label template for code, name and source OU. Deploy only this page: `apex import -input . -files pages/p00001-home.apx`.
- **B6 fixed.** HANDOFF.md is refreshed: HTTPS URL, TMS auth, the AI service, users and projects, the B1–B5 status, `sql/13` / `sql/14` in the file table, and a new guardrail 5 (deploy from the live body).

Process observation (not a code bug): `XXCR_APP_USERS` has 3 enabled ROLLOUT_ADMINs (ARTUR.RUSHEVICH, CAMERON.BURRY, JOHN.MULROE), one disabled DATA_STEWARD and no FINANCE_APPROVER. Maker-checker can't be exercised until someone holds a checker role.

### Checked and clean
- All 11 dynamic actions that close a dialog, refresh or submit have `fireOnInit: false`. All 80 `queryOnly` IG columns are `displayOnly`.
- The 7 authorization schemes are "Once per page view" (APEXlang omits it because it's the default).
- TMS auth: `authenticate_ebs` requires an exact `XX_TMS_USERS.ebs_user_name` match plus app access, uses 3-strike throttling and re-checks access after the EBS call. Calls from the rollout body into the new security spec still match its signatures, so B2 should recompile cleanly.
- Dormant auto-exclude for contacts only touches same-customer, same-site, same-key non-survivors, so it's safe.
- No damage from B1 yet: 0 edit-log rows, 0 acks, 0 uploads, 0 user edits.

### Fix for B1 + B2: DEPLOYED 2026-12-10 18:20 (user go-ahead)
- [sql/13_xxcr_wave4_reapply.sql](../../sql/13_xxcr_wave4_reapply.sql) contains the live 1 Dec body (lossless `user_source` dump, all 366 blank lines kept) plus only the 8 Wave 4 hunks. By diff: against live it shows exactly the Wave 4 hunks; against the Wave 4 file, only the 24/36 lines.
- Result on APEXQ_AWS: `Package Body XXCR_ROLLOUT_PKG compiled` in 15 s, `show errors` reported no errors, the body is VALID (DDL 2026-12-10 18:20:58), there are 0 invalid `XXCR%` objects, and the deployed `user_source` is line-identical to the script body. B1 and B2 are **fixed**.
- Read-only behaviour check through `validate_site_use_row`: overall `12,5` with order `125` now gives "Order Credit Limit (125) cannot exceed Overall Credit Limit (12.5)" (the old code read 125). `1.234,56` with `1000` and `1,000` with `999` both pass.
- Not exercised (it writes data): the edit-log maker-checker path. Test it on UAT: user A edits a row, user B edits the same row, then A tries to ack it. A should be blocked.
- Rollback: [db/xxcr_rollout_pkg_body_aws_20261210_pre_reapply.sql](db/xxcr_rollout_pkg_body_aws_20261210_pre_reapply.sql), the pre-deploy live body, runnable as is.
- `sql/02_xxcr_packages.sql` **synced** 2026-12-10: spec and body are line-identical to live `user_source`. The only change from the previous file is the 8 Wave 4 hunks. CRLF endings are kept, as in the original.

## 2. AI in app 600: what's configured

| Item | Live value |
|---|---|
| App AI service | `AWS Bedrock GPT-6.1 Sol` (`aws-bedrock-gpt-6-1-sol`, workspace default, OpenAI Responses API). Last HTTP 200 on 8 Dec; 403s on 6 Dec |
| Other services | Opus 5.5 and Haiku 4.5 returned 200 today; Sonnet 4.6 one 200. Sonnet 5.5 and Haiku 5.5 returned 403: the user confirmed they are **not enabled** in Bedrock |
| Consent message | empty |
| AI agents | none in the workspace |
| API available | `APEX_AI.GENERATE` (`p_system_prompt`, `p_service_static_id`, `p_response_json_schema`, `p_tools`, `p_model`, `p_reasoning_effort`), `APEX_AI.CHAT`, agent overloads, `GET_VECTOR_EMBEDDINGS`, consent APIs (from `DESC APEX_AI` on AWS) |

## 3. Where AI helps app 600 (ranked by backlog it clears)

Live backlog for project 1: 4,778 open duplicate rows and 4,845 findings.

1. **Duplicate second opinion (page 40).** Of the open duplicates, 3,978 are contact rows that the rules already settle (same site, same key). The judgement calls are the roughly 790 where **both sides are active**: 136 customer names (123 of them fuzzy, average similarity 90%), 345 address sites and 307 site uses. For each pair, send the two rows (name, address, account name, Open AR, activity) and get back JSON `{same_entity, survivor, confidence, reason}` via `p_response_json_schema`. Store it in a new `XXCR_AI_SUGGESTIONS` table and show it as a column with an Accept button that calls the existing `resolve_duplicate`. That way maker-checker and the edit log still see a person's decision. Keep the MACHINES/AFTERMARKET rule as a hard PL/SQL filter, not only in the prompt. Haiku 4.5 in a nightly batch is about 790 calls.
2. **"Explain and fix" on page 50.** The findings needing a person are small: 6 VAL-202, 12 VAL-301, 26 VAL-303, 17 VAL-304, 6 VAL-403 and 800 VAL-402. An on-demand explanation per row (rule text + row values → plain-English cause and suggested fix) helps the Finance Approver. Add a one-click "cutover readiness" summary per project.
3. **Upload change review (page 10).** After `process_excel_upload`, summarise `XXCR_XLS_DELTAS` and flag outliers: credit limits that jumped ×10/×100 (exactly the B1 comma symptom), mass payment-term changes, cleared mandatory fields.
4. **Address cleanup suggestions for NL973 (project 41).** Covers Dutch postcode format and AU state codes. Suggestions only: an accepted address edit flips `ADDRESS_MODE` to `NEW_ADDRESS` through the trigger and creates a new target location, so the UI must say so before Accept.
5. **Later: an "ask the workbench" agent** (APEX 26.2 AI agent with read-only SQL tools over `XXCR_STG_*` for the active project only; never `@ADG`; `XXCR_STG_PAYMENT_INSTR` left out by default, masked columns only if a feature needs them).

### Ground rules before any of this
- **Data leaving the DB:** cleared by the user on 2026-12-10 (no issue sending staging data to Bedrock `us-east-1`). Payment instruments stay in the extract (the user needs them); only AI prompts leave them out by default (masked fields can be added if a feature needs them).
- Set the app's AI consent message (it's empty).
- Put all AI calls in a new `XXCR_AI_PKG` (AGENTS.md: logic in packages). AI writes suggestions only, never staging rows.
- Pick the service per call with `p_service_static_id`. Decision 2026-12-10: Opus 5.5 for the duplicate review (a one-off run, so cost is not a concern). Sonnet 5.5 and Haiku 5.5 are not enabled.
- Calling `APEX_AI` outside APEX needs `apex_session.create_session(600, …)` first. `XXCR_AI_PKG.review_duplicates` does this when given `p_run_as`.

## 4. Duplicate second opinion: BUILT and piloted 2026-12-10 (user go-ahead for steps 1–3)

- **Deployed:** [sql/15_xxcr_ai_dup_review.sql](../../sql/15_xxcr_ai_dup_review.sql) creates table `XXCR_AI_DUP_SUGGESTIONS` and package `XXCR_AI_PKG`, both VALID. Page 40 has a new read-only "AI Second Opinion" grid, a `P40_AI_MIN_CONF` field (default 90), and an Apply button and process (`@can-edit-data`). The existing duplicates grid is unchanged. The repo page 40 is the re-export.
- **How it decides:** Opus returns SAME / DIFFERENT / UNSURE plus keep, confidence and reason. Fixed PL/SQL guards turn that into an action:
  - DIFFERENT → KEEP_BOTH_OVERRIDE.
  - UNSURE, or keep=CANDIDATE → REVIEW.
  - SAME customer with open AR or recent transactions → REVIEW.
  - SAME address with activity → REUSE_EXISTING.
  - SAME site use with open AR or open orders → REVIEW.
  - Otherwise → EXCLUDE_DUPLICATE.

  MACHINES vs AFTERMARKET accounts are kept apart with no model call. REVIEW is never applied in bulk. Suggestions are keyed on the pair rather than on `dup_id`, because `find_duplicates` re-creates OPEN rows.
- **Pilot (5 pairs, project 1, about 4–5 s per call at low reasoning effort):**
  - AWD vs CLARK Equipment Sales → DIFFERENT, 88%.
  - TEREX USA, LLC vs TEREX CORPORATION → DIFFERENT, 85%. The name rule had called it a 100% match.
  - Lot 8 vs Lot 454 Beadon Creek Rd (site and site use) → DIFFERENT, 90%.
  - 18 Wheeler St Belmont → SAME, 93% → REUSE_EXISTING (active site).

  All 5 match a manual read.
- **JSON schema mode is unreliable:** 2 of 5 calls with `p_response_json_schema` failed in APEX with ORA-20959 (the reply does not match the schema), and both succeeded prompt-only. The package now defaults to `p_use_schema => 'N'`. With 'Y' it retries prompt-only on ORA-20959; that fallback path hasn't been exercised yet.
- **Run AI Review button (deployed 2026-12-10 20:2x):** page 40 now has "Run AI Review (Background)" (`@can-admin-project`). `XXCR_AI_PKG.start_review_jobs` clears suggestions orphaned by a re-extract, then starts 6 `DBMS_SCHEDULER` jobs (`XXCR_AI_REV_<project>_<k>`, each `mod(stg_row_id, 6) = k`), each with its own APEX session as the clicking user. It refuses to start while jobs for the project are still running. `P40_AI_STATUS` shows progress on every page load. Excel download is on for the AI grid (only that grid). Expected: about 10 minutes for 800 pairs, unless Bedrock throttles 6 parallel Opus calls.
- **Not done:** the remaining 795 pairs. They run when a Rollout Admin clicks Run AI Review.
- **Not tested:** the Apply button (it writes duplicate resolutions), the AI grid in a browser, and the background jobs themselves (no run has been started).

## 5. B7: page 80 raw ORA-20521 (reported by the user 2026-12-10, fixed and deployed 20:2x)

- **Symptom:** "ORA-20521: Enter a valid EBS username and SoD role" when saving on page 80 tab 1. The activity log shows 4 such errors at 19:44–20:06, each a Save with an empty username (after a successful save the form clears the username but keeps the role).
- **Cause:** `P80_USERNAME` was optional and the page had no validations, so blanks reached `xxcr_security_pkg.save_user`. The per-project form had the same gap (blank project or user gives a raw ORA-20524).
- **Fix:** 4 validations: username required, username format (letters, digits, `._-@`, no spaces, at most 100 characters), override project required, override user required. All are scoped to their own button. The 3 fields use the required template, and the stale "AppsLocalLogin" help text now describes the TMS login. Verified in `apex_application_page_val`; not clicked through in a browser.
- **To run the rest:** `begin xxcr_ai_pkg.review_duplicates(p_project_id => 1, p_run_as => '<APP USER>'); end;`. It skips pairs that already have a suggestion and stops after 5 errors in a row.

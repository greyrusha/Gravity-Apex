# App 600 Phase 2 `v2` — Independent Round 2 Review

**Reviewer:** Kimi K3  
**Date:** 2026-12-16  
**Mode:** Independent, adversarial, read-only pre-deployment review  
**Verdict:** **HOLD — BLOCKERS REMAIN**

## 1. Audit Metadata & SHA-256 Verification

All 13 technical deliverables were read in full during the review, with targeted parent-repository comparisons where needed. No other model's `v2` review file was read. All computed SHA-256 digests matched the brief exactly:

| # | File | SHA-256 result |
|---:|---|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | MATCH — `7c510ce7a3ff7c7edd53d8785027456761e87db7a2444a8b72cd0bc51062d2ee` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | MATCH — `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | MATCH — `c60780339bf807a52c7ec8185ecb1b1c021d3a8a4dc9efe06a3a34a1071d72ee` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | MATCH — `1de4d5f73e31a6258e079562e73139527aa08223420ab241659f1d71c81d7ec7` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | MATCH — `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | MATCH — `e9c06a2c1590a7767c4bfce9760e00c9ce07b4f329d4e44564c0217839077d8c` |
| 7 | `sql/02_xxcr_packages.sql` | MATCH — `898599e339df9634310095a0fe213894bbeef0de72772d2d9025ca8457719952` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | MATCH — `f1584d63ff5cb5eef24926aa4d72ebd88541e84c380bd189e5f7ea699d19133b` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | MATCH — `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | MATCH — `8186c6288bce4ac2549dd5f876d734fdcba6533fee6a2745702027dd7074724e` |
| 11 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | MATCH — `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| 12 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | MATCH — `a9aa31da58f07b57eda4fcf5fc37f233b65e3bbfaee902d647c000f2ec409935` |
| 13 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | MATCH — `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |

### Live read-only verification performed

- Connected through SQLcl to **`APEXQ_AWS` as `GL_ACCOUNTS`**.
- Queried dictionary metadata through **`TMS_DTRXI4`** (`DTRXI4`) for PL/SQL record fields and API arguments, including `IBY_FNDCPT_COMMON_PUB`, `IBY_FNDCPT_SETUP_PUB`, `FND_PROGRAM`, and `HZ_PAYMENT_METHOD_PUB`.
- Checked direct, public, and enabled-role privileges relevant to `DBMS_FLASHBACK`.
- Ran the strictly read-only probe `SELECT dbms_flashback.get_system_change_number FROM dual`; it failed as `GL_ACCOUNTS` with **ORA-00904**.
- The DTRXI4 dictionary confirmed the positional `HZ_PAYMENT_METHOD_PUB.CREATE_PAYMENT_METHOD` signature and `FND_PROGRAM.INCOMPATIBILITY` / `DELETE_INCOMPATIBILITY` arguments used by the kit.
- No DDL, DML, compilation, concurrent request, APEX import, SQL*Loader run, or other write operation was performed. No reviewed source file was modified.

## 2. Overall `v2` Verdict

# **HOLD — BLOCKERS REMAIN**

- **Readiness/export is not currently executable as `GL_ACCOUNTS`:** the live read-only SCN probe failed, while readiness and export call `DBMS_FLASHBACK.GET_SYSTEM_CHANGE_NUMBER` on every path.
- **The normal export cannot pass customer validation:** exporter and loader disagree on the order of customer account and party IDs, so the `CUSTOMER` parent and every dependent pass fail.
- **Wrong-instance cutover remains possible:** a failed extract after an instance switch can restore old-instance staging under the new DB link, and readiness does not reject `EXTRACT_ERROR` or require validation against the new link.
- **The loader retry state machine is unsafe:** a failed validation can enter write-performing retry `IMPORT`, while the documented partial-import resume path rejects itself.
- **Reconciliation is not yet a reliable release gate:** it accepts missing UUID proof, omits essential parent/OU/value comparisons, can erase supersession, and can generate incomplete delta retries.

## 3. Round 1 Closure Audit

Only unresolved or partially resolved Round 1 items are listed here.

- **C-08 — PARTIALLY CLOSED.** Active-profile predicates exist, but catch-up leaves previously staged profiles included after they become inactive (`sql/02_xxcr_packages.sql:5740-5793`). `VAL-309` accepts any included profile row instead of requiring the matching currency/amounts (`:9005-9026`), and inline credit-currency controls remain writable (`p00010-customers-sites.apx:1323-1339`, `3171-3187`). Deployment cleanup also lacks an explicit transaction/error policy (`sql/26_xxcr_phase2_cutover_recon.sql:187-255`).
- **C-09 — PARTIALLY CLOSED / false greens remain.** Reconciliation accepts no HEADER or a null UUID (`sql/26:2359-2368`), verifies only a subset of expected values (`:2132-2228`), and retains stale evidence for lines absent from fresh staging (`:2427-2447`). The loader stores an account ID for `ACCT_RELATE`, not the relationship ID reconciliation queries (`ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1423-1481`; `sql/26:2164-2168`).
- **C-10 — PARTIALLY CLOSED.** Reconciliation changes `SUPERSEDED` batches back to reconciliation statuses (`sql/26:1291-1296`, `2336-2340`, `2457-2480`). Delta retry excludes unresolved `PENDING` and `UNCONFIRMED_MATCH` lines (`:1197-1206`).
- **C-11 — PARTIALLY CLOSED.** Freshness considers staging timestamps only (`sql/26:820-853`), not a changed DB link or failed extraction. `update_project_db_link` does not invalidate validation (`sql/02:565-576`), and export readiness has no project-status gate (`sql/26:875-886`).
- **C-12 — PARTIALLY CLOSED.** Retry `IMPORT` accepts a header in `ERROR` after failed validation (`ebs/03:392-398`); partial import also writes header `ERROR`, causing subsequent normal resume to fail (`:1854-1865`). HEADER mode/UUID validation is incomplete (`:270-399`).
- **C-14 — PARTIALLY CLOSED for AR receipt-method primaries.** Export stores `primary_flag` independently of `order_of_pref` (`sql/26:1896-1911`), but loader and preflight derive primary solely from preference 1 (`ebs/03:442-445`, `1525`).
- **C-15 — PARTIALLY CLOSED.** Existing relationship equivalence compares only bill-to/ship-to, ignoring relationship type and reciprocal flag (`ebs/03:1439-1456` versus creation at `1465-1466`).
- **C-17 — PARTIALLY CLOSED in Phase 1.** Phase 2 inner joins omit account-level rows, but Phase 1 still extracts, exposes, and accepts edits for them (`sql/02:5915-5963`, `5988-6015`, `10540-10543`, `11935` onward).
- **C-18 — PARTIALLY CLOSED.** `sql/02_xxcr_packages.sql` ends at `:13318-13319` without the claimed `USER_ERRORS` post-compile assertion. Reconciliation also treats missing/null UUID proof as acceptable (`sql/26:2359-2368`).

All other Round 1 items not listed above were verified closed in the reviewed source or are N/A under owner-locked `D-01`–`D-04`; this is static closure, not live runtime certification.

## 4. New `v2` Findings

### Blocker 1 — `DBMS_FLASHBACK` is not callable by the deployment schema

**Evidence:** `sql/26_xxcr_phase2_cutover_recon.sql:919`, `946`, `1141`.

**Failure mechanism:** `get_readiness_counts`, `readiness_summary_text`, and `generate_export_batch` all call `DBMS_FLASHBACK.GET_SYSTEM_CHANGE_NUMBER`. As the actual `GL_ACCOUNTS` user, the read-only probe failed with ORA-00904, and no direct, PUBLIC, or enabled-role execute grant was visible. Page 60 readiness/export therefore fails before a valid batch can be produced; a definer-rights package cannot rely on a role grant in any event.

**Minimal lean fix:** During approved deployment, have a DBA grant `EXECUTE ON SYS.DBMS_FLASHBACK` directly to `GL_ACCOUNTS`, add the privilege to deployment prerequisites, and rerun the read-only SCN probe before compilation/testing.

### Blocker 2 — `CUSTOMER` account/party IDs are reversed across the wire contract

**Evidence:** Export assigns account ID to `src_ebs_id_1` and party ID to `src_ebs_id_2` at `sql/26:1372-1374` and `1403-1406`. Loader requires the reverse at `ebs/03:481-494`, comparing `cust_account_id` to ID 2 and `party_id` to ID 1.

**Failure mechanism:** A normal exported customer searches for an account whose ID equals the party ID and whose party ID equals the account ID. `NO_DATA_FOUND` puts `CUSTOMER` in `ERROR`; every dependent row then fails parent readiness.

**Minimal lean fix:** Keep the exporter/lineage convention and change loader predicates to `hca.cust_account_id = r.src_ebs_id_1` and `hca.party_id = r.src_ebs_id_2`, updating the requirement text at `ebs/03:481-482` accordingly.

### Blocker 3 — Failed extraction can associate old-instance staging with a new instance and still export it

**Evidence:** `sql/02:565-576` changes the link unconditionally; Page 1 saves scope and calls it at `p00001-home.apx:1548-1557`. The job start commits at `sql/02:5115-5136`. Failure rolls back extraction and sets `EXTRACT_ERROR` without restoring the old link at `:5002-5020`. Export readiness has no extraction-status check at `sql/26:875-886` and freshness ignores the link at `:820-853`.

**Failure mechanism:** After a successful TTRXI extract, switching to PTRXI and encountering an extract failure restores previously committed TTRXI staging while leaving the project on ADG. Previously valid timestamps can remain fresh, allowing old-instance IDs and values to be exported as PTRXI data.

**Minimal lean fix:** Reject a normalized-link change whenever staging exists; require explicit clear before switching. Also block export for `EXTRACTING`, `CATCHING_UP`, and `EXTRACT_ERROR`, and invalidate validation/duplicate-scan timestamps on any link change.

### High 4 — Loader `ERROR` header breaks both import safety and retry/resume

**Evidence:** `ebs/03:392-398`, `1854-1865`; contradictory runbook statements at `ebs/README_EBS_CUTOVER_DEPLOY.md:62`, `67`.

**Failure mechanism:** Failed validation can leave header `ERROR`, no `NEW` rows, and detail errors. `IMPORT / Retry=Y` accepts that state and performs writes without a clean validation. Conversely, partial import sets header `ERROR`; after retry clears errors but leaves `VALIDATED` rows, normal `IMPORT=N` rejects the header, contrary to the documented resume path.

**Minimal lean fix:** Require header `VALIDATED` for both normal and retry import. Keep/set `VALIDATED` after partial import, while reserving `ERROR` for failed validation, so failed validation cannot write and normal resume remains possible.

### High 5 — Reconciliation can report `RECONCILED_OK` without verifying essential identity and values

**Evidence:** `sql/26:2100-2106`, `2132-2228`, `2450-2465`.

**Failure mechanism:** Remote queries are primarily ID-only. Examples:

- `ACCT_RELATE` stores expected type and three flags at `:1825-1839`, but the cursor omits type and verification compares only bill-to/ship-to.
- `PROF_AMT` checks limits but not account, currency, parent site-use/location, or OU.
- `CONTACT` has no target-OU join and never compares its stored expected primary flag.
- Expected `N` primary flags are not compared symmetrically for `SITE_USE` or receipt methods.
- `IBY_INSTRUMENT` verifies only ID/activity, not payer/OU, instrument identity, location, or expected primary.
- Customer/site verification does not prove the expected account and parent linkage.

A loader/API wiring error can therefore create or reuse the wrong record while every line is marked verified.

**Minimal lean fix:** Before `VERIFIED_IN_EBS`, join each staged ID to expected account/OU/parent and compare every persisted `expected_*` value, including relationship type/reciprocal, currency/location, contact primary, and symmetric primary flags.

### High 6 — Missing or UUID-less staging HEADER is accepted as evidence

**Evidence:** `sql/26:2359-2368`.

**Failure mechanism:** The query counts only HEADER rows with a different **non-null** UUID. Zero HEADER and HEADER with null `record_ref_code` both return zero mismatches and pass. Colliding numeric staging rows can consequently be used without proof that they belong to the selected export.

**Minimal lean fix:** Require exactly one staging HEADER whose `record_ref_code = l_batch_uuid`; fail on null local UUID, no match, duplicates, or mismatch, and verify its target OU/environment metadata.

### High 7 — Shared OU/reference caches are not keyed by EBS instance

**Evidence:** Full cache replacement at `sql/02:700-702` and `928-935`; explicit acknowledgement that no link key exists at `:4980-4983`; unkeyed consumers at `:972-978`, `1357-1394`, `8559-8615`, `9485-9494`. New-project OU LOVs are independent of `P1_NEW_DB_LINK` at `p00001-home.apx:668-718`, `753-766`, `1346-1356`.

**Failure mechanism:** The last refreshed TTRXI/DTRXI4/PTRXI cache supplies every project's OUs, COAs, and setup LOVs. Another project can select an OU unavailable on its instance, inherit wrong metadata, validate against wrong setup, or derive balancing-segment position from the wrong COA.

**Minimal lean fix:** Add normalized `DB_LINK_NAME` to both cache tables/keys and every consumer join/filter. Populate/delete per link, filter Page 1 LOVs by the selected link, clear OU selections on link change, and validate OU IDs against the selected link before project creation/extraction.

### High 8 — `ACCT_RELATE` returns the wrong primary identifier

**Evidence:** `ebs/03:1423-1434`, `1450-1481`; reconciliation expects `cust_acct_relate_id` at `sql/26:2164-2168`.

**Failure mechanism:** `p_result.primary_id` remains `cust_account_id` for both existing and newly created relationships. Reconciliation queries relationship IDs, so legitimate rows become `MISSING_IN_EBS` or unconfirmed instead of exact-ID verified.

**Minimal lean fix:** Keep account IDs in separate locals for the API. After create/reuse, resolve the unique active `cust_acct_relate_id` by both accounts and OU, fail on ambiguity, and store that relationship ID in `p_result.primary_id`.

### High 9 — Receipt-method primary flag and preference can contradict each other

**Evidence:** `sql/26:1896`, `1900`, `1911`; `ebs/03:442-445`, `1525`; independent validation at `sql/02:1343-1349`.

**Failure mechanism:** Export and reconciliation preserve explicit `primary_flag`, but loader derives primary only from `order_of_pref=1`. `Y/2` creates nonprimary despite expected primary; `N/1` creates primary despite expected nonprimary.

**Minimal lean fix:** Fail preflight on contradictory AR rows before writes. Use one explicit authority consistently for preflight, API, and reconciliation, or require exact agreement between flag and preference.

### High 10 — Reconciliation resurrects superseded batches and their replay lineage

**Evidence:** Supersession at `sql/26:1291-1296`; parent/current checks at `:1176-1193`; unrestricted reconciliation selection/update at `:2336-2340`, `2457-2480`.

**Failure mechanism:** Reconciling an old batch overwrites `SUPERSEDED` with `RECONCILED_OK`, `RECONCILED_PARTIAL`, or `RECON_DIAGNOSTIC`. It can again pass current-parent/current-CUTOVER-ancestor checks and the operator card no longer warns that it is obsolete.

**Minimal lean fix:** Reject reconciliation of `SUPERSEDED` batches, or refresh evidence while explicitly preserving `status='SUPERSEDED'`.

### High 11 — Delta retry silently omits unresolved pending/unconfirmed rows

**Evidence:** Retry inclusion at `sql/26:1197-1206`; nonterminal staging maps to `PENDING` at `:2393-2397`; diagnostic matches map to `UNCONFIRMED_MATCH` at `:2443-2447`.

**Failure mechanism:** A fatal import can leave committed rows, errors, and unprocessed `NEW`/`VALIDATED` rows. Retry generation exports only the selected retry statuses, silently leaving pending/unconfirmed records out of the replacement batch.

**Minimal lean fix:** Include every terminal nonverified line, or fail delta generation whenever `PENDING`/`UNCONFIRMED_MATCH` remains and require explicit operator resolution. Do not silently discard nonverified rows.

### High 12 — Catch-up does not retire profiles that became inactive after extraction

**Evidence:** Active remote predicate at `sql/02:5740-5757`; insert-only-if-missing local logic at `:5767-5793`; export takes included local rows without a fresh status check at `sql/26:1613-1629`.

**Failure mechanism:** A profile active at initial extract and later deactivated disappears from the remote result but remains included locally with stale limits. It is subsequently exported, contrary to D-02's inactive-profile exclusion.

**Minimal lean fix:** Reconcile existing staged IDs with the active remote set during catch-up. Remove/exclude untouched inactive rows, raise an error for edited rows, and clear inherited untouched inline limits. Add a final inactive-profile export guard.

### Medium 13 — Inline credit-authority validation remains incomplete

**Evidence:** `sql/02:9005-9026`; editable currency columns at `p00010-customers-sites.apx:1323-1339`, `3171-3187`; Phase 2 currency-blind change detection at `sql/26:856-873`.

**Failure mechanism:** `VAL-309` passes when any included sheet-5 row exists, even if none matches the changed inline currency/amounts. It does not cover customer-level edits or currency-only changes, leaving misleading staging that the authoritative export silently ignores.

**Minimal lean fix:** Make both inline credit-currency columns `displayOnly`/`queryOnly`. Align `VAL-309` with Phase 2: changed inline currency/amounts require an included sheet-5 row matching all of them; add the customer-level equivalent.

### Medium 14 — Account-level payment rows remain editable in Phase 1 despite fail-closed scope

**Evidence:** `sql/02:5915-5963`, `5988-6015`, `10540-10543`, and payment upload processing beginning at `:11935`.

**Failure mechanism:** Account-level IBY/AR rows are extracted and shown as included, editable workbook rows, but Phase 2 silently drops them through inner joins. Users can edit data that can never be imported, contrary to D-01's exclusion requirement.

**Minimal lean fix:** Require non-null site-use IDs in both extraction branches and insertion; filter workbook generation to site-use rows, reject legacy account-level rows on upload, and clean up existing account-level staging.

### Medium 15 — Existing relationship equivalence ignores type and reciprocal setting

**Evidence:** `ebs/03:1439-1456` versus creation at `1465-1466`; matching recon omission at `sql/26:2166`, `2223-2226`.

**Failure mechanism:** An existing active relationship with a different type or reciprocal flag returns `SKIPPED_EXISTS`, and reconciliation also misses the mismatch.

**Minimal lean fix:** Compare normalized relationship type and reciprocal flag in both loader equivalence and reconciliation, alongside bill-to/ship-to.

### Medium 16 — EBS HEADER gate does not require UUID or enforce all mode restrictions

**Evidence:** `ebs/03:270-399`; UUID emitted at `sql/26:1954`.

**Failure mechanism:** Loader never validates `record_ref_code`, does not restrict `export_mode` to the three generated values, and does not reject a `CUTOVER`-stamped file on TTRXI/DTRXI4. Such a file can import yet remain unreconcilable or violate D-03's mode restriction.

**Minimal lean fix:** Require a nonempty 32-hex UUID, allow only `DRY_RUN`/`CUTOVER`/`DELTA_RETRY`, and reject `CUTOVER` outside PTRXI. Preserve the intended PTRXI `DELTA_RETRY` path; do not restrict production retry to `DRY_RUN` semantics.

### Medium 17 — Fresh reconciliation leaves stale evidence on lines absent from staging

**Evidence:** `sql/26:2427-2447`.

**Failure mechanism:** Reset clears only status/timestamp. Lines not returned by current staging retain old IDs, request ID, status, and error text while becoming pending/unconfirmed, misleading operators and retry decisions.

**Minimal lean fix:** Null all remote evidence columns in the reset before applying fresh Stage A evidence. The existing savepoint already preserves prior evidence on failure.

### Medium 18 — Deployment cleanup has client-dependent partial-commit/error behavior

**Evidence:** `sql/26:13-15`, `187-255`.

**Failure mechanism:** One unreachable/unsupported legacy link aborts cleanup after earlier per-link updates. The script lacks `WHENEVER SQLERROR EXIT ... ROLLBACK`; under continue-on-error clients, later DDL can commit partial cleanup.

**Minimal lean fix:** Either make cleanup best-effort with per-link savepoint/rollback/warn-and-continue, or make it mandatory with script-level exit-on-error rollback before package installation.

### Medium 19 — Catch-Up silently ignores the instance displayed in Page 1

**Evidence:** Full extraction applies `P1_DB_LINK_NAME` at `p00001-home.apx:1556`; Catch-Up validates only source OU and starts the stored-link job at `:1604-1635`.

**Failure mechanism:** The editable selector says “EBS Instance (Extract & LOV Source),” but changing it and choosing Catch-Up has no effect. The job silently uses the previously stored link, confusing the operator and defeating the expected instance-switch workflow.

**Minimal lean fix:** Fail Catch-Up when normalized submitted link differs from the stored link, analogous to its source-OU check, or make the selector read-only for Catch-Up with clear guidance that switching requires a fresh full extract.

### Low 20 — Phase 1 package lacks its claimed post-compile assertion

**Evidence:** `sql/02_xxcr_packages.sql:13318-13319`.

**Failure mechanism:** A runner that does not independently inspect compilation errors can report successful script completion with an invalid `XXCR_ROLLOUT_PKG`.

**Minimal lean fix:** Append a deployment-stopping `USER_ERRORS` assertion for specification and body, consistent with the other package scripts.

### Low 21 — Lookup seed can commit before its final verification fails

**Evidence:** `ebs/00_apps_seed_hz_created_by_module.sql:71-88`, `110-122`.

**Failure mechanism:** Date correction applies only to disabled rows, so enabled but expired/future rows can fail activation checks. `COMMIT` precedes the final `AR_LOOKUPS` assertion, so a reported failure cannot roll back the seed.

**Minimal lean fix:** Apply required date corrections independently of enabled status and move commit after every assertion succeeds.

## 5. Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`)

1. **APEX privilege, compile, and SCN smoke gate.** After the approved direct grant, compile both APEX packages, run Page 60 readiness/counts, generate a small DRY_RUN, and verify one consistent SCN snapshot, LF-only UTF-8 bytes, 120 columns, BLOB SHA-256, and successful download. Confirm no ORA-00904/ORA-01466 occurs immediately after deployment DDL.
2. **Full wire/API E2E with every record type.** Load a representative exported batch through SQL*Loader and run VALIDATE. Prove `CUSTOMER` binds account/party correctly, then IMPORT sites, site uses, profile amounts, contacts, relationships, receipt methods, and IBY assignments. Include primary/nonprimary combinations and verify exact returned IDs, MOAC/TCA ownership, GL/CCID values, DFFs, and receipt/IBY parentage.
3. **Validation/import state-machine fault injection.** Attempt retry IMPORT after failed validation and prove zero writes. Force partial import with successes, errors, and unprocessed rows; retry errors, resume normal import, and verify only documented states/transitions and per-row commits. Test 0-row retry and fatal exits.
4. **Instance isolation and credit catch-up.** Extract on TTRXI, switch instance, force extract failure, and verify old staging cannot be exported under the new link. Alternate TTRXI/DTRXI4 cache refreshes and confirm OU/COA/LOV isolation. Deactivate an already extracted profile, run catch-up, and prove it is excluded/blocked rather than exported.
5. **Adversarial reconciliation and retry.** Test missing/null/wrong/correct UUID; alter relationship type/reciprocal, profile currency/parent, contact primary/OU, and expected `N` primary values; reconcile a superseded batch; exceed 16 rows per type; and create fatal partial results containing errors plus pending rows. Every mismatch must be flagged, supersession preserved, and delta generation complete or explicitly blocked.

---

**Verification boundary:** The findings above combine static source proof with the explicitly listed read-only dictionary/privilege probes. No EBS package compilation, SQL*Loader execution, API write, APEX import, or Interactive Grid runtime test was performed.

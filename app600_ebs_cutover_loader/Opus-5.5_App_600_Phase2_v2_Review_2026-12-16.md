# Opus 5.5 — App 600 Phase 2 `v2` Independent Review (Round 2)

**Date:** 2026-12-16 · **Reviewer:** Claude Opus 5.5 (`claude-opus-5-5`) · **Mode:** read-only, adversarial · **Brief:** `Model_Review_Brief_v2_2026-12-16.md`

---

## 1. Audit Metadata & SHA-256 Verification

All 13 SHA-256 digests and line counts match brief §2 exactly.

| # | File | SHA-256 | Lines | How it was read |
|---:|---|---|---:|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | match | 126 | In full |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | match | 255 | In full |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | match | 141 | In full |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | match | 1,920 | In full |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | match | 309 | In full |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | match | 78 | In full |
| 7 | `sql/02_xxcr_packages.sql` | match | 13,319 | **Not line by line.** Read the full 2,204-line upstream→v2 diff (`sql/phase1_packages.patch`), plus targeted reads of `update_project_db_link`, `run_extract_job`, the cache refreshes, the payment extract, `refresh_val_rollup`, `find_duplicates`, `resolve_duplicate` and the `process_excel_upload` helpers. A script audited all 30 `q'~…~'` dynamic statements: bind count and order against `USING`, PL/SQL identifiers left inside SQL text, and static links. |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | match | 2,563 | In full |
| 9 | `apexlang/.../p00000-global-page.apx` | match | 104 | Diff vs parent app |
| 10 | `apexlang/.../p00001-home.apx` | match | 1,752 | Diff vs parent app, plus the changed items and processes |
| 11 | `apexlang/.../p00010-customers-sites.apx` | match | 4,705 | Diff vs parent app, plus region, edit and process structure |
| 12 | `apexlang/.../p00060-ebs-cutover-recon.apx` | match | 1,396 | Region SQL (lines 1–90, 514–570) and all items, buttons and processes (880–1396). IG column metadata skimmed. |
| 13 | `apexlang/.../navigation-menu.apx` | match | 127 | Diff vs parent app |

**Live read-only endpoints queried** (SQLcl saved connection `APEXQ_AWS`; every statement was a `SELECT`):
- **`APEXQ_AWS`, as `GL_ACCOUNTS`:**
  - Privileges (`USER_TAB_PRIVS`, `ALL_TAB_PRIVS`, `SESSION_PRIVS`, `ALL_OBJECTS`) and a direct `dbms_flashback` call.
  - `XXCR_PROJECTS` metadata and data.
  - `USER_TAB_COLUMNS` for the 237 staging and project column references in `sql/26`.
  - `USER_SOURCE` and `USER_DEPENDENCIES` for `XXCR_ROLLOUT_PKG` and `XXCR_AI_PKG`; `XXCR_CTX_PKG` procedures.
- **`@TMS_DTRXI4` (APPS on DTRXI4):**
  - `ALL_TAB_COLUMNS`: the 56 columns `ebs/03` references.
  - `ALL_ARGUMENTS`: 131 named parameters across 17 APIs.
  - `ALL_PLSQL_TYPE_ATTRS`: 174 fields across 20 API record types.
  - `ALL_SOURCE` excerpts: `FND_PROGRAM.INCOMPATIBILITY`, `FND_FLEX_DSC_API.MODIFY_SEGMENT`, `HZ_PAYMENT_METHOD_PUB`, the `IBY_FNDCPT_SETUP_PUB` priority shift, the `HZ_ACCOUNT_VALIDATE_V2PUB` role-primary check, and `HZ_UTILITY_V2PUB` created_by_module validation.
  - Lookups and setup: `FND_LOOKUP_TYPES`, `FND_FLEX_VALUE_SETS`, `FND_APPLICATION`, and `HZ_CUST_ACCOUNTS` counts.
- **`@ADG` (APPSREAD on PTRXI):** `USER_USERS`, `USER_ROLE_PRIVS`, `SESSION_ROLES`, `GLOBAL_NAME`.
- **`@TMS`:** `GLOBAL_NAME` only.
- **Nothing written:** no DDL, DML, compilation, concurrent request or `apex import` was run, and no code file was modified.

**Deployment-state facts observed:**
- `XXCR_EXPORT_BATCHES` and `XXCR_EXPORT_LINES` do not exist on APEXQ_AWS yet. `sql/26` will take the fresh-create path; its v1→v2 upgrade branches (lines 146–183) are untested but don't apply to the first deploy.
- All 3 live projects have `DB_LINK_NAME = 'ADG'`.

**Independence disclosure:**
- One folder-wide `grep` for `src_ebs_id_1` printed three lines from two other models' v2 review files (GPT-6 and Kimi_K3). The lines concern the CUSTOMER ID swap (B-2).
- I had already found that defect from `sql/26:1372-1373` and `ebs/03:489-490` before that grep ran.
- I did not open or read those files. Every later search was restricted to the 13 deliverables and the parent repo.

---

## 2. Overall `v2` Verdict: **HOLD — BLOCKERS REMAIN**

- **`XXCR_CUTOVER_PKG` cannot compile on APEXQ_AWS (B-1).** `GL_ACCOUNTS` has no EXECUTE on `SYS.DBMS_FLASHBACK` (verified live: ORA-00904). Page 60's before-header process calls the package, so the page fails on every load.
- **The CUSTOMER wire contract is swapped between exporter and importer (B-2).** Every CUSTOMER row fails `VALIDATE`, and every child row then fails as "parent not ready". On DTRXI4, 0 of 128,096 active accounts have `cust_account_id = party_id`, so no batch can pass validation.
- **Two High defects would surface on the first successful import:**
  - AR receipt methods that are primary in the source are created non-primary (H-1).
  - Loaded `ACCT_RELATE` rows can never reconcile (H-2).
- **The rest of the dynamic-link refactor and the EBS API surface held up under live checks:**
  - All 30 `@#LINK#` statements bind correctly, and no static `@adg` remains.
  - Every API parameter, record field and column referenced by `ebs/03` and `ebs/04` exists on DTRXI4.
  - FND incompatibility, IBY priority and HZ role-primary behaviour match the code's assumptions.
- **All four fixes are small:** one DBA grant plus three local edits in `ebs/03`. After them, and a re-review of the touched lines, I expect **GO FOR TTRXI DRESS REHEARSAL**.

---

## 3. Round 1 Closure Audit (partially closed or still broken only)

| ID | Status | Evidence | Residual gap |
|---|---|---|---|
| **C-11** | **STILL BROKEN** (cannot be deployed) | `sql/26:919, 946, 1141` | The snapshot design is sound, but `dbms_flashback.get_system_change_number` does not compile for `GL_ACCOUNTS` (B-1). The freshness logic itself checks out: staging `updated_at` changes only through Excel upload, extract and duplicate resolution. `refresh_val_rollup` stamps `last_validate_at` after its own row updates (`sql/02:8309-8313`). Page 10 grids are read-only (no edit or DML process). |
| **C-09** | PARTIALLY CLOSED | `sql/26:2164-2168, 2204-2209, 2440`; `ebs/03:1423-1434, 1474-1480` | `ACCT_RELATE` verification compares `cust_acct_relate_id` against account IDs (H-2). The batch-UUID guard is skipped when the staging HEADER is missing or has a null reference (L-3). |
| **C-14** | PARTIALLY CLOSED | `ebs/03:440-445, 1525`; `sql/02:5957-5958` | The AR_RECEIPT_METHOD preflight keys on `order_of_pref = 1`, which is always NULL for AR rows, so it never fires (H-1). Groups with only `primary_flag = 'N'` rows are still auto-promoted by TCA (L-4). |
| **C-18** | PARTIALLY CLOSED | end of `sql/02`; `sql/26:13-15` | `sql/02` has no post-compile `USER_ERRORS` assertion, despite the claim. `sql/26` has no `WHENEVER SQLERROR EXIT` (L-2). |
| **C-10 / C-12** | PARTIALLY CLOSED (runbook only) | `README:62, 67` vs `ebs/03:393, 396, 1861-1865` | The code is fail-safe, but the README describes a different HEADER lifecycle (L-1). |

**All other Round 1 items are verified closed in code or N/A under D-01 to D-04:** C-01..C-08, C-13, C-15..C-17, U-OPUS-1..3, U-KIMI-1..6 and U-ERGO-1..2. C-04, C-05, U-OPUS-3 and U-ERGO-1..2 were also confirmed against the live DTRXI4 dictionary.

---

## 4. New `v2` Findings (ranked)

### B-1 [Blocker] `XXCR_CUTOVER_PKG` body fails to compile: no EXECUTE on `DBMS_FLASHBACK`
- **Where:** `sql/26:919` (`get_readiness_counts`), `sql/26:946` (`readiness_summary_text`), `sql/26:1141` (`generate_export_batch`).
- **Mechanism:**
  - The package is definer-rights, owned by `GL_ACCOUNTS`.
  - `GL_ACCOUNTS` has a direct grant on `SYS.DBMS_CRYPTO` only. `DBMS_FLASHBACK` is absent from its `ALL_OBJECTS`: there is no PUBLIC grant, no role, and no relevant `ANY` privilege. Live, `select dbms_flashback.get_system_change_number from dual` returns ORA-00904.
  - At deploy, the body gets PLS-00201 at all three lines. The closing assertion (`sql/26:2548`) raises -20999 before `allow_diagnostic_status` runs, so the `RECON_DIAGNOSTIC` and `UNCONFIRMED_MATCH` check constraints are never installed.
  - `init-active-project-p60` calls `readiness_summary_text` before the page renders, so Page 60 errors on every load.
  - Offline `apex validate` cannot detect any of this.
- **Lean fix:**
  - Add a DBA prerequisite, `grant execute on sys.dbms_flashback to gl_accounts;`, the same pattern already used for `DBMS_CRYPTO`.
  - Add a fail-fast pre-check at the top of `sql/26` (`ALL_OBJECTS` visibility), then rerun all of `sql/26` so the constraint swap executes.
  - **Alternative without a grant (verified live):** `l_scn := timestamp_to_scn(systimestamp);`. `AS OF SCN` against that value works for `GL_ACCOUNTS`. The SCN can trail by about 3 seconds, which is acceptable because the snapshot is still read-consistent.

### B-2 [Blocker] CUSTOMER `src_ebs_id_1` and `src_ebs_id_2` are swapped between exporter and importer
- **Where:**
  - Exporter: `sql/26:1372-1373` writes `src_ebs_id_1 = src_cust_account_id` and `src_ebs_id_2 = src_party_id`. Line `sql/26:1406` records the same lineage in `XXCR_EXPORT_LINES`.
  - Importer: `ebs/03:489-490` matches `hca.cust_account_id = r.src_ebs_id_2 and hca.party_id = r.src_ebs_id_1`, and the requirement message at `ebs/03:481-482` uses the same order.
- **Mechanism:**
  - `VALIDATE` raises "No active customer account and party match the supplied CUSTOMER IDs" for every CUSTOMER row.
  - `parent_row` then fails every SITE, SITE_USE, PROF_AMT, CONTACT and PAYMENT_INSTR row, and every ACCT_RELATE row with a CUSTOMER parent, with "parent … is not ready (ERROR)".
  - On DTRXI4, 0 of 128,096 active accounts have equal account and party IDs, so the failure is total.
  - It fails closed (no EBS writes), but no batch can get past `VALIDATE`.
  - Gate 2's "120/120 parity" check is positional, so it cannot catch a semantic swap.
- **Lean fix (`ebs/03` only):**
  - Match `hca.cust_account_id = r.src_ebs_id_1 and hca.party_id = r.src_ebs_id_2`, and reorder the error message to match.
  - Keep the exporter and `XXCR_EXPORT_LINES` convention: recon and lineage already rely on it, and recon verifies CUSTOMER lines through `ebs_primary_id`, which is the account ID.

### H-1 [High] Source-primary AR receipt methods are created non-primary; primary preflight never fires; mismatch never clears
- **Where:**
  - Extract: `sql/02:5957-5958` and `6013-6014`. AR rows get `src_primary_flag = rm.primary_flag` and NULL `src_order_of_pref` / `tgt_order_of_pref`.
  - Export: `sql/26:1896` writes the primary flag to column 55; `sql/26:1900` writes column 119, which is NULL for AR rows.
  - Import: `ebs/03:1525` sets `primary_flag := case when r.order_of_pref=1 then 'Y' else 'N' end`. The preflight at `ebs/03:440-445` keys on the same column.
  - Recon: `sql/26:2212-2214`.
- **Mechanism:**
  - Every AR_RECEIPT_METHOD row arrives with `order_of_pref = NULL`, so `RA_CUST_RECEIPT_METHODS.primary_flag` is created as `'N'` even when the source and Excel say `'Y'`.
  - `HZ_PAYMENT_METHOD_PUB` accepts `'N'` and does not auto-promote (verified in its DTRXI4 source).
  - The new BILL_TO therefore has no primary receipt method, which breaks receipt-method defaulting on transactions.
  - Neither the batch-wide primary-conflict preflight nor the live "different primary exists" check ever fires.
  - Recon marks the line `VALUE_MISMATCH`. A `DELTA_RETRY` re-exports it, ebs/03 finds the non-primary match and returns `SKIPPED_EXISTS`, and the mismatch never clears.
- **Lean fix (`ebs/03` only):**
  - For AR rows, take the flag from column 55: `l_receipt.primary_flag := case when nvl(r.primary_flag, case when r.order_of_pref=1 then 'Y' end)='Y' then 'Y' else 'N' end;`.
  - Change the preflight predicate (`ebs/03:444`) the same way: `nvl(s.primary_flag, case when s.order_of_pref=1 then 'Y' end)='Y'`.
  - The existing `l_nonprimary_count` guard then fails closed on replay.

### H-2 [High] `ACCT_RELATE` never reconciles: the importer stores account IDs, recon looks up `cust_acct_relate_id`
- **Where:**
  - Importer: `ebs/03:1425`, `1432` and `1434` store `ebs_primary_id = cust_account_id` and `ebs_secondary_id = related account`. The call at `ebs/03:1474-1480` uses the 5-argument overload, which returns no relationship ID.
  - Recon: `sql/26:2164-2168` queries `a.cust_acct_relate_id in (:i1..:i16)`; `sql/26:2204-2209` is the guard; `sql/26:2440` maps an unverified `STG_LOADED` line to `MISSING_IN_EBS`.
- **Mechanism:**
  - DTRXI4 exposes both `HZ_CUST_ACCT_RELATE_ALL.CUST_ACCT_RELATE_ID` and a 6-argument `CREATE_CUST_ACCT_RELATE` overload with `X_CUST_ACCT_RELATE_ID` (verified in `ALL_ARGUMENTS`). `ebs/03` uses neither.
  - Recon therefore compares relationship IDs against account IDs. They never match, and on an accidental collision the account-number guard rejects the match.
  - Every `LOADED` or `SKIPPED_EXISTS` relationship becomes `MISSING_IN_EBS`, so any batch with relationships can never reach `RECONCILED_OK`.
  - `DELTA_RETRY` then re-exports those lines indefinitely: `SKIPPED_EXISTS` in EBS, `MISSING_IN_EBS` again in recon.
- **Lean fix (`ebs/03` only):**
  - Call the overload with `x_cust_acct_relate_id => p_result.primary_id`.
  - On the existing-row path, select `min(hcara.cust_acct_relate_id)` into `p_result.primary_id`.
  - Keep the related account ID in `ebs_secondary_id`.
  - `sql/26` needs no change, and its guard becomes a genuine cross-check.

### M-1 [Medium] The extract job holds one long transaction over the shared caches, and the caches are not keyed by instance
- **Where:**
  - `sql/02:4974-4983` (`run_extract_job`) takes `select … for update` on the project without NOWAIT, then calls `refresh_ou_cache` and `refresh_ebs_ref_lovs` (delete-all plus insert at `sql/02:700` and `928`). Nothing commits until the whole extract finishes.
  - The v1 guard that skipped the cache refresh while another extract was running was removed (patch lines 1280–1326).
- **Mechanism:**
  - **Lock contention:** the project row and every row of `XXCR_EBS_OU_CACHE` and `XXCR_EBS_REF_LOVS` stay locked for the whole extract, which can take minutes. A second project's extract, or the Page 1 "Refresh EBS Operating Units & Reference LOV Cache" button, blocks on the cache `delete` until then, risking APEX/ORDS request timeouts.
  - **Cross-instance data:** the caches have no link key, so a TTRXI project's validation and Excel LOVs can reflect PTRXI or DTRXI4, whichever refreshed last. That contradicts D-03, which says the selected instance drives the OU/LOV cache refresh and validation. EBS import still re-checks everything and fails closed.
- **Lean fix:**
  - Commit the two cache refreshes in an autonomous-transaction helper, or before taking the project lock.
  - Use `for update nowait` on the project row.
  - Either document that the caches are instance-global and re-run Validate right after each extract, or add `db_link_name` to the cache rows and filter on it.

### M-2 [Medium] Switching a project's EBS instance does not invalidate validation or duplicate-scan freshness
- **Where:**
  - `sql/02:565-577`: `update_project_db_link` changes only `db_link_name` and `updated_at`.
  - Page 1 `run-adg-extract` calls it before queuing the job.
  - Readiness (`sql/26:845-854, 1285`) compares freshness against staging `updated_at` only and ignores `xxcr_projects.status`.
- **Mechanism:**
  - An admin switches a project from TTRXI to PTRXI and starts an extract.
  - If the job fails (remote error, lock timeout), it rolls back and marks the project `EXTRACT_ERROR`, leaving staging untouched.
  - The project now points at PTRXI, but its data was extracted and validated against TTRXI, and `last_validate_at` still looks current.
  - If the other blockers are zero, CUTOVER becomes available for data that came from a weekly clone.
- **Lean fix:**
  - In `update_project_db_link`, when the normalized link actually changes, set `last_validate_at = null` and `last_dup_scan_at = null` (or bump `snapshot_revision`).
  - Optionally, make `read_readiness` require `status not in ('EXTRACT_ERROR','EXTRACTING')`.

### L-1 [Low] The README's HEADER lifecycle differs from the code, and one runbook step is impossible
- **README vs code:**
  - `README:62` says "A partial import keeps the header VALIDATED". The code sets `ERROR` (`ebs/03:1861-1865`).
  - `README:67` says retry import "requires a VALIDATED header". The code also accepts `ERROR` (`ebs/03:396`).
- **Impossible step:** `README:67` says to "resume normal import" after an interrupted request. Normal `IMPORT` requires a `VALIDATED` header (`ebs/03:393`), and the header is `ERROR` at that point, so the operator must run `VALIDATE` (Retry = N) first.
- **Header regression:** a no-op `VALIDATE` on a fully loaded batch flips the HEADER from `LOADED` back to `VALIDATED` (`ebs/03:1861-1865`), which misleads anyone reading staging.
- **Fix:**
  - Align the README: a partial import sets `ERROR`; after an interruption, run `VALIDATE` (N) and then `IMPORT` (N).
  - Optionally, have `VALIDATE` leave a `LOADED` header unchanged when it processed no rows.

### L-2 [Low] The deploy scripts don't stop on failure
- **Where:** `sql/26:13-15` has no `WHENEVER SQLERROR EXIT`, and `sql/02` has no post-compile `USER_ERRORS` assertion (contrary to the C-18 claim).
- **Mechanism:**
  - If the inline-limit cleanup block (`sql/26:188-256`) fails, for example because a link is unreachable, its work is rolled back and the script carries on.
  - The B-1 compile failure ends only in a raised -20999, which a scripted pipeline can miss.
- **Fix:** add `whenever sqlerror exit sql.sqlcode rollback` to both scripts, and copy the assertion pattern from `sql/26:2499-2550` to the end of `sql/02`.

### L-3 [Low] The recon UUID guard passes when the staging HEADER is missing or has a NULL reference
- **Where:** `sql/26:2359-2368` counts a mismatch only when `record_ref_code is not null`.
- **Mechanism:** a batch-ID collision with another APEX environment, or a hand-loaded file without a HEADER row, would be reconciled against the wrong staging rows.
- **Fix:** whenever `l_stg_found > 0`, require exactly one HEADER row with `record_ref_code = :batch_uuid`.

### L-4 [Low] Site-use groups with only `primary_flag = 'N'` rows are silently auto-promoted
- **Mechanism:**
  - If an account's batch has only `'N'` rows for a site-use code, and the target OU has no active primary for it, TCA promotes the first row to `'Y'` (brief §4, `HZ_CUST_ACCOUNT_SITE_V2PUB:1408`).
  - `ebs/03` doesn't detect this.
  - Recon (`sql/26:2212-2214`) flags only "expected `Y`, found `N`", so the divergence from the Excel intent is invisible.
- **Fix:** have recon also flag "expected `N`, found `Y`" as `VALUE_MISMATCH` (informational), or have `VALIDATE` warn when a code group has no `'Y'` row and the target has no live primary.

### L-5 [Low] The warehouse lookup is restricted to the target OU's inventory orgs
- **Where:** `ebs/03:792-798` requires `ood.operating_unit = <target OU>`.
- **Mechanism:** a valid ship-from warehouse owned by another OU, common in shared distribution, is rejected. The row fails closed.
- **Fix:** validate the organization's existence through `mtl_parameters` only, or confirm that the OU restriction is the intended business rule.

### L-6 [Low] New projects default to the Production instance (PTRXI)
- **Where:** Page 1 item `P1_NEW_DB_LINK` defaults to `ADG`.
- **Mechanism:** D-03 makes TTRXI the primary instance for repeated testing and reserves PTRXI strictly for real Production rollouts. A Production default makes CUTOVER-eligible projects the path of least resistance.
- **Fix:** default the item to `TMS`, or force an explicit choice (`displayNullValue: true` plus a required-value validation).

---

## 5. Top 5 Live TTRXI Dress-Rehearsal Tests (Wave 2E)

1. **Deploy and compile gate**
   - Apply B-1, then deploy `sql/02` and `sql/26` on APEXQ_AWS. Confirm every package is VALID and the `RECON_DIAGNOSTIC` / `UNCONFIRMED_MATCH` constraint swap ran. Confirm Page 60 renders.
   - Generate a DRY_RUN for a TTRXI project. Run `sha256sum` on the app tier and match it to `file_sha256`.
   - Check that the file is LF-only with exactly 120 fields on every line, and that a non-BMP character in a test name is stripped.
   - Load it with `XXCR_EBS_CUST_LOAD_LDR`: expect 0 bad and 0 discarded rows.
2. **One-of-everything round trip (proves B-2, H-1 and H-2)**
   - Build a small TTRXI batch with one row on every path:
     - a customer whose account and party IDs differ;
     - a REUSE_PARTY_SITE with a duplicate survivor;
     - a NEW_ADDRESS that matches an existing address, and one that creates a new one;
     - a primary BILL_TO, plus a SHIP_TO with a bill-to location;
     - a China-OU site use with ATTRIBUTE19;
     - a PROF_AMT;
     - CONTACT rows for NEW_PERSON and REUSE_PERSON with `BILL_TO;STMTS`;
     - an ACCT_RELATE;
     - an AR receipt method that is primary in the source;
     - an IBY bank account.
   - Run `VALIDATE`, then `IMPORT`, then Reconcile. Expect 100% `VERIFIED_IN_EBS`.
3. **Failure and retry choreography**
   - Give one BILL_TO an invalid Receivables GL account, then run `IMPORT`.
   - Expect retcode 1, HEADER `ERROR`, and the dependent PROF_AMT and payment rows in `ERROR`.
   - Fix the GL setup in EBS, run `VALIDATE` (Y), then `IMPORT` (N).
   - Replay `IMPORT` (Y), then replay the whole file. Expect only `SKIPPED_EXISTS`: no duplicate person, contact point or role, and no duplicate IBY priority.
   - Finally, generate a `DELTA_RETRY` from Page 60 and reconcile the child batch.
4. **Instance and environment guards**
   - Load a TTRXI file on DTRXI4: it must be rejected.
   - Run a PTRXI DRY_RUN with Run Mode = `IMPORT`: it must be rejected.
   - Re-run `VALIDATE` on a fully loaded batch and record the HEADER status (L-1).
   - Submit the loader and the importer together: the FND incompatibilities should hold them.
   - Switch a project from TTRXI to PTRXI with an extract that fails on purpose: CUTOVER must stay blocked (M-2).
   - Confirm PTRXI recon reads BOLINF staging over `@ADG`. APPSREAD holds `APPS_READ_ROLE` and `TMS_ADG_ROLE`, so ebs/01's optional grants must run on PTRXI.
5. **Concurrency and caches**
   - Start extracts for two projects on different instances, then click Page 1 "Refresh EBS cache" during the first.
   - Measure the blocking (M-1) and note which instance's LOVs remain afterwards.
   - Generate an export while an Excel upload is committing, and check `FOR UPDATE NOWAIT` and the `AS OF SCN` snapshot.
   - Generate an export within seconds of any DDL on a staging table, to rule out ORA-01466.

---

## Appendix — Independently Verified OK (evidence, not claims)

- **sql/02 dynamic SQL:**
  - For all 30 dynamic statements, the placeholder count and order equal the `USING` list.
  - No `l_`, `p_` or `g_` identifiers remain inside SQL text.
  - There are no static `@adg` or `@tms` references outside comments in `sql/02` or `sql/26`.
- **Live Phase 1 parity:**
  - The live `XXCR_ROLLOUT_PKG` body is 12,801 lines, identical to the upstream body; the overlay adds 204 lines.
  - The only dependent package, `XXCR_AI_PKG`, calls only routines whose signatures did not change.
  - All 237 staging and project columns that `sql/26` references exist in `GL_ACCOUNTS`.
- **DTRXI4 dictionary and setup:**
  - All 56 `ebs/03` columns, 131 named API parameters and 174 API record fields are present.
  - Value sets `Yes_No` (20117, table-validated), `240 Characters`, `15 Number` and `30 Characters` exist; XBOL's application ID is 20003.
  - `HZ_CREATED_BY_MODULES` uses view application 222 and security group 0, which matches `ebs/00`.
  - `FND_LOOKUP_VALUES_PKG.INSERT_ROW` has no mandatory argument that `ebs/00` leaves out.
- **EBS API behaviour (from DTRXI4 source):**
  - `FND_PROGRAM.INCOMPATIBILITY` inserts one row for a self-pair and two for a mutual pair, so `ensure_incompatibility` expecting 1 and 2 is correct.
  - `FND_FLEX_DSC_API.MODIFY_SEGMENT` validates `p_default_type` as a code, so `'C'` is the right value.
  - `IBY_FNDCPT_SETUP_PUB` shifts priorities within one instrument type, so ebs/03's per-type "above current max" check really is append-only.
  - HZ enforces one primary account role per (account, site), counting inactive roles, which matches `ebs/03:1254-1266`.
  - The created-by-module check goes through `HZ_CREATED_BY_MODULES`.
- **Instance names:** `GLOBAL_NAME` is PTRXI on `ADG`, TTRXI on `TMS` and DTRXI4 on `TMS_DTRXI4`, matching the `HEADER.action_mode` mapping in both packages.
- **APEX pages:**
  - Page 10 grids have no edit or DML process, so the `displayOnly` + `queryOnly` change cannot null out columns.
  - `P60_RECON_FILTER` covers all 8 line statuses.
  - The `P60_EXPORT_MODE` LOV and `can_admin_project` agree, since both use `effective_role`.
  - The download is a PREPARE submit, then a redirect, then a fail-closed before-header download with an audit row.

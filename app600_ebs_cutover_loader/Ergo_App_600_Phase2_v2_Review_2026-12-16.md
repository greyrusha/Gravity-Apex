# Ergo — App 600 Phase 2 `v2` Independent Read-Only Review

**Review date:** 2026-12-16  
**Reviewer:** Ergo 1.0  
**Revision:** corrected after independent adjudication of `Challenge_to_Ergo_v2_Review_2026-12-16.md`; refuted/overstated findings removed or narrowed rather than defended.  
**Scope:** release candidate `v2`; owner-locked decisions `D-01`–`D-04` are fixed requirements. No code files were modified. No DDL/DML, package compilation, concurrent jobs, SQL*Loader runs, or `apex import` were run. I did not read other models' `v2` review files.

## 1. Audit Metadata & SHA-256 Verification

All 13 technical deliverables match the §2 baseline exactly. SHA-256 was computed locally before reading. I read each file in full; line counts below are the actual audited files.

| # | File | Lines | Read in full | SHA-256 vs §2 |
|---:|---|---:|:---:|:---:|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | 126 | Yes | Match |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 255 | Yes | Match |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | Yes | Match |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 1,920 | Yes | Match |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | 309 | Yes | Match |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | 78 | Yes | Match |
| 7 | `sql/02_xxcr_packages.sql` | 13,319 | Yes | Match |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | 2,563 | Yes | Match |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | 104 | Yes | Match |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | 1,752 | Yes | Match |
| 11 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,705 | Yes | Match |
| 12 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,396 | Yes | Match |
| 13 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | Yes | Match |

### Live read-only endpoints queried

- `APEXQ_AWS` as `GL_ACCOUNTS` on `QTRXAPX`, `SELECT` only: project/staging counts, DB-link inventory (`ADG`, `TMS`, `TMS_DTRXI4` present), `DBMS_FLASHBACK` privilege/access checks, and child-table column metadata.
- `@ADG` as `APPSREAD`, `SELECT` only: sample `HZ_CUST_ACCOUNTS` account/party IDs. Live staging has **4,455** customer rows; **4,439** match correctly with `src_cust_account_id → hca.cust_account_id` and `src_party_id → hca.party_id`; **0** match the loader's swapped pairing.
- `@TMS_DTRXI4` as `APPS`, dictionary reads only (`ALL_OBJECTS`, `ALL_SOURCE`, `ALL_ARGUMENTS`, `ALL_TAB_COLUMNS`, `NLS_DATABASE_PARAMETERS`, `NLS_SESSION_PARAMETERS`): confirmed API overloads, record fields, lookup/context metadata, FND signatures, and NLS settings. `BOLINF.XXCR_EBS_CUST_LOAD_STG` does not yet exist on `DTRXI4`, so no loader run was possible.

### Verification boundaries

- `DBMS_FLASHBACK.get_system_change_number` was called directly as `GL_ACCOUNTS` and failed with `ORA-00904`; `ALL_ARGUMENTS` shows no `DBMS_FLASHBACK` package and `ALL_TAB_PRIVS` shows no `EXECUTE` grant. This is a live reproduction of B-02, not an assumption.
- `DTRXI4` reports `NLS_LANGUAGE=AMERICAN`, `NLS_TERRITORY=AMERICA`, `NLS_NUMERIC_CHARACTERS='.,'` at both database and session level. I did not prove that a concurrent-manager SQL*Loader session can use a different numeric locale; the NLS finding is therefore defensive hardening, not a demonstrated production blocker.
- `@TMS` (`TTRXI`) exists, but I did not query TTRXI application data. No EBS `VALIDATE`/`IMPORT`, `sqlldr`, APEX runtime, or package compilation was run.

## 2. Overall `v2` Verdict

**HOLD — BLOCKERS REMAIN**

- **B-01:** every generated `CUSTOMER` row stores source IDs in the opposite order from the EBS loader (`sql/26:1372-1373` vs `ebs/03:489-490`). This alone makes every customer fail and blocks all dependent passes.
- **B-02:** `GL_ACCOUNTS` cannot call `DBMS_FLASHBACK.get_system_change_number` on `APEXQ_AWS` (`sql/26:919`, `:946`, `:1141`). Readiness, summary, and export all fail before a batch can be generated.
- Reconciliation remains unsafe: exact-ID checks can verify unrelated objects, superseded batches can be resurrected, partial staging can be treated as authoritative, and delta retries can omit unresolved work.
- Page 60's download redirect relies on ambient project state, and Page 1 has no safe instance-switch/provenance guard for existing staging.
- Most Round 1 mechanics are genuinely improved, especially header lifecycle, primary preflight, dynamic-link allowlisting, `batch_uuid`, and `NEW_ACCT` fail-closed scope. They do not overcome the blockers above.

## 3. Round 1 Closure Audit

### Partially closed / still broken Round 1 items

- **C-09 — PARTIALLY CLOSED.** Dynamic link, `GLOBAL_NAME`, and `batch_uuid` checks are present, but reconciliation resets all local lines to `PENDING` and only refreshes rows found in staging (`sql/26:2427-2447`), treats any detail row as staging-backed (`sql/26:2357-2389`), and can verify by ID alone (`sql/26:2140-2197`). It can therefore produce misleading `PENDING`/`VERIFIED_IN_EBS` evidence.
- **C-10 — PARTIALLY CLOSED.** `NEW_ACCT` removal and `NEW_PERSON` idempotency are improved, but `DELTA_RETRY` still excludes `PENDING`/`UNCONFIRMED_MATCH` and does not prove full parent/child closure (`sql/26:1197-1278`). A retry can omit unresolved work.
- **C-11 — PARTIALLY CLOSED / NOT RUNNABLE AS DEPLOYED.** `AS OF SCN` and `FOR UPDATE NOWAIT` are present, but the SCN accessor is not callable by `GL_ACCOUNTS` (`sql/26:919/946/1141`, B-02). In addition, project target/scope/link changes are not represented in the staging timestamps used for freshness (`sql/26:820-854`), so validation/duplicate scans from before a scope change can remain nominally current. The user-edit portion of the original freshness concern was narrowed: the actual upload/resolution paths explicitly set `updated_at`, so the BIU-trigger claim was withdrawn.
- **C-14 — PARTIALLY CLOSED.** `BILL_TO`/primary ordering and the batch-wide primary preflight are coherent; the earlier claim that preflight should be filtered was withdrawn (see `CH-ERGO-06`). A residual gap is that `profile_id` can reuse an inactive target profile (`ebs/03:255-267`).
- **C-15 — PARTIALLY CLOSED.** `NEW_ADDRESS`, `REUSE_PERSON`, and selected byte-length checks are improved, but the existing-row `ACCT_RELATE` comparison ignores relationship type/reciprocal flag (`ebs/03:1439-1457`), and `profile_id` has no `status='A'` predicate (`ebs/03:258-262`).

All other Round 1 items are verified closed or N/A per `D-01`–`D-04` in the reviewed scope. In particular, C-01, C-02's `STANDARD_HASH` replacement, C-03–C-08, C-12, C-13's party-site/location-ID swap, C-16–C-18, U-OPUS-1/3, U-KIMI-1..6, and U-ERGO-1/2 have no residual blocker. U-OPUS-2's ambiguity guard is present (`ebs/03:742-789`); its live data behavior remains a dress-rehearsal item.

## 4. New `v2` Findings (Ranked by Severity)

### Blocker

**B-01 — CUSTOMER source IDs are reversed between `.dat` and loader**
- **Exact refs:** producer `sql/26_xxcr_phase2_cutover_recon.sql:1372-1373` and lineage `:1406`; consumer `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:481-494`.
- **Failure mechanism:** export writes `src_ebs_id_1 = src_cust_account_id`, `src_ebs_id_2 = src_party_id`; `customer_row` requires `hca.cust_account_id = src_ebs_id_2` and `hca.party_id = src_ebs_id_1`. In live data those are different entities (sample account `4129`, party `7259`), so the `SELECT` raises `NO_DATA_FOUND` at `ebs/03:499-501`. Every `CUSTOMER` row becomes `ERROR`; `SITE`, `SITE_USE`, and descendants then fail `parent_row` at `ebs/03:77-95`. Live check found 4,439 correct pairings and 0 swapped pairings.
- **Minimal lean fix:** align one side. Smallest safe change is in `ebs/03:489-490`: `cust_account_id = src_ebs_id_1` and `party_id = src_ebs_id_2`; keep the export and lineage contract unchanged. Add a one-row wire-contract assertion for known account/party IDs.

**B-02 — `DBMS_FLASHBACK` is not callable by the application schema**
- **Exact refs:** `sql/26_xxcr_phase2_cutover_recon.sql:919`, `:946`, `:1141`; package spec exposes all three paths at `:267-299`.
- **Failure mechanism:** live `GL_ACCOUNTS` call produced `ORA-00904` for `DBMS_FLASHBACK.GET_SYSTEM_CHANGE_NUMBER`; `ALL_ARGUMENTS` has no `DBMS_FLASHBACK` package and `ALL_TAB_PRIVS` has no `EXECUTE` grant. Definer-rights packages cannot use a role-only grant. Page 60 readiness and export fail unconditionally before any data is written.
- **Minimal lean fix:** grant direct `EXECUTE ON SYS.DBMS_FLASHBACK TO GL_ACCOUNTS` and verify the call in a deployment preflight, or replace with a narrow authorized SCN accessor. Check undo/flashback retention and catch `ORA-01466`/`ORA-08180` with a controlled error rather than a raw failure.

### High

**N-01 — Shared OU/LOV caches are not keyed by EBS link**
- **Exact refs:** `sql/02:673-703` and `:705-936` delete/reload entire caches; `sql/02:4980-4983` admits the limitation; `sync_project_metadata` joins by `org_id` only at `:1375-1378`; Page 1 create LOVs at `p00001:715-718`, `:761-765`; Page 1 refresh process at `:1402-1403`.
- **Failure mechanism:** one project's refresh replaces the caches for every project. Overlapping org IDs across TTRXI/DTRXI4/PTRXI can attach the wrong ledger/COA/currency and LOV values, and create-project can pair a selected link with an OU from a different instance. The Page 1 “Update Business Unit List” action can trigger the same cross-instance corruption even without an extract.
- **Minimal lean fix:** add `db_link_name` to both cache tables/PKs, delete/insert only the selected link's rows, and include the active project's link in every LOV/read. At minimum, prevent refresh when any staging project uses another link and block mixed-link operation until rekeyed.

**N-02 — Page 1 can change EBS link/scope while old staging remains, and export trusts the new link**
- **Exact refs:** `p00001:1548-1560`; `sql/02:565-577`; `run_extract_job` refresh at `sql/02:4974-4983`; export stamps current link at `sql/26:1135-1145`, `:1300-1328`; later job gates at `sql/02:5061-5136`.
- **Failure mechanism:** after extracting from instance A, a user can select B and export old A-derived staging as a batch stamped for B. The header is internally consistent, but provenance is wrong; reconciliation then checks B. Also, scope/link DML occurs before `start_extract_job` completes its final checks. A later failure can leave changed settings even though no extract started; a failed extract can leave staging partially rebuilt or destroyed (`sql/02:2214-2231`).
- **Minimal lean fix:** persist `last_extract_db_link_name` on successful extract/catch-up and require it to equal the current link for export/reconcile. Make the link immutable while staging exists, or force an explicit “switch and clear/re-extract” flow. Move all final checks and scope/link mutations into one transactional API so a failed job submission cannot leave changed settings.

**N-03 — `ACCT_RELATE` stores an account ID where reconciliation expects a relationship ID**
- **Exact refs:** `ebs/03:1425`, `:1434`, `:1474-1480`; reconciliation `sql/26:2164-2168`.
- **Failure mechanism:** `p_result.primary_id` is set to `cust_account_id` for both new and existing relationships, and `create_cust_acct_relate` overload 1 does not return `x_cust_acct_relate_id`. Reconciliation treats `ebs_primary_id` as `hz_cust_acct_relate_all.cust_acct_relate_id`, so rows are reported `MISSING_IN_EBS` (or rejected by the account-number guard). The installed `DTRXI4` package has an overload 2 with `X_CUST_ACCT_RELATE_ID OUT NUMBER`.
- **Minimal lean fix:** call overload 2 and store `x_cust_acct_relate_id`; on the existing-row path, select `cust_acct_relate_id` into `p_result.primary_id`. Also compare `relationship_type` and `customer_reciprocal_flag` before `SKIPPED_EXISTS`.

**N-04 — Reconciliation exact-ID verification can falsely verify unrelated objects**
- **Exact refs:** `sql/26:2140-2197`, `:2200-2232`.
- **Failure mechanism:** CUSTOMER checks only active account ID; SITE only ID/org; SITE_USE only ID/org; PROF_AMT only ID; CONTACT only active role at any site; AR receipt method lacks customer/site-use and date predicates; IBY lacks payer/instrument/org predicates. A stale or wrongly assigned `ebs_primary_id` can therefore be marked `VERIFIED_IN_EBS` even when it belongs to a different account/site/currency/payer.
- **Minimal lean fix:** for each lookup type, join the parent objects and verify ID plus account/site/profile/currency/instrument and target OU/active dates. Keep the existing account-number guard for ACCT_RELATE and apply equivalent key checks to the other types.

**N-05 — Delta retry silently omits unresolved lines and does not prove closure**
- **Exact refs:** retryable statuses at `sql/26:1197-1206`; ancestor closure `:1233-1278`; export predicates `:1343-1350`, `:1503-1515`.
- **Failure mechanism:** `PENDING` and `UNCONFIRMED_MATCH` parent lines are excluded, so a child can omit unresolved work while looking valid. Ancestors added to the delta sets can still be filtered out by current `include_yn`/parent conditions, producing a child that fails `parent_row` in EBS. A referenced BILL_TO can also be added without its `PROF_AMT`/`PAYMENT_INSTR` children.
- **Minimal lean fix:** define retryable as `recon_status <> 'VERIFIED_IN_EBS'` or fail if any unresolved status remains. After building the delta sets, validate full parent/child closure against the exact export predicates before writing the batch, and include required children for every added ancestor.

**N-06 — Reconciliation can resurrect a `SUPERSEDED` batch**
- **Exact refs:** supersede at `sql/26:1291-1297`; `reconcile_batch` at `:2336-2340`, `:2471-2480`; parent checks at `:1176-1194`.
- **Failure mechanism:** reconcile unconditionally writes a non-`SUPERSEDED` status. An obsolete batch can become `RECONCILED_OK`/`RECON_DIAGNOSTIC`, then pass the “current parent” tests and be used for a PTRXI retry, with the operator card no longer warning that it is obsolete.
- **Minimal lean fix:** reject reconciliation when the locked status is `SUPERSEDED`, or preserve `status='SUPERSEDED'` in the final UPDATE predicate while refreshing evidence only. Enforce it in the UPDATE, not just a prior read.

**N-07 — Reconciliation treats any staging detail as a valid staging batch**
- **Exact refs:** header check `sql/26:2357-2368`; staging fetch `:2370-2389`; branch `:2388-2417`.
- **Failure mechanism:** the header check only rejects an existing header with a different non-null UUID. Zero headers passes. One matching detail row sets `l_stg_found>0`, switches to `STG_AND_LIVE_EBS`, and leaves missing sequences `PENDING` without diagnostic matching. A partial/corrupt staging load is therefore treated as authoritative.
- **Minimal lean fix:** require exactly one `HEADER` with matching `batch_uuid`, and compare staging `seq_no` set and row count to the local export lines. Missing or extra sequences must fail reconciliation or be explicitly marked with a dedicated status.

**N-08 — Reconciliation leaves stale evidence after partial/absent staging**
- **Exact refs:** `sql/26:2427-2430`, `:2432-2447`.
- **Failure mechanism:** every line is reset to `PENDING`, but only rows present in the current staging extract have `ebs_stg_status`, IDs, request ID, and error message refreshed. Absent lines can show `PENDING` with old `LOADED`/created IDs and error text, corrupting the operator's evidence.
- **Minimal lean fix:** clear all evidence columns for all batch lines in the initial UPDATE (or only reset rows being refreshed), then populate from current staging. If preserving prior evidence is desired, add an explicit `stale` marker rather than changing status alone.

**N-09 — Page 60 download redirect drops `P0_PROJECT_ID`**
- **Exact refs:** `p00060:1346-1353` passes only `P60_BATCH_ID`; before-header at `:1200-1224` resolves the active project and rejects a batch belonging to another project; `resolve_active_project` fallback in `sql/14:235-259`.
- **Failure mechanism:** `PREPARE_DOWNLOAD_DAT` redirects to a GET request that relies on persisted global `P0_PROJECT_ID`. If it is absent or stale, APEX may fall back to the user's lowest authorized project and raise `-20608` instead of downloading. This is especially plausible during after-submit redirect before normal session-state persistence.
- **Minimal lean fix:** include `P0_PROJECT_ID` in `p_items`/`p_values`, or resolve the project directly from the batch in the before-header process and verify access to that project. Test with Session State Protection enabled and at least two authorized projects.

**N-10 — `validate_project` has an unconditional remote-link dependency**
- **Exact refs:** `sql/02:8342-8346`; called from upload at `:12080`.
- **Failure mechanism:** even when `tgt_coa_id` and `tgt_bsv` are NULL and no remote check will execute, the procedure asserts the DB link. An unavailable link makes local Excel upload/structural validation fail, preventing users from fixing data offline.
- **Minimal lean fix:** move `normalize_db_link`/`assert_db_link_exists` into the `tgt_bsv`/`tgt_coa_id` remote blocks, or skip when both are null. Keep a controlled warning if remote validation was skipped.

**N-11 — Page 60 action process raises for unrelated requests**
- **Exact refs:** `p00060:1298-1317` (null-project check before request dispatch), condition `:1390-1393`.
- **Failure mechanism:** every submit except `SWITCH_PROJECT` enters the process, including `SELECT_BATCH`. If no authorized active project can be resolved, it raises `-20600` before reaching a request-specific `if`, breaking refresh/selection flows.
- **Minimal lean fix:** restrict the server-side condition to the four action requests, or move the null-project check inside each relevant branch.

### Medium

**N-12 — `profile_id` can reuse an inactive or ambiguous profile**
- **Exact refs:** `ebs/03:255-267`.
- **Failure mechanism:** no `status='A'` predicate and no `too_many_rows` handler. An inactive profile is reused for profile-amount processing/reconciliation; multiple profiles raise raw `TOO_MANY_ROWS` and the whole row becomes an error.
- **Minimal lean fix:** add `hcp.status='A'`; explicitly fail on `too_many_rows` and return null only for `no_data_found`.

**N-13 — `STG_VALIDATED` is defined but never written; filter/count sets disagree**
- **Exact refs:** mapping at `sql/26:2393-2397` (`VALIDATED` falls to `else PENDING`); pending count at `:2450-2452`; Page 60 filter `p00060:542-545`.
- **Failure mechanism:** after a successful EBS `VALIDATE`, lines show `PENDING`, not `STG_VALIDATED`. The batch pending count includes `PENDING`, `STG_LOADED`, `UNCONFIRMED_MATCH`; the `PENDING` filter shows only `PENDING`/`STG_VALIDATED`, so users can see a non-zero pending count but no rows under that filter.
- **Minimal lean fix:** map `VALIDATED → STG_VALIDATED`; define one shared status-set for “pending” and use it in both the count and filter, or relabel the filter.

**N-14 — Reconciliation expected-value checks are incomplete/asymmetric**
- **Exact refs:** `sql/26:2211-2228`; cursor does not select `expected_rel_type` at `:2099-2106`; loader comparisons at `ebs/03:1044-1047`.
- **Failure mechanism:** expected primary `N` versus actual `Y` passes; CONTACT primary is never checked; ACCT_RELATE compares only bill/ship flags, ignoring reciprocal flag and relationship type; PROF_AMT ignores exchange-rate type/min amounts; IBY priority is not checked. The `-1` sentinel conflates NULL with real `-1`.
- **Minimal lean fix:** compare all stored expected values symmetrically using `DECODE`/explicit null-safe predicates; select and compare `expected_rel_type` and the third reciprocal flag.

**N-15 — Scope/link changes are not reflected in validation/duplicate freshness**
- **Exact refs:** `sql/26:820-854`; project scope/link updates at `sql/02:575`, `:1393`, `:1420`.
- **Failure mechanism:** `read_readiness` derives freshness only from staging `updated_at`. Project target/scope/link changes do not change those staging timestamps, so validation and duplicate scans performed before a scope/link change can still be reported as current. The earlier claim that ordinary customer/site/contact edits advance only `user_updated_at` was withdrawn: `process_excel_upload` and `resolve_duplicate` explicitly set `updated_at` (for example `sql/02:11249`, `:11384`, `:11615`, `:11745`, `:7831`, `:7958`).
- **Minimal lean fix:** persist a dedicated scope/link revision or hash and require both `last_validate_at` and `last_dup_scan_at` to be at/after that revision. Do not rely solely on generic `xxcr_projects.updated_at`, because validation/duplicate routines also update it.

**N-16 — Reconciliation remote environment check is incomplete**
- **Exact refs:** `sql/26:2347-2355`.
- **Failure mechanism:** `global_name` is compared to `target_ebs_env`, but not to `ebs_instance_code(l_link)`. A stale/manually altered batch can query another link as long as that link's global name matches the recorded environment.
- **Minimal lean fix:** enforce `ebs_instance_code(l_link) = l_target_ebs_env` before querying, in addition to the remote `global_name` check.

**N-17 — Constraint upgrades are not safely idempotent**
- **Exact refs:** `sql/26:157-183` and `:2499-2561`.
- **Failure mechanism:** a pre-existing temp constraint is reused without checking its full condition; correctness is inferred from a substring; old constraints are dropped before the final rename. A failure between drop and rename leaves the intended check missing, and a stale temp constraint can replace a valid one.
- **Minimal lean fix:** use a unique temp name, recreate it with the complete condition, validate it, drop the old constraint, and rename last. On reruns, inspect both names and `search_condition_vc`.

**N-18 — Inline-limit cleanup has broad scope and implicit transaction boundary**
- **Exact refs:** `sql/26:187-256`, followed by DDL at `:258-261`.
- **Failure mechanism:** the cursor loops by `project_link`, but the UPDATE touches every project on that link (`:220-222`). The DML is committed implicitly by the following `COMMENT ON` even if later package validation fails; the block has no explicit commit/rollback.
- **Minimal lean fix:** filter by the actual `project_id` (or an explicit intended project list), and add an explicit commit/rollback after a controlled validation point.

### Low

**N-19 — `P60_RECON_FILTER` unknown values silently return no rows**
- **Exact refs:** `p00060:542-546`; static LOV `:1018-1022`.
- **Failure mechanism:** any stale/tampered value outside `ALL/ISSUES/VERIFIED/PENDING` makes every predicate false and returns an empty grid with no error.
- **Minimal lean fix:** default unknown values to `ALL` via a `case`/membership check, or add a server-side item validation.

**N-20 — Page 10 locked columns are correctly `queryOnly`, but lose display affordances**
- **Exact refs:** `p00010:1095-1107` removed `lov-cust-action`; `:1361-1375`, `:1444-1458`, `:3334-3348`, `:3509-3523` set `displayOnly` + `queryOnly: true`.
- **Failure mechanism:** the DML exclusion is correct and should not null values when another column in the row is edited. The regressions are cosmetic: raw `ACTION_CODE` values and unformatted credit numbers. No editable IG/DML block is present in the overlay itself, so the actual runtime risk is limited to the deployed parent metadata.
- **Minimal lean fix:** retain `queryOnly: true`; restore a read-only display mapping for `ACTION_CODE` and number formatting for the credit columns. Verify deployed metadata has `p_is_query_only=true` for all five columns.

**N-21 — `create_project` does not validate selected OUs against the selected link**
- **Exact refs:** `sql/02:1522-1602`; `assert_db_link_exists` only checks the link object at `:551-563`.
- **Failure mechanism:** a new project can be created with `db_link_name='TMS_DTRXI4'` while source/target metadata comes from whichever instance currently owns the global cache, or remains stale. The first extract may then use an invalid OU or wrong COA.
- **Minimal lean fix:** validate source/target `org_id` against the selected link (or a link-keyed cache) before inserting, and refresh/use the matching cache in `create_project`.

**N-22 — SQL*Loader numeric parsing should be made locale-independent (downgraded from Blocker)**
- **Exact refs:** `sql/26:402` (`TM9` with `NLS_NUMERIC_CHARACTERS='.,'`), `sql/26:637-694`; `ebs/02_xxcr_ebs_cust_load.ctl:15-17`, `:101-116`, `:137`.
- **Corrected failure mechanism:** the original claim of silent `1234.56 → 123456` parsing and delimiter-driven column shifting was wrong. Tab-delimited tokenization occurs on `X'09'`; a numeric conversion failure can reject rows/abort the load, not move numeric text into adjacent tab-delimited columns. `DTRXI4` currently uses `NLS_NUMERIC_CHARACTERS='.,'`, so the failure is not demonstrated for the target session. The remaining risk is an environment/concurrent-manager session with a different numeric locale, which would fail deterministically rather than silently corrupt values.
- **Minimal lean fix:** set `NLS_NUMERIC_CHARACTERS='.,'` in the loader launcher/session or use explicit `TO_NUMBER` format masks for `DECIMAL EXTERNAL` fields. Add a non-US-locale loader test to prove behavior; keep this as defensive hardening unless such a session is actually possible in the deployment.

**N-23 — Page 60 export mode can be stale; UI readiness display can differ from server gate**
- **Exact refs:** `p00060:915-931`, `:1189-1239`, `:1317-1329`; server gates at `sql/26:1124-1133`, `:1281-1288`.
- **Failure mechanism:** `P60_EXPORT_MODE` is not reset on project switch, so the submitted mode can differ from what the user sees. Separately, the LOV does not evaluate readiness, so CUTOVER can be offered and then rejected with `-20603` and the blocker text. The original claim that the LOV should call `can_admin_project` directly was withdrawn: that function returns a PL/SQL `BOOLEAN` and cannot simply be compared with `= 'Y'` in SQL; inside the authenticated application, `effective_role(...)='ROLLOUT_ADMIN'` is the appropriate SQL-safe role check. The server remains authoritative.
- **Minimal lean fix:** reset `P60_EXPORT_MODE := 'DRY_RUN'` on project switch and revalidate the submitted mode server-side. If the LOV should hide/disable CUTOVER for readiness, expose a SQL-safe `VARCHAR2` readiness helper rather than calling a Boolean function from SQL.

## 5. Challenge Adjudication (`Challenge_to_Ergo_v2_Review_2026-12-16.md`)

| Challenge | Independent adjudication | Action taken in this revision |
|---|---|---|
| `CH-ERGO-01` / old `N-04` | **Accepted.** `sql/26:835-842` selects `max(pa/ar/pm.updated_at), null, null`; it never references child `val_status`. `INCLUDE_YN` exists on all three tables at `sql/06:127/178/227`. The claimed `ORA-00904` was a false read. | Removed the old `N-04` finding completely. |
| `CH-ERGO-02` / old `N-14` | **Accepted.** Readiness has `su.include_yn='Y'` at `sql/26:746-747`, `:761-762`, `:794-795`, matching export. | Removed the old `N-14` finding completely. |
| `CH-ERGO-03` / old `B-02` | **Accepted.** `D-01` explicitly excludes account-level `PAYMENT_INSTR` rows. Readiness and export use the same inner join, so there is no readiness/export mismatch and no missing target-OU record to create. A Phase 1 workbook filter is optional UX cleanup, not a Phase 2 blocker. | Removed the old `B-02` blocker. Renumbered the remaining blocker. |
| `CH-ERGO-04` / old `B-04` | **Partly accepted.** Silent 100× parsing and tab-delimited column shifting are not supported. `DTRXI4` is US numeric. However, deterministic loader NLS handling remains reasonable defensive hardening; the load-failure behavior must be tested rather than asserted as “0 rows committed.” | Downgraded to Low `N-22` with corrected mechanism. |
| `CH-ERGO-05` / old `N-03` / `C-11` | **Mostly accepted.** User edit/resolution paths explicitly set `updated_at`, so the trigger-based claim was wrong. The surviving issue is that project target/scope/link changes are not part of staging freshness. | Narrowed `N-15` and C-11; removed the BIU-trigger claim. Suggested a dedicated scope/link revision rather than blindly using generic project `updated_at`. |
| `CH-ERGO-06` / old `N-16` | **Accepted.** Excluded rows are not exported; normal import aborts on any ERROR before preflight; filtering preflight to only retry rows would miss conflicts with validated siblings. | Removed the old `N-16` finding. C-14 now retains only the inactive-profile issue. |
| `CH-ERGO-07` / old `N-20` | **Partly accepted.** `can_admin_project` is PL/SQL Boolean and is not a drop-in SQL LOV comparison. Inside the authenticated application, `effective_role(...)='ROLLOUT_ADMIN'` is the SQL-safe role test. The separate stale-mode and readiness-display issues remain. | Narrowed `N-23`; removed the proposed direct Boolean LOV call. |
| `CH-ERGO-08` / old `N-24`, `N-29` | **Accepted.** The proposed single-comma-as-decimal rule would corrupt valid US-formatted `1,000`/`250,000`; real `.xlsx` numeric cells are normally canonical numeric values. The “refresh cache” control is on Page 1, and the issue is already covered by `N-01`. | Removed old `N-24` and `N-29`, including the proposed parser change. |

## 6. Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`)

1. **End-to-end wire/consumer identity test with a known CUSTOMER and all child types.**  
   Export one small project with one customer/site/site use/profile amount/contact/relationship/payment row; inspect the `.dat` positions for CUSTOMER `src_ebs_id_1/2`, then run `VALIDATE` on TTRXI. Assert every row reaches `VALIDATED`; specifically prove B-01 fixed. Include a non-ASCII BMP character and confirm supplementary characters are stripped and loader row counts remain exact. Confirm account-level payment rows remain intentionally excluded under `D-01` rather than appearing as a surprise scope item.

2. **Retry and reconciliation state-machine test.**  
   Force one API failure during IMPORT, verify header `ERROR` and successful rows `LOADED`/`SKIPPED_EXISTS`; run retry validation/import and confirm only intended rows reprocess. Then reconcile with (a) complete staging, (b) partial staging, (c) no staging, and (d) a `SUPERSEDED` batch. Assert statuses/counts/evidence are correct, no stale IDs remain, superseded batches do not resurrect, and all `ACCT_RELATE` rows verify against the actual relationship ID.

3. **Snapshot/readiness/privilege test on `APEXQ_AWS`.**  
   After granting/provisioning `DBMS_FLASHBACK` (or the accessor), call `get_readiness_counts`, `readiness_summary_text`, and `generate_export_batch`. Then change project target/scope/link and assert validation/duplicate freshness becomes stale. Also test with `DBMS_FLASHBACK` unavailable to confirm a controlled error, not a Page 60 crash.

4. **Multi-instance cache/link-provenance test.**  
   Create two projects on TTRXI and DTRXI4 with overlapping org IDs, refresh caches from each, and verify each project's OU/ledger/COA/LOVs and extract results remain correct. Extract project A, change its link to B, and confirm export/catch-up/reconcile is blocked until an explicit clear/re-extract. Verify a failed extract does not leave scope/link mutated.

5. **APEX 26.2 runtime/authorization/download plus loader-locale test.**  
   As `ROLLOUT_ADMIN`, `DATA_STEWARD`, `FINANCE_APPROVER`, and `VIEWER`, test Page 60 export-mode visibility, download, reconcile, and delta retry; verify `@can-edit-or-approve` enforcement and audit rows. Test `PREPARE_DOWNLOAD_DAT → redirect_url → DOWNLOAD_BATCH_DAT` with Session State Protection and two authorized projects, confirm the correct file/checksum downloads, and verify `P60_RECON_FILTER` sets match batch counts. On Page 10, edit a non-credit column and confirm the five `queryOnly` columns are not nulled or submitted. Separately run SQL*Loader in the actual concurrent-manager NLS environment and one non-US locale, asserting no silent numeric corruption and recording exactly how many rows commit before any rejection.

**Bottom line:** do not deploy `v2` to TTRXI as-is. B-01 and B-02 must be fixed and re-verified first; the reconciliation and instance-provenance High items should be addressed or explicitly accepted before any production-targeted `CUTOVER`. The withdrawn findings (`N-04`, `N-14`, old `B-02`, `N-16`, `N-24`, `N-29`) should not be carried into the `v2.1` defect list.

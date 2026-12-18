# App 600 Phase 2 EBS Cutover Loader — Independent Source Review

**Review date:** 16 December 2026  
**Decision:** **NO-GO — do not deploy this release candidate or enable EBS IMPORT.**  
**Review type:** Direct source and control-flow review.

## Evidence boundary

This report contains only findings derived from inspection of the implementation files and the Phase 1 source fields they consume. It does not use live-environment observations or conclusions from any other review as evidence.

No deployment, compilation, concurrent request, SQL*Loader run, business API call, DML, or DDL was performed. Items that depend on an installed Oracle version, EBS patch level, configuration, or client behavior are listed separately as target-validation gates rather than asserted as observed failures.

References below use:

- **A** = `sql/26_xxcr_phase2_cutover_recon.sql`
- **D** = `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql`
- **C** = `ebs/02_xxcr_ebs_cust_load.ctl`
- **E** = `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`
- **F** = `ebs/04_xbol_fnd_conc_prog_reg.sql`
- **P** = `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx`
- **R** = `ebs/README_EBS_CUTOVER_DEPLOY.md`
- **S** = `../sql/02_xxcr_packages.sql`

---

## Release blockers

### 1. The APEX package body contains two independent SQL compilation hazards

**Severity:** Critical  
**Evidence:** Source-verified.

1. `current_actor` is declared only inside the package body at **A:191-194**, but is invoked directly from SQL DML at **A:962** and **A:2038**. A body-private PL/SQL function is not a SQL-callable packaged function in this form. Evaluate it into a local PL/SQL variable and use that variable in the statements.
2. Stage B static cursors use unqualified remote objects such as `hz_cust_accounts@adg`, `hz_cust_site_uses_all@adg`, `iby_pmt_instr_uses_all@adg`, and `ra_cust_receipt_methods@adg` throughout **A:1735-1996**. This bypasses the intended `apps.<object>@ADG` access path and makes compilation dependent on local synonyms/grants that the dynamic Stage A fallback cannot repair.

**Required correction:** Qualify every remote object explicitly, replace private-function calls in SQL with local variables, compile on the actual APEX database, and fail installation on any invalid object or `USER_ERRORS` entry.

### 2. Export generation relies on an unsupported BLOB-hashing call

**Severity:** Critical  
**Evidence:** Source-verified design defect; runtime confirmation remains a deployment gate.

**A:1556-1569** converts the export to a BLOB and then calls `STANDARD_HASH(l_blob, 'SHA256')`. The export design should use the LOB-capable `DBMS_CRYPTO.HASH` interface rather than assuming `STANDARD_HASH` accepts this BLOB input. Because hashing occurs before the batch is marked complete, failure here prevents normal export generation.

**Required correction:** Hash the final BLOB with `DBMS_CRYPTO.HASH(..., DBMS_CRYPTO.HASH_SH256)`, confirm the direct execute privilege, and compare the result with an OS-level SHA-256 of the exact downloaded bytes.

### 3. EBS IMPORT does not require successful validation or production approval

**Severity:** Critical  
**Evidence:** Source-verified.

The importer checks only that the requested mode is `VALIDATE` or `IMPORT` and that the header target/count match (**E:221-299**). During IMPORT, both `NEW` and `VALIDATED` rows are eligible (**E:233-247, 1403-1405, 1455-1470**).

There is no enforcement that:

- validation ever ran;
- validation completed without errors;
- the payload is unchanged since validation;
- every row is eligible for a complete import;
- the batch is an approved `CUTOVER` rather than a `DRY_RUN`;
- the batch is approved for this EBS instance;
- a changed-data delta received production approval.

Each successful row commits independently at **E:1438-1447**, so an import can commit eligible siblings while leaving other rows in `ERROR`.

**Required correction:** Introduce an EBS-enforced release state bound to environment, project/revision, mode, target OU/BSV, exact row set, and payload digest. Require an error-free validation of that identical protected payload before the first business write. Reject any staging change after validation.

### 4. `DELTA_RETRY` bypasses the intended production approval boundary

**Severity:** Critical  
**Evidence:** Source-verified.

Non-CUTOVER exports require only `can_edit_or_approve` (**A:817-826**). Delta selection accepts `PENDING` rows from any same-project parent (**A:865-914**), including a newly generated parent that has never been reconciled.

Consequently, a non-admin can generate a delta from an untouched admin CUTOVER parent without passing the admin-only CUTOVER gate or reapplying the production readiness gate. EBS then does not independently reject that delta for IMPORT.

**Required correction:** Require rollout-admin release approval for every production delta, restrict eligible parents to approved production batches in the same environment/target, revalidate the exact changed payload, and exclude untouched `PENDING` rows.

### 5. `NEW_ACCT` can silently become an extension of an existing or source account

**Severity:** Critical  
**Evidence:** Source-verified.

For a new account without a target number, the exporter sends the source account number (**A:1015-1018, 1044-1046**). The importer searches by account number first (**E:313-329**) and accepts any match as `SKIPPED_EXISTS` (**E:334-348**). Child passes then use that account through batch-local parent resolution (**E:82-100**).

Consequences:

- A requested new account may never be created.
- Sites, site uses, contacts, and other children can attach to an unintended existing customer.
- If account number and source account ID identify different accounts, account number silently wins.
- The match checks party activity but not active account status or equality with the approved source party/account.
- Duplicate new-account natural keys are not rejected at batch level.

**Required correction:** An unexpected existing account for `NEW_ACCT` must be a conflict unless durable source-to-target lineage proves an exact replay. For `EXTEND_OU`, require all supplied identifiers to resolve to the same active approved account/party. Reject duplicate natural keys before any writes.

### 6. The genuinely new-party path is incompatible with source-owned child objects

**Severity:** Critical  
**Evidence:** Source-verified; the intended business meaning must be decided.

When no account matches, `create_cust_account` is supplied an organization record (**E:365-390**), which represents creation of organization/account data rather than explicitly creating another account under the approved existing party.

At the same time:

- `REUSE_PARTY_SITE` requires the source party site to belong to the resulting party (**E:413-424**).
- `REUSE_PERSON` requires the source relationship to belong to that party (**E:959-973**).
- Existing IBY instruments must already be owned by that party (**E:1291-1317**).

If the API creates a new party, source-owned sites, relationships, and instruments cannot satisfy those checks. If the business intention is another account under the same party, the account-creation call does not express that intention explicitly.

**Required correction:** Decide and implement one model:

- **Same party:** create against the existing party, preserve valid reuse relationships, and handle generated account numbers through returned target IDs.
- **New party:** require compatible new-address/new-person actions and reject source-owned instruments unless a separately authorized process establishes ownership.

Validate parent/child action compatibility before creating the account.

### 7. Reconciliation can report success without proving this batch was imported

**Severity:** Critical  
**Evidence:** Source-verified.

Stage B overwrites every state except `EBS_ERROR` when it finds a loosely matching live entity. `RECONCILED_OK` then depends only on aggregate verification counts (**A:2020-2024**), not on a successful IMPORT request or terminal staging outcome.

Examples:

- CUSTOMER verifies by account number alone (**A:1735-1759**), so an already-existing account can make an untouched batch green.
- SITE_USE matches account/code/location without proving exact parentage or comparing approved values (**A:1793-1824**).
- PROF_AMT checks account/location/currency, not limits or the exact profile (**A:1826-1858**).
- CONTACT groups by account and relationship party, without exact site or responsibilities (**A:1860-1893**).
- ACCT_RELATE checks the account pair but not type and flags (**A:1895-1924**).
- AR receipt-method reconciliation accepts any method at the account/location; the requested method is not stored in `XXCR_EXPORT_LINES` (**A:1965-1996**).

`MIN(...)` expressions also hide multiple matches rather than treating them as ambiguous. Updates preserve a pre-existing staging ID through `NVL` even when the natural-key match found a different row.

**Required correction:** Require a terminal IMPORT outcome, then verify the exact returned target ID, exact parent, OU, active/effective status, and approved field values. Natural-key-only matches must be `UNCONFIRMED_MATCH`, never production verification. Add explicit `VALUE_MISMATCH` and `AMBIGUOUS_MATCH` outcomes.

### 8. Reconciliation is not bound to the EBS instance that received the file

**Severity:** Critical  
**Evidence:** Source-verified.

The batch schema stores project, revision, OU, and BSV but no EBS environment/instance identity (**A:28-63**). Stage A and Stage B always use `@ADG` (**A:1683-1996**). The run card likewise contains no environment binding (**A:728-758**).

Therefore, the code cannot distinguish production from a nonproduction rehearsal target, and same-numbered batches or pre-existing entities in the wrong environment can supply apparent evidence.

**Required correction:** Persist an approved target environment on every batch and include it in the manifest/run card. Reconcile through an allowlisted route for that exact instance or consume a controlled EBS result manifest. Block reconciliation when the environment cannot be proven.

### 9. Credit-limit handling has no single authoritative value path

**Severity:** Critical  
**Evidence:** Source-verified.

Three conflicting mechanisms exist:

1. New-account creation requests automatic profile amounts with `p_create_profile_amt => g_true` (**E:376-382**).
2. Pass 4 accepts any existing amount row for the profile/currency without comparing limits, thresholds, or exchange-rate type (**E:845-852**).
3. Inline limits exported on CUSTOMER and SITE_USE (**A:1032-1034, 1208-1210**) are not applied by `customer_row` or `site_use_row`; only separate PROF_AMT rows supply explicit amounts. `has_profile_fields` at **E:155-163** also excludes currency and limit/threshold fields.

Explicit values can therefore be ignored, replaced by defaults, or classified as successfully reused without value equality.

**Required correction:** Define one authoritative model. If explicit PROF_AMT rows govern, disable automatic amount creation, require exactly one approved row per profile/currency, and compare every value before accepting an existing row. Inline-only intentions must either be implemented or rejected before export.

### 10. Primary-row processing can commit an unintended primary state

**Severity:** Critical  
**Evidence:** Source-verified control-flow risk; automatic API promotion requires target testing.

Export orders BILL_TO first but otherwise uses staging IDs (**A:1133-1147**), not intended-primary-first ordering. The importer checks only the current live primary before each row (**E:703-719**). Validation performs no writes, so multiple staged primaries can all see the same live state and pass.

During IMPORT, a non-primary can be created first, Oracle can derive/promote flags, and a later intended primary can fail the loader's own check. Earlier rows remain committed. AR receipt methods have a similar per-row check at **E:1255-1271**.

**Required correction:** Prevalidate the complete projected primary set per actual account, OU, and use type, including existing live rows and every staged row. Reject conflicting primaries before writes and order intended primaries first while retaining dependency order. Apply equivalent batch logic to receipt methods.

### 11. Delta retry loses durable parent identity and can skip unresolved children

**Severity:** Critical  
**Evidence:** Source-verified.

A delta is generated as a new batch with new sequence numbers from current staging (**A:865-963**), while EBS parent lookup is batch-local (**E:82-100**). The runbook instead describes manual same-batch replacement/re-keying (**R:62-65**). These are incompatible operating models.

If a new account succeeded in the parent batch, its resent ancestor becomes `SKIPPED_EXISTS` in the delta. `is_new_account` then returns false (**E:51-55**), causing unresolved account-level children to be skipped at:

- PROF_AMT: **E:816-820**
- CONTACT: **E:953-957**
- PAYMENT_INSTR: **E:1228-1232**

Additional gaps:

- Only `EBS_ERROR`, `MISSING_IN_EBS`, and `PENDING` are selected; unresolved `STG_LOADED` rows are omitted (**A:887-890**).
- Only customer/site/site-use ancestors are expanded. Related NEW_ACCT customers and independently linked BILL_TO dependencies are not covered (**A:892-937**).
- Only parent project ID is checked; environment/target/revision drift is not rejected (**A:871-878**).
- Current include/action filters can silently drop a requested unresolved row.
- There is no final assertion that every requested line was emitted, so a header-only delta can be produced.
- Outcomes are not rolled back to the original batch.

**Required correction:** Support only two explicit models: unchanged same-batch retry after setup correction and renewed validation; or an approved child batch with original-line links, durable target parent IDs, full dependency closure, same environment/target, fresh approval, and outcome rollup. Disable the current manual re-keying procedure.

---

## High-severity findings

### 12. CUTOVER readiness does not prove current successful validation

**Severity:** High  
**Evidence:** Source-verified.

**A:630-652** checks only the current contents of validation-error and duplicate tables. It does not require validation ever to have completed, a current duplicate scan, an approved revision, or validation later than staging changes. Empty error tables can therefore mean “not checked,” not “approved.”

**Required correction:** Bind readiness to an exact staging content revision and successful validation/approval records. Invalidate release on every relevant edit, remap, duplicate resolution, workbook update, or re-extraction.

### 13. The exported snapshot is not read-consistent across staging tables

**Severity:** High  
**Evidence:** Source-verified.

The project is read at **A:828-831**, readiness is calculated separately at **A:837-850**, and seven independent cursors read staging at **A:985-1525**. There is no project lock, transaction-level read consistency, post-build revision check, or dependency-closure assertion.

Concurrent edits can produce a header from one revision and later rows from another, missing parents, or counts that no longer match readiness.

**Required correction:** Export from a consistent SCN or materialized approved snapshot, serialize release against edits, and verify revision, actual counts, and complete dependency closure before commit.

### 14. Approved duplicate-survivor site IDs are ignored by the exporter

**Severity:** High  
**Evidence:** Source-verified across Phase 1 and Phase 2.

Phase 1 duplicate resolution stores effective survivor IDs in `tgt_reuse_party_site_id` and `tgt_reuse_location_id` (**S:7808-7837**). The Phase 2 SITE export instead emits `src_cust_acct_site_id`, `src_party_site_id`, and `src_location_id` (**A:1086-1092, 1123-1126**). The importer consumes the original party-site ID at **E:413-424**.

An approved survivor selection can therefore be undone at load time.

**Required correction:** Export effective reuse IDs when `address_mode = 'REUSE_PARTY_SITE'`, retain original IDs separately for lineage, validate ownership, and reconcile the effective target site.

### 15. Contact processing is incomplete and not idempotent across batches

**Severity:** High  
**Evidence:** Source-verified.

- Existing REUSE_PERSON roles return at **E:975-986**, before responsibility parsing/creation at **E:1076-1120**. Missing responsibilities are not created and invalid codes are not validated on that path.
- Staged email, phone, job, and department differences on reused persons are silently ignored rather than applied or rejected as unsupported changes.
- The relationship lookup at **E:961-969** does not explicitly require the expected CONTACT/CONTACT_OF relationship type.
- NEW_PERSON creates person, relationship, contact points, and role without durable cross-batch lineage (**E:992-1073**). A new batch can duplicate committed objects.

**Required correction:** Always validate/reconcile allowed responsibilities after resolving the role, constrain relationship type, classify unsupported shared-person differences as conflicts, and persist created person/relationship/role/contact-point IDs for replay detection.

### 16. `SKIPPED_EXISTS` does not establish equivalence

**Severity:** High  
**Evidence:** Source-verified.

Examples:

- NEW_ADDRESS matching compares only country, address1, city, and postal code (**E:439-450**), ignoring address2-4, state, province, and county later written at **E:498-507**.
- Existing account sites return without comparing category, ECE code, or DFFs (**E:459-474**).
- Existing site uses return without comparing commercial defaults, GL, primary, BILL_TO, tax, or DFF values (**E:678-700**).
- Existing relationships compare only account pair/OU/status (**E:1175-1185**).
- Existing receipt methods return without comparing requested primary status (**E:1265-1268**).

**Required correction:** Reserve `SKIPPED_EXISTS` for verified equivalence using stable IDs and complete normalized comparisons. A differing pre-existing record must be an explicit conflict.

### 17. Payload identity, sequence, OU, and BSV controls are incomplete

**Severity:** High  
**Evidence:** Source-verified.

The header check establishes only one header, requested target, and total detail count (**E:266-295**). It does not reject:

- null detail target IDs (**E:1411-1413**);
- inconsistent project/revision/mode/source/BSV metadata;
- source equal to target;
- empty payloads or sequence gaps;
- invalid parent closure;
- same-count substituted or mixed rows.

The CCID function checks concatenated value/COA/enabled/date/posting eligibility but does not enforce `target_bsv` (**E:133-152**). No payload digest is stored or verified in EBS staging. Stage A reconciliation joins only batch ID and sequence (**A:1687-1720**).

**Required correction:** Add an authenticated manifest and validate every row against it, including contiguous sequences, exact keys, dependency closure, environment, and approved balancing segment. Bind validation and release to the digest.

### 18. Reconciliation state transitions are incorrect and prior evidence is destroyed

**Severity:** High  
**Evidence:** Source-verified.

Every run clears staging status, target IDs, request ID, and errors before remote work (**A:1671-1680**). Staging cleanup or later privilege failure can therefore erase recovery evidence.

When any staging row is fetched, only rows still `PENDING` become `MISSING_IN_EBS` (**A:1998-2004**):

- A staged `NEW` row can be called missing before IMPORT.
- A `LOADED` row absent from live ADG remains `STG_LOADED`, hidden from Issues and omitted from delta selection.
- ADG delay is not distinguished from a genuine missing target.
- The counter increments for fetched remote rows even if the local update matches no export line.

**Required correction:** Preserve append-only reconciliation history, use per-row matched evidence and explicit ADG checkpoints, and separate NOT_RUN, VALIDATED, REPLICATION_PENDING, MISSING_AFTER_LOAD, VALUE_MISMATCH, and terminal states.

### 19. Page 60 can download a different batch from the one displayed

**Severity:** High  
**Evidence:** Source-verified.

The download URL is generated during before-header initialization and cached in `P60_DL_URL` (**P:1238-1249**). The click action reuses that cached URL (**P:1162-1189**). Changing the selector from A to B without Refresh can display B while downloading A.

During a download request, initialization can replace an invalid/stale/out-of-project ID with the latest project batch (**P:1212-1236**) before the download process runs (**P:1263-1290**), producing an unintended but authorized file instead of an error.

**Required correction:** Submit the selected ID at click time, authorize exact active-project membership in that request, disable latest-batch fallback for downloads, and refresh selector, run card, digest, lines, and download state together.

### 20. Concurrent completion can be Normal without completing IMPORT

**Severity:** High  
**Evidence:** Source-verified.

With `Retry Errors Only = Y`, eligible statuses are NEW and ERROR (**E:247, 1463-1465**). An all-VALIDATED batch submitted as IMPORT/retry-Y selects no rows. `summarize` counts only ERROR as failure (**E:1475-1501**), and `main` can return success (**E:1565-1568**).

More generally, IMPORT has no final assertion that every row reached an appropriate terminal state. Unhandled exceptions after initialization return Warning rather than Error (**E:1575-1584**), even when the request terminated abnormally after earlier commits.

**Required correction:** Report selected, attempted, created, reused, unresolved, and failed counts by mode. Reject inappropriate zero-row calls and unexpected remaining NEW/VALIDATED rows. Reserve Warning for completed requests with handled row errors; use Error for fatal termination.

### 21. SQL*Loader/importer concurrency is not enclosed by the package lock

**Severity:** High  
**Evidence:** Source-verified.

The package lock serializes package executions only. It does not lock SQL*Loader or independent EBS sessions. Both programs are registered with `run_alone => 'N'` (**F:51-65, 120-134**), no incompatibility is registered, and the loader uses `APPEND` (**C:12**).

Staging can therefore change after the header check or between passes, while independent EBS users can invalidate primary and IBY prechecks.

**Required correction:** Add persistent batch states preventing staging changes once validation/import begins and register appropriate incompatibilities or equivalent scheduling controls. Do not describe the session lock as end-to-end concurrency protection.

---

## Medium-severity findings

### 22. CRLF and character-encoding behavior is not a safe wire contract

**Severity:** Medium pending native-client proof  
**Evidence:** Source-verified interface risk.

The exporter appends CRLF (**A:188-189, 292-305**), while the control file uses default record handling (**C:9-15**) and ends with `receipt_method_name` (**C:136**). On a Linux loader path, a remaining CR can contaminate the last value or make an intended null non-null, affecting exact lookup at **E:1237-1253**.

The exporter encodes AL32UTF8 (**A:1556-1564**), while the control file declares legacy UTF8 (**C:11**), and the conversion warning variable is never inspected. `TRAILING NULLCOLS` also permits physically short rows whose missing trailing values cannot be detected by header row count.

**Required correction:** Prefer LF-only output, align/reject unsupported encodings, fail on conversion warnings, enforce exactly 120 fields per row, and test the actual concurrent SQL*Loader client with populated/null final fields and multilingual data.

### 23. Reference-code construction can exceed byte contracts

**Severity:** Medium  
**Evidence:** Source-verified.

PROF_AMT references concatenate a 60-byte site reference plus `':' || currency` without truncation at **A:1284** and **A:1308**. The local and EBS target fields are 60 bytes, so a full-length reference can fail export. Other references use character-based `SUBSTR(...,1,60)` at **A:1426, 1446, 1496, 1520**, which can still exceed 60 bytes for multibyte text.

**Required correction:** Use a deterministic bounded ASCII key or reject overlength natural keys with precise diagnostics. Do not truncate blindly through multibyte characters.

### 24. Exported values and reconciliation keys are not canonicalized identically

**Severity:** Medium  
**Evidence:** Source-verified.

`build_120_line` cleans and trims file values, but export-line keys are inserted from the original expressions. For example, the related account number is cleaned in the file while stored raw at **A:1447** and later compared to EBS at **A:1922**. Whitespace/control-character differences can create false missing results.

**Required correction:** Canonicalize once and use the same validated value for file output, stored lineage, and reconciliation.

### 25. Export-line lineage is insufficient for exact verification

**Severity:** Medium  
**Evidence:** Source-verified.

The line table stores only three source IDs (**A:97-99**), although contact export populates a fourth `src_org_contact_id` (**A:1360**). It also omits receipt-method name, expected credit amounts, primary flags, responsibilities, relationship flags, and other values needed for field-level verification. Delta lines have no direct original-export-line link.

**Required correction:** Store complete lineage and an immutable expected-value projection, or a normalized relational equivalent, for every exported line.

### 26. Local transaction failure handling can leave partial export/reconciliation state

**Severity:** Medium  
**Evidence:** Source-verified.

Export commits at **A:1597**, but its exception block only frees LOBs (**A:1599-1610**). Reconciliation resets evidence before remote work and has no exception rollback. Both procedures issue COMMIT, which also commits unrelated pending work in the caller transaction.

**Required correction:** Establish savepoints and roll back on failure, close refcursors on every path, and define whether APEX or the package owns transaction boundaries. Add explicit BUILDING/FAILED states if generation becomes asynchronous.

### 27. Sensitive export access and evidence retention need stronger controls

**Severity:** Medium / policy-dependent  
**Evidence:** Source-verified.

Viewers can download full exports (**A:1613-1635; P:1089-1111**) without a download audit event. Files contain names, job data, emails, phones, addresses, tax references, and credit information. Avoiding raw bank/card numbers does not make this zero-PII.

Project deletion cascades to batches and lines (**A:30, 80-81**), potentially deleting payloads and reconciliation evidence. Viewer-initiated reconciliation also writes local state and can launch substantial remote work.

**Required correction:** Introduce explicit transfer/reconciliation entitlements, audit every download/run, restrict logs and rejects, and preserve export/request evidence independently of project deletion and staging cleanup.

### 28. Deployment guards do not prove compatible installations

**Severity:** Medium  
**Evidence:** Source-verified.

- A and E rely on `SHOW ERRORS` rather than consistently stopping on compilation failure (**A:2048-2056; E:1588-1590**).
- Table/index guards check names rather than full definitions (**A:18-121; D:19-197**).
- Registration skips existing executables, programs, and parameters by name without validating methods, parameter order/defaults, value sets, enablement, or request-group placement (**F:30-219**).
- Registration enables programs immediately and accepts an arbitrary SQL*Loader file path (**F:51-65, 77-92, 120-134**).
- The top-level deployment instructions do not define a tested APEX/EBS restoration package.

**Required correction:** Fail on schema/definition drift, register disabled until acceptance, restrict request groups and input directories, capture pre-images, and rehearse application/program restoration separately from business-data recovery.

### 29. Export/reconciliation implementation has avoidable scalability risks

**Severity:** Medium; timing unmeasured  
**Evidence:** Source-verified design risk.

- Stage A performs one local UPDATE per remote staging row (**A:1701-1721**).
- Stage B cursors are followed by local updates per returned EBS row.
- Several request CTEs restrict remote extraction mainly by account number rather than the full requested composite key; SITE collects party-site IDs but does not use them in the remote predicate (**A:1762-1779**).
- Run-card and reconciliation routines use `SELECT b.*` into rows containing `file_blob` (**A:728-758, 1641-1665**).
- Export holds body CLOB, full CLOB, and BLOB simultaneously (**A:978-980, 1552-1565**).
- Page actions run synchronously without per-batch execution locks or timeout handling (**P:1310-1373**).

**Required correction:** Select only required metadata, bulk-fetch and apply set-based updates, filter remote queries on exact composite keys/IDs, detect ambiguity explicitly, and test representative-scale timing and browser timeout behavior.

### 30. Field mapping permits silent omission/truncation

**Severity:** Medium  
**Evidence:** Source-verified.

- Customer `tax_reference` is staged (**D:59**) and exported (**A:1026**) but not assigned in new-account field mapping (**E:365-375**).
- ECE location code is silently shortened at **E:544**.
- Site-use tax reference is silently shortened at **E:736**.
- Target DFF contexts are copied directly into address/site-use API records (**E:545-553, 739-744**) without proof that source and target OU-specific contexts are interchangeable.

**Required correction:** Define an explicit disposition for every exported field, map supported values, reject overlength input during validation, and validate target-specific DFF context/segments before import.

---

## Summary claims that are not supported by the implementation

1. **“Completely idempotent”** is unsupported: NEW_PERSON lacks durable cross-batch replay identity, repeated CUTOVER exports are not superseded, and delta retry can skip unresolved account-level children.
2. **“Closed-loop reconciliation”** is unsupported: environment is not bound, IMPORT evidence is not required, matching is loose, and approved values are not comprehensively compared.
3. **“No Partial Loads”** is misleading: header count checks only staged row quantity; business rows commit independently, and same-count altered/short payloads are not excluded.
4. **“Strict Create-Only”** is not proven by absence of direct `update_*` calls. Installed create APIs can maintain derived flags/assignments and require before/after testing.
5. **“Zero PII Exposure”** is incorrect: the export contains confidential customer and personal data even though raw bank/card numbers are excluded.
6. **“Reusable for Every OU Rollout”** is not established: NEW_ACCT semantics, target numbering, target BSV, DFF contexts, and environment-specific reconciliation remain unresolved.
7. **“Offline-verified”** must not be presented as deployment readiness: APEX validation and lint do not prove database compilation, SQL*Loader behavior, API effects, recovery, or field-level fidelity.

---

## Target-dependent validation gates

These items require direct target verification and are not asserted here as observed live failures:

1. Confirm every referenced remote object/column, especially the posting-eligibility source used by `ccid` at **E:133-152**. If the KFV does not expose `DETAIL_POSTING_ALLOWED_FLAG`, join the base code-combination table.
2. Compile both package specifications/bodies in the intended schemas/editions and require no invalid dependencies.
3. Confirm target customer auto-numbering before deciding whether NEW_ACCT supplies or omits `account_number`; persist returned generated IDs/numbers.
4. Confirm the correct active TCA created-by-module lookup required by the installed API patch level.
5. Test installed TCA behavior for same-party/new-party creation, profile-class amount copying, identifying addresses, and primary flags.
6. Test installed IBY behavior for insert versus update, priority shifting, effective dates, account/site payer keys, and concurrent assignments.
7. Prove SQL*Loader CRLF handling, exact field counts, decimal parsing, trailing nulls, UTF8 behavior, rejects, and partial-load cleanup on the actual client.
8. Validate every target DFF context/segment and R12.2 editioning/online-patching deployment approach with the EBS DBA.
9. Fault-inject after each API within multi-call rows to prove savepoint/rollback behavior and confirm that no installed API commits unexpectedly.

---

## Minimum remediation and acceptance sequence

1. **Repair build and wire-contract defects first:** A:191-194/962/2038, remote references, BLOB hashing, record endings, encoding checks, and byte-length validation.
2. **Resolve business identity:** define NEW_ACCT, export effective survivor IDs, reject collisions, and persist durable source-to-target IDs for every entity.
3. **Implement release enforcement:** exact approved revision, environment, mode, OU/BSV, digest, validation request, admin-approved production deltas, and immutable staging after validation.
4. **Rebuild reconciliation and retry together:** exact target IDs and field values, same-environment evidence, append-only history, ADG checkpoints, original-line links, and outcome rollup.
5. **Prove conversion and recovery in isolated nonproduction:** all seven entities, both customer modes, duplicate survivors, similar addresses, primary conflicts, multiple currencies, reused/new contacts, relationships, both payment types, interrupted imports, repeated files, and changed-data deltas.
6. **Complete operational/security acceptance:** authenticated role tests, exact selected-batch downloads, PII/retention review, representative-scale performance, request-group/input-path restrictions, installation pre-images, and rehearsed business recovery.

**Final finding:** The current source is not a deployable cutover release. Correcting compilation alone is insufficient; release authorization, durable identity, financial-value fidelity, exact reconciliation, retry/history, and concurrency controls must be remediated before any IMPORT rehearsal.

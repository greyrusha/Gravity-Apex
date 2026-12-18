# App 600 Phase 2 EBS Cutover Loader — Consolidated Deep Review

**Review date:** 2026-12-16  
**Scope:** `App_600_Phase2_EBS_Cutover_Summary.md`, all ten referenced deliverable files, the upstream Phase 1 extraction/duplicate/validation logic, and the two existing independent review reports in this folder.  
**Recommendation:** **HOLD deployment. Do not enable the EBS IMPORT concurrent program or use the APEX export for a real cutover.**

No source files were changed, no packages were installed, and no EBS business writes were performed. Read-only checks were performed through the available APEXQ_AWS and DTRXI4 connections, supplemented by source review and specialist independent reviews.

---

## 1. Executive conclusion

The architecture is directionally sound:

- APEX generates a controlled handoff file and holds no EBS write credentials.
- An independent EBS operator loads staging and submits the concurrent programs.
- The EBS package uses TCA/AR/IBY public APIs rather than direct business-table DML.
- The 120-column structural mapping between the exporter, staging table, and SQL*Loader control file is exact.

The supplied implementation is nevertheless unsafe to deploy:

1. Both database packages have compile-time or SQL-resolution blockers.
2. XBOL concurrent programs execute as **BOLINF**, while the package and staging grants are for **APPS**.
3. `NEW_ACCT`, credit-limit, contact, retry, and reconciliation logic can create wrong or incomplete data and then report success.
4. The loader does not authenticate an approved payload or prove that IMPORT completed.
5. Several operational controls are absent: safe replay, program incompatibilities, byte/encoding validation, target-value reconciliation, and an executable recovery procedure.

The summary's **“Authored & offline-verified”** status is not sufficient release evidence. `apex validate`, PL/SQL lint, and column-parity checks do not compile the target packages or execute the EBS conversion.

---

## 2. Reviewed artifact identity

These SHA-256 fingerprints confirm that the reviews assessed the same supplied files:

| File | SHA-256 |
|---|---|
| `sql/26_xxcr_phase2_cutover_recon.sql` | `d6d0123d591272b9e4494a36a73d7256033edeedd0fa4a8121dd34ad25d539d3` |
| `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | `d95cd4dcf80ebb5aeb91df1739c821d23f5f27ed6968e75d0bbda161264d677b` |
| `ebs/04_xbol_fnd_conc_prog_reg.sql` | `0cd34ad2cef20581c0ff0255e293e80be4731d21e27d89bb1d9f430f6143cd2a` |
| `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | `a92a7991bfc8966cbaf1b2eb042b5e45d9329239989a5817c7b2acd4b0e4b6c6` |
| `ebs/02_xxcr_ebs_cust_load.ctl` | `45561c1b8546017b56d0d9c13956e762ae0e1a0245dafcb4694de0a529bfe370` |

### Evidence labels used below

- **Live verified:** reproduced against a named live connection.
- **Metadata/API verified:** checked against the target instance data dictionary, live source, or published API semantics.
- **Source verified:** established directly from control flow or the upstream data model.
- **Requires test:** plausible or environment-specific behavior that must not be treated as proven until executed on the target.

---

# 3. Deployment blockers

## B1. Static reconciliation SQL cannot resolve its remote objects

**Evidence:** Live verified.  
**Location:** `sql/26_xxcr_phase2_cutover_recon.sql:1747-1982`

Stage B uses unqualified remote objects such as:

```sql
from hz_cust_accounts@adg
from hz_cust_acct_sites_all@adg
from iby_pmt_instr_uses_all@adg
from ra_cust_receipt_methods@adg
```

On APEXQ_AWS:

- `hz_cust_accounts@ADG` returns `ORA-00942`.
- `apps.hz_cust_accounts@ADG` resolves.
- An equivalent unqualified name inside static PL/SQL returns `ORA-00942` / `PLS-00103`.

Because these are static package-body dependencies, this can invalidate the entire package body, not merely reconciliation. That would also break readiness, export generation, and download.

**Required correction:**

- Prefix every remote object with `apps.`.
- Compile the package specification and body on APEXQ_AWS.
- Require `VALID` objects and an empty relevant `USER_ERRORS` result.
- Execute and time each Stage B cursor on a realistic batch.
- Review the `WITH`/ANSI-join construction for this ADG route after correctness is restored.

---

## B2. The generated BLOB cannot be hashed with `STANDARD_HASH`

**Evidence:** Live verified.  
**Location:** `sql/26_xxcr_phase2_cutover_recon.sql:1556-1569`

The exporter executes:

```plsql
select lower(rawtohex(standard_hash(l_blob, 'SHA256')))
```

`STANDARD_HASH` does not accept a LOB argument. The BLOB form raises `ORA-00902`. Export therefore fails even if every other export step succeeds.

**Required correction:**

Use a BLOB-capable API, for example:

```plsql
l_sha256 := lower(rawtohex(
  dbms_crypto.hash(l_blob, dbms_crypto.hash_sh256)
));
```

Verify the digest of the complete downloaded file against `sha256sum`, including a large and multibyte fixture. Confirm the required direct `DBMS_CRYPTO` execute grant.

---

## B3. The body-private `current_actor` function is called from SQL

**Evidence:** Equivalent isolated block live verified.  
**Location:** `sql/26_xxcr_phase2_cutover_recon.sql:191-194, 962, 2038`

The equivalent pattern raises:

```text
PLS-00231: function 'CURRENT_ACTOR' may not be used in SQL
```

`current_actor` is private to the package body but is used directly in an `INSERT` and an `UPDATE`.

**Required correction:**

Resolve it into a PL/SQL local first:

```plsql
l_actor := current_actor;
```

Bind `l_actor` into both statements and compile the exact package.

---

## B4. Invalid nested record-field assignments in the EBS importer

**Evidence:** Source and target record-shape review; must be followed by exact-package compilation.  
**Location:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:366, 999-1000, 1032`

These assignments target fields that do not exist on the nested `HZ_PARTY_V2PUB.PARTY_REC_TYPE`:

```plsql
l_org.party_rec.created_by_module := g_created_by_mod;
l_person.party_rec.created_by_module := g_created_by_mod;
l_person.party_rec.application_id := g_appl_id;
l_contact.party_rel_rec.party_rec.created_by_module := g_created_by_mod;
```

**Required correction:**

- Use the outer organization-record fields where required.
- Use `l_person.created_by_module` and `l_person.application_id` for the person.
- Remove the redundant nested relationship assignment; the relationship record's own fields are already populated.
- Do not simply delete the person assignment: `create_person` requires its top-level created-by-module value.

---

## B5. The GL KFV projection references a nonexistent column

**Evidence:** Live DTRXI4 checks reported `ORA-00904`.  
**Location:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:133-145`

`GL_CODE_COMBINATIONS_KFV.detail_posting_allowed_flag` is referenced, but the posting flag is on the base GL combination table.

**Required correction:**

- Retain the KFV for `CONCATENATED_SEGMENTS` and `CHART_OF_ACCOUNTS_ID`.
- Join `GL_CODE_COMBINATIONS` by `CODE_COMBINATION_ID` for posting eligibility.
- Preserve the target COA, enabled, and date checks.
- Add target-BSV validation using the actual COA segment position.

---

## B6. XBOL concurrent programs execute as BOLINF, not APPS

**Evidence:** Live verified on DTRXI4.  
**Locations:** `ebs/04_xbol_fnd_conc_prog_reg.sql`, `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql:202-204`, `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`

Live metadata returned:

```text
XBOL | application_id 20003 | oracle_id 20083 | oracle_username BOLINF
```

The package is compiled as APPS, and staging DML/synonym access is granted to APPS. Running the registration script as APPS does not control the concurrent-request runtime identity. BOLINF does not automatically inherit APPS package or API privileges.

**Required correction:**

The DBA must select and prove one runtime model:

1. Run the executable under an application mapped to APPS through the responsibility data group; or
2. Deliberately install/grant everything required for BOLINF execution.

Submit a harmless diagnostic PL/SQL program under the intended responsibility and log `USER`. Verify every required table, package, API, and lock privilege under that actual runtime identity.

---

## B7. Created-by-module prerequisite is incorrect and absent

**Evidence:** Target metadata and installed API checks in the independent reviews.  
**Locations:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:41`, `ebs/README_EBS_CUTOVER_DEPLOY.md:11`

The package uses `XXCR_ROLLOUT`. The relevant lookup is **`HZ_CREATED_BY_MODULES`**, not the singular name used in the runbook. The required active value was not present on the reviewed instances.

VALIDATE does not prove this prerequisite, so the first business API call can fail wholesale.

**Required correction:**

- Create/approve the exact active lookup value in DEV, TEST, and PROD through the approved setup process.
- Check the correct lookup type in initialization and fail with a clear message if absent.

---

## B8. `NEW_ACCT` has no coherent account-number or party model

**Evidence:** Source verified; target auto-numbering settings reported by the independent review.  
**Locations:** `sql/26_xxcr_phase2_cutover_recon.sql:1018`, `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:313-391`

Current behavior:

- A blank target account number falls back to the **source account number**.
- The importer passes an account number even when the target uses automatic customer numbering.
- A `NEW_ACCT` collision can become `SKIPPED_EXISTS`.
- `create_cust_account` creates a new organization party, while child rows normally remain `REUSE_PARTY_SITE` / `REUSE_PERSON`.
- The API-returned account number is not persisted.

Consequences include failed creation, accidental extension of the source account, attachment to a colliding account, and child failures because the source party site/contact cannot belong to the newly created party.

**Required decision and correction:**

Choose one meaning and implement it end to end:

### Option A — same party, new account

- Supply the existing approved party ID.
- Leave account number NULL where auto-numbering applies.
- Preserve valid party-site/person reuse semantics.
- Persist the generated account number.

### Option B — new party and account

- Force child `NEW_ADDRESS` / `NEW_PERSON` behavior.
- Remove source-party reuse IDs where invalid.
- Handle instruments that cannot belong to the new party through a separate approved process.

For both options, reject ambiguous collisions and persist generated IDs for reconciliation and retry.

---

## B9. IMPORT can process an unapproved or unvalidated payload

**Evidence:** Source verified.  
**Locations:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:221-299, 1403, 1465, 1565-1568`

Current gaps:

- `export_mode` is not read, so a rehearsal file is not rejected by a production IMPORT.
- Both normal and retry processing also select `NEW` rows.
- VALIDATE itself commits staging status changes.
- An all-VALIDATED batch submitted with retry `Y` can select zero rows and return success.
- Initialization does not verify project, revision, source, mode, target BSV, source=target, or a released payload digest.
- A failed validation can be followed by IMPORT of its validated siblings.

**Required correction:**

Implement a release checkpoint binding:

- source environment/instance;
- project and snapshot revision;
- export mode and target environment/OU;
- target BSV;
- payload row set and SHA-256;
- successful validation of the identical payload;
- independent production approval where required.

Fail closed on unexpected zero-row processing or an incomplete import.

---

## B10. Credit limits can be replaced by defaults or omitted

**Evidence:** Source verified; live exposure counts in the independent review.  
**Locations:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:155-163, 381, 673-776, 807-882`; `sql/26_xxcr_phase2_cutover_recon.sql:1027-1034, 1208-1210`

Two separate defects exist:

1. `NEW_ACCT` uses `p_create_profile_amt => g_true`, allowing profile-class amounts to be copied. Pass 4 then sees the currency and marks the file's amount `SKIPPED_EXISTS` without comparing values.
2. BILL_TO inline limits are exported on SITE_USE rows, but the loader does not create corresponding profile amounts from those inline values. `has_profile_fields` also excludes currency and limits, so an amount-only BILL_TO may not receive the required profile.

The live staging review found **50 BILL_TO rows carrying an inline limit without an included site-use profile amount**; 19 had a limit greater than 1. These are exposures, not guaranteed failures, but they require Finance disposition.

**Required correction:**

- Establish one authoritative source per account/site level and currency.
- Disable automatic class amounts where explicit file rows govern.
- Create missing explicit amounts and compare all existing amount values.
- Require the intended active profile to exist.
- Reconcile exact limits, thresholds, exchange-rate type, and profile IDs after import.

---

## B11. Delta retry and same-batch replay are not safe

**Evidence:** Source verified.  
**Locations:** `sql/26_xxcr_phase2_cutover_recon.sql:865-963`; `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:51-55, 82-100, 817-820, 954-957, 1229-1232`; `ebs/README_EBS_CUTOVER_DEPLOY.md:62-65`

Problems:

- A delta is a new batch with a new sequence, while the runbook describes same-batch key replacement.
- An already-created NEW_ACCT parent is re-sent as `SKIPPED_EXISTS`; `is_new_account` then becomes false and its failed account-level children are skipped.
- Account creation is identified by same-batch status instead of durable evidence.
- New people and contact points can be duplicated by a regenerated CUTOVER.
- Re-loading the same full file with `APPEND` collides with the deterministic primary/unique keys.
- A HEADER row is not a special initial-load blocker, but it participates in the same replay collisions as every other row.
- Clearing staging evidence does not roll back committed EBS entities.

**Required correction:**

- Persist durable source-to-target IDs across batches.
- Distinguish setup-only same-batch retry from changed-data child batches.
- Preserve original-line links and immutable request/error evidence.
- Define full-batch and replacement-load staging rules explicitly, including duplicate-key behavior.
- Add a reconciliation/rollup back to the original batch.
- Rehearse recovery for every created entity; staging cleanup is not business rollback.

---

## B12. Reconciliation can report success without proving the load

**Evidence:** Source verified.  
**Location:** `sql/26_xxcr_phase2_cutover_recon.sql:1683-2043`

Concrete false-positive mechanisms:

- An EXTEND_OU customer exists before cutover and can be marked verified without any IMPORT.
- Profile amounts are matched by account/location/currency, not limits.
- Contacts can be satisfied by account-level or unrelated existing roles.
- Relationships are checked by pair, not type/flags.
- Any receipt method at the account/location can satisfy the requested method.
- Exact site-use commercials, GL, DFF, primary, linked BILL_TO, and profile IDs are not compared.
- `RECONCILED_OK` does not require evidence of a successful IMPORT request.
- Stage A maps `NEW` to pending, then promotes all remaining `PENDING` rows to `MISSING_IN_EBS` merely because staging exists. Import cannot have run yet.
- Imported rows not yet visible through ADG remain `STG_LOADED`, are not promoted to missing, and are excluded from delta selection.

**Required correction:**

- Pin each batch to the EBS environment that actually received it.
- Require exact loader-created primary/secondary IDs and IMPORT evidence.
- Confirm those IDs live in the intended OU.
- Compare approved field values, not just row existence.
- Keep natural-key/live-only matching as a clearly labelled diagnostic fallback.
- Separate staging, validation, import, replication, verification, and missing states.
- Only mark `MISSING_IN_EBS` for records that should have been imported and are absent after an agreed ADG checkpoint.

---

## B13. DRY_RUN reconciliation is pinned to production ADG

**Evidence:** Source verified.  
**Location:** `sql/26_xxcr_phase2_cutover_recon.sql:1687-1996`

The reconciliation queries always use the production `@ADG` link. A file sent to DTRXI4/TTRXI can therefore be “verified” against unrelated production records, or against a colliding production batch ID.

**Required correction:**

Bind each batch to its target environment and approved read-only source. Block authoritative reconciliation for a dry run unless a matching environment source exists. Clearly label any production comparison as non-authoritative diagnostics.

---

# 4. High-severity data-integrity and control findings

## H1. Account/parent/address matching is too permissive

**Locations:** `ebs/03:313-353, 439-450, 581-582, 788-803`

- Account-number matching does not prove account status or approved account/party identity.
- Child `account_number` values are not consistently compared to the resolved CUSTOMER parent.
- New-address matching omits address2/3/4 and state/province/county, so two suites can merge.
- Approved duplicate-survivor party-site/location IDs are not exported as the effective target IDs; the loader consumes original source IDs instead.

**Required correction:**

Use exact approved account/party identity, full normalized address comparison, complete parent-chain checks, and separate source-lineage versus effective-target IDs. A differing pre-existing record must be a conflict, not `SKIPPED_EXISTS`.

---

## H2. Primary ordering can commit the wrong primary

**Locations:** `sql/26:1144-1147`; `ebs/03:703-719, 1455-1469`

BILL_TO is sorted first, but the intended primary is not first within account/OU/site-use groups. With no existing primary, Oracle can promote an earlier N row; the intended Y row then fails its own guard after the earlier creation has committed.

**Required correction:**

Preflight all projected primaries per account, OU, and site-use code; reject conflicts before any writes; order the intended primary first or stop before creation; verify resulting flags.

---

## H3. Contact identity, reuse, and idempotency are incomplete

**Locations:** `sql/02_xxcr_packages.sql:3002-3099, 6905-6909`; `ebs/03:959-1120`

- New people, org contacts, relationships, and contact points are created without a durable cross-batch existence key.
- Reused roles can return before missing responsibilities are reconciled.
- Email, phone, and job-title changes on reused people can be ignored because `contact_action` changes only for source-ID/name changes.
- Person, relationship, role, and contact-point IDs are not consistently persisted.

The live staging review identified 2,781 reuse rows with email/phone/job differences requiring classification; these are not all guaranteed failures.

**Required correction:**

Persist each created/reused identity, compare approved responsibilities and site membership, and classify every changed reused field as an accepted equivalent, an approved create, or a blocking exception.

---

## H4. Strict create-only behavior is not proven

**Locations:** `ebs/03:1190-1209, 1320-1369, 1540-1553`

- Reciprocal relationship creation can update an existing reverse row's reciprocal flag.
- IBY `Set_Payer_Instr_Assignment` has update/priority-shift paths; the precheck does not eliminate a race with independent EBS writers.
- The package `DBMS_LOCK` only serializes cooperating sessions and does not stop SQL*Loader or other EBS clients.

**Required correction:**

Reject paths that cannot meet create-only requirements, or obtain explicit approval for Oracle-maintained updates. Test before/after IDs, priorities, object versions, and WHO columns in a controlled environment.

---

## H5. Account-level IBY payer construction is inconsistent

**Location:** `ebs/03:1330-1363`

For account-level assignments, the account-site ID is NULL but operating-unit org fields are still supplied. IBY validation semantics distinguish customer-account-level from site-level payer contexts; reviewed account-level payer rows have NULL org fields.

**Required correction:**

For account-level assignments, supply the customer account and leave org type/org ID/account-site ID NULL. At site level, supply the site-use ID and both org fields. Test payer creation and assignment behavior on DTRXI4.

---

## H6. BILL_TO profile and GL requirements are incomplete

**Locations:** `ebs/03:630-675, 703-776`

- `profile_record` can be called for non-BILL_TO profile fields even though no profile is created.
- Amount-only BILL_TO rows may not create the required site profile.
- Receivables GL is not explicitly required for BILL_TO.
- Target BSV is not enforced against the selected CCID.

**Required correction:**

Define explicit per-use-type requirements, require financially mandatory BILL_TO fields, reject invalid field combinations, and validate the CCID balancing segment against the target BSV.

---

## H7. Existing records are accepted without value equivalence

**Locations:** `ebs/03:459-474, 678-700, 845-852, 975-991, 1175-1185, 1256-1271`

Account sites, site uses, profile amounts, contact roles, relationships, and receipt methods can be marked `SKIPPED_EXISTS` based on keys only.

**Required correction:**

Define field-level equivalence per entity. A pre-existing record with different commercial, credit, relationship, responsibility, or payment values is a conflict requiring review.

---

## H8. Exported fields are dropped or silently truncated

**Locations:** `sql/26:1026, 1092`; `ebs/03:365-374, 520-525, 544, 736`

- Customer tax reference is exported but not mapped to the organization.
- Party-site number is not populated.
- ECE location is cut from 60 to 40 bytes.
- Site-use tax reference is cut from 60 to 50 bytes.
- Generated identifiers are not consistently persisted.

**Required correction:**

Produce a source-to-target field matrix, including intentional exclusions. Reject overlength values before transfer rather than silently truncating them.

---

## H9. CUTOVER readiness does not prove current validation or matching export scope

**Location:** `sql/26:550-652, 837-863`

Readiness only checks the current absence of error rows, unacknowledged warnings, and open duplicates. It does not prove:

- validation ran successfully;
- validation is later than all staging changes;
- every included row has a non-PENDING/non-ERROR status;
- the exported row set matches the displayed counts;
- all seven entity loops read one consistent approved revision.

**Required correction:**

Use a durable validation/release record tied to project, revision, target, and a staging change token. Drive readiness and export from the same inclusion predicates and reject drift before the file is issued.

---

## H10. Page 60 has wrong-batch and entitlement hazards

**Location:** `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx`

- The download URL is built at page render. Changing the selected batch without Refresh can download a different batch from the one displayed.
- Invalid/out-of-project IDs are silently replaced with the latest batch before the download process runs.
- VIEWER can download the full PII-rich payload and run state-changing reconciliation.
- Download actions are not audited.
- The CUTOVER option is shown to users who cannot pass the server-side admin gate.

**Required correction:**

Submit and authorize the exact selected batch at click time and fail closed. Add explicit download/reconciliation entitlements and audit events, and show CUTOVER only to authorized admins. Test two tabs, project switching, and invalid IDs.

---

# 5. File, SQL*Loader, staging, and deployment findings

## O1. CRLF can contaminate the last field on Linux

**Locations:** `sql/26:188-189, 297`; `ebs/02:14-15, 136`

Every generated row ends with `CHR(13)||CHR(10)`. On the Linux EBS application tier, LF is expected to terminate the record while CR remains in field 120, `receipt_method_name`. This can break receipt-method lookup and turn intended NULLs into a one-character CR.

**Required correction:** Generate LF-only records and test `DUMP(receipt_method_name)` on the actual EBS SQL*Loader client. Binary SFTP and SHA-256 preserve the bytes and do not fix the problem.

---

## O2. Byte and character-set behavior is not controlled

**Locations:** `sql/26:197-205, 1556-1565`; `ebs/01`; `ebs/02:11`

- The BLOB is encoded as AL32UTF8 while the control file declares legacy Oracle UTF8.
- Staging and control fields use BYTE lengths, but the exporter does not consistently enforce `LENGTHB`.
- Some composed values use character-based `SUBSTR`, which can still exceed byte limits.
- Supplementary characters, wide rows, and NLS numeric behavior are unproven.

**Required correction:**

- Test AL32UTF8 support on the actual EBS SQL*Loader client or reject/transcode supplementary characters.
- Add per-field byte-length validation and a maximum generated-line-length check.
- Reject overlength values instead of silent truncation.
- Test decimals, negative values, exact-width/multibyte values, and the concurrent manager NLS environment.

---

## O3. `APPEND` and `ERRORS=0` do not provide atomic staging

**Location:** `ebs/02:9-12`; `ebs/README_EBS_CUTOVER_DEPLOY.md:45`

Oracle can commit rows loaded before the first rejection. The HEADER count detects a mismatch only after the damage. Re-running the same file then collides with deterministic keys.

**Required correction:**

Treat SQL*Loader as a detector, not a transaction boundary. Technically block IMPORT until loader success, row counts, key uniqueness, metadata, and manifest/digest validation all pass. Define full-load, replacement-load, and cleanup behavior explicitly.

---

## O4. “Idempotent” DDL only checks object names

**Locations:** `ebs/01:17-197`; `sql/26:18-121`

Existing tables/indexes are accepted without checking definitions. A deployment can therefore retain wrong columns, constraints, defaults, widths, or indexes and still print success.

**Required correction:**

Add post-deployment assertions over `ALL_TAB_COLUMNS`, `ALL_CONSTRAINTS`, `ALL_CONS_COLUMNS`, and `ALL_IND_COLUMNS`. Fail on any contract mismatch. Also fail APEX deployment on invalid package bodies.

---

## O5. Staging/deployment ownership and editioning need an explicit design

**Locations:** `ebs/01:202-214`; `ebs/03:4`

The staging script combines table/index creation, APPS grants/synonyms, and broad read-role grants. The package mentions patch-edition execution without a documented editioned staging approach.

**Required correction:**

Split BOLINF/DBA, APPS, and security-owned steps. Agree the R12.2 editioning/`adop` approach with the EBS DBA and test it. Prefer a narrow reconciliation view over broad full-table PII access.

---

## O6. Batch identity is not environment-safe

**Locations:** `ebs/01:163, 184`; `sql/26:29`

APEX identity batch IDs are not globally unique across environments. Two APEX environments can collide in one EBS staging table or reconciliation source.

**Required correction:**

Add source-system/source-instance/export UUID to staging, manifests, and reconciliation. Bind environment identity in every operator command and import request.

---

## O7. FND registration does not verify correctness or prevent races

**Location:** `ebs/04_xbol_fnd_conc_prog_reg.sql`

- Existing executable/program/parameter definitions are skipped without checking method, file, order, defaults, value sets, or enabled flags.
- No incompatibilities prevent loader/import concurrency.
- `P_DATA_FILE` accepts any path in the value set.
- Request-group attachment is optional and easy to overlook.

**Required correction:**

Verify definitions after registration, fail on drift, register self/cross incompatibilities, add a batch lease/state, restrict the data-file directory, and verify SRS flexfield compilation and parameter values.

---

## O8. Fatal completion semantics are misleading

**Location:** `ebs/03:1396-1405, 1582`

`FOR UPDATE NOWAIT` is outside the per-row handler, so ORA-00054 aborts the request. After initialization, an unhandled fatal error sets `retcode='1'`, which concurrent processing treats as Warning rather than Error.

**Required correction:**

Handle lock failures in row processing, return `2` for fatal post-initialization failures, and reserve `1` for a completed run with row-level errors.

---

# 6. PII and audit findings

The summary's **“Zero PII Exposure”** claim is incorrect. The file contains names, addresses, emails, telephone numbers, job data, tax references, and credit information. Only raw bank/card numbers are excluded.

Additional gaps:

- VIEWER-level download exposes the full payload.
- Downloads are not audited.
- Broad `APPS_READ_ROLE` / `TMS_ADG_ROLE` grants expose all staging rows.
- Export evidence can be cascade-deleted with the project.
- Rejected files/logs and OS retention are not explicitly controlled.

**Required correction:** Add a dedicated export/download entitlement, audit actor/batch/digest/time, narrow ADG read access, control file-system access and retention, and preserve required audit evidence independently of project deletion.

---

# 7. What checked out

- The generated header, staging input columns, and SQL*Loader fields match **120/120 names and positions**, with 119 separators.
- Declared character widths match between staging DDL and the control file.
- SQL*Loader syntax, `TRAILING NULLCOLS`, `CONSTANT 'NEW'`, and `SYSDATE` are structurally reasonable.
- The positional `HZ_PAYMENT_METHOD_PUB.create_payment_method` call has the correct high-level six-argument order.
- `payer.account_site_id` correctly expects the site-use ID despite its name.
- The loader uses `p_commit => fnd_api.g_false` for IBY.
- MOAC initialization/access/context setup is directionally correct.
- No TCA `update_*` API calls are present.
- Page 60 server-side export role checks exist rather than relying only on button visibility.
- No obvious SQL-injection path was found in Page 60 or the export package.
- The overlay files are limited to the intended Page 60/global-page/navigation changes.

---

# 8. Claims not to carry into the release decision

The following suggestions were investigated and are **not** reported as confirmed defects:

1. **Uninitialized PL/SQL record failure:** a direct 19c test did not reproduce ORA-06530 for an unassigned local record; its scalar fields were NULL.
2. **SITE cursor parent-ID “copy/paste defect”:** `r.stg_cust_id` is the parent customer foreign key in `xxcr_stg_sites`; the existing binding is correct.
3. **HEADER unique-index collision as an independent initial-load blocker:** the HEADER only collides on replay, like every other row via the primary key. It is part of the replay design issue, not a separate initial-load failure.
4. **A blanket claim that non-BILL_TO GL IDs are invalid:** the documentation permits GL defaults on other site uses where applicable. The actual defects are missing BILL_TO mandatory checks and target-BSV enforcement.
5. **`REFERENCES` privilege on the staging table:** not needed unless an APPS-owned object actually references it.
6. **Empty SQL*Loader numeric fields becoming zero:** no `DEFAULTIF` exists; normal zero-length fields are expected to be NULL. Test it, but do not classify it as a confirmed defect.
7. **Contact relationship-party IDs being definitely wrong:** the source joins `HZ_CUST_ACCOUNT_ROLES.party_id` to `HZ_RELATIONSHIPS.party_id`. This may be valid. Verify person, relationship, and role IDs with actual data before changing the model.

---

# 9. Required remediation sequence

## Stage 1 — Make the code buildable

1. Fix all `apps.` remote qualifiers, BLOB hashing, and `current_actor` SQL calls.
2. Fix the invalid nested record assignments and GL KFV join.
3. Resolve XBOL/BOLINF versus APPS runtime identity.
4. Create/verify `HZ_CREATED_BY_MODULES.XXCR_ROLLOUT`.
5. Compile both packages on their exact target schemas and stop deployment on any `USER_ERRORS` or invalid object.

## Stage 2 — Define correct business semantics

1. Decide the `NEW_ACCT` party/account model.
2. Establish credit-limit authority and repair inline/profile-amount handling.
3. Define durable retry/contact identities and exact equivalence rules.
4. Implement parent/child, address, primary, DFF, BSV, and BILL_TO validation.
5. Reject or explicitly approve every non-create-only API side effect.

## Stage 3 — Repair release and reconciliation controls

1. Implement environment-bound release manifests and validated-payload checkpoints.
2. Require exact loader-created IDs and exact field-value reconciliation.
3. Distinguish staging, validation, import, replication, verification, and missing states.
4. Separate setup-only retry from changed-data child retry.
5. Prevent successful zero-row/no-op IMPORT requests.

## Stage 4 — Prove the file and loader

1. Emit LF-only output.
2. Validate destination byte widths and charset behavior.
3. Prove actual SQL*Loader handling of field 120, trailing NULLs, multiline/multibyte data, supplementary characters, and NLS numerics.
4. Implement safe full-load, replacement-load, cleanup, and duplicate-key handling.
5. Verify the downloaded file's SHA-256 against the stored digest.

## Stage 5 — Run a controlled DTRXI4 acceptance test

Use an authorized small fixture covering:

- Both customer modes, if NEW_ACCT remains supported.
- All seven entity types.
- Account-level and site-use credit amounts in multiple currencies.
- Linked BILL_TO/SHIP_TO and N/Y primary ordering.
- Approved duplicate survivor sites and two suites at similar addresses.
- New and reused contacts with responsibilities and changed fields.
- Receipt methods and IBY ownership/payer failures.
- An interrupted import after a committed parent.
- Same-file replay, regenerated CUTOVER, setup-only retry, and changed-data delta retry.
- ADG replication delay and exact reconciliation.
- Source/shared-record before/after comparisons for API side effects.
- Actual runtime identity and privileges under the target responsibility.
- A documented, rehearsed recovery procedure for every committed entity type.

## Stage 6 — Prove Page 60 and operations

- Test all four roles, unauthorized project access, two tabs, batch switching, project switching, and stale/invalid IDs.
- Verify the downloaded batch and digest exactly match the selected batch.
- Audit downloads and reconciliation actions.
- Verify the same-environment reconciliation source.
- Benchmark reconciliation on representative row counts.
- Obtain business, Finance, security, and EBS DBA acceptance of the actual scope and recovery plan.

---

# 10. Final disposition

**HOLD. Do not deploy this revision to production or enable IMPORT for a real cutover.**

The strongest part of the work is the high-level design: an APEX-generated file, no EBS write credentials in APEX, and an independently operated EBS loader using public APIs. That design should be retained.

The release-blocking work is now to make both packages compile, resolve the actual EBS runtime identity, implement a coherent NEW_ACCT/retry model, protect credit and customer values, and replace broad reconciliation with exact ID/value evidence. Only after those corrections and a successful controlled end-to-end rehearsal should a TEST or PROD deployment be reconsidered.

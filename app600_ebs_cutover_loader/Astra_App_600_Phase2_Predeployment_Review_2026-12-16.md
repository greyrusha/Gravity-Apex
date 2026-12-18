# App 600 Phase 2 | Pre-deployment review

**Decision — Hold the supplied release.** Both database packages contain SQL that failed on the named systems. Once those statements are repaired, the EBS program can still import a rehearsal file, skip validation, create records against the wrong parent, and report success without proving that approved values landed. Keep the file handoff and independent EBS operator. Correct the controls before enabling import, even for a rehearsal with real customer data.

**Review date** 16 December 2026, New York time. Review only. No installation, application change, compilation, grant, staging load, concurrent request or business API call was performed.

## Evidence and scope

Reviewed the summary and all ten referenced files under `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader`, the local Phase 1 application, live package source and metadata, and aggregated staging counts. The kit was untracked at review time. Repository HEAD `748a610` alone cannot reproduce it. In this report **A** means `sql/26_xxcr_phase2_cutover_recon.sql`, **E** means `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`, **D** means `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql`, **P** means `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx`, and **R** means `ebs/README_EBS_CUTOVER_DEPLOY.md`. Numbers following a letter are source lines. Live package line numbers refer to `USER_SOURCE` package bodies on the named connection.

| Check | Result and limit |
|---|---|
| APEXQ_AWS | GL_ACCOUNTS on QTRXAPX, APEX 26.2.0, workspace GL_ACCOUNTS 100789, App 600 CUST-ROLLOUT, parsing schema GL_ACCOUNTS. Twelve pages, no Page 60. No XXCR_CUTOVER_PKG, XXCR_EXPORT_BATCHES or XXCR_EXPORT_LINES in this schema. |
| ADG | Remote GLOBAL_NAME returned PTRXI. BOLINF staging returned ORA-00942 through this link. That proves it was unavailable to this caller, not whether it exists under another privilege. |
| DTRXI4 | APPS, EBS 12.2.6. XBOL, registered BOLINF, DBMS_LOCK execute access and all four named value sets found. No visible kit staging table, APPS package or either program. OU 45587 was visible. OU 45683 was absent from the queried HR_OPERATING_UNITS view. Confirm under the planned responsibility. |
| Static validation | SQLcl offline `apex validate` succeeded on the 57-file application assembled temporarily with all three delta files, metadata version 26.2.0+3479. Page 0 and menu differences were limited to the expected changes and whitespace. The installed Enginatics linter passed E as supplied. |
| File contract | Programmatically compared DDL, control fields, header, function arguments and emitted expressions. All 120 names and positions agree, all declared character widths match, 119 separators. This checks structure only. |
| EBS SQL and APIs | 37 of 38 isolated zero-row object/column projections resolved on DTRXI4. The GL projection failed. Matching top-level signatures were found for the 15 business API calls, including the six positional receipt-method arguments. Checked FND registration argument names. Record assignment validity and runtime effects still require compilation and testing. |

## Current project exposure

These are read-only counts from the live staging tables. No project was assumed to be the requested production wave. The counts reflect the kit's inclusion and blocker rules, before any subsequent corrections. The project status was EXTRACTED in all three cases. Status alone does not establish whether validation ran.

| Project | Revision | Source → target OU | Included customers | Open duplicate rows | Errors | Unacknowledged warnings |
|---|---:|---|---:|---:|---:|---:|
| 1 | 7 | 14474 → 45587 | 2,129 | 4,868 | 6,846 | 842 |
| 41 | 12 | 30210 → 45683 | 6 | 0 | 0 | 12 |
| 63 | 2 | 122 → unset | 2,320 | 4,628 | 6 | 2,309 |

**None currently meets the supplied CUTOVER gate.** All 4,455 included customer rows were EXTEND_OU. A rehearsal based solely on these projects would leave NEW_ACCT untested. Project 41 looks small but its target OU still needs confirmation on DTRXI4.

| Current exposure among included rows | Project 1 | Project 41 | Project 63 |
|---|---:|---:|---:|
| BILL_TO rows carrying a limit but no included profile amount at that site use | 27 AUD | 0 | 23 USD |
| Of those, at least one limit greater than 1 | 13 | 0 | 6 |
| Account and use-type groups with an intended primary after a non-primary in file order | 160 | 2 | 142 |
| Groups with multiple requested primaries | 3 | 0 | 0 |
| REUSE_PERSON rows with a different staged email, phone number or job title | 243 | 0 | 2,538 |
| NEW_PERSON site contact rows | 2 | 0 | 842 |
| Site-use IBY instrument rows | 48 | 0 | 548 |

Counts are exposures, not a forecast of failures. For example, an inline limit can be an inherited default, a contact difference can be normalization, and a primary conflict depends on existing EBS records. The review found no current site with a different non-null reuse ID from its source. That path still matters when open duplicates are resolved.

## Release blockers

### 1. Three SQL failures reproduced without installing either package

| Source | Reproduction and result | Required correction |
|---|---|---|
| A 1556–1569 | `standard_hash(to_blob(hextoraw('4142')), 'SHA256')` failed with ORA-00902 on APEXQ_AWS. The BLOB alone was two bytes. | Hash the actual final BLOB with `dbms_crypto.hash(l_blob, dbms_crypto.hash_sh256)`. GL_ACCOUNTS has a direct EXECUTE grant. The BLOB overload with algorithm 4 and the RAW control returned the same SHA-256 for the test bytes. Verify large-file bytes against the received file. [Oracle STANDARD_HASH](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqlrf/STANDARD_HASH.html) and [DBMS_CRYPTO](https://docs.oracle.com/en/database/oracle/oracle-database/26/arpls/DBMS_CRYPTO.html). |
| A 1747–1982 | All nine unqualified HZ, IBY and RA objects raised ORA-00942 over ADG. All nine equivalent `apps.<object>@adg` zero-row projections resolved. Only the optional BOLINF query is dynamic. | Qualify all nine static dependencies consistently with Phase 1. Test the full cursors in the approved environment. Catching a missing staging table cannot repair unresolved static SQL. |
| E 133–145 | DTRXI4 returned ORA-00904 on `GCCK.DETAIL_POSTING_ALLOWED_FLAG`. The column is absent from GL_CODE_COMBINATIONS_KFV. | Keep the KFV for concatenated segments and join GL_CODE_COMBINATIONS by code_combination_id for posting eligibility. The corrected zero-row projection resolved. Retain the COA, enabled and date checks. |

**Additional likely compile failure.** A 191–194 defines current_actor privately in the body and A 962, 2038 use it directly in SQL. An isolated read-only PL/SQL block with the equivalent private helper in a SELECT produced PLS-00231 on APEXQ_AWS. Evaluate the function into a PL/SQL local first and bind the local into both statements. This is a reduced reproduction, not a compilation of the package.

The three table entries above are failed SQL dependencies. No CREATE OR REPLACE was run to obtain a compiler error listing. The installer should stop on invalid objects and USER_ERRORS before registration or APEX import. SHOW ERRORS alone is informational (A 2048–2056, E 1588–1590).

### 2. The documented TCA module prerequisite is wrong for DTRXI4

R 11 names `HZ_CREATED_BY_MODULE`. The installed HZ_ACCOUNT_VALIDATE_V2PUB line 12999 and HZ_UTILITY_V2PUB line 3129 use **HZ_CREATED_BY_MODULES**. The plural type had 147 US rows and zero for `XXCR_ROLLOUT`. The singular type had zero rows. E 41 and the create paths supply that literal. Validate an approved active code on each target before the first business call. The existing VALIDATE pass does not check this prerequisite.

### 3. EBS accepts a rehearsal file and can bypass a failed validation

A 817–863 gates only CUTOVER on admin access and readiness. A 865–914 accepts PENDING rows from any same-project parent for a delta, including an untouched rehearsal. The run card always suggests IMPORT (A 740–758). E 235–295 ignores the exported mode, and E 1403, 1465 admit NEW even during IMPORT. A normal import after validation errors can process VALIDATED siblings while leaving failed rows behind. Each successful row commits at E 1447.

A steward can generate a rehearsal and an authorized EBS operator can mistakenly import it. **There is no direct EBS write path from Page 60.** The gap is enforcement at the separate EBS boundary. Restrict production imports to explicit, independently released batches. Rehearsals must be restricted to the approved nonproduction target. Require a completed, error-free validation of the identical payload before the first write. Bind approval to environment, project, revision, target, row set and digest. Require the same controls for production deltas. Make the run card mode-specific.

### 4. Readiness can be stale and the export is not a consistent approved revision

A 630–652 tests the absence of error, unacknowledged warning and open duplicate rows. No evidence that checks successfully completed for the current data is required. The live Phase 1 body updates the validation timestamp but only changes DRAFT to VALIDATED (XXCR_ROLLOUT_PKG 7901–7905). Checking the status string alone would be insufficient. The project is read once and the seven entity cursors open separately (A 828–850, 985–1525). An intervening save or catch-up can change later rows under the same header.

Record successful checks and finance disposition against the exact data version. Invalidate release on edits, remapping, duplicate resolution or refresh. Export a consistent approved snapshot and reject concurrent drift. Recheck actual entity counts and dependency closure before issuing the file.

### 5. The header counts records but does not authenticate the payload or enforce all OU boundaries

D 29–45 permits null metadata. E 266–295, 1411–1416 allow null target IDs on detail rows, do not reject source equal to target, and do not compare project, revision, mode, source or BSV across the batch. A same-count mixed file or replacement row can pass. E 133–145 checks COA but ignores target BSV, so a valid combination for the wrong company can pass. R 42 makes checksum comparison conditional.

Reject missing or inconsistent metadata, empty payloads, wrong target environment, source equal to target, sequence gaps and invalid parent links. Verify a separately controlled digest before loading and protect the validated staging set through import. Enforce the approved balancing segment using the actual COA configuration. Keep the existing MOAC check. The package lock serializes this processor, not SQL*Loader or other EBS clients.

## Data integrity and create-only behavior

### 6. The importer can attach children to the wrong account or address

E 313–353 matches account number first, falls back to source ID for EXTEND_OU, checks party status but does not require active account status or agreement with supplied customer and party IDs. A NEW_ACCT number collision becomes SKIPPED_EXISTS and the account becomes usable by child passes. A 1015–1025 even defaults a missing new number to the source number. Fail on collisions unless durable evidence proves this is a replay of the same creation. Require the approved active account and party. Never infer equivalence from similar names or consolidate MACHINES and AFTERMARKET streams.

The live XXCR_ROLLOUT_PKG 7520–7535 stores the survivor in `tgt_reuse_party_site_id` and `tgt_reuse_location_id`. A 1086–1092, 1123–1126 emits the original IDs and E 413–424 consumes the original party site. A duplicate resolved to another address can therefore be undone at load time. Carry the approved effective IDs separately from source lineage, validate ownership and reconcile the chosen site.

E 439–455 matches new addresses by party, country, address1, city and postcode. E 498–507 writes additional address lines and regional fields. One existing suite can be mistaken for another. Use a stable reference or a full normalized comparison and reject any conflicting match.

### 7. Credit limits can disappear or be replaced by defaults

The most immediate financial risk is at **BILL_TO**. A 1208–1210 emits limits inline, but E 673–776 creates a profile without amounts and only E 807–881 processes amounts, from separate PROF_AMT records. The 50 rows above have no such included record. Reconciliation checks neither inline limits nor the existence of the intended site-use profile. Resolve each exception with Finance before export. Explicitly classify inherited defaults versus intended OU-specific limits. Require exactly one authoritative amount per approved level and currency, or an explicit approved exclusion. Never copy a global placeholder blindly.

For NEW_ACCT, E 381 requests profile class amounts. E 845–852 treats any existing currency as success, even if its limits differ. The [Oracle TCA account API](https://docs.oracle.com/cd/E26401_01/doc.122/e48943/T358453T358465.htm) documents the default copying behavior. Disable automatic amounts where explicit rows govern, or compare the intended values and block conflicts. Preflight currency, profile activity, limit relationships, hold flags and thresholds. Compare actual numeric amounts and the exact BILL_TO ID after import.

### 8. Processing order can create the wrong primary and commit it

A 1144–1147 and E 1465–1468 put BILL_TO first, then use staging order. E 703–721 checks the live primary only. With no existing primary, an N row followed by Y can pass validation. Oracle can promote the first row, then the importer's own protection rejects the intended primary. The first creation remains committed. The counts above use the export sort and group by project, staged customer and use type. Project 1 includes 67 BILL_TO and 93 SHIP_TO such groups.

Validate all projected primaries per actual account, target OU and type, including existing active rows. Preserve BILL_TO dependencies and order the intended primary first within each group. Reject conflicting requests before writes. Verify all resulting flags. See DTRXI4 HZ_CUST_ACCOUNT_SITE_V2PUB 1394–1411 and [Oracle site-use rules](https://docs.oracle.com/cd/E26401_01/doc.122/e48943/T358453T358466.htm).

### 9. Contact reuse ignores some edits and new contacts can be duplicated

Live XXCR_ROLLOUT_PKG 6600–6605 classifies primarily by person ID and names. E 959–991 reuses the relationship and can return before checking responsibilities. Email, phone and job creation only occur on the new-person branch (E 992–1051). The 2,781 reuse rows with field differences need classification. Report unsupported differences as exceptions. Do not silently update a shared person or create duplicates merely to apply corrections.

For NEW_PERSON, E 992–1073 creates a person and relationship without a durable cross-batch key. A regenerated batch can repeat successful creations. Preserve source-to-target mapping, including created person, relationship, role and contact point IDs. Compare actual responsibilities and exact site membership before accepting reuse.

### 10. API names alone cannot prove the create-only boundary

The manual file exchange preserves APEX isolation. The loader also protects several shared account-level branches and checks primary conflicts. However, the installed APIs have additional effects.

- DTRXI4 HZ_CUST_ACCOUNT_SITE_V2PUB 1352–1360 calls the routine that clears a prior primary for an explicit Y. The loader's precheck is valuable, but another session can change the target after that check. The contact-role case is different. The [Oracle customer role guide](https://docs.oracle.com/cd/E26401_01/doc.122/e48943/T358453T358467.htm) describes adding a contact party site. On DTRXI4 the apparent call at HZ_CUST_ACCOUNT_ROLE_V2PUB 234 sits inside a block comment beginning at 184, marked removed. Do not count it as an observed write on this release.
- E 1320–1383 checks existing IBY assignments and supplies a priority. DTRXI4 IBY_FNDCPT_SETUP_PUB 1410–1423, 1472–1490 and 1499–1534 contains both priority shifting and an update branch. The precheck reduces risk, but its result can become stale. E 1548–1553 cannot serialize independent EBS writers. No actual overwrite was tested or observed.
- An existing instrument must be owned by the target party (E 1291–1317). NEW_ACCT creates a new party, whose ID is unavailable in VALIDATE. A 1452–1468 still admits these rows. Reject incompatible assignments before cutover or route them to separately authorized Treasury setup. Do not weaken the ownership check.

Define allowed creations and unavoidable Oracle-maintained effects. Block paths that could modify existing protected records. In a controlled test, compare source OU, shared party, primary flags, assignments, priority, WHO and object-version fields before and after each relevant scenario. Exclude any path that cannot meet the create-only rule.

### 11. Existing rows can be counted as success despite different values

E 459–474 returns for an existing account site, E 678–700 accepts the site use by key, and E 1175–1185 accepts an active relationship without comparing relationship type, billing, shipping or reciprocal flags. E 1265–1268 accepts an existing method without checking the requested primary setting. A 1026 exports customer tax reference but E 365–375 does not map it to the new organization. E 544 and 736 silently shorten ECE and site-use tax references.

Define an explicit mapping for every approved field, including intentional exclusions. For a create-only conversion, a differing pre-existing record is a conflict requiring review. Reserve SKIPPED_EXISTS for verified equivalents with the exact IDs. Reject overlength values before transfer.

## Reconciliation, retry and operations

### 12. Page 60 can report success for the wrong environment or the wrong data

The runbook targets several instances. A 1683–1996 always reads the PTRXI link, even when the file went to DTRXI4. Stage A joins only batch and sequence. A missing table falls back to live-only evidence and a present table with zero matching rows still sets STG_AND_LIVE_EBS. Stage B can promote any state except EBS_ERROR. A 2020–2024 requires no evidence of an IMPORT request. An existing account by itself can satisfy a customer-only rehearsal before it has even been uploaded.

| Entity | Current evidence | Missing proof |
|---|---|---|
| Customer and site | A 1735–1789 accepts number or alternative site identifiers | Exact intended active account, party and resolved site, including new address versus original site |
| Site use and credit | A 1793–1857 uses account, location, use or currency | Exact parent and profile IDs, primary, linked BILL_TO, commercial defaults, GL, DFFs and actual limits |
| Contact | A 1861–1892 groups by account and relationship party | Exact site, role, responsibilities and approved values. A role on site A can satisfy site B. |
| Relationship | A 1896–1923 checks the active pair | Correct relationship flags and type |
| Payment | A 1927–1995 omits IBY effective dates and matches any receipt method at the location | Exact active instrument or requested receipt method, payer, level, flow and priority. The requested receipt method is absent from the line table (A 78–106). |

Pin the environment to the batch. Use a separately approved read-only source for that environment, or return a controlled EBS result file. Keep live-only checks diagnostic. Require a matching manifest, request, final per-row outcome, target IDs and field comparisons before green status. Store discrepancies and history. Treat replication delay as pending until an agreed checkpoint.

### 13. Retry status and identity break across batches

A 1712–1718 maps LOADED and SKIPPED_EXISTS to STG_LOADED. A 1998–2004 changes only PENDING to MISSING_IN_EBS, so a loaded row that fails the live check stays pending and is omitted from delta selection (A 889). A NEW row can instead become missing immediately. P 520–522 hides STG_LOADED from Issues. A 1671–1680 clears prior results before the new check, so later staging cleanup can erase request IDs and errors from the display.

A 865–963 generates a fresh ID, reselects current staging and starts a new sequence. R 62–65 describes replacing original keys by hand. Re-keying breaks the original hash and evidence. Parent lookup is batch-local (E 82–100). When a new account succeeded but an account-level child failed, the fresh parent is now SKIPPED_EXISTS. E 51–54, 817–820, 954–957 and 1229–1232 then skip the failed child, potentially with no target ID. A changed or excluded source row can disappear from the delta.

Use same-batch retry only for unchanged payload after setup repair and renewed validation. For changed data, use a separately approved child batch with explicit original-line links and durable parent IDs. Resolve dependencies, including related customers and linked BILL_TO rows. Preserve prior evidence and roll the outcome back to the original batch. Do not authorize data-row deletion and hand editing as a routine retry mechanism.

### 14. A normal concurrent result does not guarantee completion

E 247, 1403, 1465, 1499–1501 and 1565–1568 allow an all-VALIDATED batch submitted as IMPORT with retry Y to select zero rows and return 0. VALIDATE itself writes and commits staging results (E 1438–1447). The header check detects count differences but each business row commits independently. The summary's “No Partial Loads” cannot be used as a recovery guarantee.

Report attempted, terminal, skipped, unresolved and failed rows by mode. Fail closed on unexpected no-op, incomplete import or interrupted processing. Retain immutable request-level history. A staging cleanup cannot reverse committed TCA or IBY records. R 69–73 needs a rehearsed entity-specific recovery decision, owners, supported corrective actions, ID manifest and stop criteria. Do not assume every creation can be deleted.

### 15. Page 60 can download a different batch than the dropdown shows

P 935–972 selects a batch. P 1238–1247 builds the run card and download URL at render time. The only click action at P 1162–1189 redirects to the cached URL. Changing from A to B without Refresh can download A while the selector says B. Worse, the first beforeHeader process replaces an invalid or out-of-project ID with the latest batch before the download process runs (P 1212–1270). This is a wrong-file hazard even when authorization succeeds.

Submit and authorize the selected ID at click time. Require exact active project membership and fail closed on stale links. Refresh the card, digest and line grid together. Show CUTOVER only to permitted users (P 889–890, 1061). Test two tabs, a project switch and an expired link in an authenticated session.

### 16. The file contains personal data and export evidence can be lost

A 1363–1374 carries named contacts, job data, emails and telephone numbers. Site addresses, tax references and credit data are present elsewhere. The absence of raw card and bank numbers does not justify the summary's line 166 claim of zero personal data exposure. A 1613–1635 permits full downloads by anyone who can view the project. D 206–214 grants both broad read roles when present. Both role names exist on DTRXI4. No specific download audit is visible in the retrieval procedure. A 30, 80–81 cascades deletions from the project. This is a stored snapshot with mutable evidence, not an independently retained audit record.

Use an explicit transfer entitlement, audit downloads and reconcile actions, limit sensitive logs and rejects, and prefer a narrow read-only result projection for ADG. Control retention and project deletion while evidence is required. Review the request group and file location controls before enabling either concurrent program. Restrict the input path to an approved staging location.

### 17. The transfer and installation still need operational proof

A 189, 297–315, 1556–1565 generates CRLF and AL32UTF8, while the control file lines 9–15 specify Oracle UTF8, APPEND and TRAILING NULLCOLS. Oracle distinguishes [AL32UTF8 and legacy UTF8](https://docs.oracle.com/en/database/oracle/oracle-database/19/nlspg/choosing-character-set.html). Test the actual client for supplementary characters, trailing carriage returns in field 120, decimal conventions and byte boundaries. Reject malformed or truncated rows before SQL*Loader. A complete row count can coexist with missing trailing fields. Compare the received digest, parsed values and rejects.

A 18–121, D 19–197 and ebs/04 lines 30–94, 99–219 guard largely by object or program name. Verify definitions, indexes, constraints, executable method, parameter order/defaults and value-set return values on rerun. Confirm R12.2 installation and file synchronization with the DBA. The README proposes a full application import from a local overlay. Compare with a fresh live export, confirm the exact components and retain a tested recovery path before any approved release. Do not overwrite unrelated live changes. The APEX SQL also uses ANSI joins and spacing outside this repository's EBS style guidance. Address this separately from correctness fixes.

## What would change the decision

| Stage | Required evidence before moving on |
|---|---|
| 1. Repair and prove build | Correct findings 1–2. Resolve remaining invalid references. Recheck all dependencies, approved lookup, grant scope and target identity. Following approval, compile both packages in isolated nonproduction, require VALID with no errors and verify the actual installed program definitions. |
| 2. Prove release enforcement | Reject a production rehearsal, unapproved child, stale revision, failed validation, changed payload, mixed project/OU, same source and target, invalid BSV, duplicate key, incomplete file and concurrent staging change **before any business write**. Verify VALIDATE only changes permitted control records. |
| 3. Prove conversion | Use a small authorized fixture covering all seven entities and both customer modes. Include a selected survivor, two suites, N then Y primary, duplicate primary, linked SHIP_TO, two currencies, conflicting defaults, reused and new contacts, reciprocal relationship, receipt method and IBY ownership failures. Compare actual IDs, fields and source/shared row versions. Resolve the 50 missing amount rows and classify contact differences for any selected project. |
| 4. Prove replay and recovery | Interrupt after a committed parent. Re-run the same approved file, regenerate a new batch, correct a failed child and simulate ADG delay. Require zero duplicate persons, no unintended updates, no false green status, linked original outcomes and documented recovery for committed records. Verify partial SQL*Loader cleanup separately. |
| 5. Prove Page 60 | Test each role, including a viewer and unauthorized project, with actual authenticated sessions. Verify batch selection, exact downloaded digest, current run card, project switch, reconciliation and retry against the **same** EBS instance. Check performance with representative counts and verify retained evidence after cleanup. |
| 6. Production decision | Recheck the selected project's approved revision, exceptions and target data. Require business, Finance, security and DBA acceptance of the actual scope and recovery procedure. No production write or deployment is recommended by this review. |

**Suggested sequence.** Fix the database dependencies first. Then implement the EBS release gate, stable identity, exact reconciliation and retry rules together. Reassess the data only after those rules are in place. Keep the system unable to initiate EBS writes from APEX.

## Reproducibility

The main source fingerprints below are SHA-256 hashes of the files reviewed. No test used a real customer file or returned personal details in this report.

| Source | SHA-256 |
|---|---|
| A | `d6d0123d591272b9e4494a36a73d7256033edeedd0fa4a8121dd34ad25d539d3` |
| E | `d95cd4dcf80ebb5aeb91df1739c821d23f5f27ed6968e75d0bbda161264d677b` |
| P | `ee2d77db8ac2a37913f13fe8d41f8e74c305d790f23aa96fe98d8154f4ec8085` |
| D | `a92a7991bfc8966cbaf1b2eb042b5e45d9329239989a5817c7b2acd4b0e4b6c6` |
| ebs/02 | `45561c1b8546017b56d0d9c13956e762ae0e1a0245dafcb4694de0a529bfe370` |
| ebs/04 | `0cd34ad2cef20581c0ff0255e293e80be4731d21e27d89bb1d9f430f6143cd2a` |

**Validation limits.** No direct TTRXI or primary PTRXI session, no executed deployment scripts, no native SQL*Loader file test, no request submission, no authenticated Page 60 rendering, no performance or recovery rehearsal, and no end-to-end business writes. Live checks used the saved APEXQ_AWS and DTRXI4 connections and the existing read-only ADG route. The review does not certify target grants, organizational access under a particular responsibility, or protection against all API side effects.

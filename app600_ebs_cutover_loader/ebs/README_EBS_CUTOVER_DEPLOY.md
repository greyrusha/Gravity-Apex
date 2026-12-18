# Oracle EBS R12.2 Customer OU Rollout Loader — Deployment & Operator Runbook

This Oracle EBS R12.2 (Oracle Database 19c) kit consumes the cutover export from Oracle APEX App 600 (`CUST-ROLLOUT`) Page 60. App 600 exports an LF-only UTF-8 `.dat` file with exactly 120 tab-delimited input columns. EBS stages the file with SQL*Loader and creates entities through the concurrent processor.

The processor supports `EXTEND_OU` only. It verifies and reuses an active customer account and party, then creates the missing Target OU records through EBS public APIs under the selected responsibility. Profile amounts (`PROF_AMT`) and AR receipt methods (`AR_RECEIPT_METHOD`) require a Target OU `BILL_TO` site-use parent; IBY instruments (`IBY_INSTRUMENT`) support any active Target OU site-use parent (`BILL_TO`, `SHIP_TO`, etc.); and contacts require a Target OU account-site parent. The processor rejects projected primary conflicts and a first address that would change an existing party's identifying address. IBY assignments use append-only priorities to preserve existing assignments.

---

## Deploy on EBS

Confirm the target EBS environment, registered BOLINF schema and XBOL application, OU access for the Receivables responsibility, the four configured FND value sets and APPS access to `DBMS_LOCK`.

1. As APPS, seed `XXCR_ROLLOUT` for the installed EBS languages under `HZ_CREATED_BY_MODULES`. The script verifies that the value is active in `AR_LOOKUPS`.
   ```sql
   @ebs/00_apps_seed_hz_created_by_module.sql
   ```
2. Deploy the control file through the site's R12.2 application-tier process and include it in run/patch filesystem synchronization (required for EBS Concurrent Manager `XXCR_EBS_CUST_LOAD_LDR` execution; for non-production `TTRXI` dress rehearsals without Linux app-tier access, local `sqlldr` can run `ebs/02_xxcr_ebs_cust_load.ctl` directly against `TTRXI`).
   ```bash
   cp ebs/02_xxcr_ebs_cust_load.ctl "$XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl"
   chmod 644 "$XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl"
   ```
3. Use an authorized installer (`APPS` with `BOLINF.APPS_DDL` or `BOLINF`) to create the BOLINF staging table and indexes, grant access and create the APPS synonym.
   ```sql
   @ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql
   ```
   - When run as `APPS`, `01` issues the `BOLINF` table grants via `BOLINF.APPS_DDL.APPS_DDL` (grants `SELECT, INSERT, UPDATE, DELETE` to `APPS`, plus `SELECT` to `APPS_READ_ROLE`, `TMS_ADG_ROLE`, and `APPSREAD` where those roles/users exist) and creates the `APPS.XXCR_EBS_CUST_LOAD_STG` synonym. The post-DDL assertion checks for 127 columns, all three staging indexes and the APPS synonym.
4. As APPS, compile the processor.
   ```sql
   @ebs/03_apps_xxcr_ebs_cust_load_pkg.sql
   ```
   - The script fails if `USER_ERRORS` contains a compile error. Verify the specification and body are `VALID`. Includes Target-OU pre-existence checks (including blocking duplicate `site_use_code` on the same Party Site under a different `location_code`). Compare the positional `HZ_PAYMENT_METHOD_PUB.CREATE_PAYMENT_METHOD` call with the installed package specification (verified matching on `TTRXI`).
5. As APPS, register the programs.
   ```sql
   @ebs/04_xbol_fnd_conc_prog_reg.sql
   ```
   - Registers `XXCR_EBS_CUST_LOAD_LDR` (SQL*Loader) and `XXCR_EBS_CUST_ROLLOUT_IMP` (PL/SQL) under application `XBOL`. Each program is incompatible with itself and with the other program across conflict domains. The script attaches both programs to both `'Receivables All'` and `'AR Customer Master Group'` under `AR` and corrects the retry default on an existing registration.
   - Compile the two SRS parameter flexfields through the EBS flexfield compilation workflow (`fdfcmp`). Verify executable definitions, parameter order and defaults in the Concurrent Programs and Submit Requests forms, including the `Retry Errors Only` default of `No`.

**Live Deployment Status (2026-12-17):** Database scripts `00`, `01`, `03`, and `04` are **deployed and live-verified on non-production `TTRXI`** (`AR_LOOKUPS` active `XXCR_ROLLOUT`, `BOLINF.XXCR_EBS_CUST_LOAD_STG` 127 cols / 3 valid indexes / `APPS` synonym & grants, `APPS.XXCR_EBS_CUST_LOAD_PKG` 2/2 `VALID` / 0 errors, both concurrent programs enabled and attached to `'Receivables All'` & `'AR Customer Master Group'`, cross-link `@tms` verified readable from `APEXQ_AWS`). `DTRXI4` and `PTRXI` remain undeployed. The control file uses Oracle legacy `UTF8` as requested; test representative multilingual data and any supplementary characters on SQL*Loader during the `TTRXI` dress rehearsal.

---

## Run a cutover batch

1. Export the `.dat` from App 600 Page 60 for the approved project and Target OU. Record the batch ID, target EBS environment, Target OU ID, snapshot revision and expected data row count. The first file line is the physical column heading. The logical `HEADER` is the record at sequence 0. Its `action_mode` carries `TTRXI`, `DTRXI4` or `PTRXI`. The processor requires this value to match the database name portion of `GLOBAL_NAME`. `PTRXI` rejects `IMPORT` for a `DRY_RUN` export. Keep tabs and line breaks out of field values.
2. Transfer the unchanged bytes with SFTP to a restricted EBS staging directory readable by the concurrent manager. If an export checksum is available, compare it with `sha256sum` on the application tier.
3. Load the staging table with `XXCR_EBS_CUST_LOAD_LDR`.
   - Submit **XXCR EBS Customer Rollout Staging Loader** with `Data File Path = <full path to .dat>`.
   - Confirm Normal completion, zero bad or discarded rows, and the expected payload row count. `APPEND` can leave rows in staging after a loader error.
4. Submit **XXCR EBS Customer OU Rollout Import** (`XXCR_EBS_CUST_ROLLOUT_IMP`) for validation.
     - `Batch ID` = `<BATCH_ID>`
     - `Target Operating Unit ID` = `<TARGET_ORG_ID>`
     - `Run Mode` = `VALIDATE`
     - `Retry Errors Only` = `No` (`N`)
   - `VALIDATE` checks the header scope, detail count, contiguous sequence and projected primary conflicts before processing any detail rows. Unless the header is already `LOADED`, it immediately marks `HEADER.load_status = 'VALIDATING'` before detail passes so an interrupted validation cannot leave a stale `VALIDATED` header. It records staging results without creating EBS business records. Review the concurrent output and fix any errors before import. The header reaches `VALIDATED` only after every detail row has cleared `NEW` and `ERROR` (otherwise it ends in `ERROR`).
5. Submit the same program for import after `VALIDATE` succeeds. Normal import requires a `VALIDATED` header and zero `NEW` or `ERROR` detail rows. It processes `VALIDATED` rows only. Keep the staging, validation and import request IDs.
     - `Batch ID` = `<BATCH_ID>`
     - `Target Operating Unit ID` = `<TARGET_ORG_ID>`
     - `Run Mode` = `IMPORT`
     - `Retry Errors Only` = `No` (`N`)
   - The processor handles `CUSTOMER`, `SITE`, `SITE_USE`, `PROF_AMT`, `CONTACT`, `ACCT_RELATE` and `PAYMENT_INSTR` in order. Within `SITE_USE`, it processes `BILL_TO` first and primary rows first within each group. Each row commits independently. The header reaches `LOADED` when no `NEW`, `VALIDATED` or `ERROR` details remain. A partial import keeps the header `VALIDATED` and returns Warning.
6. Run Reconciliation in App 600 Page 60. Compare expected rows with `LOADED`, `SKIPPED_EXISTS` and `ERROR`. Confirm reused entities, parent IDs and Target OU results. Allow for replication lag if reconciliation reads through ADG.

## Retry failed rows

- **EBS setup correction.** Fix the setup and reuse the staged batch and Target OU. Before processing detail rows, any non-`LOADED` `VALIDATE` run transitions `HEADER.load_status` to `'VALIDATING'`; any `VALIDATE` run with `> 0` failed or pending detail rows ends with `HEADER.load_status = 'ERROR'` (`retcode = 1`), blocking both normal and retry `IMPORT` until a clean `VALIDATE` transitions `HEADER.load_status` to `'VALIDATED'`. If validation recorded detail errors, rerun `VALIDATE` with `Retry Errors Only = Yes (Y)`. If validation stopped before processing the detail rows, rerun `VALIDATE` with `Retry Errors Only = No (N)`. After the header reaches `VALIDATED`, run normal `IMPORT` with `Retry Errors Only = No (N)`. Retry import (`IMPORT` with `Retry Errors Only = Yes (Y)`) requires a `VALIDATED` header (set by a prior clean `VALIDATE`, then preserved by a partial or interrupted `IMPORT`), zero `NEW` details and at least one `ERROR` or unprocessed `VALIDATED` detail; it processes both `ERROR` rows and any stranded `VALIDATED` rows in one run. Reconcile the batch in App 600.
- **Excel data correction.** Correct the failed data in App 600. If the parent batch only ran `VALIDATE` (leaving mixed `STG_VALIDATED` and `EBS_ERROR` lines), export and load a **fresh full batch** (`DRY_RUN` or `CUTOVER`) because `DELTA_RETRY` requires all parent batch lines to be reconciled to terminal post-`IMPORT` states (`VERIFIED_IN_EBS`, `EBS_ERROR`, `MISSING_IN_EBS`, or `VALUE_MISMATCH`). After a partial `IMPORT` has been reconciled to terminal states, export a child `DELTA_RETRY` batch with a new batch ID, load the complete child file with its own sequence-zero `HEADER` and required ancestors, validate and import that child using the normal run sequence (`Retry Errors Only = No (N)`), and reconcile the child against the original batch in App 600.

---

## Rollback and cleanup

- After a partial SQL*Loader run, archive the loader output and staged evidence. Once the DBA confirms that no import ran for that batch, delete staging rows for that batch ID only and reload its complete file. For a `DELTA_RETRY` load, use the child batch ID for that recovery.
- Import commits each processed row. To reverse approved EBS creations, stop submissions, reconcile the batch, retain the successfully created IDs and request evidence, and have the EBS functional team reverse the affected creations through supported forms or APIs in dependency order. A staging cleanup leaves the EBS entities in place.
- To remove the kit from service, disable both programs and remove their request-group assignments. Restore any prior registered definitions or control file through the release process. Archive reconciled batch evidence before purging its staging rows and disposing of transferred files, loader logs and reject files under the site's retention policy.

Oracle documents the concurrent manager's data file argument and the registration APIs in its EBS Developer's Guide. [Concurrent processing and SQL*Loader](https://docs.oracle.com/cd/E26401_01/doc.122/e22961/T302934T458254.htm) · [FND_PROGRAM registration APIs](https://docs.oracle.com/cd/E26401_01/doc.122/e22961/T302934T458258.htm)

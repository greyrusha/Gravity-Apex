# Technical Challenge to Ergo 1.0 — App 600 Phase 2 `v2` Review

**Date:** 2026-12-16  
**Target Review:** [Ergo_App_600_Phase2_v2_Review_2026-12-16.md](Ergo_App_600_Phase2_v2_Review_2026-12-16.md) (`254` lines)  
**Verification Basis:** Direct inspection of the exact `v2` source files (matching all 13 §2 SHA-256 digests), parent App 600 SQL scripts (`C:\Dev\Gravity-Apex\sql\`), and live read-only `DTRXI4` (`19.32.0.0.0` / EBS `R12.2.6`) dictionary verification.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for Ergo 1.0

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Ergo_v2_Review_2026-12-16.md` in full and respond strictly to the 8 technical challenges (`CH-ERGO-01` through `CH-ERGO-08`) against your Round 2 review (`Ergo_App_600_Phase2_v2_Review_2026-12-16.md`).

Rules:
1. Re-open and verify the exact cited lines in `sql/26_xxcr_phase2_cutover_recon.sql` (`740-795`, `835-843`), `C:\Dev\Gravity-Apex\sql\06_xxcr_api_completeness_tier1_tier2.sql` (`127, 178, 227`), `C:\Dev\Gravity-Apex\sql\14_xxcr_sec_role_cap.sql` (`262-268`), `sql/02_xxcr_packages.sql` (`1033-1072`, `7831-7958`, `11249-12010`), `ebs/02_xxcr_ebs_cust_load.ctl` (`15`), and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` (`392-451`).
2. Read-only only: if you have DB access, run `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read other models' review or challenge files.
3. For EVERY challenge (`CH-ERGO-01` through `CH-ERGO-08`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming you withdraw the claim/fix so it will not be re-raised in Round 3), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim source lines or live `SELECT` output disproving the challenge — no speculation or hand-waving).
4. Acknowledge newly locked owner decisions `D-05` and `D-06` in Section 3 below as fixed requirements for `v2.1`.
5. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Ergo_v2_Challenge_Response_2026-12-16.md`.
```

---

## 1. Confirmed Valid Catches Accepted from Ergo 1.0

Before challenging false or overstated claims, we cleanly accept Ergo's confirmed technical catches (which will be fixed in `v2.1`):

- **`B-01` [Blocker]:** `CUSTOMER` `src_ebs_id_1` (`cust_account_id`) and `src_ebs_id_2` (`party_id`) are swapped between `sql/26:1372-1373` and `ebs/03:489-490`.
- **`B-03` [Blocker]:** `GL_ACCOUNTS` lacks direct `EXECUTE` on `SYS.DBMS_FLASHBACK` on `APEXQ_AWS` (`ORA-00904` / `PLS-00201`).
- **`N-01`, `N-02`, `N-23`, `N-28` [High/Low]:** Shared OU/LOV caches lack a `db_link_name` key, and Page 1 can mutate `db_link_name` / scope before a failed extract leaves old-instance staging under the new link.
- **`N-05` [High]:** `ACCT_RELATE` stores `cust_account_id` in `ebs_primary_id` (`ebs/03:1425, 1474`) instead of `x_cust_acct_relate_id`, and omits `relationship_type` / `customer_reciprocal_flag` comparisons.
- **`N-06`, `N-08`, `N-09`, `N-11`, `N-15`, `N-17`, `N-18` [High/Medium]:** Tightening reconciliation parent/value checks, preserving `SUPERSEDED`, requiring a matching `HEADER` `batch_uuid`, clearing stale evidence on reset, adding `status = 'A'` in `ebs/03` `profile_id`, and mapping `VALIDATED -> STG_VALIDATED`.
- **`N-10` [High]:** Passing `P0_PROJECT_ID` alongside `P60_BATCH_ID` in Page 60's download redirect URL.

---

## 2. Fact-Checked Challenges (`8` Refuted / Partially Refuted Claims)

### `CH-ERGO-01` — REFUTED (100% False Code & Schema Claims): `N-04` [High]
- **Ergo's Claim (`Ergo:103-106`):**
  > *"`sql/26:820-843` selects `val_status` from `xxcr_stg_profile_amts`, `xxcr_stg_acct_relates`, and `xxcr_stg_payment_instr`; live `ALL_TAB_COLUMNS` shows those three tables have no `VAL_STATUS`. `sql/02:8200-8304` also uses `pa.include_yn`/`pmt.include_yn` in rollups, but `sql/06:122-249` defines no `INCLUDE_YN` for these tables. `read_readiness` will raise `ORA-00904` on the `UNION ALL` at `sql/26:835-842`... Live `APEXQ_AWS` confirms the columns are absent."*
- **Hard Source & Schema Proof (Both Halves Are False):**
  1. **`val_status` is NEVER selected from those three tables.** Look verbatim at `sql/26_xxcr_phase2_cutover_recon.sql:835-843`:
     ```sql
        select max(pa.updated_at),null,null
          from xxcr_stg_profile_amts as of scn p_scn pa where pa.project_id=p_project_id
        union all
        select max(ar.updated_at),null,null
          from xxcr_stg_acct_relates as of scn p_scn ar where ar.project_id=p_project_id
        union all
        select max(pm.updated_at),null,null
          from xxcr_stg_payment_instr as of scn p_scn pm where pm.project_id=p_project_id
     ```
     Lines `835–842` deliberately project `null, null` for `include_yn` and `val_status` specifically because those three child tables do not carry `val_status`.
  2. **`include_yn` IS defined on all three tables.** In `C:\Dev\Gravity-Apex\sql\06_xxcr_api_completeness_tier1_tier2.sql`:
     - `xxcr_stg_profile_amts` (`line 127`): `include_yn varchar2(1) default 'Y' not null`
     - `xxcr_stg_acct_relates` (`line 178`): `include_yn varchar2(1) default 'Y' not null`
     - `xxcr_stg_payment_instr` (`line 227`): `include_yn varchar2(1) default 'Y' not null`
     *(Independently verified against live `APEXQ_AWS` `USER_TAB_COLUMNS` by Opus 5.5 line 261 and GPT-6.)*
- **Verdict:** **Drop `N-04` completely.** Zero `ORA-00904` exists at `sql/26:835-842` or `sql/02:8200-8304`.

---

### `CH-ERGO-02` — REFUTED (100% Misread SQL Predicates): `N-14` [High]
- **Ergo's Claim (`Ergo:153-156`):**
  > *"`sql/26:740-749`, `:751-795` (site uses/profile amounts/payment do not filter `su.include_yn='Y'` for the parent site use in the same way as export); export at `:1503-1515`, `:1619-1629`, `:1850-1859` does require parent `su.include_yn='Y'`. Failure mechanism: a child of an excluded site use is still counted in readiness but not exported."*
- **Hard Source Proof (`sql/26_xxcr_phase2_cutover_recon.sql:740-795`):**
  - `site_use_cnt` (`lines 740–749`):
    ```sql
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and s.include_yn = 'Y'
       and c.include_yn = 'Y'
       and c.action_code = 'EXTEND_OU';
    ```
  - `prof_amt_cnt` (`lines 751–762`):
    ```sql
     where pa.project_id = p_project_id
       and pa.include_yn = 'Y'
       and c.include_yn = 'Y'
       and c.action_code = 'EXTEND_OU'
       and su.include_yn = 'Y'
       and s.include_yn = 'Y';
    ```
  - `pmt_cnt` (`lines 784–795`):
    ```sql
     where pm.project_id = p_project_id
       and pm.include_yn = 'Y'
       and c.include_yn = 'Y'
       and c.action_code = 'EXTEND_OU'
       and su.include_yn = 'Y'
       and s.include_yn = 'Y';
    ```
  Every single predicate Ergo claimed was absent sits verbatim at lines `746–747`, `761–762`, and `794–795`, matching the export loops `1:1`.
- **Verdict:** **Drop `N-14` completely.**

---

### `CH-ERGO-03` — REFUTED AS BLOCKER (Violates Locked `D-01` & EBS IBY/AR Data Model): `B-02` [Blocker]
- **Ergo's Claim (`Ergo:71-75`):**
  > *"B-02 — Included ACCOUNT-level payment instruments are silently omitted... Minimal lean fix: fail readiness/export with a clear `UNSUPPORTED ACCOUNT-LEVEL PAYMENT_INSTR` blocker for `include_yn='Y' AND stg_site_use_id IS NULL`, or implement account-level assignment end-to-end."*
- **Hard Scope, Code & Functional Proof:**
  1. **Violates Locked Owner Decision `D-01` (Brief §1 Rule 4 & §3):** `D-01` explicitly locked that *"All account-level (`site_use_id IS NULL` / `cust_acct_site_id IS NULL`) `PROF_AMT`, `CONTACT`, and `PAYMENT_INSTR` rows are intentionally excluded."*
  2. **No Readiness vs. Export Discrepancy:** Both `read_readiness` (`sql/26:788`) and `generate_export_batch` (`sql/26:1852`) use the exact same `INNER JOIN xxcr_stg_site_uses`, so nothing counted in readiness is dropped during export.
  3. **EBS Functional Reality (Proposed Fix Would Break Valid Rollouts):** In Oracle EBS `EXTEND_OU`, an account-level payment assignment (`ORG_ID IS NULL`, `SITE_USE_ID IS NULL`) is already globally attached to the shared `HZ_CUST_ACCOUNTS` record across all Operating Units — there is no Target-OU record to create. Turning a pre-existing global account-level row extracted in Phase 1 into a hard Phase 2 cutover blocker (as Ergo proposes) would falsely block valid `EXTEND_OU` rollouts. Filtering `site_use_id IS NOT NULL` in Phase 1 extract/workbook (`sql/02:5944, 5962`) is a clean 2-line Low/Medium UX cleanup, **not** a Phase 2 Blocker.
- **Verdict:** **Refute Blocker severity and reject the fail-closed cutover-blocker fix.** Reclassify as a minor Phase 1 extract filter cleanup (`site_use_id IS NOT NULL`).

---

### `CH-ERGO-04` — REFUTED ON FAILURE MECHANISM & SEVERITY: `B-04` [Blocker]
- **Ergo's Claim (`Ergo:81-84`):**
  > *"In a comma-decimal session, `1234.56` can parse as `123456` or fail; with `TRAILING NULLCOLS` and a field shift/bad field, the row can be rejected or values can land in the wrong columns. This is a data-corruption/availability blocker for the wire contract."*
- **Hard SQL\*Loader & EBS Environment Proof (3 Distinct Technical Errors):**
  1. **Column Shifting Is Impossible in Tab-Delimited SQL\*Loader:** `ebs/02_xxcr_ebs_cust_load.ctl:15` declares `FIELDS TERMINATED BY X'09'`. SQL\*Loader tokenizes all 120 fields on `0x09` byte boundaries *before* converting `DECIMAL EXTERNAL` values. Neither `.` nor `,` nor `TRAILING NULLCOLS` can ever shift a value into another column.
  2. **Silent `100×` Parsing (`1234.56 -> 123456`) Does Not Happen with `DECIMAL EXTERNAL`:** SQL\*Loader `DECIMAL EXTERNAL` does **not** strip group/thousands separators; it accepts only optional sign, digits, one session radix character, and optional exponent. Under a comma-decimal `NLS_NUMERIC_CHARACTERS = ',.'`, `'1234.56'` fails immediately with `ORA-01722: invalid number`, and `OPTIONS (SKIP=1, ERRORS=0)` aborts the entire load cleanly with `0` rows committed.
  3. **Live EBS NLS Context:** Live `DTRXI4` (`NLS_DATABASE_PARAMETERS` / `NLS_SESSION_PARAMETERS`) runs `NLS_LANGUAGE = AMERICAN`, `NLS_TERRITORY = AMERICA`, `NLS_NUMERIC_CHARACTERS = '.,'`.
- **Verdict:** **Refute Blocker / data-corruption claim.** Adding explicit `NLS_NUMERIC_CHARACTERS = '.,'` conversion expressions in `ebs/02` is a good Low/Medium defensive hardening for non-US concurrent request territories, not a file-corrupting Blocker.

---

### `CH-ERGO-05` — PARTIALLY REFUTED (Staging Edits DO Advance `updated_at`): `N-03` & `C-11` [High]
- **Ergo's Claim (`Ergo:54, 98-101`):**
  > *"user edits to customers, sites, site uses, and contacts advance `user_updated_at`, while `read_readiness` only reads `updated_at` (`sql/16:181-446`)."*
- **Hard Source Proof:**
  - Page 10 has **zero** editable Interactive Grid DML processes (a fact Ergo itself acknowledges in `N-27:224` and independently verified by GPT-6 line 33 and Opus 5.5 line 73 & 275).
  - Under locked `D-02`, all user edits enter through `process_excel_upload` (`sql/02:11249, 11384, 11615, 11745, 11833, 11921, 12010`) and `resolve_duplicate` (`sql/02:7831, 7838, 7845, 7852, 7878, 7890, 7896, 7902, 7908, 7958`) — **every single one of which explicitly executes `updated_at = systimestamp`**.
- **Verdict:** **Refute the BIU-trigger / `user_updated_at` staging-edit claim.** Accept only the second half of `N-03` (invalidating validation/duplicate freshness when `xxcr_projects` scope or `db_link_name` changes).

---

### `CH-ERGO-06` — REFUTED (Proposed Fix Breaks Retry Preflight): `N-16` & `C-14` [Medium]
- **Ergo's Claim (`Ergo:55, 165-169`):**
  > *"Primary preflight includes rows that will never be imported (`ebs/03:401-451`)... a stale `ERROR` row or an excluded-looking row with `primary_flag='Y'` can trigger the batch-wide 'more than one primary' failure even though a normal import would process only `VALIDATED` rows. Minimal lean fix: filter preflight to rows eligible for the current run mode."*
- **Hard Source Proof:**
  1. Excluded rows (`include_yn = 'N'`) are **never exported** into `.dat` (`sql/26`), so no "excluded-looking row" can ever exist in `BOLINF.XXCR_EBS_CUST_LOAD_STG`.
  2. Normal `IMPORT` (`Retry = No`) **already aborts at `ebs/03:393`** before line `401` if *any* row in the batch is in `ERROR`.
  3. Filtering preflight only to `ERROR` rows during `Retry = Yes` (Ergo's proposed fix) would introduce a **real defect**: a retried `ERROR` row with `primary_flag = 'Y'` would fail to detect a duplicate `primary_flag = 'Y'` on an unimported `VALIDATED` sibling in the same batch!
- **Verdict:** **Drop `N-16`.** Batch-wide `seq_no > 0` primary-conflict preflight is mathematically required.

---

### `CH-ERGO-07` — REFUTED (Proposes Invalid PL/SQL `BOOLEAN` Call in SQL LOV): `N-20` [Medium]
- **Ergo's Claim (`Ergo:185-189`):**
  > *"`p00060:915-931` uses `effective_role='ROLLOUT_ADMIN'`; server uses `can_admin_project`... the UI can offer CUTOVER when the server will reject it (`can_access_app` failure)... Minimal lean fix: use the same `can_admin_project` ... in the LOV."*
- **Hard Source Proof (`C:\Dev\Gravity-Apex\sql\14_xxcr_sec_role_cap.sql:262-268`):**
  - `xxcr_security_pkg.can_admin_project` returns a PL/SQL **`BOOLEAN`** — it cannot be compared `= 'Y'` in an APEX SQL LOV query.
  - Its exact body is `return can_access_app and l_proj_id is not null and effective_role(l_proj_id, current_app_user) = 'ROLLOUT_ADMIN';`. Because App 600 enforces `can_access_app` at the application level before Page 60 ever renders, `effective_role(p.project_id, :APP_USER) = 'ROLLOUT_ADMIN'` at `p00060:926` is **100% equivalent** for global admins and project admins alike (independently confirmed by GPT-6 line 33 and Opus 5.5 line 277).
- **Verdict:** **Refute `can_admin_project` LOV parity claim.** (Resetting `:P60_EXPORT_MODE := 'DRY_RUN'` on project switch is a harmless minor UX tidy-up.)

---

### `CH-ERGO-08` — REFUTED (Catastrophic `1,000×` Fix on `parse_num_clean` & Wrong Page Citation): `N-29` [Low] & `N-24` [Medium]
- **Ergo's Claims (`Ergo:205-208, 232-235`):**
  1. **`N-29` (`sql/02:1033-1072`):** Proposes *"only treat multiple comma groups as thousands separators and treat a single comma as decimal"* for `parse_num_clean`.
  2. **`N-24`:** Titled **`Page 60 "Refresh EBS cache" can mix instance caches`** while citing `p00001:1402-1403`.
- **Hard Proof:**
  1. In English/US/AU/UK rollout workbooks, credit limits like `'1,000'`, `'50,000'`, or `'250,000'` contain a **single comma group** (`^[0-9]{1,3},[0-9]{3}$`). Ergo's proposed fix would silently parse `\$1,000` as **`\$1.00`** and `\$250,000` as **`\$250.00`** — a catastrophic `1,000×` credit-limit corruption! Meanwhile, real Excel `.xlsx` numeric cells arrive from `APEX_DATA_PARSER` in canonical XML numeric format without display commas anyway.
  2. Page 60 has **no** `"Refresh EBS cache"` button — `p00001:1402-1403` is on Page 1, making `N-24` a mis-labeled duplicate of `N-01`.
- **Verdict:** **Reject `N-29`'s proposed fix outright and drop duplicate `N-24`.**

---

## 3. Newly Locked Owner Decisions for `v2.1` (`D-05` & `D-06` — Treat as Fixed Scope)

In addition to `D-01`–`D-04`, the project owner locked two additional rules on `2026-12-16` before `v2.1` remediation:
- **`D-05` (`IBY_INSTRUMENT` Site-Use Scope):** `IBY_INSTRUMENT` supports `SHIP_TO` and any valid Target-OU `SITE_USE` parent in `ebs/03` (preserving all `444` staged `SHIP_TO` IBY rows / `84.3%` of active Terex EBS `CUSTOMER_PAYMENT` site-use assignments); `BILL_TO`-only applies to `PROF_AMT` (Credit Profiles) and `AR_RECEIPT_METHOD`.
- **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, matching non-blank `target_bsv`) in `GL_CODE_COMBINATIONS` before `CUTOVER` (non-existent CCIDs are blocked for `CUTOVER` even when COA Dynamic Insertion is enabled).

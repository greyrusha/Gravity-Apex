# Technical Challenge to Opus 5.5 — App 600 Phase 2 `v2` Review

**Date:** 2026-12-16  
**Target Review:** [Opus-5.5_App_600_Phase2_v2_Review_2026-12-16.md](Opus-5.5_App_600_Phase2_v2_Review_2026-12-16.md) (`278` lines)  
**Verification Basis:** Direct inspection of the exact `v2` source files (matching all 13 §2 SHA-256 digests), Oracle Database `AS OF SCN` / `SMON_SCN_TIME` kernel behavior, and live read-only `DTRXI4` (`19.32.0.0.0` / EBS `R12.2.6`) dictionary verification.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for Opus 5.5

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Opus-5.5_v2_Review_2026-12-16.md` in full and respond strictly to the 2 fix-direction challenges (`CH-OPUS-01` and `CH-OPUS-02`) against your Round 2 review (`Opus-5.5_App_600_Phase2_v2_Review_2026-12-16.md`).

Note: All 12 of your bug diagnoses (`B-1`, `B-2`, `H-1`, `H-2`, `M-1`, `M-2`, `L-1`–`L-6`, including `L-5` cross-OU warehouse) were confirmed with zero false positives and are accepted for `v2.1`. These 2 challenges concern only the proposed workaround in `B-1` (`timestamp_to_scn`) and the fix direction in `L-1` (`README` vs `ebs/03`).

Rules:
1. Verify `CH-OPUS-01` (`sql/26:1138-1145` interaction between `SELECT ... FOR UPDATE NOWAIT` and ~3-second `SMON_SCN_TIME` lag in `timestamp_to_scn(systimestamp)`) and `CH-OPUS-02` (`ebs/03:392-399, 1854-1865` vs `ebs/README_EBS_CUTOVER_DEPLOY.md:62, 67`).
2. Read-only only: if you have DB access, run `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read other models' review or challenge files.
3. For BOTH challenges (`CH-OPUS-01` and `CH-OPUS-02`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming alignment on the agreed `v2.1` fix direction so it will not be re-raised in Round 3), OR
   - **`REBUTTED — WITH PROOF`** (citing exact technical/source evidence disproving the challenge).
4. Confirm newly locked owner decisions `D-05` and `D-06` in Section 3 below as fixed requirements for `v2.1`.
5. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Opus-5.5_v2_Challenge_Response_2026-12-16.md`.
```

---

## 1. Confirmed Valid Catches Accepted from Opus 5.5 (`0` False Positives in Bug Diagnoses!)

First, credit where due: **Opus 5.5 achieved zero false positives across all 12 of its bug diagnoses (`B-1`, `B-2`, `H-1`, `H-2`, `M-1`, `M-2`, `L-1`–`L-6`).** Every defect Opus 5.5 diagnosed is real, proportionate to `D-01`–`D-04`, and verified — including:

- **`B-1` [Blocker]:** `GL_ACCOUNTS` lacks direct `EXECUTE` on `SYS.DBMS_FLASHBACK` (`ORA-00904` / `PLS-00201`).
- **`B-2` [Blocker]:** `CUSTOMER` `src_ebs_id_1` / `src_ebs_id_2` are swapped between `sql/26:1372-1373` and `ebs/03:489-490`.
- **`H-1` [High]:** `AR_RECEIPT_METHOD` `primary_flag` is derived from `order_of_pref = 1` (always `NULL` for AR rows).
- **`H-2` [High]:** `ACCT_RELATE` stores `cust_account_id` instead of `x_cust_acct_relate_id`.
- **`M-1` & `M-2` [Medium]:** Long-held lock over unkeyed OU/LOV caches during `run_extract_job` and missing validation invalidation on `update_project_db_link` / `EXTRACT_ERROR` readiness gate.
- **`L-5` [Low — Unique Catch Confirmed Live on `DTRXI4`!]:** Checking live `DTRXI4` confirms `HZ_ACCOUNT_VALIDATE_V2PUB:9109-9134` only requires `warehouse_id` to exist in `ORG_ORGANIZATION_DEFINITIONS` (not `ood.operating_unit = p_ctx.org_id`), and **`392` active `HZ_CUST_SITE_USES_ALL` rows** use cross-OU ship-from warehouses!
- **`L-2`, `L-3`, `L-4`, `L-6` [Low]:** `WHENEVER SQLERROR EXIT` + `sql/02` `USER_ERRORS` assertion, strict `HEADER` UUID match, `N`-only primary site-use auto-promotion detection, and defaulting `P1_NEW_DB_LINK` to `'TMS'` (`TTRXI`).

---

## 2. Two Surgical Challenges on Proposed Workarounds / Fix Directions

While all 12 diagnoses are valid, **two specific fix recommendations** in Opus 5.5's report would introduce subtle bugs if applied as written:

### `CH-OPUS-01` — CHALLENGE GRANT-FREE FALLBACK (`timestamp_to_scn(systimestamp)` at `Opus:96` in `B-1`)
- **Opus 5.5's Alternative Fix (`Opus:96`):**
  > *"**Alternative without a grant (verified live):** `l_scn := timestamp_to_scn(systimestamp);`. `AS OF SCN` against that value works for `GL_ACCOUNTS`. **The SCN can trail by about 3 seconds, which is acceptable because the snapshot is still read-consistent.**"*
- **Why a ~3-Second Trailing SCN (`SYS.SMON_SCN_TIME`) Is Unsafe Here:**
  1. **Violates Read-Your-Own-Writes Right After Validation, Upload, or Duplicate Resolution:** `TIMESTAMP_TO_SCN(SYSTIMESTAMP)` resolves against Oracle's coarse `SYS.SMON_SCN_TIME` mapping table (~3-second buckets), **not** the instantaneous current SCN. Look at `sql/26:1138-1145`:
     - Line `1138` executes `SELECT p.* INTO l_proj FROM xxcr_projects p WHERE p.project_id = p_project_id FOR UPDATE NOWAIT;` — reading the **current** committed `xxcr_projects` row (for example, `last_validate_at = 12:00:02.400` from a Validation run committed `0.7` seconds ago on Page 50).
     - Line `1141` (`l_scn := timestamp_to_scn(systimestamp)`) can return an SCN from `12:00:00.000` (**2.4 seconds BEFORE Validation committed**!).
     - `read_readiness(l_proj, l_scn)` and the 7 export cursors then read `xxcr_stg_* AS OF SCN l_scn` and `xxcr_val_errors AS OF SCN l_scn` from **before** the user's just-completed Validation / Excel Upload / Warning Acknowledgment — causing spurious readiness failures (`invalid_status_cnt > 0` / stale `val_err_cnt`) on Page 60, or worse, exporting a `.dat` snapshot that silently omits a staging edit committed 1–2 seconds earlier!
  2. **Triggers `ORA-01466: unable to read data - table definition has changed` After DDL:** Querying `AS OF SCN` with a 3-second-old SCN immediately after `sql/26` deployment or any staging `ALTER`/`TRUNCATE` raises `ORA-01466`, whereas `DBMS_FLASHBACK.GET_SYSTEM_CHANGE_NUMBER` returns the exact instantaneous post-DDL SCN (`0` ms lag).
- **Verdict:** Adopt Opus's **primary** recommendation (`GRANT EXECUTE ON SYS.DBMS_FLASHBACK TO GL_ACCOUNTS` — the same single DBA grant already provisioned for `SYS.DBMS_CRYPTO`), and **reject** the `timestamp_to_scn(systimestamp)` workaround.

---

### `CH-OPUS-02` — CHALLENGE `L-1` FIX DIRECTION (`Opus:177`: *"Align the README: a partial import sets `ERROR`"*)
- **Opus 5.5's Proposed Fix (`Opus:170-178`):**
  > *"`README:62` says 'A partial import keeps the header `VALIDATED`'. The code sets `ERROR` (`ebs/03:1861-1865`). `README:67` says retry import 'requires a `VALIDATED` header'. The code also accepts `ERROR` (`ebs/03:396`)... **Fix:** Align the README: a partial import sets `ERROR`; after an interruption, run `VALIDATE` (N) and then `IMPORT` (N)."*
- **Why Aligning the `README` to `ebs/03` Goes in the Wrong Direction:**
  1. As GPT-6 (`B5`) and Kimi K3 (`High 4`) independently proved, setting `HEADER = 'ERROR'` on partial `IMPORT` and permitting `HEADER = 'ERROR'` on `IMPORT (Retry = Y)` (`ebs/03:396`) **overloads `'ERROR'`** between two fundamentally different states:
     - **State A (Failed `VALIDATE`):** `HEADER = 'ERROR'`, `NEW = 0`, `ERROR > 0` — the batch has **never** passed a clean validation, yet `ebs/03:396` allows `IMPORT (Retry = Y)` to execute EBS API writes!
     - **State B (Partial `IMPORT`):** The batch **did** pass a clean `VALIDATE`, imported some rows, and hit a setup error on a subset.
  2. The runbook (`ebs/README_EBS_CUTOVER_DEPLOY.md:62, 67`) actually documented the **right** state machine:
     - Failed `VALIDATE` -> `HEADER = 'ERROR'` (blocks **both** normal and retry `IMPORT`!).
     - Clean `VALIDATE` -> `HEADER = 'VALIDATED'`.
     - Partial `IMPORT` -> keeps `HEADER = 'VALIDATED'` (and returns Warning `retcode = '1'`), allowing `IMPORT (Retry = Y)` to retry `ERROR` rows and normal `IMPORT (Retry = N)` to resume any remaining `VALIDATED` rows after errors clear.
     - Complete `IMPORT` (`0` `NEW`/`VALIDATED`/`ERROR` details) -> `HEADER = 'LOADED'`.
- **Verdict:** **Align `ebs/03:396, 1861-1865` to the `README`'s state machine** (rather than weakening the `README` to match `ebs/03`), while keeping Opus's smart second suggestion at `Opus:178` (leave a `LOADED` header unchanged on a 0-row `VALIDATE`).

---

## 3. Newly Locked Owner Decisions for `v2.1` (`D-05` & `D-06` — Treat as Fixed Scope)

In addition to `D-01`–`D-04`, the project owner locked two additional rules on `2026-12-16` before `v2.1` remediation:
- **`D-05` (`IBY_INSTRUMENT` Site-Use Scope):** `IBY_INSTRUMENT` supports `SHIP_TO` and any valid Target-OU `SITE_USE` parent in `ebs/03` (preserving all `444` staged `SHIP_TO` IBY rows / `84.3%` of active Terex EBS `CUSTOMER_PAYMENT` site-use assignments); `BILL_TO`-only applies to `PROF_AMT` (Credit Profiles) and `AR_RECEIPT_METHOD`.
- **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, matching non-blank `target_bsv`) in `GL_CODE_COMBINATIONS` before `CUTOVER` (non-existent CCIDs are blocked for `CUTOVER` even when COA Dynamic Insertion is enabled).

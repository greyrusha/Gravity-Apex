# Technical Challenge to Kimi K3 — App 600 Phase 2 `v2` Review

**Date:** 2026-12-16  
**Target Review:** [Kimi_K3_App_600_Phase2_v2_Review_2026-12-16.md](Kimi_K3_App_600_Phase2_v2_Review_2026-12-16.md) (`252` lines)  
**Verification Basis:** Direct inspection of the exact `v2` source files (matching all 13 §2 SHA-256 digests) and comparison with Kimi's Round 1 review (`Kimi_App_600_Phase2_Independent_Source_Review_2026-12-16.md`).

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for Kimi K3

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Kimi_K3_v2_Review_2026-12-16.md` in full and respond strictly to the 4 technical challenges (`CH-KIMI-01` through `CH-KIMI-04`) against your Round 2 review (`Kimi_K3_App_600_Phase2_v2_Review_2026-12-16.md`).

Rules:
1. Re-open and verify the exact cited lines in `apexlang/cust-rollout/pages/p00010-customers-sites.apx` (`1–4705`, specifically checking for any `editable` block or `regionData` IG DML process), `sql/02_xxcr_packages.sql` (`11150–11156`, `11484–11490`), `sql/26_xxcr_phase2_cutover_recon.sql` (`1205`, `2393–2448`), and your own Round 1 `#4` (`U-KIMI-1`).
2. Read-only only: if you have DB access, run `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read other models' review or challenge files.
3. For EVERY challenge (`CH-KIMI-01` through `CH-KIMI-04`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming alignment on the agreed `v2.1` behavior so it will not be re-raised in Round 3), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim source lines or live `SELECT` output disproving the challenge — no speculation or hand-waving).
4. Confirm newly locked owner decisions `D-05` and `D-06` in Section 3 below as fixed requirements for `v2.1`.
5. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Kimi_K3_v2_Challenge_Response_2026-12-16.md`.
```

---

## 1. Confirmed Valid Catches Accepted from Kimi K3

We cleanly accept Kimi K3's confirmed technical catches (which will be fixed in `v2.1`):

- **`Blocker 1`:** `GL_ACCOUNTS` lacks direct `EXECUTE` on `SYS.DBMS_FLASHBACK` (`ORA-00904` / `PLS-00201`).
- **`Blocker 2`:** `CUSTOMER` `src_ebs_id_1` / `src_ebs_id_2` are reversed between `sql/26:1372-1373` and `ebs/03:489-490`.
- **`Blocker 3`:** Failed extraction after changing `P1_DB_LINK_NAME` can leave prior-instance staging under the new DB link without invalidating readiness.
- **`High 4` (Cleanest State-Machine Fix Across All 4 Reviews!):** Keeping `HEADER = 'VALIDATED'` on partial `IMPORT`, reserving `HEADER = 'ERROR'` strictly for failed `VALIDATE`, and requiring `HEADER = 'VALIDATED'` for both normal and retry `IMPORT` cleanly resolves both the failed-validation write hazard and the `ebs/README` contradiction.
- **`High 5`, `High 6`, `High 8`, `High 10`, `Medium 15`–`19`, `Low 20`–`21`:** Reconciliation parent/value completeness, strict single-`HEADER` `batch_uuid` proof, `ACCT_RELATE` `cust_acct_relate_id` + type/reciprocal equality, preserving `SUPERSEDED`, clearing stale evidence on reset, `ebs/03` `HEADER` mode/UUID checks, rejecting Catch-Up when `P1_DB_LINK_NAME` differs from stored link, `sql/02` post-compile `USER_ERRORS` assertion, and moving `ebs/00` `COMMIT` after final assertion.
- **`High 7` & `High 9`:** Keying OU/LOV caches by `db_link_name` and using `primary_flag` (not `order_of_pref = 1`) for `AR_RECEIPT_METHOD`.

---

## 2. Fact-Checked Challenges (`4` Refuted / Self-Contradictory / Scope Claims)

### `CH-KIMI-01` — DOUBLE-REFUTED BY ACTUAL CODE: `C-08` (`line 51`) & `Medium 13` (`lines 170–176`)
- **Kimi K3's Claim (`Kimi K3:51, 170-176`):**
  > *"inline credit-currency controls remain writable (`p00010-customers-sites.apx:1323-1339`, `3171-3187`)... It does not cover customer-level edits or currency-only changes, leaving misleading staging that the authoritative export silently ignores."*
- **Hard Source Proof (Both Claims Are Refuted):**
  1. **Page 10 Interactive Grids Are 100% Read-Only (Zero Writable Controls in UI):** `p00010-customers-sites.apx` (`lines 1–4705`) contains **zero** `editable` blocks and **zero** `regionData` IG DML save processes — all edits occur exclusively via Excel upload (`run-excel-import` at `p00010:4632-4702`, independently verified by Opus 5.5 line 275, GPT-6 line 33, and Ergo line 224). Leaving `type: selectList` on `TGT_CREDIT_CURRENCY` in a read-only Interactive Grid only translates currency codes via `@lov-ebs-currencies` for display; **no user can edit or save `TGT_CREDIT_CURRENCY` on Page 10**.
  2. **Excel Upload ALREADY Rejects Currency-Only Edits on BOTH `1_Customers` and `3_Site_Uses`:** Look verbatim at `sql/02_xxcr_packages.sql`:
     - **`1_Customers` (`lines 11150–11156`):**
       ```plsql
       if nvl(upper(resolve_cell(l_curr_raw, r_cur.tgt_credit_currency)), '~')
          <> nvl(upper(r_cur.tgt_credit_currency), '~') then
         log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id, r_cur.tgt_account_number,
                   'TGT_CREDIT_CURRENCY', r_cur.tgt_credit_currency,
                   'Inline credit currency is read-only; edit credit currency on sheet 5_Multi_Curr_Credit.', 'ERROR', 'N');
         l_cell_err := true;
       end if;
       ```
     - **`3_Site_Uses` (`lines 11484–11490`):**
       ```plsql
       if nvl(upper(resolve_cell(l_curr_r, r_cur.tgt_credit_currency)), '~')
          <> nvl(upper(r_cur.tgt_credit_currency), '~') then
         log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key,
                   'TGT_CREDIT_CURRENCY', r_cur.tgt_credit_currency,
                   'Inline credit currency is read-only; edit credit currency on sheet 5_Multi_Curr_Credit.', 'ERROR', 'N');
         l_cell_err := true;
       end if;
       ```
- **Verdict:** **Refute both the Page 10 writability claim and the missing currency-only upload rejection claim.** Accept only tightening `VAL-309`'s `EXISTS` predicate at `sql/02:9020-9026` to match `sql/26:864-873`'s currency+amount check for any legacy pre-lock rows.

---

### `CH-KIMI-02` — CHALLENGE FIRST FIX OPTION (Direct Self-Contradiction with Kimi's Own Round 1 `#4` / `U-KIMI-1`): `High 11` (`lines 154–160`)
- **Kimi K3's Claim & Fix (`Kimi K3:154-160`):**
  > *"Delta retry silently omits unresolved pending/unconfirmed rows... **Minimal lean fix:** Include every terminal nonverified line, or fail delta generation whenever `PENDING`/`UNCONFIRMED_MATCH` remains and require explicit operator resolution."*
- **Hard Cross-Round Proof:**
  1. In Round 1 (`Kimi #4` / `U-KIMI-1`), Kimi specifically criticized `v1` for selecting `PENDING` rows in `DELTA_RETRY` because it allowed cloning an untouched/unrun parent batch. In `v2`, `PENDING` was intentionally removed from `sql/26:1205` to close `U-KIMI-1`.
  2. Semantically in `sql/26:2393-2448`:
     - `UNCONFIRMED_MATCH` (`l_stg_found = 0`, `RECON_DIAGNOSTIC`) means the parent batch has **never even been loaded into `BOLINF.XXCR_EBS_CUST_LOAD_STG`**.
     - `PENDING` / `STG_VALIDATED` means EBS `IMPORT` has **not yet run** on those rows.
  3. Exporting `PENDING` or `UNCONFIRMED_MATCH` rows into a child `DELTA_RETRY` batch (Kimi's first option) would re-open the exact unrun-batch cloning hazard Kimi flagged in Round 1 and double-stage unrun rows.
- **Verdict:** **Reject the "include `PENDING`/`UNCONFIRMED_MATCH` in `DELTA_RETRY`" option.** Adopt Kimi's second option: **block** `DELTA_RETRY` generation whenever any parent line is `PENDING`, `STG_VALIDATED`, or `UNCONFIRMED_MATCH` (instructing the operator to finish EBS `IMPORT` and Reconciliation on the parent batch before generating a delta retry).

---

### `CH-KIMI-03` — CHALLENGE REMOTE QUERY IN `generate_export_batch` & DESTRUCTIVE CATCH-UP ON SHEET 5: `High 12` (`lines 162–168`)
- **Kimi K3's Claim & Fix (`Kimi K3:162-168`):**
  > *"Catch-up does not retire profiles that became inactive after extraction... **Minimal lean fix:** Reconcile existing staged IDs with the active remote set during catch-up. Remove/exclude untouched inactive rows, raise an error for edited rows, and clear inherited untouched inline limits. **Add a final inactive-profile export guard.**"*
- **Architectural & Functional Challenge:**
  1. **Breaks Local Snapshot Determinism in `generate_export_batch`:** Adding a live remote `@link` query inside `generate_export_batch` (`"Add a final inactive-profile export guard"`) breaks `generate_export_batch`'s pure local `AS OF SCN` read-consistent snapshot architecture (and introduces remote DB-link latency/failure into file generation).
  2. **Violates Sheet `5_Multi_Curr_Credit` Target-OU Semantics (`D-02`) & Additive Catch-Up Contract:** Under `D-02`, Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) represents **Finance-approved Target-OU credit limits** for the brand-new Target-OU `BILL_TO` site use (including newly added Target-OU currencies with `src_cust_acct_profile_id IS NULL`). Catch-Up (*"Pull New Customers from EBS — Keep Saved Work"*) is explicitly additive and non-destructive.
- **Right Fix (If Desired):** Do **not** query remote EBS inside `generate_export_batch` and do **not** destructively delete Sheet 5 rows during Catch-Up. If visibility into post-extract Source-OU profile deactivation is desired, emit an acknowledgeable Stage 3 `WARNING` in `validate_project` (which already queries the project's remote EBS DB link).

---

### `CH-KIMI-04` — CLARIFY SCOPE BOUNDARY: `C-17` (`line 58`) & `Medium 14` (`lines 178–184`)
- **Kimi K3's Claim (`Kimi K3:58, 178-184`):**
  > *"`C-17` — PARTIALLY CLOSED in Phase 1. Phase 2 inner joins omit account-level rows, but Phase 1 still extracts, exposes, and accepts edits for them."*
- **Clarification:**
  - Round 1 `C-17` (`Opus M1` / `Ergo H5`) was specifically the EBS API defect where `ebs/03:1330-1363` passed `org_id`/`org_type` when creating account-level `IBY_EXTERNAL_PAYERS_ALL` rows (`NULL` in all `72,715` live account-level payer rows). Under locked `D-01`, both `sql/26` and `ebs/03` exclude all account-level `PAYMENT_INSTR` rows, so **`C-17` is 100% closed** (zero account-level `IBY` API calls exist anywhere in the kit).
  - Adding `and iby.acct_site_use_id is not null` / `and rm.site_use_id is not null` in Phase 1 `sql/02:5945, 5962` so the 1 legacy global account-level row isn't displayed in Excel Sheet 7 is accepted as a clean 2-line Phase 1 UX polish, not an open `C-17` API defect.

---

## 3. Newly Locked Owner Decisions for `v2.1` (`D-05` & `D-06` — Treat as Fixed Scope)

In addition to `D-01`–`D-04`, the project owner locked two additional rules on `2026-12-16` before `v2.1` remediation:
- **`D-05` (`IBY_INSTRUMENT` Site-Use Scope):** `IBY_INSTRUMENT` supports `SHIP_TO` and any valid Target-OU `SITE_USE` parent in `ebs/03` (preserving all `444` staged `SHIP_TO` IBY rows / `84.3%` of active Terex EBS `CUSTOMER_PAYMENT` site-use assignments); `BILL_TO`-only applies to `PROF_AMT` (Credit Profiles) and `AR_RECEIPT_METHOD`.
- **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, matching non-blank `target_bsv`) in `GL_CODE_COMBINATIONS` before `CUTOVER` (non-existent CCIDs are blocked for `CUTOVER` even when COA Dynamic Insertion is enabled).

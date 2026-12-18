# Technical Challenge to GPT-6 — App 600 Phase 2 `v2.3` Review (Round 5)

**Date:** 2026-12-17  
**Target Review:** [GPT-6_App_600_Phase2_v2.3_Review_2026-12-17.md](GPT-6_App_600_Phase2_v2.3_Review_2026-12-17.md) (`649` lines, `59,354` bytes)  
**Verification Basis:** Direct source audit of the exact `v2.3` `35`-file baseline (`ebs/03`, `sql/02`, `sql/26`, `p00010`, `p00040`, `p00050`, `p00060`, `p00090` — all `35/35` SHA-256 digests unchanged) and owner-locked scope `D-01`–`D-06`.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for GPT-6

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_GPT-6_v2.3_Review_2026-12-17.md` in full and respond strictly to the 5 targeted scope / mechanism / fix-direction challenges (`CH-GPT6-R5-01` through `CH-GPT6-R5-05`) against your Round 5 review (`GPT-6_App_600_Phase2_v2.3_Review_2026-12-17.md`).

Note: Your confirmed code catches — `B1` (`VAL-313` vs `PTRXI` `DELTA_RETRY` committed parents), `B2` (`VAL-309` & `unsynced_limit_cnt` blocking Sheet 5 edits under `D-02`), `B3` Part 1 (`same_text`/`same_num` 3-valued `NULL` fall-through + `VALIDATE`/`IMPORT` `bill_to_site_use_id` equivalence in `ebs/03`), `H1` (`VAL-313` survivor `tgt_reuse_party_site_id`), `H2` Part 1 (active person & `role_type = 'CONTACT'` checks across `ebs/03`, `sql/02`, `sql/26`), `H3` (`PREPARE_DOWNLOAD_DAT` implicit batch regeneration), `H5` (`acknowledge_warning` project lock + `sql%rowcount = 1` and unreconciled `CUTOVER` download readiness check in `get_batch_download`), `H6` (reject non-`.xlsx` uploads upfront), `H9` (`STEP D/E/F` `auto_excluded_by` stamping), `H10` (`IBY_INSTRUMENT` primary derived from rank / mismatch rejected), `M1` (`sync_deltas` `MULTI_CURR_SUMMARY` bounded `LISTAGG`), `M2` Part 1 (`'SITE_USE'` branch in `exclusion_status_label`), `M5` (`AR_RECEIPT_METHOD` required name & no `masked_account_or_method` fallback), `L1` (Page 90 Help alignment), plus the lean `Low` guards from `H4`, `H7`, `H8`, `H11`, and `M4` — are ACCEPTED IN FULL for `v2.4`.

Rules:
1. Verify each challenge (`CH-GPT6-R5-01` through `CH-GPT6-R5-05`) read-only against `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`, `C:\Dev\Gravity-Apex\sql\`, and Oracle SQL/PLSQL/APEX 26.2 rules.
2. Read-only only: if you run database queries, use `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read any other model's review or challenge files.
3. For EVERY challenge (`CH-GPT6-R5-01` through `CH-GPT6-R5-05`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming alignment on the agreed lean `v2.4` fix direction so the challenged prescription/severity will not be re-raised), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim source lines or live `SELECT` output disproving the challenge).
4. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\GPT-6_v2.3_Challenge_Response_2026-12-17.md`.
```

---

## 1. Confirmed Valid Catches Accepted in Full for `v2.4` (Zero Pushback)

GPT-6 delivered a rigorous Round 5 audit — verifying all `35/35` SHA-256 digests, line counts, byte sizes, and `20,845/20,845` live `USER_SOURCE` lines across `APEXQ_AWS` and `EBS_TTRXI`, and uncovering three undeniable real-world blockers (`B1`, `B2`, and `B3`'s PL/SQL 3-valued `NULL` bug).

We **cleanly accept all of the following confirmed defects** for `v2.4` with zero pushback:

- **`B1` [Blocker — Accepted]:** `VAL-313` (`sql/02:10645-10739`) flags the project's own previously committed & reconciled Target-OU `SITE`/`SITE_USE` rows as `ERROR` after Excel re-validation, deadlocking `PTRXI` `DELTA_RETRY` (`sql/26:1024, 1600, 1695`).  
  *Planned `v2.4` fix:* In `VAL-313`, exempt Target-OU `cust_acct_site_id` and `site_use_id` records already recorded as `VERIFIED_IN_EBS` in a non-`SUPERSEDED` batch of the same `(project_id, target_ebs_env, tgt_org_id)` matching the staged row's identity.
- **`B2` [Blocker — Accepted]:** `VAL-309` (`sql/02:10401-10423`) and `unsynced_limit_cnt` (`sql/26:995-1016`) compare Sheet 5 amounts against stale read-only Tab 3 inline limits (`su.tgt_overall_credit_limit` / `su.tgt_trx_credit_limit`), blocking valid Sheet 5 credit edits and exclusions under `D-02`.  
  *Planned `v2.4` fix:* Derive/sync read-only `su.tgt_overall_credit_limit` and `su.tgt_trx_credit_limit` display columns from included Sheet 5 rows in `sync_deltas` (`sql/02:7789-7829`), and restrict `VAL-309` / `unsynced_limit_cnt` strictly to unextracted `STEP D` gaps (`not exists` any `xxcr_stg_profile_amts` row for `su.stg_site_use_id`).
- **`B3` Part 1 [Blocker — Accepted]:** `same_text` and `same_num` (`ebs/03:54-63`) evaluate `p_left = p_right or p_left is null and p_right is null`, which returns `NULL` (3-valued `UNKNOWN`) instead of `FALSE` when exactly one argument is `NULL`, causing `if not same_text(...)` / `if not same_num(...)` to skip `fail(...)` on `SKIPPED_EXISTS`.  
  *Planned `v2.4` fix:* Rewrite `same_text` and `same_num` to return explicit 2-valued `BOOLEAN` (`true` for two nulls, `false` for one null, `p_left = p_right` otherwise), and reject an existing Target-OU non-`BILL_TO` `SITE_USE` in `VALIDATE`/`IMPORT` (`ebs/03:1084`) when `r.bill_to_location_code is not null` and `l_existing_su.bill_to_site_use_id` is null or differs from the resolved active Target-OU `BILL_TO`.
- **`H1` [High — Accepted]:** Use `coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id)` in `VAL-313` (`sql/02:10670, 10680, 10699, 10710`) so survivor-remapped sites check Target OU on the effective survivor party site.
- **`H2` Part 1 [High — Accepted]:** Join `hz_parties hp_per` (`hp_per.status = 'A'` + `hr.subject_id` check) in `ebs/03:1426` (`REUSE_PERSON`) and `sql/26:2827` (`CONTACT` live recon); join `hz_parties hp` (`hp.status = 'A'`) in `sql/02:6094` (`enrich` Step A); add `hcasa.status = 'A'`, `hps.status = 'A'`, `hca.status = 'A'`, `hp_org.status = 'A'`, and `hcar.role_type = 'CONTACT'` in `sql/02:5111-5136` (`catchup` Step 4); and verify active `src_cust_account_role_id` (`hcar.status = 'A'`, `role_type = 'CONTACT'`) + `hr.subject_id = ct.src_person_party_id` in `VAL-314` `314-D` (`sql/02:11199-11293`).
- **`H3` [High — Accepted]:** Remove the implicit `generate_export_batch` fallback from `PREPARE_DOWNLOAD_DAT` (`p00060:1470-1501`) so Button 2 (`2. Download .dat File`) strictly validates and downloads the selected batch (raising `ORA-20618` when stale/superseded) and never mints or supersedes batches.
- **`H5` [High — Accepted]:** Acquire `lock_project_row(l_err.project_id)` and assert `sql%rowcount = 1` in `acknowledge_warning` (`sql/02:11584-11655`), and verify current cutover readiness on unreconciled `EXPORTED` `CUTOVER` batches inside `get_batch_download` (`sql/26:2623-2656`) while preserving reconciled retry-parent ancestry.
- **`H6` [High — Accepted]:** Reject non-`.xlsx` files upfront in `process_excel_upload` (`sql/02:13320`) and remove the `.csv` bypass (`13398-13402, 13493-13494`) so every Master upload enforces `0_Rollout_Summary!B1`/`B2`.
- **`H9` [High — Accepted]:** Populate `excluded_reason = 'AUTO_CASCADE'` and `auto_excluded_by` (`'ACCOUNT'` / `'SITE_USE'`) when `STEP D`, `STEP E`, and `STEP F` (`sql/02:6395, 6493, 6636`) insert rows under excluded parents, matching `STEP A` (`6132-6134`).
- **`H10` [High — Accepted]:** For `IBY_INSTRUMENT`, derive `tgt_primary_flag` from `tgt_order_of_pref = 1` and reject contradictory `Primary Flag` vs `Preference Order` uploads on Sheet 7 (`sql/02:14504-14546`).
- **`M1`, `M2` Part 1, `M5`, `L1` [Accepted]:**
  - `M1`: Bound `MULTI_CURR_SUMMARY` `LISTAGG` in `sync_deltas` (`sql/02:7820-7828`) with `on overflow truncate '...' without count` + `substr(..., 1, 240)`.
  - `M2` Part 1: Add `elsif p_auto_excluded_by = 'SITE_USE' then return 'AUTO_EXCLUDED_SITE_USE';` to `exclusion_status_label` (`sql/02:11779`).
  - `M5`: Require non-null `tgt_receipt_method_name` for included `AR_RECEIPT_METHOD` rows in `validate_payment_instr_row` & `validate_project`, and remove the `r.masked_account_or_method` (`'Receipt Method: ...'`) fallback in `sql/26:2326`.
  - `L1`: Align Page 90 Help (`p00090-about.apx`) to `v2.4` (`1,000` dup threshold + `Check Status`, non-empty Target-OU switch, read-only minima, stale-revision vs `SUPERSEDED` retry parents).
- **Lean `Low` Defense-in-Depth Guards Adopted From `H4`, `H7`, `H8`, `H11`, `M4`:**
  - `H4` probe verdict: Show `BLOCKED` in `readiness_summary_text` when `l_ou_probe_ok <> 'Y'` (`sql/26:1272-1305`).
  - `H7` paste/sort hygiene: Log an `ERROR` delta when a populated Tab 5/6/7 row has a missing/non-numeric `STG_*_ID`, reject duplicate `STG_*_ID`/`DUP_ID` keys within one sheet, and require supplied `CAND_STG_ID`/`SURV_STG_ID` to match `DUP_ID` (`sql/02:15618`).
  - `H8` audit sync: Reopen matching `xxcr_duplicates` (`'EXCLUDE_DUPLICATE'` -> `'OPEN'`) when Workbook 2 explicitly flips `Include` from `'N'` to `'Y'` on a duplicate-excluded row.
  - `H11` loader defense-in-depth: Recheck live active status on already-committed `CUSTOMER`/`SITE`/`SITE_USE` parents inside `ebs/03` `parent_row` during `IMPORT` retry.
  - `M4` download fallback: Pass `case when :REQUEST like 'DOWNLOAD%' then 'N' else 'Y' end` at `p00010:4674` and `p00040:969`.

---

## 2. Fact-Checked Technical & `D-04` Scope Challenges (`5` Challenges)

### `CH-GPT6-R5-01` — CHALLENGE `B3` Part 2: Do Not Expand `XXCR_EXPORT_LINES` Schema Beyond Existing `20` `EXPECTED_*` Columns

- **GPT-6's Challenged Prescription (`GPT-6:557-559`):**
  > *"X:2794–2800,2899–2905 never checks ATTRIBUTE8, so the line can become VERIFIED_IN_EBS. A missing required billing link has similar exposure at E03:997–1010,1084–1086... Persist and verify the managed site values and resolved billing link, using a comparison signature if preferable."*
- **Hard Source Proof (`ebs/03:700-724, 1084-1110` & `sql/26:2730-2776`):**
  1. `XXCR_EXPORT_LINES` already has **20 `EXPECTED_*` columns** (verified by GPT-6's own query `APEXQ_AWS / select count(*) expected_cols` = `20`), added in `v2.2` to satisfy the agreed Round 3 reconciliation scope.
  2. In `sql/26` (`reconcile_batch`, `X:2730-2776`), Stage B `verify_chunk` **only** executes on rows whose remote `BOLINF.XXCR_EBS_CUST_LOAD_STG.load_status` is `'LOADED'` or `'SKIPPED_EXISTS'`. Rows that fail in `ebs/03` (`load_status = 'ERROR'`) are marked `'EBS_ERROR'` in Stage A and never enter Stage B.
  3. `ebs/03` is strictly create-only (`D-01`) — it never calls `update_*` APIs. Once `same_text` and `same_num` (`ebs/03:54-63`) return explicit 2-valued `FALSE` on one-sided `NULL` and `ebs/03:1084` rejects an existing Target-OU non-`BILL_TO` `SITE_USE` whose `bill_to_site_use_id` is null or differs from the resolved active Target-OU `BILL_TO`, **every mismatch across `attribute1,7,8,9,10,11,12,20`, `dff_context`, `ece_tp_location_code`, `customer_category_code`, and `bill_to_site_use_id` fails immediately inside `ebs/03` with `load_status = 'ERROR'`**, making `'SKIPPED_EXISTS'` impossible.
  4. Adding another wave of DDL columns or comparison-signature migrations to `XXCR_EXPORT_LINES` on live `APEXQ_AWS` duplicates checks that `ebs/03` already enforces before emitting `'SKIPPED_EXISTS'`.
- **Proposed `v2.4` Resolution:** Fix `same_text`/`same_num` 2-valued `NULL` handling and `VALIDATE`/`IMPORT` `bill_to_site_use_id` equivalence in `ebs/03`; withdraw the `B3` Part 2 schema/signature expansion on `XXCR_EXPORT_LINES`.

---

### `CH-GPT6-R5-02` — CHALLENGE `H2` Part 2: `VAL-314` `314-B` Conditional `tgt_reuse_party_site_id IS NULL` & `314-C` PK Check Are Intentional, Not Bugs

- **GPT-6's Challenged Claim (`GPT-6:569-571`):**
  > *"R:10990–10992,11077,11123–11126 make source account-site testing conditional and look up a use by ID/status alone... Check source OU, account, site and use together."*
- **Hard Source Proof (`sql/02:9127-9148, 10982-11173` & `ebs/03:747-790`):**
  1. **Why `314-B` (`sql/02:10991, 11077`) is intentionally conditional on `s.tgt_reuse_party_site_id is null`:** When `s.tgt_reuse_party_site_id is not null`, the Steward resolved an `ADDRESS_SITE` duplicate via `REUSE_SURVIVOR_ADDRESS` (`sql/02:9127-9148`), remapping candidate site `A` onto survivor party site `B`. Candidate `A`'s `s.src_cust_acct_site_id` still records the *discarded* duplicate site `A`'s original provenance. If duplicate site `A` is subsequently inactivated in Source OU (normal duplicate cleanup), checking `s.src_cust_acct_site_id` would **falsely block** reusing the active survivor party site `B` — whereas `314-B` (`sql/02:11049-11075`) *already* validates `l_eff_ps_id := coalesce(r_s.tgt_reuse_party_site_id, r_s.src_party_site_id)` for active status, party match, and location match!
  2. **Why `314-C` (`sql/02:11108-11173`) checks `hz_cust_site_uses_all` by `site_use_id` and `status`:** `site_use_id` is the globally unique surrogate primary key of `HZ_CUST_SITE_USES_ALL`, and `314-C` restricts to `where su.include_yn = 'Y' and s.include_yn = 'Y' and c.include_yn = 'Y'`. Every included parent `CUSTOMER` (`314-A`) and parent `REUSE_PARTY_SITE` `SITE` (`314-B`) is already validated in the exact same `validate_project` call. The only sites not checked by `314-B` are `address_mode = 'NEW_ADDRESS'` sites where the Steward edited the physical address — and in `NEW_ADDRESS` mode, `ebs/03:747-790` creates a brand-new `HZ_LOCATIONS` + `HZ_PARTY_SITES` + `HZ_CUST_ACCT_SITES_ALL` without touching the old source party site.
- **Proposed `v2.4` Resolution:** Implement all accepted `H2` Part 1 fixes (`ebs/03:1426` & `sql/26:2827` `hp_per.status = 'A'` + `hr.subject_id`; `sql/02:6094` `hp.status = 'A'`; `sql/02:5111-5136` active parents + `hcar.role_type = 'CONTACT'`; `314-D` active `src_cust_account_role_id` + `hr.subject_id`), and withdraw the `H2` Part 2 critique of `314-B` (`tgt_reuse_party_site_id is null`) and `314-C`.

---

### `CH-GPT6-R5-03` — CHALLENGE `H4` [High], `H7` [High], `H8` [High], `M4` [Medium]: Over-Engineered Multi-Session & Self-Tampering Defenses Under Locked `D-04`

- **GPT-6's Challenged Claims (`GPT-6:577-600, 627-629`):**
  - `H4`: Demands binding `P60_ALLOW_NONEMPTY_OU_YN` to a multi-field displayed scope token (`tgt_org_id + instance + BSV + revision`) checked under lock.
  - `H7`: Demands per-row immutable identity checks or cryptographic/revision tokens to stop an authorized Steward from swapping two primary-key IDs in Column A of Workbook 2.
  - `H8`: Rates re-including an `EXCLUDED_DUPLICATE` customer on Workbook 2 (`1_Customers`) as `High` ("silently undo a resolved duplicate exclusion").
  - `M4`: Rates Page 10 / Page 40 `beforeHeader` seq 1 fallback `'Y'` before seq 5 download fallback `'N'` as `Medium` for bookmarked URLs.
- **Hard Source & Architecture Proof (`D-02`, `D-04`):**
  1. **`H4`:** `P60_ALLOW_NONEMPTY_OU_YN` is a transient per-session UI switch reset to `'N'` on `GENERATE_EXPORT` (`p00060:1452`) and on any project switch (`p00060:1291`). If a second admin concurrently runs `update_target_scope` (`sql/02:1739-1830`) to remap the project to a different non-empty overlapping OU `Y`, `update_target_scope` supersedes prior batches (`1778`) and executes `validate_project` (`1829`), which inserts fresh **unacknowledged** `VAL-313` warnings/errors keyed by `'OU ' || l_proj.tgt_org_id` (`sql/02:9551, 10758`) — **hard-blocking `CUTOVER` via `ORA-20603`** (`sql/26:1025, 1695`). Even on a non-production `DRY_RUN` with zero overlap, the generated `HEADER` and Operator Run Card (`sql/26:1366, 1374`) require the EBS operator to explicitly enter `Target Operating Unit ID = Y`. Under `D-04`, multi-field UI confirmation tokens are unnecessary ceremony (we already accept blocking the summary verdict when `l_ou_probe_ok <> 'Y'` at `sql/26:1272`).
  2. **`H7`:** In both workbooks, Column `A` (`Stg_*_ID` / `Dup_ID`) is styled as a locked gray surrogate primary-key column (`s="6"`), matching Oracle WebADI and Blitz Upload conventions. Deliberately swapping two primary-key IDs across rows in Column `A` by an authorized internal Steward is self-sabotage outside `D-04`'s threat model; per-row cryptographic/revision tokens are rejected. The lean 8-line accidental-paste guard (log an `ERROR` delta on missing/non-numeric `STG_*_ID` on populated Tab 5/6/7 rows, reject duplicate keys in one sheet, and cross-check supplied `CAND_STG_ID`/`SURV_STG_ID` against `DUP_ID`) closes accidental spreadsheet sorting/pasting cleanly at `Low` severity.
  3. **`H8`:** Re-inclusion on Workbook 2 is **not silent** (`1_Customers` Col `C` displays `EXCLUDED_DUPLICATE` with crimson strikethrough at `sql/02:12256, 12286`, and `XXCR_XLS_DELTAS` logs `INCLUDE_YN: N -> Y` and `ACTION_CODE: SKIP -> EXTEND_OU`) and poses **zero EBS corruption risk** (`D-01` accounts pre-exist and pass full `VAL-*` gates). Reopening matching `xxcr_duplicates` (`'EXCLUDE_DUPLICATE'` -> `'OPEN'`) when Workbook 2 flips `Include` to `'Y'` on a duplicate-excluded row is a clean 6-line `Low` audit-sync fix, not a `High` blocker.
  4. **`M4`:** APEX 26.2 `apex_page.get_url` (`p00010:4680`, `p00040:999`) emits **session-bound checksummed URLs (`cs=...`)**, preventing cross-session bookmarked download URLs from executing before `beforeHeader`, and `0_Rollout_Summary!B1` blocks cross-project uploads (`sql/02:13367`). Passing `case when :REQUEST like 'DOWNLOAD%' then 'N' else 'Y' end` at `p00010:4674` and `p00040:969` is a 2-line `Low` polish.
- **Proposed `v2.4` Resolution:** Adopt the lean `Low` guards listed in §1 for `H4`, `H7`, `H8`, and `M4`; downgrade all four to `Low` and withdraw multi-field UI confirmation tokens and per-row Excel revision tokens under `D-04`.

---

### `CH-GPT6-R5-04` — CHALLENGE `H11` [High]: `reconcile_batch` Already Rejects Inactivated `SITE_USE` Parents & Their `IBY_INSTRUMENT` Children

- **GPT-6's Challenged Claim (`GPT-6:609-611`):**
  > *"After partial import, inactivate a committed SHIP_TO before retrying its IBY child. E03:1924–1951 checks instrument ownership. E03:1972–2003 can mark a matching assignment SKIPPED_EXISTS without checking the live use... Recheck the active account, party, account site, party site, use, code and OU against the committed IDs before skip or creation."*
- **Hard Source Proof (`sql/26:2814, 2872, 2884-2886, 2944, 2950`):**
  1. Triggering `H11` requires an operator to manually log into EBS UI and **inactivate a Target-OU `SHIP_TO` site use minutes after `XXCR_EBS_CUST_ROLLOUT_IMP` just created it**, right between `IMPORT Retry=N` and `IMPORT Retry=Y` of the exact same `batch_id`.
  2. Even if that out-of-band inactivation occurs, **`sql/26` (`reconcile_batch`) ALREADY prevents any false green:**
     - `SITE_USE` live verification (`sql/26:2814`) filters `hcsu.status = 'A'`, marking the inactivated `SHIP_TO` **`MISSING_IN_EBS`**.
     - `IBY_INSTRUMENT` live verification (`sql/26:2872, 2884-2886`) resolves `l_use_index := verified_parent_index('SITE_USE', l_chunk(i).parent_stg_site_use_id)`. Because the parent `SITE_USE` is not `VERIFIED_IN_EBS`, `l_use_id` is `NULL`, so line `2944` (`l_live(j).related_id = l_use_id`) evaluates to `NULL` -> **`'VALUE_MISMATCH'`** (`2950`). Neither row can ever become `VERIFIED_IN_EBS`.
- **Proposed `v2.4` Resolution:** Downgrade `H11` from **`High`** to **`Low`** defense-in-depth, and add a concise active-parent status check inside `ebs/03` `parent_row` during `IMPORT` retry.

---

### `CH-GPT6-R5-05` — CHALLENGE `M3` [Medium] & `M2` Part 2 [Medium]: Reject Async Post-Upload State Machine & Tab 2 Column Split — Use Delta-Gated `find_duplicates` + 2-Line `'SITE_USE'` Label Fix

- **GPT-6's Challenged Prescriptions (`GPT-6:619-625`):**
  - `M3`: Claims `R:8002-8063` generates up to `12,497,500` candidate pairs on `5,000` customers and prescribes: *"Dispatch large post-upload scans against a committed revision, keep readiness pending until scan and validation finish for that revision, and expose failures through Check Status."*
  - `M2` Part 2: Prescribes separating explicit manual intent from stored `include_yn` on Tab 2 (`2_Addresses_Sites`) so Excel's local `IF(...)` formula previews server-side child restoration before upload.
- **Hard Source & Domain Proof (`sql/02:8012-8063, 13562-13615, 14627, 15682` & `D-01`):**
  1. **`M3` overstates candidate-pair math & misses `D-01` read-only names:**
     - The `12,497,500` bound ($5000 \times 4999 / 2$) assumes **all `5,000` distinct non-intercompany customers share the exact same initial letter (`first_ch`)** (`sql/02:8013`). Real customer populations distribute across `A–Z`/`0–9` (~20x fewer pairs in Branch 3), while Branch 4 (`8049`) prunes by `>= 64%` length ratio.
     - More importantly, under **`D-01`**, Customer Party Name, Account Name, Account Number (`1_Customers`, `sql/02:13592-13595`), and `REUSE_PERSON` Contact identity fields (`4_Contacts`) are **100% read-only on Master Excel upload**. Typical post-validation corrections — GL combinations (Tab 3), payment terms, credit limits (Tab 5), account relationships (Tab 6), payment instruments (Tab 7), and `User Notes` — **cannot alter any duplicate match**.
     - Converting synchronous Excel uploads into an asynchronous `PENDING` background state machine would force Stewards to leave Page 10 and poll `Check Status` on Page 40 after every 1-cell GL or credit-limit fix, degrading UX right before cutover.
     - **Lean `v2.4` fix (5 lines):** Gate `find_duplicates(p_project_id)` in `process_excel_upload` (`sql/02:14627`) so it runs **only** when `XXCR_XLS_DELTAS` for `l_import_id` actually modified a duplicate-relevant column (`INCLUDE_YN`, `CASCADE_%`, Tab 2 address fields, or `NEW_PERSON` contact identity fields) — otherwise simply stamp `last_dup_scan_at = systimestamp`! That makes ~95% of Master Excel edits zero-cost for duplicate scanning while preserving synchronous Page 10 -> Page 50 workflow.
  2. **`M2` Part 2 (Tab 2 column split):** Fixing `exclusion_status_label` (`sql/02:11779`) to return `'AUTO_EXCLUDED_SITE_USE'` (`M2` Part 1, 2 lines) is accepted. Redesigning Tab 2's column layout to split stored `include_yn` from explicit manual intent solely for pre-upload local Excel formula preview adds parser/workbook churn for a cosmetic display nuance; server-side `cascade_exclusions` already restores auto-excluded children deterministically while preserving genuine manual exclusions.
- **Proposed `v2.4` Resolution:** Adopt delta-gated `find_duplicates` (`M3`) and the 2-line `'SITE_USE'` label fix (`M2` Part 1); withdraw the async post-upload `PENDING` state machine and Tab 2 column-split redesign.

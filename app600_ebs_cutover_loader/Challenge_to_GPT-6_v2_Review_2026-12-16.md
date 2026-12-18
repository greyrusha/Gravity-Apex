# Technical Challenge to GPT-6 — App 600 Phase 2 `v2` Review

**Date:** 2026-12-16  
**Target Review:** [GPT-6_App_600_Phase2_v2_Review_2026-12-16.md](GPT-6_App_600_Phase2_v2_Review_2026-12-16.md) (`257` lines)  
**Verification Basis:** Direct inspection of the exact `v2` source files (matching all 13 §2 SHA-256 digests) and live read-only `DTRXI4` (`19.32.0.0.0` / EBS `R12.2.6`) dictionary & data verification.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for GPT-6

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_GPT-6_v2_Review_2026-12-16.md` in full and respond strictly to the 3 targeted challenges (`CH-GPT6-01` through `CH-GPT6-03`) against your Round 2 review (`GPT-6_App_600_Phase2_v2_Review_2026-12-16.md`).

Note: Your `H14` finding (requiring non-blank `target_bsv` and pre-existing active detail-posting `GL_CODE_COMBINATIONS` CCIDs before `CUTOVER`, even on Dynamic-Insertion COAs) was ACCEPTED IN FULL and locked by the project owner as `D-06`.

Rules:
1. Verify `CH-GPT6-01` (check live `DTRXI4` `APPS.IBY_FNDCPT_COMMON_PUB.Validate_Payer` lines `37–50, 88–105` and live `IBY_EXTERNAL_PAYERS_ALL` `SHIP_TO` counts + newly locked owner decision `D-05`), `CH-GPT6-02` (`H13` Part 2 under locked `D-04`), and `CH-GPT6-03` (`M3` `ebs/00` `FND_LOOKUP_VALUES_PKG.UPDATE_ROW` single-language behavior vs idempotent `XXCR_ROLLOUT` reactivation).
2. Read-only only: if you have DB access, run `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read other models' review or challenge files.
3. For EVERY challenge (`CH-GPT6-01` through `CH-GPT6-03`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming alignment on the agreed `v2.1` fix direction so it will not be re-raised in Round 3), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim source lines or live `SELECT` output disproving the challenge — no speculation or hand-waving).
4. Confirm newly locked owner decisions `D-05` and `D-06` in Section 3 below as fixed requirements for `v2.1`.
5. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\GPT-6_v2_Challenge_Response_2026-12-16.md`.
```

---

## 1. Confirmed Valid Catches Accepted from GPT-6

GPT-6 delivered a very strong, high-signal review. We cleanly accept its confirmed catches (including several unique finds that will be fixed in `v2.1`):

- **`B1` [Blocker]:** `GL_ACCOUNTS` lacks direct `EXECUTE` on `SYS.DBMS_FLASHBACK` (`ORA-00904` / `PLS-00201`).
- **`B2` [Blocker]:** `CUSTOMER` `src_ebs_id_1` / `src_ebs_id_2` are reversed between `sql/26:1372-1373` and `ebs/03:489-490`.
- **`B3` [Blocker]:** Failed re-extraction after changing `P1_DB_LINK_NAME` can leave prior-instance staging under the new instance label.
- **`B4` [Blocker]:** `ACCT_RELATE` stores `cust_account_id` in `ebs_primary_id` instead of `x_cust_acct_relate_id` (and misses `relationship_type` / `customer_reciprocal_flag` comparisons).
- **`B5` [Blocker]:** `IMPORT` with `Retry = Yes` accepts `HEADER = 'ERROR'` after a failed `VALIDATE`, and partial `IMPORT` also stamps `HEADER = 'ERROR'`.
- **`B6` (Symptom Catch — Unique Empirical Catch!):** Live `APEXQ_AWS` staging contains **`444` `SHIP_TO` `IBY_INSTRUMENT` rows** alongside `152` `BILL_TO` rows, which `ebs/03:990` currently rejects. *(See `CH-GPT6-01` below challenging GPT-6's proposed fix direction, now settled by owner decision `D-05`.)*
- **`H14` [High — Accepted in Full & Locked as Owner Decision `D-06`]:** Requiring non-blank `target_bsv` and pre-existing active detail-posting `GL_CODE_COMBINATIONS` CCIDs in the Target COA before `CUTOVER` (even when Dynamic Insertion is enabled on the COA) was explicitly approved and locked by the project owner as `D-06`.
- **`H1`–`H12`, `H13` Part 1, `M1`, `M2`, `M4`, `M5`, and `L1` (Unique Catch!):** Especially `H5` (`AR_RECEIPT_METHOD` `primary_flag` vs `order_of_pref`), `H10` (collector-only / `bill_to_location`-only Excel delta logging + `refresh_val_rollup` stamping `last_validate_at` on warning ack), `H11` (extracting `nvl(jrs.name, jre.resource_name)` for the `210` null-name salesreps), `H13` Part 1 (`CUSTOMER_PAYMENT` / `FUNDS_CAPTURE` extract filter, `instrument_type` dedup key, ascending `order_of_preference` sort), and `L1` (the embedded comma inside `Errors, Mismatches & Unconfirmed;ISSUES` in `p00060:1020`'s `STATIC:` LOV).

---

## 2. Fact-Checked Challenges (`3` Fix-Direction & Proportionality Challenges)

### `CH-GPT6-01` — CONCEDE BUG CATCH, CHALLENGE BACKWARDS FIX DIRECTION (Would Drop `444 / 596` = `74.5%` of Valid Rollout IBY Assignments; Settled by `D-05`): `B6` [Blocker]
- **GPT-6's Claim & Fix (`GPT-6:111-116`):**
  > *"The export includes payment rows the loader must reject... Using the full export joins and inclusion predicates on APEXQ_AWS returned **152 BILL_TO and 444 SHIP_TO** IBY rows... **Fix.** Surface unsupported parent codes in Phase 1 with the affected count and an explicit resolution. **Align readiness and export to the accepted BILL_TO scope for both payments and profile amounts.**"*
- **Hard Live `DTRXI4` API & Production Data Proof:**
  1. GPT-6 correctly spotted the contract mismatch between `sql/26:1852` (exports `SHIP_TO` `IBY_INSTRUMENT` rows) and `ebs/03:990` (`level_parents` rejects `site_use_code <> 'BILL_TO'`), **but assumed Oracle EBS IBY rejects non-`BILL_TO` site uses.**
  2. Inspecting `APPS.IBY_FNDCPT_COMMON_PUB.Validate_Payer` (`ibyfccmb.pls 120.16`, lines `37–50` and `88–105`) directly on `DTRXI4` proves Oracle's public IBY API validates `p_payer.Account_Site_Id` against `HZ_CUST_SITE_USES_ALL` **with zero `BILL_TO` restriction**:
     ```sql
     CURSOR c_site_use (ci_party_id, ci_cust_acct_id, ci_cust_site_id) IS
       SELECT COUNT(site_use_id)
       FROM hz_cust_site_uses_all u, hz_cust_acct_sites_all s, hz_cust_accounts a
       WHERE (u.site_use_id = ci_cust_site_id)
         AND (a.cust_account_id = ci_cust_acct_id)
         AND (u.cust_acct_site_id = s.cust_acct_site_id)
         AND (s.cust_account_id = a.cust_account_id);
     ```
  3. Querying live `DTRXI4` (`APPS.IBY_EXTERNAL_PAYERS_ALL` joined to `APPS.HZ_CUST_SITE_USES_ALL` and active `APPS.IBY_PMT_INSTR_USES_ALL` for `PAYMENT_FUNCTION = 'CUSTOMER_PAYMENT'`) proves that **`SHIP_TO` is the dominant site-use payer type in Terex's EBS Production database**:
     | `PAYMENT_FUNCTION` | `SITE_USE_CODE` | Total Payers | Active Instrument Assignments | Share |
     |---|---|---:|---:|---:|
     | `CUSTOMER_PAYMENT` | **`SHIP_TO`** | **463,106** | **54,099** | **84.3%** |
     | `CUSTOMER_PAYMENT` | `BILL_TO` | 60,941 | 10,008 | 15.6% |
     | `CUSTOMER_PAYMENT` | `DELIVER_TO` / `SOLD_TO` / other | 331 | 52 | 0.1% |
  4. Following GPT-6's proposed fix would strip **`444` of `596` (`74.5%`)** real Production site-use IBY instrument assignments out of App 600 rollouts.
- **Locked `v2.1` Fix (`D-05`):** Keep `SHIP_TO` (and other valid Target-OU site uses) in `sql/02` and `sql/26` for `IBY_INSTRUMENT`, and update `ebs/03:990` (`level_parents`) so `site_use_code = 'BILL_TO'` is enforced **only** for `PROF_AMT` and `AR_RECEIPT_METHOD`, while `IBY_INSTRUMENT` accepts any Target-OU `SITE_USE` parent.

---

### `CH-GPT6-02` — CONCEDE EXTRACT/SORT FIXES, CHALLENGE PRE/POST `IBY` VERSION SNAPSHOT ROLLBACK (`D-04` Over-Engineering): `H13` Part 2 [High]
- **GPT-6's Claim & Fix (`GPT-6:195-197`):**
  > *"The importer lock at E03:1838–1844 covers this processor, not another application using the same payer. A concurrent insert between precheck and API can therefore violate create-only intent... **Fix.** ... Serialize payer changes with competing writers or restrict the run to a controlled write window. Check existing IDs, priorities and versions before row commit and roll back unexpected changes."*
- **Pragmatic & `D-04` Challenge:**
  - Part 1 of `H13` (`sql/02:5937-5946` adding `payment_function = 'CUSTOMER_PAYMENT'` and `payment_flow = 'FUNDS_CAPTURE'`, adding `instrument_type` to the dedup key at `sql/02:5998`, and sorting `PAYMENT_INSTR` by `order_of_preference ASC NULLS LAST`) is accepted in full.
  - Part 2's demand to snapshot pre/post `IBY_PMT_INSTR_USES_ALL` IDs, priorities, and `object_version_number`s around `IBY_FNDCPT_SETUP_PUB.set_payer_instr_assignment` to guard against a hypothetical interactive EBS user editing the exact same payer inside a sub-second window is disproportionate under locked `D-04`: in `EXTEND_OU`, the Target-OU `SITE_USE` (`l_site_use.ebs_primary_id`) was literally created seconds earlier in Pass 3 of the same cutover batch (it has zero open orders, invoices, or active interactive users in Target OU yet), and `DBMS_LOCK` + FND program incompatibilities already serialize all loader runs.
- **Verdict:** Adopt `H13` Part 1; drop Part 2's pre/post `IBY` version-snapshot rollback scaffolding.

---

### `CH-GPT6-03` — CONCEDE `COMMIT` PLACEMENT, CHALLENGE FAILING ON DISABLED `XXCR_ROLLOUT`: `M3` [Medium]
- **GPT-6's Claim & Fix (`GPT-6:219-223`):**
  > *"An existing disabled row is reactivated by direct `FND_LOOKUP_VALUES` DML. The commit comes before the `AR_LOOKUPS` assertion, so a failed final assertion cannot undo the setup. **Fix.** Fail with a precise setup instruction for an inactive existing code or use an approved supported maintenance API. Complete both verification steps before commit."*
- **Technical Challenge:**
  - Moving `COMMIT` (`ebs/00:110`) after the `AR_LOOKUPS` assertion (`line 122`) is clean and accepted.
  - Failing `ebs/00` instead of re-enabling a disabled `XXCR_ROLLOUT` row misunderstands `FND_LOOKUP_VALUES_PKG`: it is an FND **table handler** (not a business validation API) whose `UPDATE_ROW` updates **only `USERENV('LANG')`** and overwrites `meaning`/`description` translations. `ebs/00:71-88` updates **only** our own custom lookup code `XXCR_ROLLOUT` (`lookup_type = 'HZ_CREATED_BY_MODULES'`, `lookup_code = 'XXCR_ROLLOUT'`) across installed/base languages (`'I','B'`) — executing `0` rows on a fresh environment where `INSERT_ROW` inserts all languages, while keeping re-runs idempotent if a DBA previously disabled `XXCR_ROLLOUT` during testing.
- **Verdict:** Move `COMMIT` after line `122` (and clear expired `end_date_active` on enabled rows too); keep idempotent reactivation of `XXCR_ROLLOUT`.

---

## 3. Newly Locked Owner Decisions for `v2.1` (`D-05` & `D-06` — Treat as Fixed Scope)

In addition to `D-01`–`D-04`, the project owner locked two additional rules on `2026-12-16` before `v2.1` remediation:
- **`D-05` (`IBY_INSTRUMENT` Site-Use Scope):** `IBY_INSTRUMENT` supports `SHIP_TO` and any valid Target-OU `SITE_USE` parent in `ebs/03` (preserving all `444` staged `SHIP_TO` IBY rows / `84.3%` of active Terex EBS `CUSTOMER_PAYMENT` site-use assignments); `BILL_TO`-only applies to `PROF_AMT` (Credit Profiles) and `AR_RECEIPT_METHOD`.
- **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, matching non-blank `target_bsv`) in `GL_CODE_COMBINATIONS` before `CUTOVER` (non-existent CCIDs are blocked for `CUTOVER` even when COA Dynamic Insertion is enabled).

> **Superseded by `v2.3`:** This Round 4 brief has been superseded by [`Model_Review_Brief_v2.3_2026-12-17.md`](Model_Review_Brief_v2.3_2026-12-17.md) (Round 5 post-`TTRXI` dress-rehearsal release with the verified `35`-file manifest, `VAL-314`, `ebs/01` `'VALIDATING'` constraint fix, Excel re-upload hardening, `ORA-20618` stale-batch guard, and `Batch #7` `31/31` `VERIFIED_IN_EBS` proof). Use the `v2.3` brief for all new external reviews.

# App 600 Phase 1 Overlay & Phase 2 EBS Cutover Loader (`v2.2`) — Independent External Model Review Brief

**Date:** 2026-12-17 (Updated post-TTRXI deploy & VAL-313 / Target-OU gate hardening)  
**Target Directory:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`  
**Review Round:** Round 4 (`v2.2` remediation following Round 3 reviews and settled challenges across `GPT-6`, `Opus 5.5`, `Kimi K3`, and `Ergo 1.0`, plus `VAL-313` & Target-OU pre-check gates)  
**Deployment Status:** **Part A (`APEXQ_AWS` — `GL_ACCOUNTS` + App `600`) deployed & live-verified** (`0` `USER_ERRORS`, `18/18` `XXCR_*` objects `VALID`, `13` APEX pages including Page `60` `P60_ALLOW_NONEMPTY_OU_YN`, `VAL-313` & `ORA-20609` verified on Project `81`). **Part B (EBS R12.2 DB kit `ebs/00`, `01`, `03`, `04`) deployed & live-verified on non-production `TTRXI`** (`AR_LOOKUPS` active `XXCR_ROLLOUT`, `BOLINF.XXCR_EBS_CUST_LOAD_STG` 127 cols / 3 valid indexes / `APPS` synonym & grants, `APPS.XXCR_EBS_CUST_LOAD_PKG` 2/2 `VALID` / 0 errors, both concurrent programs enabled and attached to `'Receivables All'` & `'AR Customer Master Group'`, cross-link `@tms` verified readable from `APEXQ_AWS`). `DTRXI4` and `PTRXI` remain undeployed.

---

## 1. Ready-to-Paste Prompt for Independent Reviewer Models

Copy and paste the block below to any external model (`GPT-6`, `Opus 5.5`, `Kimi K3`, `Ergo 1.0`, or a fresh reviewer) to run an independent Round 4 pre-deployment audit of `v2.2`:

```markdown
Perform an independent, adversarial pre-deployment code review of release candidate `v2.2` in `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`.

First read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Model_Review_Brief_v2.2_2026-12-16.md` in full, then inspect the actual source code of all 31 technical deliverables listed in §2 (plus parent repo context in `C:\Dev\Gravity-Apex\sql\` and `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` where needed).

Strict rules for your review:
1. Verify the SHA-256 checksums in §2 first so we know you audited the exact `v2.2` snapshot.
2. Do NOT read any other model's `v2.2` review files in this folder — keep your review 100% independent.
3. Read-only only: if you have database MCP access (`APEXQ_AWS`, `@ADG`, `@TMS`, `@TMS_DTRXI4`, `DTRXI4`), you may run strictly read-only dictionary/data queries (`SELECT`), but NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, and NEVER modify any code files.
4. Treat the 6 owner-locked decisions (`D-01`–`D-06`) in §3 and the settled Round 2 & Round 3 challenge items in §4 as closed scope. Do NOT re-raise withdrawn claims. Focus 100% on real remaining or newly introduced bugs inside the chosen architecture: compile errors, bind/SQL defects, data corruption, TCA/AR/IBY/MOAC violations, reconciliation/retry flaws, and APEX 26.2 runtime traps.
5. Verify every `v2.2` claimed fix in §5 directly against the code on disk.
6. Write your findings to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\<YourModelName>_App_600_Phase2_v2.2_Review_2026-12-16.md` using the output structure in §6.
```

---

## 2. Exact `v2.2` Deliverable Inventory & SHA-256 Baseline (`34` Technical Files)

| # | Relative Path (`app600_ebs_cutover_loader/`) | `v2.1 -> v2.2` Status | Lines | Verified `v2.2` SHA-256 |
|---:|---|---|---:|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | **MODIFIED in v2.2** | 240 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | **MODIFIED in v2.2** | 307 | `f952e61419fa8adad9d218a2cbf5c2ddf0a907cec20633eb530d308dcc549656` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | Unchanged from v2.1 | 141 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | **MODIFIED in v2.2** | 2,327 | `6cd94192cb73b5f41aa8f48dbb553fa89d176e6ef8ad6e9c652081e98b7110d8` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | **MODIFIED in v2.2** | 313 | `125b74fb81fe33683e7c59e600b7f7dd2a496272d048d027ecd9ec94177a7e43` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | **MODIFIED in v2.2** | 77 | `40b73e11056edd898e1886b50ea42542bc6c65ad9ee7b3654a42fe52d096d516` |
| 7 | `sql/02_xxcr_packages.sql` | **MODIFIED in v2.2** | 15,908 | `045a9575d898fe2c3768a8f9757bc6c5294893159e038dd3d277fd298f773159` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | **MODIFIED in v2.2** | 3,218 | `563d2f98c94def94f24ad370a1a7e29b45169c77d385a2a5ef3f48eaebf59d2e` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | **MODIFIED in v2.2** | 111 | `8fa32c0f9b5ecd8d200b883875c9c21d0b6f0e22e3ecb5d665375dd4b7c4660a` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | **MODIFIED in v2.2** | 1,903 | `6850770625767ac220df095f9ae04bc0f014a3de42c29d6a8100c2a816f91723` |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | **MODIFIED in v2.2** | 591 | `aa12593c57b3d59b81cf3c2cfd105f3f5b4778fdbf5a92a4ecdf2f23978230af` |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | **MODIFIED in v2.2** | 4,807 | `50edccf722899f8f2697db00e5da78850e6c3122eeac09ede17b3aca67f7b766` |
| 12b | `apexlang/cust-rollout/pages/p00040-find-duplicates.apx` | **MODIFIED in v2.2** | 1,246 | `b8d86364426a4ecdb79735d29fadbbca2843671866844f1bc12e46404df30989` |
| 12c | `apexlang/cust-rollout/pages/p00050-validation-phase.apx` | **MODIFIED in v2.2** | 601 | `3c5274a62808ce5ad8d185c66dc86237b2f8eca7e175576eb49bd2d74e3b6d3d` |
| 13 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | **MODIFIED in v2.2** | 1,553 | `f41c9e1fe5cb5929063e84c1190a1effc19cb7e4c13d006831f7017cae21a9c3` |
| 13b | `apexlang/cust-rollout/pages/p00080-security-admin.apx` | **MODIFIED in v2.2** | 1,867 | `c53aa4e1bbfdd0dc85b64790770cb2794993071124d1af865547aba69b5fc1d7` |
| 14 | `apexlang/cust-rollout/pages/p00090-about.apx` | **NEW in v2.2** | 1,396 | `728b64d3961a49fd050a26b8d5554135942444b87822ea22174cb9450041ae1b` |
| 14 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | Unchanged from v2.1 | 127 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 15 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | Unchanged from v2.1 | 21 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 16 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | Unchanged from v2.1 | 21 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 17 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | Unchanged from v2.1 | 21 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 18 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | Unchanged from v2.1 | 21 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | Unchanged from v2.1 | 21 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | Unchanged from v2.1 | 21 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | Unchanged from v2.1 | 21 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | Unchanged from v2.1 | 21 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | Unchanged from v2.1 | 21 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | Unchanged from v2.1 | 31 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | Unchanged from v2.1 | 21 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | Unchanged from v2.1 | 21 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | Unchanged from v2.1 | 21 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | Unchanged from v2.1 | 31 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | Unchanged from v2.1 | 21 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | Unchanged from v2.1 | 31 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | Unchanged from v2.1 | 21 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

---

## 3. Owner-Locked Scope & Architecture Decisions (`D-01` – `D-06`)

1. **`D-01` (`EXTEND_OU` Only — `NEW_ACCT` Out of Scope, Fail-Closed):** Existing active EBS accounts only (`create_cust_account`/`is_new_account` removed; account-level `PROF_AMT`/`CONTACT`/`PAYMENT_INSTR` excluded; shared-account and `REUSE_PERSON` attributes immutable).
2. **`D-02` (Option A — Sheet `5_Multi_Curr_Credit` Sole Credit-Limit Source):** All user edits occur in the downloaded Excel workbook; Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the sole editable credit-limit sheet and sole EBS credit-limit source; `HZ_CUSTOMER_PROFILES.STATUS = 'A'` enforced everywhere.
3. **`D-03` (Flexible End-to-End EBS Instance LOV):** `TTRXI` (`@TMS`, default for new projects), `DTRXI4` (`@TMS_DTRXI4`), and `PTRXI` (`@ADG` read-only, strictly for real Production rollouts).
4. **`D-04` (Lean Internal-Tool Controls):** `@can-edit-or-approve` + `XXCR_ACCESS_AUDIT`; `ON DELETE CASCADE` retained on `XXCR_EXPORT_BATCHES.PROJECT_ID`; single-table `HEADER` gate + FND incompatibilities; zero `SYS`/DBA grants on `APEXQ_AWS` (`PRAGMA AUTONOMOUS_TRANSACTION` + `SET TRANSACTION READ ONLY` / `SERIALIZABLE` snapshot isolation).
5. **`D-05` (`IBY_INSTRUMENT` Site-Use Scope + Polymorphic `FUNDS_CAPTURE` Filter):** `IBY_INSTRUMENT` supports `SHIP_TO` and any active Target-OU `SITE_USE` parent in `ebs/03`; `BILL_TO`-only applies strictly to `PROF_AMT` and `AR_RECEIPT_METHOD`. Extraction (`sql/02`), deploy cleanup (`sql/26`), and live verification (`sql/26`) strictly filter polymorphic IBY joins to `payment_flow = 'FUNDS_CAPTURE'`, `payment_function = 'CUSTOMER_PAYMENT'`, `org_type = 'OPERATING_UNIT'`, and `acct_site_use_id is not null`.
6. **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`ENABLED_FLAG = 'Y'`, `DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, `SUMMARY_FLAG = 'N'`, active dates, matching non-blank `target_bsv`) before `CUTOVER` (`ERROR` when missing even if COA Dynamic Insertion is `'Y'`).

---

## 4. Settled Round 2 & Round 3 Challenge Ledger (Do Not Re-Raise Withdrawn Claims)

- **Round 2 (Settled in `v2.1`):** `16 / 17` challenges withdrawn (`Ergo` 8/8, `Kimi` 4/4, `Opus` 2/2, `GPT-6` 2/3); `CH-GPT6-03` (`FND_LOOKUP_VALUES_PKG.UPDATE_ROW`) accepted and implemented in `ebs/00`.
- **Round 3 (Settled in `v2.2`):**
  - **`GPT-6`:** Conceded `CH-GPT6-R3-01` (filtered provenance backfill in `sql/02`) and `CH-GPT6-R3-03` (`ebs/02_xxcr_ebs_cust_load.ctl` left untouched; Sheet 5/7 numeric bounds enforced in `sql/02`). Partial on `CH-GPT6-R3-02` closed via active `IBY_PMT_INSTR_USES_ALL` date/owner check (`VAL-312` outside COA gate + `sql/26` deploy cleanup).
  - **`Opus 5.5`:** `3 / 3` challenges conceded (`N-3` stranded `VALIDATED` retry semantics, `N-1` IEEE-754 snap, `N-2`/`N-4`/`N-5` cleanly implemented).
  - **`Kimi K3`:** `4 / 4` challenges conceded while implementing all verified `High` and `Medium` items (`High 3, 5, 6, 7, 8, 9`; `Medium 10, 11, 12`).
  - **`Ergo 1.0`:** Direct remediation of all confirmed defects (`NB-02`, `NH-01..05`, `NM-01..06`, `NL-01..03`) while preserving untouched `ebs/02_xxcr_ebs_cust_load.ctl` and locked `D-01`/`D-04` boundaries.

---

## 5. `v2.2` Fix Matrix (Verify Directly in Code)

| Layer | File(s) | `v2.2` Changes Implemented (with Reviewer Cross-References) |
|---|---|---|
| **EBS Seed, Staging & Conc Reg** | `ebs/00`, `ebs/01`, `ebs/04`, `ebs/README` | Standardized `whenever sqlerror exit failure rollback` across all 4 EBS SQL scripts (`GPT-6 M2`, `Opus N-4`, `Kimi M12`); updated `ebs/04` `c_retry_description` and `ebs/README` for `HEADER='VALIDATING'`, `IMPORT Retry=Y` resuming stranded `VALIDATED` rows, and fresh full export after `VALIDATE`-only partial failure (`GPT-6 N15`, `Opus N-2, N-3`). `ebs/02` intentionally unchanged (`CH-GPT6-R3-03`, `Ergo N-22`). |
| **EBS Importer** | `ebs/03` | Replaced `PLS-00204` procedural PL/SQL `decode(...)` in `site_row` with null-safe `same_text`/`same_num` (`GPT-6 N01`); verified `0` `USER_ERRORS` and `2/2` `VALID` in `USER_OBJECTS`; `VALIDATE` commits `HEADER='VALIDATING'` upfront before passes run (`GPT-6 B5`); `IMPORT Retry=Y` resumes both `ERROR` and stranded `VALIDATED` rows (`Opus N-3`); `check_site_use_primary` & `site_use_row` enforce `hcasa.status='A'`, block all-`'N'` groups on empty Target OUs, and verify post-create `primary_flag` (`GPT-6 H4`, `Opus L-4`, `Ergo NH-02`); expanded `SKIPPED_EXISTS` across `SITE` (managed attributes/DFFs), `SITE_USE` (supplied `hz_cust_site_uses_all` + `hz_customer_profiles`), `PROF_AMT` (`exchange_rate_type`, `min_statement_amount`, `min_dunning_amount`), `CONTACT` (symmetric `primary_flag` + parenthesized `GEN`/`MOBILE`/`FAX` matching for no-email `NEW_PERSON`), `ACCT_RELATE` (active account + active party + `src_ebs_id_1`/`2`), and `IBY_INSTRUMENT` (positive integer & unique `order_of_pref` preflight, earlier-rank sibling gate, `order_of_preference` check) (`GPT-6 H3, H7, H8, H13 Pt 2, N02`, `Opus N-5`, `Kimi High 9, M11`, `Ergo NM-05, NM-06`). |
| **App 600 Core** | `sql/02` | Added `whenever sqlerror exit failure rollback`, filtered provenance backfill (`status not in ('DRAFT','EXTRACTING','CATCHING_UP','EXTRACT_ERROR')` + `last_validate_at = null`, `CH-GPT6-R3-01`), bottom recompile of `XXCR_AI_PKG`/`XXCR_CUTOVER_PKG` + `USER_OBJECTS` `VALID` check (`GPT-6 M2`, `Opus L-2, N-4`, `Kimi M12`); added `lock_project_row` & `supersede_export_batches` across mutating procedures (`GPT-6 H1, N04`, `Kimi High 5, 8`, `Ergo NH-03`); made `active_project_db_link` fail-closed returning `null` (`Ergo NH-04`); validated `l_user` upfront and cleaned up half-created scheduler jobs on error (`GPT-6 N03`, `Kimi High 3`, `Ergo NH-05`); fixed `[:space:]` email/GL regexes (`GPT-6 N06`, `Ergo NH-01`); added IEEE-754 float snap in `parse_num_clean` (`Opus N-1`), `Include='N'` & untouched-`REUSE_PERSON` bypass, Sheet 5/7 numeric bounds (`CH-GPT6-R3-03`), 60-col Excel parser (`col001..col060`, `GPT-6 N05`, `Ergo NB-02`), read-only styling & upload guards for Sheet 1 `F..M`, `EXCHANGE_RATE_TYPE`, `RELATIONSHIP_TYPE` + Sheet 3 `AX:AY` `"Y,N"` dropdown + Sheet 7 `Site-Use Location` (`GPT-6 N09, N14`), and null-safe `is_diff`/`is_num_diff` delta logging (`GPT-6 H10`); unified `last_validate_at`/`updated_at` timestamps and moved `xxcr_projects` updates before `validate_project` (`GPT-6 H10`); filtered `STEP D` to `BILL_TO` (`GPT-6 N07`) and `STEP E` to active accounts/parties (`GPT-6 N02`); added/aligned `VAL-204`/`300`/`304`/`305`/`307`/`308`/`309`/`312` (`GPT-6 M1, N02, N07`, `Kimi M10`, `CH-GPT6-R3-02`). |
| **App 600 Cutover & Recon** | `sql/26` | Standardized `whenever sqlerror exit failure rollback`; removed DB-link `when others` swallow in deploy cleanup + added active IBY date filter (`CH-GPT6-R3-02`, `Ergo NM-03, NM-04`); updated `clean_field` tab/CR/LF replacement (`Ergo NL-02`); added 15 idempotent `expected_*` columns on `XXCR_EXPORT_LINES`; enforced `target_ou_valid_yn='Y'`, `src_org_id<>tgt_org_id`, and `non_billto_prof_amt_cnt=0` across readiness & export; aligned `unsynced_limit_cnt` with `VAL-309`; filtered `PROF_AMT` export to `BILL_TO`; added `FOR UPDATE NOWAIT` on parent/superseded batches and superseded both `CUTOVER` & `DELTA_RETRY` on new `CUTOVER`; fixed `c_related_customers` & `BILL_TO` post-check (`GPT-6 H1, H14, M1, N07, N13`, `Kimi High 7`, `Ergo NH-03, NM-01, NM-02, NL-01, NL-03`); upgraded `verify_chunk` live verification across all 7 record types (`CUSTOMER` active party, `SITE` active party site + 3 attributes, `SITE_USE` supplied GL/term/profile/collector/credit_hold, `PROF_AMT` 5 fields, `CONTACT` `party_id` + `primary_flag`, `ACCT_RELATE` active counterpart & `src_ebs_id_2`, `IBY_INSTRUMENT` `order_of_preference`) and aligned `l_err_cnt`/`l_pend_cnt` with Page 60 (`GPT-6 H3, H7, H13 Pt 2, N02`, `Kimi High 6, M11`, `Ergo N-13, N-14, NM-05, NM-06`). |
| **APEX 26.2 UI** | `p00001`, `p00005`, `p00010`, `p00060` | `p00001`: added `btn-refresh-new-ebs-cache` (`REFRESH_NEW_EBS_CACHE`) on Create Project card and extended `run-refresh-ebs-cache` for both requests. `p00005`: added hidden `P5_LOADED_PROJECT_ID` to clear transient bulk inputs on project switch. `p00010`: relabeled Payment Instruments `TGT_LOCATION_CODE` to `Site-Use Location`, passed `'N'` to `resolve_active_project` on download, and pinned `P0_PROJECT_ID` in `P10_CUST_DL_URL`. `p00060`: added hidden `P60_LOADED_PROJECT_ID` to reset `P60_EXPORT_MODE`/`P60_EXPORT_NOTES` (and `P60_BATCH_ID` except on `DOWNLOAD_BATCH_DAT`) across any project switch, and filtered default `max(b.batch_id)` to `b.status <> 'SUPERSEDED'`. |

---

## 6. Offline Verification Results (`v2.2`) & Requested Review Output Format

### Offline Gates Passed (2026-12-16)
- **Gate 1 (`lint_plsql.py`):** `OK: lint clean across 1 file(s)` (exit `0`) on `ebs/00_apps_seed_hz_created_by_module.sql` and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
- **Gate 2 (120-Column Wire-Contract & `v2.2` Anti-Regression Audit):** `PASS` (exit `0`) — `ebs/02_xxcr_ebs_cust_load.ctl` byte-unchanged, `120/120` exact parity across `ebs/01`, `ebs/02`, `sql/26` `header_column_line`, and `sql/26` `build_120_line` (`119` `c_tab` separators); `whenever sqlerror exit failure rollback` in all 6 SQL scripts (`0` old `exit sql.sqlcode`); `0` procedural PL/SQL `decode()`; `0` `[^@\s` / `[^.\s` regex bugs; `0` `dbms_flashback` / `as of scn`; `col051..col060` in `sql/02`; all 15 `expected_*` columns in `sql/26`.
- **Gate 3 (Offline `SQLcl 26.3 /nolog` `apex validate -input`):** `Validation successful.` (exit `0`, `0` errors, `0` warnings across assembled App 600 overlaid with all **23** `.apx` files).
- **Gate 4 (`git status --short`):** `0` modified tracked files in `C:\Dev\Gravity-Apex`.

### Live Verification Completed (2026-12-17) & Remaining Dress-Rehearsal Steps
- **Completed Live:** `sql/02`, `sql/26`, and App `600` (`apex import`) deployed & verified on `APEXQ_AWS` (`VAL-313`, `Target OU Footprint`, `ORA-20609` non-empty OU gate tested live on Project `81`); `ebs/00`, `01`, `03`, `04` deployed & verified on non-production `EBS_TTRXI` (`TTRXI`) with cross-link `@tms` visibility confirmed from `APEXQ_AWS`.
- **Next (Wave `2E` Dress Rehearsal):** Export a `DRY_RUN` `.dat` batch from Page `60`, load into `TTRXI` via local `sqlldr` + `ebs/02_xxcr_ebs_cust_load.ctl`, run `XXCR_EBS_CUST_ROLLOUT_IMP` (`VALIDATE` -> `IMPORT`), and run Page `60` Reconciliation (`DTRXI4` & `PTRXI` remain undeployed).

### Requested Output Structure for `<YourModelName>_App_600_Phase2_v2.2_Review_2026-12-16.md`
1. **Audit Metadata & SHA-256 Verification** (confirm digests against §2 and list any read-only DB queries executed).
2. **Overall `v2.2` Verdict:** `GO FOR TTRXI DRESS REHEARSAL` **or** `HOLD — BLOCKERS REMAIN`.
3. **Round 3 Closure Audit:** List only Round 3 accepted items that are **`PARTIALLY CLOSED`** or **`STILL BROKEN`** (with exact `file:line` proof).
4. **New `v2.2` Findings (Ranked `Blocker` / `High` / `Medium` / `Low`):** Exact `file:line`, concrete failure mechanism, and lean fix consistent with `D-01`–`D-06`.
5. **Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`).**

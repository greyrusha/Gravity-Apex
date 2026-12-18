# App 600 Phase 1 Overlay & Phase 2 EBS Cutover Loader (`v2.3`) — Independent External Agent Review Brief

**Date:** 2026-12-17  
**Target Directory:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`  
**Review Round:** Round 5 (`v2.3` post-live-`TTRXI` dress-rehearsal hardening — following completed `APEXQ_AWS` deployment, `TTRXI` `Batch #6` defect remediation, and `TTRXI` `Batch #7` `31/31` end-to-end `VERIFIED_IN_EBS` proof)  
**Deployment Status:**
- **Part A (`APEXQ_AWS` — `GL_ACCOUNTS` + APEX 26.2 App `600`): DEPLOYED & LIVE-VERIFIED** (`0` `USER_ERRORS`, `18/18` `XXCR_*` DB objects `VALID`, `13` APEX pages including Page `60` Cutover/Recon & Page `90` About, `17/17` Interactive Grids with Cell Selection + Copy, `VAL-313`, `VAL-314`, `ORA-20609`, `ORA-20618`, and hardened Excel re-upload verified live on Project `81`).
- **Part B (Oracle EBS R12.2 Loader Kit — `ebs/00`, `01`, `03`, `04`): DEPLOYED & END-TO-END VERIFIED ON NON-PRODUCTION `TTRXI`** (`AR_LOOKUPS` active `XXCR_ROLLOUT`, `BOLINF.XXCR_EBS_CUST_LOAD_STG` 127 cols with `'VALIDATING'` in `CK1` / 3 valid indexes / `APPS` synonym & grants, `APPS.XXCR_EBS_CUST_LOAD_PKG` `2/2` `VALID` / `0` errors, both concurrent programs enabled and attached to `'Receivables All'` & `'AR Customer Master Group'`, cross-link `@tms` verified from `APEXQ_AWS`, and `Batch #7` completed `VALIDATE` -> `IMPORT` -> `RECONCILED_OK` with `31/31` `VERIFIED_IN_EBS`).
- **`DTRXI4` & `PTRXI`:** Remain **UNDEPLOYED** pending full-volume rehearsal and final sign-off.

---

## 1. Ready-to-Paste Prompt for Independent Reviewer Agents

Copy and paste the block below to any external agent/model to run an independent Round 5 pre-cutover code review of `v2.3`:

```markdown
Perform an independent, adversarial pre-cutover code review of release candidate `v2.3` in `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`.

First read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Model_Review_Brief_v2.3_2026-12-17.md` in full, then inspect the actual source code of all 35 technical deliverables listed in §2 (plus parent repo context in `C:\Dev\Gravity-Apex\sql\` and `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` where needed).

Strict rules for your review:
1. Verify all 35 SHA-256 checksums, byte sizes, and line counts in §2 first so we know you audited the exact `v2.3` snapshot.
2. Do NOT read any other model's review files in this folder — keep your review 100% independent.
3. Read-only only: if you have database MCP access (`APEXQ_AWS`, `@ADG`, `@TMS`, `@TMS_DTRXI4`, `EBS_TTRXI`, `DTRXI4`), you may run strictly read-only dictionary/data queries (`SELECT`), but NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, and NEVER modify any code files.
4. Treat the 6 owner-locked decisions (`D-01`–`D-06`) in §3 and the settled Round 2 & Round 3 challenge items in §4 as closed scope. Do NOT re-raise withdrawn claims. Focus 100% on real remaining or newly introduced bugs inside the chosen architecture: full-scale Production cutover risks (multi-thousand-row batches, chunk boundaries, partial-failure retries, concurrent operators, `DTRXI4`/`PTRXI` edge cases), compile/SQL/bind defects, data corruption, TCA/AR/IBY/MOAC violations, reconciliation/retry flaws, Excel re-upload regressions, and APEX 26.2 runtime traps.
5. Verify every `v2.3` claimed fix in §5 directly against the code on disk.
6. Write your findings to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\<YourModelName>_App_600_Phase2_v2.3_Review_2026-12-17.md` using the output structure in §6.
```

---

## 2. Exact `v2.3` Deliverable Inventory & SHA-256 Baseline (`35` Technical Files)

**Inventory Notes:**
- **Breakdown (`35` technical files):** `6` EBS kit files (`ebs/*`) + `2` App 600 database SQL scripts (`sql/*`) + `27` APEX 26.2 APEXlang overlay files (`9` pages + `1` navigation list + `17` shared LOVs).
- **Line-Count Convention:** `Lines` equals POSIX `wc -l` (newline count; all 35 files end with a trailing newline).
- **Dual-Tree Byte Parity:** All `27 / 27` `.apx` files under `app600_ebs_cutover_loader/apexlang/cust-rollout/` are **byte-identical** to their live counterparts in `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` (`57` total files = `27` overlay + `30` unchanged base files). Both `sql/02_xxcr_packages.sql` and `sql/26_xxcr_phase2_cutover_recon.sql` are **byte-identical** to `C:\Dev\Gravity-Apex\sql\`.
- **Legacy `v2.0` Bootstrap Artifacts (Not Deployed):** `sql/build_phase1_packages.py` (`206` lines, `11,344` bytes) and `sql/phase1_packages.patch` (`2,204` lines, `113,603` bytes) remain in `app600_ebs_cutover_loader/sql/` strictly for historical traceability and are superseded by canonical `sql/02_xxcr_packages.sql`.

| # | Relative Path (`app600_ebs_cutover_loader/`) | `v2.2 -> v2.3` Status | Lines | Bytes | Verified `v2.3` SHA-256 |
|---:|---|---|---:|---:|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | Unchanged from v2.2 | 240 | 7,636 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | **MODIFIED in v2.3** | 307 | 12,614 | `f952e61419fa8adad9d218a2cbf5c2ddf0a907cec20633eb530d308dcc549656` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | Unchanged from v2.1 | 141 | 6,056 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | Unchanged from v2.2 | 2,327 | 95,311 | `6cd94192cb73b5f41aa8f48dbb553fa89d176e6ef8ad6e9c652081e98b7110d8` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | Unchanged from v2.2 | 313 | 13,308 | `125b74fb81fe33683e7c59e600b7f7dd2a496272d048d027ecd9ec94177a7e43` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | Unchanged from v2.2 | 77 | 10,737 | `40b73e11056edd898e1886b50ea42542bc6c65ad9ee7b3654a42fe52d096d516` |
| 7 | `sql/02_xxcr_packages.sql` | **MODIFIED in v2.3** | 15,908 | 775,007 | `045a9575d898fe2c3768a8f9757bc6c5294893159e038dd3d277fd298f773159` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | **MODIFIED in v2.3** | 3,218 | 154,670 | `563d2f98c94def94f24ad370a1a7e29b45169c77d385a2a5ef3f48eaebf59d2e` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | Unchanged from v2.2 | 111 | 3,821 | `8fa32c0f9b5ecd8d200b883875c9c21d0b6f0e22e3ecb5d665375dd4b7c4660a` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | **MODIFIED in v2.3** | 1,903 | 60,680 | `6850770625767ac220df095f9ae04bc0f014a3de42c29d6a8100c2a816f91723` |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | Unchanged from v2.2 | 591 | 18,955 | `aa12593c57b3d59b81cf3c2cfd105f3f5b4778fdbf5a92a4ecdf2f23978230af` |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | **MODIFIED in v2.3** | 4,807 | 121,007 | `50edccf722899f8f2697db00e5da78850e6c3122eeac09ede17b3aca67f7b766` |
| 13 | `apexlang/cust-rollout/pages/p00040-find-duplicates.apx` | **MODIFIED in v2.3** | 1,246 | 35,209 | `b8d86364426a4ecdb79735d29fadbbca2843671866844f1bc12e46404df30989` |
| 14 | `apexlang/cust-rollout/pages/p00050-validation-phase.apx` | **MODIFIED in v2.3** | 601 | 16,191 | `3c5274a62808ce5ad8d185c66dc86237b2f8eca7e175576eb49bd2d74e3b6d3d` |
| 15 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | **MODIFIED in v2.3** | 1,553 | 46,376 | `f41c9e1fe5cb5929063e84c1190a1effc19cb7e4c13d006831f7017cae21a9c3` |
| 16 | `apexlang/cust-rollout/pages/p00080-security-admin.apx` | **MODIFIED in v2.3** | 1,867 | 58,749 | `c53aa4e1bbfdd0dc85b64790770cb2794993071124d1af865547aba69b5fc1d7` |
| 17 | `apexlang/cust-rollout/pages/p00090-about.apx` | **MODIFIED in v2.3** | 1,396 | 98,577 | `728b64d3961a49fd050a26b8d5554135942444b87822ea22174cb9450041ae1b` |
| 18 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | Unchanged from v2.1 | 127 | 2,342 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | Unchanged from v2.1 | 21 | 621 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | Unchanged from v2.1 | 21 | 612 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | Unchanged from v2.1 | 21 | 609 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | Unchanged from v2.1 | 21 | 615 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | Unchanged from v2.1 | 21 | 626 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | Unchanged from v2.1 | 21 | 615 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | Unchanged from v2.1 | 21 | 595 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | Unchanged from v2.1 | 21 | 618 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | Unchanged from v2.1 | 21 | 621 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | Unchanged from v2.1 | 31 | 1,023 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | Unchanged from v2.1 | 21 | 618 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | Unchanged from v2.1 | 21 | 612 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | Unchanged from v2.1 | 21 | 623 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 32 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | Unchanged from v2.1 | 31 | 1,035 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 33 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | Unchanged from v2.1 | 21 | 617 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 34 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | Unchanged from v2.1 | 31 | 1,017 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 35 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | Unchanged from v2.1 | 21 | 609 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

---

## 3. Owner-Locked Scope & Architecture Decisions (`D-01` – `D-06`)

1. **`D-01` (`EXTEND_OU` Only — `NEW_ACCT` Out of Scope, Fail-Closed):** Existing active EBS accounts only (`create_cust_account`/`is_new_account` removed; account-level `PROF_AMT`/`CONTACT`/`PAYMENT_INSTR` excluded; shared-account and `REUSE_PERSON` attributes immutable).
2. **`D-02` (Option A — Sheet `5_Multi_Curr_Credit` Sole Credit-Limit Source & Excel-Only Edits):** All user edits occur in the downloaded Excel workbook (APEX Interactive Grids are read-only with Cell Selection + Copy, except explicit warning `ACK_YN` sign-off on Page `50`); Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the sole editable credit-limit sheet and sole EBS credit-limit source; `HZ_CUSTOMER_PROFILES.STATUS = 'A'` enforced everywhere.
3. **`D-03` (Flexible End-to-End EBS Instance LOV):** `TTRXI` (`@TMS`, default for new projects — weekly Prod clone), `DTRXI4` (`@TMS_DTRXI4`, monthly Prod clone), and `PTRXI` (`@ADG` read-only, strictly for real Production rollouts).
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

## 5. `v2.3` Live-Hardening Fix Matrix & `v2.2` Foundation (Verify Directly in Code)

### A. New in `v2.3` (Live `APEXQ_AWS` + `TTRXI` Dress-Rehearsal Hardening, 2026-12-17)

| Layer | File(s) | `v2.3` Changes Implemented |
|---|---|---|
| **EBS Staging Constraint** | `ebs/01` | Added `'VALIDATING'` to `BOLINF.XXCR_EBS_CUST_STG_CK1` (`NEW`, `VALIDATING`, `VALIDATED`, `LOADED`, `SKIPPED_EXISTS`, `ERROR`) so `APPS.XXCR_EBS_CUST_LOAD_PKG` committing `HEADER = 'VALIDATING'` upfront before `VALIDATE` passes never hits `ORA-02290` (discovered live in `TTRXI` `Batch #6`). |
| **Active-Only EBS Extract, Catch-Up & Enrich** | `sql/02` | Hardened `extract_project_data` (`STEP 0`, `STEP 3`, `STEP 4`), `catchup_project_data` (`STEP 0`, Site-Uses, Contacts), and `enrich_project_api_data` (`STEP A`) to strictly require `STATUS = 'A'` across `HZ_CUST_SITE_USES_ALL`, `HZ_CUST_ACCT_SITES_ALL`, `HZ_PARTY_SITES`, `HZ_CUST_ACCOUNTS`, `HZ_PARTIES`, optional referenced `BILL_TO` lineage, and active/date-effective `CONTACT` relationships & person parties — preventing inactive EBS source party sites (like `SITE-25717601` in `Batch #6`) from leaking into staging. |
| **Pre-Cutover Remote Validation (`VAL-313`, `VAL-314`, `VAL-203`)** | `sql/02` | Added `VAL-313` (100-ID chunked remote Target-OU conflict & existing-customer footprint check against `hz_cust_acct_sites_all` + `hz_cust_site_uses_all`), added `VAL-314` (100-ID chunked remote active source EBS entity validation across `CUSTOMER`, `SITE` [`REUSE_PARTY_SITE` + source account site], `SITE_USE`, and `CONTACT` [`REUSE_PERSON`]), and tightened `VAL-203` parent-site `include_yn = 'Y'` joins. |
| **Excel Re-Upload, Cascade Deltas & Dup Scan** | `sql/02` | Fixed `process_excel_upload` on `1_Customers` to permit both system-managed `ACTION_CODE` values (`EXTEND_OU` and `SKIP`) while still blocking `NEW_ACCT`/invalid values; added `is_cust_excluded`, `is_site_excluded`, `is_site_use_excluded`, and `clamp_auto_excluded_child` across Tabs `2–7` to eliminate `N -> Y -> N` ping-pong deltas on already-auto-excluded children; added `CASCADE_EXCLUDE` & `CASCADE_RESTORE` delta logging in `cascade_exclusions` across all 6 child tables (`SITE`, `SITE_USE`, `CONTACT`, `MULTI_CURR`, `ACCT_RELATES`, `PAYMENT_INSTR`); fixed duplicate-review guardrails & integer ID Excel formatting (no thousands commas on ID columns like `SURV_STG_ID`); added dynamic `1,000`-customer sync-vs-background duplicate scan dispatch. |
| **Target-OU Gate & Stale-Batch Guard** | `sql/26` | Added `probe_target_ou_footprint` (`PRAGMA AUTONOMOUS_TRANSACTION` Target-OU customer/site/site-use counts + project overlap rendered in `readiness_summary_text`); added `ORA-20609` non-empty Target-OU export guard (`p_allow_nonempty_ou_yn = 'Y'` required for `DRY_RUN`/`CUTOVER`; `DELTA_RETRY` exempt); added `ORA-20618` stale-batch download guard blocking `.dat` downloads for `SUPERSEDED`/invalidated batches; superseded prior `DRY_RUN` batches on new `DRY_RUN` generation. |
| **APEX 26.2 UI & Help Sync** | `p00001`, `p00010`, `p00040`, `p00050`, `p00060`, `p00080`, `p00090` | `p00001`: added EBS instance indicator column to Home projects grid, defaulted pull-data EBS instance from project definition, and matched Business Unit refresh (`REFRESH_NEW_EBS_CACHE` / `REFRESH_EBS_CACHE`) to the active instance DB link. `p00040`: dynamic `<= 1k` sync vs `> 1k` background duplicate scan UX with `Check Status`. `p00060`: added `P60_ALLOW_NONEMPTY_OU_YN` switch ("Confirm Export into Non-Empty Target OU"), Target-OU Footprint readout, and stale-batch protection. `p00010`/`40`/`50`/`60`/`80`/`90`: enabled Interactive Grid Cell Selection + Clipboard Copy across all `17` IGs (retaining read-only grids per `D-02`). `p00090`: refreshed About/Help guide to `v2.3` (`VAL-313`, `VAL-314`, Target-OU gate, dynamic dup scan, and 6-step cutover workflow). |

### B. `v2.2` Foundation Carried Forward (Already Verified in Rounds 3–4)

- **EBS Kit (`ebs/00..04`, `ebs/README`):** All 4 EBS SQL scripts use `whenever sqlerror exit failure rollback`; `ebs/02_xxcr_ebs_cust_load.ctl` (`120` cols, UTF-8 LF-only, locale-independent `TO_NUMBER(..., 'NLS_NUMERIC_CHARACTERS=''.,''')`) intentionally unchanged (`CH-GPT6-R3-03`); `ebs/03` eliminates procedural PL/SQL `decode()`, commits `HEADER='VALIDATING'` upfront, resumes both `ERROR` and stranded `VALIDATED` rows on `IMPORT Retry=Y`, enforces `hcasa.status='A'` + all-`'N'` Target-OU guard + post-create `primary_flag` check, verifies full managed attribute/DFF equivalence on `SKIPPED_EXISTS` across all 7 record types (`SITE`, `SITE_USE`, `PROF_AMT`, `CONTACT` symmetric primary & parenthesized phone matching, active `ACCT_RELATE`, `IBY_INSTRUMENT` rank preflight & earlier-rank sibling gate), and guards concurrency via `DBMS_LOCK` + per-row `FOR UPDATE NOWAIT` + FND incompatibilities.
- **App 600 DB (`sql/02`, `sql/26`):** Zero `SYS`/DBA grants (`SET TRANSACTION READ ONLY` / `SERIALIZABLE` snapshot isolation); `whenever sqlerror exit failure rollback` + post-compile `USER_ERRORS = 0` & `USER_OBJECTS = VALID` checks (`sql/02` also recompiles `XXCR_AI_PKG` & `XXCR_CUTOVER_PKG`); `lock_project_row` & `supersede_export_batches` on mutating actions; fail-closed `active_project_db_link`; 60-column Excel parser (`col001..col060`) with IEEE-754 float snap, Sheet 5/7 bounds, and POSIX `[:space:]` email/GL regexes; `VAL-204`/`300`/`304`/`305`/`307`/`308`/`309`/`310`/`311`/`312`; `15` `expected_*` columns on `XXCR_EXPORT_LINES`; authenticated dynamic-link `reconcile_batch` with single-HEADER + exact-row-count (`ORA-20626`) checks and live 7-entity Target-OU verification.
- **APEX 26.2 UI (`p00000`, `p00005`, `p00010`, `p00060`, `navigation-menu`, `17` LOVs):** `[EBS_INSTANCE]` switcher prefix; link-filtered shared LOVs (`lov-ebs-*`); `P5_LOADED_PROJECT_ID` & `P60_LOADED_PROJECT_ID` cross-project resets; `Site-Use Location` labeling; fail-closed `P10` download URL; non-`SUPERSEDED` default batch selection.

---

## 6. Verification Evidence (`v2.3`), Cutover Checklist & Requested Review Output Format

### A. Offline Verification Gates Passed
- **PL/SQL Static Lint (`lint_plsql.py`):** Clean (`exit 0`) on `ebs/00_apps_seed_hz_created_by_module.sql` and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
- **120-Column Wire-Contract & Anti-Regression Parity:** Exact `120/120` column parity across `ebs/01`, `ebs/02` (byte-unchanged from `v2.1`), and `sql/26` (`header_column_line` + `build_120_line` `p01..p120`, `119` `c_tab` separators); `whenever sqlerror exit failure rollback` in all 6 SQL scripts; `0` procedural PL/SQL `decode()`; `0` `dbms_flashback` / `as of scn`; `col051..col060` in `sql/02`; all 15 `expected_*` columns in `sql/26`.
- **Offline APEX 26.2 Validation (`SQLcl 26.3 /nolog` -> `apex validate -input`):** `Validation successful.` (`0` errors, `0` warnings across the assembled App `600` tree containing all `27` overlay + `30` base `.apx` files).
- **Dual-Tree Byte Parity:** Verified `27/27` `.apx` files and `2/2` SQL files byte-identical between `app600_ebs_cutover_loader/` and `C:\Dev\Gravity-Apex\`.

### B. Live `APEXQ_AWS` + `TTRXI` End-to-End Dress-Rehearsal Proof (2026-12-17)
Tested end-to-end on **Project `81` (`TTRXI_NL973_CONVERSION`)** migrating from Source OU `30210` (`NL973`) to Target OU `45683` (`Genie Industries BV`, Ledger `29589`, COA `51014`, BSV `974`) on non-production `TTRXI`:
1. **`Batch #6` (Pre-`v2.3` Diagnostic Run):** Surfaced `ORA-02290` (`'VALIDATING'` missing in `XXCR_EBS_CUST_STG_CK1`), inactive source EBS party site `SITE-25717601` (`SITE 74037` + `SITE_USE 72530, 72531`), and Excel re-upload `ACTION_CODE` / auto-excluded-child ping-pong deltas — all fixed and re-deployed to `APEXQ_AWS` & `TTRXI` (`0` `USER_ERRORS`, `18/18` `VALID`).
2. **Post-Fix Validation (`validate_project(81)`):** `VAL-314` caught the exact `3` inactive source rows (`SITE 74037`, `SITE_USE 72530`, `SITE_USE 72531`) with `0` false positives; `VAL-313` caught existing Target-OU `45683` `SHIP_TO` overlap (`1270480` / `17334423`); Excel re-upload cleanly excluded inactive/conflicting rows with accurate `CASCADE_EXCLUDE` deltas and `0` errors.
3. **`Batch #7` (`DRY_RUN` End-to-End Proof):**
   - Exported `XXCR_TTRXI_NL973_CONVERSION_B7_DRY_RUN.dat` (`12,008` bytes, `33` lines, `120` fields/line, SHA-256 `f4875d293d202e36d8f527da8b204e4c656cbd0f3075d1c5184e600617864f7a`) and staged `32` `NEW` rows (`1` `HEADER` + `31` detail rows) into `BOLINF.XXCR_EBS_CUST_LOAD_STG` on `TTRXI` via `sqlldr` + `ebs/02_xxcr_ebs_cust_load.ctl`.
   - **`XXCR_EBS_CUST_ROLLOUT_IMP` (`VALIDATE`, `Request ID 1867825320`):** `31 / 31` detail rows + `HEADER` = `VALIDATED` (`0` errors).
   - **`XXCR_EBS_CUST_ROLLOUT_IMP` (`IMPORT`, `Request ID 1867825642`):** `31 / 31` complete (`0` errors) — `5` `CUSTOMER` `SKIPPED_EXISTS`, `6` `SITE` `LOADED` (`26168199..26168204`), `12` `SITE_USE` `LOADED` (`17457985..17457996` + profiles `31644380..31644385`), `8` `PROF_AMT` `LOADED` (`19782637..19782644`).
   - **Page `60` — `3. Run EBS Reconciliation`:** Batch `#7` = **`RECONCILED_OK`** (`31 / 31` rows **`VERIFIED_IN_EBS`**).

### C. EBS Functional Cutover Prerequisites (Non-Code Setup Checklist Discovered on `TTRXI`)
Reviewers should note these environment-setup prerequisites (outside App 600 code) required before any new Target OU goes live in `TTRXI` / `DTRXI4` / `PTRXI`:
1. **App-Tier Control File:** Copy `ebs/02_xxcr_ebs_cust_load.ctl` to `$XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl` (`chmod 644`) so EBS concurrent program `XXCR_EBS_CUST_LOAD_LDR` runs on the server (local Windows `sqlldr` was used only for `TTRXI` dress rehearsal).
2. **Flexfield Compilation:** Run `FDFCMPD` if any new DFF/KFF segments are introduced for the Target OU.
3. **Terex Custom OAF `BILL_TO` Visibility Lookup (`TREX_BILL_TO_ENABLED_RESP`):** Terex's site-level OAF customization (`/oracle/apps/ar/cusstd/acctSite/webui/customizations/site/0/ArAcctSiteOverviewPG`) checks `FND_LOOKUP_VALUES` for `LOOKUP_TYPE = 'TREX_BILL_TO_ENABLED_RESP'` with `SYSDATE BETWEEN start_date_active AND NVL(end_date_active, sysdate+1)` (note: **`START_DATE_ACTIVE` MUST be non-null**). If a new Target-OU AR responsibility (e.g. `69421` `NL974 AR Customer Master`) is missing from that lookup, the OAF page silently appends `and SITE_USE_CODE != 'BILL_TO'` and hides valid active `BILL_TO` site uses in the UI even though they exist in `HZ_CUST_SITE_USES_ALL`.
4. **Terex Inventory Org Lookup (`TREX_ARC_INV_ORG`):** Ensure the new Target `ORG_ID` (e.g. `45683`) is seeded in `TREX_ARC_INV_ORG` if required by Terex AR/OM customizations.

### D. Requested Output Structure for `<YourModelName>_App_600_Phase2_v2.3_Review_2026-12-17.md`
1. **Audit Metadata & SHA-256 Verification:** Confirm all `35 / 35` digests, byte sizes, and line counts against §2 and list any read-only DB queries executed.
2. **Overall `v2.3` Verdict:** `GO FOR FULL-VOLUME TTRXI / DTRXI4 REHEARSAL & PROD PREP` **or** `HOLD — BLOCKERS REMAIN`.
3. **`v2.3` Fix Verification:** Confirm each `v2.3` live-hardening fix in §5A against exact `file:line`; flag any item that is `PARTIALLY CLOSED` or `STILL BROKEN`.
4. **New or Remaining Findings (Ranked `Blocker` / `High` / `Medium` / `Low`):** Exact `file:line`, concrete failure mechanism (especially at full-volume cutover scale, retries, `CONTACT`/`ACCT_RELATE`/`PAYMENT_INSTR` paths not exercised by the 31-row `Batch #7` subset, or `DTRXI4`/`PTRXI` switchover), and a lean fix consistent with `D-01`–`D-06`.
5. **Top 5 Full-Volume `TTRXI` / `DTRXI4` Rehearsal Tests** (specifically targeting paths not exercised by the 31-row `Batch #7`, e.g., `CONTACT`, `ACCT_RELATE`, `PAYMENT_INSTR`, `DELTA_RETRY`, large `> 1,000`-customer batches, and concurrent operators).

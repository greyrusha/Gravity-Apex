> **Superseded by `v2.2`:** This `v2.1` brief has been superseded by [Model_Review_Brief_v2.2_2026-12-16.md](Model_Review_Brief_v2.2_2026-12-16.md) following Round 3 challenge settlement and remediation. Retain this file for historical Round 3 audit traceability only.

# App 600 Phase 1 Overlay & Phase 2 EBS Cutover Loader (`v2.1`) — Independent External Model Review Brief

**Date:** 2026-12-16  
**Target Directory:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`  
**Review Round:** Round 3 (`v2.1` remediation following Round 2 reviews and formal challenge settlement across `GPT-6`, `Opus 5.5`, `Kimi K3`, and `Ergo 1.0`)  
**Deployment Status:** Offline-verified only (`lint_plsql.py`, `25/25` wire-contract & anti-regression checks, `SQLcl 26.3 apex validate` across all `23` `.apx` overlays, `git status` clean). **Not yet deployed or executed** on `APEXQ_AWS`, `TTRXI`, `DTRXI4`, or `PTRXI`.

---

## 1. Ready-to-Paste Prompt for Independent Reviewer Models

Copy and paste the block below to each external model (`GPT-6`, `Opus 5.5`, `Kimi K3`, `Ergo 1.0`, or any fresh model) to run an independent, apples-to-apples Round 3 audit:

```markdown
Perform an independent, adversarial pre-deployment code review of release candidate `v2.1` in `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\`.

First read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Model_Review_Brief_v2.1_2026-12-16.md` in full, then inspect the actual source code of all 31 technical deliverables listed in §2 (plus parent repo context in `C:\Dev\Gravity-Apex\sql\` and `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` where needed).

Strict rules for your review:
1. Verify the SHA-256 checksums in §2 first so we know you audited the exact `v2.1` snapshot.
2. Do NOT read any other model's `v2.1` review files in this folder — keep your review 100% independent.
3. Read-only only: if you have database MCP access (`APEXQ_AWS`, `@ADG`, `@TMS`, `@TMS_DTRXI4`, `DTRXI4`), you may run strictly read-only dictionary/data queries (`SELECT`), but NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, and NEVER modify any code files.
4. Treat the 6 owner-locked decisions (`D-01`–`D-06`) in §3 and the 16 settled/withdrawn Round 2 challenge items in §4 as closed scope. Do NOT re-raise withdrawn claims. Focus 100% on real remaining or newly introduced bugs inside the chosen architecture: compile errors, bind/SQL defects, data corruption, TCA/AR/IBY/MOAC violations, reconciliation/retry flaws, and APEX 26.2 runtime traps.
5. Verify every `v2.1` claimed fix in §5 directly against the code on disk.
6. Write your findings to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\<YourModelName>_App_600_Phase2_v2.1_Review_2026-12-16.md` using the output structure in §6.
```

---

## 2. Exact `v2.1` Deliverable Inventory & SHA-256 Baseline (`31` Technical Files)

| # | Relative Path (`app600_ebs_cutover_loader/`) | `v2 -> v2.1` Status | Lines | Verified `v2.1` SHA-256 |
|---:|---|---|---:|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | **MODIFIED in v2.1** | 240 | `fa06d3dfd33dbf18105bc48f5172adbc2ec496c619b624190dccc84d75dc6ca1` |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | Unchanged from v2 | 255 | `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | **MODIFIED in v2.1** | 141 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | **MODIFIED in v2.1** | 2,095 | `4ab89e420cbd877a58657da3b94471a870202bec7c0cb96c9d2af3fd06d2e394` |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | Unchanged from v2 | 309 | `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | **MODIFIED in v2.1** | 78 | `b1a1257de4876ff29c845b8356f848669fea217107ead752940978baab8ad2c4` |
| 7 | `sql/02_xxcr_packages.sql` | **MODIFIED in v2.1** | 13,872 | `045268bd5ef2704a42de2036f1fd3f2a1e9d86880333c1f18574fa660091732e` |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | **MODIFIED in v2.1** | 2,800 | `a2134fe4d35424a2a2edd7b0fb9e06646d62e8e2169ed7d81f3f14754aec0e26` |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | Unchanged from v2 | 104 | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | **MODIFIED in v2.1** | 1,751 | `5fed20a246f2c7a4331685f012be3910b5952b43da909f225b46b7f4f7b1bfdd` |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | **NEW in v2.1** | 570 | `ca99894f73774aba7e538d98537f8e35e0de6a31f3211edec8bf9abfe691642c` |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | Unchanged from v2 | 4,705 | `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| 13 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | **MODIFIED in v2.1** | 1,410 | `fced893bb4c02950d2d7b405a42d1fa62fbf049becdd6d373110676f602c72b0` |
| 14 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | Unchanged from v2 | 127 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| 15 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | **NEW in v2.1** | 21 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| 16 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | **NEW in v2.1** | 21 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| 17 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | **NEW in v2.1** | 21 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| 18 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | **NEW in v2.1** | 21 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | **NEW in v2.1** | 21 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | **NEW in v2.1** | 21 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | **NEW in v2.1** | 21 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | **NEW in v2.1** | 21 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | **NEW in v2.1** | 21 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | **NEW in v2.1** | 31 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | **NEW in v2.1** | 21 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | **NEW in v2.1** | 21 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | **NEW in v2.1** | 21 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | **NEW in v2.1** | 31 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | **NEW in v2.1** | 21 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | **NEW in v2.1** | 31 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | **NEW in v2.1** | 21 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

---

## 3. Owner-Locked Scope & Architecture Decisions (`D-01` – `D-06`)

1. **`D-01` (`EXTEND_OU` Only — `NEW_ACCT` Out of Scope, Fail-Closed):** Existing active EBS accounts only (`create_cust_account`/`is_new_account` removed; account-level `PROF_AMT`/`CONTACT`/`PAYMENT_INSTR` excluded; shared-account and `REUSE_PERSON` attributes immutable).
2. **`D-02` (Option A — Sheet `5_Multi_Curr_Credit` Sole Credit-Limit Source):** All user edits occur in the downloaded Excel workbook; Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the sole editable credit-limit sheet and sole EBS credit-limit source; `HZ_CUSTOMER_PROFILES.STATUS = 'A'` enforced everywhere.
3. **`D-03` (Flexible End-to-End EBS Instance LOV):** `TTRXI` (`@TMS`, default for new projects), `DTRXI4` (`@TMS_DTRXI4`), and `PTRXI` (`@ADG` read-only, strictly for real Production rollouts).
4. **`D-04` (Lean Internal-Tool Controls):** `@can-edit-or-approve` + `XXCR_ACCESS_AUDIT`; `ON DELETE CASCADE` retained on `XXCR_EXPORT_BATCHES.PROJECT_ID`; single-table `HEADER` gate + FND incompatibilities; no cryptographic manifests, multi-table EBS release tables, or pre/post IBY version snapshots.
5. **`D-05` (`IBY_INSTRUMENT` Site-Use Scope + Polymorphic `FUNDS_CAPTURE` Filter):** `IBY_INSTRUMENT` supports `SHIP_TO` and any active Target-OU `SITE_USE` parent in `ebs/03`; `BILL_TO`-only applies strictly to `PROF_AMT` and `AR_RECEIPT_METHOD`. Extraction (`sql/02`), deploy cleanup (`sql/26`), and live verification (`sql/26`) strictly filter polymorphic IBY joins to `payment_flow = 'FUNDS_CAPTURE'`, `payment_function = 'CUSTOMER_PAYMENT'`, `org_type = 'OPERATING_UNIT'`, and `acct_site_use_id is not null`.
6. **`D-06` (Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover):** All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`ENABLED_FLAG = 'Y'`, `DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, `SUMMARY_FLAG = 'N'`, active dates, matching non-blank `target_bsv`) before `CUTOVER` (`ERROR` when missing even if COA Dynamic Insertion is `'Y'`).

---

## 4. Settled Round 2 Challenge Outcomes (Do Not Re-Raise Withdrawn Claims)

- **16 / 17 Round 2 challenges were conceded and withdrawn** across `Ergo 1.0` (`8/8`: `N-04`, `N-14`, `B-02`, `B-04` blocker, `N-03`, `N-16`, `N-20`, `N-24`, `N-29`), `Kimi K3` (`4/4`: `CH-KIMI-01`..`04`), `Opus 5.5` (`2/2`: `CH-OPUS-01`..`02`), and `GPT-6` (`2/3`: `CH-GPT6-01` `BILL_TO`-only IBY, `CH-GPT6-02` `H13` Pt 2 pre/post IBY snapshots).
- **1 / 17 valid `ALL_SOURCE` rebuttal accepted (`CH-GPT6-03`):** `APPS.FND_LOOKUP_VALUES_PKG.UPDATE_ROW` updates `ENABLED_FLAG`, `START_DATE_ACTIVE`, and `END_DATE_ACTIVE` across all languages while scoping translations — implemented in `ebs/00` in `v2.1`.
- **Polymorphic IBY Discovery (GPT-6):** `IBY_PMT_INSTR_USES_ALL.EXT_PMT_PARTY_ID` is polymorphic (`EXT_PAYER_ID` for `FUNDS_CAPTURE` vs `EXT_PAYEE_ID` for `DISBURSEMENTS`); fixed in `sql/02` extraction and `sql/26` deploy cleanup + reconciliation.

---

## 5. `v2.1` Fix Matrix (Verify Directly in Code)

| Layer | File(s) | `v2.1` Changes Implemented |
|---|---|---|
| **EBS Seed & Loader** | `ebs/00`, `ebs/02`, `ebs/README` | `ebs/00` uses `fnd_lookup_values_pkg.update_row(...)` for disabled/expired rows and commits only after `ar_lookups` assertion (`CH-GPT6-03`). `ebs/02` adds locale-independent `TO_NUMBER(..., 'NLS_NUMERIC_CHARACTERS=''.,''')` on all 6 `DECIMAL EXTERNAL` fields. `ebs/README` documents `D-05` and the `HEADER = 'ERROR'` retry gate. |
| **EBS Importer** | `ebs/03` | Fixes swapped `CUSTOMER` ID predicate (`hca.cust_account_id=r.src_ebs_id_1 and hca.party_id=r.src_ebs_id_2`); enforces 32-hex `batch_uuid`, `export_mode` whitelist, `CUTOVER`-only-on-`PTRXI`, `VALIDATE Retry=Y` non-empty check, `HEADER = 'VALIDATED'` required for both `IMPORT` modes (`VALIDATE` failure sets `HEADER = 'ERROR'`, partial `IMPORT` preserves `'VALIDATED'`); allows any active Target-OU `SITE_USE` parent on `IBY_INSTRUMENT` (`D-05`); rejects contradictory `AR_RECEIPT_METHOD` `(primary_flag, order_of_pref)` and enforces symmetric primary check; captures real `x_cust_acct_relate_id` via 6-arg `create_cust_acct_relate` + 4-attribute & single-row check; enforces `hcp.status='A'` + ambiguity/inactive checks in `profile_id()` and preflight duplicate `PROF_AMT` currency check; blocks secondary `SITE_USE` creation when a batch `'Y'` sibling exists and no active EBS primary exists; removes `ood.operating_unit` filter on warehouses (`Opus L-5`); tightens `REUSE_PARTY_SITE`, existing `SITE_USE`, no-email `NEW_PERSON` replay, and deterministic `PAYMENT_INSTR` pass ordering (`order_of_pref asc nulls last, seq_no`). |
| **App 600 Core** | `sql/02` | Prepends `set define off`; idempotently adds `db_link_name` to `XXCR_EBS_OU_CACHE` (composite PK `(db_link_name, org_id)`, explicit 11-col insert) and `XXCR_EBS_REF_LOVS` (link-leading `UK1`/`IX2`) and `extracted_db_link_name`/`extracted_src_org_id` to `XXCR_PROJECTS`; exposes `active_project_db_link`, autonomous `ensure_ebs_caches`, and atomic `prepare_and_start_extract_job`; removes OU striping on `'WAREHOUSE'`; filters polymorphic IBY joins strictly to `FUNDS_CAPTURE`/`CUSTOMER_PAYMENT`/`OPERATING_UNIT`/`acct_site_use_id is not null` + `instrument_type` dedup; adds `jtf_rs_resource_extns_vl` salesrep fallback; enforces `D-06` (`detail_posting_allowed_flag='Y'`, missing CCID = `ERROR`, blank `tgt_bsv` = `ERROR`); skips `assert_db_link_exists` when `tgt_coa_id is null`; adds `VAL-310` & `VAL-311` + aligned `VAL-309`; guards shared-account/`REUSE_PERSON` edits in `process_excel_upload`; logs all persisted `3_Site_Uses` edits with normalized diff; stops stamping `last_validate_at` on warning ack (`p_stamp_validated_yn`); appends post-compile `USER_ERRORS` assertion. |
| **App 600 Cutover** | `sql/26` | Adds `whenever sqlerror exit sql.sqlcode rollback`, zero-grant autonomous `SET TRANSACTION READ ONLY` / `SERIALIZABLE` single-SCN snapshot isolation (eliminating `SYS.DBMS_FLASHBACK` / `AS OF SCN` completely) with `ORA-00054`/`ORA-08177` (`-20609`) retry handling, hardened `db_link_name` check-constraint swap, project/link-scoped cleanup including legacy account-level & non-`FUNDS_CAPTURE` IBY rows + `COMMIT`; tightens `read_readiness` (`status`, `extracted_db_link_name`/`src_org_id`, `D-06` `tgt_bsv`, `greatest(updated_at, user_updated_at)`); sorts `PAYMENT_INSTR` export by `order_of_pref asc nulls last`; rejects `SUPERSEDED` on download/retry/reconcile; enforces terminal parent states, separate `l_retry_subject_rows`, and full ancestor closure on `DELTA_RETRY`; adds `p_project_id` ownership check, strict 1-row remote `HEADER` + detail count authentication (`-20626`), full evidence column reset, `STG_VALIDATED` mapping, and full parent-lineage + attribute + flag + `FUNDS_CAPTURE` live verification in `verify_chunk`. |
| **APEX 26.2 UI** | `p00001`, `p00005`, `p00060`, 17 `lov-ebs-*.apx` | `p00001`: defaults new projects to `TMS` (`TTRXI`), cascading link-filtered OU `selectList`s (`cascadingLov`), link-scoped cache counts, atomic `prepare_and_start_extract_job`, Catch-Up instance-switch guard. `p00005` + 17 `lov-ebs-*.apx`: filter all `xxcr_ebs_ou_cache`/`xxcr_ebs_ref_lovs` queries by `active_project_db_link` (and unlock cross-OU warehouses in `lov-ebs-warehouses.apx`). `p00060`: fixes embedded comma in `P60_RECON_FILTER` + fallback + `STG_VALIDATED`, clarifies `DRY_RUN` label + resets on `SWITCH_PROJECT`, passes `P0_PROJECT_ID,P60_BATCH_ID` on download redirect, passes `p_project_id` to `reconcile_batch`, scopes `handle-p60-actions` to the 4 action requests. |

---

## 6. Offline Verification Results (`v2.1`) & Requested Review Output Format

### Offline Gates Passed (2026-12-16)
- **Gate 1 (`lint_plsql.py`):** `OK: lint clean across 2 file(s)` (exit `0`) on `ebs/00` & `ebs/03`.
- **Gate 2 (120-Column Wire-Contract & `v2.1` Anti-Regression Audit):** `25/25 PASS` (exit `0`).
- **Gate 3 (Offline `SQLcl 26.3 /nolog` `apex validate`):** `Validation successful.` (exit `0`, `0` errors, `0` warnings across assembled App 600 overlaid with all **23** `.apx` files).
- **Gate 4 (`git status --short`):** `0` modified tracked files in `C:\Dev\Gravity-Apex`.

### NOT Yet Run (Awaiting Explicit Deployment Approval — Wave `2E`)
- Live compilation of `sql/02`, `sql/26`, `ebs/00`–`ebs/04`, live `apex import`, `sqlldr`, and `TTRXI` end-to-end dress rehearsal (zero `SYS`/DBA grants required on `APEXQ_AWS`).

### Requested Output Structure for `<YourModelName>_App_600_Phase2_v2.1_Review_2026-12-16.md`
1. **Audit Metadata & SHA-256 Verification** (confirm digests against §2 and list any read-only DB queries executed).
2. **Overall `v2.1` Verdict:** `GO FOR TTRXI DRESS REHEARSAL` **or** `HOLD — BLOCKERS REMAIN`.
3. **Round 2 Closure Audit:** List only Round 2 accepted items that are **`PARTIALLY CLOSED`** or **`STILL BROKEN`** (with exact `file:line` proof).
4. **New `v2.1` Findings (Ranked `Blocker` / `High` / `Medium` / `Low`):** Exact `file:line`, concrete failure mechanism, and lean fix consistent with `D-01`–`D-06`.
5. **Top 5 Live `TTRXI` Dress-Rehearsal Tests (`Wave 2E`).**

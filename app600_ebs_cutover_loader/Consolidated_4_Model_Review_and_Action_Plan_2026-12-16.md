# App 600 Phase 2 EBS Cutover Loader — Consolidated 4-Model Review, Fact-Checked Challenges & Phased Action Plan

**Date:** 2026-12-16  
**Reviewed Baseline:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\` (10 deliverable files + [App_600_Phase2_EBS_Cutover_Summary.md](App_600_Phase2_EBS_Cutover_Summary.md))  
**Source Reviews Consolidated:**
1. [Opus_App_600_Phase2_Review_2026-12-16.md](Opus_App_600_Phase2_Review_2026-12-16.md) (`116` lines)
2. [Astra_App_600_Phase2_Predeployment_Review_2026-12-16.md](Astra_App_600_Phase2_Predeployment_Review_2026-12-16.md) (`198` lines)
3. [Kimi_App_600_Phase2_Independent_Source_Review_2026-12-16.md](Kimi_App_600_Phase2_Independent_Source_Review_2026-12-16.md) (`468` lines)
4. [Ergo_Deep_Review_Findings_2026-12-16.md](Ergo_Deep_Review_Findings_2026-12-16.md) (`743` lines)

**Live Read-Only Verification Endpoints Used for Fact-Checking:**
- `APEXQ_AWS` (`GL_ACCOUNTS` on `QTRXAPX`, Oracle AI Database `23.26.3.0.0`, APEX `26.2.0`)
- `@ADG` (`PTRXI` Production EBS Standby via `APEXQ_AWS`, read-only)
- `DTRXI4` (`APPS`, Oracle EBS `R12.2.6` on Oracle DB `19.32.0.0.0`, `UTF8`, `BYTE` semantics)
- *Zero DDL, DML, package compilation, concurrent submission, or APEX import was executed.*

**Baseline SHA-256 Fingerprints Reviewed Across All 4 Models:**

| File | SHA-256 |
|---|---|
| [sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql) | `d6d0123d591272b9e4494a36a73d7256033edeedd0fa4a8121dd34ad25d539d3` |
| [ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) | `a92a7991bfc8966cbaf1b2eb042b5e45d9329239989a5817c7b2acd4b0e4b6c6` |
| [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl) | `45561c1b8546017b56d0d9c13956e762ae0e1a0245dafcb4694de0a529bfe370` |
| [ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) | `d95cd4dcf80ebb5aeb91df1739c821d23f5f27ed6968e75d0bbda161264d677b` |
| [ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql) | `0cd34ad2cef20581c0ff0255e293e80be4731d21e27d89bb1d9f430f6143cd2a` |
| [apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx](apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx) | `ee2d77db8ac2a37913f13fe8d41f8e74c305d790f23aa96fe98d8154f4ec8085` |

> **Overall Release Verdict:** **HOLD DEPLOYMENT** of release candidate `v1`. All four reviewers agree—and live read-only dictionary verification confirms—that the high-level architecture is sound (zero EBS write credentials in APEX, immutable 120-column flat-file handoff, independent EBS operator invoking create-only public TCA/AR/IBY APIs), **but** both PL/SQL packages contain confirmed compile blockers (`ORA-00942`, `ORA-00902`, `PLS-00231`, `ORA-00904`, `PLS-00302`) alongside real wire-contract (`CRLF`), credit-limit, primary-ordering, duplicate-survivor, reconciliation, retry, and Page 60 defects. At the same time, **live `DTRXI4` and `APEXQ_AWS` fact-checking refutes or materially corrects 7 specific claims across the reviews** (most notably `Ergo B6`'s false claim that `XBOL` concurrent programs execute as `BOLINF`, and both `Opus M2` and `Astra 10` on `HZ_CUST_ACCOUNT_ROLE_V2PUB` / `HZ_ACCOUNT_VALIDATE_V2PUB` primary-contact behavior).

---

## 1. Review Provenance & Independence Audit

Understanding *how* each model reviewed the kit is essential before treating agreement across 4 documents as 4 independent votes.

| Reviewer | Length | Live DB Endpoints Queried | Independent of Other Reviews? | Findings Structure | Signature Unique Catches | Key Blind Spots / Errors |
|---|---:|---|---|---|---|---|
| **Opus** ([file](Opus_App_600_Phase2_Review_2026-12-16.md)) | 116 lines | `APEXQ_AWS`, `@ADG` (`PTRXI`) *(did not connect to `DTRXI4`)* | **Yes** | `B1–B5`, `Prereq`, `H1–H4`, `M1–M11` | China OU `RA_SITE_USES_HZ` `ATTRIBUTE19`/`ATTRIBUTE21` (`H4`); `JTF_RS_SALESREPS.NAME` `NULL`/dup `ORA-01427` (`M4`); `Yes_No` value-set default (`M8`) | Missed `STANDARD_HASH(BLOB)` (`ORA-00902`), `current_actor` (`PLS-00231`), `GL_CODE_COMBINATIONS_KFV` (`ORA-00904`), `party_rec` (`PLS-00302`), `tgt_reuse_party_site_id`, `BILL_TO` inline limits, `N`-before-`Y` primary ordering; wrong on `Opus M2` (demotion), `Opus B1` (`WITH`/ANSI rule claim), and `Opus:98` (byte overflow) |
| **Astra** ([file](Astra_App_600_Phase2_Predeployment_Review_2026-12-16.md)) | 198 lines | `APEXQ_AWS`, `@ADG` (`PTRXI`), **`DTRXI4`** | **Yes** | `1–5` Blockers, `6–11` Integrity, `12–17` Ops/Recon | Live exposure counts across Projects `1`, `41`, `63` + missing `OU 45683` on `DTRXI4`; R12.2.6 `HZ_*` & `IBY_*` package body line audit (`§10`) | Missed `party_rec` (`Ergo B4`), CN OU DFF (`Opus H4`), `JTF_RS_SALESREPS` (`Opus M4`), and `HZ_ACCOUNT_VALIDATE_V2PUB:10463-10513` primary contact rejection |
| **Kimi** ([file](Kimi_App_600_Phase2_Independent_Source_Review_2026-12-16.md)) | 468 lines | **None** *(pure source & control-flow review)* | **Yes** (`Kimi:9`) | `1–11` Blockers, `12–21` High, `22–30` Medium, `Gates 1–9` | `DELTA_RETRY` privilege escalation (`#4`); `PROF_AMT` `record_ref_code` 60-byte overflow (`#23`); `.dat` vs `XXCR_EXPORT_LINES` canonicalization asymmetry (`#24`); missing `src_org_contact_id` (`#25`); missing `SAVEPOINT`/`ROLLBACK` (`#26`); `SELECT b.*` LOB pulls (`#29`) | Missed `party_rec` (`Ergo B4`) and target-dictionary-only checks (`Opus H4`, `M4`, `M8`) — appropriately parked target items in `Gates 1–9` |
| **Ergo** ([file](Ergo_Deep_Review_Findings_2026-12-16.md)) | 743 lines | `APEXQ_AWS`, **`DTRXI4`** | **No — consolidating review** (`Ergo:4` explicitly incorporated two existing reviews in the folder) | `B1–B13`, `H1–H10`, `O1–O8`, `§6`, `§8` | **Only model** to catch `HZ_PARTY_V2PUB.PARTY_REC_TYPE` `PLS-00302` compile errors (`B4`); non-`BILL_TO` `profile_record` + mandatory `gl_id_rec` (`H6`); 7 debunked false alarms (`§8`) | **False Blocker `B6`** (`XBOL` executes as `APPS` via `Standard` Data Group, not `BOLINF`) |

> **Provenance Takeaway:** Because Ergo synthesized two earlier reviews alongside its own `DTRXI4` checks, the true count of *independent* originators for any finding is at most 3 (Opus, Astra, Kimi) plus Ergo's independent `DTRXI4` discoveries (`B4`, `H6`, `§8`). Combining live EBS dictionary checks (Opus/Astra/Ergo) with pure control-flow analysis (Kimi) caught defects that neither methodology found alone.

---

## 2. Master 4-Model Consensus Matrix (`C-01` – `C-18`)

Every confirmed finding raised by 2 or more reviewers is consolidated below with exact cross-review citations, file/line locations, and verified severity.

| ID | Consensus Theme | Verified Severity | Opus | Astra | Kimi | Ergo | Exact File & Line References |
|---|---|---|---|---|---|---|---|
| **C-01** | Unqualified `@ADG` static SQL (`ORA-00942`) invalidates `XXCR_CUTOVER_PKG` body | **Blocker** | `B1` | `1` | `1.2` | `B1` | `sql/26:1735-1996` |
| **C-02** | `STANDARD_HASH(l_blob, 'SHA256')` fails (`ORA-00902`) on `BLOB` | **Blocker** | — | `1` | `2` | `B2` | `sql/26:1556-1569` |
| **C-03** | Body-private `current_actor` invoked in SQL DML (`PLS-00231`) | **Blocker** | — | `1` | `1.1` | `B3` | `sql/26:191-194, 962, 2038` |
| **C-04** | `GL_CODE_COMBINATIONS_KFV.detail_posting_allowed_flag` (`ORA-00904`) + missing `target_bsv` check | **Blocker** | — | `1, 5` | `Gate 1, 17` | `B5, H6` | `ebs/03:133-152` |
| **C-05** | `HZ_CREATED_BY_MODULES` lookup (`XXCR_ROLLOUT`) missing + README singular typo + unchecked in `VALIDATE` | **Blocker** | `Prereq` | `2` | `Gate 4` | `B7` | `ebs/03:41`, `ebs/README:11` |
| **C-06** | `CRLF` corrupts col 120 (`receipt_method_name`) on Linux `sqlldr` + `AL32UTF8` vs `UTF8` mismatch | **Blocker** | `B2, M10` | `17` | `22` | `O1, O2` | `sql/26:188-189, 297, 1562`; `ebs/02:11, 14-15, 136` |
| **C-07** | `NEW_ACCT` broken (auto-numbering, source-number fallback, collision `SKIPPED_EXISTS`, new-party vs reused-children) | **Blocker** | `B3` | `6, 10` | `5, 6` | `B8` | `sql/26:1015-1025`; `ebs/03:313-391, 418, 965, 1291` |
| **C-08** | Credit-limit authority conflict (`NEW_ACCT` `p_create_profile_amt=>g_true`; `BILL_TO` inline limits ignored; no amount diff) | **Blocker** | `H3` | `7` | `9` | `B10` | `sql/26:1032-1034, 1208-1210`; `ebs/03:155-163, 381, 673-776, 807-882` |
| **C-09** | Reconciliation false positives (`VERIFIED_IN_EBS`), broken `MISSING_IN_EBS`/`STG_LOADED`, evidence wipe, `DRY_RUN` pinned to Prod `@ADG` | **Blocker** | `B4` | `12, 13` | `7, 8, 18` | `B12, B13` | `sql/26:1671-2043`; `p00060:520-522` |
| **C-10** | `DELTA_RETRY` & replay defects (batch-local `is_new_account` drops children; `NEW_PERSON` duplicates; README contradicts App 600) | **Blocker** | `H1, H2, M9` | `9, 13` | `11, 15` | `B11, H3` | `sql/26:865-963`; `ebs/03:51-55, 817, 954, 992-1073, 1229`; `ebs/README:62-65` |
| **C-11** | `CUTOVER` readiness passes when validation never ran or is stale + non-read-consistent 7-cursor export | **Blocker** | `B5` | `4` | `12, 13` | `H9` | `sql/26:630-652, 828-863, 985-1525` |
| **C-12** | EBS `IMPORT` accepts `DRY_RUN`/`NEW` rows, lacks uniform header/detail/BSV gates, 0-row retry exits Normal (`0`), fatal post-init exits Warning (`1`) | **Blocker** | `M3` | `3, 5, 14` | `3, 17, 20` | `B9, O8` | `ebs/03:221-299, 1396-1405, 1455-1501, 1565-1584` |
| **C-13** | Approved duplicate-survivor site IDs (`tgt_reuse_party_site_id` / `tgt_reuse_location_id`) ignored by exporter | **High** | — | `6` | `14` | `H1` | `sql/26:1086-1092, 1123-1126`; `ebs/03:413-424` |
| **C-14** | Primary `SITE_USE` ordering (`N` before `Y`) triggers Oracle auto-promotion (`HZ_CUST_ACCOUNT_SITE_V2PUB:1408`) then rejects true `'Y'` | **High** | — | `8` | `10` | `H2` | `sql/26:1144-1147`; `ebs/03:703-721` |
| **C-15** | Permissive `SKIPPED_EXISTS` (`NEW_ADDRESS` ignores addr2–4/state; `REUSE_PERSON` skips responsibilities & 2,781 edits; unmapped/truncated fields) | **High** | `M5` | `6, 9, 11` | `15, 16, 30` | `H1, H3, H7, H8` | `sql/26:1026`; `ebs/03:365-375, 439-474, 544, 678-700, 736, 959-991, 1175-1185, 1256-1271` |
| **C-16** | Page 60 cached `P60_DL_URL` wrong-batch download, `max(batch_id)` fallback, `VIEWER` PII download without audit, cascade delete, "Zero PII" wording | **High** | `M6` | `15, 16` | `19, 27` | `H10, §6` | `p00060:889-890, 935-972, 1162-1290`; `sql/26:30, 80, 1613-1635` |
| **C-17** | Account-level `IBY` external payer passes `org_id`/`org_type` (`NULL` in all `72,715` live account-level payer rows) | **Medium** | `M1` | — | — | `H5` | `ebs/03:1330-1363` |
| **C-18** | Deployment, R12.2 editioning, concurrency (`sqlldr APPEND` vs `DBMS_LOCK`, missing FND incompatibilities) & cross-env `batch_id` collisions | **Medium** | `M7, M11` | `16, 17` | `21, 28` | `O3–O7` | `sql/26:18-121, 2048-2056`; `ebs/01:17-214`; `ebs/02:9-12`; `ebs/04:30-219` |

### Concise Ground-Truth Notes on the 18 Consensus Findings

- **Compile & SQL Resolution (`C-01` – `C-04`):** Verified directly on `APEXQ_AWS` and `DTRXI4`. Static `@adg` cursors without `apps.` fail with `ORA-00942`; `STANDARD_HASH(BLOB)` fails with `ORA-00902` (`GL_ACCOUNTS` already has direct `EXECUTE` on `SYS.DBMS_CRYPTO`); body-private `current_actor` in SQL fails with `PLS-00231`; and on `DTRXI4`, `APPS.GL_CODE_COMBINATIONS_KFV` exposes `DETAIL_POSTING_ALLOWED` (not `DETAIL_POSTING_ALLOWED_FLAG`), while base `GL.GL_CODE_COMBINATIONS` exposes `DETAIL_POSTING_ALLOWED_FLAG` and the balancing segment column needed to enforce `= r.target_bsv`.
- **Setup Prerequisite & Wire Contract (`C-05` – `C-06`):** Verified on `DTRXI4`: `AR_LOOKUPS` has `147` rows (`137` active) under `HZ_CREATED_BY_MODULES` (plural) and `0` rows under `HZ_CREATED_BY_MODULE` (singular), with `XXCR_ROLLOUT` absent. Emitting `CHR(13)||CHR(10)` (`CRLF`) from `sql/26:189, 297` leaves `CHR(13)` inside field 120 (`receipt_method_name`) on Linux `sqlldr`, breaking receipt-method resolution and turning `NULL` into a 1-byte `\r`.
- **`NEW_ACCT` & Credit Limits (`C-07` – `C-08`):** Verified on `@ADG` (`GENERATE_CUSTOMER_NUMBER = 'Y'` across all `48` OUs), `APEXQ_AWS` (`4,455` of `4,455` currently included customers across Projects `1`, `41`, `63` are `EXTEND_OU`; `50` `BILL_TO` rows—`27` AUD in Project 1, `23` USD in Project 63, of which `19` have limit `> 1`—carry inline limits without an included `XXCR_STG_PROFILE_AMTS` row), and `DTRXI4` (`HZ_CUST_ACCOUNT_V2PUB:282-303` confirms native same-party account creation when `p_organization_rec.party_rec.party_id` is supplied).
- **Reconciliation, `DELTA_RETRY` & Readiness (`C-09` – `C-12`):** All four models confirmed that Stage B natural-key verification produces false `VERIFIED_IN_EBS` greens without `IMPORT` evidence or value equality, Stage A/B status transitions mishandle `NEW` and `STG_LOADED`, `DRY_RUN` reconciliation queries Prod `@ADG` (`PTRXI`), `DELTA_RETRY` drops account-level children of a previously created `NEW_ACCT` and duplicates `NEW_PERSON`, readiness checks ignore `last_validate_at` / `val_status`, and EBS `IMPORT` lacks an environment/mode/validation gate and misreports 0-row retries (`0`) and fatal post-init errors (`1`).
- **Duplicate Survivors, Primary Site-Use Auto-Promotion, Equivalence & Page 60 (`C-13` – `C-18`):** Confirmed against `sql/08_xxcr_wave2_hardening.sql` (`tgt_reuse_party_site_id` / `tgt_reuse_location_id`), `DTRXI4` `APPS.HZ_CUST_ACCOUNT_SITE_V2PUB:1391-1411` (line `1408` literally executes `p_cust_site_use_rec.primary_flag := 'Y'` when no active primary exists in Target OU, causing the subsequent intended `'Y'` row to fail `ebs/03:716` across `160` groups in Project 1, `2` in Project 41, and `142` in Project 63), and `p00060:1162-1290` (`P60_DL_URL` render-time caching + `max(batch_id)` override).

---

## 3. Unique Findings Isolated by Reviewer

Each model contributed high-value findings that **none** of the other three reviewers caught.

### 3.1 Unique to Opus (`3` Confirmed Findings)

1. **`U-OPUS-1` (`Opus H4`) — China OU `RA_SITE_USES_HZ` DFF Contexts (`ATTRIBUTE19` & Missing `ATTRIBUTE21` `TREX_CN_GTI_TYPE`):**  
   Verified live on `DTRXI4` (`FND_DESCR_FLEX_COLUMN_USAGES` for `RA_SITE_USES_HZ`, `21` enabled segments):
   - `Global Data Elements` defines `ATTRIBUTE2`, `10–18`, and `20`.
   - `ATTRIBUTE19` (`TREX_LGCY_CUST_NUM`) and `ATTRIBUTE21` (`TREX_CN_GTI_TYPE`) exist **exclusively** under the 5 China OU-keyed contexts (`29830`, `31970`, `36913`, `36932`, `36933`).
   - Copying a source OU's `dff_context` into a different Target OU (`ebs/03:739-744`) will either land under the wrong OU context or fail DFF validation, and `ATTRIBUTE21` (`TREX_CN_GTI_TYPE`) is not yet in the App 600 extract/export contract for China rollouts (`CN894`).
2. **`U-OPUS-2` (`Opus M4`) — `JTF_RS_SALESREPS.NAME` `NULL`s & Duplicate `(NAME, ORG_ID)` Scalar Subquery `ORA-01427` Hazard:**  
   Verified live on `DTRXI4` (`APPS.JTF_RS_SALESREPS`, active rows): out of **`6,838`** active salesreps, **`400`** have `NAME IS NULL` and **`392`** share duplicate `(UPPER(TRIM(NAME)), ORG_ID)` keys! `ebs/03:588-624` uses unguarded scalar subqueries (`jrs.name = r.salesrep_name`, plus Order Type and Price List name lookups) that will fail with `ORA-01427: single-row subquery returns more than one row` on duplicates and fail to resolve any of the `400` null-name salesreps. Resolve via `jtf_rs_salesreps` + `jtf_rs_resource_extns_vl.resource_name` (or `salesrep_number` / `resource_id`) with explicit `COUNT(*)` ambiguity reporting in `VALIDATE`.
3. **`U-OPUS-3` (`Opus M8`) — `Yes_No` Table-Validated Value Set Constant Default `'N'` vs `'No'` (`ebs/04:208-210`):**  
   Verified live on `DTRXI4`: `FND_FLEX_VALUE_SETS` `Yes_No` (`flex_value_set_id = 20117`, `VALIDATION_TYPE = 'F'`) validates against `FND_LOOKUPS` with `VALUE_COLUMN_NAME = 'MEANING'` (`Yes`/`No`) and `ID_COLUMN_NAME = 'LOOKUP_CODE'` (`Y`/`N`). Across `$SRS$.%` concurrent parameters on `DTRXI4`, **`214`** use Constant `'No'` and **`480+`** use SQL `select meaning from fnd_lookups where lookup_type = 'YES_NO' and lookup_code = 'N'` (only `2` legacy usages have `'N'`, both with null `default_type`). Change `ebs/04:209` to `default_type => 'Constant', default_value => 'No'` (or `default_type => 'SQL Statement'` returning `meaning`).

### 3.2 Unique to Astra (`2` Major Empirical Contributions)

1. **`U-ASTRA-1` (`Astra §Current project exposure`) — Live Staging Exposure Quantification Across Projects `1`, `41`, and `63` + Missing `OU 45683` on `DTRXI4`:**  
   Astra is the only model that profiled actual staging data on `APEXQ_AWS` against the new cutover rules, proving:
   - `4,455` of `4,455` (`100%`) included customers across Projects `1` (`2,129`), `41` (`6`), and `63` (`2,320`) are `EXTEND_OU` (`0` `NEW_ACCT`).
   - `50` `BILL_TO` rows (`27` AUD in Project 1, `23` USD in Project 63; `19` with limit `> 1`) carry inline limits without an included `XXCR_STG_PROFILE_AMTS` row.
   - `304` `(account, use_type)` groups (`160` in Project 1, `2` in Project 41, `142` in Project 63) have an intended `'Y'` primary ordered *after* an `'N'` row, plus `3` groups in Project 1 with multiple `'Y'` primaries.
   - `2,781` `REUSE_PERSON` rows (`243` in Project 1, `2,538` in Project 63) carry staged email/phone/job-title differences from source.
   - Target OU `45683` (Project `41`) is absent from `HR_OPERATING_UNITS` on `DTRXI4` (must be confirmed under the target responsibility before rehearsing Project 41).
2. **`U-ASTRA-2` (`Astra 10`) — Installed R12.2.6 Package Body Side-Effect Audit on `DTRXI4`:**  
   Inspected installed `ALL_SOURCE` package bodies on `DTRXI4` directly—verifying `HZ_CUST_ACCOUNT_SITE_V2PUB:1352-1411` (`do_unset_prim_cust_site_use` and auto-promotion of first `'N'` row), `HZ_CUST_ACCOUNT_ROLE_V2PUB:184-256` (confirming the `Bug 2263151` contact party-site auto-creation block is commented out on R12.2.6), and `IBY_FNDCPT_SETUP_PUB:1481-1536` (confirming `UPDATE iby_pmt_instr_uses_all SET order_of_preference = order_of_preference + 1` priority shifting and the `ELSE UPDATE` branch when `x_assign_id IS NOT NULL`).

### 3.3 Unique to Kimi (`6` Pure-Source Control-Flow & Schema Findings)

1. **`U-KIMI-1` (`Kimi 4`) — `DELTA_RETRY` Privilege Escalation on Untouched `CUTOVER` Parent (`sql/26:822, 889`):**  
   Non-`CUTOVER` exports only check `can_edit_or_approve` (`sql/26:822`), and `DELTA_RETRY` selects `PENDING` rows (`sql/26:889`). A non-admin `DATA_STEWARD` can select an untouched `CUTOVER` batch and mint a `DELTA_RETRY` export containing `100%` of its rows without `ROLLOUT_ADMIN` authorization or the 0-blocker readiness gate.
2. **`U-KIMI-2` (`Kimi 23`) — `PROF_AMT` `record_ref_code` 60-Byte Overflow (`ORA-06502` / `ORA-12899`) (`sql/26:1284, 1308`):**  
   `nvl(r.site_ref_code, 'ACCT') || ':' || r.tgt_currency_code` concatenates `VARCHAR2(60 BYTE)` + `':'` + `VARCHAR2(15 BYTE)` (up to `76` bytes) with **zero truncation** into `XXCR_EXPORT_LINES.RECORD_REF_CODE VARCHAR2(60 BYTE)` and `BOLINF.XXCR_EBS_CUST_LOAD_STG.RECORD_REF_CODE VARCHAR2(60 BYTE)`. Likewise, `ACCT_RELATE` and `PAYMENT_INSTR` (`sql/26:1426, 1446, 1496, 1520`) use character `SUBSTR(..., 1, 60)` rather than byte-safe `SUBSTRB(..., 1, 60)` (which overflows `60 BYTE` on multibyte UTF-8 text).
3. **`U-KIMI-3` (`Kimi 24`) — Canonicalization Asymmetry Between `.dat` and `XXCR_EXPORT_LINES` (`sql/26:1430 vs 1447, 1922`):**  
   `build_120_line` strips tabs/CR/LF and trims fields via `clean_field(...)`, whereas `INSERT INTO xxcr_export_lines` stores raw staging values (e.g., `r.tgt_related_account_num`, `r.tgt_location_code`), causing Stage B string comparisons to fail on trailing whitespace or control characters.
4. **`U-KIMI-4` (`Kimi 25`) — Missing 4th Source ID (`src_org_contact_id`) & Expected Values in `XXCR_EXPORT_LINES` (`sql/26:97-99 vs 1360`):**  
   The `.dat` file exports `src_ebs_id_1..4` (populating `src_org_contact_id` on contacts at `sql/26:1360`), while `XXCR_EXPORT_LINES` only defines `src_ebs_id_1..3` and omits `receipt_method_name`, expected credit limits, primary flags, responsibilities, and relationship flags required for field-level reconciliation.
5. **`U-KIMI-5` (`Kimi 26`) — Missing `SAVEPOINT` / `ROLLBACK` in `XXCR_CUTOVER_PKG` Exception Handlers (`sql/26:1599-1610, 1671-1680`):**  
   `generate_export_batch` inserts `XXCR_EXPORT_BATCHES` and `XXCR_EXPORT_LINES` before hashing, and `WHEN OTHERS` frees LOBs without rolling back partial DML; `reconcile_batch` wipes prior `ebs_*` columns upfront with no rollback if remote `@ADG` fails.
6. **`U-KIMI-6` (`Kimi 29`) — Avoidable `file_blob` Fetches & Row-by-Row Stage A Updates (`sql/26:735, 1662, 1701-1721, 1770`):**  
   `operator_run_card_text` and `reconcile_batch` execute `SELECT b.*` into `%ROWTYPE`, unnecessarily fetching multi-MB `file_blob` LOBs; Stage A runs row-by-row `UPDATE`s instead of `FORALL`; and Stage B `SITE` collects `l_site_ids` (`sql/26:1770`) without using it in the remote `WHERE` predicate.

### 3.4 Unique to Ergo (`2` Confirmed Technical Findings + `1` Debunking Catalog)

1. **`U-ERGO-1` (`Ergo B4`) — Invalid Nested `party_rec` Field Assignments in `APPS.XXCR_EBS_CUST_LOAD_PKG` (`PLS-00302` Compile Blocker on EBS):**  
   **Ergo was the ONLY model of the 4 to catch this EBS package body compile failure!** Verified live against `DTRXI4` `APPS.HZ_PARTY_V2PUB` specification (`lines 23–57, 121–125, 276–283`), `HZ_RELATIONSHIP_V2PUB` (`lines 54–56`), and `HZ_PARTY_CONTACT_V2PUB` (`lines 53–55`):
   - `HZ_PARTY_V2PUB.PARTY_REC_TYPE` ends at `attribute24 VARCHAR2(150)` and has **NO** `created_by_module` or `application_id` fields!
   - All four statements below will fail PL/SQL compilation on EBS (`PLS-00302: component 'CREATED_BY_MODULE' / 'APPLICATION_ID' must be declared`):
     - `ebs/03:366`: `l_org.party_rec.created_by_module := g_created_by_mod;` -> move to `l_org.created_by_module` (`ORGANIZATION_REC_TYPE:276`).
     - `ebs/03:999`: `l_person.party_rec.created_by_module := g_created_by_mod;` -> move to `l_person.created_by_module` (`PERSON_REC_TYPE:121`).
     - `ebs/03:1000`: `l_person.party_rec.application_id := g_appl_id;` -> move to `l_person.application_id` (`PERSON_REC_TYPE:122`).
     - `ebs/03:1032`: `l_contact.party_rel_rec.party_rec.created_by_module := g_created_by_mod;` -> delete (outer `l_contact.party_rel_rec.created_by_module` and `l_contact.created_by_module` are already populated).
2. **`U-ERGO-2` (`Ergo H6`) — Non-`BILL_TO` `profile_record` Lookup & Missing Mandatory `BILL_TO` `gl_id_rec` Guard (`ebs/03:630-675`):**  
   `site_use_row` invokes `profile_record(r)` whenever `has_profile_fields(r)` is true even on `SHIP_TO` site uses (where no site-use profile is created), while failing to enforce that `BILL_TO` site uses carry a valid Receivables GL CCID (`gl_id_rec`).
3. **`U-ERGO-3` (`Ergo §8`) — 7 Investigated False Alarms Rejected Before Release Gating:**  
   Correctly ruled out `ORA-06530` on unassigned local PL/SQL records in `19c`, confirmed `xxcr_stg_sites.stg_cust_id` FK binding is valid, confirmed `HEADER` UK1 collides only on replay (not initial load), confirmed non-`BILL_TO` GL IDs are permitted by TCA, confirmed `REFERENCES` privilege on staging is unnecessary, and confirmed empty numeric fields in `sqlldr` without `DEFAULTIF` load as `NULL`.

---

## 4. Challenged, Refuted & Nuanced Findings (Fact-Checked Live)

Every challenge below is backed by direct `DTRXI4` (`19.32.0.0.0` / EBS `R12.2.6`) and `APEXQ_AWS` (`23.26.3.0.0`) read-only queries executed on `2026-12-16`.

### `CH-01` — REFUTED: `Ergo B6` (*"XBOL concurrent programs execute as BOLINF, not APPS"*)
- **Reviewer Claim:** `Ergo:23` and `Ergo:178-199` queried `FND_PRODUCT_INSTALLATIONS` / `FND_ORACLE_USERID` (`XBOL -> oracle_id 20083 -> BOLINF`) and declared a Deployment Blocker claiming `XBOL` concurrent programs execute as `BOLINF` and lack `APPS` package/API privileges.
- **Hard Live Evidence on `DTRXI4`:** **False.** In Oracle EBS R12.2, `FND_PRODUCT_INSTALLATIONS` records the base schema that owns the custom application's tables (`BOLINF`), whereas Concurrent Manager connects as the Oracle user mapped to that application in the submitting responsibility's **Data Group** (`FND_DATA_GROUP_UNITS`):
  1. `FND_DATA_GROUP_UNITS` maps `XBOL` (`application_id = 20003`) under Data Group **`Standard`** to **`ORACLE_USERNAME = 'APPS'`** (only the unused legacy `Multiple Reporting Currencies` Data Group maps to `BOLINF`).
  2. **`7,288` of `7,288` (`100.0%`)** active responsibilities in `APPS.FND_RESPONSIBILITY` on `DTRXI4` use Data Group **`Standard`** (`APPS`).
  3. `XBOL` already hosts **`931`** PL/SQL Stored Procedure executables (`execution_method_code = 'I'`) and **`165`** SQL\*Loader executables (`execution_method_code = 'L'`), and **`547`** of the unqualified `XBOL` PL/SQL packages live in **`APPS`** (versus `1` in `BOLINF`).
  4. `ebs/02_xxcr_ebs_cust_load.ctl:17` already qualifies `INTO TABLE bolinf.xxcr_ebs_cust_load_stg`, and `ebs/01:202-204` grants `ALL ON bolinf.xxcr_ebs_cust_load_stg TO apps` with synonym `apps.xxcr_ebs_cust_load_stg`.
- **Verdict:** **Drop `Ergo B6`.** Keep the table in `BOLINF`, the package in `APPS`, and both concurrent programs registered under `XBOL` (matching Terex's standard EBS architecture across 1,096 existing `XBOL` executables).

### `CH-02` — REFUTED ON MECHANISM & CORRECTED AGAINST BOTH OPUS AND ASTRA: `Opus M2` vs `Astra 10` (`CONTACT` `primary_flag = 'Y'`)
- **Reviewer Claims:** `Opus M2` (`Opus:86`) claimed `create_cust_account_role` with `primary_flag = 'Y'` *"may demote the existing primary role (TCA resets the others)"*, violating the create-only rule. `Astra 10` (`Astra:112`) checked `HZ_CUST_ACCOUNT_ROLE_V2PUB:184-234` (correctly observing the commented-out `Bug 2263151` contact party-site block) and concluded no live mutation exists, without flagging primary-role rejection.
- **Hard Live Evidence on `DTRXI4` (`ALL_SOURCE`):**
  1. **`Opus M2` is wrong about silent demotion:** `APPS.HZ_CUST_ACCOUNT_ROLE_V2PUB` (`lines 265–304`) has **no** `do_unset_prim_*` call and passes `X_PRIMARY_FLAG` directly to `HZ_CUST_ACCOUNT_ROLES_PKG.Insert_Row`. It **never** updates or demotes existing contact roles.
  2. **`Astra 10` missed the real runtime failure in `HZ_ACCOUNT_VALIDATE_V2PUB` (`lines 10461–10526`):** When `p_cust_account_role_rec.primary_flag = 'Y'`, Oracle enforces **hard uniqueness** of `PRIMARY_FLAG = 'Y'` per `(CUST_ACCOUNT_ID, CUST_ACCT_SITE_ID IS NULL)` and per `(CUST_ACCOUNT_ID, CUST_ACCT_SITE_ID)`—**without filtering `STATUS = 'A'`**—and rejects the insert with `AR: HZ_CUST_ACCT_ROLE_PRIMARY` (`x_return_status := FND_API.G_RET_STS_ERROR`) if *any* existing role (even inactive!) has `PRIMARY_FLAG = 'Y'`.
- **Verdict:** Neither silent demotion nor unconstrained multi-primary insert occurs. Add a `VALIDATE` precheck against `HZ_CUST_ACCOUNT_ROLES` (`PRIMARY_FLAG = 'Y'`, including inactive rows, plus intra-batch duplicates) so conflicts fail cleanly during `VALIDATE` before `IMPORT`.

### `CH-03` — PARTIALLY REFUTED / NUANCED: `Opus B1` Sub-Claim (*"`WITH` clauses and ANSI `JOIN`s break standing `@ADG` rules 4–5"*)
- **Reviewer Claim:** `Opus:30-31` stated Stage B breaks *"standing rules for `@ADG`: `WITH` clauses and ANSI `JOIN`s (rules 4–5)"* and demanded rewriting all queries into classic Oracle `(+)` comma joins without `WITH`.
- **Hard Code & Live Evidence (`APEXQ_AWS`):**
  1. `.agents/rules/ebs-tca-rollout.md` contains **no** rule prohibiting ANSI `JOIN`s or `WITH` over `@ADG` (its Rules 4–5 cover `AppsLocalLogin.jsp` cookies and APEX Interactive Grid `displayOnly` / `fireOnInit`!). Opus conflated global Enginatics Blitz Report SQL style preferences with App 600 `@ADG` technical rules.
  2. Phase 1's production-live `XXCR_ROLLOUT_PKG` (`USER_SOURCE` lines `318–322`, `1951–1960`, `2064–2077`, `2241–2247`, `2426–2480`, `2716–2733`) uses ANSI `JOIN` / `LEFT JOIN` against `apps.*@adg` throughout.
  3. A live `WITH cte_probe AS (SELECT ... FROM apps.hz_cust_accounts@adg hca JOIN apps.hz_parties@adg hp ON ... WHERE 1 = 0) SELECT count(*) FROM cte_probe` executed cleanly on `APEXQ_AWS` (`0` errors).
- **Retained Technical Nuance:** While ANSI `JOIN`s on `apps.*@adg` are completely valid, **mixed local-CTE + remote-`@adg` joins** (`WITH req AS (SELECT ... FROM xxcr_export_lines) ... JOIN apps.hz_*@adg`) defeat `/*+ DRIVING_SITE */` remote pushdown across the `23ai -> 19c` DB link. When rewriting Stage B around exact `ebs_primary_id` verification, fetch remote rows using pure remote `apps.*@adg` bulk queries (matching `XXCR_ROLLOUT_PKG`).

### `CH-04` — REFUTED: `Opus:98` (*"Both sides use BYTE semantics with matching widths, so byte overflow isn't a risk"*)
- **Reviewer Claim:** `Opus:98` asserted byte overflow cannot happen because both databases use `BYTE` semantics with matching column widths.
- **Hard Source Evidence (`Kimi 23` / `Ergo O2`):** Refuted by `sql/26:1284, 1308`, where `PROF_AMT` builds `record_ref_code` as `nvl(r.site_ref_code, 'ACCT') || ':' || r.tgt_currency_code` (up to `60 + 1 + 15 = 76` bytes) with **no truncation** into `VARCHAR2(60 BYTE)`—raising `ORA-06502` / `ORA-12899` whenever `site_ref_code` exceeds `56` bytes—and by character-based `SUBSTR(..., 1, 60)` at `sql/26:1426, 1446, 1496, 1520` on multibyte UTF-8 strings.

### `CH-05` — NUANCED: `Astra 1` / `Ergo B5` (`GL_CODE_COMBINATIONS_KFV` Column Name)
- **Live `DTRXI4` Clarification:** `Astra 1` and `Ergo B5` correctly caught `ORA-00904` on `gcck.detail_posting_allowed_flag`. Checking `ALL_TAB_COLUMNS` on `DTRXI4` shows `APPS.GL_CODE_COMBINATIONS_KFV` actually exposes **`DETAIL_POSTING_ALLOWED`** (without `_FLAG`), alongside `SEGMENT1..N`, `ENABLED_FLAG`, and `SUMMARY_FLAG`. Joining base `GL.GL_CODE_COMBINATIONS` by `CODE_COMBINATION_ID` remains the cleanest fix because it supports both `detail_posting_allowed_flag = 'Y'` and dynamic COA `GL_BALANCING` segment validation (`= r.target_bsv`).

### `CH-06` — SCOPE-RESOLVED (`D-01` LOCKED 2026-12-16): `NEW_ACCT` Is Out of Scope (`EXTEND_OU` Only, Fail-Closed)
- **Confirmed by Project Owner & Live Data:** `App 600` is strictly an **Operating-Unit extension workbench** for existing EBS customer accounts—`4,455` of `4,455` (`100.0%`) included customer rows across Projects `1`, `41`, and `63` are `EXTEND_OU` (`0` `NEW_ACCT`), matching `.agents/rules/ebs-tca-rollout.md`. Creating brand-new customer accounts (`NEW_ACCT`) is **out of scope**.
- **5 Review Findings / Sub-Findings Eliminated Outright by Locking `EXTEND_OU`-Only:**
  1. **`C-07` (`Opus B3`, `Astra 6 & 10`, `Kimi 5 & 6`, `Ergo B8`) — Eliminated:** Removing `HZ_CUST_ACCOUNT_V2PUB.create_cust_account` eliminates customer auto-numbering (`GENERATE_CUSTOMER_NUMBER = 'Y'`) failures, source-account fallback/collision risk, new-party vs `REUSE_PARTY_SITE` / `REUSE_PERSON` / `IBY` party-ownership mismatches, and generated `x_account_number` write-back. Pass 1 (`CUSTOMER`) becomes a pure **read-only verification & ID-binding pass** confirming `(src_cust_account_id, src_party_id, src_account_number)` resolves to the exact active `HZ_CUST_ACCOUNTS` + active `HZ_PARTIES` record in EBS.
  2. **`C-08` Part 1 (`Opus H3`) — Eliminated:** Zero `create_cust_account(p_create_profile_amt => g_true)` profile-class default copying and zero account-level `PROF_AMT` (`SITE_USE_ID IS NULL`) writes; 100% of rollout credit profiles and amounts are Target-OU `BILL_TO` site-use scoped.
  3. **`C-10` Part 1 (`Opus H1`, `Astra 13`, `Kimi 11`, `Ergo B11`) — Eliminated:** `is_new_account()` is deleted entirely—`DELTA_RETRY` can never drop account-level children because account-level `PROF_AMT`, `CONTACT` (`CUST_ACCT_SITE_ID IS NULL`), and `PAYMENT_INSTR` (`SITE_USE_ID IS NULL`) are never exported or created in an `EXTEND_OU`-only rollout.
  4. **`C-17` (`Opus M1`, `Ergo H5`) — Eliminated:** Zero account-level `IBY` external payer creation (`org_id IS NULL`); 100% of `IBY` assignments are Target-OU `BILL_TO` site-use scoped (`org_id = target_org_id`, `org_type = 'OPERATING_UNIT'`, `account_site_id = target_bill_to_site_use_id`).
  5. **`U-ERGO-1` line `366` (`l_org.party_rec.created_by_module`) & `C-15` customer `tax_reference` org mapping — Eliminated:** Removed along with `create_cust_account` (`U-ERGO-1` lines `999–1000` and `1032` for `NEW_PERSON` site contacts remain in Wave 2A).

### `CH-07` — PROPORTIONALITY PUSHBACK: `Astra 3/5/12` & `Kimi 3/17/21` (Multi-Table EBS Release / Cryptographic Approval Engine)
- **Pragmatic Architecture Challenge:** Astra and Kimi recommend building an elaborate multi-table EBS release-approval state machine and cryptographic manifest engine. For an internal DBA/Admin-operated EBS concurrent loader, that adds unnecessary schema and maintenance overhead. **100% of the same control guarantees** are achieved cleanly via a **Single-Table Header State Machine** in `BOLINF.XXCR_EBS_CUST_LOAD_STG`:
  1. The `HEADER` row (`seq_no = 0`) carries `target_ebs_env` (`PTRXI` / `TTRXI` / `DTRXI4`), `batch_uuid`, and `payload_sha256`.
  2. `VALIDATE` checks `v$database.name` / `global_name = target_ebs_env`, rejects `DRY_RUN` for `IMPORT` on `PTRXI`, validates uniform metadata + contiguous `1..N` sequences + `src_org_id <> target_org_id` + `target_bsv`, and stamps `HEADER.load_status = 'VALIDATED'` **only when `0` detail rows are in `ERROR` or `NEW`**.
  3. `IMPORT` refuses to run unless `HEADER.load_status = 'VALIDATED'` (or `IMPORT_PARTIAL` when `p_retry_errors_yn = 'Y'` with `> 0` `ERROR` rows), and FND self/cross incompatibilities prevent `XXCR_EBS_CUST_LOAD_LDR` and `XXCR_EBS_CUST_ROLLOUT_IMP` from running concurrently.

---

## 5. Business & Architecture Decisions (`D-01` – `D-04` All Locked — Lean Internal-Tool Scope)

All four decisions are **locked (2026-12-16)**. Over-engineered external-SaaS / banking compliance asks from the AI reviews (multi-table EBS release workflows, cryptographic manifests, narrow `@ADG` PII views, append-only recon history tables, and special project-deletion locks) are explicitly **dropped** in favor of clean, pragmatic internal conversion controls:

| Decision | Status | Final Locked Design |
|---|---|---|
| **D-01: `NEW_ACCT` Semantics** | **LOCKED (2026-12-16)** | **Out of Scope (`EXTEND_OU` Only, Fail-Closed).** Delete `create_cust_account` and `is_new_account`; Pass 1 (`CUSTOMER`) is a read-only verification & ID-binding pass against existing active `HZ_CUST_ACCOUNTS` + `HZ_PARTIES`; exclude all account-level (`site_use_id IS NULL` / `cust_acct_site_id IS NULL`) `PROF_AMT`, `CONTACT`, and `PAYMENT_INSTR` rows. Eliminates `C-07`, `C-08` Pt 1, `C-10` Pt 1, `C-17`, and `U-ERGO-1:366`. |
| **D-02: `BILL_TO` Credit Limit Source of Truth** | **LOCKED (2026-12-16 — Option A)** | **Excel Sheet `5_Multi_Curr_Credit` (`XXCR_STG_PROFILE_AMTS`) is the SOLE editable credit-limit sheet and SOLE EBS loader source.** Inline limit columns on Excel `1_Customers` / `3_Site_Uses` (and Page 10 `customers-ig` / `site-uses-ig`) become read-only reference; fix Phase 1 extract/catch-up to require active `HZ_CUSTOMER_PROFILES.STATUS = 'A'` so deactivated (`STATUS = 'I'`) profiles (the 50 live rows up to \$530k AUD / \$4M USD) are never pulled; reject credit-limit edits uploaded on `1_Customers`/`3_Site_Uses` and flag any existing unsynced inline edits in `validate_project`. |
| **D-03: Flexible EBS Instance Selection (`DTRXI4` / `TTRXI` / `PTRXI`)** | **LOCKED (2026-12-16)** | **End-to-End EBS Instance LOV** stored in existing `XXCR_PROJECTS.DB_LINK_NAME` (`TTRXI` -> `@TMS` weekly refresh, `DTRXI4` -> `@TMS_DTRXI4` monthly refresh, `PTRXI` -> `@ADG` Production read-only). Drives Phase 1 OU/LOV Cache Refresh + Extract/Catch-Up/Validation + Phase 2 `.dat` `HEADER` target (`HEADER.action_mode`) + EBS `GLOBAL_NAME` safety check + Page 60 1-click Reconciliation (`@ADG` used strictly for real `PTRXI` Production rollouts). |
| **D-04: Page 60 Controls & Retention** | **LOCKED (2026-12-16 — Lean)** | **Standard internal-tool controls (over-engineering dropped):** Restrict Page 60 Download/Reconcile buttons and `download-batch-dat` to `@can-edit-or-approve` (matching Excel upload) + 1-line `XXCR_ACCESS_AUDIT` entry on download; retain normal `ON DELETE CASCADE` on `XXCR_EXPORT_BATCHES.PROJECT_ID` so admins can freely delete old `TTRXI`/`DTRXI4` test projects; enforce EBS safety via the 15-line `HEADER` `GLOBAL_NAME` + `VALIDATED` check and FND incompatibilities. |

---

## 6. Lean, Practical Remediation Action Plan (`Wave 2A` -> `Wave 2E`)

### Wave 2A — Compile Blockers, Wire Contract & Prerequisite Preflight
*Fixes: `C-01`, `C-02`, `C-03`, `C-04`, `C-05`, `C-06`, `U-ERGO-1`, `U-OPUS-2`, `U-OPUS-3`, `U-KIMI-2`, `U-KIMI-3`, `U-KIMI-4`, `U-KIMI-5`, `U-KIMI-6`, `D-03`*

1. **[sql/02_xxcr_packages.sql](sql/02_xxcr_packages.sql) (Phase 1 Overlay):**
   - Add allowlisted EBS DB-link helpers (`normalize_db_link`, `ebs_instance_code`, `assert_db_link_exists`, `update_project_db_link`) mapping `'ADG'`/`'PTRXI'`, `'TMS'`/`'TTRXI'`, and `'TMS_DTRXI4'`/`'DTRXI4'`; route all 9 remote routines (`get_balancing_segment_num`, `refresh_ou_cache`, `refresh_ebs_ref_lovs`, `extract_project_data`, `catchup_project_data`, `enrich_project_api_data`, `refresh_contact_responsibilities`, `refresh_site_activity`, `validate_project`) dynamically via `xxcr_projects.db_link_name` (zero static DB-link compile dependencies).
   - Fix `extract_project_data` and `catchup_project_data` inline credit-limit subqueries to join `hz_customer_profiles cp` with `cp.status = 'A'` so inactive (`STATUS = 'I'`) profiles are never pulled (`D-02`).
   - Lock `NEW_ACCT` out of Excel LOVs, `resolve_duplicate`, `process_excel_upload`, and `validate_project` (`VAL-100`, `D-01`); lock inline credit limits on Excel `1_Customers`/`3_Site_Uses` as read-only and reject inline credit-limit upload edits + flag unsynced edits (`VAL-309`, `D-02`).
2. **[sql/26_xxcr_phase2_cutover_recon.sql](sql/26_xxcr_phase2_cutover_recon.sql):**
   - Route all remote `@<link>` queries dynamically via allowlisted `apps.<object>@<link>` (`ADG` / `TMS` / `TMS_DTRXI4`), eliminating static `@adg` `ORA-00942` compile errors (`C-01`, `D-03`).
   - Replace `standard_hash(l_blob, 'SHA256')` with `lower(rawtohex(dbms_crypto.hash(l_blob, dbms_crypto.hash_sh256)))` (`C-02`); bind `l_actor := current_actor` outside SQL (`C-03`).
   - Emit `chr(10)` (`LF` only, `C-06`), strip 4-byte supplementary UTF-8 characters, assert `DBMS_LOB.CONVERTTOBLOB` `l_warn = 0`, enforce `lengthb` byte limits, fix `PROF_AMT`/`ACCT_RELATE`/`PAYMENT_INSTR` `record_ref_code` via `substrb(..., 1, 60)` (`U-KIMI-2`), and canonicalize `XXCR_EXPORT_LINES` natural keys with `clean_field` (`U-KIMI-3`).
   - Add `db_link_name`, `target_ebs_env`, `batch_uuid` to `XXCR_EXPORT_BATCHES` (keeping `ON DELETE CASCADE` per lean `D-04`), and `src_ebs_id_4`, `receipt_method_name`, `expected_overall_limit`, `expected_trx_limit`, `expected_primary_flag`, `expected_rel_type`, `expected_rel_flags` to `XXCR_EXPORT_LINES` (`U-KIMI-4`), plus one-time cleanup of untouched `STATUS = 'I'` inline `BILL_TO` limits on existing projects.
   - Add `SAVEPOINT` + `ROLLBACK TO` in `WHEN OTHERS`, drop `SELECT b.*` LOB fetches, and append a `USER_ERRORS` compile assertion.
3. **[ebs/00_apps_seed_hz_created_by_module.sql](ebs/00_apps_seed_hz_created_by_module.sql), [ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql](ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql) & [ebs/02_xxcr_ebs_cust_load.ctl](ebs/02_xxcr_ebs_cust_load.ctl):**
   - Add idempotent `AR_LOOKUPS` seed script (`HZ_CREATED_BY_MODULES = 'XXCR_ROLLOUT'`) via `FND_LOOKUP_VALUES_PKG.INSERT_ROW` (`C-05`).
   - Preserve exact **120-column** `.dat` wire contract (`HEADER.action_mode` carries `target_ebs_env`, `HEADER.record_ref_code` carries `batch_uuid`, `SITE.src_ebs_id_2`/`3` carry effective survivor `party_site_id`/`location_id`, `SITE.src_ebs_id_4` retains original `src_party_site_id`), and add a 127-column/index dictionary assertion in `ebs/01`.
4. **[ebs/03_apps_xxcr_ebs_cust_load_pkg.sql](ebs/03_apps_xxcr_ebs_cust_load_pkg.sql) & [ebs/04_xbol_fnd_conc_prog_reg.sql](ebs/04_xbol_fnd_conc_prog_reg.sql):**
   - Remove `create_cust_account` and `is_new_account`; fix the 3 remaining `NEW_PERSON` `party_rec` assignments (`l_person.created_by_module`, `l_person.application_id`, remove `l_contact.party_rel_rec.party_rec.created_by_module`) (`U-ERGO-1`).
   - Rewrite `ccid()` to join `gl_code_combinations` for `detail_posting_allowed_flag = 'Y'` and enforce dynamic COA `GL_BALANCING` segment = `r.target_bsv` (`C-04`).
   - Check `ar_lookups` (`HZ_CREATED_BY_MODULES = 'XXCR_ROLLOUT'`) in `init_and_check_header`; replace Salesrep/Order-Type/Price-List scalar subqueries with `count(*)` + `min()` ambiguity checks (`U-OPUS-2`).
   - Fix `ebs/04` `Yes_No` default to `'No'` (`U-OPUS-3`) and register self & mutual FND incompatibilities between `XXCR_EBS_CUST_LOAD_LDR` and `XXCR_EBS_CUST_ROLLOUT_IMP`.

### Wave 2B — Business Semantics, Create-Only Equivalence & Lean `HEADER` Gate
*Fixes: `C-08` (Pt 2), `C-11`, `C-12`, `C-13`, `C-14`, `C-15`, `U-OPUS-1`, `U-ERGO-2`, `U-KIMI-1`, `CH-02`*

1. **Strict `EXTEND_OU`-Only & `5_Multi_Curr_Credit` Authority (`D-01`, `D-02`):**
   - Pass 1 (`CUSTOMER`) verifies exact active `(cust_account_id, party_id, account_number)` match with zero customer/party writes; reject any non-`EXTEND_OU` or account-level `PROF_AMT`/`CONTACT`/`PAYMENT_INSTR` row.
   - Emit `NULL` inline credit limits on `CUSTOMER` and `SITE_USE` in `.dat`; require `gl_id_rec` on `BILL_TO`; only call `profile_record` on `BILL_TO` when profile fields or child `PROF_AMT` rows exist (`U-ERGO-2`); compare existing `overall_credit_limit` and `trx_credit_limit` before accepting `PROF_AMT` `SKIPPED_EXISTS`.
2. **Duplicate Survivors, Primary Ordering & Batch-Wide Primary Preflight (`C-13`, `C-14`, `CH-02`):**
   - Export `coalesce(tgt_reuse_party_site_id, src_party_site_id)` in `SITE.src_ebs_id_2`; sort `SITE_USE` by `BILL_TO` first, `primary_flag = 'Y'` first, then `stg_site_use_id` (and enforce the same sort in `ebs/03` `run_pass`).
   - Preflight projected primaries across live EBS + full batch for `HZ_CUST_SITE_USES_ALL`, `HZ_CUST_ACCOUNT_ROLES` (active + inactive per `HZ_ACCOUNT_VALIDATE_V2PUB:10463-10513`), and `RA_CUST_RECEIPT_METHODS`.
3. **Equivalence, Validation & China OU DFF Handling (`C-15`, `U-OPUS-1`):**
   - Full normalized address match on `NEW_ADDRESS` (`country`, `address1–4`, `city`, `state`/`province`/`county`, `postal_code`).
   - Reconcile missing responsibilities on existing `REUSE_PERSON` roles (`relationship_type = 'CONTACT'`); make `NEW_PERSON` idempotent by checking existing `(account, site, normalized first/last name, email)` roles before creating.
   - Reject `lengthb(ece_tp_location_code) > 40` and `lengthb(tax_reference) > 50` in `VALIDATE`; compare flags on existing `ACCT_RELATE` / `AR_RECEIPT_METHOD` / `SITE_USE` before `SKIPPED_EXISTS`.
   - Check `fnd_descr_flex_contexts` for `RA_SITE_USES_HZ` context `to_char(target_org_id)`: populate `attribute_category` + `attribute19` only when Target OU defines that context, else keep `attribute_category = NULL` (Global segments only) and reject stray `su_legacy_cust_num`.
4. **Readiness, Flashback SCN Snapshot & Lean `HEADER` Gate (`C-11`, `C-12`, `U-KIMI-1`, `CH-07`):**
   - In `sql/26`: `CUTOVER` requires `target_ebs_env = 'PTRXI'`, `can_admin_project`, fresh `last_validate_at` & `last_dup_scan_at` (`>=` max staging `updated_at`), and `0` included rows with `val_status in ('PENDING','ERROR')`; lock `xxcr_projects` (`FOR UPDATE NOWAIT`) and query all 7 tables `AS OF SCN` for a consistent snapshot; require `can_admin_project` on `CUTOVER`-parent `DELTA_RETRY`; mark prior `CUTOVER` batches `SUPERSEDED`.
   - In `ebs/03`: verify `GLOBAL_NAME = HEADER.action_mode`, block `DRY_RUN` `IMPORT` on `PTRXI`, verify uniform metadata + contiguous `1..N` sequences + `src_org_id <> target_org_id`, stamp `HEADER.load_status = 'VALIDATED'` only on 0 errors, require `HEADER.load_status = 'VALIDATED'` for `IMPORT`, fail closed on 0-row `Retry Errors = Y`, move `FOR UPDATE NOWAIT` inside row handler, and return `retcode = '2'` on fatal exceptions.

### Wave 2C — Exact-ID Reconciliation, Page 0/1/10/60 APEX 26.2 Overlays & Docs
*Fixes: `C-09`, `C-10`, `C-16`, `D-01`–`D-04`*

1. **Exact-ID Dynamic-Link Reconciliation (`sql/26`):** Reconcile against `l_batch.db_link_name` (`ADG`/`TMS`/`TMS_DTRXI4`, verifying remote `GLOBAL_NAME = l_batch.target_ebs_env`) using `BOLINF.XXCR_EBS_CUST_LOAD_STG@<link>` (`HEADER.record_ref_code = l_batch.batch_uuid`) + live `apps.*@<link>` by exact `ebs_primary_id` and expected values (`VERIFIED_IN_EBS`, `VALUE_MISMATCH`, `EBS_ERROR`, `MISSING_IN_EBS`, `PENDING`, `UNCONFIRMED_MATCH`), preserving prior evidence via `SAVEPOINT` and updating via `FORALL`.
2. **APEX 26.2 Overlays (`apexlang/cust-rollout/pages/`):**
   - [p00000-global-page.apx](apexlang/cust-rollout/pages/p00000-global-page.apx): show `[PTRXI]` / `[TTRXI]` / `[DTRXI4]` in the global project switcher.
   - [p00001-home.apx](apexlang/cust-rollout/pages/p00001-home.apx): add `P1_NEW_DB_LINK` and `P1_DB_LINK_NAME` **EBS Instance** `selectList` LOVs wired into `create_project`, `refresh_ou_cache`, `refresh_ebs_ref_lovs`, and `run-adg-extract`.
   - [p00010-customers-sites.apx](apexlang/cust-rollout/pages/p00010-customers-sites.apx): set `ACTION_CODE`, `TGT_OVERALL_CREDIT_LIMIT`, and `TGT_TRX_CREDIT_LIMIT` on `customers-ig` and `site-uses-ig` to `type: displayOnly`.
   - [p00060-ebs-cutover-recon.apx](apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx): fix Download button to submit `P60_BATCH_ID` (`PREPARE_DOWNLOAD_DAT` -> `apex_util.redirect_url` to `DOWNLOAD_BATCH_DAT`), fail closed on invalid/cross-project batch download (no `max(batch_id)` fallback), set `@can-edit-or-approve` on Download/Reconcile, show `CUTOVER` mode only for `PTRXI` + admin, display `TARGET_EBS_ENV` in `batches-ig`, and include `STG_LOADED` / `VALUE_MISMATCH` / `UNCONFIRMED_MATCH` in `ISSUES`.
3. **Docs:** Update [ebs/README_EBS_CUTOVER_DEPLOY.md](ebs/README_EBS_CUTOVER_DEPLOY.md), [README.md](README.md), and [App_600_Phase2_EBS_Cutover_Summary.md](App_600_Phase2_EBS_Cutover_Summary.md).

### Wave 2D — Automated Static & Offline Verification Gates
1. `lint_plsql.py` exits `0` on `ebs/00_apps_seed_hz_created_by_module.sql` and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
2. Python contract & anti-regression audit asserts exact `120/120` column parity across `ebs/01`, `ebs/02`, and `sql/26`, plus `0` regressions on all compile/wire/security blockers.
3. Offline SQLcl `apex validate` exits `0` (`Validation successful.`, `0` errors, `0` warnings) on assembled App 600 (`mmdVersion 26.2.0+3479`) overlaid with all 5 `.apx` files.
4. `git status --short` in `C:\Dev\Gravity-Apex` confirms `0` modified tracked files.

### Wave 2E — Controlled `DTRXI4` / `TTRXI` End-to-End Acceptance Matrix (Post-Approval Deployment)
Execute a small authorized fixture on `TTRXI` / `DTRXI4` after DB deployment approval:
1. Extract a small test project directly from **`TTRXI`** (`@TMS`) via the new Page 1 EBS Instance LOV, verify Business Unit / LOV refresh from `TTRXI`, cleanse in Excel (`5_Multi_Curr_Credit` only; confirm inline limit upload on `3_Site_Uses` is rejected), and generate a `DRY_RUN` `.dat` stamped `TTRXI`.
2. Confirm `sqlldr` loads LF-only UTF-8 file cleanly and `SELECT DUMP(receipt_method_name)` shows zero `CHR(13)`.
3. Confirm `VALIDATE` blocks wrong-instance `GLOBAL_NAME`, missing `HZ_CREATED_BY_MODULES`, wrong `target_bsv` CCID, `src_org_id = target_org_id`, sequence gap, synthetic `NEW_ACCT`, duplicate primary `SITE_USE` / `CONTACT`, and >40/>50-byte field overflows with zero API writes.
4. Confirm `IMPORT` succeeds on `EXTEND_OU`, duplicate-survivor `REUSE_PARTY_SITE`, two-suite `NEW_ADDRESS`, `N`-before-`Y` primary `SITE_USE`, `BILL_TO` `PROF_AMT`, `REUSE_PERSON` responsibilities + `NEW_PERSON` replay (`0` duplicates), `ACCT_RELATE`, `AR_RECEIPT_METHOD`, and site-use `IBY_INSTRUMENT`, then reconciles 100% `VERIFIED_IN_EBS` on Page 60 against `TTRXI` (`@TMS`).

---

## 7. v2 Execution & Offline Verification Stamp (2026-12-16)

- **Status:** **Waves `2A`, `2B`, `2C`, and `2D` COMPLETE & OFFLINE-VERIFIED.** Wave `2E` (live `APEXQ_AWS` + `TTRXI`/`DTRXI4` deployment & dress rehearsal) has **not** been executed and awaits explicit user deployment approval per `AGENTS.md` Rule #2.
- **Gate 1 — EBS PL/SQL Linter (`lint_plsql.py`):** `OK: lint clean across 2 file(s)` (exit `0`) on `ebs/00_apps_seed_hz_created_by_module.sql` and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
- **Gate 2 — 120-Column Wire-Contract Parity & Anti-Regression Audit:** Exact `1..120` column name & positional parity across `ebs/01` (`127` total columns), `ebs/02` (`120` input + `load_status CONSTANT` + `loaded_at SYSDATE`), and `sql/26` (`header_column_line` + `build_120_line`); `0` prohibited matches across all compile, wire, dynamic-link, and create-only anti-regression checks.
- **Gate 3 — Offline APEX 26.2 Validation (`SQLcl 26.3 /nolog` -> `apex validate`):** `Validation successful.` (exit `0`, `0` errors, `0` warnings across assembled App 600 overlaid with `p00000`, `p00001`, `p00010`, `p00060`, and `navigation-menu.apx`).
- **Gate 4 — Git Cleanliness (`git status --short`):** `0` modified tracked files in `C:\Dev\Gravity-Apex`.

### Verified v2 Technical Deliverable Fingerprints (`13` Technical Files)

| File | Lines | SHA-256 |
|---|---:|---|
| `ebs/00_apps_seed_hz_created_by_module.sql` | 126 | `7c510ce7a3ff7c7edd53d8785027456761e87db7a2444a8b72cd0bc51062d2ee` |
| `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 255 | `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | `c60780339bf807a52c7ec8185ecb1b1c021d3a8a4dc9efe06a3a34a1071d72ee` |
| `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 1,920 | `1de4d5f73e31a6258e079562e73139527aa08223420ab241659f1d71c81d7ec7` |
| `ebs/04_xbol_fnd_conc_prog_reg.sql` | 309 | `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| `ebs/README_EBS_CUTOVER_DEPLOY.md` | 78 | `e9c06a2c1590a7767c4bfce9760e00c9ce07b4f329d4e44564c0217839077d8c` |
| `sql/02_xxcr_packages.sql` | 13,319 | `898599e339df9634310095a0fe213894bbeef0de72772d2d9025ca8457719952` |
| `sql/26_xxcr_phase2_cutover_recon.sql` | 2,563 | `f1584d63ff5cb5eef24926aa4d72ebd88541e84c380bd189e5f7ea699d19133b` |
| `apexlang/cust-rollout/pages/p00000-global-page.apx` | 104 | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| `apexlang/cust-rollout/pages/p00001-home.apx` | 1,752 | `8186c6288bce4ac2549dd5f876d734fdcba6533fee6a2745702027dd7074724e` |
| `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,705 | `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,396 | `a9aa31da58f07b57eda4fcf5fc37f233b65e3bbfaee902d647c000f2ec409935` |
| `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |

---

## 8. Round 2 Review Synthesis, Locked `D-05`/`D-06`, Challenge Dispositions & `v2.1` Remediation Plan (2026-12-16)

Following `v2` delivery, four independent external models (**GPT-6**, **Opus 5.5**, **Kimi K3**, and **Ergo 1.0**) reviewed the `v2` kit (`Model_Review_Brief_v2_2026-12-16.md`). A structured challenge round (`Challenge_to_*.md` -> `*_v2_Challenge_Response_2026-12-16.md`) settled every disputed finding before editing code.

### 8.1 Additional Owner-Locked Scope & Architecture Decisions (`D-05` & `D-06`)

| ID | Decision | Operational Contract |
|---|---|---|
| **`D-05`** | **`IBY_INSTRUMENT` Site-Use Scope + Polymorphic `FUNDS_CAPTURE` Filter** | `IBY_INSTRUMENT` supports `SHIP_TO` and any valid active non-null Target-OU `SITE_USE` parent in `ebs/03`; the `BILL_TO`-only restriction applies strictly to `PROF_AMT` (Credit Profiles) and `AR_RECEIPT_METHOD`. At extraction (`sql/02`) and deploy-time cleanup (`sql/26`), polymorphic IBY joins (`IBY_PMT_INSTR_USES_ALL.EXT_PMT_PARTY_ID`) are filtered strictly to `piu.payment_flow = 'FUNDS_CAPTURE'`, `iby.payment_function = 'CUSTOMER_PAYMENT'`, `iby.org_type = 'OPERATING_UNIT'`, and `iby.acct_site_use_id is not null` so supplier `DISBURSEMENTS` rows are never staged or exported. |
| **`D-06`** | **Pre-Existing `GL_CODE_COMBINATIONS` Required Before Cutover** | All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`ENABLED_FLAG = 'Y'`, `DETAIL_POSTING_ALLOWED_FLAG = 'Y'`, `SUMMARY_FLAG = 'N'`, active dates, matching non-blank `target_bsv`) in `GL_CODE_COMBINATIONS` before `CUTOVER`. Missing or non-postable CCIDs are `ERROR` in `validate_project` even when COA Dynamic Insertion is `'Y'`; blank `tgt_bsv` when `tgt_org_id` is set is also `ERROR`. |

### 8.2 Round 2 Challenge Round Dispositions (`16 / 17` Withdrawn + `1 / 17` Valid Rebuttal Accepted)

| Model | Challenges Sent | Outcomes |
|---|---:|---|
| **Ergo 1.0** | `8` (`CH-ERGO-01` – `CH-ERGO-08`) | **8 / 8 conceded & withdrawn:** `N-04` (`val_status`/`include_yn` `ORA-00904`), `N-14` (`su.include_yn`), `B-02` (account-level payment blocker), `B-04` (column-shift/`100x` blocker — keep optional locale-independent `TO_NUMBER` hardening in `ebs/02`), `N-03` (BIU trigger claim), `N-16` (retry preflight filter), `N-20` (`BOOLEAN` LOV call), `N-24` (duplicate), `N-29` (`1,000x` parser bug). |
| **Kimi K3** | `4` (`CH-KIMI-01` – `CH-KIMI-04`) | **4 / 4 conceded & withdrawn:** `CH-KIMI-01` (Page 10 writability & currency-only upload), `CH-KIMI-02` (cloning `PENDING`/`UNCONFIRMED_MATCH` into `DELTA_RETRY`), `CH-KIMI-03` (remote query in `generate_export_batch` & destructive Sheet 5 Catch-Up), `CH-KIMI-04` (`C-17` API defect). |
| **Opus 5.5** | `2` (`CH-OPUS-01` – `CH-OPUS-02`) | **2 / 2 conceded & withdrawn:** `CH-OPUS-01` (`timestamp_to_scn` 3.1s lag — catch `ORA-01466`/`ORA-08180` cleanly) & `CH-OPUS-02` (`README` vs `ebs/03` `HEADER` retry state direction — tighten `ebs/03` + clarify 1 line in `ebs/README`). |
| **GPT-6** | `3` (`CH-GPT6-01` – `CH-GPT6-03`) | **2 / 3 conceded & withdrawn** (`CH-GPT6-01` `BILL_TO`-only IBY restriction under `D-05`, `CH-GPT6-02` `H13` Pt 2 pre/post IBY version snapshots under `D-04`) + **1 / 3 valid `ALL_SOURCE` rebuttal accepted by us (`CH-GPT6-03`)**: `APPS.FND_LOOKUP_VALUES_PKG.UPDATE_ROW` updates `ENABLED_FLAG` and active dates across all languages, so `ebs/00` adopts `UPDATE_ROW` and moves `COMMIT` after `AR_LOOKUPS` assertion. Also adopted GPT-6's critical live-data discovery that `IBY_PMT_INSTR_USES_ALL.EXT_PMT_PARTY_ID` is polymorphic (`FUNDS_CAPTURE` vs `DISBURSEMENTS`). |

### 8.3 Confirmed `v2.1` Remediation Scope (All 4 Layers)

1. **EBS R12.2 Loader Kit (`ebs/`):**
   - `ebs/00_apps_seed_hz_created_by_module.sql`: Replace direct `UPDATE fnd_lookup_values` with `fnd_lookup_values_pkg.update_row(...)` when any installed/base language row is disabled or date-expired (`CH-GPT6-03`, `GPT-6 M3`, `Kimi Low 21`), and move `commit;` after the `ar_lookups` assertion.
   - `ebs/02_xxcr_ebs_cust_load.ctl`: Keep exact 120-column layout and add locale-independent `TO_NUMBER(..., 'NLS_NUMERIC_CHARACTERS=''.,''')` expressions on the 6 `DECIMAL EXTERNAL` numeric fields (`Ergo CH-ERGO-04`).
   - `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`:
     - Fix `CUSTOMER` ID predicate order: `hca.cust_account_id=r.src_ebs_id_1 and hca.party_id=r.src_ebs_id_2` (`B2` / `B-2` / `B-01`).
     - Tighten `HEADER` (`batch_uuid` 32-hex check, `export_mode` whitelist, `CUTOVER`-only-on-`PTRXI` & `DRY_RUN`-no-`IMPORT`-on-`PTRXI` matrix, `VALIDATE Retry=Y` non-empty check, require `HEADER.load_status='VALIDATED'` for both `IMPORT` modes, and set `HEADER.load_status='ERROR'` whenever `l_pending > 0`).
     - Allow any active Target-OU `SITE_USE` parent on `IBY_INSTRUMENT` (`D-05`) while keeping `BILL_TO`-only on `PROF_AMT` and `AR_RECEIPT_METHOD`.
     - Reject contradictory `AR_RECEIPT_METHOD` `(primary_flag, order_of_pref)` combinations, unify effective primary expression across preflight & `payment_row`, and verify symmetric primary equality on `SKIPPED_EXISTS`.
     - Capture real `x_cust_acct_relate_id` via 6-arg `hz_cust_account_v2pub.create_cust_acct_relate` and check all 4 flags/type + single-row cardinality on existing `ACCT_RELATE` (`B4`, `H-2`, `High 8 & M15`, `N-05`).
     - Enforce `hcp.status='A'` + ambiguity/missing checks in `profile_id()`; add preflight duplicate `(parent_stg_site_use_id, currency_code)` guard on `PROF_AMT`.
     - Block secondary `primary_flag='N'` `SITE_USE` creation when no active Target-OU primary exists in EBS yet and a `'Y'` sibling exists in the batch (preventing TCA auto-promotion).
     - Remove `ood.operating_unit=p_ctx.org_id` in `warehouse_code` (`Opus L-5`).
     - Tighten `REUSE_PARTY_SITE` (`location_id` + `attribute11`), existing `SITE_USE` (symmetric `primary_flag`, `gl_id_rev`, `payment_term_id`, `bill_to_site_use_id`, active `credit_hold`), no-email `NEW_PERSON` replay (`count(*)=1` with `job_title`/`department`), and deterministic `PAYMENT_INSTR` pass ordering (`order_of_pref asc nulls last, seq_no`).
   - `ebs/README_EBS_CUTOVER_DEPLOY.md`: Clarify the `HEADER = 'ERROR'` -> `VALIDATE (Retry = Y)` -> `HEADER = 'VALIDATED'` -> `IMPORT (Retry = Y)` retry state machine (`Opus CH-OPUS-02`).

2. **App 600 Core & Cutover SQL (`sql/02` & `sql/26`):**
   - `sql/02_xxcr_packages.sql`: Prepend `set define off`, upgrade `XXCR_EBS_OU_CACHE` (composite PK `(db_link_name, org_id)`, explicit 11-column insert) and `XXCR_EBS_REF_LOVS` (link-leading `UK1`/`IX2`), add `extracted_db_link_name`/`extracted_src_org_id` to `XXCR_PROJECTS`, expose `active_project_db_link` + autonomous `ensure_ebs_caches` + atomic `prepare_and_start_extract_job`, remove OU striping on `'WAREHOUSE'`, filter polymorphic IBY joins strictly to `FUNDS_CAPTURE`/`CUSTOMER_PAYMENT`/`OPERATING_UNIT`/`acct_site_use_id is not null` + `instrument_type` dedup, add `jtf_rs_resource_extns_vl` salesrep fallback, enforce `D-06` (`detail_posting_allowed_flag='Y'`, missing CCID = `ERROR`, blank `tgt_bsv` = `ERROR`), skip `assert_db_link_exists` when `tgt_coa_id is null`, add `VAL-310` (duplicate Sheet 5 currency) & `VAL-311` (shared-account/`REUSE_PERSON` immutability), align `VAL-309`, normalize + log all persisted `3_Site_Uses` edits, stop stamping `last_validate_at` on warning ack, and append post-compile `USER_ERRORS` check.
   - `sql/26_xxcr_phase2_cutover_recon.sql`: Add `whenever sqlerror exit sql.sqlcode rollback`, zero-grant autonomous `SET TRANSACTION READ ONLY` / `SERIALIZABLE` single-SCN snapshot isolation (eliminating `SYS.DBMS_FLASHBACK` / `AS OF SCN` completely) with `ORA-00054`/`ORA-08177` (`-20609`) retry guard, hardened `db_link_name` check-constraint swap, project/link-scoped cleanup including legacy account-level & non-`FUNDS_CAPTURE` IBY rows + explicit `COMMIT`, tightened `read_readiness` (`status`, `extracted_db_link_name`/`extracted_src_org_id`, `D-06` `tgt_bsv`, `greatest(updated_at, user_updated_at)`), `PAYMENT_INSTR` export ordering by `order_of_pref asc nulls last`, fail-closed `SUPERSEDED` download/retry/reconcile gates, full `DELTA_RETRY` ancestor closure & non-terminal parent blocker, `p_project_id` check + remote `HEADER` authenticity + full evidence reset + `STG_VALIDATED` mapping + complete parent/attribute/flag/IBY-`FUNDS_CAPTURE` verification in `verify_chunk`.

3. **APEX 26.2 UI Overlays (`apexlang/cust-rollout/`) & Docs:**
   - `p00001-home.apx`: Default new projects to `TMS` (`TTRXI`), link-filtered cascading `selectList` LOVs on `P1_NEW_SRC_ORG_ID`, `P1_NEW_TGT_ORG_ID`, and `P1_SRC_ORG_ID`, link-scoped cache counts, atomic `prepare_and_start_extract_job`, and Catch-Up `db_link_name` switch guard.
   - New overlays `p00005-bulk-remap-defaults.apx` and 17 `shared-components/lovs/lov-ebs-*.apx`: Filter all `xxcr_ebs_ou_cache` and `xxcr_ebs_ref_lovs` queries by `xxcr_rollout_pkg.active_project_db_link(...)` (and remove OU restriction on `lov-ebs-warehouses.apx`).
   - `p00060-ebs-cutover-recon.apx`: Fix embedded comma in `P60_RECON_FILTER` + fallback + `'STG_VALIDATED'` handling, clarify `DRY_RUN` label + reset on project switch, pass `P0_PROJECT_ID,P60_BATCH_ID` in download redirect, pass `p_project_id` to `reconcile_batch`, and scope `handle-p60-actions` server-side condition to the 4 action requests.
   - Update `README.md`, `App_600_Phase2_EBS_Cutover_Summary.md`, and author `Model_Review_Brief_v2.1_2026-12-16.md` with fresh `v2.1` SHA-256 digests and all 4 offline verification gate results.

### 8.4 `v2.1` Execution & Offline Verification Stamp (2026-12-16)

- **Status:** **`v2.1` COMPLETE & OFFLINE-VERIFIED.** Live deployment & dress rehearsal (`Wave 2E`) on `APEXQ_AWS` + `TTRXI`/`DTRXI4` has **not** been executed and awaits explicit deployment approval per `AGENTS.md` Rule #2.
- **Zero `SYS`/DBA Grants Required on `APEXQ_AWS`:** `sql/26` uses standard Oracle `PRAGMA AUTONOMOUS_TRANSACTION` + `SET TRANSACTION READ ONLY` / `SERIALIZABLE` single-SCN snapshot isolation (no `SYS.DBMS_FLASHBACK` grant needed; deploys directly as `GL_ACCOUNTS`).
- **Gate 1 — EBS PL/SQL Linter (`lint_plsql.py`):** `OK: lint clean across 2 file(s)` (exit `0`) on `ebs/00_apps_seed_hz_created_by_module.sql` and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
- **Gate 2 — 120-Column Wire-Contract Parity & `v2.1` Anti-Regression Audit:** `PASS` (exit `0`) — exact `1..120` column parity across `ebs/01`, `ebs/02`, and `sql/26`; `0` prohibited hits across `hca.party_id=r.src_ebs_id_1`, direct `update fnd_lookup_values`, embedded comma in `P60_RECON_FILTER`, positional `insert into xxcr_ebs_ou_cache values`, `ood.operating_unit` in `ebs/03`, `org_id` filter in `lov-ebs-warehouses.apx`, and `dbms_flashback` / `as of scn` in `sql/26`; positive presence verified for zero-grant `SET TRANSACTION READ ONLY` / `SERIALIZABLE` snapshot isolation, `detail_posting_allowed_flag`, `FUNDS_CAPTURE`, `x_cust_acct_relate_id`, 6x `NLS_NUMERIC_CHARACTERS` in `ebs/02`, and `active_project_db_link` across `p00005` + all 17 `lov-ebs-*.apx` overlays.
- **Gate 3 — Offline APEX 26.2 Validation (`SQLcl 26.3 /nolog` -> `apex validate`):** `Validation successful.` (exit `0`, `0` errors, `0` warnings across assembled App 600 overlaid with all **23** `.apx` files).
- **Gate 4 — Git Cleanliness (`git status --short`):** `0` modified tracked files in `C:\Dev\Gravity-Apex`.

#### Verified `v2.1` Technical Deliverable Fingerprints (`31` Technical Files)

| File | Lines | SHA-256 |
|---|---:|---|
| `ebs/00_apps_seed_hz_created_by_module.sql` | 240 | `fa06d3dfd33dbf18105bc48f5172adbc2ec496c619b624190dccc84d75dc6ca1` |
| `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 255 | `68015be61ff9fe82215c60061f8443e48917b2fa02eed2a947d29d70969879eb` |
| `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 2,095 | `4ab89e420cbd877a58657da3b94471a870202bec7c0cb96c9d2af3fd06d2e394` |
| `ebs/04_xbol_fnd_conc_prog_reg.sql` | 309 | `01fc4b31a82b12d9815720e6c38daf38a8ee7664298adacb9006629076e34971` |
| `ebs/README_EBS_CUTOVER_DEPLOY.md` | 78 | `b1a1257de4876ff29c845b8356f848669fea217107ead752940978baab8ad2c4` |
| `sql/02_xxcr_packages.sql` | 13,872 | `045268bd5ef2704a42de2036f1fd3f2a1e9d86880333c1f18574fa660091732e` |
| `sql/26_xxcr_phase2_cutover_recon.sql` | 2,800 | `a2134fe4d35424a2a2edd7b0fb9e06646d62e8e2169ed7d81f3f14754aec0e26` |
| `apexlang/cust-rollout/pages/p00000-global-page.apx` | 104 | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| `apexlang/cust-rollout/pages/p00001-home.apx` | 1,751 | `5fed20a246f2c7a4331685f012be3910b5952b43da909f225b46b7f4f7b1bfdd` |
| `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | 570 | `ca99894f73774aba7e538d98537f8e35e0de6a31f3211edec8bf9abfe691642c` |
| `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,705 | `bfd4d051bf107a1993a0a3399c15b625a34ec300dad86a53545718e27ebbaeee` |
| `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,410 | `fced893bb4c02950d2d7b405a42d1fa62fbf049becdd6d373110676f602c72b0` |
| `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | 21 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | 21 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | 21 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | 21 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | 21 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | 21 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | 21 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | 21 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | 21 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | 31 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | 21 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | 21 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | 21 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | 31 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | 21 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | 31 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` |
| `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | 21 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` |

---

## 9. Round 3 (`v2.1` -> `v2.2`) 4-Model Review Synthesis, Settled Challenges & Verification Closure (2026-12-16)

Following the Round 3 independent reviews of `v2.1` by **GPT-6**, **Opus 5.5**, **Kimi K3**, and **Ergo 1.0**, every disputed claim was fact-checked and settled before authoring `v2.2`:

### 9.1 Round 3 Challenge & Triage Settlement
- **GPT-6 (`3` challenges settled):** Conceded **`CH-GPT6-R3-01`** (provenance backfill filtered to non-draft/non-extracting projects + `last_validate_at = null`) and **`CH-GPT6-R3-03`** (keep `ebs/02_xxcr_ebs_cust_load.ctl` byte-unchanged; bound Sheet 5 & 7 numbers cleanly in `sql/02`). Partial settlement on **`CH-GPT6-R3-02`** resolved via active `IBY_PMT_INSTR_USES_ALL` date/owner check (`VAL-312` outside the COA gate + `sql/26` deploy cleanup).
- **Opus 5.5 (`3/3` conceded):** Conceded all 3 disputed points (`N-3` stranded `VALIDATED` retry semantics, `N-1` IEEE-754 float snap, `N-2`/`N-4`/`N-5` accepted cleanly in `v2.2`).
- **Kimi K3 (`4/4` conceded):** Conceded all 4 disputed points while keeping all confirmed high/medium findings (`High 3, 5, 6, 7, 8, 9` and `Medium 10, 11, 12`) in `v2.2`.
- **Ergo 1.0 (Direct Remediation — Challenge Skipped per Owner):** Applied all confirmed `v2.2` code fixes (`NB-02` 60-col parser, `NH-01..05` regex/auto-promotion/export-superseding/fail-closed link/scheduler cleanup, `NM-01..06` `BILL_TO` post-check/deploy cleanup/IBY rank/`SKIPPED_EXISTS` attributes, `NL-01..03`) while preserving untouched `ebs/02_xxcr_ebs_cust_load.ctl` and owner-locked `D-01`/`D-04` scope.

### 9.2 `v2.2` Remediation Scope Applied (`11` Modified Technical Files; `ebs/02` Untouched)
1. **EBS R12.2 Kit (`ebs/00`, `01`, `03`, `04`, `README`):**
   - `whenever sqlerror exit failure rollback` across all 4 SQL scripts + bottom `USER_OBJECTS` `VALID` (`2/2`) assertion in `ebs/03`.
   - Removed `PLS-00204` procedural PL/SQL `decode(...)` in `ebs/03` (`GPT-6 N01`) via null-safe `same_text` / `same_num`; expanded `SKIPPED_EXISTS` verification across `SITE` (all managed attributes/DFFs), `SITE_USE` (full supplied `hz_cust_site_uses_all` + `hz_customer_profiles`), `PROF_AMT` (`exchange_rate_type`, `min_statement_amount`, `min_dunning_amount`), `CONTACT` (symmetric `primary_flag` + parenthesized symmetric `GEN`/`MOBILE`/`FAX` matching for no-email `NEW_PERSON`), `ACCT_RELATE` (active account + active party + `src_ebs_id_1`/`2`), and `IBY_INSTRUMENT` (positive integer & unique `order_of_pref` preflight, earlier-rank sibling gate, `order_of_preference` check).
   - `VALIDATE` commits `HEADER.load_status='VALIDATING'` upfront before passes run (`GPT-6 B5`); `IMPORT Retry=Y` resumes both `ERROR` and stranded `VALIDATED` rows (`Opus N-3`, updated in `ebs/04` & `ebs/README`).
   - `check_site_use_primary` + `site_use_row` enforce `hcasa.status='A'`, block all-`'N'` groups on empty Target OUs, and verify post-create `primary_flag`.
2. **APEX Host SQL & PL/SQL (`sql/02`, `sql/26`):**
   - `sql/02`: `whenever sqlerror exit failure rollback`, filtered provenance backfill (`CH-GPT6-R3-01`), bottom recompile of `XXCR_AI_PKG` & `XXCR_CUTOVER_PKG` + `USER_OBJECTS` `VALID` check, `lock_project_row` & `supersede_export_batches` across mutating entry points, fail-closed `active_project_db_link`, POSIX `[:space:]` email/GL regexes, 60-col Excel parser (`col001..col060`) + IEEE-754 float snap + `Include='N'`/untouched-`REUSE_PERSON` bypass + null-safe `is_diff`/`is_num_diff` delta logging, locked `EXCHANGE_RATE_TYPE`/`RELATIONSHIP_TYPE` & Sheet 1 `F..M` + Sheet 3 `AX:AY` `"Y,N"` dropdown + Sheet 7 `Site-Use Location`, aligned freshness stamps (`last_validate_at >= updated_at`), `BILL_TO`-filtered `STEP D` & active `STEP E` enrichment, and `VAL-204`/`300`/`304`/`305`/`307`/`308`/`309`/`312`.
   - `sql/26`: `whenever sqlerror exit failure rollback`, fail-fast deploy cleanup + active IBY date filter, `clean_field` tab/CR/LF replacement, 15 new `expected_*` columns on `XXCR_EXPORT_LINES`, Target-OU/distinct-OU & `non_billto_prof_amt_cnt = 0` readiness/export gates, `CUTOVER` superseding both `CUTOVER` and `DELTA_RETRY` under `FOR UPDATE NOWAIT`, fixed `c_related_customers` & `BILL_TO` post-check, and deep live reconciliation in `verify_chunk` + aligned `l_err_cnt`/`l_pend_cnt` rollup.
3. **APEX 26.2 Page Overlays (`p00001`, `p00005`, `p00010`, `p00060`):**
   - `p00001`: added `btn-refresh-new-ebs-cache` (`REFRESH_NEW_EBS_CACHE`) on Create Project card and extended `run-refresh-ebs-cache` for both refresh requests.
   - `p00005`: added hidden `P5_LOADED_PROJECT_ID` to clear transient bulk inputs on project switch.
   - `p00010`: relabeled Payment Instruments `TGT_LOCATION_CODE` to `Site-Use Location`, enforced fail-closed `resolve_active_project(..., 'N')` on download, and pinned `P0_PROJECT_ID` in `P10_CUST_DL_URL`.
   - `p00060`: added hidden `P60_LOADED_PROJECT_ID` to reset `P60_EXPORT_MODE`/`P60_EXPORT_NOTES` (and `P60_BATCH_ID` except on `DOWNLOAD_BATCH_DAT`) across any project switch, and filtered default `max(b.batch_id)` to `b.status <> 'SUPERSEDED'`.

### 9.3 `v2.2` Offline Verification Stamp (2026-12-16)
- **Status:** **`v2.2` COMPLETE & OFFLINE-VERIFIED.** Ready for Round 4 verification ([Model_Review_Brief_v2.2_2026-12-16.md](Model_Review_Brief_v2.2_2026-12-16.md)) or live deployment & `TTRXI` dress rehearsal (`Wave 2E`) upon explicit owner approval.
- **Gate 1 — EBS PL/SQL Linter (`lint_plsql.py`):** `OK: lint clean across 1 file(s)` (exit `0`) on `ebs/00_apps_seed_hz_created_by_module.sql` and `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
- **Gate 2 — 120-Column Wire-Contract Parity & `v2.2` Anti-Regression Audit:** `PASS` (exit `0`) — `ebs/02_xxcr_ebs_cust_load.ctl` SHA-256 unchanged (`8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c`), `120/120` exact order/name parity across `ebs/01`, `ebs/02`, `sql/26` `header_column_line`, and `sql/26` `build_120_line` (`p01..p120`, `119` `c_tab` separators); `whenever sqlerror exit failure rollback` in all 6 SQL scripts (`0` old `exit sql.sqlcode`); `0` procedural PL/SQL `decode()`; `0` `[^@\s` / `[^.\s` regex bugs; `0` `dbms_flashback` / `as of scn`; `col051..col060` present in `sql/02`; all 15 `expected_*` columns present in `sql/26`.
- **Gate 3 — Offline APEX 26.2 Validation (`SQLcl 26.3 /nolog` -> `apex validate -input`):** `Validation successful.` (exit `0`, `0` errors, `0` warnings across assembled App 600 overlaid with all **23** `.apx` files).
- **Gate 4 — Git Cleanliness (`git status --short`):** `0` modified tracked files in `C:\Dev\Gravity-Apex`.

#### Verified `v2.2` Technical Deliverable Fingerprints (`11` Modified + `20` Unchanged = `31` Technical Files)

| File | `v2.1 -> v2.2` | Lines | SHA-256 |
|---|---|---:|---|
| `ebs/00_apps_seed_hz_created_by_module.sql` | **MODIFIED** | 240 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` |
| `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | **MODIFIED** | 255 | `1041cdd50cc809dad5d27e26e4a7c49b40396f0fc209d84f7ee772aeb17fb39a` |
| `ebs/02_xxcr_ebs_cust_load.ctl` | Unchanged | 141 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` |
| `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | **MODIFIED** | 2,314 | `66d2505012f53ef9e91dbd4e55913ea61f2abd1b3019321d989cd61ef856aa41` |
| `ebs/04_xbol_fnd_conc_prog_reg.sql` | **MODIFIED** | 309 | `891376e1fd2a939d6535f4d8d80e9c9585a34b561e9b5a24b71be9c6e090c8e9` |
| `ebs/README_EBS_CUTOVER_DEPLOY.md` | **MODIFIED** | 78 | `bbac635fe50dc2818fce1d767455db97f4d8b551955a691c1e4725a7970ad178` |
| `sql/02_xxcr_packages.sql` | **MODIFIED** | 14,296 | `aa2e1af03cd2319e8f58262224f35aded4f4b53077018bdaf128ed7c18c75699` |
| `sql/26_xxcr_phase2_cutover_recon.sql` | **MODIFIED** | 2,964 | `fb9d480542de8f92f79d6cda3a49ef5dbf0193bd59b6f6ec3d005beaf4abb2fc` |
| `apexlang/cust-rollout/pages/p00000-global-page.apx` | Unchanged | 104 | `14b0462c22f778c55de213592564eca9386ce24e7576d6d359f6fc1b37fcf56d` |
| `apexlang/cust-rollout/pages/p00001-home.apx` | **MODIFIED** | 1,785 | `c35e9fe52ee03ce51f44639805b05f7f5eaeb209a0f4b6817bf53b2b97b71ff8` |
| `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | **MODIFIED** | 591 | `aa12593c57b3d59b81cf3c2cfd105f3f5b4778fdbf5a92a4ecdf2f23978230af` |
| `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | **MODIFIED** | 4,711 | `398ec1b8abe3b63fdf89a37110413c1f2d2e29ced6657a2fa91e8cd9ef999bc6` |
| `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | **MODIFIED** | 1,429 | `a1a241a46bc8bacf9b5f025f729723111ef6d876a4fa0c72d6a021f34f88e5a1` |
| `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` + 17 `lov-ebs-*.apx` | Unchanged (18 files) | 21–127 | Byte-identical to `v2.1` table above (verified in [Model_Review_Brief_v2.2_2026-12-16.md](Model_Review_Brief_v2.2_2026-12-16.md)) |

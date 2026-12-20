# Claude Opus — App 600 Phase 2 `v2.7` Independent Pre-Cutover Review (Round 6)

**Date:** 2026-12-19
**Reviewer:** Claude Opus 5.5 (independent, adversarial, read-only)
**Scope:** All 35 technical deliverables in `Model_Review_Brief_v2.7_2026-12-18.md` §1, plus parent-repo context (`C:\Dev\Gravity-Apex\sql\15_xxcr_ai_dup_review.sql`, `17_…`, `01_…` for constraint/AI-package context only).
**Independence:** No other model review, challenge, `Consolidated_*`, `Prompt_for_Astra_*`, or customer `.docx`/`.xlsx` file was opened, listed for content, or searched. The only files read in this folder were the brief, this prompt, the 35 deliverables, and `README.md` / the v2.7 action plan (staged together with the brief but not relied on for any finding).
**Read-only:** No file was modified except writing this report. No database connection was used.

---

## 1. Audit Metadata & SHA-256 Verification

**Result: 35 / 35 exact matches** on line count (`wc -l` newline count), byte size, and SHA-256 against brief §1. All 35 files end with LF and contain **0 CR (`\r`) bytes**.

**Dual-tree byte parity: 29 / 29 IDENTICAL** — 27 `.apx` overlay files vs `C:\Dev\Gravity-Apex\applications\cust-rollout\cust-rollout\` and 2 `.sql` files vs `C:\Dev\Gravity-Apex\sql\` (byte-for-byte comparison, not hash-only).

| # | File | Lines | Bytes | CR | SHA-256 (verified = §1) | Dual-tree |
|---:|---|---:|---:|---:|---|---|
| 1 | `ebs/00_apps_seed_hz_created_by_module.sql` | 240 | 7,636 | 0 | `8bdc1eeef009a9df9db28821d0530b25e72624e835f13a968de8985a286dd73b` | n/a (EBS kit) |
| 2 | `ebs/01_bolinf_xxcr_ebs_cust_load_stg.sql` | 307 | 12,614 | 0 | `f952e61419fa8adad9d218a2cbf5c2ddf0a907cec20633eb530d308dcc549656` | n/a (EBS kit) |
| 3 | `ebs/02_xxcr_ebs_cust_load.ctl` | 141 | 6,056 | 0 | `8773701110279615f2fbfd7fcbd906eec25354a98d4f311f23b7766d5388286c` | n/a (EBS kit) |
| 4 | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql` | 2,461 | 100,632 | 0 | `25d9299ee62b8dcbe2611b9f4d9214f65e0d0dff97998f7e10c41606e20a0b49` | n/a (EBS kit) |
| 5 | `ebs/04_xbol_fnd_conc_prog_reg.sql` | 313 | 13,308 | 0 | `125b74fb81fe33683e7c59e600b7f7dd2a496272d048d027ecd9ec94177a7e43` | n/a (EBS kit) |
| 6 | `ebs/README_EBS_CUTOVER_DEPLOY.md` | 77 | 10,737 | 0 | `40b73e11056edd898e1886b50ea42542bc6c65ad9ee7b3654a42fe52d096d516` | n/a (EBS kit) |
| 7 | `sql/02_xxcr_packages.sql` | 18,744 | 897,589 | 0 | `1d971fb520a922f76281312a469e37fe689c08d004bed3d82393658f6c435c0c` | IDENTICAL |
| 8 | `sql/26_xxcr_phase2_cutover_recon.sql` | 3,370 | 161,018 | 0 | `cdab33bf95f95ee6fc1d8412cf836fced06928bb3355021c587761635430b8d4` | IDENTICAL |
| 9 | `apexlang/cust-rollout/pages/p00000-global-page.apx` | 605 | 30,583 | 0 | `d9a08050560ba74410b77ee6fac0f1325975a11bd49660ab3625ff408988125a` | IDENTICAL |
| 10 | `apexlang/cust-rollout/pages/p00001-home.apx` | 1,933 | 61,684 | 0 | `db2fbb08bea9dc2097f3fdb3a00217f734e38f78a8d76733b64f42cd87b70dfd` | IDENTICAL |
| 11 | `apexlang/cust-rollout/pages/p00005-bulk-remap-defaults.apx` | 626 | 20,295 | 0 | `d7b9ec5712f1f7c27f05bc64a64d71fe810f499c80936efdad321f8a785c11cf` | IDENTICAL |
| 12 | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` | 4,949 | 125,149 | 0 | `2727b33b5c626dd50ccd9b59666c44924a26afe2e8d583e1c55a37812a886a28` | IDENTICAL |
| 13 | `apexlang/cust-rollout/pages/p00040-find-duplicates.apx` | 1,320 | 37,688 | 0 | `289c4bb88c3f6cfa2012add6ad4a4dcf02efe89a229adf2fb74a40c5daeeeec2` | IDENTICAL |
| 14 | `apexlang/cust-rollout/pages/p00050-validation-phase.apx` | 951 | 28,191 | 0 | `1de699cf50bdf93a51b42650562b2a290b56f99fc9ef6ab4a878b3a08d9ba3a9` | IDENTICAL |
| 15 | `apexlang/cust-rollout/pages/p00060-ebs-cutover-recon.apx` | 1,530 | 45,357 | 0 | `5a0bd2c40dff3516dde660ee322079f9c49d6cc198ab39bb650a9c8b924b15c5` | IDENTICAL |
| 16 | `apexlang/cust-rollout/pages/p00080-security-admin.apx` | 1,867 | 58,749 | 0 | `c53aa4e1bbfdd0dc85b64790770cb2794993071124d1af865547aba69b5fc1d7` | IDENTICAL |
| 17 | `apexlang/cust-rollout/pages/p00090-about.apx` | 1,438 | 110,380 | 0 | `972b077ac25f4e15d2741cc3b725511a00c38c9c76314e09be7b2ed9d42e2967` | IDENTICAL |
| 18 | `apexlang/cust-rollout/shared-components/lists/navigation-menu.apx` | 127 | 2,342 | 0 | `4579152321ddbe7fb4ca2bd7002911011798a24ef2389857942ec3bc74624bcf` | IDENTICAL |
| 19 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-autocash-rules.apx` | 21 | 621 | 0 | `dc4b0b74e858e6df12603c0d82554d6043a2b80272aa45c175cd4df4ff41134f` | IDENTICAL |
| 20 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-collectors.apx` | 21 | 612 | 0 | `a9c654864f6b1f3fbb5b608d87580044a40eba14bbc69bb30bc2bf17de94aaa7` | IDENTICAL |
| 21 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-countries.apx` | 21 | 609 | 0 | `6b306775ed21714627ede2ba2045719eb655156a87c7fc03475d94a56e2bf69f` | IDENTICAL |
| 22 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-currencies.apx` | 21 | 615 | 0 | `f38e5fc482613f9f28ced2898a9e27f98405db5e18e78cdf7c8e1a6523f8f20b` | IDENTICAL |
| 23 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-customer-classes.apx` | 21 | 626 | 0 | `7f10c35eea080f040ed1076349a12855e5830c2cf484bdb12e79c7065c45c6af` | IDENTICAL |
| 24 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-dunning-sets.apx` | 21 | 615 | 0 | `685abfc08166cd64018fdd53356fd65a1162d17c270739a99a11733203f90683` | IDENTICAL |
| 25 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-fob.apx` | 21 | 595 | 0 | `4792b36a2169976cdb4db342c94fca480c3ceec1d0e9b891c6de8ffa92b3fbcf` | IDENTICAL |
| 26 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-freight-terms.apx` | 21 | 618 | 0 | `74660bc7d96824261bb584145b2c8c96b2a06c22128be2b5c83d4bb92abcbd90` | IDENTICAL |
| 27 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-grouping-rules.apx` | 21 | 621 | 0 | `892ef9daf4eea02e31f693434c3175ffa65b92a5f165cdea23077955db62aa0e` | IDENTICAL |
| 28 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-order-types.apx` | 31 | 1,023 | 0 | `6988e980ce3ed4a433dc3f2c2d5aa3608a5db27e7ff48085ee4ca72ef525e4ca` | IDENTICAL |
| 29 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-payment-terms.apx` | 21 | 618 | 0 | `3b505835c909838e1b3ff3ca57d8689082d8a9e2d6c241a7f6ebb115c811da59` | IDENTICAL |
| 30 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-price-lists.apx` | 21 | 612 | 0 | `34a662ee21162b1da93183f56b0c187553cdc4474331a3a9561225b370950eab` | IDENTICAL |
| 31 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-profile-classes.apx` | 21 | 623 | 0 | `b96b430f1cbace499de0cc09cf4854585a409fc1d930e1a11a0fde9962b28df2` | IDENTICAL |
| 32 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-receipt-methods.apx` | 31 | 1,035 | 0 | `6931398ff6e07544fb0dd80a8e7d03819898f59f289e83779af781f61c36f86b` | IDENTICAL |
| 33 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-stmt-cycles.apx` | 21 | 617 | 0 | `dfa6fbc6b3efbdb7f1153d4baaed80e6f51ae0bf6712ef0ae22c09761eee338b` | IDENTICAL |
| 34 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-tax-codes.apx` | 31 | 1,017 | 0 | `d5f4f9916a48c92f4a2e0b83b4b0b056751a1e026a2c8c7797b844f624fff80a` | IDENTICAL |
| 35 | `apexlang/cust-rollout/shared-components/lovs/lov-ebs-warehouses.apx` | 21 | 609 | 0 | `5b33666cd4c3a2c8f428e925747c3d7a6b7ea95aec2ebba7498eb9636e29f74c` | IDENTICAL |

**Read-only `SELECT` queries executed:** none. No DB MCP connection (`APEXQ_AWS`, `EBS_TTRXI`, `DTRXI4`, `@ADG`, `@TMS`, `@TMS_DTRXI4`) was available in this session, so every finding below is from static source analysis. Findings say where runtime behaviour still needs proving.

---

## 2. Overall `v2.7` Verdict

### `GO FOR FULL-VOLUME TTRXI / DTRXI4 REHEARSAL & PROD CUTOVER PREP` — with one condition

No **Blocker** was found. The locked architecture (`D-01`–`D-10`) is implemented consistently, and the main v2.4–v2.7 claims hold in source.

**Condition (fix before the rehearsal):** **H-01**. `normalize_product_line_filter` turns `.*` (offered by the Page 1 error message and the Page 90 Help as "all product lines") and any dot/star-only regex into a pattern that matches **no** product line. That silently mis-scopes extraction. The fix is 2–3 lines and needs no architecture change. Until it ships, the workaround is to enter `%` or `^.*$` instead of `.*`.

The two **Medium** items (M-01 background-upload queue window, M-02 `copy_party_site_emails` not covered by `VALIDATE`) do not block the rehearsal, but the rehearsal should prove them (Tests 1 and 2 in §5). They should be fixed or consciously accepted before PTRXI.

| Severity | Count |
|---|---:|
| Blocker | 0 |
| High | 1 |
| Medium | 2 |
| Low | 8 |

---

## 3. Verification of `v2.4`–`v2.7` Claimed Changes (§4)

| Area | Status | Evidence (`file:line`) |
|---|---|---|
| **v2.5 `exclude_target_ou_existing` (VAL-313 mass exclude)** | **VERIFIED** (one Low UX gap, L-04) | `sql/02:12754-13042`. Only `ERROR` rows with `TARGET_OU_SITE` (`:12864-12866`) / `TARGET_OU_SITE_USE` (`:12884-12886`); never `TGT_PRIMARY_FLAG` or the `WARNING` 313-D (`:11690-11722`). Downward cascade `:12895`. Upward prune of sites `:12898-12924` and customers `:12933-12974` with `excluded_reason='MANUAL'`, `action_code='SKIP'`. Stale validation is refreshed first (`:12836-12840`). `snapshot_revision+1` `:12993-12996` invalidates workbooks and batches (`sql/26:2690-2697`). Re-validate `:13031`, audit `:13033-13041`. Page 50 button, condition, confirm and submit: `p00050:702-738, 770-810, 875-892`. |
| v2.5 `Val Rules` column / `STG_ROW_ID` / Page 50 CSV-Excel-HTML | **VERIFIED** | `sql/02:13156-13164, 13794, 14024`; `p00050:149-159, 482-497`. |
| **v2.6 Page 0 modal, `fetch()` Blob download, `pageshow` reset** | **VERIFIED** (Low UX L-08) | `p00000:232-267` (modal, MM:SS timer, 8 s Hide), `:293-338` (non-OK / `text/html` → parsed error alert; `revokeObjectURL`), `:494-503` (double-submit guard), `:511-513` (`pageshow`). Download sources build the BLOB fully before `apex_http.download` (`p00010:4752-4758`, `p00040:1101-1107`), so a server error cannot produce a half-written `.xlsx`. |
| v2.6 `XXCR_BG_PROGRESS` + `POLL_BG_STATUS` | **VERIFIED** | Table DDL `sql/02:82-101`; autonomous `set_bg_progress`/`clear_bg_progress` `:617-663`. "Running" is decided **only** from `USER_SCHEDULER_JOBS` state (`:18603-18665`), so a stale progress row (killed job) cannot show a stuck banner. `ajaxCallback` on `p00001:1908-1929`, `p00010:4923-4946`, `p00040:1295-1318`, each with `@can-view-project` plus a server-side `can_view_project` check (`sql/02:18572-18580`). |
| **v2.6 `start_or_run_excel_upload` / `start_or_run_dup_upload` / `run_*_job` / `assert_no_running_xls_import_job`** | **PARTIALLY CLOSED** — see **M-01** | Sync/background split and version/B1:B2 guard up front: `sql/02:16701-16876`, `18172-18333`. Job bodies with `mark_*_failed` + `clear_bg_progress` + re-raise on failure: `:16584-16699`, `:18067-18170`. Assert `:985-993`, `lock_project_row` `:995-1015`. Header status `'PARSED'` matches `XXCR_DUP_IMP_STAT_CK` (parent `17_xxcr_wave6…:71`). Gap: the create→enable window `:16838-16855` / `:18296-18312` (M-01). The Page 40 AI start is not gated (L-06). |
| **v2.7 FIX-01** functional-currency Open AR + dynamic headers + tax-label rename | **VERIFIED** | `nvl(acctd_amount_due_remaining, amount_due_remaining)` at `sql/02:3213, 4638, 4786, 7268, 7276, 7368, 7373`. `src_currency_code` comes from the source ledger (`:2004`). Excel headers `:13744, 13844, 13986`; Page 10 `p00010:1261, 3125, 4137` with `P10_SRC_CURR` set in `:4796-4803`. Parser accepts both tax labels `sql/02:15573`; new header `:14002`. |
| **v2.7 FIX-02** `normalize_product_line_filter` + dynamic `oth_lines` | **BROKEN** for regex-only inputs — see **H-01**; dynamic negation itself **VERIFIED** | Function `sql/02:779-825`; `is_valid_regex` `:827-843`. All six `oth_lines`/`oth_cnt` predicates use `not regexp_like(…, :awp_re)` (`:2970, 2994, 3017, 4394, 4417, 4439`). I checked the positional `USING` lists against the bind order (15 binds each, `:3071`, `:4493`): they match. Wired into `create_project` `:2233`, extract `:2912`, catch-up `:4305`, `prepare_and_start_extract_job` `:5900`, Page 1 `p00001:1785`. `Product Scope` header `sql/02:13732, 13976`. |
| **v2.7 FIX-03** TMS site-use ownership + opt-in clean | **VERIFIED** (Low L-08 nit) | `apply_mapping_rules` `sql/02:7551-7590` (BILL_TO-only term/order type/price list/tax; SHIP_TO-only warehouse). `bulk_manipulate_data` `:7682-7726` (scoped updates + opt-in clean). Page 5 `p00005:301-330, 457-468, 595-605`. |
| **v2.7 FIX-04/05** two-pass contact dedup | **VERIFIED** | `sql/02:8969-9134`. `person_bucket` `:8993-8999`. 4A survivor ranking `:9010-9019`, one survivor per bucket, so exactly one pair row per clone (`:9072-9086`). Safety guards (last name / phone / mobile / responsibilities ⊆ survivor) `:9056-9071`. 4B over `rn_4a = 1` survivors only `:9023-9035, 9112-9126`. Pair-scoped `KEEP_BOTH_OVERRIDE` suppression in both directions `:9078-9085, 9118-9125`. Auto-exclude touches only `recommended_action='EXCLUDE_DUPLICATE'` contact rows `:9991-10023`. |
| v2.7 `XXCR_CUTOVER_PKG` blocking vs informational duplicates | **VERIFIED** | `sql/26:967-973` (blocking = `CUSTOMER`/`ADDRESS_SITE`/`SITE_USE`; `CONTACT` → `open_contact_dup_cnt`). Gate `:1051`. Text `:1088-1103`. DELTA_RETRY parent / CUTOVER-ancestor lineage unchanged (`sql/26:1590-1625`). |
| v2.7 Workbook 1 `Party_Name` + contact refs | **VERIFIED** | Headers `sql/02:17245, 17251, 17347, 17465`. Dup parser is header-mapped over `col001..col030` (`:17799-17818`), Dup_ID ↔ printed pair cross-check `:17936-17947`, pair fallback `:17950-17961`. Widest Workbook 1 tab (A..X = 24 columns) fits the 30-column read. |
| **v2.7 ENH** delivery emails (`refresh_site_delivery_emails`) | **VERIFIED** (Low L-02) | `sql/02:7393-7508`: 800-ID IN-list chunks, `OWNER_TABLE_NAME='HZ_PARTY_SITES'`, `status='A'`, three `TX-*` purposes, de-duplicated (`group by … lower(trim(email))`), `LISTAGG … ON OVERFLOW TRUNCATE`, keyed on `coalesce(tgt_reuse_party_site_id, src_party_site_id)`. Invoked in enrich Step I `:7127`. Columns added idempotently `:78-80`. |
| **v2.7 ENH `copy_party_site_emails`** (`ebs/03`) | **VERIFIED for IMPORT semantics; PARTIALLY CLOSED for VALIDATE parity** — see **M-02**, L-01 | `ebs/03:662-723`, called only after a *new* party site is created (`:893-903`). Source = `coalesce(src_ebs_id_4, src_ebs_id_2)`; `sql/26:1915-1917` exports `src_ebs_id_4 = src_party_site_id`. Purpose filter `:681`, `created_by_module='XXCR_ROLLOUT'` / app 222 `:708-709` (`ebs/03:44-45`), single explicit primary `:702-707`, `api_ok` → `fail` → `rollback to sp_row` (`:2199, 2223`): the site row is atomic, so a retry with `Retry=Y` cannot leave orphan emails. |
| v2.7 Credit Check (Y/N) at AX | **VERIFIED** | Writer `sql/02:14116`; strict Y/N parse/save `:15588, 15697, 15840`; delta tracking `:8435, 8447`; export `sql/26:2043`; Page 10 `p00010:3288-3297`. |
| v2.7 10-tab Workbook 2 | **VERIFIED** | `sql/02:13521-13547` (`8_Validation_Rules` rId9, hidden `9_EBS_LOVs` rId10, `localSheetId="8"`). Parser skips `8%VALIDATION%RULE%` / `9%LOV%` (`:15123-15125`); an unrecognised legacy LOV tab resolves to mode `null` and is skipped (`:15196-15224`). Widest tab (Tab 3, A..BC = 55 columns) fits the 60-column parser. |
| **v2.7 Page 50 `sqlQuery` IG + `ACK_YN` save** | **VERIFIED in source; runtime still unproven** (Low L-03) | `p00050:49-529`: `sqlQuery` with `PARTY_NAME`/filters, PK `ERROR_ID` (`:407-420`, not `queryOnly`), every non-ACK column `queryOnly: true`, per-row read-only `:SEVERITY <> 'WARNING'` (`:341-345`), `editAuthorization update: @can-approve-finance` (`:134-136`). Custom PL/SQL target → `acknowledge_warning` (`:919-948`). Maker-Checker SoD is kept server-side: `sql/02:12610` lock, `:12619` role, `:12638-12652` SoD, `:12628` WARNING-only. `P50_ADMIN_OVERRIDE_YN` is in `pageItemsToSubmit` (`p00050:110`) and only counts for `is_admin` (`:932`). |
| v2.7 Page 90 21-row live dictionary + downloads | **VERIFIED** | 21 `select` branches `p00090:71-215` (row 21 = `XXCR_BG_PROGRESS`); download DAs `:1300-1390` use `xxcrDownloadFile` with a checksummed `apex_page.get_url` (`:1410-1422`). |

---

## 4. New or Remaining Findings

### H-01 — `.*` (documented "all product lines") and any dot/star-only regex become "match nothing" (High)

- **Where:** `sql/02_xxcr_packages.sql:792` (passthrough test), `:801-802` (wildcard branch), `:807` (else branch), `:797-798` (token loop). Advertised in `p00001-home.apx:1458, 1476` (validation message "… `.*` or `^1[0-9]{3}$` …") and `p00090-about.apx:628` ("`.*` for all product lines").
- **Mechanism:** The passthrough class `[][(){}|+?^$\\]` contains neither `.` nor `*`. Input `.*` therefore takes the wildcard branch: `replace('.','\.')` then `replace('*','.*')` gives `^\..*$`, a regex that needs a **literal dot** at the start. I reproduced this by emulating the function:

  | Input | Stored / used `awp_re` | Matches `1010`? | Matches `4010`? |
  |---|---|---|---|
  | `.*` | `^\..*$` | no | no |
  | `4.*` | `^4\..*$` | no | no |
  | `1...` | `^1\.\.\.$` | no | no |
  | `4%`, `4*`, `4` | `^4.*$` | no | yes ✔ |
  | `1%, ,4%` | `^1.*$` (`4%` silently dropped: an empty token ends the loop at `:798`) | yes | no ✘ |

  `is_valid_regex` (`:827-843`) accepts all of these (the result compiles and is ≤ 60 characters), so nothing warns the user. Because AWP counts use `regexp_like(segment7, :awp_re)` and "other" uses its negation (`:2969-2970, 2993-2994, 3016-3017` and catch-up `:4393-4439`), **every** product line is classed as "other". Scope discovery and the `Product Scope`/`SHARED` classification then extract the wrong customer set (most likely none, or only "other"-only customers).
- **Impact:** A user following the on-screen instruction gets the wrong extraction scope for a project or a catch-up wave. It is visible in the counts, so it is not silent EBS corruption, but it breaks the `D-08` contract.
- **Lean fix (inside D-08):** Keep `.` unescaped in the friendly branch and expand only a bare `*`:
  ```sql
  -- replaces lines 801-808
  if regexp_like(l_tok, '^[0-9.*%]+$') then
    l_piece := regexp_replace(replace(l_tok, '%', '.*'), '(^|[^.])\*', '\1.*');
    if regexp_like(l_tok, '^[0-9]{1,3}$') then l_piece := l_tok || '.*'; end if;
  else
    l_piece := l_tok;   -- digits/letters only; nothing to escape for SEGMENT7 codes
  end if;
  ```
  Also change `exit when l_tok is null` (`:798`) to "skip empty tokens" (loop over `regexp_count(l_raw,'[^,;]+')`). Add `.*`, `4.*`, `1...`, `1%, ,4%` to the 7-case unit test.

### M-01 — Background upload queue window: project lock released while the job is invisible to the assert (Medium)

- **Where:** `sql/02:16838` (`commit`) → `:16840-16855` (`create_job(enabled=>false)`, 5× `set_job_argument_value`, `enable`); same pattern for duplicates at `:18296-18312`. The assert checks only `('RUNNING','SCHEDULED','RETRY SCHEDULED')` (`:967-980`). Stale cleanup drops anything else (`:16813-16825`, `:18271-18283`).
- **Mechanism:** After the explicit commit (and the implicit commits inside each `DBMS_SCHEDULER` call) the `FOR UPDATE` on `XXCR_PROJECTS` is gone, while the job sits in state **`DISABLED`**, which `is_xls_import_running` does not count. In that window:
  1. Any `lock_project_row` caller (Page 5 bulk remap, Page 50 exclude/ack, `resolve_duplicate`, another sync upload) passes the assert and mutates the project. The queued job then either fails as stale (fail-closed) or, if the user ticked **Override stale**, applies the file over the newer edit.
  2. A second **background** upload passes the assert, counts the first session's `DISABLED` job as "stale" and runs `drop_job(force=>false)`. Session A's next `set_job_argument_value` raises ORA-27475, its handler marks import A `FAILED`, and the user sees a confusing failure. If timing is reversed, B fails with ORA-27477 instead.
- **Impact:** A narrow (milliseconds) but real hole in the v2.6 claim "`assert_no_running_xls_import_job` blocks concurrent mutations". It only shows up with more than 1,000 customers and concurrent users, which is exactly the full-volume rehearsal profile.
- **Lean fix:** `set_bg_progress(…,'XLS_IMPORT'|'DUP_IMPORT',…, true)` is already committed autonomously **before** the window (`:16827`, `:18285`). Make `is_xls_import_running` also return `'Y'` when a `xxcr_bg_progress` row of that `job_type` exists with `updated_at > systimestamp - interval '2' minute` and no job is in a terminal state. Alternatively count `'DISABLED'` for these two job names and skip them in stale cleanup unless older than a few minutes. Either way, no new objects are needed.

### M-02 — `copy_party_site_emails` is never exercised by `VALIDATE`, so a VALIDATE pass cannot predict an IMPORT failure (Medium, untested operational risk)

- **Where:** `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:860-862` (`VALIDATE` returns before any create), `:893-903` (create party site → copy), `:712-721` (TCA call), `:2220-2226` (row rollback).
- **Mechanism:** `hz_contact_point_v2pub.create_email_contact_point` validates `contact_point_purpose` (AR lookup `CONTACT_POINT_PURPOSE`), `email_format`, `created_by_module`, and so on. Source rows are copied with their raw purpose (`:701`). If any `TX-CUS-INV` / `TX-CUS-STM` / `TX-EXL-STMT` lookup code is disabled or end-dated in the target instance while historical contact points still carry it, every `NEW_ADDRESS` site whose source party site has that purpose fails in **IMPORT** only. The whole SITE row rolls back (location, party site and account site), and its SITE_USE / PROF_AMT / CONTACT / PAYMENT_INSTR children then fail parent resolution. VALIDATE reports `VALIDATED` for the same batch. This path has not run live yet (brief §5A "Not Yet Exercised").
- **Lean fix:** In `site_row`, for `NEW_ADDRESS` rows with no address-matched party site (`p_result.secondary_id is null`), add a VALIDATE-and-IMPORT pre-check before line 860. For each distinct `upper(trim(contact_point_purpose))` on the source party site (same filter as `:677-682`), require an enabled, date-effective `AR_LOOKUPS`/`FND_LOOKUP_VALUES` row for `CONTACT_POINT_PURPOSE`, and `email_format in ('MAILTEXT','MAILHTML')` or null. Otherwise `fail('…delivery-email purpose X is not active in this instance')`.

### L-01 — `copy_party_site_emails` hygiene: duplicate copies and an unscoped source ID (Low)

- **Where:** `ebs/03:674-694`.
- (a) The `not exists` guard is evaluated **once** when the cursor opens, against a party site created microseconds earlier (always empty). If the source has the same purpose + email twice (case or whitespace variants, which `refresh_site_delivery_emails` de-duplicates at `sql/02:7479`), both are created on the new party site. Fix: `select upper(trim(purpose)), lower(trim(email)), max(primary_flag)… group by` in the cursor.
- (b) The source party site is not checked against the customer's party. A mis-mapped or tampered `.dat` `src_ebs_id_4` would copy another party's invoice/statement emails, which is an external-delivery data leak. Fix (defense in depth): pass `l_party_id` and add `and exists (select 1 from hz_party_sites p where p.party_site_id=p_src_party_site_id and p.party_id=l_party_id)`.
- (c) Informational: when a `NEW_ADDRESS` row dedups onto an **existing** party site of the party (`:775-800`), nothing is copied, so that site keeps whatever delivery emails it already has. Worth one line in the operator run card.

### L-02 — `REUSE_EXISTING` delivery-email propagation is not undone on reversal and can disagree with what EBS receives (Low)

- **Where:** Propagation `sql/02:9882-9884`. Reversal block `:9789-9808` restores address and `address_mode` but **not** `src_invoice_email` / `src_statement_email` / `src_excel_stmt_email`.
- **Mechanism:** After `REUSE_EXISTING` → `OPEN`/`KEEP_BOTH`, the candidate site still shows the survivor's delivery emails on Page 10 and in Excel Tab 2 AA..AC / Tab 3 BA..BB until the next `refresh_site_delivery_emails`. Separately, when the survivor is itself `NEW_ADDRESS` (no reuse party site, `:9858-9861` → null), staging shows the survivor's emails, but the next refresh (keyed on `coalesce(null, src_party_site_id)`, `:7434`) and the EBS copy (`src_ebs_id_4 = src_party_site_id`) both use the **candidate's own** source party site.
- **Fix:** Drop the column copy at `:9882-9884`. After the update, re-derive emails for that one site with the same query as `refresh_site_delivery_emails` (add a `p_stg_site_id` parameter), and call the same refresh in the reversal block.

### L-03 — Page 50 grid Save is an AJAX request, so the post-ack rollup never runs (Low; verify in browser)

- **Where:** `p00050-validation-phase.apx:140-147` (toolbar `saveButton`), `:928-934` (`p_revalidate => false`), `:897-901` (rollup branch in a page process with no editable region).
- **Mechanism:** An Interactive Grid toolbar Save posts only the grid's region processing. `run-validation-actions` (`:837-917`) runs only on a full page submit, so `refresh_val_rollup` is skipped after grid acks. Staging `val_status` and the Excel/Page 10 `Val Rules` columns keep showing `WARNING` for acknowledged rows, and the "Your warning approvals have been saved" branch never fires. **Cutover readiness is not affected:** `sql/26:957-962` reads `xxcr_val_errors.ack_yn` directly.
- **Fix:** Add a dynamic action on the grid's **Save [Interactive Grid]** event that runs `apex.submit({request:'ACK_SAVED'})` (the existing else-branch then runs once). Or call `refresh_val_rollup` in Page 50 before-header when `max(ack_at)` is newer than the last rollup.

### L-04 — VAL-313 upward-pruned parents are tagged `MANUAL`, so one Excel re-include does not restore the chain (Low, fail-closed)

- **Where:** `sql/02:12898-12902` (sites), `:12933-12937` (customers); Page 50 confirm text `p00050:790` ("You can re-include any row later in Excel").
- **Mechanism:** Cascade reversal restores only children with `auto_excluded_by` set. Pruned sites and customers carry `excluded_reason='MANUAL'` with `auto_excluded_by` null. Re-including a pruned customer on Tab 1 therefore gives an included customer with zero included sites, which raises a VAL-201 error. The user must re-include customer, site and site use separately.
- **Fix:** Tag pruned parents distinctly (for example `excluded_reason='VAL313_PRUNE'`), restore them when a child is re-included, or reword the confirm message to say re-inclusion is per level.

### L-05 — `acknowledge_all_warnings` skips the project lock and background-job gate (Low)

- **Where:** `sql/02:12697-12752`, compared with `acknowledge_warning` `:12610` (`lock_project_row`).
- **Mechanism:** During a background XLS/DUP import or dup scan, the job's `validate_project` deletes and re-inserts `xxcr_val_errors`. "Approve All Warnings" can wait on row locks, then update rows that no longer exist, and still increment `p_acked_cnt`. The user sees "Approved N warning(s)" while nothing was approved. Fail-closed, but misleading.
- **Fix:** Call `lock_project_row(p_project_id)` at the start, which also enforces the -20557 / dup-scan asserts.

### L-06 — Page 40 "Run AI Review" is not gated by a running background Excel/Duplicate upload (Low)

- **Where:** `p00040-find-duplicates.apx:1198-1214` asserts only the dup scan. Parent `15_xxcr_ai_dup_review.sql:1145` checks only the extract.
- **Mechanism:** While a background `DUP_IMPORT`/`XLS_IMPORT` job is queued or running, an admin can start AI workers. They insert `AI_ONLY` rows into `xxcr_duplicates` and re-stamp `SQL+AI` against pre-import data, concurrently with the job's `find_duplicates`. (The AI "apply" path calls `resolve_duplicate`, which is correctly blocked by `lock_project_row`.)
- **Fix:** Add `xxcr_rollout_pkg.assert_no_running_xls_import_job(<project>)` to the process (one line).

### L-07 — Pass 4A safety guard is capped at 20 responsibilities and ignores fax / job title (Low)

- **Where:** `sql/02:9063` (`connect by level <= 20`), `:9056-9071`.
- **Mechanism:** For a clone with more than 20 responsibilities, entries past position 20 are not checked against the survivor. A clone whose only unique data is a fax number is recommended `EXCLUDE_DUPLICATE` and auto-excluded (`:9991-10005`), so that fax is lost.
- **Fix:** Raise the bound to `regexp_count(…)+1` with a generated row source, or `max(resp_cnt)`. Add `(ct1.fax_digits is null or ct1.fax_digits = ct2.fax_digits)` to the guard.

### L-08 — UI and cosmetic nits (Low)

- **Page 0 overlay vs client-side validation** (`p00000:494-503`): the modal is shown on `apexbeforepagesubmit`, before APEX client validation. If HTML5 or client validation stops the submit, the overlay stays up (Hide appears after 8 s, `:252-254`) and further submits are blocked until it is hidden. Fix: also hook `apexpagesubmit`, or hide on a `setTimeout` when no navigation follows.
- **Auto-reload URL** (`p00000:441-443`): `location.replace(pathname+search)` after a page re-rendered with inline errors (POST to `wwv_flow.accept`) may GET an accept URL. Verify in Test 5.
- **Page 10 `sites-ig`** shows `TX-CUS-INV` and `TX-CUS-STM` only (`p00010:4104-4131`). `TX-EXL-STMT` (`SRC_EXCEL_STMT_EMAIL`, Excel Tab 2 AC, part of D-09) is missing.
- **Page 5** `P5_CLEAN_NON_TMS_YN` resets only on success (`p00005:605`) or project switch (`:457-468`), so after a failed apply it re-renders as **Yes**. It is visible, but a destructive switch with no confirm dialog.
- **Page 90 row 21** (`p00090:211-215`) shows global and other-project `XXCR_BG_PROGRESS` counts to any viewer (minor cross-project activity disclosure).

---

## 5. Top 5 Pre-Cutover Rehearsal & Browser Verification Tests

1. **Full-volume background uploads and the queue window (TTRXI then DTRXI4, more than 1,000 customers, 2 browsers / 2 users).**
   (a) User A uploads Workbook 2. While the job is queued, user B immediately runs Page 5 *Apply Defaults*, a second Workbook 2 upload, and a Workbook 1 upload. Expect all of B's actions to get -20557 (proves or disproves M-01).
   (b) In non-prod, have a DBA kill the job session mid-run. Expect the banner to stop, the run header to show "STOPPED EARLY" (status `PARSED`), and the next upload to clean up the stale job.
   (c) Time `find_duplicates` + `validate_project` inside the job and confirm `elapsedSec` / step notes advance every 4 s.
   (d) Start "Run AI Review" while the import is queued (L-06).
2. **Live `NEW_ADDRESS` + full-hierarchy IMPORT on TTRXI.** Build a batch with `NEW_ADDRESS` sites whose source party sites carry all three `TX-*` purposes, including one marked primary and one case-variant duplicate, plus CONTACT, ACCT_RELATE and PAYMENT_INSTR rows.
   Check: `HZ_CONTACT_POINTS` rows have `CREATED_BY_MODULE='XXCR_ROLLOUT'`, exactly one primary EMAIL per new party site, and no duplicate (purpose, email) pairs (L-01a).
   Then end-date one `TX-*` lookup code in non-prod, run **VALIDATE** (expect PASS today, which is the M-02 gap), then **IMPORT** (expect row ERROR and child cascade failures). Finally run `Retry=Y` and reconcile.
3. **Page 50 authenticated click-through (APEX 26.2).** As Finance Approver: filter `WARN_OPEN`, acknowledge several warnings in the grid, Save. Confirm there is no lost-update or "row not found" error, rows drop out of the view, and `readiness_summary_text` reflects the acks. Then reload Page 10 and Excel and check whether `val_status` still says WARNING (L-03).
   Repeat with Quick Filter text typed but not blurred before Save. Try acking a row you edited yourself (expect the -20536 SoD message) and as Admin with Override = Yes.
   Run **Exclude VAL-313**, then re-include one pruned customer in Excel (expect VAL-201, L-04).
4. **Product Line filter matrix (Page 1 create, extract, catch-up).** Enter `4`, `4%`, `4*`, `4010`, `4%, 5%`, `.*`, `4.*`, `^4[0-9]{3}$`, `1%, ,4%`. For each, compare `xxcr_projects.filter_awp_seg7_re`, the extract's AWP/other line counts, and a direct `@TMS` count of `GL_CODE_COMBINATIONS.SEGMENT7` matches. Expect `.*`, `4.*` and `1%, ,4%` to fail until H-01 is fixed.
5. **Page 0 `fetch()` downloads and poll/reload edge cases.** Download Workbook 1 and Workbook 2 from Pages 10, 40 and 90:
   (a) normally;
   (b) while a background job runs (expect the -20557 alert text, not a corrupt file);
   (c) after session timeout (expect a login-HTML error, not a file);
   (d) with a large project (more than 6 MB) to confirm the Blob path and filename.
   Also: trigger a client-side validation failure (L-08 overlay); use browser Back (`pageshow`); and let a background job finish while the page shows inline validation errors (auto-reload URL); plus Page 60 `PREPARE_DOWNLOAD_DAT` (4 s auto-hide).

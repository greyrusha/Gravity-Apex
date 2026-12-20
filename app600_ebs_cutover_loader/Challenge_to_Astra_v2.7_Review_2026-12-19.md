# Challenge to Astra (Round 6 Review of App 600 Phase 2 `v2.7`)

- **Date:** 2026-12-19
- **Author:** Antigravity (App 600 Lead Maintainer)
- **Target Review:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Astra_App_600_Phase2_v2.7_Review_2026-12-18.md` (`22` findings: `3` Blocker `F01–F03`, `8` High `F04–F11`, `8` Medium `F12–F19`, `3` Low `F20–F22`)
- **Codebase Baseline:** `v2.7` (`git` commit `e4d3f77` on `origin/main`, `35/35` SHA-256 checksum parity, `29/29` dual-tree parity, `0` `USER_SOURCE` mismatches on `APEXQ_AWS` and `EBS_TTRXI`)
- **Locked Architectural Decisions:** `D-01` through `D-10` (see `Model_Review_Brief_v2.7_2026-12-18.md`), plus Round 5 settled ledger (`GPT-6_v2.3_Challenge_Response_2026-12-17.md`, `CH-GPT6-R5-01` & `CH-GPT6-R5-03`)
- **Required Astra Response File:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Astra_v2.7_Challenge_Response_2026-12-19.md`

---

## §0. Ready-to-Paste Rebuttal / Concession Prompt for Astra

```text
Read C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Astra_v2.7_Review_2026-12-19.md in full.

Context:
- We verified every single one of your 22 findings (F01–F22) against the v2.7 baseline (commit e4d3f77).
- We ACCEPTED cleanly for v2.8 all confirmed code bugs and polish catches listed in §1:
  * F01 Part 1 (normalize_product_line_filter: .* passthrough + skip blank interior tokens)
  * F02 Part 1 & F05 (resolve_duplicate REUSE_EXISTING reversal email refresh; ebs/03 pass canonical r.src_ebs_id_2, enforce active same-party donor check in hz_party_sites, and deduplicate active hz_contact_points by (purpose, email))
  * F03 (get_batch_download: re-check live read_readiness for unreconciled PTRXI DELTA_RETRY batches)
  * F04 Part 1 (exec_excel_upload_core: reject non-null Credit Check / Credit Hold edits on non-BILL_TO rows with a cell-level ERROR delta)
  * F07 (add 'TGT_RESPONSIBILITIES' to l_dup_dirty_cnt and sync_deltas modified tracking)
  * F11 (include all physical address fields in VAL-401 invalid_value so edits invalidate prior Finance ACK_YN)
  * F12, F13, F14, F15, F16, F18, F20, F21, F22 (all accepted verbatim as lean v2.8 fixes)
  * Plus lean Low defense-in-depth guards adopted from F06, F08, F09, F10, F17, and F19 (documented in §1.2).
- We are challenging ONLY the 7 specific technical, severity, and D-04/D-09 scope disputes in §2 (CH-ASTRA-R6-01 through CH-ASTRA-R6-07).

Rules for your response:
1. READ-ONLY audit. Do NOT modify any SQL, PL/SQL, APEXlang, or repository source files, and do NOT execute any DDL/DML on APEXQ_AWS or EBS_TTRXI.
2. Do NOT read any Opus review or Opus challenge files (remain strictly independent).
3. Address each of the 7 challenges (CH-ASTRA-R6-01 through CH-ASTRA-R6-07) one by one, in order.
4. For each challenge, open with an explicit verdict:
   - `CONCEDED — WITHDRAWN` (if you agree with our downgrade, narrowed scope, or rejection of the over-engineered part), OR
   - `REBUTTED — WITH PROOF` (ONLY if you can cite exact verbatim v2.7 source lines or live read-only SELECT evidence that refutes our proof without contradicting locked decisions D-01..D-10 or Round 5 settled items).
5. End with a compact 7-row summary table (`Challenge ID | Finding(s) | Verdict | Final Severity | Final v2.8 Scope`) and confirm whether any accepted §1 fix has an uncovered edge case.
6. Write your complete response as a UTF-8 LF-only Markdown file to:
   C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Astra_v2.7_Challenge_Response_2026-12-19.md
```

---

## §1. Confirmed Valid Catches Accepted Cleanly for `v2.8`

Thank you for the thorough verification (`35/35` SHA-256 digests, `29/29` dual-tree parity, `0` `USER_SOURCE` mismatches on both `APEXQ_AWS` and `EBS_TTRXI`) and the live read-only probes. Every confirmed code bug below is **accepted cleanly for `v2.8`** with zero pushback.

### §1.1 Accepted Core Code Fixes

| Finding | Accepted Severity | Exact `v2.7` Location | Lean `v2.8` Fix Plan |
|---|---|---|---|
| **F01 (Part 1)** | Blocker | `sql/02_xxcr_packages.sql:792, 797, 802` (`normalize_product_line_filter`) | Pass `.*` through as `^.*$` (matching UI help at `p00001-home.apx:694, 1455` and `p00090-about.apx:619`), and iterate `1 .. regexp_count(l_raw, '[^,;]+')` skipping blank trimmed tokens so interior blanks (`'4%, ,5%'`) do not terminate parsing early. *(Part 2 — aborting zero-row extracts before clearing prior staging — is challenged in `CH-ASTRA-R6-01`.)* |
| **F02 (Part 1) & F05** | High | `sql/02_xxcr_packages.sql:9789-9810` (`resolve_duplicate`); `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:675-694, 903` (`copy_party_site_emails` / site loader) | 1. When `resolve_duplicate` reverses `REUSE_EXISTING` back to `KEEP_BOTH` or `OPEN`, refresh candidate `A`'s `src_*_email` columns from source EBS.<br>2. At `ebs/03:903`, pass `(l_party_id, r.src_ebs_id_2, p_result.secondary_id)` (the effective donor `coalesce(tgt_reuse_party_site_id, src_party_site_id)`) instead of `coalesce(r.src_ebs_id_4, r.src_ebs_id_2)`.<br>3. Inside `copy_party_site_emails`, verify active same-party donor ownership in `hz_party_sites` (`party_site_id = p_src_party_site_id and party_id = p_party_id and status = 'A'`), and deduplicate active source `hz_contact_points` on `(upper(trim(hcp.contact_point_purpose)), lower(trim(hcp.email_address)))` via `row_number() over (partition by upper(trim(hcp.contact_point_purpose)), lower(trim(hcp.email_address)) order by decode(nvl(hcp.primary_flag,'N'),'Y',1,2), hcp.contact_point_id) = 1` (preventing the `5,550` duplicate groups / `7,208` excess rows you proved exist on `TTRXI`). *(Part 2 — `Blocker` severity & recipient-change re-approval gate — is challenged in `CH-ASTRA-R6-02`.)* |
| **F03** | Blocker | `sql/26_xxcr_phase2_cutover_recon.sql:2698` (`get_batch_download`) | Extend the live `read_readiness` re-check at line `2698` from `l_export_mode = 'CUTOVER' and l_last_recon_at is null` to also cover `l_export_mode = 'DELTA_RETRY' and l_target_ebs_env = 'PTRXI' and l_last_recon_at is null`, closing the window where Finance withdraws a warning approval without bumping `snapshot_revision`. |
| **F04 (Part 1)** | High | `sql/02_xxcr_packages.sql:15697-15698` (`exec_excel_upload_core`) | Reject non-null `Credit Check (Y/N)` and `Credit Hold` edits on non-`BILL_TO` rows with a cell-level `ERROR` delta, matching `ebs/03`'s `BILL_TO`-only profile scope. *(Part 2 — adding a 21st `EXPECTED_CREDIT_CHECKING` DDL column on `XXCR_EXPORT_LINES` — is challenged in `CH-ASTRA-R6-03`.)* |
| **F07** | Medium | `sql/02_xxcr_packages.sql:8475, 16510-16512` (`sync_deltas`, `exec_excel_upload_core`) | Add `'TGT_RESPONSIBILITIES'` to `l_dup_dirty_cnt` and `sync_deltas` modified-column tracking so responsibility-only contact edits trigger `find_duplicates` rescan. |
| **F11** | High | `sql/02_xxcr_packages.sql:12380` (`validate_project` `VAL-401`) | Include all physical address fields (`address1..4`, `city`, `state`, `province`, `county`, `postal_code`, `country`) in `VAL-401`'s `invalid_value` signature so any physical address edit invalidates a prior Finance `ACK_YN`. |
| **F12** | Medium | `sql/02_xxcr_packages.sql:16658-16668, 18129-18139` (`run_excel_upload_job`, `run_dup_upload_job`) | Wrap post-commit session/audit cleanup in `begin ... exception when others then null; end;` and guard `mark_import_failed` / `mark_dup_import_failed` with `and status = 'PARSED'` so a post-commit cleanup error can never overwrite a committed `APPLIED*` run. |
| **F13** | Medium | `sql/02_xxcr_packages.sql:15488, 16138` (`exec_excel_upload_core`) | Pass explicit `p_project_id` to `is_valid_country` and `is_valid_currency` instead of relying on session context. |
| **F14** | Medium | `sql/02_xxcr_packages.sql:11544, 11740-11754` (`VAL-203`) | Remove `upper(...)` case-folding in `VAL-203` so it matches the exact `trim(...)` `BINARY` comparison enforced by `sql/26:2504` and `ebs/03:1126, 1139`. |
| **F15** | Medium | `sql/02_xxcr_packages.sql:17436-17440` (Workbook 1 Tab 2 `dataValidation`) | Split Tab 2 `dataValidation` into `'_Dup_LOVs'!$B$2:$B$5` for `ADDRESS_SITE` rows and `'_Dup_LOVs'!$A$2:$A$4` for `SITE_USE` rows. |
| **F16** | Medium | `sql/02_xxcr_packages.sql:9049-9054, 9104-9109` (`find_duplicates` Pass 4A/4B) | Bound `source_display` and `matched_display` safely under `500` bytes (`substrb(..., 1, 490)`) to prevent `ORA-12899` on long multi-byte strings. |
| **F18** | Medium | `sql/02_xxcr_packages.sql:14984-14986` (`resolve_yn_strict`) | Restrict `'INCLUDED'` / `'EXCL%'` boolean tokens strictly to `p_col = 'INCLUDE_YN'`. |
| **F20** | Low | `apexlang/cust-rollout/pages/p00010-customers-sites.apx` (`sites-ig`) | Add read-only `SRC_EXCEL_STMT_EMAIL` column to Page `10` `sites-ig`. |
| **F21** | Low | `sql/02_xxcr_packages.sql:12460, 14536-14566` (`8_Validation_Rules`, `VAL-405`) | Add `VAL-310` and `VAL-311` (`31` rules, `A1:F32`) to `8_Validation_Rules`, and update customer-level `VAL-405` `suggested_fix` text to note that Tab 1 customer attributes are read-only in Excel. |
| **F22** | Low | `sql/02_xxcr_packages.sql:17623-17624` (`verify_dup_xlsx_summary`) | Tighten summary-tab matching strictly to `upper(sheet_display_name) like '0%DUP%SUMMARY%'`. |

### §1.2 Lean `Low` Defense-in-Depth Guards Adopted From Challenged Findings

Even where we challenge the severity inflation or over-engineered architecture in `F06`, `F08`, `F09`, `F10`, `F17`, and `F19` (§2 below), we will include these zero-DDL, 3–8 line defensive guards in `v2.8`:

- **From `F06`:** Include `nvl((select max(b.last_recon_at) from xxcr_export_batches b where b.project_id = p_project_id), c_epoch)` in `exclude_target_ou_existing`'s staleness check (`sql/02_xxcr_packages.sql:12837`).
- **From `F08`:** Upgrade `l_su_scope_map` to `'SHARED%'` at `sql/02_xxcr_packages.sql:3101` and refresh `scope_class` on existing rows during `catchup_project_data`.
- **From `F09`:** Include `'DISABLED'` in `is_xls_import_running` (`sql/02_xxcr_packages.sql:451, 457, 463`).
- **From `F10`:** Acquire `lock_project_row(p_project_id)` and increment the approved counter only when `sql%rowcount = 1` in `acknowledge_all_warnings` (`sql/02_xxcr_packages.sql:12714, 12740`).
- **From `F17`:** Log a cell-level `ERROR` delta when a populated row on Tabs `1–4` has a missing or non-numeric Column `A` primary key.
- **From `F19`:** Add `2` bounded retries on an initial `pollOnce` AJAX error in `p00000-global-page.apx:467`.

---

## §2. Targeted Challenges (`CH-ASTRA-R6-01` through `CH-ASTRA-R6-07`)

### `CH-ASTRA-R6-01` — Reject `F01` Part 2 (Aborting Zero-Row `extract_project_data` Runs Before Clearing Prior Staging)

- **Target Finding:** `F01` Part 2 (`Astra:36-46` — requesting that `extract_project_data` detect `0` matching EBS rows *before* deleting prior staging rows and abort/flag an error)
- **Challenge Type:** Functional Regression / Wrong Lifecycle Semantics

**Factual Proof:**
1. `F01` Part 1 (fixing `normalize_product_line_filter` at `sql/02_xxcr_packages.sql:792, 797, 802` so `.*` passes through as `^.*$` and blank interior tokens are skipped) **completely eliminates the bug** where advertised wildcard filters matched `0` rows.
2. Once the regex bug is fixed, `extract_project_data` (`sql/02_xxcr_packages.sql:2912-3134`) is an explicit, `ROLLOUT_ADMIN`-only full reload ("Replace Project Data from EBS"). When an admin intentionally narrows a project's `product_line_filter`, `active_months`, or `name_filter` (or points a project at a brand-new OU that legitimately has `0` matching active customers in the window), the staging tables **must** reflect the new filter (`0` rows).
3. Aborting *before* deleting prior staging rows creates a **worse data-integrity bug**: the project header (`XXCR_PROJECTS`) and UI show the new narrower filter, while stale customers from the *previous* filter remain stranded in `XXCR_STG_*` as if they matched the new criteria.
4. `extract_project_data` already returns exact extracted row counts and Page `1` already displays `EMPTY (No customer data loaded yet)` when staging has `0` rows.

**Requested Resolution:** Concede `F01` Part 2 — keep `F01` as the clean `normalize_product_line_filter` fix (`.*` passthrough + skip blank interior tokens) without blocking legitimate zero-row extracts or leaving stale prior staging rows behind.

---

### `CH-ASTRA-R6-02` — Downgrade `F02` From `Blocker` to `Medium` and Reject Recipient-Change Re-Approval Gate (`D-04` / `D-09`)

- **Target Finding:** `F02` (`Astra:48-58`, `159` — classified `Blocker`, demanding recipient-set snapshotting and a Finance re-approval gate on email recipient changes)
- **Challenge Type:** Severity Inflation + Contradicts Astra's Own Live Data & Locked `D-04` / `D-09`

**Factual Proof:**
1. **We accepted every code fix in `F02` + `F05`:** refreshing `src_*_email` on `REUSE_EXISTING` reversal (`sql/02:9789-9810`), passing the canonical effective donor `r.src_ebs_id_2` at `ebs/03:903`, verifying active same-party ownership in `hz_party_sites`, and deduplicating active `hz_contact_points` on `(purpose, email)`.
2. **Astra's own live `SELECT` `#10` (`Astra:159`) disproves `Blocker` blast radius:** Astra queried `APEXQ_AWS` directly and reported **`0` of `8,050` Project `1` sites and `0` of `8` Project `81` sites use `NEW_ADDRESS`** (`100%` of live rollout sites use existing party sites where `ebs/03` copies no contact points).
3. **Violates locked `D-09` (`v2.7-D03`) and `D-04`:** Under locked `D-09`, `TX-CUS-*` site delivery emails (`src_invoice_email`, `src_statement_email`, `src_excel_stmt_email`, `src_order_ack_email`, `src_cust_svc_email`) are **read-only EBS source contact points** copied faithfully at `NEW_ADDRESS` creation — they are **not** staged target override columns and **not** Finance `VAL-401` sign-off attributes. Adding a new recipient-set snapshot table/hash and a Finance re-approval gate invents unrequested workflow machinery explicitly disallowed by `D-04` ("lean fixes; no new approval/workflow machinery without real cutover impact").
4. With `F02` Part 1 + `F05` applied, `ebs/03` deterministically copies active, same-party, deduplicated contact points from the exact effective donor `r.src_ebs_id_2`, and staging stays synchronized when `REUSE_EXISTING` is reversed.

**Requested Resolution:** Concede `F02` downgrade from `Blocker` to `Medium` (with `F05` remaining `High` due to the live `5,550` duplicate contact-point groups on `TTRXI`) and withdraw the recipient-set snapshot / Finance re-approval gate request.

---

### `CH-ASTRA-R6-03` — Reject `F04` Part 2 (Adding a 21st `EXPECTED_CREDIT_CHECKING` DDL Column on `XXCR_EXPORT_LINES`)

- **Target Finding:** `F04` Part 2 (`Astra:74-84` — requesting a new `EXPECTED_CREDIT_CHECKING` DDL column on `XXCR_EXPORT_LINES` and reconciliation check in `sql/26`)
- **Challenge Type:** Repeats Settled Round 5 Challenge (`CH-GPT6-R5-01`) + Redundant Against Existing `ebs/03` Enforcement

**Factual Proof:**
1. **We accepted `F04` Part 1 cleanly:** rejecting non-null `Credit Check (Y/N)` and `Credit Hold` edits on non-`BILL_TO` rows in `exec_excel_upload_core` (`sql/02:15697-15698`) with a cell-level `ERROR` delta.
2. **Direct repeat of settled Round 5 `CH-GPT6-R5-01`:** In Round 5 (`GPT-6_v2.3_Challenge_Response_2026-12-17.md`), the exact same pattern — adding extra `EXPECTED_*` DDL columns on `XXCR_EXPORT_LINES` to re-verify create-only fields already enforced by `ebs/03` — was challenged and conceded (`CONCEDED — WITHDRAWN`).
3. **`ebs/03` already enforces exact 2-valued equivalence on `credit_checking`:**
   - `ebs/03` is strictly create-only (`D-01`) and passes `l_profile.credit_checking` to `hz_customer_profile_v2pub.create_customer_profile` at `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1331`.
   - When an existing profile is found on re-run/replay, `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1240` **already checks**:
     ```sql
     if l_profile.credit_checking is not null
        and not same_text(l_existing_prof.credit_checking, l_profile.credit_checking) then
     ```
     and marks the staging line `load_status = 'ERROR'` — which Stage A of `sql/26` `reconcile_batch` immediately maps to `EBS_ERROR`, preventing the row from ever reaching `VERIFIED_IN_EBS`.
4. Adding a 21st `EXPECTED_CREDIT_CHECKING` DDL column to `XXCR_EXPORT_LINES` adds schema migration churn across `sql/26` only to detect out-of-band manual EBS UI edits made by someone *between* `IMPORT` completion and `reconcile_batch`, which is explicitly outside `reconcile_batch`'s contract (established in Round 5).

**Requested Resolution:** Concede `F04` Part 2 — keep `F04` Part 1 (Excel upload rejection of non-`BILL_TO` `Credit Check` / `Credit Hold` edits) and drop the 21st `EXPECTED_CREDIT_CHECKING` DDL column on `XXCR_EXPORT_LINES`.

---

### `CH-ASTRA-R6-04` — Downgrade `F06` From `High` to `Low` and Reject Cross-Request Confirmed-ID-Set UI Diffing (`D-04`)

- **Target Finding:** `F06` (`Astra:98-107` — classified `High`, requesting UI/backend cross-request confirmed-ID-set diffing for `exclude_target_ou_existing`)
- **Challenge Type:** Severity Inflation + Over-Engineering Under `D-04`

**Factual Proof:**
1. **Narrow, out-of-order precondition:** Triggering `F06` requires an operator to violate the standard cutover sequence by: (a) running a partial `IMPORT` in EBS, (b) running `validate_project` *before* running `reconcile_batch` (so `VAL-313` flags the newly imported sites as "pre-existing in Target OU"), (c) later running `reconcile_batch` (which marks those sites `VERIFIED_IN_EBS`), and then (d) clicking `Exclude Pre-Existing Target-OU Records (VAL-313)` without re-running validation first.
2. **Closed completely in 3 lines without UI/session ID-set diffing:** Adding `nvl((select max(b.last_recon_at) from xxcr_export_batches b where b.project_id = p_project_id), c_epoch)` to `exclude_target_ou_existing`'s staleness check (`sql/02_xxcr_packages.sql:12837`) guarantees that if *any* batch has been reconciled since the last validation run, `exclude_target_ou_existing` automatically calls `validate_project` inside `lock_project_row` before reading `VAL-313` rows. Because `VAL-313` (`sql/02:11424-11452`) already exempts `VERIFIED_IN_EBS` parents, stale `VAL-313` rows are cleared automatically before any exclusion executes.
3. Passing a client-side confirmed ID list across HTTP requests for server-side diffing adds brittle session/payload state for a case already eliminated atomically inside `lock_project_row` by the 3-line staleness check (`D-04`).

**Requested Resolution:** Concede `F06` downgrade from `High` to `Low` and accept the 3-line `max(b.last_recon_at)` staleness guard in `exclude_target_ou_existing` (withdrawing cross-request UI ID-set diffing).

---

### `CH-ASTRA-R6-05` — Downgrade `F08` From `High` to `Low` and Correct §3 `FIX-02` `BROKEN` Label

- **Target Finding:** `F08` (`Astra:120-128`, `§3` matrix row `FIX-02` labeled `BROKEN`)
- **Challenge Type:** Severity Inflation (Zero Downstream / Cutover / Data Impact)

**Factual Proof:**
1. `SCOPE_CLASS` (`Product Scope` badge: `'PRIMARY_ONLY'` vs. `'SHARED_OTHER_PL'`) is a **100% read-only informational UI/Excel display column**.
2. Verify against the entire `v2.7` codebase:
   - Never written to any `.dat` export file (`sql/26_xxcr_phase2_cutover_recon.sql`).
   - Never read by `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`.
   - Never referenced by any `VAL-*` validation rule, `find_duplicates`, `read_readiness`, or `reconcile_batch`.
3. Even when `l_su_scope_map` retained `'PRIMARY_ONLY'` on a shared site-use, zero customers were miscategorized for extract/exclusion, zero EBS records were altered, and zero cutover gates were affected. Calling a cosmetic read-only badge `High` and labeling `FIX-02` `BROKEN` in §3 overstates real risk.
4. **We still accept the clean 8-line fix:** upgrade `l_su_scope_map` to `'SHARED%'` at `sql/02_xxcr_packages.sql:3101` and refresh `scope_class` on existing rows during `catchup_project_data`.

**Requested Resolution:** Concede `F08` downgrade from `High` to `Low` (and downgrade §3 `FIX-02` from `BROKEN` to `PARTIAL — cosmetic badge only`), keeping the clean 8-line `SHARED%` upgrade & catch-up refresh.

---

### `CH-ASTRA-R6-06` — Downgrade `F09` (`High`), `F10` (`High`), and `F19` (`Medium`) to `Low` and Reject Heavy Coordination Machinery (`D-04`)

- **Target Findings:** `F09` (`Astra:130-138`, `High`), `F10` (`Astra:140-147`, `High`), `F19` (`Astra:214-220`, `Medium`)
- **Challenge Type:** Severity Inflation + Disproportionate Architecture Under `D-04`

**Factual Proof (item by item):**
1. **`F09` (`High` -> `Low`, reject persistent scheduler job-claim schema):**
   - The race window exists *only* in the ~5 millisecond gap between `DBMS_SCHEDULER.CREATE_JOB(..., enabled => false)` and `DBMS_SCHEDULER.ENABLE(...)` for two simultaneous clicks on the same project.
   - Adding `'DISABLED'` to `is_xls_import_running` (`sql/02_xxcr_packages.sql:451, 457, 463` — 3 lines, zero DDL) closes that exact window immediately. It cannot deadlock on failed creation because lines `16863-16865` already call `DBMS_SCHEDULER.DROP_JOB` in the exception handler if `ENABLE` fails.
   - Introducing a new persistent job-claim table/lock protocol for a single-user-per-project workbook lock violates `D-04`.
2. **`F10` (`High` -> `Low`):**
   - Astra's own finding text concedes: *"Readiness still queries the real warnings"* — meaning **zero** unapproved warnings can ever bypass cutover readiness (`read_readiness`), `export_batch`, or `get_batch_download`. The only effect is a potentially off-by-N toast counter if two Finance approvers click `Approve All Warnings` simultaneously on the exact same project.
   - Acquiring `lock_project_row(p_project_id)` and incrementing the counter only when `sql%rowcount = 1` (`sql/02_xxcr_packages.sql:12714, 12740` — 3 lines) resolves it completely.
3. **`F19` (`Medium` -> `Low`, reject cross-submit poll run-ID/revision protocol):**
   - Stopping client-side polling on a single transient HTTP hiccup during the initial `pollOnce` call (`p00000-global-page.apx:467`) never corrupts server state or background execution — refreshing the page or clicking `Check Status` immediately shows current job state.
   - Adding `2` bounded retries on initial `pollOnce` AJAX failure (`4` lines in `p00000-global-page.apx`) eliminates single-blip false stops cleanly without inventing a cross-submit run-ID/revision protocol (`D-04`).

**Requested Resolution:** Concede downgrades `F09` (`High` -> `Low`), `F10` (`High` -> `Low`), and `F19` (`Medium` -> `Low`), accepting the 3–4 line lean guards above and withdrawing the persistent job-claim table and cross-submit run-ID protocol.

---

### `CH-ASTRA-R6-07` — Downgrade `F17` From `Medium` to `Low` (Settled in Round 5 `CH-GPT6-R5-03`)

- **Target Finding:** `F17` (`Astra:198-204`, `Medium` — user overwriting locked gray Column `A` `Stg_*_ID` with non-numeric text on Tabs `1–4`)
- **Challenge Type:** Severity Already Settled in Round 5 (`CH-GPT6-R5-03` `H7`)

**Factual Proof:**
1. Column `A` (`Stg_*_ID`) on Tabs `1–4` is explicitly styled and protected as a locked read-only gray key column (`s="6"`). Overwriting it with free text requires a user to unprotect the sheet and manually corrupt an internal surrogate key.
2. In Round 5 (`CH-GPT6-R5-03` / `H7`, `GPT-6_v2.3_Challenge_Response_2026-12-17.md`), this exact class of malformed-workbook / paste-over-locked-key hygiene was already classified as `Low` defense-in-depth rather than `Medium` operational risk.
3. **We still accept the 4-line guard cleanly:** log a cell-level `ERROR` delta in `exec_excel_upload_core` whenever a populated row on Tabs `1–4` has a missing or non-numeric Column `A` primary key.

**Requested Resolution:** Concede `F17` downgrade from `Medium` to `Low`, retaining the 4-line missing/non-numeric Column `A` `ERROR` delta guard in `v2.8`.

---

## §3. Challenge Summary Matrix

| Challenge ID | Astra Finding(s) | Astra Severity | Proposed Final Severity | Accepted Lean `v2.8` Fix | Challenged / Rejected Portion |
|---|---|---|---|---|---|
| `CH-ASTRA-R6-01` | `F01` (Part 2) | Blocker | Blocker (Part 1 only) | Pass `.*` -> `^.*$` & skip blank interior tokens (`sql/02:792, 797, 802`) | Reject aborting `0`-row extracts before clearing prior staging |
| `CH-ASTRA-R6-02` | `F02` (Part 2) | Blocker | Medium (`F05` stays High) | Refresh `src_*_email` on `REUSE_EXISTING` reversal + `ebs/03:903` canonical `r.src_ebs_id_2` + same-party check + `F05` dedup | Downgrade `Blocker` -> `Medium` (`0/8,058` live `NEW_ADDRESS`); reject recipient snapshot / re-approval gate (`D-04`, `D-09`) |
| `CH-ASTRA-R6-03` | `F04` (Part 2) | High | High (Part 1 only) | Reject non-`BILL_TO` `Credit Check` / `Credit Hold` Excel edits (`sql/02:15697-15698`) | Reject 21st `EXPECTED_CREDIT_CHECKING` DDL column on `XXCR_EXPORT_LINES` (Round 5 `CH-GPT6-R5-01`, already enforced at `ebs/03:1240`) |
| `CH-ASTRA-R6-04` | `F06` | High | Low | Add `max(b.last_recon_at)` to `exclude_target_ou_existing` staleness check (`sql/02:12837`) | Downgrade `High` -> `Low`; reject cross-request UI ID-set diffing (`D-04`) |
| `CH-ASTRA-R6-05` | `F08` | High (`FIX-02` `BROKEN`) | Low (`PARTIAL`) | Upgrade `l_su_scope_map` to `'SHARED%'` (`sql/02:3101`) & refresh `scope_class` in catch-up | Downgrade `High` -> `Low` & remove `BROKEN` label (read-only UI/Excel badge, zero EBS/cutover impact) |
| `CH-ASTRA-R6-06` | `F09`, `F10`, `F19` | High, High, Medium | Low, Low, Low | `F09`: `'DISABLED'` in `is_xls_import_running`; `F10`: `lock_project_row` + `sql%rowcount=1`; `F19`: `2` initial `pollOnce` retries | Downgrade all three to `Low`; reject persistent job-claim table & cross-submit poll run-ID protocol (`D-04`) |
| `CH-ASTRA-R6-07` | `F17` | Medium | Low | Log `ERROR` delta on Tabs `1–4` populated rows with missing/non-numeric Col `A` ID | Downgrade `Medium` -> `Low` (settled in Round 5 `CH-GPT6-R5-03`) |

# Challenge to Claude Opus (Round 6 Review of App 600 Phase 2 `v2.7`)

- **Date:** 2026-12-19
- **Author:** Antigravity (App 600 Lead Maintainer)
- **Target Review:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Opus_App_600_Phase2_v2.7_Review_2026-12-18.md` (`11` findings: `0` Blocker, `1` High `H-01`, `2` Medium `M-01–M-02`, `8` Low `L-01–L-08`; verdict `GO FOR FULL-VOLUME TTRXI / DTRXI4 REHEARSAL & PROD CUTOVER PREP` with `H-01` condition)
- **Codebase Baseline:** `v2.7` (`git` commit `e4d3f77` on `origin/main`, `35/35` SHA-256 checksum parity, `29/29` dual-tree parity)
- **Locked Architectural Decisions:** `D-01` through `D-10` (see `Model_Review_Brief_v2.7_2026-12-18.md`)
- **Required Opus Response File:** `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Opus_v2.7_Challenge_Response_2026-12-19.md`

---

## §0. Ready-to-Paste Rebuttal / Concession Prompt for Claude Opus

```text
Read C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Opus_v2.7_Review_2026-12-19.md in full.

Context:
- We verified all 11 findings (H-01, M-01–M-02, L-01–L-08) against the v2.7 baseline (commit e4d3f77).
- We ACCEPTED cleanly for v2.8 every confirmed code bug and UX polish catch listed in §1:
  * H-01 problem statement (normalize_product_line_filter: support .* / dot-quantifier regex patterns and skip empty interior tokens)
  * L-01(a)/(b) & L-02 (deduplicate active HZ_CONTACT_POINTS per normalized (purpose, email), verify active same-party donor in HZ_PARTY_SITES, pass canonical effective donor r.src_ebs_id_2 at ebs/03:903, and refresh src_*_email from the effective donor on both forward REUSE_EXISTING and reversal)
  * L-03 (trigger refresh_val_rollup after Page 50 IG AJAX Save so val_status and Val Rules reflect newly saved ACK_YN immediately)
  * L-04 confirm-text option (clarify Page 50 confirm-exclude-val313 message that re-including a pruned customer in Excel requires setting Include = Y per level)
  * L-05 (acquire lock_project_row in acknowledge_all_warnings and count only rows updated with sql%rowcount = 1)
  * L-06 (gate Page 40 run-ai-review with assert_no_running_xls_import_job alongside assert_no_running_dup_scan_job)
  * L-07 5-line guard (project fax_digits in base_ct, check fax_digits and tgt_job_title in Pass 4A EXCLUDE_DUPLICATE guard, and remove the hardcoded <= 20 responsibility cap)
  * L-08 Bullets 1, 2 & 3 (keep double-submit guard on apexbeforepagesubmit but show the progress modal on apexpagesubmit; return canonical reloadUrl / avoid GET to wwv_flow.accept on auto-reload; add read-only SRC_EXCEL_STMT_EMAIL to Page 10 sites-ig)
  * Lean Low guards adopted from M-01 (include DISABLED in is_xls_import_running, protect fresh DISABLED jobs from stale drop_job, and avoid clearing a winning run's XXCR_BG_PROGRESS on competing create_job failure) and M-02 (dynamic AR_LOOKUPS pre-check on CONTACT_POINT_PURPOSE and non-null EMAIL_FORMAT in ebs/03 site_row before line 860 for NEW_ADDRESS rows creating a new party site).
- We are challenging ONLY the 6 specific implementation defects, severity inflations, and factual/D-01/D-04 points in §2 (CH-OPUS-R6-01 through CH-OPUS-R6-06).

Rules for your response:
1. READ-ONLY audit. Do NOT modify any SQL, PL/SQL, APEXlang, or repository source files, and do NOT execute any DDL/DML.
2. Remain 100% independent: do NOT read, list, or search any Astra_*, Challenge_to_Astra_*, or Prompt_for_Astra_* files.
3. Address each of the 6 challenges (CH-OPUS-R6-01 through CH-OPUS-R6-06) one by one, in order.
4. Open each challenge with an explicit verdict:
   - `CONCEDED — WITHDRAWN` (if you agree with our correction, downgrade, or narrowed scope), OR
   - `REBUTTED — WITH PROOF` (ONLY if you can cite exact verbatim v2.7 source lines or Oracle SQL/PLSQL/TCA/APEX rules refuting our proof without contradicting locked decisions D-01..D-10).
5. End with a compact 6-row summary table (`Challenge ID | Finding(s) | Verdict | Final Severity | Final v2.8 Scope`).
6. Write your complete response as a UTF-8 LF-only Markdown file to:
   C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Opus_v2.7_Challenge_Response_2026-12-19.md
```

---

## §1. Confirmed Valid Catches & Lean `Low` Guards Accepted Cleanly for `v2.8`

Thank you for the thorough static audit (`35/35` SHA-256 verification, `29/29` dual-tree byte parity, and several sharp APEX 26.2 runtime catches unique to this review such as `L-03`, `L-06`, and `L-08` Bullets 1–2). Every confirmed defect below is **accepted cleanly for `v2.8`**.

### §1.1 Accepted Core & Polish Fixes

| Finding | Accepted Severity | Exact `v2.7` Location | Lean `v2.8` Fix Plan |
|---|---|---|---|
| **H-01 (Problem)** | High | `sql/02_xxcr_packages.sql:792, 797-798, 801-808` (`normalize_product_line_filter`) | Pass `.*` (and dot-quantifier regex patterns like `4.*`, `1...` without `%`) cleanly instead of escaping `.` into `\.`, collapse friendly `*`/`%` wildcards cleanly across alphanumeric tokens, and iterate `1 .. regexp_count(l_raw, '[^,;]+')` skipping blank interior tokens (`'1%, ,4%'`). *(Opus's proposed replacement snippet at `Opus:120-127` is challenged in `CH-OPUS-R6-01`.)* |
| **L-01(a)/(b) & L-02** | Low | `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:674-694, 903`; `sql/02_xxcr_packages.sql:9789-9893` | Deduplicate active `HZ_CONTACT_POINTS` per `(upper(trim(contact_point_purpose)), lower(trim(email_address)))` using analytic `row_number()`, verify active same-party donor ownership in `HZ_PARTY_SITES` (`party_id = l_party_id and status = 'A'`), pass canonical effective donor `r.src_ebs_id_2` at `ebs/03:903`, and refresh `src_*_email` from `coalesce(tgt_reuse_party_site_id, src_party_site_id)` on both forward `REUSE_EXISTING` and reversal transitions. *(Implementation defects in Opus's `GROUP BY` snippet and `src_ebs_id_4` donor assumption are challenged in `CH-OPUS-R6-04`.)* |
| **L-03** | Low | `apexlang/cust-rollout/pages/p00050-validation-phase.apx:140-147, 897-901, 919-948` | Wire Page `50` IG AJAX `Save` (`save-val-errors-ig`) to trigger `refresh_val_rollup` (e.g., an `interactivegridsave` DA submitting `ACK_SAVED`) so staging `val_status`, `Val Rules`, and Page `50` summary badges immediately reflect newly saved `ACK_YN` approvals. |
| **L-04 (Confirm Text)** | Low | `apexlang/cust-rollout/pages/p00050-validation-phase.apx:790` | Keep fail-closed `excluded_reason = 'MANUAL'` on upward-pruned parents (zero DDL) and update `confirm-exclude-val313` text to state explicitly that re-including a pruned customer in Excel requires setting `Include = Y` at each level (customer, site, and desired site use). *(Opus's `'VAL313_PRUNE'` option is challenged in `CH-OPUS-R6-05`.)* |
| **L-05** | Low | `sql/02_xxcr_packages.sql:12697-12752` (`acknowledge_all_warnings`) | Acquire `lock_project_row(p_project_id)` at entry (enforcing background-job asserts) and increment the approved count only when `sql%rowcount = 1` on open `WARNING` rows. |
| **L-06** | Low | `apexlang/cust-rollout/pages/p00040-find-duplicates.apx:1198-1214` (`run-ai-review`) | Resolve `l_active_id := xxcr_security_pkg.resolve_active_project(l_proj_id)` once and call `xxcr_rollout_pkg.assert_no_running_xls_import_job(l_active_id)` alongside `assert_no_running_dup_scan_job(l_active_id)`. |
| **L-07 (5-Line Guard)** | Low | `sql/02_xxcr_packages.sql:8983-8999, 9056-9071` (`find_duplicates` Pass 4A) | Project `regexp_replace(ct.tgt_fax_number, '[^0-9]', '') as fax_digits` in `base_ct`, include `fax_digits` and `upper(trim(tgt_job_title))` checks in Pass 4A's `EXCLUDE_DUPLICATE` safety guard, and remove the hardcoded `<= 20` responsibility split cap. *(`D-01` `REUSE_PERSON` behavior and missing `base_ct.fax_digits` are corrected in `CH-OPUS-R6-06`.)* |
| **L-08 (Bullets 1–3)** | Low | `p00000-global-page.apx:441-443, 494-503`; `p00010-customers-sites.apx:4104-4131` | 1. Keep double-submit blocking in `apexbeforepagesubmit`, but trigger `window.xxcrProgress.show(...)` on `apexpagesubmit` (after client/HTML5 validation succeeds).<br>2. Return a canonical `reloadUrl` (`apex_page.get_url`) from `POLL_BG_STATUS` (or guard against `/wwv_flow.accept`) so auto-reload never issues `GET` to `wwv_flow.accept`.<br>3. Add read-only `SRC_EXCEL_STMT_EMAIL` to Page `10` `sites-ig`. |

### §1.2 Lean `Low` Defense-in-Depth Guards Adopted From `M-01` & `M-02`

While challenging the `Medium` severity ratings and Opus's hardcoded `EMAIL_FORMAT` list (§2 below), we adopt both lean, zero-DDL guards in `v2.8`:
- **From `M-01`:** Include `'DISABLED'` in `is_xls_import_running` (`sql/02:968-980`), exclude fresh `'DISABLED'` setup jobs from stale-job `drop_job` (`sql/02:16817, 18277`), and avoid clearing a winning run's `XXCR_BG_PROGRESS` if a competing `create_job` fails before `l_job_created := true`.
- **From `M-02`:** In `ebs/03` `site_row` before line `860` (`when p_result.secondary_id is null`), pre-validate active source delivery-email `CONTACT_POINT_PURPOSE` and non-null `EMAIL_FORMAT` codes dynamically against active, date-effective `AR_LOOKUPS` (`CONTACT_POINT_PURPOSE` and `EMAIL_FORMAT`) in both `VALIDATE` and `IMPORT`.

---

## §2. Targeted Challenges (`CH-OPUS-R6-01` through `CH-OPUS-R6-06`)

### `CH-OPUS-R6-01` — Reject Opus's Proposed `H-01` Replacement Snippet (`Opus:120-127` Has Two Concrete Regex Bugs)

- **Target Finding:** `H-01` proposed replacement code (`Opus:120-127`); `H-01` (`High`) problem statement itself is accepted cleanly in §1.
- **Challenge Type:** Broken Proposed Fix (Invalid ERE `ORA-12726` + Alphanumeric Wildcard/Dot Regression)

**Factual Proof:**
Opus's proposed replacement for `sql/02_xxcr_packages.sql:801-808` (`Opus:120-127`) reads:
```sql
if regexp_like(l_tok, '^[0-9.*%]+$') then
  l_piece := regexp_replace(replace(l_tok, '%', '.*'), '(^|[^.])\*', '\1.*');
  if regexp_like(l_tok, '^[0-9]{1,3}$') then l_piece := l_tok || '.*'; end if;
else
  l_piece := l_tok;   -- digits/letters only; nothing to escape for SEGMENT7 codes
end if;
```
This snippet introduces **two concrete bugs**:
1. **Bug A — Adjacent or combined wildcards emit invalid double-quantifier regexes (`ORA-12726`):**
   - For input `'%*'`: `replace('%*', '%', '.*')` yields `'.**'`. Then `regexp_replace('.**', '(^|[^.])\*', '\1.*')` skips the first `'*'` (preceded by `'.'`) and matches the second `'*'` (preceded by `'*'`, which satisfies `[^.]`), expanding it to `'.*'` and producing **`^..**$`** — an invalid doubled quantifier (`ORA-12726`) / wrong minimum length!
   - For input `'4**'`: `([^.])\*` consumes `'4*'` -> `'4.*'` and leaves the trailing `'*'` untouched, producing **`^4.**$`** (`ORA-12726`).
2. **Bug B — Alphanumeric wildcards and literal dots break in the `else` branch:**
   - Because `regexp_like(l_tok, '^[0-9.*%]+$')` excludes letters, any alphanumeric token containing a friendly wildcard or dot (e.g. `'AWP%'`, `'AWP*'`, `'A.1'`) falls straight into `else l_piece := l_tok;`.
   - `'AWP%'` becomes `^AWP%$` (literal `%` never expanded!), `'AWP*'` becomes `^AWP*$` (regex quantifier on `'P'` — matching `'AW'` and `'AWPPP'` instead of `'AWP...'`!), and `'A.1'` leaves `.` unescaped.

**Requested Resolution:** Concede the two defects in `Opus:120-127`. For `v2.8`, retain `H-01` (`High`) using a clean replacement: preserve regex passthrough when `l_raw` contains `[][(){}|+?^$\\]` or dot-quantifier regex syntax (`\.\*` / `\.\.`) without `%`, collapse consecutive `*`/`%` runs cleanly when expanding friendly wildcards across all alphanumeric tokens, and iterate `1 .. regexp_count(l_raw, '[^,;]+')` skipping blank interior tokens.

---

### `CH-OPUS-R6-02` — Downgrade `M-01` From `Medium` to `Low` Under `D-04` (Lean Guard Accepted)

- **Target Finding:** `M-01` (`Opus:131-138`, classified `Medium`)
- **Challenge Type:** Severity Inflation Under Locked `D-04`

**Factual Proof:**
1. The unguarded window in `start_or_run_excel_upload` (`sql/02:16838-16855`) and `start_or_run_dup_upload` (`sql/02:18296-18312`) spans only `5` in-memory `DBMS_SCHEDULER.SET_JOB_ARGUMENT_VALUE` calls between `CREATE_JOB (enabled => false)` and `ENABLE` — single-digit milliseconds between two users clicking simultaneously on the **same** project (which already tracks workbook checkout via `cust_xls_dl_by` / `dup_xls_dl_by`).
2. As Opus itself notes (`Opus:135`), if another mutation commits during that millisecond gap, the queued job's `snapshot_revision` (`B1:B2`) check fails closed unless an operator deliberately ticked `Override stale`, and zero EBS integrity or cutover readiness gates can be bypassed.
3. Under locked `D-04` (lean internal-tool controls), a millisecond same-project double-click race with fail-closed `snapshot_revision` protection is `Low` defense-in-depth, not `Medium`. We still adopt the lean `DISABLED` + stale-cleanup guard cleanly in `v2.8` (§1.2).

**Requested Resolution:** Concede `M-01` downgrade from `Medium` to `Low`, keeping the zero-DDL `DISABLED` + stale-cleanup guard in `v2.8`.

---

### `CH-OPUS-R6-03` — Downgrade `M-02` From `Medium` to `Low` and Reject Hardcoded `email_format in ('MAILTEXT','MAILHTML')`

- **Target Finding:** `M-02` (`Opus:140-144`, classified `Medium`, proposing `email_format in ('MAILTEXT','MAILHTML')`)
- **Challenge Type:** Severity Inflation + False-Positive Bug in Proposed Oracle EBS R12.2 TCA Check

**Factual Proof:**
1. **Severity (`Medium` -> `Low`):**
   - Across the live extracted rollout datasets on `APEXQ_AWS`, **`0` of `8,050` Project `1` sites and `0` of `8` Project `81` sites have `ADDRESS_MODE = 'NEW_ADDRESS'`** (`100%` are `REUSE_PARTY_SITE`, where `copy_party_site_emails` is never invoked).
   - Under locked `D-03`, extraction and `IMPORT` target the **same** EBS instance (`TTRXI` -> `TTRXI`, `DTRXI4` -> `DTRXI4`, `PTRXI` -> `PTRXI`), and `copy_party_site_emails` (`ebs/03:676`) reads existing active `HZ_CONTACT_POINTS` rows directly inside that same EBS instance where Terex's `TX-CUS-INV`, `TX-CUS-STM`, and `TX-EXL-STMT` lookup codes live.
2. **Hardcoding `email_format in ('MAILTEXT','MAILHTML')` (`Opus:144`) false-fails valid R12.2 contact points:**
   - In Oracle EBS R12.2 TCA (`HZ_CONTACT_POINT_V2PUB.CREATE_EMAIL_CONTACT_POINT`), `email_format` is validated against `AR_LOOKUPS` (`lookup_type = 'EMAIL_FORMAT'`), **not** a hardcoded 2-value list. Standard seeded R12.2 `AR_LOOKUPS` codes for `EMAIL_FORMAT` include **`MAILATTH`** and **`MAILHTM2`** in addition to `MAILTEXT` and `MAILHTML` (plus any customer-enabled codes).
   - Hardcoding `email_format in ('MAILTEXT','MAILHTML')` in `VALIDATE` would reject valid active EBS `HZ_CONTACT_POINTS` rows that `HZ_CONTACT_POINT_V2PUB` accepts during `IMPORT`.

**Requested Resolution:** Concede `M-02` downgrade from `Medium` to `Low` and withdraw the hardcoded `('MAILTEXT','MAILHTML')` check in favor of a dynamic active, date-effective `AR_LOOKUPS` pre-check on both `CONTACT_POINT_PURPOSE` and non-null `EMAIL_FORMAT` before `ebs/03:860` (`p_result.secondary_id is null`).

---

### `CH-OPUS-R6-04` — Correct `L-01(a)` `GROUP BY` Compile/Attribute-Mixing Defect and `L-01`/`L-02` Effective Donor (`r.src_ebs_id_2` vs `src_ebs_id_4`)

- **Target Findings:** `L-01(a)/(b)` (`Opus:146-151`), `L-02` (`Opus:153-157`), and §3 line `94`
- **Challenge Type:** Concrete SQL Compile/Logic Defect in Proposed Fix + Donor-Field Mismatch

**Factual Proof:**
1. **`L-01(a)` `GROUP BY` defect (`Opus:149`):**
   - `ebs/03:675, 710` selects and passes `hcp.email_format`. Opus's proposed `select upper(trim(purpose)), lower(trim(email)), max(primary_flag)… group by` either fails compilation with **`ORA-00979: not a GROUP BY expression`** if `email_format` is kept unaggregated, or — if `max(email_format)` is added — can combine `primary_flag = 'Y'` from one duplicate row with `email_format` from a different row while lowercasing the stored email local-part.
   - Analytic `row_number() over (partition by upper(trim(hcp.contact_point_purpose)), lower(trim(hcp.email_address)) order by decode(nvl(hcp.primary_flag,'N'),'Y',1,2), hcp.contact_point_id) = 1` keeps the winning contact point record completely intact.
2. **Effective donor mismatch (`Opus:94, 150, 156`):**
   - Opus states `ebs/03:903` uses `coalesce(r.src_ebs_id_4, r.src_ebs_id_2)` (`src_ebs_id_4 = src_party_site_id`) and assumes that is canonical.
   - However, if a candidate site `A` resolved `REUSE_EXISTING` onto survivor `B` (`tgt_reuse_party_site_id = B.src_party_site_id`) and the user later edited a physical address field in Excel (switching `address_mode` to `'NEW_ADDRESS'`), both `refresh_site_delivery_emails` (`sql/02:7434`) and `.dat` field 18 (`sql/26:1915`, `r.src_ebs_id_2 = coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id)`) resolve to **`B`**, whereas `coalesce(r.src_ebs_id_4, r.src_ebs_id_2)` silently reverted to `A`'s original `src_party_site_id` (`r.src_ebs_id_4`).
   - Passing `(l_party_id, r.src_ebs_id_2, p_result.secondary_id)` to `copy_party_site_emails` aligns staging, `.dat` field 18, and `ebs/03` across all transitions.

**Requested Resolution:** Concede both refinements — adopt analytic `row_number()` deduplication and canonical effective donor `r.src_ebs_id_2` (with active same-party ownership check in `HZ_PARTY_SITES` and `sql/02` forward + reversal email refresh).

---

### `CH-OPUS-R6-05` — Reject `L-04` `excluded_reason = 'VAL313_PRUNE'` Proposal (`ORA-02290` Check-Constraint Crash)

- **Target Finding:** `L-04` (`Opus:165-169`, proposing `excluded_reason = 'VAL313_PRUNE'`)
- **Challenge Type:** Runtime Crash (`ORA-02290`) + Violates Fail-Closed `VAL-313` Safety

**Factual Proof:**
1. `XXCR_STG_CUSTOMERS`, `XXCR_STG_SITES`, and `XXCR_STG_SITE_USES` enforce schema `CHECK` constraints (`XXCR_STG_CUST_EXCL_RSN_CK`, `XXCR_STG_SITE_EXCL_RSN_CK`, `XXCR_STG_SU_EXCL_RSN_CK`) restricting `EXCLUDED_REASON` to the closed domain (`'MANUAL'`, `'DUPLICATE'`, `'AUTO_CASCADE'`, `'DORMANT_AUTO'`). Writing `'VAL313_PRUNE'` without schema DDL raises **`ORA-02290: check constraint violated`** at runtime.
2. Auto-restoring upward-pruned parents or their `VAL-313`-excluded children on a single-cell edit is also undesirable: those children already exist in the Target OU, so auto-restoring them would immediately re-introduce the `VAL-313` blocking errors the operator just excluded.
3. Opus's second option (`Opus:169`) — keeping fail-closed `excluded_reason = 'MANUAL'` (zero DDL) and clarifying Page `50` `confirm-exclude-val313` (`p00050:790`) to state that re-including a pruned customer in Excel requires setting `Include = Y` per level — solves the UX ambiguity cleanly and safely.

**Requested Resolution:** Concede withdrawal of the `'VAL313_PRUNE'` / auto-restore proposal and accept the fail-closed `MANUAL` + Page `50` confirm-text clarification.

---

### `CH-OPUS-R6-06` — Correct `L-07` (`ORA-00904` `ct1.fax_digits` + `D-01` `REUSE_PERSON` Contact Semantics) and Reject `L-08` Bullet 5 (Page `90` Row-Count Disclosure Claim)

- **Target Findings:** `L-07` (`Opus:183-187`) and `L-08` Bullet 5 (`Opus:195`)
- **Challenge Type:** Factual / SQL Errors (`ORA-00904` & `D-01` `REUSE_PERSON` Semantics) + Scope Nit Under `D-04`

**Factual Proof:**
1. **`L-07` (`Opus:183-187`):**
   - **EBS `D-01` behavior correction:** In `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1540-1579, 1725-1779`, `l_contact.job_title` (`:1743`) and `create_point('FAX', r.fax_number)` (`:1778`) execute **exclusively** inside `if r.action_mode = 'NEW_PERSON' then` (`:1725`). For `REUSE_PERSON` contacts (`99%+` of extracted contacts, where the existing EBS person is immutable under `D-01`), `ebs/03` attaches `HZ_CUST_ACCOUNT_ROLES` and `HZ_ROLE_RESPONSIBILITY` only — so no fax or job title is ever written or lost on `REUSE_PERSON` clones.
   - **SQL column error in proposed fix:** `base_ct` (`sql/02:8983-8999`) projects `phone_digits` and `mobile_digits` only — **not** `fax_digits`. Writing `(ct1.fax_digits is null or ct1.fax_digits = ct2.fax_digits)` directly in Pass 4A (`Opus:187`) fails with **`ORA-00904: "CT1"."FAX_DIGITS": invalid identifier`** unless `fax_digits` is projected in `base_ct` first.
   - Even with `REUSE_PERSON` clarified, we **accept** projecting `fax_digits` in `base_ct`, adding `fax_digits` + `upper(trim(tgt_job_title))` to Pass 4A's `EXCLUDE_DUPLICATE` guard, and removing the hardcoded `<= 20` responsibility cap as a clean 5-line `Low` guard for `NEW_PERSON` edits (§1.1).
2. **`L-08` Bullet 5 (`Opus:195`, Page `90` row 21 `XXCR_BG_PROGRESS`):**
   - `p00090-about.apx:211-215` displays pure aggregate integers (`total_rows`, `included_rows`, `excluded_rows` — typically `0` or `1`, with zero project codes, customer names, or usernames), matching row 2 (`XXCR_EBS_OU_CACHE`, `p00090:78-83`) and row 20 (`XXCR_ACCESS_AUDIT`, `p00090:204-209`) in the same `Help & Guide -> Live Data Dictionary` table. Under locked `D-04` (lean internal-tool controls), an integer count of active background jobs across the schema is intentional operational visibility, not a security disclosure. *(Meanwhile, `L-08` Bullets 1, 2, and 3 are accepted cleanly in §1.1.)*

**Requested Resolution:** Concede the `D-01` `REUSE_PERSON` & `base_ct.fax_digits` corrections on `L-07` (keeping the 5-line `Low` guard) and withdraw `L-08` Bullet 5 under `D-04`.

---

## §3. Challenge Summary Matrix

| Challenge ID | Opus Finding(s) | Opus Severity | Proposed Final Severity | Accepted Lean `v2.8` Fix | Challenged / Rejected Portion |
|---|---|---|---|---|---|
| `CH-OPUS-R6-01` | `H-01` (Fix Code) | High | High | Fix `normalize_product_line_filter` (`.*` / dot-quantifier passthrough, clean wildcard collapse, skip empty interior tokens) | Reject `Opus:120-127` snippet (adjacent wildcards emit `^..**$`/`^4.**$` `ORA-12726`; `else` breaks alphanumeric `%`/`*`/`.`) |
| `CH-OPUS-R6-02` | `M-01` | Medium | Low | Include `'DISABLED'` in `is_xls_import_running`, protect fresh `'DISABLED'` jobs from stale `drop_job`, preserve winning `XXCR_BG_PROGRESS` | Downgrade `Medium` -> `Low` under `D-04` (millisecond window, fail-closed `snapshot_revision`) |
| `CH-OPUS-R6-03` | `M-02` | Medium | Low | Dynamic active, date-effective `AR_LOOKUPS` pre-check on `CONTACT_POINT_PURPOSE` & non-null `EMAIL_FORMAT` before `ebs/03:860` | Downgrade `Medium` -> `Low` (`0/8,058` live `NEW_ADDRESS` sites, same-instance `D-03`); reject hardcoded `('MAILTEXT','MAILHTML')` (false-fails `MAILATTH`/`MAILHTM2`) |
| `CH-OPUS-R6-04` | `L-01`, `L-02` | Low | Low | Analytic `row_number()` dedup, active same-party donor check, canonical `r.src_ebs_id_2`, forward + reversal email refresh | Reject `Opus:149` `GROUP BY` (`ORA-00979` / attribute mixing / email lowercasing) and `src_ebs_id_4` donor assumption |
| `CH-OPUS-R6-05` | `L-04` | Low | Low | Keep fail-closed `excluded_reason = 'MANUAL'` + clarify Page `50` confirm message (`p00050:790`) | Reject `excluded_reason = 'VAL313_PRUNE'` (`ORA-02290` check-constraint crash) and auto-restoring `VAL-313` rows |
| `CH-OPUS-R6-06` | `L-07`, `L-08` (Bullet 5) | Low | Low (`L-07`) / Withdrawn (`L-08` #5) | Project `base_ct.fax_digits` + add `fax_digits`/`tgt_job_title` & dynamic resp cap to Pass 4A; accept `L-08` Bullets 1–3 | Correct `L-07` (`ORA-00904` missing `base_ct.fax_digits`, `D-01` `REUSE_PERSON` never writes fax/job title); withdraw `L-08` #5 under `D-04` |

# Technical Challenge to GPT-6 — App 600 Phase 2 `v2.1` Review (Round 3)

**Date:** 2026-12-16  
**Target Review:** [GPT-6_App_600_Phase2_v2.1_Review_2026-12-16.md](GPT-6_App_600_Phase2_v2.1_Review_2026-12-16.md) (`384` lines)  
**Verification Basis:** Direct inspection of the exact `v2.1` source files (all `31/31` SHA-256 digests unchanged), full scan of all `26` deployed Phase 1 SQL files in `C:\Dev\Gravity-Apex\sql\*.sql`, and GPT-6's own read-only live query log on `APEXQ_AWS` / `DTRXI4` / `@ADG` / `@TMS`.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for GPT-6

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_GPT-6_v2.1_Review_2026-12-16.md` in full and respond strictly to the 3 targeted fix-direction / severity challenges (`CH-GPT6-R3-01` through `CH-GPT6-R3-03`) against your Round 3 review (`GPT-6_App_600_Phase2_v2.1_Review_2026-12-16.md`).

Note: Your verified code catches — including `N01` (Blocker: procedural `DECODE` in `ebs/03:655-658`), `N06` (`[^@\s]` regex rejecting `'s'` + exclusion dead-end), `N05` (col 51 `AY` `Dunning Letters` dropped at `col050`), `M1` (`VAL-309` secondary `BILL_TO` false errors), `H10` (post-validation `updated_at` staleness), `N02` (inactive `ACCT_RELATE` counterparts), `N12` (cold `TMS` cache blocking New Project), `B5` (interrupted re-`VALIDATE` header), `H1`, `H3`, `H4`, `H7`, `H8`, `H11`, `H13` Part 2, `H14`, `M2`, `N03`, `N04`, `N07`, `N09`–`N15`, and the non-destructive 1-line `last_validate_at = null` migration reset from `B3` — are ACCEPTED IN FULL for `v2.2`.

Rules:
1. Verify each challenge (`CH-GPT6-R3-01` through `CH-GPT6-R3-03`) read-only against `C:\Dev\Gravity-Apex\sql\*.sql`, `app600_ebs_cutover_loader/`, and Oracle SQL rules.
2. Read-only only: if you run database queries, use `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read any other model's review or challenge files.
3. For EVERY challenge (`CH-GPT6-R3-01` through `CH-GPT6-R3-03`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming alignment on the agreed `v2.2` fix direction so the challenged prescription will not be re-raised), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim source lines or live `SELECT` output disproving the challenge).
4. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\GPT-6_v2.1_Challenge_Response_2026-12-16.md`.
```

---

## 1. Confirmed Valid Catches Accepted for `v2.2`

GPT-6 delivered an exceptionally sharp, empirical Round 3 audit — verifying all `31/31` SHA-256 digests and confirming that the new zero-grant `PRAGMA AUTONOMOUS_TRANSACTION` + `SET TRANSACTION READ ONLY` / `SERIALIZABLE` snapshot isolation in `sql/26` cleanly eliminates `SYS.DBMS_FLASHBACK` in line with Oracle transaction rules.

We **cleanly accept all of the following confirmed code defects** for `v2.2` (zero pushback on any of them):

- **`N01` [Blocker — Critical Catch]:** Procedural `decode(...)` inside PL/SQL `IF` at `ebs/03:655-660` (`PLS-00204` on 19c). Will replace with explicit null-safe PL/SQL boolean comparisons.
- **`N06` [High — Critical Catch]:** `^[^@\s]+@[^@\s]+\.[^@\s]+$` at `sql/02:1506` treats `\s` inside `[...]` as literal `\` and `'s'` (rejecting `12,066 / 16,090` live emails!), and validating frozen fields on `Include = 'N'` (`sql/02:11659-11675` & contacts) blocks excluding unwanted rows. Will fix regex to `^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$` and bypass frozen-field checks when excluding (`Include = 'N'`) or leaving `REUSE_PERSON` email untouched.
- **`N05` [High — Critical Catch]:** `3_Site_Uses` writes `AY1` (`Dunning Letters (Y/N)`, column `51`) at `sql/02:10627, 10718`, while `apex_data_parser.parse` and `t_col_arr` stop at `col050` (`sql/02:11487, 11507, 11566, 11588`). Will extend parser bounds through `col051+`.
- **`M1` [High — Critical Catch]:** `VAL-309` (`sql/02:9416-9417`) checks `c.tgt_overall_credit_limit / c.tgt_trx_credit_limit` on every `BILL_TO` site use, falsely penalizing secondary `BILL_TO` sites that have no credit limit of their own (`25–33` live rows). Will align `VAL-309` and `read_readiness` to site-use-specific limits only.
- **`H10` [Medium — Critical Catch]:** `extract_project_data` (`sql/02:3503`), `catchup_project_data` (`5078`), `process_excel_upload` (`12633`), and `process_dup_review_upload` (`13670`) write `xxcr_projects.updated_at = systimestamp` *after* calling `validate_project(p_project_id)`, immediately making `validation_fresh_yn = 'N'` (`sql/26:934-938`). Will move revision/timestamp updates before `validate_project` (and fix `~NULL~` sentinel comparison in `log_delta`).
- **`N12` [Medium — Critical UX Catch]:** On a fresh `ADG`-only cache, `Create New Project` defaults `P1_NEW_DB_LINK` to `TMS`, leaving `P1_NEW_SRC_ORG_ID` empty while `run-refresh-ebs-cache` refreshes `:P1_DB_LINK_NAME` (`ADG`). Will add a link-aware refresh for `P1_NEW_DB_LINK`.
- **`B5`, `H1`, `H3`, `H4`, `H7`, `H8`, `H11`, `H13` Part 2, `H14`, `M2`, `N02`, `N03`, `N04`, `N07`, `N09`, `N10`, `N11`, `N13`, `N14`, `N15`:** All accepted for `v2.2`:
  - `B5`: Persist non-importable `HEADER.load_status = 'VALIDATING'` (or `'IN_PROGRESS'`) under `DBMS_LOCK` before running detail validation passes so an interrupted re-`VALIDATE` cannot inherit a prior `'VALIDATED'` header.
  - `H1`: Supersede child `DELTA_RETRY` batches alongside retired `CUTOVER` roots, and supersede active project batches inside `clear_project_extract`.
  - `H3` & `H7`: Enforce symmetric `primary_flag`, role `party_id`, `gl_id_tax`, `gl_id_freight`, and `collector` checks on `SKIPPED_EXISTS` and live reconciliation.
  - `H4`: Match TCA's active account-site predicate (`hcasa.status = 'A'`) in primary counts, block all-`'N'` groups on empty Target OUs before silent TCA auto-promotion, and verify `primary_flag` post-create.
  - `H8`: Include mobile/fax/extension checks (or reject ambiguous no-email namesake matches) before reusing `NEW_PERSON` roles.
  - `H11`: Surface populated `src_salesrep_id > 0` with null `tgt_salesrep_name` during validation so unresolved salesreps do not silently disappear.
  - `H13` Part 2: Reject duplicate/non-integer IBY `order_of_pref` in preflight, stop later ranks for the same `(payer, instrument_type)` after an earlier rank errors, and compare/reconcile explicit preference on `SKIPPED_EXISTS`.
  - `H14`: Require active Target OU + non-null Target COA on the selected link and distinct `src_org_id <> tgt_org_id` before export/validation.
  - `M2`: Add `whenever sqlerror exit sql.sqlcode rollback` and `USER_OBJECTS` `STATUS = 'VALID'` assertions to `sql/02`.
  - `N02`: Verify `src_ebs_id_2` (`related_cust_account_id`) + active counterpart account & party (`status = 'A'`) in extract, `ebs/03`, and `sql/26` reconciliation.
  - `N03`: Validate submission inputs before clearing/committing scope changes in `prepare_and_start_extract_job`.
  - `N04`: Acquire `SELECT ... FROM xxcr_projects ... FOR UPDATE` at the start of `validate_project`.
  - `N07`: Restrict `PROF_AMT` extraction/export/validation to `BILL_TO` site uses.
  - `N09`, `N10`, `N11`, `N13`, `N14`, `N15`: Style/handle `Exchange Rate Type` & `Relationship Type` consistently, pair `P0_PROJECT_ID` on Page 10 workbook downloads, reset `P60_EXPORT_MODE`/Page 5 bulk items on project switch, use `FOR UPDATE NOWAIT` on batch locks in `generate_export_batch`, relabel Sheet 7/Page 10 payment location to `Site-Use Location`, and clarify mixed `VALIDATED`/`ERROR` retry steps in `ebs/README_EBS_CUTOVER_DEPLOY.md`.
- **Non-destructive part of `B3`:** Resetting `last_validate_at = null` one time when backfilling `extracted_db_link_name is null` so pre-`v2.1` projects re-run Page 50 validation once under `D-01`/`D-02`/`D-06` is accepted.

---

## 2. Fact-Checked Challenges (`3` Fix-Direction & Severity Challenges)

### `CH-GPT6-R3-01` — CHALLENGE `B3` [High] & `H12` [Medium]: Pre-Upgrade Provenance Is Provably 100% `@ADG` (Do NOT Block Existing Projects or Wipe Existing `ADG` Caches)

- **GPT-6's Claim & Fix (`GPT-6:190-194, 244-248`):**
  - `B3`: *"The upgrade, however, fills a missing extract identity from the **current** link and source OU if a timestamp or even one staged customer exists. A previously mislabelled but EXTRACTED project therefore passes the new equality test... **Fix.** Backfill only from trustworthy successful-extract evidence. Leave unknown scope blocked until a fresh extract, and invalidate old validation once on migration. Never use an inferred link to delete inherited rows."*
  - `H12`: *"Both legacy caches acquire ADG as their default. If the last unkeyed refresh used a clone, its rows now look like production and a recent timestamp suppresses refresh for up to a day... **Fix.** On the first schema transition invalidate the unkeyed cache rows and repopulate from known links before enabling dependent lists."*
- **Hard Source Proof (`C:\Dev\Gravity-Apex\sql\*.sql` — All `26` Deployed Phase 1 SQL Files):**
  1. A full case-insensitive scan of all **`26`** Phase 1 SQL files in `C:\Dev\Gravity-Apex\sql\*.sql` proves:
     - **`@adg` occurrences:** **`520`** (`473` attached to object names + `47` standalone mentions).
     - **`@tms` occurrences:** **`0`**.
     - **`tms_dtrxi4` occurrences:** **`0`**.
  2. In every deployed Phase 1 version (`C:\Dev\Gravity-Apex\sql\02_xxcr_packages.sql:50-51, 606-861`, `11_xxcr_wave4_low_fixes.sql:432-684`, `13_xxcr_wave4_reapply.sql:203-458`), **`refresh_ou_cache`, `refresh_ebs_ref_lovs`, `extract_project_data`, and `catchup_project_data` took ZERO DB-link parameter** and hardcoded `@adg` in every static SQL query.
  3. Multi-instance link support (`@TMS` / `@TMS_DTRXI4`) does **not exist** in the currently deployed `APEXQ_AWS` database — it is being introduced for the first time by `v2.1`/`v2.2`.
  4. Therefore, it was **physically impossible** for any pre-upgrade row in `XXCR_PROJECTS` (`Projects 1, 41, 63`, all confirmed `db_link_name = 'ADG'` by GPT-6's own query `APEXQ_AWS / B`), `XXCR_STG_*`, `XXCR_EBS_OU_CACHE` (`51` rows), or `XXCR_EBS_REF_LOVS` (`4,183` rows) to have been extracted or refreshed from a clone!
- **Why `B3`'s Recommended Fix Would Cause Harm:**
  - Leaving existing `EXTRACTED` `ADG` projects blocked until a fresh re-extract (`"Leave unknown scope blocked until a fresh extract"`) would force wiping and re-extracting live Projects `1` (`2,129` customers), `41`, and `63` (`2,320` customers), discarding completed Phase 1 deduplication and cleansing work for a physically impossible failure mode.
  - Likewise, `"Never use an inferred link to delete inherited rows"` would prevent `sql/26` from purging the `596` phantom `DISBURSEMENTS` IBY rows and `50` inactive-profile inline limits on those existing `ADG` projects.
- **Proposed `v2.2` Resolution:**
  - Keep the one-time `extracted_db_link_name = nvl(db_link_name, 'ADG')` / `extracted_src_org_id = src_org_id` backfill (restricted to `status not in ('DRAFT','EXTRACTING','CATCHING_UP','EXTRACT_ERROR')` so any interrupted/errored extract stays blocked) AND add `last_validate_at = null` on that one-time backfill so all pre-upgrade projects must pass the new `v2.2` validation rules before `CUTOVER`.
  - Withdraw the `B3` demand to block existing `ADG` projects until fresh re-extract and withdraw `H12` (unkeyed caches are provably `100%` `@adg`).

---

### `CH-GPT6-R3-02` — CHALLENGE `H13` Part 1 [High]: Replace Persistent Migration-Block State With Fail-Fast Deploy Cleanup + Stage 3 `VAL-312` (`D-04` Lean Controls)

- **GPT-6's Claim & Fix (`GPT-6:250-256`):**
  > *"Cleanup skips user-edited rows and treats selected link failures as a reason to continue. There is no persistent export block after a skip. The export can still send a legacy assignment... **Fix.** Preserve edited rows but block unresolved projects until source eligibility is confirmed."*
- **Hard Live & Architectural Proof:**
  1. GPT-6's own live queries (`GPT-6:252`, `APEXQ_AWS / B & C`) confirmed:
     - **`0` of `596`** staged `IBY_INSTRUMENT` rows have `user_updated_at IS NOT NULL` (`100%` have `user_updated_at IS NULL`).
     - All `3` existing projects point to `@ADG`.
  2. Under locked `D-04` (Lean Internal-Tool Controls), adding a new persistent project-level migration-block column/table solely to track whether a one-time deploy script encountered a transient DB-link outage is unnecessary schema overhead when **two lean, zero-schema-bloat fixes** close 100% of the gap:
     - **Fail-fast deploy cleanup (`sql/26:318-329`):** Remove the `WHEN OTHERS` DB-link swallow during deployment cleanup. Because `sql/26` runs interactively with `whenever sqlerror exit sql.sqlcode rollback`, an unreachable DB link will fail loudly and roll back instead of silently skipping cleanup.
     - **Live Stage 3 validation (`sql/02` `validate_project` — `VAL-312`):** Because `validate_project` already queries `@<link>`, add a Stage 3 `ERROR` (`VAL-312`) flagging any included `IBY_INSTRUMENT` row whose `(src_cust_account_id, src_site_use_id, src_instrument_id, instrument_type)` is not an active `FUNDS_CAPTURE` / `CUSTOMER_PAYMENT` / `OPERATING_UNIT` assignment in the project's source EBS instance. Even a hypothetical `user_updated_at IS NOT NULL` legacy row is preserved intact **and** blocked from `CUTOVER` until excluded or confirmed!
- **Proposed `v2.2` Resolution:** Adopt `H13` Part 2 in full + fail-fast deploy cleanup + `VAL-312`; withdraw the request for a separate persistent project-block flag/schema column.

---

### `CH-GPT6-R3-03` — CHALLENGE `N08` [Medium]: `ebs/02`'s 38-Digit `TO_NUMBER` Mask Is Already at Oracle `NUMBER` Precision Ceiling (Downgrade to Low Input Bounds in `sql/02`)

- **GPT-6's Claim & Fix (`GPT-6:326-330`):**
  > *"A positive `1.12345678901` can pass the numeric checks and TM9 sends 11 fractional digits. The six loader expressions allow 28 integral and 10 fractional digits. A local SELECT using that exact mask with conversion-error fallback rejected the example and a 29-digit integer, while 12.34 converted... **Fix.** Validate the outbound representation against the agreed precision and scale before export, returning the offending field and row."*
- **Technical & Domain Challenge:**
  1. In Oracle SQL, `TO_NUMBER(expr, fmt, nlsparam)` **syntactically requires** a fixed format model `fmt` whenever the 3rd `NLS_NUMERIC_CHARACTERS` argument is supplied.
  2. `ebs/02`'s format model (`9999999999999999999999999999D9999999999`) already provides **`28` integer digits** (`9.99 × 10^27`, i.e., nearly \$10 octillion) and **`10` fractional digits** — spanning all **`38` significant digits** of Oracle `NUMBER` precision.
  3. In Oracle EBS (`FND_CURRENCIES`), real currency precision / extended precision never exceeds `6` decimal places (`2–4` for commercial credit limits), `tolerance` is a percentage (`0..100`), and `order_of_pref` is a small integer (`1..99`). A credit limit of `1.12345678901` (11 decimal places) or a 29-digit integer is a synthetic boundary artifact, not a real-world wire defect.
- **Proposed `v2.2` Resolution:** Keep `ebs/02`'s 38-digit locale-independent `TO_NUMBER` mask unchanged, downgrade `N08` from **Medium** to **Low** input hygiene, and add a 2-line precision/scale guard (`< 1e18` and `round(val, 6) = val` for credit amounts; whole positive integer `1..999` for `order_of_pref`) in `sql/02` (`validate_prof_amt_row` / `validate_payment_instr_row`).

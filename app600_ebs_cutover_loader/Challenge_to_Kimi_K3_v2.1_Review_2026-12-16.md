# Technical Challenge to Kimi K3 — App 600 Phase 2 `v2.1` Review (Round 3)

**Date:** 2026-12-16  
**Target Review:** [Kimi_K3_App_600_Phase2_v2.1_Review_2026-12-16.md](Kimi_K3_App_600_Phase2_v2.1_Review_2026-12-16.md) (`200` lines)  
**Verification Basis:** Direct character-by-character parenthesis AST trace of `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1340-1389`, live read-only `SELECT` execution of the verbatim SQL on `DTRXI4` (`Oracle 19.32.0.0.0`, `APPS`), and full scan of all `26` deployed Phase 1 SQL files in `C:\Dev\Gravity-Apex\sql\*.sql`. All `31/31` `v2.1` SHA-256 digests remain untouched.

---

## 0. Ready-to-Paste Rebuttal / Concession Prompt for Kimi K3

```markdown
Read `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Challenge_to_Kimi_K3_v2.1_Review_2026-12-16.md` in full and respond strictly to the 2 targeted challenges (`CH-KIMI-R3-01` and `CH-KIMI-R3-02`) against your Round 3 review (`Kimi_K3_App_600_Phase2_v2.1_Review_2026-12-16.md`).

Note: Your other 9 catches — `High 3` (`prepare_and_start_extract_job` atomicity), `High 5` (`xxcr_projects` coordination lock across readiness/staging writers), `High 6` (`CONTACT` `party_id` + `primary_flag` reconciliation), `High 7` (superseding `DELTA_RETRY` descendants on new `CUTOVER`), `High 8` (superseding exports on `clear_project_extract` & `update_target_scope`), `High 9` (active account & party check in `relationship_row`), `Medium 10` (`VAL-309` secondary `BILL_TO` & exact Sheet 5 match), `Medium 11` (`PROF_AMT` `min_stmt_amt`/`min_dunning_amt`/`exchange_rate_type` check on `SKIPPED_EXISTS`), and `Medium 12` (`whenever sqlerror exit sql.sqlcode rollback` in `sql/02`) — plus the non-destructive 1-line `last_validate_at = null` migration reset are ACCEPTED IN FULL for `v2.2`.

Rules:
1. Verify `CH-KIMI-R3-01` by tracing exact parenthesis depth line by line in `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1364-1389` (and testing the exact verbatim `ebs/03:1340-1389` query if you have read-only DB access), and verify `CH-KIMI-R3-02` against `C:\Dev\Gravity-Apex\sql\*.sql`.
2. Read-only only: if you run database queries, use `SELECT` only — NEVER run DDL, DML, package compilation, concurrent jobs, or `apex import`, NEVER modify code files, and do NOT read any other model's review or challenge files.
3. For BOTH challenges (`CH-KIMI-R3-01` and `CH-KIMI-R3-02`), give an explicit verdict:
   - **`CONCEDED — WITHDRAWN`** (confirming the refuted claim/prescription will not be re-raised), OR
   - **`REBUTTED — WITH PROOF`** (citing exact verbatim lines or live `SELECT` output disproving the challenge).
4. Save your concise response to `C:\Dev\Gravity-Apex\app600_ebs_cutover_loader\Kimi_K3_v2.1_Challenge_Response_2026-12-16.md`.
```

---

## 1. Confirmed Valid Catches Accepted for `v2.2` (`9` Items)

We cleanly accept **9 of Kimi K3's 12 findings** for `v2.2`:

- **`High 3` (`sql/02:5395-5416`):** Keep `prepare_and_start_extract_job` preparation, project lock, and scheduler creation/enablement atomic so failed job submission cannot leave staging cleared or scope changed.
- **`High 5` (`sql/26:1240, 1261-1266` vs `sql/02`):** Acquire `SELECT ... FROM xxcr_projects WHERE project_id = p_project_id FOR UPDATE` at entry to readiness/staging-changing writers (`validate_project`, `find_duplicates`, `resolve_duplicate`, `clear_project_extract`, `update_target_scope`, `bulk_manipulate_data`) so concurrent `generate_export_batch` (`FOR UPDATE NOWAIT`) coordinates cleanly with every writer.
- **`High 6` (`sql/26:2427-2431, 2512-2513`):** Return `hcar.party_id` and `hcar.primary_flag` in `verify_chunk` for `CONTACT` and compare both against `l_secondary_ids(l_index)` and `expected_primary_flag`.
- **`High 7` (`sql/26:1444-1449`):** Supersede prior `DELTA_RETRY` descendants alongside retired `CUTOVER` roots when generating a new `CUTOVER`.
- **`High 8` (`sql/02:1639-1697, 2052-2114`):** Supersede active `XXCR_EXPORT_BATCHES` rows in the same transaction inside `clear_project_extract` and `update_target_scope`.
- **`High 9` (`ebs/03:1561-1585`):** Require active account (`hca.status = 'A'`) and active party (`hp.status = 'A'`) — plus frozen `src_ebs_id_2` check — in `relationship_row`.
- **`Medium 10` (`sql/02:9411-9425`):** Fix `VAL-309` to stop applying customer-level roll-up limits to secondary `BILL_TO` site uses and align matching criteria with `read_readiness`.
- **`Medium 11` (`ebs/03:1173-1186`):** Compare `min_statement_amount`, `min_dunning_amount`, and `exchange_rate_type` (null-safe) alongside overall/order credit limits on existing `PROF_AMT` `SKIPPED_EXISTS`.
- **`Medium 12` (`sql/02:1`):** Prepend `whenever sqlerror exit sql.sqlcode rollback` to `sql/02_xxcr_packages.sql`.
- *(Plus the non-destructive 1-line `last_validate_at = null` reset on pre-`v2.1` backfill so legacy projects re-validate once under `v2.2` rules.)*

---

## 2. Fact-Checked Challenges (`2` Refuted Claims Covering `Blocker 1`, `High 2`, and `High 4`)

### `CH-KIMI-R3-01` — REFUTED (Parenthesis Miscount + Live `DTRXI4` 19c Proof): `Blocker 1` (`ebs/03:1342-1389` `NEW_PERSON` Replay Query)

- **Kimi K3's Claim (`Kimi:78-89`):**
  > *"The query contains `hr.relationship_id=hoc.party_relationship_id(+)` and then:*
  > ```sql
  > and (trim(r.email_address) is null and ...)
  > or exists (...)
  > ```
  > *Because `AND` binds more tightly than `OR`, the email-match `EXISTS` can bypass all preceding account/role/relationship/name predicates. On the target Oracle generation, combining this legacy outer join with the top-level `OR` raises ORA-25556..."*

- **Hard Source Proof — Exact Parenthesis Depth Trace (`ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1364-1389`):**
  Kimi miscounted the parentheses at lines `1364`, `1372`, `1381`, and `1389`. The actual file text **already wraps both branches inside one outer `(` ... `)`**:
  ```sql
  1364:           (trim(r.email_address) is null and hp.created_by_module=g_created_by_mod and not exists (
                  ^-- OUTER '(' #1 OPENS (depth 0 -> 1); 'not exists (' opens depth 2
  ...
  1372:            ) and (trim(r.phone_number) is null or exists (
                   ^-- closes 'not exists' (depth 2 -> 1); opens '(trim(...' (depth 1 -> 2); 'exists (' opens depth 3
  ...
  1381:            )) or exists (
                   ^^-- closes 'exists' (depth 3 -> 2) and closes '(trim(...' (depth 2 -> 1);
                        STILL AT DEPTH 1 INSIDE OUTER '(' #1 FROM LINE 1364!
                        'or exists (' opens depth 2
  ...
  1389:            ));
                   ^^-- closes 'exists' (depth 2 -> 1) and closes OUTER '(' #1 FROM LINE 1364 (depth 1 -> 0)!
  ```
  - The `or exists (...)` on line `1381` is **NOT** a top-level `OR` — it is inside the outer `(` opened on line `1364` and closed on line `1389`.
  - Every preceding predicate (`hcar.cust_account_id`, `hcar.cust_acct_site_id`, `hr.relationship_id = hoc.party_relationship_id(+)`, `hp.person_first_name`, `hp.person_last_name`, `hoc.job_title`, `hoc.department`) sits **outside** the `(` ... `or` ... `)` group, and `hoc` does not appear anywhere inside lines `1364–1389`.
  - **Why Kimi's synthetic probe raised `ORA-25556`:** Because Kimi misread line `1381`'s `))` as closing line `1364`'s `(`, Kimi tested a broken synthetic query with an **ungrouped** top-level `OR`, which pushed `hr.relationship_id = hoc.party_relationship_id(+)` into the left operand of `OR`!

- **Hard Live Proof on `DTRXI4` (`Oracle 19.32.0.0.0`, `APPS`, Read-Only `SELECT`):**
  Executing the **exact verbatim `ebs/03:1340-1389` query** (binding dummy `inp` columns in a `WITH inp AS (SELECT ... FROM dual)` CTE) directly against live `DTRXI4` (`19.32.0.0.0`) parsed and executed cleanly with **zero errors**:
  ```text
  "CUST_ACCOUNT_ROLE_ID","PARTY_ID","PRIMARY_FLAG"
  no rows selected
  ```
- **Verdict:** **`Blocker 1` is 100% false.** There is no `ORA-25556` compile error and no `AND`/`OR` precedence bypass in `ebs/03:1342-1389`. *(We can still add extra inner parentheses around the no-email `AND` branch purely for human readability when applying `v2.2` fixes, but `Blocker 1` must be withdrawn.)*

---

### `CH-KIMI-R3-02` — REFUTED ON PROVENANCE & DESTRUCTIVE FIX: `High 2` (`sql/02:75-85`) & `High 4` (`sql/02:51, 69`)

- **Kimi K3's Claim (`Kimi:102-125`):**
  - `High 2`: *"In v2 those current values could differ from the instance/OU that actually produced staging... **Lean fix:** Leave extracted-provenance columns null for legacy projects unless origin is independently proven. Require a successful full extraction before export..."*
  - `High 4`: *"The v2 unkeyed cache could contain whichever instance was refreshed last. Migration adds `db_link_name DEFAULT 'ADG'` to every existing row without refreshing its contents... **Lean fix:** Clear legacy cache rows during migration..."*

- **Hard Source Proof (`C:\Dev\Gravity-Apex\sql\*.sql` — All `26` Deployed Phase 1 SQL Files):**
  1. **`v2` was NEVER deployed to `APEXQ_AWS`.** Live `APEXQ_AWS` is still running **Phase 1** (`C:\Dev\Gravity-Apex\sql\*.sql`).
  2. A full case-insensitive scan of all **`26`** Phase 1 SQL files in `C:\Dev\Gravity-Apex\sql\*.sql` proves:
     - **`@adg` occurrences:** **`520`** (`473` attached to object names + `47` standalone mentions).
     - **`@tms` occurrences:** **`0`**.
     - **`tms_dtrxi4` occurrences:** **`0`**.
  3. In every deployed Phase 1 version (`C:\Dev\Gravity-Apex\sql\02_xxcr_packages.sql:50-51, 606-861`, `11_xxcr_wave4_low_fixes.sql:432-684`, `13_xxcr_wave4_reapply.sql:203-458`), **`refresh_ou_cache`, `refresh_ebs_ref_lovs`, `extract_project_data`, and `catchup_project_data` took ZERO DB-link parameter** and queried `apps.*@adg` exclusively.
  4. Therefore, `100%` of pre-upgrade rows on `APEXQ_AWS` — Projects `1`, `41`, `63` (all `db_link_name = 'ADG'`), `XXCR_STG_*`, `XXCR_EBS_OU_CACHE` (`51` rows), and `XXCR_EBS_REF_LOVS` (`4,183` rows) — are **provably from `ADG` (`PTRXI`)**. It was physically impossible for an unkeyed Phase 1 cache refresh or extract to have queried `TTRXI` or `DTRXI4`.
- **Why `High 2`'s Fix Would Cause Harm:**
  - Leaving legacy `ADG` projects blocked until a fresh full extraction would needlessly wipe out completed Phase 1 deduplication and cleansing work across `4,455` customers on live Projects `1` (`2,129` customers) and `63` (`2,320` customers).
- **Proposed `v2.2` Resolution:**
  - Keep the one-time `ADG` backfill (tightened to `status not in ('DRAFT','EXTRACTING','CATCHING_UP','EXTRACT_ERROR')` so interrupted extracts stay blocked) AND add `last_validate_at = null` on that one-time backfill so legacy projects re-validate once under `v2.2` rules before `CUTOVER`.
  - Withdraw `High 2` (blocking existing `ADG` projects until fresh re-extract) and `High 4` (clearing provably-`ADG` legacy caches).

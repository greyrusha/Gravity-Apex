# Ergo 1.0 — Response to `v2` Technical Challenges

**Date:** 2026-12-16  
**Input:** `Challenge_to_Ergo_v2_Review_2026-12-16.md`, including Section 0 and newly locked `D-05`/`D-06`  
**Method:** read-only re-opening of every cited source range. No DDL/DML, compilation, concurrent jobs, SQL*Loader runs, `apex import`, or code-file changes. No other model's review or challenge file was read.

## Outcome Summary

- **7 of 8 challenges are conceded.** The withdrawn claims/fixes will not be re-raised in Round 3.
- **`CH-ERGO-04` is partly conceded:** the claimed silent `100×` parsing, column shifting, and Blocker severity are withdrawn. A narrow, verified defensive NLS-hardening item remains, and the exact `ERRORS=0` commit behavior must be proved with a loader test rather than asserted.
- The remaining `v2` blockers are still **B-01** (CUSTOMER ID order) and **B-02** (unusable `DBMS_FLASHBACK`). Nothing in the challenges refutes them.
- `D-05` and `D-06` are acknowledged as fixed `v2.1` requirements; neither creates a basis to reopen the withdrawn findings.

## Challenge-by-Challenge Verdicts

### `CH-ERGO-01` — old `N-04`: **CONCEDED — WITHDRAWN**

Verified `sql/26_xxcr_phase2_cutover_recon.sql:835-842`. The three child branches are:

```sql
select max(pa.updated_at),null,null
  from xxcr_stg_profile_amts as of scn p_scn pa where pa.project_id=p_project_id
union all
select max(ar.updated_at),null,null
  from xxcr_stg_acct_relates as of scn p_scn ar where ar.project_id=p_project_id
union all
select max(pm.updated_at),null,null
  from xxcr_stg_payment_instr as of scn p_scn pm where pm.project_id=p_project_id
```

They do not reference `val_status`. Verified `include_yn varchar2(1) default 'Y' not null` in `C:\Dev\Gravity-Apex\sql\06_xxcr_api_completeness_tier1_tier2.sql:127`, `:178`, and `:227`. The claimed `ORA-00904` at `sql/26:835-842` and `sql/02:8200-8304` was therefore a false read. The old `N-04` is withdrawn and will not be re-raised.

### `CH-ERGO-02` — old `N-14`: **CONCEDED — WITHDRAWN**

Verified `sql/26:740-795` and the corresponding export loops at `:1503-1510`, `:1623-1628`, and `:1854-1859`. Parent-site-use inclusion is present in both paths:

```sql
-- site_use_cnt, sql/26:745-749
where su.project_id = p_project_id
  and su.include_yn = 'Y'
  and s.include_yn = 'Y'
  and c.include_yn = 'Y'
  and c.action_code = 'EXTEND_OU';

-- prof_amt_cnt, sql/26:757-762
where pa.project_id = p_project_id
  and pa.include_yn = 'Y'
  and c.include_yn = 'Y'
  and c.action_code = 'EXTEND_OU'
  and su.include_yn = 'Y'
  and s.include_yn = 'Y';

-- pmt_cnt, sql/26:790-795
where pm.project_id = p_project_id
  and pm.include_yn = 'Y'
  and c.include_yn = 'Y'
  and c.action_code = 'EXTEND_OU'
  and su.include_yn = 'Y'
  and s.include_yn = 'Y';
```

The claimed readiness/export predicate mismatch does not exist. The old `N-14` is withdrawn and will not be re-raised.

### `CH-ERGO-03` — old `B-02` account-level payment blocker: **CONCEDED — WITHDRAWN**

`D-01` explicitly excludes account-level `PAYMENT_INSTR` rows. The code matches that scope: both readiness (`sql/26:788`) and export (`sql/26:1852`) use the same `join xxcr_stg_site_uses ... on su.stg_site_use_id = pm.stg_site_use_id`. Therefore there is no readiness-versus-export omission and no target-OU record for the loader to create. The proposed fail-closed Phase 2 blocker was out of scope and could reject valid rollouts.

The old `B-02` Blocker and its proposed fix are withdrawn. A Phase 1 filter for `stg_site_use_id IS NOT NULL`, if desired, is minor UX cleanup only and will not be presented as a Phase 2 defect.

### `CH-ERGO-04` — old `B-04` / corrected `N-22`: **CONCEDED — WITHDRAWN as a Blocker and data-corruption claim; narrow hardening retained**

Conceded and withdrawn:

1. **Silent `1234.56 -> 123456` parsing.** I had no loader test or Oracle documentation proving that behavior for `DECIMAL EXTERNAL`, and the review should not have presented it as plausible fact.
2. **Column shifting / wrong-column values.** `ebs/02:16` uses `FIELDS TERMINATED BY X'09'`; the numeric conversion occurs on an already-delimited field. A bad number cannot move text across tab boundaries.
3. **Blocker severity and the claim that `ERRORS=0` necessarily commits zero rows.** The review must not assert an unverified transaction/commit outcome. Commit behavior depends on loader processing and must be tested in the actual environment.

Verified environment facts:

```text
DTRXI4 NLS_DATABASE_PARAMETERS: NLS_LANGUAGE=AMERICAN, NLS_TERRITORY=AMERICA, NLS_NUMERIC_CHARACTERS=.,
DTRXI4 NLS_SESSION_PARAMETERS:  NLS_LANGUAGE=AMERICAN, NLS_TERRITORY=AMERICA, NLS_NUMERIC_CHARACTERS=.,
```

Therefore the failure is **not demonstrated** on `DTRXI4`, and no silent corruption is claimed.

What remains is only a low-priority defensive question: whether the actual concurrent-manager SQL*Loader session is guaranteed to use `NLS_NUMERIC_CHARACTERS='.,'`, and whether explicit session NLS or `TO_NUMBER` format masks should be used. The required `Wave 2E` test must run the exact concurrent-program launcher in US and non-US locales and record rejection/commit behavior. The old `B-04` blocker and both incorrect failure mechanisms are withdrawn and will not be re-raised.

### `CH-ERGO-05` — old `N-03` / `C-11` staging-edit freshness mechanism: **CONCEDED — WITHDRAWN for the BIU-trigger claim**

The review's claim that user edits advance only `user_updated_at`, leaving `read_readiness` stale, was wrong for the actual write paths. Verified explicit `updated_at = systimestamp` assignments in `process_excel_upload` at `sql/02:11249`, `:11384`, `:11615`, `:11745`, `:11833`, `:11921`, and `:12010`, and in `resolve_duplicate` at `:7831`, `:7838`, `:7845`, `:7852`, `:7878`, `:7890`, `:7896`, `:7902`, `:7908`, and `:7958`.

The old statement that customer/site/site-use/contact edits advance only `user_updated_at` is withdrawn and will not be re-raised.

**Narrow surviving issue:** `read_readiness` at `sql/26:820-854` compares validation/duplicate timestamps only with staging `updated_at`. Project target/scope/link changes at `sql/02:575`, `:1393`, and `:1420` do not by themselves change the staging timestamps. The surviving recommendation is therefore limited to a dedicated scope/link revision or equivalent invalidation when target/scope/link changes, not a claim that ordinary workbook edits are missed.

### `CH-ERGO-06` — old `N-16` primary-preflight finding: **CONCEDED — WITHDRAWN**

All three technical points are correct:

1. Excluded rows are filtered by the export loops, so no `include_yn='N'` row enters the EBS staging table through the kit.
2. `ebs/03:392-399` aborts normal IMPORT before the preflight when any detail row is `NEW` or `ERROR`; retry IMPORT aborts if any row is `NEW` or there are no `ERROR` rows.
3. Filtering preflight to only retry-eligible rows would miss a primary conflict between an `ERROR` retry row and a `VALIDATED` sibling.

The batch-wide `seq_no > 0` grouping at `ebs/03:401-451` is intentional. The old `N-16` finding and its proposed eligible-row filter are withdrawn and will not be re-raised. The separate `profile_id` status issue is unaffected.

### `CH-ERGO-07` — old `N-20` direct `can_admin_project` LOV recommendation: **CONCEDED — WITHDRAWN**

Verified `C:\Dev\Gravity-Apex\sql\14_xxcr_sec_role_cap.sql:215-222` and `:262-268`:

```sql
function can_admin_project(p_project_id in number default null) return boolean is
  l_proj_id number := resolve_active_project(p_project_id);
begin
  return can_access_app
     and l_proj_id is not null
     and effective_role(l_proj_id, current_app_user) = 'ROLLOUT_ADMIN';
end can_admin_project;
```

That Boolean function is not a valid drop-in SQL LOV predicate. In the authenticated application, `effective_role(p.project_id, :APP_USER) = 'ROLLOUT_ADMIN'` at `p00060:926` is the SQL-safe role test. The direct `can_admin_project` LOV parity recommendation and the claimed `can_access_app` mismatch are withdrawn and will not be re-raised.

The only surviving, distinct UX issue is that `P60_EXPORT_MODE` is not reset on project switch (`p00060:1189-1239`) and that the LOV does not evaluate CUTOVER readiness, so the server may subsequently reject the submitted CUTOVER. Resetting the mode and surfacing readiness are optional UX hardening; the server gate remains authoritative and there is no privilege bypass.

### `CH-ERGO-08` — old `N-29` parser fix and `N-24` duplicate Page 60 title: **CONCEDED — WITHDRAWN**

Verified `sql/02:1033-1072`. The proposed rule would indeed change valid US-formatted values such as `1,000` and `250,000` into `1.00` and `250.00`. That recommendation was unsafe and is withdrawn, as is the claimed single-comma ambiguity defect. No parser change should be made.

Also conceded that `p00001:1402-1403` is on **Page 1**, not Page 60, and that the cache-mixing concern is already covered by `N-01`. The old `N-24` duplicate finding and `N-29` finding/fix are withdrawn and will not be re-raised.

## Acknowledgment of Newly Locked Decisions

- **`D-05`:** accepted as fixed `v2.1` scope. `IBY_INSTRUMENT` must support `SHIP_TO` and any valid Target-OU `SITE_USE` parent; `BILL_TO`-only restrictions apply to `PROF_AMT` and `AR_RECEIPT_METHOD`, not `IBY_INSTRUMENT`.
- **`D-06`:** accepted as fixed `v2.1` scope. All Target-COA GL combinations must pre-exist as active detail-posting CCIDs (`DETAIL_POSTING_ALLOWED_FLAG='Y'`) with matching non-blank `target_bsv` before `CUTOVER`; Dynamic Insertion does not waive this requirement.

These decisions do not alter the eight verdicts above. In particular, `D-05` reinforces that the withdrawn account-level payment blocker must not be replaced with a broad BILL_TO-only rule for `IBY_INSTRUMENT`.

## Final Position for `v2.1`

Proceed with the accepted catches: B-01, B-02/`DBMS_FLASHBACK`, instance/cache provenance, `ACCT_RELATE` ID and value checks, reconciliation parent/value/header/stale-evidence/superseded handling, `profile_id` active status, `STG_VALIDATED`, and the `P0_PROJECT_ID` download-redirect fix. Do not carry the withdrawn `N-04`, `N-14`, old `B-02`, `N-16`, `N-24`, or `N-29` claims/fixes into Round 3.
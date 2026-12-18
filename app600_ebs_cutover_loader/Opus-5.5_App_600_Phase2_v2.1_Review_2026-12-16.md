# Opus 5.5 — App 600 Phase 2 `v2.1` Independent Review (Round 3)

**Date:** 2026-12-16 · **Reviewer:** Claude Opus 5.5 (`claude-opus-5-5`) · **Mode:** read-only, adversarial · **Brief:** `Model_Review_Brief_v2.1_2026-12-16.md`

---

## 1. Audit Metadata & SHA-256 Verification

**All 31 SHA-256 digests and line counts match brief §2 exactly** (`sha256sum` + `wc -l` on disk: 31 OK, 0 mismatch). That includes `sql/26_xxcr_phase2_cutover_recon.sql` at 2,800 lines, `a2134fe4…0aec0e26`.

**How each file was read:**

| Files | How read |
|---|---|
| `ebs/03` (2,095) | In full |
| `ebs/00` (240) | In full |
| `ebs/02` (141) | All numeric field clauses |
| `sql/26` (2,800) | Deploy blocks 1–337 in full; readiness, snapshot, export, download and reconcile 780–2800 in full; the remaining export sections (CONTACT / ACCT_RELATE / PAYMENT_INSTR) skimmed |
| `sql/02` (13,872) | Targeted: lines 1–120 (idempotent DDL), 620–870 (link helpers, `update_project_db_link`, OU cache), 1060–1135 (`ensure_ebs_caches`), 5200–5490 (`run_extract_job`, `prepare_and_start_extract_job`, `start_extract_job`), 6290–6340 (IBY extract), 9110–9480 (D-06 VAL-306, VAL-309/310/311), and the closing assertion |
| `p00060` | All processes (1189–1410) and the recon filter |
| `p00001` | Cascading-LOV items, cache refresh, extract and catch-up processes |
| `p00005` | All processes and the OU LOV |
| 17 `lov-ebs-*.apx` | All 17: link filter present on each; ORDER_TYPE, RECEIPT_METHOD and TAX_CODE are also OU-filtered; WAREHOUSE is not (by design, L-5) |
| Unchanged files (`ebs/01`, `ebs/04`, `p00000`, `p00010`, `navigation-menu`) | Not re-read beyond what cross-references needed |

**Own prior files read:**
- `Opus-5.5_App_600_Phase2_v2_Review_2026-12-16.md`
- `Opus-5.5_v2_Challenge_Response_2026-12-16.md`

**Not read:** no other model's file (Round 1, 2 or 3 review, challenge, or consolidated plan).

**Read-only DB queries executed** (SQLcl saved connection `APEXQ_AWS`, every statement a `SELECT`):
1. **`global_name@adg`:** returned `PTRXI`. `all_objects@adg` shows no `XXCR_EBS_CUST_LOAD_STG` yet, so it isn't deployed.
2. **The `reconcile_batch` header-authentication shape over `@ADG`:** a `WITH batch_rows` CTE referenced twice with `HAVING count(*)=1`, run once as written and once with a forced `/*+ materialize */`, against `apps.fnd_application@adg`. Both returned 156 rows in under 0.6 s. There's no ORA-16000 on the standby.
3. **D-06 layout check:** for every chart of accounts used by an OU in `XXCR_EBS_OU_CACHE`, `fnd_id_flex_segments@adg` shows 9 enabled segments in `SEGMENT1..SEGMENT9` order (0 exceptions). So the positional `segment1..segment9 = w.seg1..seg9` comparison in `sql/02:9150-9158` is safe for PTRXI today.
4. **Staged credit amounts with more than 10 decimals** (`XXCR_STG_PROFILE_AMTS`, `XXCR_STG_SITE_USES`): 0 and 0.
5. **Dictionary:**
   - `XXCR_PROJECTS.DB_LINK_NAME` is NOT NULL, default `'ADG'`.
   - No foreign keys reference `XXCR_EBS_OU_CACHE`, so the `cascade drop index` PK swap can't silently drop an FK.
   - `XXCR_EBS_REF_LOVS_UK1` is a unique function-based index, not a constraint, so the `drop index` in `sql/02:40` works.

**Nothing written:** no DDL, DML, compilation, concurrent request, `sqlldr` or `apex import` was run, and no code file was modified.

---

## 2. Overall `v2.1` Verdict: **GO FOR TTRXI DRESS REHEARSAL**

- **Every Round 2 Blocker and High is closed in code** (B-1, B-2, H-1, H-2, and CH-OPUS-02/L-1 as agreed).
- **Both Medium items are closed:**
  - **M-1:** the caches are keyed by link, refreshed in an autonomous transaction, and every LOV filters by link.
  - **M-2:** changing the link resets validation freshness and is blocked while staged data exists; readiness also requires `extracted_db_link_name` / `extracted_src_org_id`.
- **The `DBMS_FLASHBACK` replacement is correct.**
  - `generate_export_batch` begins a serializable autonomous transaction before its first read, so the readiness counts, the `FOR UPDATE NOWAIT` project row and every staging cursor read from a single snapshot.
  - Commits that land after the snapshot raise ORA-08177 on the locked rows and surface as `-20609`, which is fail-closed.
  - Page reads use a separate `READ ONLY` autonomous transaction.
  - No grants are needed. I found no path where the export can include data newer than its freshness check.
- **No new Blocker or High found.**
- **One Medium:** a latent numeric-format regression in `ebs/02` (N-1). It fails closed at load time, but should be fixed before or during the dress rehearsal.
- **Four Lows:** deploy exit-status hygiene, a stranded-row edge in the HEADER retry machine, dependent-package validity after deploy, and a related-account status check. None blocks a TTRXI rehearsal.

---

## 3. Round 2 Closure Audit (only `PARTIALLY CLOSED` / `STILL BROKEN`)

| R2 ID | Status | Evidence | Residual gap |
|---|---|---|---|
| **L-2** (deploy scripts must stop on failure) | **PARTIALLY CLOSED** | `sql/26:16` and `ebs/03:3` now have `whenever sqlerror exit sql.sqlcode rollback`. `sql/02` has none (only `set define off` at line 1). Its closing assertion (`sql/02:13858-13872`) raises -20999, but SQL*Plus/SQLcl then continue and exit 0 | A pipeline running `sql/02` can't detect a failed DDL block (lines 10–88) or a compile failure. See also N-2 on the `sql.sqlcode` exit status |
| **L-4** (`primary_flag='N'`-only site-use groups silently auto-promoted) | **PARTIALLY CLOSED** | `ebs/03:779-808` now blocks a secondary when a batch `'Y'` sibling exists and no EBS primary exists. `ebs/03:1063` still creates `'N'` when the batch has no `'Y'` row and the target has no live primary. Recon (`sql/26:2503-2506`) now compares the flag in both directions, so a TCA-promoted row (expected `'N'`, live `'Y'`) shows as `VALUE_MISMATCH` | The divergence is visible now, but `DELTA_RETRY` loops on it (`SKIPPED_EXISTS` → mismatch again). Lean fix: in `check_site_use_primary`, IMPORT mode, when `l_conflicts=0` and `l_batch_primary=0` and `r.primary_flag='N'`, fail with "No primary exists for this site-use code; mark one row primary". Or accept TCA's promotion by exporting the expectation as `'Y'` |

**Verified closed in code** (not listed further): B-1, B-2, H-1, H-2, M-1, M-2, L-1/CH-OPUS-02, L-3, L-5, L-6, plus the D-05 / D-06 claims.

| Item | Evidence |
|---|---|
| B-1 | No `dbms_flashback` / `as of scn` remains in `sql/26` |
| B-2 | `ebs/03:546-547` |
| H-1 | `ebs/03:485`, `ebs/03:1693` |
| H-2 | 6-argument call `ebs/03:1634-1641`; existing-row path `ebs/03:1590-1612`; recon `sql/26:2514-2521` |
| M-1 | `sql/02:1095-1132`, `5240-5241`; 17 LOVs |
| M-2 | `sql/02:696-713`, `5347-5356`; `sql/26:805-809` |
| L-1/CH-OPUS-02 | `ebs/03:415-425`, `2027-2040` |
| L-3 | `sql/26:2582-2608` |
| L-5 | `ebs/03:894-905` |
| L-6 | `p00001:702` |
| D-05 / D-06 | `ebs/03:1124-1127`, `1773-1783`; `sql/02:6320-6327`, `9146-9148`; `sql/26:291-303`, `2447-2453` |

---

## 4. New `v2.1` Findings (ranked)

### N-1 [Medium] `ebs/02` `TO_NUMBER` format allows only 10 decimal places, and nothing upstream rounds
- **Where:**
  - `ebs/02:101-105, 116, 137`: all six fields use `TO_NUMBER(:x, '9999999999999999999999999999D9999999999', 'NLS_NUMERIC_CHARACTERS=''.,''')`, which allows 28 integer and 10 decimal digits.
  - `sql/26:476-482`: `fmt_num` writes `to_char(p_val,'TM9',…)`, i.e. full precision.
  - `sql/02:1237-1276`: `parse_num_clean` does `to_number(...)` with no `round`.
- **Mechanism:**
  - `.xlsx` cells store IEEE doubles. Any limit produced by a formula, paste or currency conversion arrives through `APEX_DATA_PARSER` as, for example, `15000.000000000002`.
  - It is stored unrounded in `tgt_overall_credit_limit`, exported in full by `TM9`, and then fails `TO_NUMBER` with ORA-01722 (more decimals than the format mask).
  - SQL\*Loader writes that PROF_AMT row to `.bad`. The importer's HEADER count check (`ebs/03:405-410`) then rejects the whole batch.
  - In v2 the plain `DECIMAL EXTERNAL` accepted any precision, so this is a v2.1 regression.
  - It fails closed, but it stops a CUTOVER at the loader with an opaque `.bad` row.
  - Live today: 0 staged amounts exceed 10 decimals, so it is latent.
- **Lean fix (pick one, no design change):**
  1. Round on upload: `round(l_val, 2)` for credit and amount fields in `process_excel_upload`, and `round(order_of_pref)`. Add a VAL check for more than 2 decimals.
  2. Or export `fmt_num(round(x, 2))` for p83–p87 and p98. Recon `expected_*` must use the same rounded value.
  3. Or widen the mask's decimal part, e.g. `'FM99999999999999999999D999999999999999999'`. Least preferred, because it hides the noise.

### N-2 [Low] `whenever sqlerror exit sql.sqlcode` can return exit status 0 for a real failure
- **Where:** `ebs/00:4`, `ebs/03:3`, `sql/26:16`. `sql/02` has no `whenever` at all (L-2 above).
- **Mechanism:**
  - On Linux and Unix the process exit status is `sqlcode mod 256`.
  - Any ORA error that is a multiple of 256 therefore exits 0, which a deploy pipeline or a `$?` check reads as success. Plausible examples during deploy: ORA-01536 (space quota exceeded, 1536 = 6×256), ORA-01024, ORA-02560.
  - The `ebs/*` scripts run on the EBS app tier, where this applies.
- **Fix:** `whenever sqlerror exit failure rollback` in all four scripts, with `sql/02` added. The ORA text still appears in the log.

### N-3 [Low] HEADER retry machine: rows left `VALIDATED` by an interrupted IMPORT are stranded while any row is `ERROR`
- **Where:**
  - `ebs/03:323-324`: `retry_status='ERROR'`, `new_status=null` for IMPORT Y.
  - `ebs/03:419-424`: normal IMPORT requires 0 ERROR rows.
  - `ebs/03:1921`: the cursor only selects `retry_status` / `new_status`.
- **Mechanism:**
  - Suppose an IMPORT request dies mid-run (node restart, or a fatal error at `ebs/03:2064-2073`). The rows already processed keep `LOADED`, `SKIPPED_EXISTS` or `ERROR`, the rest stay `VALIDATED`, and the HEADER stays `VALIDATED`.
  - Normal IMPORT is now refused while any `ERROR` row exists. IMPORT Retry=Y processes only `ERROR` rows.
  - So the remaining `VALIDATED` rows run only after every `ERROR` row is fixed in EBS. If one row can only be resolved by exclusion, which needs a new batch, the stranded rows can never be imported from this batch.
  - In a normal (uninterrupted) run, every `VALIDATED` row is processed, so this needs a crash.
- **Lean fix:** for `IMPORT` with Retry=Y, set `new_status := 'VALIDATED'`, so a retry also resumes unprocessed validated rows. The parent checks (`parent_row`) already keep ordering safe. Add a README line for the crash case.

### N-4 [Low] `sql/02` doesn't recompile or verify the dependent packages it invalidates
- **Where:** `sql/02:90` (spec `create or replace`) and the closing assertion `sql/02:13858-13872`, which checks only `user_errors` for `XXCR_SECURITY_PKG` / `XXCR_ROLLOUT_PKG`.
- **Mechanism:**
  - The new spec (`active_project_db_link`, `ensure_ebs_caches`, `prepare_and_start_extract_job`, `refresh_val_rollup(p_stamp_validated_yn)` …) invalidates `XXCR_AI_PKG` and, on re-deploys, `XXCR_CUTOVER_PKG`, which calls `xxcr_rollout_pkg.ebs_instance_code` at `sql/26:2569`.
  - An invalid object with no `user_errors` row passes the assertion. The first page or job call then recompiles it inside a user request, or fails with ORA-04068/04063. This is exactly the review-#4 B2 incident pattern.
- **Fix:** after the body, add `alter package xxcr_ai_pkg compile body;` plus the same for `xxcr_cutover_pkg` when it exists, and assert `user_objects.status='VALID'` for all `XXCR%` packages.

### N-5 [Low] `ACCT_RELATE` accepts an inactive related or parent-less account
- **Where:** `ebs/03:1561-1572`. `account_id()` matches `hz_cust_accounts.account_number` with no `status='A'`.
- **Mechanism:** a relationship to an inactive account (or, on the parent-less path, from one) passes VALIDATE. In IMPORT it either gets created, or fails late in the TCA API depending on TCA's own validation. This is inconsistent with `customer_row`, which requires `hca.status='A'`.
- **Fix:** add `and hca.status='A'` with a clear message.

---

## 5. Top 5 Live `TTRXI` Dress-Rehearsal Tests (Wave 2E)

1. **Deploy gate and dependents (L-2, N-2, N-4)**
   - Deploy `sql/02` then `sql/26` on APEXQ_AWS with `whenever sqlerror exit failure rollback`.
   - Assert every `XXCR%` package is `VALID`, including `XXCR_AI_PKG` and `XXCR_CUTOVER_PKG`. Check that the `RECON_DIAGNOSTIC` / `UNCONFIRMED_MATCH` constraint swap ran, and that Page 60 renders for a TTRXI project.
   - On TTRXI, run `ebs/00` → `ebs/04` and check `$?` after each.
2. **Snapshot isolation under concurrency (the `DBMS_FLASHBACK` replacement)**
   - Start a DRY_RUN export, and during it commit an Excel upload on the same project. Expect either the pre-upload snapshot with readiness consistent with it, or `-20609` and a clean retry.
   - Click Generate twice at the same moment: one batch plus one `-20609`.
   - Run a reconcile while a `DELTA_RETRY` for the same parent is generating: `-20609` or a wait, never a half-written batch.
   - Check the 120-field, LF-only file and that `sha256sum` equals `file_sha256`.
3. **Numeric wire contract (N-1)**
   - Upload an `.xlsx` whose credit limit is a formula result such as `=15000*1.1` (gives `16500.000000000002`), plus EU-format entries.
   - Generate DRY_RUN, run `XXCR_EBS_CUST_LOAD_LDR`, and expect 0 `.bad` rows and identical values in `XXCR_EBS_CUST_LOAD_STG`.
4. **One-of-everything round trip, VALIDATE → IMPORT → Reconcile = 100% `VERIFIED_IN_EBS`**
   - CUSTOMER with distinct account and party IDs; REUSE_PARTY_SITE; NEW_ADDRESS (one matching an existing address, one new).
   - Primary BILL_TO plus a secondary BILL_TO placed *before* it in `seq_no`; SHIP_TO with a bill-to location.
   - An `IBY_INSTRUMENT` on a SHIP_TO (D-05) and one on a BILL_TO; an AR receipt method that is primary in the source.
   - PROF_AMT in two currencies; ACCT_RELATE (reciprocal); CONTACT NEW_PERSON with no email, then replay the file. The replay must give 0 duplicates.
   - A site-use group with only `'N'` rows and no target primary, to observe L-4.
5. **HEADER state machine and retry**
   - A failed VALIDATE sets HEADER `ERROR`; both IMPORT modes must refuse.
   - VALIDATE Retry=Y clean → `VALIDATED`.
   - IMPORT with one forced GL failure → HEADER stays `VALIDATED`, retcode 1 → IMPORT Retry=Y.
   - Cancel an IMPORT request mid-run, then try IMPORT Retry=Y to observe N-3.
   - VALIDATE on a fully `LOADED` batch keeps `LOADED`.
   - `DELTA_RETRY` from Page 60 for the parent with full ancestor closure, then reconcile the child: `RECONCILED_OK`.

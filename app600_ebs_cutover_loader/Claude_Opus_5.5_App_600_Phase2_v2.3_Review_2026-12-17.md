# App 600 Phase 1 Overlay & Phase 2 EBS Cutover Loader — `v2.3` Independent Review (Round 5)

**Reviewer:** Claude Opus 5.5 (`claude-opus-5-5`)
**Date:** 2026-12-17
**Scope:** the 35 technical deliverables in §2 of `Model_Review_Brief_v2.3_2026-12-17.md`, plus parent-repo context where needed.
**Independence:** No other model's review file in this folder was opened, listed or searched. The only file opened in the folder root was the brief.
**Mode:** Read-only. I made no code edits, ran no DDL or DML, compiled nothing, submitted no concurrent requests and ran no `apex import`.

---

## 1. Audit Metadata & SHA-256 Verification

### 1.1 Snapshot integrity: 35 / 35 MATCH

I computed `wc -l`, `wc -c` and `sha256sum` for all 35 files and diffed the output against the §2 table programmatically. **All 35 line counts, byte sizes and SHA-256 digests match exactly** (`diff` returned no differences).

| Check | Result |
|---|---|
| 35 files: lines / bytes / SHA-256 vs §2 | **35 / 35 identical** |
| Dual-tree parity, 27 `.apx` overlay files vs `applications/cust-rollout/cust-rollout/` (`cmp`) | **27 / 27 byte-identical** |
| `sql/02` and `sql/26` vs `C:\Dev\Gravity-Apex\sql\` (`cmp`) | **2 / 2 byte-identical** |
| Line endings | `sql/02` uses **CRLF**, all other SQL files use LF. This is harmless for SQLcl, but `git` warns `CRLF will be replaced by LF`, so a commit will change the `sql/02` hash. Record the post-commit hash as the baseline. |

### 1.2 Read-only DB queries executed (SQLcl, saved connection `APEXQ_AWS`, user `GL_ACCOUNTS`)

| # | Query (all `SELECT`) | Result / use in this review |
|---|---|---|
| Q1 | `all_db_links`; `global_name@tms / @tms_dtrxi4 / @adg` | `TMS`→`TTRXI` (APPS), `TMS_DTRXI4`→`DTRXI4` (APPS), `ADG`→`PTRXI` (**APPSREAD**). The `GLOBAL_NAME` prefixes match the loader allow-list in `ebs/03:371-376` and the reconcile check in `sql/26:2992-2997`. |
| Q2 | A `WITH` block referenced twice with an `EXISTS … HAVING` (the same shape as `reconcile_batch`, `sql/26:3000-3018`) over `@adg`, run both with the default plan and with `/*+ materialize */` | Both return correct rows. **No ORA-16000.** The reconcile CTE is safe on the ADG standby. |
| Q2 | `all_tables@adg` / `all_tab_columns@tms` for `BOLINF.XXCR_EBS_CUST_LOAD_STG` | PTRXI: 0 (not deployed, as stated). TTRXI: 127 columns. |
| Q3 | `user_tab_columns` for the 7 `XXCR_STG_*` tables; NLS character set locally and on TTRXI | Every exported `TGT_*`/key column has **byte semantics and a byte width no larger than the EBS staging column**. Local character set is AL32UTF8, EBS is UTF8, and `clean_field` strips non-BMP characters. **No SQL*Loader width rejects are possible**, which rules out that whole class of HEADER-count failures. |
| Q4 | `systimestamp` locally vs `sysdate@tms/@adg`; timing of one reconcile-style 16-ID `SITE_USE` chunk with scalar subqueries over `@adg` | All three clocks are UTC (no date-boundary skew in `start_date` filters). One chunk takes **0.18–0.66 s** (this measurement is used in M-01). |
| Q5 | `user_sys_privs@tms`; `all_tables/all_objects@tms_dtrxi4` | APPS holds `CREATE/ALTER/DROP ANY TABLE`, `CREATE ANY INDEX` and `CREATE ANY SYNONYM`, so the README's "install as APPS" path works. DTRXI4: staging table and package not deployed (0/0), as stated. |

---

## 2. Overall `v2.3` Verdict

> ## **GO FOR FULL-VOLUME TTRXI / DTRXI4 REHEARSAL & PROD PREP**: two High items must be fixed before the first PTRXI `CUTOVER`

- I found **no Blocker** for the rehearsal track. The EBS loader (`ebs/03`) holds up well under adversarial reading: create-only behavior, per-row savepoints, parent gating, rank-ordered IBY processing, primary-flag guards and full-equivalence `SKIPPED_EXISTS` all behave correctly. The `v2.3` constraint fix, the active-only extract filters, VAL-313/314, the Excel ping-pong fix and the ORA-20609/ORA-20618 guards are implemented as claimed.
- **H-01** and **H-02** do not affect TTRXI/DTRXI4 rehearsals. They do break the **Production remediation path**:
  - **H-01:** a PTRXI `DELTA_RETRY` becomes unreachable after any post-cutover re-validation.
  - **H-02:** the Page 60 Download button can silently generate a new batch that supersedes an in-flight `CUTOVER`.
  
  Both should be fixed (each is a small change) and rehearsed on TTRXI with a simulated partial failure before go-live.

| Severity | Count | IDs |
|---|---:|---|
| Blocker | 0 | — |
| High | 2 | H-01, H-02 |
| Medium | 3 | M-01, M-02, M-03 |
| Low | 5 | L-01 … L-05 |

---

## 3. `v2.3` Fix Verification (§5A)

| # | Claimed `v2.3` fix | Evidence (`file:line`) | Status |
|---|---|---|---|
| A1 | `'VALIDATING'` added to `XXCR_EBS_CUST_STG_CK1` | `ebs/01:164-166` (create); `ebs/01:175-201` (idempotent drop/re-add when `search_condition_vc` lacks `'VALIDATING'`); `ebs/01:294-305` (post-DDL assertion); used by `ebs/03:2232-2241` | **VERIFIED** |
| A2 | Active-only extract, catch-up and enrich | `extract_project_data` STEP 0 `sql/02:2737-2761` (`su/cas/hps/ca/hp` + BILL_TO lineage `status='A'`), STEP 3 BILL_TO lineage + site profile `sql/02:3241-3255`, STEP 4 role/relationship/person/contact-point `sql/02:3541-3561` incl. `hr` date-effectivity; `catchup_project_data` STEP 0 `sql/02:4136-4158`, site uses `4807-4819`, contacts `5116-5134`; `enrich_project_api_data` STEP A `sql/02:6092-6100` | **VERIFIED.** STEP 3's main `hcsua/hcasa` join does not repeat `status='A'`, but its ID list comes only from the active-filtered STEP 0, so this is acceptable. |
| A3a | VAL-313 (100-ID chunked Target-OU conflict + footprint) | `sql/02:10512-10769`. 313-A inactive target site (ERROR), 313-B existing site use on the same party site (ERROR), 313-C conflicting active primary (ERROR), 313-D footprint (WARNING). Chunk size `10547`. | **VERIFIED.** Post-cutover side effect: see **H-01**. |
| A3b | VAL-314 (100-ID chunked active source entity lineage) | `sql/02:10771-11300`. CUSTOMER `~10838-10930`, SITE (reuse party site + source account site) `10982-11105`, SITE_USE `11107-11195`, CONTACT/REUSE_PERSON `~11200-11290` | **VERIFIED** |
| A3c | VAL-203 parent-site `include_yn='Y'` joins | `sql/02:9648-9672` (`s.include_yn`, `c.include_yn`, `bt_s.include_yn`) | **VERIFIED.** VAL-203 is still only a WARNING, see **L-03**. |
| A4a | Tab 1 accepts `EXTEND_OU` and `SKIP`; blocks `NEW_ACCT`/invalid values | `sql/02:13581-13591`, action derivation `13610-13615` | **VERIFIED.** UX nuance in **L-01**. |
| A4b | `is_cust/site/site_use_excluded` + `clamp_auto_excluded_child` on Tabs 2–7 | Defined `sql/02:13249-13308`; used at `13705-13710` (Sites), `13887-13891` (Site Uses), `14163-14167` (Contacts), `14299-14303` (Multi-Curr), `14399-14403` (Acct Relates, both sides), `14498-14502` (Payment Instr) | **VERIFIED** |
| A4c | `CASCADE_EXCLUDE` / `CASCADE_RESTORE` deltas on all 6 child tables | Restore `sql/02:7186-7446` (SITE, SITE_USE, CONTACT, MULTI_CURR, ACCT_RELATES, PAYMENT_INSTR); exclude `7448-7640`. Each delta `insert` uses the same predicate as its `update` and runs before it. | **VERIFIED** |
| A4d | Integer ID formatting (no thousands commas) | Dup-review sheet writes `Dup_ID`, `Cand_Stg_ID`, `Surv_Stg_ID` with style 6 (`sql/02:15070-15081`). The `#,##0` style 5 is used only for amounts. | **VERIFIED** |
| A4e | Dynamic 1,000-customer sync vs background dup scan | `start_or_run_dup_scan` `sql/02:8829-8962` (threshold `8837`, SYNC `8871-8889`, scheduler job `8921-8933`); `run_dup_scan_job` `8753-8827`; status text `8672-8751`; Page 40 `p00040:1090-1095` | **VERIFIED.** The threshold covers only Page 40, see **M-01**. |
| A5a | `probe_target_ou_footprint` (autonomous) in `readiness_summary_text` | `sql/26:1118-1230`, rendered `1261-1285` | **VERIFIED** |
| A5b | ORA-20609 non-empty Target-OU guard; `DELTA_RETRY` exempt | `sql/26:1523-1549` (`if l_mode in ('DRY_RUN','CUTOVER')`); probe failure is also fail-closed at `1534-1539` | **VERIFIED** |
| A5c | ORA-20618 stale/superseded download guard | `sql/26:2644-2654` | **VERIFIED.** Undermined by the auto-generate in **H-02**. |
| A5d | New `DRY_RUN` supersedes prior unreconciled `DRY_RUN`s | `sql/26:1716-1731` (`status='EXPORTED' and last_recon_at is null`) | **VERIFIED** |
| A6a | `p00060` switch, footprint readout, stale protection | Switch `p00060:1014-1043`; passed at `1448`, `1495`; reset at `1291`, `1452`, `1500`; stale exclusion `1316-1353`, `1470-1487` | **VERIFIED.** Behavioural hazard: see **H-02**. |
| A6b | `p00001` instance column, pull-data default, refresh-by-link | `p00001:84-92`, `1535-1561`, `1608-1625` | **VERIFIED** |
| A6c | 17 IGs with Cell Selection + Copy, read-only (D-02) | `copyToClipboard: true` count: p10=8, p80=3, p60=2, p1/p40/p50/p90=1 each, **17 in total** (e.g. `p00050:84-87`) | **VERIFIED** |
| A6d | `p00090` About/Help refreshed to `v2.3` (VAL-313/314, Target-OU gate, dynamic dup scan, 6-step workflow) | VAL-313/314 rows are at `p00090:~1081`. Step 6 still says **"4-Step Cutover & Verification Sequence"** (`p00090:872`). The page never mentions the **"Confirm Export into Non-Empty Target OU"** switch or ORA-20609, and does not explain the **1,000-customer sync/background** threshold. `p00090:874` says Excel upload "marks older batches SUPERSEDED", but the code marks them **STALE**. | **PARTIALLY CLOSED** (doc-only, see **L-05**) |

---

## 4. New or Remaining Findings

### H-01 (High): Any post-cutover re-validation makes the PTRXI `DELTA_RETRY` path unreachable (VAL-313 deadlock)

**Where:** `sql/02:10696-10738` (VAL-313-B/C ERRORs), `sql/02:10742-10766` (313-D WARNING), `sql/26:1024` and `1018-1033` (`ready_cutover_yn` requires `val_err_cnt=0` and fresh validation), `sql/26:1600` and `1691-1698` (every PTRXI `DELTA_RETRY` sets `l_requires_cutover` and enforces readiness), `sql/26:2389-2401` (retry must contain every failed row), `sql/02:14629-14630` (every Excel upload runs `find_duplicates` + `validate_project`), `sql/02:8873-8874` and `8780-8783` (every dup scan re-validates).

**Mechanism:**
1. A full-volume `CUTOVER` on PTRXI imports thousands of rows and a few fail: an invalid salesrep, an inactive receipt method, an IBY rank conflict, a CCID typo.
2. The documented remediation (help text at `p00090:868`) is to fix the failed data in Excel, then generate a `DELTA_RETRY`.
3. The Excel upload calls `validate_project`. VAL-313 now sees every site use the `CUTOVER` just created in the Target OU. For each one, **313-B raises an ERROR**: "already has a BILL_TO site use on this exact Party Site". Every loaded primary also raises **313-C**, and every customer raises **313-D**. `validate_project` has no batch lineage awareness (`grep export_lines` in `sql/02` finds 0 hits).
4. `val_err_cnt > 0` sets `ready_cutover_yn='N'`, so `generate_export_batch('DELTA_RETRY')` raises **ORA-20603** on PTRXI.
5. The suggested fix for 313-B is "Include = N on the site use". Excluding a loaded BILL_TO cascades to its `PROF_AMT` and `PAYMENT_INSTR` children (`sql/02:7476-7640`), so the failed child row can no longer be exported and the generator raises **ORA-20604** "Retry cannot include all failed rows" (`sql/26:2399-2401`). This deadlocks the `PROF_AMT`, `PAYMENT_INSTR` and `CONTACT` failures under loaded parents, which are exactly the paths Batch #7 did not exercise.
6. VAL-314 makes it worse: a source-OU site use or party site that the business end-dates after go-live (normal in an OU migration) also becomes a VAL-314 ERROR.

A retry without any staging edit still works, because validation stays fresh and the old 0-error result stands. Any data fix, however, triggers the deadlock.

**Lean fix (inside D-01 to D-06):** make VAL-313-B/C/D and VAL-314 lineage-aware. In `validate_project`, collect the `stg_row_id`s that are `VERIFIED_IN_EBS` (or have `ebs_stg_status in ('LOADED','SKIPPED_EXISTS')`) in any non-`SUPERSEDED` `CUTOVER`/`DELTA_RETRY` batch of the project with the same `tgt_org_id`, and skip those IDs in the 313/314 loops. Alternatively, compute `read_readiness.val_err_cnt` for `DELTA_RETRY` only over the retry subject rows and their ancestors. Either way, about 20 lines.

### H-02 (High): Page 60 "2. Download .dat File" silently generates a new batch, and a new `CUTOVER` supersedes in-flight batches, so they can never be reconciled or retried

**Where:** `p00060:1457-1509` (`PREPARE_DOWNLOAD_DAT` calls `generate_export_batch` when the selected batch is null, `SUPERSEDED`, or "stale" (never reconciled and its snapshot revision differs)); `sql/26:1701-1715` (`CUTOVER` sets **every** non-superseded `CUTOVER`/`DELTA_RETRY` of the project to `SUPERSEDED`, whatever its download or import state); `sql/26:2975-2977` (`reconcile_batch` rejects `SUPERSEDED` with ORA-20622); `sql/26:1569-1574` (`DELTA_RETRY` rejects a superseded parent); `sql/02:8653-8657` and `14623` (every dup scan and Excel upload bumps `snapshot_revision`).

**Failure scenarios:**
- **Stale after export:** Admin A generates `CUTOVER` #20, downloads it, and the EBS operator starts VALIDATE and IMPORT on PTRXI. Meanwhile a data steward runs "Scan for Duplicates" or uploads Excel, which bumps the revision. #20 is now "stale" because it is unreconciled with an old revision. On the next Page 60 render, #20 is dropped from the default selection (`p00060:1341-1358`). The admin clicks **2. Download .dat File** to re-fetch the file, and the page **generates #21 as a `CUTOVER`**, which supersedes #20 while #20 is mid-import. #20 can then never be reconciled (ORA-20622) or used as a retry parent.
- **Concurrent operators:** two admins work Page 60 in parallel. The project row `for update nowait` only serializes the two generations; it does not protect a batch that has already been handed to EBS.
- **Weak mitigation:** ORA-20609 helps only while the Target OU is empty. Most real target OUs already have a footprint (Batch #7 did), so operators must switch "Confirm Non-Empty Target OU" on for every `CUTOVER`. The switch stays `Y` in session state if a generation fails, and it also applies to the Download-triggered generation.

**Lean fix:**
- `PREPARE_DOWNLOAD_DAT` must **never generate**. Raise "Generate a batch first" instead.
- In `generate_export_batch('CUTOVER')`, refuse (new ORA-206xx) to supersede a `CUTOVER`/`DELTA_RETRY` that has a `DOWNLOAD_CUTOVER_DAT` audit row and is not `RECONCILED_OK`, unless the caller passes an explicit admin override.
- Optionally allow `reconcile_batch` on `SUPERSEDED` batches. It is read-only evidence and should never be blocked.

### M-01 (Medium): Full-volume remote work still runs synchronously inside APEX requests (the 1,000 threshold covers only Page 40)

**Where:**
- Page 50 **REVALIDATE** calls `validate_project` inline (`p00050:543-544`).
- Every Excel upload runs `find_duplicates` and `validate_project` inline (`sql/02:14629-14630`).
- `reconcile_batch` verifies in **16-ID** chunks (`sql/26:2715`, `2859`), with 7 correlated scalar subqueries over the link for each `SITE_USE` (`sql/26:2805-2812`).
- Every Page 60 render calls `readiness_summary_text`, which runs the remote footprint probe in 200-ID chunks (`sql/26:1134`, `1261-1271`; `p00060:1361`).

**Mechanism:**
- **Measured (Q4):** one 16-ID `SITE_USE` chunk over `@adg` takes 0.18–0.66 s. A 10,000-row batch needs about 625 remote chunks, or **2–7 minutes** in one APEX POST, plus the per-type `PROF_AMT`, `CONTACT` and IBY chunks.
- **Estimated:** `validate_project` makes several hundred 100-ID round trips for VAL-313/314 at 5–10k customers, and holds `xxcr_projects FOR UPDATE` for the whole call (`sql/02:9539`), so every other project action queues behind it.
- **Risk:** behind ORDS and an AWS load balancer, a request that runs past the idle timeout loses the response while the DB session keeps running. Users then retry, and the retry queues on the same project lock.

**Lean fix:**
- Reuse the `start_or_run_dup_scan` background pattern for REVALIDATE and for the post-upload validation when the customer count exceeds 1,000.
- Raise the reconcile chunk to 100 IDs, consistent with VAL-313/314. The `odcinumberlist` bind list needs 100 positional binds or a `TABLE(:ids)` collection.

### M-02 (Medium): Every `sql/26` redeploy mutates staging for all projects and hard-depends on every EBS link

**Where:** `sql/26:233-347`.

**Mechanism:**
- On every redeploy, for every project that has profile amounts or eligible payment instruments, the block runs remote-correlated deletes and updates over that project's link and commits.
- **Link dependency:** if any one link is unreachable, the whole deploy aborts under `whenever sqlerror exit failure rollback`. For example, `TMS_DTRXI4` is down during its monthly clone refresh. During the PTRXI cutover window this blocks a hotfix of `XXCR_CUTOVER_PKG` because of an unrelated rehearsal project.
- **Silent scope change:** for the in-flight PTRXI project, the block deletes `IBY_INSTRUMENT` staging rows whose source assignment has ended since extraction (`sql/26:319-333`). It bumps `xxcr_projects.updated_at` but **not** `snapshot_revision`, and logs no `xxcr_xls_deltas` row. Readiness goes stale, which is fail-closed, but the included scope changes without an audit trail.

**Lean fix:**
- Move the one-time v2.1 cleanup out of the idempotent deploy path: guard it with a "done" marker table or flag, or limit it to `status not in ('CUTOVER_DONE', …)`.
- Wrap each project's iteration in `begin … exception when others then dbms_output.put_line(…) end`, so an unreachable link skips that project instead of failing the deploy.

### M-03 (Medium): A VALIDATE abort strands `HEADER='VALIDATING'`; the IMPORT message is misleading

**Where:** `ebs/03:2232-2241` (`VALIDATING` committed upfront); `ebs/03:2058-2070` (`for update nowait` / "disappeared" `fail` raised **outside** the per-row handler); `ebs/03:2288-2297` (`main` rolls back, but the committed `VALIDATING` stays); `ebs/03:432-435` (IMPORT then demands "a clean VALIDATE").

**Mechanism:** any non-row-level failure after line 2240 leaves `VALIDATING` in place, for example a row lock held by a DBA query session or an ORA-01555 on a long VALIDATE. The batch is recoverable by re-running VALIDATE. However, App 600 reconciliation and the run card do not show the `VALIDATING` state. At full volume, a VALIDATE running for many minutes makes this more likely.

**Lean fix:** in `main`'s `when others` handler, run an autonomous `update … set load_status='ERROR' where seq_no=0 and load_status='VALIDATING'`. Also surface the header status in the Page 60 run card or summary.

### L-01 (Low): A Tab 1 `ACTION_CODE` edit is silently ignored when Include stays `Y`

`sql/02:13581-13615`. A user who types `SKIP` in the Action column but leaves Include=`Y` gets no delta, no error and no exclusion, because the action is derived only from Include. Either log a `WARNING` delta ("Action is derived from Include; set Include = N to skip") or treat `SKIP` as Include=`N`.

### L-02 (Low): Excel allows a 60-byte site-use tax reference; the loader rejects anything over 50 bytes

The Tab 3 column `SITE_TAX_REF_ABN` maps to `TGT_TAX_REFERENCE varchar2(60 byte)` (Q3). `ebs/03:902-904` fails any value over 50 bytes, and `HZ_CUST_SITE_USES_ALL.TAX_REFERENCE` is 50 bytes. No App-side check exists (`grep lengthb(...tgt_tax_reference)` finds 0 hits). The result is a deterministic EBS VALIDATE `ERROR`, which blocks a clean-VALIDATE gate for the whole batch. Add a `lengthb > 50` check to `validate_site_use_row` or to a VAL-3xx rule.

### L-03 (Low): VAL-203 is a WARNING, but the loader hard-fails the same condition

`sql/02:9654` (WARNING) vs `ebs/03:997-1031`: a non-BILL_TO row whose `bill_to_location_code` resolves neither in EBS nor in the batch always ends in `ERROR`. An acknowledged VAL-203 therefore guarantees a VALIDATE failure. Raise it to ERROR, or clear `tgt_bill_to_location_code` on export when the BILL_TO is excluded.

### L-04 (Low): `NEW_PERSON` re-matching for mobile or fax numbers longer than 40 bytes

`ebs/03:1388-1392` writes values over 40 bytes to `raw_phone_number`. TCA then parses them, so on retry the equivalence probe (`ebs/03:1529-1556`) compares the parsed `phone_number` and may not match, which risks a duplicate person. This applies only to `NEW_PERSON` (rare under D-01), so it is low impact. Compare against `raw_phone_number` as well.

### L-05 (Low, documentation): `p00090` is not fully refreshed to v2.3

See A6d:
- The page says "4-Step", not 6-step.
- It never mentions the Non-Empty Target-OU switch, ORA-20609, or the 1,000-customer background threshold.
- It describes "SUPERSEDED" where the code applies a "STALE / download-blocked" state.
- It presents "fix in Excel → DELTA_RETRY" as the standard path, which runs straight into H-01 on PTRXI.

---

## 5. Top 5 Full-Volume `TTRXI` / `DTRXI4` Rehearsal Tests (paths not covered by the 31-row Batch #7)

1. **Partial failure, Excel fix, PTRXI-style `DELTA_RETRY` (proves the H-01 fix).** On TTRXI, export a full-volume `DRY_RUN` with 3–5 seeded failures: one `PROF_AMT` with a disabled currency, one AR receipt method that is inactive in the Target OU, one IBY rank conflict, and one `CONTACT` `REUSE_PERSON` whose relationship is end-dated after export. IMPORT, then reconcile to `RECONCILED_PARTIAL`. Fix the data via Excel, re-validate, then generate a `DELTA_RETRY`. Assert that:
   - (a) validation stays at 0 ERRORs for already-loaded rows;
   - (b) the retry contains only the failed rows plus their ancestors;
   - (c) `VALIDATE` and `IMPORT` with `Retry=N` converge to `RECONCILED_OK`;
   - (d) ancestors come back `SKIPPED_EXISTS`, then `VERIFIED_IN_EBS`.
   
   Temporarily lift the PTRXI readiness gate in a test build to simulate it.
2. **More than 1,000 customers end to end with timing.** Use the largest real OU (≥5k customers, ≥10k site uses). Measure the extract, the dup scan in background mode, Page 50 REVALIDATE, an Excel upload of an edited workbook, export generation (CLOB size, `converttoblob`), `sqlldr` load, VALIDATE and IMPORT elapsed time, and Page 60 reconcile through the real ORDS/ALB path. Record any request that runs past the load-balancer idle timeout (M-01).
3. **Concurrent operators and supersede safety (H-02).** Run two admin sessions. Session A generates and downloads `CUTOVER`/`DRY_RUN` #N and starts EBS VALIDATE and IMPORT. Session B runs a dup scan (which bumps the revision), then clicks "2. Download .dat File". Assert that no new batch is generated, #N stays reconcilable, and the `DBMS_LOCK` returns status 1 for a second `XXCR_EBS_CUST_ROLLOUT_IMP` request while the FND incompatibility queues it.
4. **`CONTACT` / `ACCT_RELATE` / `PAYMENT_INSTR` matrix with retry idempotency.** Cover:
   - `REUSE_PERSON` with responsibilities, both new and already present;
   - primary-contact conflicts at the target site;
   - reciprocal `ACCT_RELATE` where the reverse relationship already exists;
   - AR receipt method primary vs non-primary on a BILL_TO;
   - IBY `BANKACCOUNT` and `CREDITCARD` ranks 1..3 with rank 1 forced to fail.
   
   Run IMPORT, re-run IMPORT with `Retry=Y`, then re-import the same batch (header `LOADED`, VALIDATE resets). Assert zero duplicate roles, responsibilities, relationships or assignments, and that ranks 2–3 are held until rank 1 loads (`ebs/03:1953-1970`).
5. **DTRXI4 switchover and stale-clone edge cases.** Point a project at `TMS_DTRXI4` and verify the following:
   - (a) The HEADER `action_mode=DTRXI4` matches `GLOBAL_NAME`.
   - (b) A `CUTOVER` export is refused and `DRY_RUN` IMPORT works.
   - (c) Reconcile a batch, refresh or simulate the monthly clone, and reconcile again: expect ORA-20626 (staging wiped). Document "reconcile before refresh".
   - (d) Redeploy `sql/26` while the DTRXI4 link is down (M-02).
   - (e) A BILL_TO in a Target OU where `AUTO_SITE_NUMBERING='Y'`: confirm that the staged `location` is honored and the reconciled location matches.

---

### Appendix: areas checked with no finding

- **EBS loader concurrency and ordering:** `DBMS_LOCK` plus per-row `FOR UPDATE NOWAIT` (`ebs/03:2217-2229`, `2058-2070`). `SITE_USE` runs BILL_TO first and primaries first (`2136-2137`), consistent with the generator (`sql/26:1951-1953`). PAYMENT_INSTR rank ordering (`2138-2142`) and the IMPORT-time auto-promotion guard (`852-857`) are correct.
- **Reconcile chunk boundaries:** parents are flushed before children because CUSTOMER/SITE/SITE_USE ordering plus the type-change flush (`sql/26:2713`, `3054-3056`) means `verified_parent_index` always sees verified parents.
- **Wire contract:** 120 fields with 119 tabs (`sql/26:544-616`, `647-833`). `fmt_num` is locale-independent. Column byte widths are all within the EBS staging limits (Q3).
- **Deploy privileges:** `ebs/01` DDL and `bolinf.apps_ddl` grant routing work as APPS on TTRXI (Q5).
- **Reconcile CTE over ADG:** no ORA-16000 with either the default or the materialized plan (Q2).

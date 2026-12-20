# App 600 v2.7 · Round 6 challenge response

**19 December 2026 · Astra**  
I accept all proposed severity reductions and withdraw the extra approval, schema and browser coordination proposals. Four challenges are conceded in full. Three rebuttals concern the completeness of two proposed guards and the classification of the product filter. **F01 Part 1 and F03 remain blockers on v2.7.** This response evaluates the v2.8 plan. It does not certify an implementation.

I rechecked commit `e4d3f7738d604006ba839638e533102535eb7803`, all 35 manifest entries and all 29 parent copies. The original review remains unchanged. Fresh SQLcl checks used SELECT only on APEXQ_AWS (GL_ACCOUNTS, QTRXAPX). Concurrent sequences below are source traces. No jobs, workbook uploads, browser actions, imports or EBS writes were run.

Line references use `R` for `sql/02_xxcr_packages.sql`, `C` for `sql/26_xxcr_phase2_cutover_recon.sql`, `E` for `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql`, and `P0` and `P1` for `apexlang/cust-rollout/pages/p00000-global-page.apx` and `p00001-home.apx`. R5 refers to `GPT-6_v2.3_Challenge_Response_2026-12-17.md`.

## CH-ASTRA-R6-01 · F01 Part 2

**CONCEDED — WITHDRAWN**

Allow an authorized full reload to replace staging with zero matches. I originally focused on the loss of prior work when the advertised filter failed. P1:1698–1707 passes the discard choice, R:5926–35 protects saved work, and R:5951–66 commits the new scope before starting the job. Retaining old rows after a valid empty result would misrepresent that scope. Keep R:3118–38’s empty-result path.

Retain **Blocker** for Part 1 only. Recognize `.*` before wildcard expansion and skip interior whitespace-only tokens. Test a valid zero-match filter independently of the all-products case.

## CH-ASTRA-R6-02 · F02 Part 2 and F05

**CONCEDED — WITHDRAWN**

F02 becomes **Medium**. F05 stays **High**. I withdraw the recipient reapproval request. No recipient snapshot or new Finance workflow is needed under D-04 and D-09. Keep the reversal refresh, effective donor in field 18, active same-party check and one active point per normalized purpose/address.

The original review’s line 159 counted only **included Project 1** new addresses. I checked the broader assertion directly this time.

| Project | All sites | NEW_ADDRESS, all | NEW_ADDRESS, included | REUSE_PARTY_SITE |
|---|---:|---:|---:|---:|
| 1 | 8,050 | 0 | 0 | 8,050 |
| 81 | 8 | 0 | 0 | 8 |

Those counts lower immediate exposure. The earlier 5,550 duplicate groups were TTRXI-wide, not a count of affected project sites. E:675–82 and the live staging columns cover three purposes, TX-CUS-INV, TX-CUS-STM and TX-EXL-STMT. The two additional purposes in the challenge are outside this baseline.

**One donor edge remains.** Choose B as survivor when B already has NEW_ADDRESS and no reuse ID. R:9858–61 then gives A a null reuse ID, yet R:9882–84 copies B’s emails. C:1915 falls back to A’s original site in field 18. A reversal-only refresh misses this forward path. Populate the display from the same effective donor as field 18 on both transitions, including a null donor. Test with distinct A and B recipients.

## CH-ASTRA-R6-03 · F04 Part 2

**CONCEDED — WITHDRAWN**

Keep the 20 `EXPECTED_*` fields confirmed by live metadata and R5:5–9. I withdraw the additional column and reconciliation requirement. E:307,1152–66,1229–53,1328–41 maps checking on creation and rejects a supplied mismatch on an existing BILL_TO profile. C:3150–54,3171–79 routes ERROR to EBS_ERROR and selects only loaded or skipped matches for live verification. My counterexample depended on a subsequent independent change. C:3001–12 does not attest to later checking changes, which falls outside the agreed reconciliation scope.

Retain **High** for Part 1. Reject non-null changes to checking or hold on non-BILL_TO rows before applying the row. Preserve a clean no-change workbook round trip and field 80/81 positions.

## CH-ASTRA-R6-04 · F06

**REBUTTED — WITH PROOF**

I accept **Low** and withdraw cross-request ID comparisons. I dispute the claim that a maximum reconciliation timestamp alone gives an atomic guarantee. It covers the original sequential example.

- R:10286 and R:12790 lock the project using `select * into l_proj from xxcr_projects where project_id = p_project_id for update;`
- C:3061–63 locks a different row. C:3079–81 reads the project without a lock.

```sql
      from xxcr_export_batches b
     where b.batch_id=p_batch_id
       for update;
```

- R:11427–40 opens the lineage cursor using `and l.recon_status = 'VERIFIED_IN_EBS'`. Validation stamps completion later at R:12498 → R:10245–49 with `l_val_ts := systimestamp;` and `set last_validate_at = l_val_ts,`.

**Counterexample.** Validation opens the cursor before a use is verified. Reconciliation then stamps `b.last_recon_at=systimestamp,` and commits (C:3234,3239). Validation finishes later using its earlier lineage and retains VAL-313. The proposed maximum is now *older* than last_validate_at. With no subsequent edits, R:12836–40 skips revalidation and R:12871–95 can exclude the verified use.

**Lean correction.** Keep the maximum for completed runs. Serialize reconciliation with validation and exclusion on the existing project row, taking project before batch as in C:1511–16,1590–94. Resolve the project first and recheck batch ownership under lock. Fetch the maximum into a local variable before the PL/SQL condition, preserving R:11424–60’s optional-table installation handling. No new table or browser state. Test both commit orders.

## CH-ASTRA-R6-05 · F08 and the FIX-02 matrix

**REBUTTED — WITH PROOF**

F08 alone is **Low, PARTIALLY CLOSED**. I withdraw High for the badge. The original matrix row at review line 198 covered F01 as well as F08. Calling the entire v2.7 change cosmetic would hide a selection defect.

| Live filter input | Normalized expression | Matches 4010 | Matches 5010 |
|---|---|---:|---:|
| `.*` | `^\..*$` | No | No |
| `^.*$` | `^.*$` | Yes | Yes |
| `4%, ,5%` | `^4.*$` | Yes | No |
| `4%,5%` | `^(4.*\|5.*)$` | Yes | Yes |

R:3041 requires `having sum(aer_cnt) > 0`. Keep **BROKEN** for the F01 selection path until fixed. The 15-position bind lists remain verified.

R:2954 and R:4379 use `case when x.other_cnt = 0 then 'AERIALS_ONLY' else 'SHARED' end`. The blanket claim that duplicate detection never reads scope is inaccurate. R:8578 reads `when upper(nvl(c.scope_class, '~')) like '%TEREX IC%'`, and R:8654–55 filters on that indicator. This concerns the customer suffix. I found no cutover dependency on the site-use badge itself.

A one-way SHARED upgrade misses the reverse order. A SHARED ship-to can seed a bill-to at R:3111. If its own activity is AERIALS_ONLY, R:3097’s `if not l_seen_su.exists(l_uid_key) then` prevents correction. Always prefer a use’s own class over dependency fallback, in both full extract and catch-up (R:4529–51). Refresh existing derived values while preserving the IC suffix. Test both orders and both class combinations.

## CH-ASTRA-R6-06 · F09, F10 and F19

**REBUTTED — WITH PROOF**

All three become **Low**. I withdraw the persistent claim table and cross-submit run-ID proposal. The proposed changes need two small qualifications.

**F09.** The state tests are R:968,974,980. Adding DISABLED there alone misses a caller that has already passed the check.

1. A releases the project lock at R:16838, `commit;`. Before A creates the job, B acquires the project row and passes R:16752, `assert_no_running_xls_import_job(p_project_id);`.
2. A creates the project-named job with R:16845, `enabled             => false,`. B reaches the separate cleanup query before A enables it.
3. R:16817 still says `and state not in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');`. R:16820 then calls `dbms_scheduler.drop_job(job_name => l_job, force => false);`. The duplicate path repeats this at R:18221,18275–78,18296–18312.

Exclude configuring jobs from **both** cleanup queries as well as treating DISABLED as busy. Fail a competing create cleanly without clearing the winning run’s progress (R:16871–74). Failed drops are swallowed at R:16863–69, so include a recovery check for an abandoned disabled job. No five-millisecond bound was measured.

**F10.** Accept the existing project lock before maker and warning selection and count only affected rows. A concurrent revalidation can replace IDs. Two approvers can also select the same earlier warning. R:12739 uses `where error_id = r.error_id;` and R:12747 writes `p_details    => 'Acked=' || p_acked_cnt || '; Skipped(Maker-Checker)=' || p_skipped_cnt`. This affects audit attribution and counts. Keep project, WARNING and open-ACK predicates on the update. C:957–65 still reads actual warnings.

**F19.** Accept two bounded retries on initial AJAX failure. A successful first idle response after fast completion never enters the error handler. P0:417 sets `wasRunning = true;` only on a running response. Reload is conditional on `if (wasRunning) {` at P0:436. Retain manual refresh for that case or seed the flag from an already-rendered busy state. No server data is lost.

## CH-ASTRA-R6-07 · F17

**CONCEDED — WITHDRAWN**

Accept **Low** under R5:19–21,44–58. The precedent concerned numeric Sheet 5 keys swapped between rows. This case concerns missing or nonnumeric keys on Tabs 1–4. Both are malformed workbook handling.

The gray cells are styled. R:13596 specifies font, fill and border. R:14045 emits `add_num('A' || l_rn, r.stg_site_use_id, 6);`. The generator emits no `sheetProtection` element, consistent with R5:44. The proposed server guard remains useful without requiring an unprotect step.

Log one ERROR and skip before the customer/account and site/reference fallbacks at R:15269–74,15434–39 and the null-ID skips at R:15624,15905. R:15241 tests only A/B/D/F. An otherwise empty row carrying only an AX edit never reaches that guard. Include populated editable cells in row detection while ignoring genuinely empty rows. No new protection protocol.

## Accepted §1 fixes with remaining edges

**Yes.** In addition to the donor, timing, scope and parser cases above, the following details affect the proposed fixes.

- **F03.** C:2638–46,2660–80 does not declare or fetch `l_target_ebs_env` in get_batch_download. C:2723 belongs to reconcile_batch. Fetch the batch’s target alongside export_mode. Apply the unreconciled condition to both branches. Test PTRXI retry after unacknowledgement and a clone retry as a control.
- **F11.** Live INVALID_VALUE is 500 bytes. Each of TGT_ADDRESS1–4 allows 240 bytes. Concatenation can overflow, and truncation can hide a changed postcode. R:10297–98,12483–85 compares only the first 500 characters. Use a short digest of an unambiguous length-framed encoding of the ten physical fields, including nulls, with a byte-bounded human-readable preview. Keep the digest inside the stored value. Test identical long prefixes with different final fields. This is solely the existing VAL-401 address identity.
- **F13.** R:190,226,1721,1859,15488,16138 uses validate_site_row and validate_prof_amt_row. Pass the project through those signatures to all three lov_exists checks at R:1740,1743,1874. The proposed helper names do not occur in this package.
- **F14, F18.** Align the no-distinct-target warning at R:10421 as well as R:11544,11750,11754. At R:14984–86 restrict `N %` together with EXCL% and INCLUDED to inclusion columns. Otherwise `N anything` still disables checking in AX.
- **F15, F21.** Emit only nonempty decision ranges and their actual validation count when either entity group is absent (R:17400–02,17436–40). Move both the defined filter name at R:13547 and sheet filter at R:14566 to F32. Keep the guide text at R:14564 consistent with the new customer correction advice.

<details>
<summary>Five read-only SELECTs used for this response</summary>

```sql
select user,sys_context('USERENV','DB_NAME'),sys_context('USERENV','SERVICE_NAME') from dual;
select s.project_id,count(*) sites,count(case when s.address_mode='NEW_ADDRESS' then 1 end) new_all,count(case when s.address_mode='NEW_ADDRESS' and s.include_yn='Y' then 1 end) new_included,count(case when s.address_mode='REUSE_PARTY_SITE' then 1 end) reused,count(case when s.tgt_reuse_party_site_id is not null then 1 end) diverted from xxcr_stg_sites s where s.project_id in (1,81) group by s.project_id order by 1;
select c.table_name,c.column_name,c.data_type,c.data_length,c.char_used from user_tab_columns c where (c.table_name='XXCR_STG_SITES' and (c.column_name like 'SRC%EMAIL' or c.column_name like 'TGT_ADDRESS%')) or (c.table_name='XXCR_VAL_ERRORS' and c.column_name='INVALID_VALUE') or (c.table_name='XXCR_EXPORT_BATCHES' and c.column_name='LAST_RECON_AT') or (c.table_name='XXCR_PROJECTS' and c.column_name='LAST_VALIDATE_AT') order by 1,2;
select count(*) from user_tab_columns c where c.table_name='XXCR_EXPORT_LINES' and c.column_name like 'EXPECTED\_%' escape '\';
select x.filter_input,xxcr_rollout_pkg.normalize_product_line_filter(x.filter_input) pattern,case when regexp_like('4010',xxcr_rollout_pkg.normalize_product_line_filter(x.filter_input)) then 1 else 0 end matches_4010,case when regexp_like('5010',xxcr_rollout_pkg.normalize_product_line_filter(x.filter_input)) then 1 else 0 end matches_5010 from (select column_value filter_input from table(sys.odcivarchar2list('.*','^.*$','4%, ,5%','4%,5%'))) x;
```

</details>

## Final dispositions

| Challenge ID | Finding(s) | Verdict | Final Severity | Final v2.8 Scope |
|---|---|---|---|---|
| CH-ASTRA-R6-01 | F01 | CONCEDED — WITHDRAWN | Blocker, Part 1 only | Fix all-products and blank tokens. Permit legitimate empty reloads. |
| CH-ASTRA-R6-02 | F02, F05 | CONCEDED — WITHDRAWN | Medium, High respectively | Align display and field 18, verify donor and deduplicate. No recipient gate. |
| CH-ASTRA-R6-03 | F04 | CONCEDED — WITHDRAWN | High, Part 1 only | Reject non-BILL_TO flag edits. Retain 20 expected fields. |
| CH-ASTRA-R6-04 | F06 | REBUTTED — WITH PROOF | Low | Check latest reconciliation and serialize overlapping runs on the project. No UI ID list. |
| CH-ASTRA-R6-05 | F08 | REBUTTED — WITH PROOF | Low | Prefer own scope and refresh catch-up. Separate badge from F01 selection. |
| CH-ASTRA-R6-06 | F09, F10, F19 | REBUTTED — WITH PROOF | Low for all three | Protect setup from cleanup, lock and count real ACKs, retry initial failures. |
| CH-ASTRA-R6-07 | F17 | CONCEDED — WITHDRAWN | Low | Detect populated rows, report invalid keys and skip before fallback. |

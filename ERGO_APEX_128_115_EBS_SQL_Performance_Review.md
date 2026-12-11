# Oracle APEX Apps 128/115: EBS SQL & PL/SQL Performance Review

**Prepared:** 2026-12-06  
**Database connection:** `APEXQ_AWS` via SQLcl  
**Database:** `QTRXAPX`  
**Schema/APEX parsing schema:** `GL_ACCOUNTS`  
**EBS access:** database links, principally `ADG`  
**Application 115:** TMS GBS Control Tower  
**Application 128:** TMS GBS Control Tower — working copy for enhancements

---

## 1. Executive summary

The APEX applications are reachable and their primary local application packages compile successfully. The main performance opportunities are in the code that accesses Oracle EBS over database links.

The most important findings are:

1. **AP Trial Balance aggregates the entire `AP_PAYMENT_SCHEDULES_ALL` table** instead of restricting the due-date aggregation to relevant invoices.
2. **Inventory pending-transaction detail queries repeatedly build similar `WITH` blocks and use `MATERIALIZE` over `@ADG`.** This pattern is risky on Active Data Guard and should be replaced with literal period bounds and inline/direct access.
3. **Period Status builds a multi-source pending-transaction aggregate for all inventory organizations** before applying the selected ledger in the outer query.
4. **Several XLA candidate-event queries force `XLA_EVENTS_N3`**, but that index leads with `PROCESS_STATUS_CODE`, not the query's `APPLICATION_ID` or `EVENT_DATE`. It may be the wrong access path.
5. **AR reconciliation has a large multi-CTE query with three separate application/adjustment aggregation paths.** It may repeatedly evaluate a large intermediate result, depending on the distributed plan.
6. **Process Monitor reads Create Accounting request history without a default date boundary**, then ranks the rows to find recent executions.
7. Several local snapshot tables contain data but have no optimizer statistics.

No new indexes are required for these recommendations. The highest-value work is query restructuring, better selective predicates, safer access paths, and reuse of already-resolved context.

> **Important:** These findings come from static source review and verified remote index definitions. They are not yet validated by before/after execution timings of rewritten SQL. Treat them as prioritized tuning candidates, not guaranteed speed-ups.

---

## 2. Scope and what was checked

### Connection and application checks

- Connected successfully through the saved SQLcl connection `APEXQ_AWS`.
- Confirmed database `QTRXAPX`, session user `GL_ACCOUNTS`.
- Confirmed APEX release `26.2.0`.
- Confirmed application 115 has 33 pages; application 128 has 35 pages.
- Confirmed both applications parse as `GL_ACCOUNTS`.
- Confirmed application 128 adds:
  - Page 75: AI Token Usage Monitor.
  - Page 88: PDF Page Extraction POC.
- Tested `dual` access over public database links `ADG`, `TMS`, and `TMS_DTRXI4`; all were reachable.

### EBS-facing code reviewed

The main SQL/PLSQL source was extracted from:

- `XXME_DB_SOURCE_PKG`
- `XXME_DASHBOARD_PKG`
- `XXME_GL_SUMMARY_PKG`
- `XXME_GL_UNPOSTED_PKG`
- `XXME_AP_HOLDS_PKG`
- `XX_AP_TRIAL_BALANCE_PKG`
- `XXME_AP_AR_DETAIL_PKG`
- `XXME_AP_AR_KPI_PKG`
- `XXME_AR_UNAPPLIED_PKG`
- `XXME_AR_RECON_V2_PKG`
- `XXME_PERIOD_STATUS_PKG`
- `XXME_INV_PENDING_UI_PKG`
- `XXME_INV_PENDING_PERIOD_PKG`
- `XXME_INV_PENDING_DTL_V3_PKG`
- `XXME_INV_PENDING_REQ_DTL_PKG`
- `XXINV128_PERIOD_PENDING_PKG`
- `XXME_PROCESS_MONITOR_PKG`
- `XXME_SLA_SUMMARY_PKG`
- `XXME_SLA_ERROR_DRILL_PKG`
- `XXME_FA_CLOSE_PKG`
- `XXME_INV_RECON_PKG`
- `XXME_EXC_CACHE_PKG`

The review covered the package bodies behind the dashboard, GL readiness/unposted journals, AP/AR exception and snapshot pages, period status, inventory pending transactions, process monitoring, and inventory reconciliation.

### Limitations

- No APEX pages were clicked through and no APEX AJAX processes were invoked.
- No rewritten query was benchmarked against its original.
- No remote execution plans were captured.
- No DML, DDL, commits, or statistics gathering was performed.
- Live data-volume probes were planned but not completed before this document was generated. Do not interpret any volume example in this document as a fresh measurement.

---

## 3. Priority 1: AP Trial Balance payment-schedule aggregation

### Location

`XX_AP_TRIAL_BALANCE_PKG.POPULATE_SNAPSHOT`  
Extracted body source: lines 190–252 in `ebs_src_###OBJ_XX_AP_TRIAL_BALANCE_PKG_PACKAGE_BODY.sql`.

### Current pattern

The outer query is intended to return open AP/XLA balances for one ledger, company, and snapshot date, but it joins to this inline view:

```sql
(SELECT aps.invoice_id,
        MIN(aps.due_date) min_due_date,
        MAX(aps.due_date) max_due_date
 FROM   apps.ap_payment_schedules_all aps
 GROUP BY aps.invoice_id) aps_due
```

There is no invoice, ledger, organization, or date restriction inside this aggregation. `aps_due` can therefore scan and group payment schedules for every ledger and historical invoice before joining to the already filtered AP/XLA result.

The query also uses a `PUSH_PRED(aps_due)` hint. A hint alone does not ensure useful predicate pushing through a `GROUP BY`.

### Why this matters

Even if the final open-invoice set is modest, the database may have to:

- read a much larger schedule population;
- group it by `INVOICE_ID`;
- sort or hash a large intermediate result; and
- only then discard schedules that are not needed.

This is the first AP performance target because it combines a large shared EBS table with avoidable work.

### Recommended change

Create a clearly scoped `relevant_invoices` input containing only the invoices selected by the filtered AP/XLA branch. Join `AP_PAYMENT_SCHEDULES_ALL` to that input before grouping.

The intended logical shape is:

```sql
relevant_invoices AS (
    SELECT DISTINCT aia.invoice_id
    FROM   ...filtered XLA/AP branch...
), due_dates AS (
    SELECT aps.invoice_id,
           MIN(aps.due_date) min_due_date,
           MAX(aps.due_date) max_due_date
    FROM   relevant_invoices ri
    JOIN   apps.ap_payment_schedules_all aps
           ON aps.invoice_id = ri.invoice_id
    GROUP BY aps.invoice_id
)
SELECT ...
FROM   ...filtered AP/XLA branch...
LEFT JOIN due_dates aps_due
       ON aps_due.invoice_id = aia.invoice_id;
```

If the final AP result is small, also compare that approach with a selective per-invoice due-date lookup.

### Validation

Compare against the current query using:

- one representative ledger/company/date;
- elapsed time, at least three runs per version;
- consistent logical reads where accessible;
- returned row count;
- totals for open accounted and entered amounts;
- minimum and maximum due dates per invoice;
- an invoice that has no payment schedule, to verify outer-join semantics.

---

## 4. Priority 1: Inventory pending-transaction detail queries

### Locations

- `XXME_INV_PENDING_DTL_V3_PKG.GET_DETAILS`
- `XXME_INV_PENDING_PERIOD_PKG.GET_DETAILS`
- `XXME_INV_PENDING_REQ_DTL_PKG.GET_REQUIRED_DETAILS`

### Current pattern

These queries repeatedly construct calendar and uncosted-MMT CTEs along these lines:

```sql
cal AS (
    SELECT /*+ MATERIALIZE DRIVING_SITE(cp) */ ...
    FROM apps.gl_periods@ADG cp
    WHERE (:p_period_name IS NULL
           AND SYSDATE BETWEEN cp.start_date AND cp.end_date)
       OR cp.period_name = :p_period_name
),
uncosted_mmt AS (
    SELECT /*+ MATERIALIZE DRIVING_SITE(mmt)
               INDEX(mmt MTL_MATERIAL_TRANSACTIONS_N10) ... */
    ...
)
```

### Problems and risks

1. **`MATERIALIZE` over `@ADG` is risky.**  
   Temporary-table-style transformations over a read-only standby can fail or be slower than an equivalent inline/direct access path.

2. **The period is mandatory, but the SQL still uses an `IS NULL OR ...` pattern.**  
   The procedure validates that a period was supplied, then leaves a bind-driven optional predicate in the SQL. Literal period bounds are simpler and more predictable for the distributed optimizer.

3. **The same large SQL structure is rebuilt for different categories.**  
   In `XXME_INV_PENDING_PERIOD_PKG.GET_DETAILS`, all ten `UNION ALL` branches are built, and the selected transaction type is applied only in the outer query. The SQL is not structured to prune unwanted branches.

4. **Similar logic exists in multiple packages.**  
   `XXME_INV_PENDING_PERIOD_PKG`, `XXME_INV_PENDING_DTL_V3_PKG`, `XXME_INV_PENDING_REQ_DTL_PKG`, and `XXINV128_PERIOD_PENDING_PKG` overlap. This makes performance fixes easy to apply to one path but miss another.

### Recommended changes

#### A. Resolve period dates once in PL/SQL

`XXME_INV_PENDING_PERIOD_PKG.GET_SUMMARY` already demonstrates the preferred pattern: resolve the period once, then substitute literal boundaries into the heavy SQL. Apply the same approach to the detail procedures.

For example:

```sql
transaction_date >= DATE '2026-11-01'
AND transaction_date <  DATE '2026-12-01'
```

Do not interpolate user text directly; validate and convert the period to `DATE` first.

#### B. Remove the calendar CTE from each heavy branch

Use the resolved period start/end directly. This reduces repeated SQL and avoids a materialized calendar CTE.

#### C. Replace `uncosted_mmt` materialization with direct selective access

Access `MTL_MATERIAL_TRANSACTIONS` directly with:

- the organization filter;
- the literal transaction-date range;
- `COSTED_FLAG IN ('N','E')`; and
- the appropriate existing index path.

`MTL_MATERIAL_TRANSACTIONS_N10` was verified as `(COSTED_FLAG, TRANSACTION_GROUP_ID)`. Given the small uncosted population, this can be useful, but compare it with `N1`/`N5` for the specific org/date shape rather than forcing the same hint in every version.

#### D. Build only the requested categories

For a single-category request, construct only the matching branch. For totals, compare:

- one consolidated query; against
- the current separate category calls.

#### E. Consolidate the inventory implementations

`XXINV128_PERIOD_PENDING_PKG` has a cleaner canonical-event shape and can serve as a starting point. The goal should be one shared implementation for summary and detail rather than several independently maintained variants.

### Validation

- Test each transaction category independently.
- Test totals by resolution type.
- Confirm exactly the same transaction references are returned before and after the rewrite.
- Verify that shipping still returns one row per delivery/org.
- Verify that uncosted MMT rows are not duplicated or lost.
- Confirm no errors from the Active Data Guard temporary-table path.

---

## 5. Priority 1: Period Status pending aggregation scope

### Location

`XXME_PERIOD_STATUS_PKG.GET_INV_ORG_DETAILS`  
Extracted body source: lines 182–363 in `ebs_src_###OBJ_XXME_PERIOD_STATUS_PKG_PACKAGE_BODY.sql`.

### Current pattern

The query builds an inline pending transaction aggregate `p` by scanning:

- `MTL_MATERIAL_TRANSACTIONS_TEMP`
- `MTL_MATERIAL_TRANSACTIONS`
- `WIP_COST_TXN_INTERFACE`
- WSM split/merge and lot-move interfaces
- `CST_LC_ADJ_INTERFACE`
- shipping/WSH sources

It groups these by organization and transaction day. The selected ledger is applied in the outer query:

```sql
WHERE gl.ledger_id = :selected_ledger
```

The pending-transaction inline view is not explicitly restricted to the selected ledger's inventory organizations.

### Why this matters

Oracle may aggregate pending transactions for organizations outside the selected ledger before the outer query discards them. This increases:

- rows processed remotely;
- temporary aggregation work;
- sort/hash volume; and
- the chance of a poor distributed plan.

### Recommended change

1. Resolve the inventory organizations for the selected ledger once.
2. Feed that organization set into each pending-transaction branch.
3. Retain the transaction-date boundaries and all current status/eligibility predicates.
4. Join back to the selected organization set before the daily `GROUP BY`.

The intended direction is:

```sql
ledger_orgs AS (
    SELECT mp.organization_id
    FROM   ...
    WHERE  ledger_id = :selected_ledger
), pending AS (
    SELECT p.organization_id, TRUNC(p.transaction_date) d, COUNT(*) n
    FROM   ledger_orgs o
    JOIN   (...pending sources...) p
           ON p.organization_id = o.organization_id
    WHERE  ...
    GROUP BY p.organization_id, TRUNC(p.transaction_date)
)
```

### Validation

- Compare one ledger with a small organization set and one with a larger set.
- Confirm returned organization counts and pending totals are unchanged.
- Confirm the selected ledger only returns its own inventory organizations.

---

## 6. Priority 1: XLA hints and repeated candidate/evaluation passes

### Locations

- `XXME_DASHBOARD_PKG.GET_OVERVIEW_CARDS`
- `XXME_AP_AR_DETAIL_PKG.GET_SUMMARY`
- `XXME_SLA_SUMMARY_PKG.GET_SUMMARY`
- `XXME_SLA_ERROR_DRILL_PKG.GET_ERRORS` also deserves a separate plan check.

### Verified index facts

The following index columns were read from the EBS Data Guard instance:

| Table | Index | Leading columns |
|---|---|---|
| `XLA_EVENTS` | `XLA_EVENTS_N3` | `PROCESS_STATUS_CODE`, `EVENT_TYPE_CODE` |
| `XLA_EVENTS` | `XLA_EVENTS_U1` | `EVENT_ID`, `APPLICATION_ID` |
| `XLA_TRANSACTION_ENTITIES` | `XLA_TRANSACTION_ENTITIES_U1` | `ENTITY_ID`, `APPLICATION_ID` |
| `XLA_TRANSACTION_ENTITIES` | `XLA_TRANSACTION_ENTITIES_N1` | `LEDGER_ID`, `ENTITY_CODE`, ... |
| `XLA_AE_HEADERS` | `XLA_AE_HEADERS_N5` | `ACCOUNTING_DATE`, `LEDGER_ID`, `GL_TRANSFER_STATUS_CODE` |
| `XLA_AE_HEADERS` | `XLA_AE_HEADERS_N4` | `APPLICATION_ID`, `REQUEST_ID` |
| `XLA_AE_HEADERS` | `XLA_AE_HEADERS_U1` | `AE_HEADER_ID`, `APPLICATION_ID` |

### Concern with the event-branch hint

The candidate-event SQL commonly filters:

```sql
application_id = :app
AND event_date >= :start
AND event_date <  :end
AND process_status_code IN (...) 
```

but forces:

```sql
INDEX(xe XLA_EVENTS_N3)
```

`XLA_EVENTS_N3` does not lead with `APPLICATION_ID` or `EVENT_DATE`. If the process-status list is broad, Oracle can scan many index entries. The hint may be worse than a date/application-led plan.

`XLA_AE_HEADERS_N5`, by contrast, starts with accounting date and ledger, which aligns better with the header branch predicates.

### Recommendation

- Benchmark the event branch with:
  1. the existing `XLA_EVENTS_N3` hint;
  2. no index hint; and
  3. any existing application/event-date-led index found after a full `ALL_IND_COLUMNS@ADG` review.
- Retain `XLA_AE_HEADERS_N5` only if timing confirms it.
- Avoid replacing a questionable hint with another blanket hint without measuring.
- Check whether the candidate branch can be restructured to avoid reading `XLA_EVENTS` once for candidate IDs and again for evaluation.

The AP/AR/SLA packages currently:

1. find candidate events from `XLA_EVENTS` and/or `XLA_AE_HEADERS`;
2. de-duplicate candidate event IDs;
3. rejoin `XLA_EVENTS`, `XLA_TRANSACTION_ENTITIES`, and `XLA_AE_HEADERS` to evaluate all headers.

Some header re-evaluation is necessary for correct classification, but a single-pass or less repetitive design may be possible.

### Preserve semantics

- Keep `UNION ALL` where duplicate candidate sources matter, followed by the existing `DISTINCT`.
- Do not replace `UNION ALL` with `UNION` unless the result has been proven identical.
- Preserve event-versus-accounting-date classification behavior.
- Preserve all ledger filters in the entity/header joins.

---

## 7. Priority 2: AR reconciliation intermediate-set evaluation

### Location

`XXME_AR_RECON_V2_PKG.POPULATE_SNAPSHOT`  
Extracted body source: lines 188–405 in `ebs_src_###OBJ_XXME_AR_RECON_V2_PKG_PACKAGE_BODY.sql`.

### Current pattern

The query uses a large `WITH` structure:

- `params`
- `ledger_orgs`
- `bucket_lines`
- `open_sched`
- `open_trx`
- `receivable_dist`
- `selected`
- `target_app_after`
- `cm_source_app_after`
- `approved_adj_after`
- `calculated`

`selected` feeds multiple later branches. The two after-application CTEs access `AR_RECEIVABLE_APPLICATIONS_ALL` with different schedule-ID join columns, and `approved_adj_after` reads `AR_ADJUSTMENTS_ALL`.

### Risk

Depending on the distributed plan, `selected` or its expensive underlying open-schedule/receipt distribution work could be evaluated more than once.

This has **not** been proven by a runtime plan. It is a tuning candidate based on the query structure.

### Recommended change

- Determine whether the open-schedule and receivable-distribution intermediate sets are reused or recomputed.
- Test combining the two `AR_RECEIVABLE_APPLICATIONS_ALL` paths into fewer scans while preserving their different join semantics.
- Compare the cost of a single larger application aggregation with the two current CTEs.
- Do not introduce `MATERIALIZE` over ADG as a default fix; compare a set-based rewrite first.

The existing `AR_PAYMENT_SCHEDULES_N18` hint aligns with the verified index columns:

```text
GL_DATE_CLOSED, ORG_ID, CLASS, GL_DATE
```

That makes it a reasonable starting point, but it does not eliminate the need to test the rest of the plan.

### Validation

- Compare entered and accounted balances by payment schedule.
- Test invoices, debit memos, credit memos, and chargebacks.
- Test adjustments and applications after the as-of date.
- Confirm open/zero-balance filtering remains unchanged.
- Compare both row counts and summarized balances.

---

## 8. Priority 2: Process Monitor history bounding

### Location

`XXME_PROCESS_MONITOR_PKG.GET_CA_EXECUTIONS`

### Current pattern

The Create Accounting query reads completed concurrent requests, computes `ROW_NUMBER()` over the result, and then supports latest-only versus all-history views.

There is no default date boundary for the unscoped monitor. Even a latest-only request can process a large amount of concurrent-request history before ranking.

### Recommended change

- Add a default monitor window, such as 6 or 12 months.
- Apply the window before the analytic ranking.
- Keep an explicit “All history” option only if users truly need it.
- Follow the pattern already used in `GET_REVALUATIONS` and `GET_REVERSALS`, which use a six-month cutoff when no period is supplied.

### Additional page 70 concern

`EMIT_SUMMARY_JSON` calls the full pipelined functions to calculate summary information. The page region may call the same function again.

Check whether page load or AJAX causes duplicate EBS access. If it does, consider one shared result set/collection per refresh rather than one call for the report and another for the summary.

### Validation

- Compare latest-only and all-history modes.
- Confirm status/latest ranking is unchanged inside the chosen window.
- Measure the page region and summary AJAX path separately.

---

## 9. Repeated period lookup and validation round trips

### Locations

This pattern appears in several packages, including:

- `XXME_GL_SUMMARY_PKG`
- `XXME_GL_UNPOSTED_PKG`
- `XXME_AP_AR_DETAIL_PKG`
- `XXME_SLA_SUMMARY_PKG`

A common sequence is:

1. call `XXME_DB_SOURCE_PKG.PERIOD_COUNT`;
2. run another query to resolve period start/end dates; and
3. run the main query.

### Recommendation

Introduce one shared period-context function that returns:

- validation result;
- period name;
- start date;
- exclusive end date;
- and optionally application-specific bounds.

Resolve this once at the beginning of the page/request, then use the resulting literal dates in the main query.

`XXME_DASHBOARD_PKG` already resolves application period bounds in one initial aggregate query and is a better model.

### Benefit

This reduces network/database round trips and helps ensure that the heavy query sees the same literal bounds on every execution. It also removes the temptation to retain bind-driven optional predicates in the heavy SQL.

---

## 10. Local snapshot statistics and report SQL

The following tables contain rows, but `ALL_TABLES.LAST_ANALYZED` is NULL:

| Table | Actual rows observed |
|---|---:|
| `XX_AP_TRIAL_BALANCE_SNAP` | 59,103 |
| `XXME_AR_RECON_V2_SNAP` | 17,415 |
| `XXME_INV_RECON_ORG_SNAP` | 13,753 |
| `XXME_INV_RECON_ACCT_SNAP` | 3,995 |
| `XXME_AI_USAGE_LOG` | 16 |

These tables are queried by the AP/AR/inventory pages. Missing statistics can cause poor cardinality estimates for local filters and joins.

### Recommendation

- Review the snapshot load/delete pattern.
- Gather statistics in a controlled change window, or use an approved equivalent strategy for temporary snapshot data.
- Do not run `DBMS_STATS` blindly on a table that is fully reloaded frequently; decide where statistics gathering belongs in the snapshot lifecycle.
- Re-check local report SQL after statistics are present, especially AP/AR snapshot filters and joins.

This is a local performance issue and is separate from EBS-side SQL tuning.

---

## 11. Other object-level finding: missing AI objects

The following names are referenced by application 115 and application 128 source but were not visible as objects or synonyms to `GL_ACCOUNTS`:

- `XXME_AI_CHAT_PKG`
- `XXME_AI_EXEC_CONTEXT_PKG`
- `XXME_AI_KM_PKG`
- `XXME_AI_KM_ITEMS`
- `XXME_AI_KM_REVISIONS`
- `XXME_AI_KM_EFFECTIVE_V`
- `XXME_AI_KM_CHUNKS`
- `XXME_AI_KM_TESTS`
- `XXME_AI_KM_SOURCES`
- `XXME_AI_KM_SOURCE_REQUESTS`
- `XXME_AI_KM_EVENTS`
- `XXME_AI_P50_BENCH_LOG`
- `XXME_AI_P50_PURGE_AUDIT`

Impact:

- Page 50 calls the chat and executive-context packages.
- Pages 92–99 reference the conversation/knowledge objects.
- This can produce PLS-00201/ORA-00904-type failures, depending on the execution path.
- Many administrative actions intentionally raise an immediate “AI administration is disabled” error, but read regions and page-load code still reference the missing objects.

The direct dependencies for app 128 page 75 (`XXME_AI_USAGE_PKG` and its table/view/job) and page 88 (`XXPDF_POC_PKG` and its tables) are present and valid.

### Recommendation

Confirm whether this is:

1. an incomplete AI deployment;
2. objects in another schema without grants/synonyms; or
3. a decision to remove the AI functionality.

Resolve or disable the affected functionality before promoting the working copy.

---

## 12. Other object-level finding: database-link allowlist mismatch

`XXME_DB_SOURCE_PKG.NORMALIZE_DB_LINK` currently accepts only `ADG`:

```plsql
IF l_db_link NOT IN ('ADG') THEN
    RAISE_APPLICATION_ERROR(-20080, 'Database source is not approved.');
END IF;
```

The following public links were reachable in the environment:

- `ADG`
- `TMS`
- `TMS_DTRXI4`

If a page offers `TMS` or `TMS_DTRXI4`, code using this normalizer will reject the selection.

### Recommendation

- Either expose only `ADG`, or deliberately extend the allowlist after confirming the intended target environments.
- Keep the existing validation and `DBMS_ASSERT.SIMPLE_SQL_NAME` approach; it is a useful control against arbitrary link-name injection.

---

## 13. Positive patterns worth keeping

The codebase already contains several good performance/design choices:

- Widespread use of `DRIVING_SITE` for distributed queries.
- Literal period boundaries in the inventory summary's main heavy query.
- AP/AR snapshots that prevent every report page from rerunning the heavy EBS extraction.
- `BULK COLLECT` with sensible batch sizes and `FORALL` for snapshot inserts.
- AR snapshot design that avoids a local `MATERIALIZE` transformation.
- Index-aware treatment of the small uncosted-MMT population.
- Six-month boundaries in the revaluation/reversal queries.
- Locking and transaction handling around snapshot replacement.
- Consistent application of the approved ledger set `1003`, `5001`, and `10001` in many queries.

These patterns should be reused when tuning the weaker areas rather than replaced wholesale.

---

## 14. Recommended implementation order

| Order | Area | Main action | Expected benefit |
|---:|---|---|---|
| 1 | AP Trial Balance | Restrict payment-schedule due-date aggregation to relevant invoices | Avoid broad scan/group of AP schedules |
| 2 | Inventory detail | Remove `MATERIALIZE`, resolve period once, build only needed branches | Better ADG behavior and less repeated work |
| 3 | Period Status | Restrict pending aggregation to selected ledger's organizations | Smaller remote aggregation and fewer rows |
| 4 | XLA AP/AR/SLA/dashboard | Validate `XLA_EVENTS_N3`; consider single-pass candidate/evaluation | Avoid broad index scans and repeated XLA work |
| 5 | Process Monitor | Bound Create Accounting history before ranking | Faster latest-only queries |
| 6 | AR reconciliation | Test reuse/merging of large intermediate CTEs | Reduce repeated distributed work |
| 7 | Period context | Reuse one validation/date lookup per request | Fewer round trips and simpler SQL |
| 8 | Snapshot statistics | Gather/manage local stats after reviewing load pattern | Better local report plans |
| 9 | Inventory code consolidation | One shared implementation for summary/detail | Prevent fixes from diverging across packages |
| 10 | AI object resolution | Restore missing dependencies or disable affected pages | Correctness before further tuning |

---

## 15. Safe test approach for every rewrite

For each candidate, compare original and revised SQL under the same conditions:

1. Use the same database link, ledger, period, organization, company, and snapshot/as-of date.
2. Run each version at least three times, alternating the order to reduce cache bias.
3. Record elapsed time and, where available, consistent gets/physical reads and remote row counts.
4. Compare not only row counts but also:
   - financial totals;
   - group counts by exception type;
   - minimum/maximum dates;
   - null handling;
   - duplicate-sensitive delivery and transaction counts.
5. Test boundary cases:
   - no rows;
   - missing period;
   - open versus closed periods;
   - empty organization set;
   - credit/debit and reversal records.
6. Do not add a new index as part of the first rewrite. Establish whether existing indexes can support a better plan.
7. Keep the original SQL version and test evidence so changes can be reverted.

---

## 16. Files produced during the review

The main working directory is:

```text
C:\Users\artur.rushevich\AppData\Local\Temp\opencode
```

Important files:

- `apex_object_evaluation_summary.md` — earlier object/connection review.
- `APEX_128_115_EBS_SQL_Performance_Review.md` — this consolidated review.
- `apex_115_sources_clean.out` — app 115 extracted APEX source.
- `apex_128_sources_clean.out` — app 128 extracted APEX source.
- `apex_115_128_normalized.diff` — normalized comparison of app sources.
- `ebs_facing_source_inventory.out` — EBS-facing source inventory.
- `ebs_src_*_PACKAGE_BODY.sql` — extracted package bodies used for the SQL review.
- `check_remote_indexes_full.out` — verified remote index leading columns.
- `final_verification.out` — link/package/local-object checks.

---

## 17. Bottom line

The code does not need a blanket “add hints” approach. The best initial wins are likely to come from:

1. narrowing the AP payment-schedule aggregation;
2. removing `MATERIALIZE`-over-ADG and repeated category SQL from inventory details;
3. restricting Period Status pending aggregation to the selected ledger's organizations;
4. validating the forced XLA index on application/date-led queries; and
5. bounding Process Monitor history.

Those five changes should be prototyped in separate versions, timed against the current code, and compared for identical results before any production deployment.

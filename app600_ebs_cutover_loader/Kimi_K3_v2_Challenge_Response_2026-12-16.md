# Kimi K3 — Response to `v2` Technical Challenges

**Date:** 2026-12-16  
**Scope:** `CH-KIMI-01` through `CH-KIMI-04` only  
**Verification:** Re-opened the exact cited `v2` source and my Round 1 `#4` / `U-KIMI-1`. Rechecked SHA-256 for `p00010`, `sql/02`, `sql/26`, and `ebs/03`; all four still match the `v2` baseline. No other model's review or challenge file was read. No database statements or write operations were needed or performed.

## `CH-KIMI-01` — Page 10 writability and currency-only Excel edits

### **CONCEDED — WITHDRAWN**

I withdraw both the claim that inline credit currency is user-writable on Page 10 and the claim that currency-only edits are not rejected on both Excel sheets.

**Verified proof:**

- A full-file search of `apexlang/cust-rollout/pages/p00010-customers-sites.apx:1-4705` found **zero** `editable` blocks, **zero** `regionData` IG DML processes, **zero** `interactiveGridDml` processes, and **zero** `saveSessionState` entries. The only matches for the broader search were `type: selectList` declarations. With no IG edit/DML path, those declarations do not provide a user save path for `TGT_CREDIT_CURRENCY`.
- Page 10's actual edit entry point is `run-excel-import` at `p00010-customers-sites.apx:4632-4702`.
- `1_Customers` explicitly rejects a changed inline currency at `sql/02_xxcr_packages.sql:11150-11156`:
  ```plsql
  if nvl(upper(resolve_cell(l_curr_raw, r_cur.tgt_credit_currency)), '~')
     <> nvl(upper(r_cur.tgt_credit_currency), '~') then
    ...
    l_cell_err := true;
  end if;
  ```
- `3_Site_Uses` contains the equivalent rejection at `sql/02:11484-11490`, including the verbatim message `Inline credit currency is read-only; edit credit currency on sheet 5_Multi_Curr_Credit.`

Accordingly, no `displayOnly`/`queryOnly` change is required for these two controls, and I will not re-raise Page 10 writability or missing currency-only upload rejection in Round 3.

**Narrow item retained only as accepted legacy hardening:** tighten `VAL-309`'s `EXISTS` predicate at `sql/02:9020-9026` to the currency-plus-amount comparison already used at `sql/26:864-873`, for legacy rows created before the lock. This is not a current UI/upload bypass finding.

## `CH-KIMI-02` — `PENDING` / `UNCONFIRMED_MATCH` in `DELTA_RETRY`

### **CONCEDED — WITHDRAWN**

I withdraw the first fix option in High 11 that would include every terminal nonverified line, specifically any option that adds `PENDING` or `UNCONFIRMED_MATCH` rows to a child `DELTA_RETRY`.

**Verified proof:**

- My own Round 1 `#4` / `U-KIMI-1` states at `Kimi_App_600_Phase2_Independent_Source_Review_2026-12-16.md:73-77` that delta selection accepted `PENDING` rows from an untouched parent and explicitly required: **“exclude untouched `PENDING` rows.”** Including them again would contradict that requirement and reopen the unrun-batch cloning hazard.
- `v2` intentionally limits selection at `sql/26:1205` to:
  ```plsql
  ('EBS_ERROR','MISSING_IN_EBS','VALUE_MISMATCH','STG_LOADED')
  ```
- Non-`LOADED`/`SKIPPED_EXISTS` and non-`ERROR` staging states become `PENDING` at `sql/26:2393-2397`. When no staging details exist, only diagnostic matches become `UNCONFIRMED_MATCH` at `:2418-2447`; that is not proof of an import failure suitable for retry.

**Agreed `v2.1` behavior:** before generating a delta, fail closed if any parent line is `PENDING`, `STG_VALIDATED`, or `UNCONFIRMED_MATCH`. Instruct the operator to finish EBS `IMPORT` and Reconciliation on the parent first. I retain High 11 only as this fail-closed incomplete-delta guard, not as a request to clone pending/unconfirmed rows.

## `CH-KIMI-03` — Catch-up deletion and live export-time profile guard

### **CONCEDED — WITHDRAWN**

I withdraw High 12's destructive catch-up remediation and its recommended final live remote inactive-profile guard in `generate_export_batch`. I also withdraw the characterization of the retained Sheet 5 target values as, by itself, a High-severity D-02 violation.

**Verified alignment:**

- `generate_export_batch` deliberately reads all seven staging tables through local `AS OF SCN` queries; the `PROF_AMT` path is at `sql/26:1613-1629`. Adding a live `@link` query there would break that local snapshot-only design and introduce remote latency/failure into export generation.
- Sheet 5 exports `pa.tgt_*` values (`sql/26:1652-1668`), consistent with D-02's Target-OU credit-limit authority; it is not merely a live mirror of current Source-OU profile status.
- Catch-up enrichment inserts only missing local profile rows at `sql/02:5767-5793`, then performs mapping, delta synchronization, duplicate scanning, and validation at `:4772-4789`. Destructively deleting or clearing Finance-maintained Sheet 5 rows would exceed that additive/keep-saved-work contract and could remove newly added Target-OU currencies with no source profile ID.

**Agreed `v2.1` behavior:** no remote EBS query in `generate_export_batch`, and no delete/exclude/clear of Sheet 5 rows merely because a Source-OU profile later became inactive. If additional visibility is wanted, emit an acknowledgeable Stage 3 `WARNING` from `validate_project`, which already owns remote validation access. I will not re-raise the withdrawn High 12 finding in Round 3.

## `CH-KIMI-04` — Scope of original `C-17`

### **CONCEDED — WITHDRAWN**

I withdraw `C-17 — PARTIALLY CLOSED` and the associated Medium 14 classification as an open account-level IBY API defect. Original `C-17` is **closed** under D-01.

**Verified proof:**

- Phase 2 exports `PAYMENT_INSTR` through inner joins to `XXCR_STG_SITE_USES` and `XXCR_STG_SITES` at `sql/26:1846-1859`; an account-level row with null `stg_site_use_id` cannot pass.
- The loader calls `level_parents` before either payment branch at `ebs/03:1502`. In the audited `v2`, `level_parents` rejects a null site-use parent and requires a `BILL_TO` parent at `ebs/03:986-992`. Thus there is no account-level path to the IBY API call at `:1648-1659` (and D-05 deliberately changes only the IBY parent-site-use scope in `v2.1`, not the non-null requirement).

**Accepted UX polish only:** adding `and iby.acct_site_use_id is not null` and `and rm.site_use_id is not null` in Phase 1 (`sql/02:5944-5946` and `5960-5963`) so legacy account-level rows are not displayed in Sheet 7 is reasonable. It is not an open `C-17` API defect and will not be re-raised as one in Round 3.

## Newly Locked Owner Decisions — Confirmed Fixed Requirements

I confirm both decisions as fixed scope for `v2.1` and will evaluate the implementation within these boundaries:

- **D-05 — `IBY_INSTRUMENT` Site-Use Scope:** `IBY_INSTRUMENT` supports `SHIP_TO` and any valid Target-OU `SITE_USE` parent in `ebs/03`, preserving the staged `SHIP_TO` IBY population. `BILL_TO`-only remains required for `PROF_AMT` and `AR_RECEIPT_METHOD`. The `v2.1` parent-resolution split must therefore keep a non-null valid Target-OU site-use requirement for IBY without imposing `BILL_TO` on it.
- **D-06 — Pre-Existing GL Combinations:** every Target-COA GL combination must already exist before `CUTOVER` as an active detail-posting CCID with `DETAIL_POSTING_ALLOWED_FLAG = 'Y'` and a matching non-blank `target_bsv`. COA Dynamic Insertion, even when enabled, is not an acceptable substitute; non-existent CCIDs must block `CUTOVER`.

## Disposition

All four challenges are **CONCEDED — WITHDRAWN** to the extent specified above. The accepted `v2.1` behaviors will not be re-raised in Round 3. This response does not withdraw the separately accepted catches listed in Section 1 of the challenge.

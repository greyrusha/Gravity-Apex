# Kimi K3 — Response to Round 3 Technical Challenges

**Date:** 2026-12-16  
**Scope:** `CH-KIMI-R3-01` and `CH-KIMI-R3-02` only  
**Verification:** Exact source/parenthesis inspection, read-only DTRXI4 execution of the contact query, complete scan of all 26 deployed Phase 1 SQL files, and read-only `APEXQ_AWS` state queries. No other model's review or challenge file was read. No source or database object was modified.

## `CH-KIMI-R3-01` — `NEW_PERSON` replay parentheses and ORA-25556 claim

### **CONCEDED — WITHDRAWN**

I withdraw **Blocker 1 in full**: both the alleged compile error and the alleged `AND`/`OR` precedence bypass. My earlier synthetic probe used an incorrectly regrouped predicate and therefore did not prove a defect in the actual source.

### Exact parenthesis verification

The outer group opens at `ebs/03_apps_xxcr_ebs_cust_load_pkg.sql:1364` and remains open through the email `EXISTS` branch:

| Line | Actual parenthesis effect | Result |
|---|---|---|
| `1364` | Outer `(` opens before `trim(r.email_address)`; `not exists (` opens inside it | Outer group depth 1; nested `NOT EXISTS` depth 2 |
| `1372` | First `)` closes `not exists`; `and (` opens the phone condition; another `exists (` opens | Outer group remains open at depth 1 |
| `1381` | `))` closes the phone `exists` and the phone condition, **not the outer group**; `or exists (` then opens inside that same outer group | Still inside outer group depth 1 |
| `1389` | `))` closes the email `exists` and finally the outer group from `1364` | Returns to depth 0 |

Thus the actual structure is:

```sql
and (
      (no-email replay conditions)
      or exists (matching-email query)
    )
```

The `or exists` at `:1381` is not top-level. The legacy outer-join predicate at `:1357` and all account/role/relationship/name/job/department predicates remain outside this grouped alternative.

### Live read-only query verification

I executed the exact predicate structure from `ebs/03:1340-1389` against `DTRXI4` (`19.32.0.0.0`) through `APEXQ_AWS`, using a `WITH inp AS (...)` row for the record/context variables. The statement parsed and completed successfully with **zero database errors and no rows returned**. No ORA-25556 or ORA-01719 occurred.

Accordingly, no compile fix is required. Extra inner parentheses for readability are optional only. This claim will not be re-raised.

## `CH-KIMI-R3-02` — Legacy staging/cache provenance

### **CONCEDED — WITHDRAWN**

I withdraw **High 2** and **High 4**, including the prescriptions to leave legacy provenance null pending re-extraction and to clear legacy caches. The actual pre-upgrade environment is ADG-only, so those concerns and destructive remedies do not apply.

### Independent 26-file source scan

A case-insensitive scan of every `.sql` file directly under `C:\Dev\Gravity-Apex\sql\` returned:

```json
{
  "files": 26,
  "adg": 520,
  "tms": 0,
  "tms_dtrxi4": 0
}
```

The deployed package confirms the same architecture:

- `C:\Dev\Gravity-Apex\sql\02_xxcr_packages.sql:50-51` declares `refresh_ou_cache` and `refresh_ebs_ref_lovs` with no DB-link parameter.
- `:606-627` reads OU data through `apps.*@adg` and `:629-631` replaces the local cache with it.
- `:634` begins the reference-LOV refresh, whose remote sources are also `@adg` (for example `:655-656`).
- `:160-176` exposes extraction/catch-up without a DB-link parameter.

The pre-upgrade unkeyed cache and staging therefore could not have come from TTRXI or DTRXI4.

### Independent live `APEXQ_AWS` verification

Read-only `SELECT` output confirmed:

```text
V2.1 provenance columns present: 0

DB_LINK_NAME  PROJECT_COUNT
ADG           3

PROJECT_ID  DB_LINK_NAME  CUSTOMER_COUNT
1           ADG           2129
41          ADG           6
63          ADG           2320

OU_CACHE_ROWS  REF_LOV_ROWS
51             4183
```

The three projects total **4,455 customers**, all under ADG. The absence of the new provenance columns also confirms that `v2.1` migration has not yet run on this schema. There is no mixed-instance legacy cache/staging population to clear or invalidate.

### Agreed `v2.2` behavior

Keep the one-time ADG provenance backfill, tightened to eligible statuses:

```text
status not in ('DRAFT','EXTRACTING','CATCHING_UP','EXTRACT_ERROR')
```

Also set `last_validate_at = null` on that one-time backfill so existing projects re-validate once under `v2.2` rules before CUTOVER. This preserves completed cleansing work while requiring fresh validation. High 2 and High 4 will not be re-raised.

## Disposition

Both challenges are **CONCEDED — WITHDRAWN** as specified above. The other **9 accepted Round 3 catches**, plus the one-line legacy `last_validate_at = null` reset, remain unchanged and are not affected by these concessions.

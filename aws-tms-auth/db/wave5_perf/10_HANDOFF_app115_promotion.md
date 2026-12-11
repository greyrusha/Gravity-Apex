# Handoff: promote wave 5 pages to app 115

**Written:** 2026-12-06 12:40 ET. **Working folder:** `C:\Dev\Gravity-Apex\aws-tms-auth\db\wave5_perf`.
**Background:** `00_SUMMARY.md` (wave 5 overview and the 128 deploy), `07_app128_browser_test_results.md` (128 click-through: 0 errors, row parity), `30_app128_wave5_pages_patch.sql` (the 128 patch you are mirroring).

## Goal and scope

Repoint app **115** pages **41, 42, 61 and 62** from the original packages to the `_V2` packages, exactly as was done in app 128 on 2026-12-06:

| From | To | Where (9 lines) |
|---|---|---|
| `xxme_exc_cache_pkg.` | `xxme_exc_cache_pkg_v2.` | P41 process *Enable SLA Report* (1); P42 process *Load SLA Accounting Errors Cache* and DA *Refresh SLA Errors* (2) |
| `xxme_inv_pending_ui_pkg.` | `xxme_inv_pending_ui_pkg_v2.` | P61 regions *Transaction Details* and *Pending Transactions by Inventory Organization* plus processes *Export Accepted Summary to XLSX*, *Initialize AJAX Panes*, *P61_SET_CONTEXT* (5); P62 *Capture Pending Transaction Snapshot* (1) |

**No database objects are needed.** The 5 V2 packages already exist in `GL_ACCOUNTS`, are VALID and serve app 128.

**Do NOT:**
- Change any other page or component. That includes pages 20 and 30, which must stay on `xxme_exc_cache_pkg`: their call (`init_ap_ar_page`) isn't changed in V2.
- Change page 73 or the recon job. The job was already switched to V2 on 2026-12-06 and serves both apps.
- Copy anything from the app 128 files into 115. See the next section.
- Add the page 61 "100 rows per page" fix. The user deferred it.
- Change app 128, compile, drop or alter any package, or run DML.

## The patch must be built from app 115's own export

App 115 and app 128 pages differ in two ways besides the package names (checked 2026-12-06 12:34 ET):
- **Every component id differs.** 115 has `p_default_id_offset=>0`; 128 has `9401733729708713`.
- **128 has IR AI features 115 doesn't.** Three regions have `p_ai_enabled=>true`, `p_ai_search_mode`, `p_ai_report_hint` in 128 and `p_ai_enabled=>false` in 115. These are out of scope here.

Apart from that, the 4 pages are the same. So: export the 4 pages from **115**, rename only the 9 calls, and import. Never import a 128-derived file into 115.

## Approval and timing

- The user asked for this promotion to be handed off. App 115 is the **live** app, so confirm with the user in your session before the import (step 4) if they haven't explicitly said "go" for it.
- Prefer a quiet time. Replacing a page while someone has it open can break that person's next request on it (they reload and continue). Check who's active first:
  ```sql
  select apex_user,page_id,max(view_date) last_seen from apex_workspace_activity_log
  where application_id=115 and view_date>sysdate-30/1440 group by apex_user,page_id order by 3 desc;
  ```
  If people are working on pages 41, 42, 61 or 62 right now, tell the user and let them choose the time.
- November close may still be running (it's early December). Mention it when you ask.

## Environment

- SQLcl saved connection `APEXQ_AWS`, schema `GL_ACCOUNTS`, workspace `GL_ACCOUNTS` (id 100789), APEX 26.2. From Git Bash:
  ```bash
  cd <dir> && export MSYS_NO_PATHCONV=1 && timeout 300 /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @<script>.sql 2>&1 | grep -v '^WARNING'
  ```
  Put an `exit` at the end of each wrapper script.
- Exports: `apex export -applicationid 115` writes `f115.sql` (full app). `apex export -applicationid 115 -expComponents "PAGE:41 PAGE:42 PAGE:61 PAGE:62"` writes a page export, also named `f115.sql`, so use separate folders. The page export is self-contained: `remove_page` + `create_page` for each page, `g_mode REPLACE`, and `whenever sqlerror exit sql.sqlcode rollback` with commit at `import_end`.

## Steps

### 1. Pre-flight (read-only)

```sql
select object_name,object_type,status from user_objects
where object_name in ('XXME_EXC_CACHE_PKG_V2','XXME_SLA_SUMMARY_PKG_V2','XXME_SLA_ERROR_DRILL_PKG_V2','XXME_INV_PENDING_DTL_V3_PKG_V2','XXME_INV_PENDING_UI_PKG_V2')
order by 1,2;  -- expect 10 rows, all VALID
```

Then list the package calls on the 4 pages in 115. Expect exactly the 8 process/region calls below, all **without** `_v2`. The P42 DA is the 9th line in the export; the dictionary query doesn't show it.
```sql
select page_id,process_name,regexp_substr(process_source,'xxme_[a-z0-9_]+_pkg[a-z0-9_]*\.[a-z_0-9]+',1,1,'i') call
from apex_application_page_proc where application_id=115 and page_id in (41,42,61,62)
and regexp_like(process_source,'xxme_(exc_cache|inv_pending_ui)_pkg','i')
union all
select page_id,region_name,regexp_substr(region_source,'xxme_[a-z0-9_]+_pkg[a-z0-9_]*\.[a-z_0-9]+',1,1,'i')
from apex_application_page_regions where application_id=115 and page_id in (41,42,61,62)
and regexp_like(region_source,'xxme_(exc_cache|inv_pending_ui)_pkg','i') order by 1,2;
```
If any 115 call already has `_v2`, stop: someone else got there first.

### 2. Back up

- Full app: export app 115 into **`C:\Dev\Gravity-Apex\aws-tms-auth\backups\wave5_pre_patch_115\f115.sql`**. Create the folder; never overwrite an existing backup.
- The 4 pages: export them into a work folder, then copy the file to **`wave5_perf\app115_patch\f115_pages_41_42_61_62_pre.sql`**. **This is the rollback file.** Don't edit it.

### 3. Build the patch

Create **`wave5_perf\31_app115_wave5_pages_patch.sql`** from a copy of the page export. Mirror `30_app128_wave5_pages_patch.sql`:
- A `rem` header saying what changed, that it was generated from the 115 page export (with its timestamp), that app 128 isn't touched, and how to roll back.
- A user guard after the `whenever sqlerror` line:
  ```sql
  begin
    if user <> 'GL_ACCOUNTS' then raise_application_error(-20997, 'ABORT: run as GL_ACCOUNTS, got '||user); end if;
  end;
  /
  ```
- An app guard immediately before `wwv_flow_imp.g_mode := 'REPLACE';`. Look at 128's line 62 for placement, and **use 115**:
  ```sql
    if wwv_flow.g_flow_id <> 115 then raise_application_error(-20999, 'Unexpected g_flow_id='||nvl(to_char(wwv_flow.g_flow_id),'NULL')); end if;
  ```
- The renames:
  ```bash
  sed -i -E 's/xxme_exc_cache_pkg\./xxme_exc_cache_pkg_v2./Ig; s/xxme_inv_pending_ui_pkg\./xxme_inv_pending_ui_pkg_v2./Ig' 31_app115_wave5_pages_patch.sql
  ```

Check before importing:
- `diff app115_patch/f115_pages_41_42_61_62_pre.sql 31_app115_wave5_pages_patch.sql` shows **only** the rem header, the 2 guard blocks and **exactly 9 changed lines**. When written, those were the export's lines 591, 1412, 1447, 1849, 2092, 2446, 2459, 2470 and 2771. Line numbers can shift if 115 has changed since, so check the content, not the numbers.
- Check the guard quoting by eye. In the 128 patch a missing quote (`'Unexpected g_flow_id=||nvl`) had to be fixed before import.
- `grep -c -i "_pkg_v2\." 31_app115_wave5_pages_patch.sql` returns 9.

### 4. Import (only after the user's go-ahead, see "Approval and timing")

Run `31_app115_wave5_pages_patch.sql` through SQLcl. A failure exits and rolls back. If that happens, stop and report the error; don't retry with edits.

### 5. Verify

- Re-run the step 1 dictionary query. All 8 calls now show `_v2` on pages 41, 42, 61 and 62, and pages 20 and 30 still call `xxme_exc_cache_pkg.init_ap_ar_page`.
- Full re-export of 115 into a work folder, diffed against `backups/wave5_pre_patch_115/f115.sql`. Only the 9 package-name lines should differ, plus export timestamps and the like. Report anything else.
- App 128 unchanged. Count its `_v2` references, which should still be 9 on pages 41, 42, 61 and 62:
  ```sql
  select count(*) from apex_application_page_proc where application_id=128 and regexp_like(process_source,'_pkg_v2\.','i');
  ```
- Smoke test as a user: you can't log in to APEX. Ask the user to open app 115 pages 41 (Run Analysis for DEC-2026), 42 (open from 41), 61 (Run, then click an org) and 62 (open from 61). Then read their requests back from the log:
  ```sql
  select to_char(view_date,'HH24:MI:SS') t,page_id,page_view_type,request_value,round(elapsed_time,3) el,rows_queried,error_message
  from apex_workspace_activity_log
  where application_id=115 and page_id in (41,42,61,62) and view_date>sysdate-1/24 order by view_date;
  ```
  Expect no errors and timings in line with app 128 (see `07_app128_browser_test_results.md`): P41 `RUN_SLA` about 1–2 s, P42 under 1 s, P61 org click about 1 s (3–5 s for org 031), P62 about 1.3 s.

### 6. Record

- Add a short "Promoted to app 115" entry to `00_SUMMARY.md`, below the existing deploy entries: time, backup paths, patch file, diff result, smoke result and rollback. Don't rewrite the rest of the file.
- Report back in a few lines, including anything that didn't go as planned.

## Rollback

Run `app115_patch/f115_pages_41_42_61_62_pre.sql` (the untouched page export from step 2). It restores the 4 pages with the original package names. The V2 packages stay, because app 128 and the recon job use them.

## Useful facts

- App 115 = "TMS GBS Control Tower", alias `GBS-CONTROL-TOWER`. App 128 is its working copy, alias `GBS-CONTROL-TOWER128`. Both use parsing schema `GL_ACCOUNTS`.
- V2 behaviour in 128, the evidence for this promotion:
  - V2 against V1 parity: P61 24.4 s → 1.3 s with identical rows; P41 and P42 identical apart from refresh timestamps.
  - 128 click-through on 2026-12-06: 63 requests, 0 errors.
- Page 61 renders every detail row into the page (default IR report `p_display_rows=>100000`). Org 031 takes about 20 s more in the browser even though the server finishes in 3–5 s. That's known, isn't caused by this change, and was deferred by the user. Don't treat it as a failure.

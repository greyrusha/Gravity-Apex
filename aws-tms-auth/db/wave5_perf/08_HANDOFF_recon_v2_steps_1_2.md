# Handoff: inventory recon job V2, steps 1 and 2 (compile + manual captures)

**Written:** 2026-12-06 11:15 ET. **Working folder:** `C:\Dev\Gravity-Apex\aws-tms-auth\db\wave5_perf`.
**Background:** `00_SUMMARY.md` (wave 5 overview) and `06_inv_recon_job_FINDINGS.md` (recon root causes, bench numbers). Its section 4 still lists F3; F3 was **removed** in the verified file, so ignore it.

## What you are allowed to do

The user approved **steps 1 and 2 only**:

1. Compile `XXME_INV_RECON_PKG_V2` in `GL_ACCOUNTS` (new package; replaces nothing).
2. Run manual captures with V2 (and, for the DEC scopes, with V1 immediately before) and compare them.

**Do NOT:**
- Switch the scheduler job (`06_inv_recon_job_switch_scheduler.sql`). That is step 3 and needs its own approval.
- Touch `XXME_INV_RECON_PKG` (V1), any other package, or any APEX app (115, 128 or others).
- Delete or update rows in the `XXME_INV_RECON_*` tables by hand, including the runs you create.
- Run anything against EBS except through the packages. `@ADG` is a read-only standby.

## What these steps change in the live apps (read this)

- Step 1 changes nothing that runs: nothing calls V2 yet.
- Step 2 is **not** isolated. `run_reconciliation` inserts a new run into the shared `XXME_INV_RECON_*` tables. Page 73 in **both app 115 and app 128** shows the latest COMPLETED run per ledger and period, so your runs become what users see until the next scheduled job run (04:00 or 12:00 ET) supersedes them. That's accepted; it's why output must be checked straight away.
- A FAILED run is not shown on page 73 (`get_latest_run_id` only reads COMPLETED), so a V2 failure is harmless to users. Stop and report.
- Each run calls `prune_old_runs`, which keeps the 5 newest COMPLETED runs per ledger and period and deletes older ones (FKs cascade to the snapshot tables). Expected; mention it in the report.

## Environment

- SQLcl saved connection `APEXQ_AWS`, schema `GL_ACCOUNTS`. From Git Bash:
  ```bash
  cd /c/Dev/Gravity-Apex/aws-tms-auth/db/wave5_perf && export MSYS_NO_PATHCONV=1 && timeout 590 /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @<script>.sql 2>&1 | grep -v '^WARNING'
  ```
  The scripts in this folder have no `exit`; wrap them in a scratch script that ends with `exit`. A 1003 DEC capture can take 2–5 min: give the Bash call a 600000 ms timeout, or run it in the background.
- `check_access` only enforces security inside an APEX session. From SQLcl it is a no-op, so the manual calls work as `GL_ACCOUNTS`.
- The session time zone is America/New_York; `captured_at_utc` is UTC.

## State when this was written (2026-12-06 11:10 ET)

- `XXME_INV_RECON_PKG` spec and body VALID, last DDL 2026-11-24. That's before V2 was derived on 12-05, so V2 is based on the current V1. `XXME_INV_RECON_PKG_V2` does not exist.
- Job `XXME_INV_RECON_REFRESH_JOB`: action `XXME_INV_RECON_PKG.RUN_SCHEDULED_REFRESH`, `STORE_OUTPUT=TRUE`, next run **12:00 ET today**. Recent runs: 04:00 today 4 min 02 s, then 8:54, 5:05, 13:18.
- Latest V1 runs, from the 04:00 ET job:

  | run_id | ledger | period | mode | elapsed s |
  |---|---|---|---|---|
  | 240 | 5001 | DEC-2026 | LIVE_EBS | 20.71 |
  | 241 | 5001 | NOV-2026 | BOLINF | 15.39 |
  | 242 | 10001 | DEC-2026 | LIVE_EBS | 17.25 |
  | 243 | 10001 | NOV-2026 | HYBRID | 20.16 |
  | 244 | 1003 | DEC-2026 | LIVE_EBS | 139.16 |
  | 245 | 1003 | NOV-2026 | BOLINF | 23.72 |

  The 12:00 job will add 6 newer runs. Use **those** as the V1 baseline for NOV.

## Pre-flight checks (stop if any fails)

1. `select object_name,object_type,status,last_ddl_time from user_objects where object_name like 'XXME_INV_RECON_PKG%';` V1 last DDL still 2026-11-24; no V2 yet (if V2 exists, someone else is on this; stop).
2. Time window: **don't run captures between 03:50–04:30 or 11:50–12:30 ET**, and not while the job runs. Check `select job_name from user_scheduler_running_jobs where job_name like 'XXME_INV_RECON%';` returns no rows. If it's before the 12:00 ET run today, do step 1 now and wait until that run has finished before step 2.
3. No active run: `select run_id,ledger_id,period_name,status from xxme_inv_recon_run where status in ('QUEUED','RUNNING');` returns no rows. A page 73 user can also start a capture; if one is active for a scope, wait for it.

## Step 1: compile V2

Run `06_inv_recon_job_xxme_inv_recon_pkg_v2_verified.sql`. **Use the `_verified` file, not `06_inv_recon_job_xxme_inv_recon_pkg_v2.sql`.** It has `set define off` and `show errors` after spec and body, and contains only the two `create or replace` statements.

Verify:
```sql
select object_type,status from user_objects where object_name='XXME_INV_RECON_PKG_V2';
select * from user_errors where name='XXME_INV_RECON_PKG_V2';
select job_action from user_scheduler_jobs where job_name='XXME_INV_RECON_REFRESH_JOB';  -- must still be XXME_INV_RECON_PKG.RUN_SCHEDULED_REFRESH
```
Expected: spec and body VALID, no rows in user_errors, job action unchanged. If it fails to compile, stop and report the errors. Don't patch the source.

## Step 2: manual captures and comparison

Template for one capture (V2 prints per-stage timestamps through `dbms_output`; V1 prints nothing):
```sql
set serveroutput on size unlimited
set timing on
var rid number
exec xxme_inv_recon_pkg_v2.run_reconciliation(1003,'DEC-2026',:rid)
print rid
```
For a V1 capture, use `xxme_inv_recon_pkg.run_reconciliation`.

### 2a. NOV-2026: V2 only, against the 12:00 ET job's V1 run

NOV is captured from summarized data (BOLINF/HYBRID) and doesn't drift. Checked with the compare script: V1 runs 235 and 245 (1003 NOV, 16 hours apart) are identical in every table. So **the expectation is an exact match**.

For each ledger 5001, 10001, 1003: run V2 for `NOV-2026`, then `@08_compare_recon_runs.sql <latest V1 NOV run_id> <new V2 run_id>`.

### 2b. DEC-2026: V1 then V2, back to back

DEC is read live and drifts. V1 runs 234 and 244 (1003 DEC, 16 hours apart) differ in 6 orgs (on-hand, WIP, pending counts) while GL_BRIDGE was identical. So compare V2 against a V1 run taken **minutes** earlier.

For each ledger 5001, 10001, 1003: run V1 for `DEC-2026`, then V2 straight after, then `@08_compare_recon_runs.sql <V1 run_id> <V2 run_id>`.

**Expected:**
- GL_BRIDGE identical.
- Org row counts equal.
- Any difference only in a few open orgs' on-hand, WIP or pending counts, consistent with live transactions.

**If the differences are larger or unclear:** run V1 once more right after V2 and compare V1 against V1 the same way. If V1 against V1 shows the same kind of drift, it's EBS activity, not V2. Report the numbers either way.

### Run order and expected time

The order is 5001 NOV, 10001 NOV, 1003 NOV, then 5001 DEC (V1, V2), 10001 DEC (V1, V2), 1003 DEC (V1, V2): 9 captures in all. Allow roughly 10–20 minutes. The two 1003 DEC captures are the long ones, about 1.5–5 min each.

### Compare script

`08_compare_recon_runs.sql <old_run_id> <new_run_id>` is read-only and was tested on 235/245, 241/241 and 234/244. It prints:
- run headers, with elapsed time and org counts;
- row counts per table;
- content differences per table (`only_in_old` / `only_in_new`: all zeros means identical);
- the orgs whose ORG_STATUS values differ;
- ACCT_SNAP totals.

Surrogate keys are excluded and numbers are rounded to 2 dp.

## What to deliver

1. Write `09_recon_v2_manual_capture_results.md` in this folder, containing:
   - the compile result;
   - a table per scope: run ids, mode, elapsed V1 vs V2, row counts, diff counts, and an explanation of any DEC drift;
   - the V2 per-stage log for 1003 DEC (the `dbms_output` lines);
   - which old runs were pruned;
   - a clear **go / no-go for step 3** (the job switch) with reasons.
2. Add one line to the "Deployed to app 128" section of `00_SUMMARY.md` pointing to the results file. Don't rewrite the rest of that file.
3. Report back in a few lines. Include anything that didn't go to plan.

**Timing caveat for the report:** manual captures run warm and outside the 04:00/12:00 ET load, so they will look faster than the job. Present V2 against V1 measured the same way, not against the job's history. Whether the job itself gets faster is only proven after the switch (step 3), from the job's own run times.

## If something goes wrong

- **V2 compile error:** leave it. An invalid V2 isn't called by anything. Report it.
- **V2 capture fails or the comparison shows a real mismatch:** stop, don't run more captures, and report the run ids. The bad run stays in the tables only until the next scheduled V1 run (04:00 or 12:00 ET) becomes the latest. Deleting it needs the user's approval.
- **To remove V2 entirely** (only if the user asks): `drop package xxme_inv_recon_pkg_v2;`. Nothing else references it until step 3.

rem ===========================================================================================
rem 06_inv_recon_job_switch_scheduler.sql  -  NOT RUN. GLOBAL CHANGE (apps 115 AND 128).
rem
rem XXME_INV_RECON_REFRESH_JOB is one Scheduler job in GL_ACCOUNTS. It writes the shared
rem XXME_INV_RECON_* snapshot tables that Page 73 of BOTH app 115 (live) and app 128 read.
rem There is no 128-only way to switch it: repointing it to XXME_INV_RECON_PKG_V2 changes the
rem capture code for 115 as well (the snapshot rows are identical by design - see
rem 06_inv_recon_job_FINDINGS.md - but it is still a change to a live component).
rem Run only after: V2 is compiled (06_inv_recon_job_xxme_inv_recon_pkg_v2_verified.sql - F3 removed by the verifier), one manual
rem capture per ledger has been compared with the latest V1 run, and the change is approved.
rem ===========================================================================================
set serveroutput on

-- 0. Pre-image
select job_name,job_action,state,enabled,repeat_interval,
       to_char(next_run_date,'YYYY-MM-DD HH24:MI TZR') next_run
from user_scheduler_jobs
where job_name='XXME_INV_RECON_REFRESH_JOB';

-- 1. Switch (keeps schedule, enabled state and run history; no drop/recreate)
begin
  dbms_scheduler.set_attribute(
    name=>'XXME_INV_RECON_REFRESH_JOB',
    attribute=>'job_action',
    value=>'XXME_INV_RECON_PKG_V2.RUN_SCHEDULED_REFRESH');
end;
/

-- 2. Verify
select job_name,job_action,state,enabled from user_scheduler_jobs where job_name='XXME_INV_RECON_REFRESH_JOB';

-- ROLLBACK (back to today's package):
-- begin
--   dbms_scheduler.set_attribute(
--     name=>'XXME_INV_RECON_REFRESH_JOB',
--     attribute=>'job_action',
--     value=>'XXME_INV_RECON_PKG.RUN_SCHEDULED_REFRESH');
-- end;
-- /

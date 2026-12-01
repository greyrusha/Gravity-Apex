set define off
whenever sqlerror exit sql.sqlcode rollback
set serveroutput on

declare
l_job_count pls_integer;
begin
  select count(*)
  into l_job_count
  from user_scheduler_jobs usj
  where usj.job_name='XXME_INV_RECON_REFRESH_JOB';

  if l_job_count>0 then
    dbms_scheduler.drop_job(job_name=>'XXME_INV_RECON_REFRESH_JOB');
  end if;

  dbms_scheduler.create_job(
  job_name=>'XXME_INV_RECON_REFRESH_JOB',
  job_type=>'STORED_PROCEDURE',
  job_action=>'XXME_INV_RECON_PKG.RUN_SCHEDULED_REFRESH',
  repeat_interval=>'FREQ=DAILY;BYHOUR=4,12;BYMINUTE=0;BYSECOND=0',
  enabled=>true,
  auto_drop=>false,
  comments=>'App 128 Page 73 Hybrid Inventory Reconciliation snapshot refresh (04:00 & 12:00 daily)'
  );
end;
/

declare
l_state user_scheduler_jobs.state%type;
l_next_run_date user_scheduler_jobs.next_run_date%type;
begin
  select usj.state,usj.next_run_date
  into l_state,l_next_run_date
  from user_scheduler_jobs usj
  where usj.job_name='XXME_INV_RECON_REFRESH_JOB';

  if l_state<>'SCHEDULED' then
    raise_application_error(-20911,'Expected XXME_INV_RECON_REFRESH_JOB to be SCHEDULED. State is '||l_state);
  end if;

  dbms_output.put_line('XXME_INV_RECON_REFRESH_JOB is '||l_state||'. Next run '||
    to_char(l_next_run_date,'YYYY-MM-DD HH24:MI:SS TZH:TZM'));
end;
/

whenever sqlerror continue

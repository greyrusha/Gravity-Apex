--------------------------------------------------------------------------------
-- 05_fa_close_bench.sql
-- Wave 5 perf, target fa_close: Page 71 "Fixed Assets Close Status"
--   (XXME_FA_CLOSE_PKG.get_close_status, apps 115/128, schema GL_ACCOUNTS, EBS over @ADG).
--
-- READ-ONLY. Selects, pipelined-function selects and one anonymous block that only
-- opens cursors and prints timings. No DML, no DDL, no COMMIT.
--
-- Verdict recorded in 05_fa_close_FINDINGS.md: no change needed, so there is no
-- candidate package and no candidate column in this bench. Sections B and C are the
-- baseline and the parity reference (row count + amount sums + ora_hash over all
-- 45 output columns). Re-run this file the next time Page 71 feels slow and compare.
--
-- Run (Git Bash):
--   cd <scratch dir> && export MSYS_NO_PATHCONV=1 && \
--   timeout 300 /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @05_fa_close_bench.sql 2>&1 | grep -v '^WARNING'
--
-- Change p_period below to bench another period (TMS_CLOSE_PERIODS offers
-- 1 future + current + 4 prior months).
--------------------------------------------------------------------------------
set define on verify off feedback off pagesize 200 linesize 250 timing on
set serveroutput on size unlimited
define p_period = NOV-2026
col tag format a12
col ts format a20
col request_value format a25
col page_view_type format a12
col prog format a40
col args format a60

prompt
prompt ==== A1. Page 71 history in the APEX activity log (apps 115/128) ====
select application_id app, count(*) views, round(avg(elapsed_time),2) avg_s,
       round(percentile_cont(0.9) within group (order by elapsed_time),2) p90_s,
       round(max(elapsed_time),2) max_s,
       to_char(min(view_date),'YYYY-MM-DD') first_day, to_char(max(view_date),'YYYY-MM-DD') last_day
  from apex_workspace_activity_log
 where application_id in (115,128) and page_id = 71
 group by application_id order by 1;
select to_char(view_date,'YYYY-MM-DD HH24:MI:SS') ts, application_id app, round(elapsed_time,2) el_s,
       page_view_type, substr(request_value,1,25) request_value, apex_session_id
  from apex_workspace_activity_log
 where application_id in (115,128) and page_id = 71 and elapsed_time > 3
 order by view_date;

prompt
prompt ==== A2. Package body compile time (11-20 page 71 loads at 15:07-15:08 GMT ran BEFORE this) ====
select object_type, to_char(last_ddl_time,'YYYY-MM-DD HH24:MI') last_ddl, status
  from user_objects where object_name = 'XXME_FA_CLOSE_PKG' order by 1;

prompt
prompt ==== A3. EBS load at the outlier timestamps (EBS and APEX DB clocks are both GMT) ====
select to_char(w.t,'YYYY-MM-DD HH24:MI') win, count(*) running_reqs,
       sum(case when p.user_concurrent_program_name like 'Gather%' then 1 else 0 end) gather_stats_reqs,
       sum(case when p.user_concurrent_program_name in ('Create Accounting','Submit Accounting') then 1 else 0 end) accounting_reqs
  from (select to_date('2026-11-20 15:07','YYYY-MM-DD HH24:MI') t from dual@ADG union all
        select to_date('2026-11-24 12:35','YYYY-MM-DD HH24:MI') from dual@ADG union all
        select to_date('2026-11-25 02:12','YYYY-MM-DD HH24:MI') from dual@ADG) w,
       apps.fnd_concurrent_requests@ADG r,
       apps.fnd_concurrent_programs_tl@ADG p
 where p.concurrent_program_id = r.concurrent_program_id
   and p.application_id        = r.program_application_id
   and p.language              = 'US'
   and r.actual_start_date between w.t - 1/24 and w.t + 1/1440
   and nvl(r.actual_completion_date, sysdate) > w.t
 group by w.t order by w.t;
prompt -- Gather Statistics requests that touched GL tables read by Page 71, 11-25 night
select r.request_id, substr(p.user_concurrent_program_name,1,40) prog,
       to_char(r.actual_start_date,'MM-DD HH24:MI:SS') started, to_char(r.actual_completion_date,'MM-DD HH24:MI:SS') ended,
       substr(r.argument_text,1,60) args
  from apps.fnd_concurrent_requests@ADG r,
       apps.fnd_concurrent_programs_tl@ADG p
 where p.concurrent_program_id = r.concurrent_program_id
   and p.application_id        = r.program_application_id
   and p.language              = 'US'
   and p.user_concurrent_program_name like 'Gather%'
   and (r.argument_text like 'GL,%' or r.argument_text like 'XLA,%' or r.argument_text like 'FA,%')
   and r.actual_start_date between to_date('2026-11-25 01:30','YYYY-MM-DD HH24:MI') and to_date('2026-11-25 02:13','YYYY-MM-DD HH24:MI')
 order by r.actual_start_date;

prompt
prompt ==== A4. APEX DB scheduler jobs running near the outliers ====
select owner, job_name, status, to_char(actual_start_date,'YYYY-MM-DD HH24:MI:SS TZR') started, run_duration
  from all_scheduler_job_run_details
 where actual_start_date between timestamp '2026-11-25 01:00:00 +00:00' and timestamp '2026-11-25 03:00:00 +00:00'
    or actual_start_date between timestamp '2026-11-24 11:30:00 +00:00' and timestamp '2026-11-24 13:00:00 +00:00'
    or actual_start_date between timestamp '2026-11-20 14:00:00 +00:00' and timestamp '2026-11-20 15:30:00 +00:00'
 order by actual_start_date;

prompt
prompt ==== B. Function level baseline: exactly what the region runs (period &p_period, CORPORATE) ====
prompt ==== Run 1 includes opening the @ADG link. Parity checksum = n, sums, h1 (44 cols) + h2 (gl_batch_names) ====
prompt -- base_r1 ledgers='1003' period='&p_period' class='CORPORATE'
select 'base_r1' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '1003', 'CORPORATE')) q;
prompt -- base_r1 ledgers='5001' period='&p_period' class='CORPORATE'
select 'base_r1' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '5001', 'CORPORATE')) q;
prompt -- base_r1 ledgers='10001' period='&p_period' class='CORPORATE'
select 'base_r1' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '10001', 'CORPORATE')) q;
prompt -- base_r1 ledgers='1003:5001:10001' period='&p_period' class='CORPORATE'
select 'base_r1' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '1003:5001:10001', 'CORPORATE')) q;
prompt -- base_r2 ledgers='1003' period='&p_period' class='CORPORATE'
select 'base_r2' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '1003', 'CORPORATE')) q;
prompt -- base_r2 ledgers='5001' period='&p_period' class='CORPORATE'
select 'base_r2' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '5001', 'CORPORATE')) q;
prompt -- base_r2 ledgers='10001' period='&p_period' class='CORPORATE'
select 'base_r2' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '10001', 'CORPORATE')) q;
prompt -- base_r2 ledgers='1003:5001:10001' period='&p_period' class='CORPORATE'
select 'base_r2' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '1003:5001:10001', 'CORPORATE')) q;

prompt
prompt ==== C. Piece level: the four fetches + shared-group loop of get_close_status, exact SQL and binds ====
prompt ==== (pkb lines: F1 258-318, F2 390-468, SHARED 520-548, F3 549-565, F4 613-712) ====
declare
  c_f1 VARCHAR2(32767) := q'~SELECT /*+ DRIVING_SITE(bc) NO_PUSH_PRED(fa) */
       gl.ledger_id,
       gl.name AS ledger_name,
       gl.currency_code,
       bc.book_type_code,
       bc.book_class,
       bc.deprn_calendar,
       bc.gl_posting_allowed_flag,
       ct.number_per_fiscal_year,
       dp.period_counter,
       NVL(dp.period_name, :b01) AS period_name,
       CASE
         WHEN dp.period_counter IS NULL        THEN 'Not found'
         WHEN dp.period_close_date IS NOT NULL THEN 'Closed'
         ELSE 'Open'
       END AS period_status,
       dp.period_close_date,
       NVL(dp.deprn_run, 'N') AS deprn_run,
       NVL(fa.fa_summary_rows, 0) AS fa_summary_rows,
       NVL(fa.fa_nonzero_rows, 0) AS fa_nonzero_rows,
       fa.fa_deprn_amount,
       fa.fa_catchup_amount,
       fa.fa_positive_deprn,
       fa.fa_negative_deprn
  FROM apps.fa_book_controls@ADG  bc,
       apps.gl_ledgers@ADG        gl,
       apps.fa_calendar_types@ADG ct,
       apps.fa_deprn_periods@ADG  dp,
       (SELECT /*+ NO_MERGE */
               ds.book_type_code,
               ds.period_counter,
               COUNT(*) AS fa_summary_rows,
               SUM(CASE WHEN ds.deprn_amount - NVL(ds.deprn_adjustment_amount, 0) > 0 THEN ds.deprn_amount - NVL(ds.deprn_adjustment_amount, 0) ELSE 0 END) AS fa_positive_deprn,
               SUM(CASE WHEN ds.deprn_amount - NVL(ds.deprn_adjustment_amount, 0) < 0 THEN ds.deprn_amount - NVL(ds.deprn_adjustment_amount, 0) ELSE 0 END) AS fa_negative_deprn,
               SUM(CASE WHEN ds.deprn_amount - NVL(ds.deprn_adjustment_amount, 0) <> 0 THEN 1 ELSE 0 END) AS fa_nonzero_rows,
               SUM(ds.deprn_amount - NVL(ds.deprn_adjustment_amount, 0)) AS fa_deprn_amount,
               SUM(NVL(ds.deprn_adjustment_amount, 0)) AS fa_catchup_amount
          FROM apps.fa_book_controls@ADG bc2,
               apps.fa_deprn_periods@ADG dp2,
               apps.fa_deprn_summary@ADG ds
         WHERE bc2.set_of_books_id IN (:b02, :b03, :b04)
           AND bc2.date_ineffective IS NULL
           AND (:b05 IS NULL OR bc2.book_class     = :b06)
           AND (:b07 IS NULL OR bc2.book_type_code = :b08)
           AND dp2.book_type_code    = bc2.book_type_code
           AND dp2.period_name       = :b09
           AND ds.book_type_code     = dp2.book_type_code
           AND ds.period_counter     = dp2.period_counter
           AND ds.deprn_source_code  = 'DEPRN'
         GROUP BY ds.book_type_code, ds.period_counter) fa
 WHERE gl.ledger_id        = bc.set_of_books_id
   AND bc.set_of_books_id IN (:b10, :b11, :b12)
   AND bc.date_ineffective IS NULL
   AND (:b13 IS NULL OR bc.book_class     = :b14)
   AND (:b15 IS NULL OR bc.book_type_code = :b16)
   AND ct.calendar_type    = bc.deprn_calendar
   AND dp.book_type_code (+) = bc.book_type_code
   AND dp.period_name    (+) = :b17
   AND fa.book_type_code (+) = dp.book_type_code
   AND fa.period_counter (+) = dp.period_counter
 ORDER BY gl.ledger_id, bc.book_class, bc.book_type_code~';
  c_f2 VARCHAR2(32767) := q'~SELECT /*+ DRIVING_SITE(te) LEADING(bc dp te e ah xl) FULL(te) USE_NL(e ah xl)
           INDEX(e XLA_EVENTS_U2) INDEX(ah XLA_AE_HEADERS_N2) INDEX(xl XLA_AE_LINES_U1) */
       te.ledger_id,
       te.source_id_char_1 AS book_type_code,
       te.source_id_int_2  AS period_counter,
       COUNT(DISTINCT e.event_id) AS deprn_events,
       COUNT(DISTINCT CASE WHEN e.event_status_code IN ('U', 'I') THEN e.event_id END) AS unaccounted_events,
       COUNT(DISTINCT CASE WHEN ah.accounting_entry_status_code <> 'F' THEN ah.ae_header_id END) AS entries_not_final,
       COUNT(DISTINCT CASE WHEN ah.accounting_entry_status_code = 'F'
                            AND (NVL(ah.gl_transfer_status_code, 'N') <> 'Y' OR ah.group_id IS NULL)
                           THEN ah.ae_header_id END) AS entries_not_transferred,
       LISTAGG(DISTINCT CASE WHEN ah.accounting_entry_status_code = 'F'
                              AND ah.gl_transfer_status_code = 'Y'
                              AND ah.group_id IS NOT NULL
                             THEN TO_CHAR(ah.group_id) END, ',')
         WITHIN GROUP (ORDER BY ah.group_id) AS group_ids_csv,
       COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN 1 END) AS sla_expense_lines,
       CASE WHEN COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN 1 END) > 0
            THEN SUM(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN NVL(xl.accounted_dr, 0) ELSE 0 END)
       END AS sla_expense_dr,
       CASE WHEN COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN 1 END) > 0
            THEN SUM(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN NVL(xl.accounted_cr, 0) ELSE 0 END)
       END AS sla_expense_cr,
       CASE WHEN COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN 1 END) > 0
            THEN SUM(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL THEN NVL(xl.accounted_dr, 0) - NVL(xl.accounted_cr, 0) ELSE 0 END)
       END AS sla_expense_net,
       COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL
                   AND (ah.period_name <> dp.period_name OR ah.period_name IS NULL) THEN 1 END) AS sla_period_mismatch_lines,
       COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL
                   AND NOT EXISTS (
                     SELECT 1
                       FROM apps.gl_import_references@ADG ir,
                            apps.gl_je_lines@ADG          jl,
                            apps.gl_je_headers@ADG        jh
                      WHERE ir.gl_sl_link_id    = xl.gl_sl_link_id
                        AND ir.gl_sl_link_table = xl.gl_sl_link_table
                        AND jl.je_header_id     = ir.je_header_id
                        AND jl.je_line_num      = ir.je_line_num
                        AND jh.je_header_id     = jl.je_header_id
                        AND jh.ledger_id        = te.ledger_id
                        AND jh.period_name      = dp.period_name
                        AND jh.je_source        = 'Assets'
                        AND jh.je_category      = 'Depreciation'
                        AND jh.actual_flag      = 'A'
                        AND jh.status           = 'P') THEN 1 END) AS sla_unlinked_lines,
       COUNT(CASE WHEN ah.accounting_entry_status_code = 'F' AND xl.ae_header_id IS NOT NULL
                   AND NOT EXISTS (
                     SELECT 1
                       FROM apps.fa_deprn_summary@ADG ds
                      WHERE ds.book_type_code    = te.source_id_char_1
                        AND ds.period_counter    = te.source_id_int_2
                        AND ds.asset_id          = te.source_id_int_1
                        AND ds.deprn_source_code = 'DEPRN') THEN 1 END) AS orphan_asset_lines
  FROM apps.fa_book_controls@ADG         bc,
       apps.fa_deprn_periods@ADG         dp,
       apps.xla_transaction_entities@ADG te,
       apps.xla_events@ADG               e,
       apps.xla_ae_headers@ADG           ah,
       apps.xla_ae_lines@ADG             xl
 WHERE bc.set_of_books_id IN (:b01, :b02, :b03)
   AND bc.date_ineffective IS NULL
   AND (:b04 IS NULL OR bc.book_class     = :b05)
   AND (:b06 IS NULL OR bc.book_type_code = :b07)
   AND dp.book_type_code   = bc.book_type_code
   AND dp.period_name      = :b08
   AND te.application_id   = 140
   AND te.entity_code      = 'DEPRECIATION'
   AND te.ledger_id        = bc.set_of_books_id
   AND te.source_id_char_1 = bc.book_type_code
   AND te.source_id_int_2  = dp.period_counter
   AND e.application_id    = 140
   AND e.entity_id         = te.entity_id
   AND ah.application_id (+) = 140
   AND ah.event_id       (+) = e.event_id
   AND ah.ledger_id      (+) = te.ledger_id
   AND xl.application_id (+) = 140
   AND xl.ae_header_id   (+) = ah.ae_header_id
   AND xl.accounting_class_code (+) = 'EXPENSE'
 GROUP BY te.ledger_id, te.source_id_char_1, te.source_id_int_2~';
  c_f3 VARCHAR2(32767) := q'~SELECT /*+ DRIVING_SITE(h) */
       h.ledger_id,
       b.group_id,
       h.je_header_id,
       h.status,
       h.running_total_accounted_dr,
       b.name || ' [' || b.status || ']' AS batch_label
  FROM apps.gl_je_headers@ADG h,
       apps.gl_je_batches@ADG b
 WHERE h.period_name = :b01
   AND h.je_category = 'Depreciation'
   AND h.je_source   = 'Assets'
   AND h.actual_flag = 'A'
   AND h.ledger_id   IN (:b02, :b03, :b04)
   AND b.je_batch_id = h.je_batch_id
   AND b.group_id IS NOT NULL
 ORDER BY b.name || ' [' || b.status || ']'~';
  c_f4 VARCHAR2(32767) := q'~SELECT /*+ DRIVING_SITE(jl) NO_MERGE(jh) NO_MERGE(m) NO_PUSH_PRED(m) */
       jh.ledger_id,
       jh.group_id,
       jh.status,
       CASE
         WHEN m.reference_rows IS NOT NULL
          AND m.unresolved_refs = 0
          AND m.class_count     = 1
          AND m.book_count      = 1
          AND m.period_count    = 1
          AND m.ledger_count    = 1
          AND m.min_application = 140
          AND m.max_application = 140
          AND m.min_entity      = 'DEPRECIATION'
          AND m.max_entity      = 'DEPRECIATION'
          AND m.ledger_id       = jh.ledger_id
         THEN 'Y'
         ELSE 'N'
       END AS is_clean_140,
       m.book_type_code,
       m.period_counter,
       m.accounting_class_code,
       COUNT(*) AS line_cnt,
       SUM(NVL(jl.accounted_dr, 0)) AS sum_dr,
       SUM(NVL(jl.accounted_cr, 0)) AS sum_cr,
       SUM(NVL(jl.accounted_dr, 0) - NVL(jl.accounted_cr, 0)) AS sum_net
  FROM (SELECT /*+ NO_MERGE */
               h.ledger_id,
               h.je_header_id,
               h.status,
               b.group_id
          FROM apps.gl_je_headers@ADG h,
               apps.gl_je_batches@ADG b
         WHERE h.period_name = :b01
           AND h.je_source   = 'Assets'
           AND h.je_category = 'Depreciation'
           AND h.actual_flag = 'A'
           AND h.ledger_id   IN (:b02, :b03, :b04)
           AND b.je_batch_id = h.je_batch_id
           AND b.group_id IS NOT NULL) jh,
       apps.gl_je_lines@ADG jl,
       (SELECT /*+ NO_MERGE LEADING(h b ir xl ah te) USE_NL(ir xl ah te) INDEX(xl XLA_AE_LINES_N4) */
               ir.je_header_id,
               ir.je_line_num,
               COUNT(*) AS reference_rows,
               COUNT(CASE WHEN xl.ae_header_id IS NULL OR te.entity_id IS NULL THEN 1 END) AS unresolved_refs,
               COUNT(DISTINCT xl.accounting_class_code) AS class_count,
               MIN(xl.accounting_class_code) AS accounting_class_code,
               COUNT(DISTINCT te.source_id_char_1) AS book_count,
               MIN(te.source_id_char_1) AS book_type_code,
               COUNT(DISTINCT te.source_id_int_2) AS period_count,
               MIN(te.source_id_int_2) AS period_counter,
               COUNT(DISTINCT te.ledger_id) AS ledger_count,
               MIN(te.ledger_id) AS ledger_id,
               MIN(te.application_id) AS min_application,
               MAX(te.application_id) AS max_application,
               MIN(te.entity_code) AS min_entity,
               MAX(te.entity_code) AS max_entity
          FROM apps.gl_je_headers@ADG            h,
               apps.gl_je_batches@ADG            b,
               apps.gl_import_references@ADG     ir,
               apps.xla_ae_lines@ADG             xl,
               apps.xla_ae_headers@ADG           ah,
               apps.xla_transaction_entities@ADG te
         WHERE h.period_name = :b05
           AND h.je_source   = 'Assets'
           AND h.je_category = 'Depreciation'
           AND h.actual_flag = 'A'
           AND h.ledger_id   IN (:b06, :b07, :b08)
           AND b.je_batch_id = h.je_batch_id
           AND b.group_id IS NOT NULL
           AND ir.je_header_id       = h.je_header_id
           AND xl.application_id (+) = 140
           AND xl.gl_sl_link_id  (+) = ir.gl_sl_link_id
           AND xl.gl_sl_link_table (+) = ir.gl_sl_link_table
           AND ah.application_id (+) = xl.application_id
           AND ah.ae_header_id   (+) = xl.ae_header_id
           AND te.application_id (+) = ah.application_id
           AND te.entity_id      (+) = ah.entity_id
         GROUP BY ir.je_header_id, ir.je_line_num) m
 WHERE jl.je_header_id    = jh.je_header_id
   AND m.je_header_id (+) = jl.je_header_id
   AND m.je_line_num  (+) = jl.je_line_num
 GROUP BY jh.ledger_id, jh.group_id, jh.status,
          CASE
            WHEN m.reference_rows IS NOT NULL
             AND m.unresolved_refs = 0
             AND m.class_count     = 1
             AND m.book_count      = 1
             AND m.period_count    = 1
             AND m.ledger_count    = 1
             AND m.min_application = 140
             AND m.max_application = 140
             AND m.min_entity      = 'DEPRECIATION'
             AND m.max_entity      = 'DEPRECIATION'
             AND m.ledger_id       = jh.ledger_id
            THEN 'Y'
            ELSE 'N'
          END,
          m.book_type_code, m.period_counter, m.accounting_class_code~';
  c_shared VARCHAR2(4000) :=
        'SELECT /*+ DRIVING_SITE(shared_ah) LEADING(shared_ah shared_te) USE_NL(shared_te) ' ||
        '           INDEX(shared_ah XLA_AE_HEADERS_N1) INDEX(shared_te XLA_TRANSACTION_ENTITIES_U1) */ ' ||
        '       COUNT(DISTINCT shared_te.source_id_char_1) ' ||
        '  FROM apps.xla_ae_headers@ADG shared_ah, ' ||
        '       apps.xla_transaction_entities@ADG shared_te ' ||
        ' WHERE shared_ah.application_id = 140 ' ||
        '   AND shared_ah.ledger_id = :b01 ' ||
        '   AND shared_ah.group_id = :b02 ' ||
        '   AND shared_ah.accounting_entry_status_code = ''F'' ' ||
        '   AND shared_ah.gl_transfer_status_code = ''Y'' ' ||
        '   AND shared_te.application_id = 140 ' ||
        '   AND shared_te.entity_id = shared_ah.entity_id ' ||
        '   AND shared_te.ledger_id = shared_ah.ledger_id ' ||
        '   AND shared_te.entity_code = ''DEPRECIATION''';
  l_period VARCHAR2(30) := '&p_period';
  l_class  VARCHAR2(30) := 'CORPORATE';
  l_book   VARCHAR2(30) := NULL;
  l_b1 NUMBER; l_b2 NUMBER; l_b3 NUMBER;
  type t_set is table of varchar2(40); l_sets t_set := t_set('1003,1003,1003','5001,5001,5001','10001,10001,10001','1003,5001,10001');
  rc SYS_REFCURSOR; c INTEGER; n PLS_INTEGER; t0 PLS_INTEGER;
  l_led NUMBER; l_csv VARCHAR2(4000); l_cnt NUMBER; l_ng PLS_INTEGER := 0; l_tsh PLS_INTEGER := 0;
  type t_g is table of number index by pls_integer; gl t_g; gg t_g;
  function cnt(p_rc in out sys_refcursor) return pls_integer is
    cc integer := dbms_sql.to_cursor_number(p_rc); k pls_integer := 0; nc integer; dt dbms_sql.desc_tab; v varchar2(4000);
  begin
    dbms_sql.describe_columns(cc, nc, dt);
    for j in 1 .. nc loop dbms_sql.define_column(cc, j, v, 4000); end loop;
    while dbms_sql.fetch_rows(cc) > 0 loop k := k + 1; end loop;
    dbms_sql.close_cursor(cc); return k;
  end;
  procedure p(lbl varchar2, rows pls_integer, cs pls_integer) is
  begin dbms_output.put_line(rpad(lbl,10)||' ledgers='||l_b1||'/'||l_b2||'/'||l_b3||' '||l_period||' rows='||rows||' secs='||to_char(cs/100,'990.00')); end;
begin
for si in 1 .. l_sets.count loop
  l_b1 := to_number(regexp_substr(l_sets(si),'[0-9]+',1,1)); l_b2 := to_number(regexp_substr(l_sets(si),'[0-9]+',1,2)); l_b3 := to_number(regexp_substr(l_sets(si),'[0-9]+',1,3));
for r in 1 .. 2 loop
  l_ng := 0;
  t0 := dbms_utility.get_time;
  select count(*) into n from table(xxme_fa_close_pkg.get_close_status(l_period, l_b1||':'||l_b2||':'||l_b3, l_class));
  p('WHOLE r'||r, n, dbms_utility.get_time - t0);
  t0 := dbms_utility.get_time;
  open rc for c_f1 using l_period, l_b1,l_b2,l_b3,l_class,l_class,l_book,l_book,l_period, l_b1,l_b2,l_b3,l_class,l_class,l_book,l_book,l_period;
  n := cnt(rc); p('F1', n, dbms_utility.get_time - t0);
  t0 := dbms_utility.get_time;
  open rc for c_f2 using l_b1,l_b2,l_b3,l_class,l_class,l_book,l_book,l_period;
  c := dbms_sql.to_cursor_number(rc);
  declare nc integer; dt dbms_sql.desc_tab; v varchar2(4000); begin
    dbms_sql.describe_columns(c, nc, dt);
    for j in 1 .. nc loop dbms_sql.define_column(c, j, v, 4000); end loop; end;
  n := 0;
  while dbms_sql.fetch_rows(c) > 0 loop
    n := n + 1; dbms_sql.column_value(c, 1, l_csv); l_led := to_number(l_csv); dbms_sql.column_value(c, 8, l_csv);
    for i in 1 .. nvl(regexp_count(l_csv, '[^,]+'),0) loop
      l_ng := l_ng + 1; gl(l_ng) := l_led; gg(l_ng) := to_number(regexp_substr(l_csv, '[^,]+', 1, i));
    end loop;
  end loop;
  dbms_sql.close_cursor(c);
  p('F2', n, dbms_utility.get_time - t0);
  t0 := dbms_utility.get_time;
  for i in 1 .. l_ng loop
    execute immediate c_shared into l_cnt using gl(i), gg(i);
  end loop;
  p('SHARED', l_ng, dbms_utility.get_time - t0);
  t0 := dbms_utility.get_time;
  open rc for c_f3 using l_period, l_b1, l_b2, l_b3;
  n := cnt(rc); p('F3', n, dbms_utility.get_time - t0);
  t0 := dbms_utility.get_time;
  open rc for c_f4 using l_period, l_b1, l_b2, l_b3, l_period, l_b1, l_b2, l_b3;
  n := cnt(rc); p('F4', n, dbms_utility.get_time - t0);
end loop;
end loop;
end;
/

prompt
prompt ==== D. Other realistic parameter combinations (all 3 ledgers) ====
prompt -- combo ledgers='1003:5001:10001' period='DEC-2026' class='CORPORATE'
select 'combo' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('DEC-2026', '1003:5001:10001', 'CORPORATE')) q;
prompt -- combo ledgers='1003:5001:10001' period='OCT-2026' class='CORPORATE'
select 'combo' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('OCT-2026', '1003:5001:10001', 'CORPORATE')) q;
prompt -- combo ledgers='1003:5001:10001' period='AUG-2026' class='CORPORATE'
select 'combo' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('AUG-2026', '1003:5001:10001', 'CORPORATE')) q;
prompt -- combo ledgers='1003:5001:10001' period='JAN-2027' class='CORPORATE'
select 'combo' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('JAN-2027', '1003:5001:10001', 'CORPORATE')) q;
prompt -- combo ledgers='1003:5001:10001' period=null class='CORPORATE'
select 'combo' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status(null, '1003:5001:10001', 'CORPORATE')) q;
prompt -- tax ledgers='1003:5001:10001' period='&p_period' class='TAX'
select 'tax' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', '1003:5001:10001', 'TAX')) q;
prompt -- nullcls ledgers=null period='&p_period' class=null
select 'nullcls' tag, count(*) n, sum(q.fa_deprn_amount) fa_amt, sum(q.sla_expense_net) sla_net, sum(q.gl_posted_expense_net) gl_net,
       sum(q.gl_line_count) gl_lines, sum(ora_hash(q.LEDGER_ID||'|'||q.LEDGER_NAME||'|'||q.CURRENCY_CODE||'|'||q.BOOK_TYPE_CODE||'|'||q.BOOK_CLASS||'|'||q.DEPRN_CALENDAR||'|'||q.PERIOD_NAME||'|'||q.PERIOD_STATUS||'|'||to_char(q.PERIOD_CLOSE_DATE,'YYYYMMDDHH24MISS')||'|'||q.DEPRN_RUN||'|'||q.FA_SUMMARY_ROWS||'|'||q.FA_NONZERO_ROWS||'|'||q.FA_DEPRN_AMOUNT||'|'||q.FA_CATCHUP_AMOUNT||'|'||q.FA_POSITIVE_DEPRN||'|'||q.FA_NEGATIVE_DEPRN||'|'||q.DEPRN_EVENTS||'|'||q.UNACCOUNTED_EVENTS||'|'||q.ENTRIES_NOT_FINAL||'|'||q.ENTRIES_NOT_TRANSFERRED||'|'||q.GL_GROUPS_EXPECTED||'|'||q.GL_GROUPS_MISSING||'|'||q.GL_SHARED_GROUPS||'|'||q.GL_JOURNALS||'|'||q.GL_UNPOSTED||'|'||q.GL_JOURNAL_DR_TOTAL||'|'||q.FA_VS_GL_DR_DIFF||'|'||q.ACTIVITY_NOTE||'|'||q.CLOSE_STATUS||'|'||q.SLA_EXPENSE_DR||'|'||q.SLA_EXPENSE_CR||'|'||q.SLA_EXPENSE_NET||'|'||q.SLA_EXPENSE_LINES||'|'||q.ORPHAN_ASSET_LINES||'|'||q.SLA_PERIOD_MISMATCH_LINES||'|'||q.SLA_UNLINKED_LINES||'|'||q.GL_POSTED_EXPENSE_DR||'|'||q.GL_POSTED_EXPENSE_CR||'|'||q.GL_POSTED_EXPENSE_NET||'|'||q.GL_LINE_COUNT||'|'||q.GL_MAPPING_ISSUES||'|'||q.GL_POSTED_EXPENSE_LINES||'|'||q.FA_VS_GL_EXPENSE_DIFF||'|'||q.RECONCILIATION_STATUS)) h1, sum(ora_hash(q.gl_batch_names)) h2
  from table(xxme_fa_close_pkg.get_close_status('&p_period', null, null)) q;

prompt
prompt ==== E. Candidate: none. No _V2 package was written (see 05_fa_close_FINDINGS.md). ====
exit

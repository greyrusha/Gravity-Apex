--------------------------------------------------------------------------------
-- 07_run_tests.sql — Gate G5 DML: Execute All Enabled Retrieval Tests (CANDIDATE)
-- Target: APEXQ_AWS (schema GL_ACCOUNTS)
-- Note: Runs in CANDIDATE scope only. Does NOT publish.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 500
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. RUN ALL ENABLED RETRIEVAL TESTS (SCOPE = CANDIDATE)
prompt ========================================================================

declare
  l_t0         timestamp;
  l_t1         timestamp;
  l_batch_id   number;
  l_req_passed number;
  l_req_total  number;
  l_all_passed number;
  l_all_total  number;
  l_elapsed_s  number;
begin
  l_t0 := systimestamp;
  xxme_kb_pkg.run_tests(
    p_scope        => 'CANDIDATE',
    p_run_batch_id => l_batch_id,
    p_passed       => l_req_passed,
    p_total        => l_req_total
  );
  commit;
  l_t1 := systimestamp;

  select count(case when tr.passed='Y' then 1 end),
         count(*)
  into l_all_passed,
       l_all_total
  from xxme_kb_test_run tr
  where
  tr.run_batch_id=l_batch_id;

  l_elapsed_s := round(
    extract(day from (l_t1-l_t0))*86400 +
    extract(hour from (l_t1-l_t0))*3600 +
    extract(minute from (l_t1-l_t0))*60 +
    extract(second from (l_t1-l_t0)),
    3
  );

  dbms_output.put_line('Run batch ID     : '||l_batch_id);
  dbms_output.put_line('Required tests   : '||l_req_passed||' / '||l_req_total||' ('||
    case when l_req_total>0 then round(l_req_passed*100/l_req_total,1) else 0 end||'%)');
  dbms_output.put_line('All enabled tests: '||l_all_passed||' / '||l_all_total);
  dbms_output.put_line('Elapsed seconds  : '||l_elapsed_s);
end;
/

prompt ========================================================================
prompt 2. SUMMARY BY TEST TYPE (LATEST CANDIDATE BATCH)
prompt ========================================================================

column test_type format a15

with latest_batch as (
  select max(tr.run_batch_id) as batch_id
  from xxme_kb_test_run tr
  where
  tr.scope='CANDIDATE'
)
select kt.test_type,
       count(*) as total_tests,
       count(case when kt.is_required='Y' then 1 end) as req_tests,
       count(case when kt.is_required='Y' and tr.passed='Y' then 1 end) as req_passed,
       count(case when tr.passed='Y' then 1 end) as all_passed,
       count(case when tr.passed='N' then 1 end) as all_failed
from xxme_kb_test_run tr
join latest_batch lb
  on lb.batch_id=tr.run_batch_id
join xxme_kb_test kt
  on kt.test_id=tr.test_id
group by kt.test_type
order by kt.test_type;

prompt ========================================================================
prompt 3. DETAILED RESULTS FOR EVERY TEST (LATEST CANDIDATE BATCH)
prompt ========================================================================

column test_code          format a12
column module             format a8
column is_required        format a3
column result             format a4
column expected_item_keys format a55
column top_item_keys      format a95
column top_distances      format a45

with latest_batch as (
  select max(tr.run_batch_id) as batch_id
  from xxme_kb_test_run tr
  where
  tr.scope='CANDIDATE'
)
select kt.test_code,
       kt.test_type,
       kt.module,
       kt.is_required,
       case tr.passed when 'Y' then 'PASS' else 'FAIL' end as result,
       kt.expected_item_keys,
       tr.top_item_keys,
       tr.top_distances
from xxme_kb_test_run tr
join latest_batch lb
  on lb.batch_id=tr.run_batch_id
join xxme_kb_test kt
  on kt.test_id=tr.test_id
order by kt.test_type,kt.test_code;

prompt ========================================================================
prompt 4. FAILURES DETAIL (IF ANY)
prompt ========================================================================

column question format a80
column note     format a80

with latest_batch as (
  select max(tr.run_batch_id) as batch_id
  from xxme_kb_test_run tr
  where
  tr.scope='CANDIDATE'
)
select kt.test_code,
       kt.test_type,
       kt.is_required,
       kt.question,
       kt.expected_item_keys,
       tr.top_item_keys,
       tr.top_distances,
       kt.note
from xxme_kb_test_run tr
join latest_batch lb
  on lb.batch_id=tr.run_batch_id
join xxme_kb_test kt
  on kt.test_id=tr.test_id
where
tr.passed='N'
order by kt.is_required desc,kt.test_code;

prompt ========================================================================
prompt END OF 07_run_tests.sql
prompt ========================================================================

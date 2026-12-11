--------------------------------------------------------------------------------
-- 00_precheck.sql - Gate H0 Read-Only Precheck for App 128 KB Fixes v1
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai)
-- Read-only: performs SELECT queries only.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. SESSION CONTEXT AND XXME_KB OBJECT STATUS
prompt ========================================================================

select user as session_user,
       sys_context('USERENV','DB_NAME') as db_name,
       to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS') as checked_at
from dual;

column object_name format a35
column object_type format a20
column status      format a12

select uo.object_type,
       uo.object_name,
       uo.status
from user_objects uo
where
uo.object_name like 'XXME_KB%'
order by uo.object_type,uo.object_name;

select count(*) as xxme_kb_object_count,
       count(case when uo.status='VALID' then 1 end) as valid_count,
       count(case when uo.status<>'VALID' then 1 end) as invalid_count
from user_objects uo
where
uo.object_name like 'XXME_KB%';

column name format a30
column type format a20
column text format a100

select ue.name,
       ue.type,
       ue.line,
       ue.position,
       ue.text
from user_errors ue
where
ue.name like 'XXME_KB%'
order by ue.name,ue.type,ue.sequence;

prompt ========================================================================
prompt 2. CURRENT KB ITEM, CHUNK, PUBLISH LOG AND TEST COUNTS + SHA-256 DIGEST
prompt ========================================================================

select count(*) as current_items,
       count(case when r.embedding_status='EMBEDDED' then 1 end) as embedded_items,
       count(case when r.embedding_status='PENDING' then 1 end) as pending_items,
       count(case when r.is_published='Y' then 1 end) as published_items,
       count(case when r.review_status='DRAFT' then 1 end) as draft_items,
       count(case when r.review_status='APPROVED' then 1 end) as approved_items
from xxme_kb_review_v r;

select (select count(*) from xxme_kb_item i) as total_item_rows,
       (select count(*) from xxme_kb_chunk c where c.is_published='Y') as published_chunk_rows,
       (select count(*) from xxme_kb_publish_log pl) as publish_log_rows,
       (select count(*) from xxme_kb_test kt) as total_tests,
       (select count(*) from xxme_kb_test kt where kt.enabled_flag='Y' and kt.is_required='Y') as enabled_required_tests
from dual;

column digest_sha256 format a64

declare
  l_payload clob;
  l_digest  varchar2(64);
begin
  select json_arrayagg(
           json_object(
             'k' value i.item_key,
             'v' value i.version_no,
             'h' value i.content_hash,
             's' value i.item_status,
             'r' value i.review_status
           )
           order by i.item_key
           returning clob
         )
  into l_payload
  from xxme_kb_item i
  where
  i.is_current='Y';

  l_digest := rawtohex(dbms_crypto.hash(l_payload,dbms_crypto.hash_sh256));
  dbms_output.put_line('PRECHECK_CURRENT_ITEMS_SHA256='||l_digest);
end;
/

select tr.run_batch_id,
       tr.scope,
       count(*) as total_runs,
       count(case when kt.is_required='Y' then 1 end) as required_runs,
       count(case when kt.is_required='Y' and tr.passed='Y' then 1 end) as required_passed,
       to_char(min(tr.run_at),'YYYY-MM-DD HH24:MI:SS') as min_run_at,
       to_char(max(tr.run_at),'YYYY-MM-DD HH24:MI:SS') as max_run_at
from xxme_kb_test_run tr
join xxme_kb_test kt
  on kt.test_id=tr.test_id
where
tr.scope='CANDIDATE'
group by tr.run_batch_id,tr.scope
order by tr.run_batch_id desc;

prompt ========================================================================
prompt 3. APP 128 FEATURE_AI BUILD OPTION, PAGES 96-99 AND NAVIGATION MENU
prompt ========================================================================

column build_option_name   format a25
column build_option_status format a15

select bo.build_option_id,
       bo.build_option_name,
       bo.build_option_status
from apex_application_build_options bo
where
bo.application_id=128 and
bo.build_option_name='FEATURE_AI';

column page_name            format a35
column build_option         format a20
column authorization_scheme format a30

select p.page_id,
       p.page_name,
       p.build_option,
       p.authorization_scheme
from apex_application_pages p
where
p.application_id=128 and
p.page_id in (96,97,98,99)
order by p.page_id;

column list_name       format a25
column entry_text      format a35
column entry_target    format a55

select l.list_id,
       l.list_name,
       l.list_type
from apex_application_lists l
where
l.application_id=128 and
l.list_name='Navigation Menu';

select e.list_id,
       e.list_entry_id,
       e.display_sequence,
       e.entry_text,
       e.entry_target,
       e.build_option,
       e.authorization_scheme
from apex_application_list_entries e
where
e.application_id=128 and
e.list_name='Navigation Menu' and
(e.build_option is not null or
 e.entry_text like '%Knowledge%' or
 e.entry_target like '%:96:%' or
 e.entry_target like '%:97:%' or
 e.entry_target like '%:98:%' or
 e.entry_target like '%:99:%')
order by e.display_sequence,e.list_entry_id;

prompt ========================================================================
prompt END OF 00_precheck.sql
prompt ========================================================================

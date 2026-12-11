--------------------------------------------------------------------------------
-- 03_views.sql — Gate G2 DDL: Views for App 128 Knowledge Manager Pages 96-99
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Rollback: @03_views_rollback.sql
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on

prompt ========================================================================
prompt 1. CREATE VIEW XXME_KB_REVIEW_V
prompt ========================================================================

-- One row per current item with embedding/publish status, char/token counts, and version count.
create or replace view xxme_kb_review_v as
select i.item_id,
       i.item_key,
       i.version_no,
       i.is_current,
       i.corpus_version,
       i.title,
       i.module,
       i.knowledge_type,
       i.source,
       i.item_status,
       i.mandatory,
       i.excel_ids,
       i.conflict_ids,
       i.app120_item_id,
       i.review_flag,
       i.content,
       i.content_hash,
       i.review_status,
       i.review_comment,
       i.reviewed_by,
       i.reviewed_at,
       i.change_note,
       i.created_by,
       i.created_at,
       case
         when i.item_status='RETIRED' then 'RETIRED'
         when c.chunk_id is not null and
              c.content_hash=i.content_hash and
              c.embedding is not null
         then 'EMBEDDED'
         else 'PENDING'
       end as embedding_status,
       case
         when c.chunk_id is not null and
              c.content_hash=i.content_hash and
              c.is_published='Y'
         then 'Y'
         else 'N'
       end as is_published,
       c.embedded_at,
       c.published_at,
       c.published_by,
       length(i.content) as char_count,
       ceil(length(i.content)/4) as est_tokens,
       (
         select count(*)
         from xxme_kb_item v
         where
         v.item_key=i.item_key
       ) as version_count
from xxme_kb_item i
left join xxme_kb_chunk c
  on c.item_id=i.item_id and
     c.chunk_no=1
where
i.is_current='Y';

prompt ========================================================================
prompt 2. CREATE VIEW XXME_KB_HISTORY_V
prompt ========================================================================

-- Every version of every item, newest version first per item.
create or replace view xxme_kb_history_v as
select i.item_id,
       i.item_key,
       i.version_no,
       i.is_current,
       i.corpus_version,
       i.title,
       i.module,
       i.knowledge_type,
       i.source,
       i.item_status,
       i.mandatory,
       i.excel_ids,
       i.conflict_ids,
       i.app120_item_id,
       i.review_flag,
       i.content,
       i.content_hash,
       i.review_status,
       i.review_comment,
       i.reviewed_by,
       i.reviewed_at,
       i.change_note,
       i.created_by,
       i.created_at,
       case
         when i.item_status='RETIRED' then 'RETIRED'
         when c.chunk_id is not null and
              c.content_hash=i.content_hash and
              c.embedding is not null
         then 'EMBEDDED'
         else 'PENDING'
       end as embedding_status,
       case
         when c.chunk_id is not null and
              c.content_hash=i.content_hash and
              c.is_published='Y'
         then 'Y'
         else 'N'
       end as is_published,
       c.embedded_at,
       c.published_at,
       c.published_by,
       length(i.content) as char_count,
       ceil(length(i.content)/4) as est_tokens
from xxme_kb_item i
left join xxme_kb_chunk c
  on c.item_id=i.item_id and
     c.chunk_no=1
order by i.item_key asc,i.version_no desc;

prompt ========================================================================
prompt 3. CREATE VIEW XXME_KB_TEST_LAST_V
prompt ========================================================================

-- Each saved test with its latest test run result.
create or replace view xxme_kb_test_last_v as
with latest_run as (
  select tr.run_id,
         tr.run_batch_id,
         tr.test_id,
         tr.scope,
         tr.top_item_keys,
         tr.top_distances,
         tr.passed,
         tr.run_by,
         tr.run_at,
         row_number() over (partition by tr.test_id order by tr.run_at desc,tr.run_id desc) as rn,
         count(*) over (partition by tr.test_id) as run_count
  from xxme_kb_test_run tr
)
select kt.test_id,
       kt.test_code,
       kt.question,
       kt.expected_item_keys,
       kt.forbidden_item_keys,
       kt.top_k,
       kt.test_type,
       kt.module,
       kt.is_required,
       kt.enabled_flag,
       kt.note,
       kt.created_by,
       kt.created_at,
       lr.run_id as last_run_id,
       lr.run_batch_id as last_run_batch_id,
       lr.scope as last_scope,
       lr.top_item_keys as last_top_item_keys,
       lr.top_distances as last_top_distances,
       lr.passed as last_passed,
       case lr.passed
         when 'Y' then 'PASS'
         when 'N' then 'FAIL'
         else 'NOT RUN'
       end as last_result,
       lr.run_by as last_run_by,
       lr.run_at as last_run_at,
       nvl(lr.run_count,0) as run_count
from xxme_kb_test kt
left join latest_run lr
  on lr.test_id=kt.test_id and
     lr.rn=1;

prompt ========================================================================
prompt 4. POST-CHECK: VERIFY VIEWS VALID WITH ZERO ERRORS
prompt ========================================================================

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
ue.name in ('XXME_KB_REVIEW_V','XXME_KB_HISTORY_V','XXME_KB_TEST_LAST_V')
order by ue.name,ue.type,ue.sequence;

column object_name format a35
column object_type format a20
column status      format a12

select uo.object_name,
       uo.object_type,
       uo.status
from user_objects uo
where
uo.object_name in ('XXME_KB_REVIEW_V','XXME_KB_HISTORY_V','XXME_KB_TEST_LAST_V')
order by uo.object_type,uo.object_name;

prompt ========================================================================
prompt END OF 03_views.sql
prompt ========================================================================

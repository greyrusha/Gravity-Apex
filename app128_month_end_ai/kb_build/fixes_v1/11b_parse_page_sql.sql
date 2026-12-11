--------------------------------------------------------------------------------
-- 11b_parse_page_sql.sql - Gate H3 Live DB Parse/Execution Check for Pages 96-99
-- Verifies EVERY SQL query, LOV query, and Dynamic Content PL/SQL body on
-- App 128 pages 96, 97, 98, and 99 parses and executes cleanly against GL_ACCOUNTS.
-- Read-only: zero writes.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. PAGE 96 - DYNAMIC CONTENT (kb-summary-cards) AND IR (kb-by-module)
prompt ========================================================================

declare
  l_total           number := 0;
  l_active          number := 0;
  l_out_of_scope    number := 0;
  l_not_applicable  number := 0;
  l_planned         number := 0;
  l_retired         number := 0;
  l_draft           number := 0;
  l_in_review       number := 0;
  l_approved        number := 0;
  l_changes_req     number := 0;
  l_rejected        number := 0;
  l_embedded        number := 0;
  l_pending         number := 0;
  l_published       number := 0;
  l_pub_at          timestamp with time zone;
  l_pub_by          varchar2(255);
  l_pub_items       number;
  l_batch_id        number;
  l_batch_at        timestamp with time zone;
  l_req_passed      number := 0;
  l_req_total       number := 0;
  l_gate            varchar2(30);
  l_html            clob;
begin
  l_gate := xxme_kb_pkg.publish_gate_status('N');

  select count(*),
         nvl(sum(case when r.item_status='ACTIVE' then 1 else 0 end),0),
         nvl(sum(case when r.item_status='OUT_OF_SCOPE' then 1 else 0 end),0),
         nvl(sum(case when r.item_status='NOT_APPLICABLE' then 1 else 0 end),0),
         nvl(sum(case when r.item_status='PLANNED' then 1 else 0 end),0),
         nvl(sum(case when r.item_status='RETIRED' then 1 else 0 end),0),
         nvl(sum(case when r.review_status='DRAFT' then 1 else 0 end),0),
         nvl(sum(case when r.review_status='IN_REVIEW' then 1 else 0 end),0),
         nvl(sum(case when r.review_status='APPROVED' then 1 else 0 end),0),
         nvl(sum(case when r.review_status='CHANGES_REQUESTED' then 1 else 0 end),0),
         nvl(sum(case when r.review_status='REJECTED' then 1 else 0 end),0),
         nvl(sum(case when r.embedding_status='EMBEDDED' then 1 else 0 end),0),
         nvl(sum(case when r.embedding_status='PENDING' then 1 else 0 end),0),
         nvl(sum(case when r.is_published='Y' then 1 else 0 end),0)
  into l_total,l_active,l_out_of_scope,l_not_applicable,l_planned,l_retired,
       l_draft,l_in_review,l_approved,l_changes_req,l_rejected,
       l_embedded,l_pending,l_published
  from xxme_kb_review_v r;

  begin
    select pl.published_at,pl.published_by,pl.items_published
    into l_pub_at,l_pub_by,l_pub_items
    from xxme_kb_publish_log pl
    order by pl.published_at desc,pl.publish_id desc
    fetch first 1 row only;
  exception
    when no_data_found then
      l_pub_at := null;
  end;

  select max(tr.run_batch_id)
  into l_batch_id
  from xxme_kb_test_run tr
  where
  tr.scope='CANDIDATE';

  if l_batch_id is not null then
    select max(tr.run_at),
           nvl(sum(case when kt.is_required='Y' and tr.passed='Y' then 1 else 0 end),0),
           nvl(sum(case when kt.is_required='Y' then 1 else 0 end),0)
    into l_batch_at,l_req_passed,l_req_total
    from xxme_kb_test_run tr
    join xxme_kb_test kt
      on kt.test_id=tr.test_id
    where
    tr.run_batch_id=l_batch_id;
  end if;

  l_html := 'OK:'||l_total||':'||l_gate;
  dbms_output.put_line('P96 kb-summary-cards PASS ('||l_html||')');
end;
/

select count(*) as p96_by_module_rows
from (
  select r.module,
         count(*) as item_count,
         sum(case when r.item_status='ACTIVE' then 1 else 0 end) as active_count,
         sum(case when r.review_status='APPROVED' then 1 else 0 end) as approved_count,
         sum(case when r.review_status='DRAFT' then 1 else 0 end) as draft_count,
         sum(case when r.review_status='CHANGES_REQUESTED' then 1 else 0 end) as changes_requested_count,
         sum(case when r.embedding_status='PENDING' then 1 else 0 end) as pending_embedding_count,
         sum(case when r.is_published='Y' then 1 else 0 end) as published_count
  from xxme_kb_review_v r
  where
  1=0
  group by r.module
  order by r.module
);

prompt ========================================================================
prompt 2. PAGE 97 - IR (kb-item-list), LOV (P97_FLT_SOURCE) AND LOAD SELECT
prompt ========================================================================

select count(*) as p97_item_list_rows
from (
  select r.item_id,
         r.item_key,
         r.title,
         r.module,
         r.knowledge_type,
         r.source,
         r.item_status,
         r.review_status,
         r.version_no,
         r.embedding_status,
         r.is_published,
         r.excel_ids,
         r.conflict_ids,
         r.char_count,
         r.created_by,
         r.created_at
  from xxme_kb_review_v r
  where
  1=0
  order by r.module,r.item_key
);

select count(*) as p97_source_lov_rows
from (
  select distinct r.source d,r.source r
  from xxme_kb_review_v r
  where
  1=0
  order by r.source
);

declare
  l_cnt pls_integer;
begin
  select count(*)
  into l_cnt
  from (
    select r.item_id,r.item_key,r.module,r.knowledge_type,r.source,
           r.version_no,r.excel_ids,r.conflict_ids,r.review_flag,
           r.title,r.content,r.item_status,r.review_status,r.review_comment
    from xxme_kb_review_v r
    where
    r.item_id=-1
  );
  dbms_output.put_line('P97 load-selected-item query PASS (rows='||l_cnt||')');
end;
/

prompt ========================================================================
prompt 3. PAGE 98 - SEARCH, SAVED TESTS, RUN HISTORY AND PUBLISH GATE STATUS
prompt ========================================================================

select count(*) as p98_search_rows
from (
  select s.rank_no,
         s.item_key,
         s.title,
         s.module,
         to_char(round(s.distance,4),'FM90.0000') as distance_fmt,
         s.item_status,
         s.review_status,
         s.is_published,
         s.chunk_text
  from table(
    xxme_kb_pkg.search(
      p_question => null,
      p_top_k    => 5,
      p_scope    => 'CANDIDATE',
      p_module   => null
    )
  ) s
  where
  1=0
  order by s.rank_no
);

select count(*) as p98_saved_tests_rows
from (
  select t.test_id,
         t.test_code,
         t.test_type,
         t.module,
         t.question,
         t.expected_item_keys,
         t.forbidden_item_keys,
         t.top_k,
         t.is_required,
         t.enabled_flag,
         t.last_result,
         t.last_run_at,
         t.run_count
  from xxme_kb_test_last_v t
  where
  1=0
  order by t.test_code
);

select count(*) as p98_test_run_hist_rows
from (
  select tr.run_batch_id,
         kt.test_code,
         tr.scope,
         case tr.passed when 'Y' then 'PASS' else 'FAIL' end as result_label,
         tr.top_item_keys,
         tr.top_distances,
         tr.run_by,
         tr.run_at
  from xxme_kb_test_run tr
  join xxme_kb_test kt
    on kt.test_id=tr.test_id
  where
  tr.test_id=to_number(null default null on conversion error)
  order by tr.run_at desc,tr.run_id desc
);

declare
  l_gate       varchar2(30);
  l_batch_id   number;
  l_batch_at   timestamp with time zone;
  l_req_passed number := 0;
  l_req_total  number := 0;
  l_approved   number := 0;
  l_draft_elig number := 0;
  l_pub_chunks number := 0;
begin
  l_gate := xxme_kb_pkg.publish_gate_status(nvl(null,'N'));

  select nvl(sum(case when r.review_status='APPROVED' and r.item_status<>'RETIRED' then 1 else 0 end),0),
         nvl(sum(case when r.review_status in ('DRAFT','IN_REVIEW','CHANGES_REQUESTED') and r.item_status<>'RETIRED' then 1 else 0 end),0),
         nvl(sum(case when r.is_published='Y' then 1 else 0 end),0)
  into l_approved,l_draft_elig,l_pub_chunks
  from xxme_kb_review_v r;

  select max(tr.run_batch_id)
  into l_batch_id
  from xxme_kb_test_run tr
  where
  tr.scope='CANDIDATE';

  if l_batch_id is not null then
    select max(tr.run_at),
           nvl(sum(case when kt.is_required='Y' and tr.passed='Y' then 1 else 0 end),0),
           nvl(sum(case when kt.is_required='Y' then 1 else 0 end),0)
    into l_batch_at,l_req_passed,l_req_total
    from xxme_kb_test_run tr
    join xxme_kb_test kt
      on kt.test_id=tr.test_id
    where
    tr.run_batch_id=l_batch_id;
  end if;

  dbms_output.put_line('P98 kb-publish-status PASS (gate='||l_gate||', approved='||l_approved||', draft_elig='||l_draft_elig||')');
end;
/

prompt ========================================================================
prompt 4. PAGE 99 - VERSION HISTORY, COMPARE, LOVS AND PUBLISH LOG
prompt ========================================================================

select count(*) as p99_version_hist_rows
from (
  select h.version_no,
         h.is_current,
         h.item_status,
         h.review_status,
         h.embedding_status,
         h.is_published,
         h.change_note,
         h.created_by,
         h.created_at,
         h.char_count,
         h.content
  from xxme_kb_history_v h
  where
  h.item_key=null
  order by h.version_no desc
);

select count(*) as p99_item_lov_rows
from (
  select r.item_key || ' - ' || r.title d,r.item_key r
  from xxme_kb_review_v r
  where
  1=0
  order by r.item_key
);

select count(*) as p99_revert_lov_rows
from (
  select 'Version ' || h.version_no || ' - ' || h.item_status || ' (' || to_char(h.created_at,'YYYY-MM-DD HH24:MI') || ')' d,
         h.version_no r
  from xxme_kb_history_v h
  where
  h.item_key=null
  order by h.version_no desc
);

declare
  l_cur xxme_kb_history_v%rowtype;
begin
  select h.*
  into l_cur
  from xxme_kb_history_v h
  where
  h.item_key='EXCEL:GL-02' and
  h.is_current='Y';
  dbms_output.put_line('P99 kb-version-compare query PASS (item='||l_cur.item_key||', v='||l_cur.version_no||')');
end;
/

select pl.publish_id,
       pl.published_at,
       pl.published_by,
       pl.items_published,
       pl.include_draft,
       pl.run_batch_id,
       pl.tests_passed,
       pl.tests_total,
       pl.forced_flag,
       pl.note
from xxme_kb_publish_log pl
order by pl.published_at desc,pl.publish_id desc;

prompt ========================================================================
prompt END OF 11b_parse_page_sql.sql
prompt ========================================================================

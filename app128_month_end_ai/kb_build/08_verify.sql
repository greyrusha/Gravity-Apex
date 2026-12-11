--------------------------------------------------------------------------------
-- 08_verify.sql — Gate G11 End-to-End Verification for App 128 Knowledge Base
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Proves:
--   1. Corpus v2 counts (137 current items, 137 embedded 1024 FLOAT32, 0 pending, 0 published)
--   2. Idempotency of xxme_kb_pkg.load_item (0 new versions on unchanged item)
--   3. Full lifecycle round-trip on EXCEL:GL-02: update -> re-embed -> set_review ->
--      retire (excluded from search) -> revert to v1 (restores exact corpus v2 text/hash)
--   4. Validation errors (-20914, -20912) and publish refusal (-20901) without publishing
--   5. Search samples (CANDIDATE unfiltered, CANDIDATE module-filtered, PUBLISHED = 0 rows)
--   6. Database object inventory (XXME_KB_* all VALID; no pre-existing object altered)
--   7. APEX App 115 untouched and App 128 pages 96-99 clean (zero xxme_ai_km refs/errors)
-- Note: Leaves data clean at 137 current items matching corpus v2 text/hash and 0 published.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. CORPUS AND EMBEDDING INTEGRITY CHECKS (BASELINE BEFORE ROUND-TRIP)
prompt ========================================================================

select count(*) as current_items,
       sum(case when r.embedding_status='EMBEDDED' then 1 else 0 end) as embedded_cnt,
       sum(case when r.embedding_status='PENDING' then 1 else 0 end) as pending_cnt,
       sum(case when r.is_published='Y' then 1 else 0 end) as published_cnt
from xxme_kb_review_v r;

select r.source,count(*) as cnt
from xxme_kb_review_v r
group by r.source
order by r.source;

select r.item_status,count(*) as cnt
from xxme_kb_review_v r
group by r.item_status
order by r.item_status;

select count(*) as chunk_rows,
       min(vector_dimension_count(c.embedding)) as min_dims,
       max(vector_dimension_count(c.embedding)) as max_dims,
       min(vector_dimension_format(c.embedding)) as min_fmt,
       max(vector_dimension_format(c.embedding)) as max_fmt,
       sum(case when c.is_published='Y' then 1 else 0 end) as published_chunks
from xxme_kb_chunk c;

prompt ========================================================================
prompt 2. IDEMPOTENCY, LIFECYCLE ROUND-TRIP, VALIDATION & PUBLISH REFUSAL
prompt ========================================================================

declare
  l_orig           xxme_kb_item%rowtype;
  l_ver_before     number;
  l_ver_after      number;
  l_cnt            number;
  l_cur_ver        number;
  l_cur_status     varchar2(20);
  l_cur_rev        varchar2(20);
  l_cur_emb        varchar2(20);
  l_cur_pub        varchar2(1);
  l_cur_hash       varchar2(64);
  l_cur_content    varchar2(4000);
  l_dims           number;
  l_pub_out        number;
  l_pub_log_cnt    number;
  l_pub_chunk_cnt  number;
  l_err_code       number;
  l_err_msg        varchar2(4000);

  procedure assert_true(p_cond boolean, p_msg varchar2) is
  begin
    if not nvl(p_cond,false) then
      raise_application_error(-20999,'ASSERTION FAILED: ' || p_msg);
    end if;
    dbms_output.put_line('PASS: ' || p_msg);
  end assert_true;
begin
  -- Warm up BGE_LARGE_EN_V15
  select vector_dimension_count(vector_embedding(BGE_LARGE_EN_V15 using 'warmup' as data))
    into l_dims
    from dual;
  assert_true(l_dims=1024,'Model warmup returned 1024 dimensions');

  -- Fetch current EXCEL:GL-02 baseline (v1)
  select i.*
    into l_orig
    from xxme_kb_item i
   where i.item_key='EXCEL:GL-02' and
         i.is_current='Y';

  assert_true(l_orig.version_no=1,'EXCEL:GL-02 starts at version 1');

  -- 2a. Idempotency check: load_item with identical values creates 0 new versions
  select count(*) into l_ver_before from xxme_kb_item where item_key='EXCEL:GL-02';

  xxme_kb_pkg.load_item(
    p_item_key       => l_orig.item_key,
    p_title          => l_orig.title,
    p_module         => l_orig.module,
    p_knowledge_type => l_orig.knowledge_type,
    p_source         => l_orig.source,
    p_item_status    => l_orig.item_status,
    p_mandatory      => l_orig.mandatory,
    p_excel_ids      => l_orig.excel_ids,
    p_conflict_ids   => l_orig.conflict_ids,
    p_app120_item_id => l_orig.app120_item_id,
    p_review_flag    => l_orig.review_flag,
    p_content        => l_orig.content,
    p_corpus_version => l_orig.corpus_version,
    p_change_note    => 'G11 idempotency check'
  );

  select count(*) into l_ver_after from xxme_kb_item where item_key='EXCEL:GL-02';
  assert_true(l_ver_after=l_ver_before,'Idempotency: unchanged load_item created 0 new versions');

  -- 2b. update_item -> version 2 + immediate re-embed
  xxme_kb_pkg.update_item(
    p_item_key    => 'EXCEL:GL-02',
    p_title       => l_orig.title,
    p_content     => l_orig.content || chr(10) || 'G11 verification temporary edit.',
    p_item_status => 'ACTIVE',
    p_change_note => 'G11 verify update_item and re-embed'
  );

  select r.version_no,r.item_status,r.review_status,r.embedding_status,r.is_published,
         vector_dimension_count(c.embedding)
    into l_cur_ver,l_cur_status,l_cur_rev,l_cur_emb,l_cur_pub,l_dims
    from xxme_kb_review_v r
    join xxme_kb_chunk c
      on c.item_id=r.item_id and
         c.chunk_no=1
   where r.item_key='EXCEL:GL-02';

  assert_true(l_cur_ver=2,'update_item created version 2');
  assert_true(l_cur_rev='DRAFT','update_item reset review_status to DRAFT');
  assert_true(l_cur_emb='EMBEDDED' and l_dims=1024,'update_item immediately re-embedded (1024 dims)');
  assert_true(l_cur_pub='N','update_item left is_published = N');

  select count(*)
    into l_cnt
    from table(xxme_kb_pkg.search('Are unposted GL journals a blocker?',5,'CANDIDATE','GL')) s
   where s.item_key='EXCEL:GL-02';
  assert_true(l_cnt=1,'Updated v2 EXCEL:GL-02 found in CANDIDATE search');

  -- 2c. set_review (no new version)
  xxme_kb_pkg.set_review('EXCEL:GL-02','IN_REVIEW','G11 verify set_review');
  select r.version_no,r.review_status
    into l_cur_ver,l_cur_rev
    from xxme_kb_review_v r
   where r.item_key='EXCEL:GL-02';
  assert_true(l_cur_ver=2 and l_cur_rev='IN_REVIEW','set_review updated review_status to IN_REVIEW without creating a new version');

  -- 2d. retire_item -> version 3 + excluded from CANDIDATE search
  xxme_kb_pkg.retire_item('EXCEL:GL-02','G11 verify retire_item exclusion from search');
  select r.version_no,r.item_status,r.embedding_status,r.is_published
    into l_cur_ver,l_cur_status,l_cur_emb,l_cur_pub
    from xxme_kb_review_v r
   where r.item_key='EXCEL:GL-02';
  assert_true(l_cur_ver=3 and l_cur_status='RETIRED' and l_cur_emb='RETIRED' and l_cur_pub='N',
              'retire_item created version 3 with item_status=RETIRED, embedding_status=RETIRED, is_published=N');

  select count(*)
    into l_cnt
    from table(xxme_kb_pkg.search('Are unposted GL journals a blocker?',20,'CANDIDATE','GL')) s
   where s.item_key='EXCEL:GL-02';
  assert_true(l_cnt=0,'Retired EXCEL:GL-02 excluded from CANDIDATE search (0 hits)');

  -- 2e. revert_item to version 1 -> version 4 restores exact corpus v2 text, hash, status, embedding
  xxme_kb_pkg.revert_item('EXCEL:GL-02',1,'G11 verify revert back to corpus v2');
  select r.version_no,r.item_status,r.review_status,r.embedding_status,r.is_published,
         r.content_hash,r.content,vector_dimension_count(c.embedding)
    into l_cur_ver,l_cur_status,l_cur_rev,l_cur_emb,l_cur_pub,l_cur_hash,l_cur_content,l_dims
    from xxme_kb_review_v r
    join xxme_kb_chunk c
      on c.item_id=r.item_id and
         c.chunk_no=1
   where r.item_key='EXCEL:GL-02';

  assert_true(l_cur_ver=4 and l_cur_status='ACTIVE' and l_cur_rev='DRAFT' and l_cur_emb='EMBEDDED' and l_dims=1024 and l_cur_pub='N',
              'revert_item created version 4 (ACTIVE, DRAFT, EMBEDDED 1024, unpublished)');
  assert_true(l_cur_hash=l_orig.content_hash and l_cur_content=l_orig.content,
              'revert_item restored exact corpus v2 content and SHA-256 content_hash');

  select count(*)
    into l_cnt
    from table(xxme_kb_pkg.search('Are unposted GL journals a blocker?',5,'CANDIDATE','GL')) s
   where s.item_key='EXCEL:GL-02';
  assert_true(l_cnt=1,'Reverted EXCEL:GL-02 restored in CANDIDATE top-5 search');

  -- 2f. Validation error checks (-20914 and -20912)
  begin
    l_err_code := 0;
    xxme_kb_pkg.create_item('BAD_KEY','Bad Key Test','GL','POLICY','ACTIVE','Test content','G11 negative test');
  exception
    when others then
      l_err_code := sqlcode;
      l_err_msg := sqlerrm;
  end;
  assert_true(l_err_code=-20914,'create_item rejected key without USER: prefix (-20914): ' || l_err_msg);

  begin
    l_err_code := 0;
    xxme_kb_pkg.update_item('EXCEL:GL-02',l_orig.title,l_orig.content,'ACTIVE',null);
  exception
    when others then
      l_err_code := sqlcode;
      l_err_msg := sqlerrm;
  end;
  assert_true(l_err_code=-20916,'update_item rejected null change_note (-20916): ' || l_err_msg);

  -- 2g. Publish refusal check (-20901) WITHOUT publishing
  begin
    l_err_code := 0;
    xxme_kb_pkg.publish(
      p_include_draft => 'N',
      p_note          => 'G11 verify refusal check (must raise -20901)',
      p_force         => 'N',
      p_published     => l_pub_out
    );
  exception
    when others then
      l_err_code := sqlcode;
      l_err_msg := sqlerrm;
  end;
  assert_true(l_err_code=-20901,'publish refused with -20901 when required tests have failures: ' || l_err_msg);

  -- Verify 0 published chunks and 0 publish log rows
  select count(*) into l_pub_log_cnt from xxme_kb_publish_log;
  select count(*) into l_pub_chunk_cnt from xxme_kb_chunk where is_published='Y';
  assert_true(l_pub_log_cnt=0 and l_pub_chunk_cnt=0,'Knowledge remains UNPUBLISHED (0 publish log rows, 0 published chunks)');

  -- Verify total current items = 137 and 0 pending
  select count(*) into l_cnt from xxme_kb_review_v where embedding_status='EMBEDDED';
  assert_true(l_cnt=137,'Total current items = 137, all 137 EMBEDDED');
  select count(*) into l_cnt from xxme_kb_review_v where embedding_status='PENDING';
  assert_true(l_cnt=0,'0 PENDING items');

  commit;
end;
/

prompt ========================================================================
prompt 3. HISTORY AUDIT TRAIL FOR EXCEL:GL-02 (EXPECTED 4 VERSIONS, v4=v1)
prompt ========================================================================

column item_key format a15
column item_status format a10
column review_status format a12
column embedding_status format a10
column change_note format a48
column created_by format a15
column created_at_str format a20

select h.item_key,
       h.version_no,
       h.is_current,
       h.item_status,
       h.review_status,
       h.embedding_status,
       h.is_published,
       h.char_count,
       h.change_note,
       h.created_by,
       to_char(h.created_at,'YYYY-MM-DD HH24:MI:SS') as created_at_str
from xxme_kb_history_v h
where h.item_key='EXCEL:GL-02'
order by h.version_no;

prompt ========================================================================
prompt 4. SEARCH SAMPLES (CANDIDATE UNFILTERED, CANDIDATE FA, PUBLISHED)
prompt ========================================================================

column item_key format a34
column title format a45
column module format a8
column dist format a8

prompt [4a] CANDIDATE unfiltered: "Are unposted GL journals a blocker?"
select s.rank_no,
       s.item_key,
       substr(s.title,1,45) as title,
       s.module,
       to_char(round(s.distance,4),'FM90.0000') as dist,
       s.item_status,
       s.is_published
from table(xxme_kb_pkg.search('Are unposted GL journals a blocker?',5,'CANDIDATE',null)) s
order by s.rank_no;

prompt [4b] CANDIDATE module=FA: "How do I know depreciation has been run?"
select s.rank_no,
       s.item_key,
       substr(s.title,1,45) as title,
       s.module,
       to_char(round(s.distance,4),'FM90.0000') as dist,
       s.item_status,
       s.is_published
from table(xxme_kb_pkg.search('How do I know depreciation has been run?',5,'CANDIDATE','FA')) s
order by s.rank_no;

prompt [4c] PUBLISHED scope (must return 0 rows)
select count(*) as published_search_hits
from table(xxme_kb_pkg.search('Are unposted GL journals a blocker?',5,'PUBLISHED',null)) s;

prompt ========================================================================
prompt 5. DATABASE OBJECT INVENTORY & SAFETY CHECK
prompt ========================================================================

column object_name format a35
column object_type format a20
column status format a10

select uo.object_name,
       uo.object_type,
       uo.status,
       to_char(uo.created,'YYYY-MM-DD HH24:MI:SS') as created_at,
       to_char(uo.last_ddl_time,'YYYY-MM-DD HH24:MI:SS') as last_ddl
from user_objects uo
where uo.object_name like 'XXME_KB%'
order by uo.object_type,uo.object_name;

select count(*) as total_xxme_kb_objects,
       sum(case when uo.status='VALID' then 1 else 0 end) as valid_xxme_kb_objects
from user_objects uo
where uo.object_name like 'XXME_KB%';

select count(*) as total_user_objects,
       sum(case when uo.status<>'VALID' then 1 else 0 end) as invalid_user_objects
from user_objects uo;

select count(*) as user_errors_cnt
from user_errors;

prompt [5b] Non-XXME_KB objects created or modified in the last 24 hours (expected: only ISEQ$$/SYS_LOB/SYS_IL owned by XXME_KB_* tables)
select uo.object_name,
       uo.object_type,
       uo.status,
       to_char(uo.created,'YYYY-MM-DD HH24:MI:SS') as created_at,
       to_char(uo.last_ddl_time,'YYYY-MM-DD HH24:MI:SS') as last_ddl
from user_objects uo
where uo.object_name not like 'XXME_KB%' and
      (uo.created >= sysdate - 1 or uo.last_ddl_time >= sysdate - 1)
order by uo.object_type,uo.object_name;

prompt ========================================================================
prompt 6. APEX APP 115 & APP 128 AUDIT
prompt ========================================================================

select a.application_id,
       a.application_name,
       a.pages,
       to_char(a.last_updated_on,'YYYY-MM-DD HH24:MI:SS') as app_last_updated
from apex_applications a
where a.application_id in (115,128)
order by a.application_id;

column page_name format a35
column authorization_scheme format a26
column build_option format a14

select p.page_id,
       p.page_name,
       p.page_alias,
       p.authorization_scheme,
       p.build_option,
       (select count(*) from apex_application_page_regions r where r.application_id=128 and r.page_id=p.page_id) as regions,
       (select count(*) from apex_application_page_items i where i.application_id=128 and i.page_id=p.page_id) as items,
       (select count(*) from apex_application_page_buttons b where b.application_id=128 and b.page_id=p.page_id) as buttons,
       (select count(*) from apex_application_page_val v where v.application_id=128 and v.page_id=p.page_id) as validations,
       (select count(*) from apex_application_page_proc pr where pr.application_id=128 and pr.page_id=p.page_id) as procs,
       to_char(p.last_updated_on,'YYYY-MM-DD HH24:MI:SS') as last_updated
from apex_application_pages p
where p.application_id=128 and
      p.page_id between 96 and 99
order by p.page_id;

prompt [6b] App 128 pages outside 96-99 updated in the last 24 hours (expected: 0 rows)
select p.page_id,
       p.page_name,
       to_char(p.last_updated_on,'YYYY-MM-DD HH24:MI:SS') as last_updated
from apex_application_pages p
where p.application_id=128 and
      p.page_id not between 96 and 99 and
      p.last_updated_on >= sysdate - 1
order by p.page_id;

prompt [6c] App 115 pages updated in the last 24 hours (expected: 0 rows)
select p.page_id,
       p.page_name,
       to_char(p.last_updated_on,'YYYY-MM-DD HH24:MI:SS') as last_updated
from apex_application_pages p
where p.application_id=115 and
      p.last_updated_on >= sysdate - 1
order by p.page_id;

prompt [6d] Zero legacy xxme_ai_km references or APEX runtime errors on pages 96-99
select 'LEGACY_REGION_REFS' as chk,count(*) as cnt
from apex_application_page_regions r
where r.application_id=128 and r.page_id between 96 and 99 and dbms_lob.instr(lower(r.region_source),'xxme_ai_km')>0
union all
select 'LEGACY_PROC_REFS',count(*)
from apex_application_page_proc pr
where pr.application_id=128 and pr.page_id between 96 and 99 and dbms_lob.instr(lower(pr.process_source),'xxme_ai_km')>0
union all
select 'LEGACY_LOV_REFS',count(*)
from apex_application_page_items i
where i.application_id=128 and i.page_id between 96 and 99 and instr(lower(nvl(i.lov_definition,'x')),'xxme_ai_km')>0
union all
select 'APEX_DEBUG_ERRORS_96_99',count(*)
from apex_debug_messages d
where d.application_id=128 and d.page_id between 96 and 99 and d.message_level<=1 and d.message_timestamp>=systimestamp-interval '60' minute
union all
select 'APEX_ACTIVITY_ERRORS_96_99',count(*)
from apex_workspace_activity_log a
where a.application_id=128 and a.page_id between 96 and 99 and a.error_message is not null and a.view_date>=sysdate-1/24;

prompt ========================================================================
prompt END OF 08_verify.sql
prompt ========================================================================

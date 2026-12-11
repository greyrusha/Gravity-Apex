--------------------------------------------------------------------------------
-- 05_embed.sql — Gate G4 DML: Warm up BGE_LARGE_EN_V15 and Embed All 137 Items
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Note: embed_pending commits per item; leaves all chunks UNPUBLISHED (is_published='N').
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. MODEL WARM-UP AND EMBED_PENDING EXECUTION
prompt ========================================================================

declare
  l_t0         timestamp;
  l_t1         timestamp;
  l_t2         timestamp;
  l_dims       number;
  l_fmt        varchar2(30);
  l_embedded   number;
  l_warmup_sec number;
  l_embed_sec  number;
begin
  -- Warm-up call (pure SQL vector evaluation; no PL/SQL VECTOR variable)
  l_t0 := systimestamp;
  select vector_dimension_count(v.emb),
         vector_dimension_format(v.emb)
  into l_dims,
       l_fmt
  from (
    select vector_embedding(bge_large_en_v15 using 'App 128 KB embedding warm-up' as data) as emb
    from dual
  ) v;
  l_t1 := systimestamp;

  xxme_kb_pkg.embed_pending(
    p_max_items => null,
    p_embedded  => l_embedded
  );
  l_t2 := systimestamp;

  l_warmup_sec := round(
    extract(day from (l_t1-l_t0))*86400 +
    extract(hour from (l_t1-l_t0))*3600 +
    extract(minute from (l_t1-l_t0))*60 +
    extract(second from (l_t1-l_t0)),
    3
  );
  l_embed_sec := round(
    extract(day from (l_t2-l_t1))*86400 +
    extract(hour from (l_t2-l_t1))*3600 +
    extract(minute from (l_t2-l_t1))*60 +
    extract(second from (l_t2-l_t1)),
    3
  );

  dbms_output.put_line('Warm-up   : dims='||l_dims||', format='||l_fmt||', elapsed_sec='||l_warmup_sec);
  dbms_output.put_line('Embedded  : items='||l_embedded||', elapsed_sec='||l_embed_sec||
    case when l_embedded>0 then ', avg_ms_per_item='||round((l_embed_sec*1000)/l_embedded,1) else '' end);
end;
/

prompt ========================================================================
prompt 2. POST-CHECK: VERIFY 137 EMBEDDED, 1024 DIMS, FLOAT32, 0 PENDING, 0 PUBLISHED
prompt ========================================================================

column embedding_status format a20
column is_published     format a12

select rv.embedding_status,
       rv.is_published,
       count(*) as item_count
from xxme_kb_review_v rv
group by rv.embedding_status,rv.is_published
order by rv.embedding_status,rv.is_published;

column dim_format format a15

select count(*) as embedded_chunks,
       min(vector_dimension_count(c.embedding)) as min_dims,
       max(vector_dimension_count(c.embedding)) as max_dims,
       min(vector_dimension_format(c.embedding)) as dim_format,
       count(case when c.embedding is null or vector_dimension_count(c.embedding)<>1024 or vector_dimension_format(c.embedding)<>'FLOAT32' then 1 end) as invalid_vectors,
       count(case when c.is_published='Y' then 1 end) as published_chunks
from xxme_kb_item i
join xxme_kb_chunk c
  on c.item_id=i.item_id and
     c.chunk_no=1
where
i.is_current='Y';

prompt ========================================================================
prompt 3. SMOKE SEARCH CHECK (CANDIDATE vs PUBLISHED)
prompt ========================================================================

column item_key      format a35
column title         format a55
column module        format a10
column item_status   format a15
column review_status format a12

prompt -- 3a. CANDIDATE scope (expect 5 ranked rows)
select s.rank_no,
       s.item_key,
       s.module,
       s.item_status,
       s.is_published,
       round(s.distance,4) as dist,
       s.title
from table(xxme_kb_pkg.search('Are unposted GL journals a blocker for closing the period?',5,'CANDIDATE',null)) s
order by s.rank_no;

prompt -- 3b. PUBLISHED scope (expect 0 rows - knowledge stays unpublished)
select count(*) as published_search_hits
from table(xxme_kb_pkg.search('Are unposted GL journals a blocker for closing the period?',5,'PUBLISHED',null)) s;

prompt ========================================================================
prompt END OF 05_embed.sql
prompt ========================================================================

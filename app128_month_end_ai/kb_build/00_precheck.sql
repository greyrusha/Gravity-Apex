--------------------------------------------------------------------------------
-- 00_precheck.sql — Gate G0 Read-Only Pre-Check for App 128 Knowledge Base Build
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, APEX 26.2, App 128)
-- Mode:   100% READ-ONLY (no DDL, no DML, no credential/secret views queried)
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 500
set linesize 240
set trimspool on
set tab off
set long 4000
set serveroutput on size unlimited
whenever sqlerror continue

prompt ========================================================================
prompt 1. SESSION, DATABASE AND APEX VERSION
prompt ========================================================================

column session_user   format a20
column current_schema format a20
column db_name        format a20
column con_name       format a20
column checked_at     format a32

select sys_context('USERENV','SESSION_USER') as session_user,
       sys_context('USERENV','CURRENT_SCHEMA') as current_schema,
       sys_context('USERENV','DB_NAME') as db_name,
       sys_context('USERENV','CON_NAME') as con_name,
       to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS.FF3 TZR') as checked_at
from dual;

column product      format a50
column version      format a20
column version_full format a25
column status       format a20

select pcv.product,
       pcv.version,
       pcv.version_full,
       pcv.status
from product_component_version pcv
order by pcv.product;

column version_no        format a20
column api_compatibility format a20

select ar.version_no,
       ar.api_compatibility
from apex_release ar;

column username             format a20
column default_tablespace   format a35
column temporary_tablespace format a25
column account_status       format a20

select uu.username,
       uu.default_tablespace,
       uu.temporary_tablespace,
       uu.account_status
from user_users uu;

column tablespace_name format a35
column quota_status    format a20

select utq.tablespace_name,
       utq.bytes,
       utq.max_bytes,
       case when utq.max_bytes=-1 then 'UNLIMITED' else to_char(utq.max_bytes) end as quota_status
from user_ts_quotas utq
order by utq.tablespace_name;

prompt ========================================================================
prompt 2. PRIVILEGES CHECK (INCLUDING CREATE TYPE)
prompt ========================================================================

column required_priv format a25
column in_session    format a10
column direct_grant  format a12

with req as (
  select 'CREATE TABLE' as privilege from dual union all
  select 'CREATE VIEW' from dual union all
  select 'CREATE PROCEDURE' from dual union all
  select 'CREATE SEQUENCE' from dual union all
  select 'CREATE JOB' from dual union all
  select 'CREATE TYPE' from dual union all
  select 'CREATE MINING MODEL' from dual
)
select r.privilege as required_priv,
       case when exists (select 1 from session_privs sp where sp.privilege=r.privilege) then 'YES' else 'NO' end as in_session,
       case when exists (select 1 from user_sys_privs usp where usp.privilege=r.privilege) then 'YES' else 'NO' end as direct_grant
from req r
order by r.privilege;

column privilege format a40

select sp.privilege
from session_privs sp
order by sp.privilege;

column granted_role format a35
column default_role format a12

select urp.granted_role,
       urp.default_role
from user_role_privs urp
order by urp.granted_role;

prompt ========================================================================
prompt 3. EMBEDDING MODEL CHECK (GL_ACCOUNTS.BGE_LARGE_EN_V15)
prompt ========================================================================

column model_name      format a30
column mining_function format a20
column algorithm       format a20

select umm.model_name,
       umm.mining_function,
       umm.algorithm,
       umm.creation_date,
       umm.model_size
from user_mining_models umm
where
umm.model_name='BGE_LARGE_EN_V15';

column attribute_name format a20
column attribute_type format a20
column data_type      format a20
column usage_type     format a15
column target         format a10

select uma.model_name,
       uma.attribute_name,
       uma.attribute_type,
       uma.data_type,
       uma.data_length,
       uma.usage_type,
       uma.target
from user_mining_model_attributes uma
where
uma.model_name='BGE_LARGE_EN_V15'
order by uma.attribute_name;

declare
  l_t0        timestamp;
  l_t1        timestamp;
  l_t2        timestamp;
  l_dims_cold number;
  l_fmt_cold  varchar2(30);
  l_dims_warm number;
  l_fmt_warm  varchar2(30);
  l_self_dist number;
  l_cold_ms   number;
  l_warm_ms   number;
begin
  -- Cold / warm-up call (SQL-only vector evaluation; no PL/SQL VECTOR variable)
  l_t0 := systimestamp;
  select vector_dimension_count(v.emb),
         vector_dimension_format(v.emb)
  into l_dims_cold,
       l_fmt_cold
  from (
    select vector_embedding(bge_large_en_v15 using 'Month-end close precheck warm-up' as data) as emb
    from dual
  ) v;
  l_t1 := systimestamp;

  -- Warm call + cosine self-distance verification
  select vector_dimension_count(v.emb),
         vector_dimension_format(v.emb),
         vector_distance(v.emb,v.emb,cosine)
  into l_dims_warm,
       l_fmt_warm,
       l_self_dist
  from (
    select vector_embedding(bge_large_en_v15 using 'Are unposted GL journals a blocker for closing the period?' as data) as emb
    from dual
  ) v;
  l_t2 := systimestamp;

  l_cold_ms := round((extract(day from (l_t1-l_t0))*86400 +
                      extract(hour from (l_t1-l_t0))*3600 +
                      extract(minute from (l_t1-l_t0))*60 +
                      extract(second from (l_t1-l_t0)))*1000,1);
  l_warm_ms := round((extract(day from (l_t2-l_t1))*86400 +
                      extract(hour from (l_t2-l_t1))*3600 +
                      extract(minute from (l_t2-l_t1))*60 +
                      extract(second from (l_t2-l_t1)))*1000,1);

  dbms_output.put_line('Cold/warm-up call : dims='||l_dims_cold||', format='||l_fmt_cold||', elapsed_ms='||l_cold_ms);
  dbms_output.put_line('Warm call         : dims='||l_dims_warm||', format='||l_fmt_warm||', self_cosine_dist='||round(l_self_dist,6)||', elapsed_ms='||l_warm_ms);
end;
/

prompt ========================================================================
prompt 4. NAME CLASH CHECK AND BASELINE USER_OBJECTS INVENTORY
prompt ========================================================================

column object_name   format a35
column object_type   format a25
column status        format a12
column last_ddl_time format a22

prompt -- 4a. Existing XXME_KB% objects (expect 0 rows)
select uo.object_name,
       uo.object_type,
       uo.status,
       to_char(uo.last_ddl_time,'YYYY-MM-DD HH24:MI:SS') as last_ddl_time
from user_objects uo
where
uo.object_name like 'XXME_KB%'
order by uo.object_type,uo.object_name;

prompt -- 4b. Existing XXME_AI_KM% objects (re-confirm app 120 KM objects absent)
select uo.object_name,
       uo.object_type,
       uo.status
from user_objects uo
where
uo.object_name like 'XXME_AI_KM%'
order by uo.object_type,uo.object_name;

prompt -- 4c. Baseline USER_OBJECTS summary (before build, for acceptance criterion #1)
column max_last_ddl_time format a22

select uo.object_type,
       uo.status,
       count(*) as obj_count,
       to_char(max(uo.last_ddl_time),'YYYY-MM-DD HH24:MI:SS') as max_last_ddl_time
from user_objects uo
group by uo.object_type,uo.status
order by uo.object_type,uo.status;

column overall_max_last_ddl_time format a25

select count(*) as total_user_objects,
       to_char(max(uo.last_ddl_time),'YYYY-MM-DD HH24:MI:SS') as overall_max_last_ddl_time
from user_objects uo;

prompt ========================================================================
prompt 5. APEX APPLICATIONS BASELINE (APPS 115 & 128) AND ACTIVE THEME
prompt ========================================================================

column workspace            format a20
column application_name     format a55
column owner                format a15
column authorization_scheme format a35
column last_updated_on      format a22

select aa.workspace,
       aa.workspace_id,
       aa.application_id,
       aa.application_name,
       aa.owner,
       aa.authorization_scheme,
       to_char(aa.last_updated_on,'YYYY-MM-DD HH24:MI:SS') as last_updated_on
from apex_applications aa
where
aa.application_id in (115,128)
order by aa.application_id;

column page_group          format a30
column max_last_updated_on format a22

select case
         when ap.application_id=115 then 'APP 115 (ALL PAGES)'
         when ap.page_id in (96,97,98,99) then 'APP 128 (PAGES 96-99)'
         else 'APP 128 (OTHER PAGES)'
       end as page_group,
       count(*) as page_count,
       to_char(max(ap.last_updated_on),'YYYY-MM-DD HH24:MI:SS') as max_last_updated_on
from apex_application_pages ap
where
ap.application_id in (115,128)
group by case
           when ap.application_id=115 then 'APP 115 (ALL PAGES)'
           when ap.page_id in (96,97,98,99) then 'APP 128 (PAGES 96-99)'
           else 'APP 128 (OTHER PAGES)'
         end
order by page_group;

column theme_name            format a35
column is_current            format a10
column default_page_template format a35

select aat.theme_number,
       aat.theme_name,
       aat.is_current,
       aat.default_page_template
from apex_application_themes aat
where
aat.application_id=128
order by aat.theme_number;

prompt ========================================================================
prompt 6. APP 128 AUTHORIZATION SCHEMES AND PAGES 92-99 METADATA
prompt ========================================================================

column authorization_scheme_name format a35
column scheme_type               format a35
column caching                   format a35

select aau.authorization_scheme_id,
       aau.authorization_scheme_name,
       aau.scheme_type,
       aau.caching
from apex_application_authorization aau
where
aau.application_id=128
order by aau.authorization_scheme_name;

column page_name     format a40
column page_alias    format a30
column page_mode     format a15
column page_template format a25

select ap.page_id,
       ap.page_name,
       ap.page_alias,
       ap.page_mode,
       ap.page_template,
       ap.authorization_scheme,
       to_char(ap.last_updated_on,'YYYY-MM-DD HH24:MI:SS') as last_updated_on
from apex_application_pages ap
where
ap.application_id=128 and
ap.page_id between 92 and 99
order by ap.page_id;

prompt ========================================================================
prompt 7. PAGES 96-99 FULL COMPONENT INVENTORY
prompt ========================================================================

prompt -- 7a. Regions on pages 96-99
column region_name      format a40
column static_id        format a25
column source_type      format a30
column display_position format a25
column template         format a30

select r.page_id,
       r.display_sequence,
       r.region_id,
       r.region_name,
       r.static_id,
       r.source_type,
       r.display_position,
       r.template,
       r.authorization_scheme
from apex_application_page_regions r
where
r.application_id=128 and
r.page_id in (96,97,98,99)
order by r.page_id,r.display_sequence,r.region_id;

prompt -- 7b. Page items on pages 96-99
column region      format a30
column item_name   format a35
column label       format a35
column display_as  format a25
column is_required format a11

select i.page_id,
       i.region,
       i.display_sequence,
       i.item_name,
       i.label,
       i.display_as,
       i.is_required,
       i.authorization_scheme
from apex_application_page_items i
where
i.application_id=128 and
i.page_id in (96,97,98,99)
order by i.page_id,i.region,i.display_sequence,i.item_name;

prompt -- 7c. Buttons on pages 96-99
column button_name   format a30
column button_action format a25
column redirect_url  format a50

select b.page_id,
       b.region,
       b.button_sequence,
       b.button_name,
       b.label,
       b.button_action,
       b.redirect_url,
       b.authorization_scheme
from apex_application_page_buttons b
where
b.application_id=128 and
b.page_id in (96,97,98,99)
order by b.page_id,b.region,b.button_sequence,b.button_name;

prompt -- 7d. Processes on pages 96-99
column process_point format a25
column process_name  format a40
column process_type  format a30

select p.page_id,
       p.execution_sequence,
       p.process_point,
       p.process_name,
       p.process_type,
       p.authorization_scheme
from apex_application_page_proc p
where
p.application_id=128 and
p.page_id in (96,97,98,99)
order by p.page_id,p.process_point,p.execution_sequence;

prompt -- 7e. Validations on pages 96-99
column validation_name format a40
column validation_type format a30
column associated_item format a30

select v.page_id,
       v.validation_sequence,
       v.validation_name,
       v.validation_type,
       v.associated_item,
       v.authorization_scheme
from apex_application_page_val v
where
v.application_id=128 and
v.page_id in (96,97,98,99)
order by v.page_id,v.validation_sequence;

prompt -- 7f. Branches on pages 96-99
column branch_point  format a25
column branch_name   format a35
column branch_type   format a30
column branch_action format a55

select br.page_id,
       br.process_sequence,
       br.branch_point,
       br.branch_name,
       br.branch_type,
       br.branch_action,
       br.authorization_scheme
from apex_application_page_branches br
where
br.application_id=128 and
br.page_id in (96,97,98,99)
order by br.page_id,br.process_sequence;

prompt -- 7g. Dynamic actions on pages 96-99
column dynamic_action_name format a40
column when_event_name     format a25
column when_selection_type format a25
column when_element        format a35

select da.page_id,
       da.dynamic_action_sequence,
       da.dynamic_action_name,
       da.when_event_name,
       da.when_selection_type,
       da.when_element,
       da.authorization_scheme
from apex_application_page_da da
where
da.application_id=128 and
da.page_id in (96,97,98,99)
order by da.page_id,da.dynamic_action_sequence;

prompt -- 7h. Navigation list entries and breadcrumbs referencing pages 96-99
column list_name    format a30
column entry_text   format a40
column entry_target format a55

select le.list_name,
       le.display_sequence,
       le.entry_text,
       le.entry_target,
       le.authorization_scheme
from apex_application_list_entries le
where
le.application_id=128 and
(regexp_like(le.entry_target,'(:|,)(96|97|98|99)(:|,|$)') or
 lower(le.entry_text) like '%knowledge%' or
 lower(le.entry_target) like '%knowledge%')
order by le.list_name,le.display_sequence;

column breadcrumb_name format a30
column entry_label     format a40
column url             format a55

select bc.breadcrumb_name,
       bc.breadcrumb_entry_id,
       bc.parent_breadcrumb_id,
       bc.defined_for_page,
       bc.entry_label,
       bc.url
from apex_application_bc_entries bc
where
bc.application_id=128 and
bc.defined_for_page in (96,97,98,99)
order by bc.defined_for_page,bc.breadcrumb_entry_id;

prompt ========================================================================
prompt 8. SQLCL APEX EXPORT HELP (SUPPORTED OPTIONS CHECK)
prompt ========================================================================
help apex export

prompt ========================================================================
prompt END OF 00_precheck.sql
prompt ========================================================================

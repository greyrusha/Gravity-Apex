--------------------------------------------------------------------------------
-- 10_kb_fixes_ddl.sql - Gate H1 DDL: Add forced_flag and updated_at columns
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai)
-- Rollback: @10_kb_fixes_ddl_rollback.sql
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. ALTER XXME_KB_PUBLISH_LOG AND XXME_KB_TEST
prompt ========================================================================

alter table xxme_kb_publish_log add (
  forced_flag varchar2(1) default 'N' not null
    constraint xxme_kb_pub_forced_ck check (forced_flag in ('Y','N'))
);

alter table xxme_kb_test add (
  updated_at timestamp default systimestamp not null
);

prompt ========================================================================
prompt 2. RECOMPILE ANY INVALID XXME_KB OBJECTS (IF ANY)
prompt ========================================================================

begin
  for r in (
    select uo.object_type,
           uo.object_name
    from user_objects uo
    where
    uo.object_name like 'XXME_KB%' and
    uo.status<>'VALID'
    order by decode(uo.object_type,'VIEW',1,'PACKAGE',2,'PACKAGE BODY',3,4),uo.object_name
  ) loop
    if r.object_type='PACKAGE BODY' then
      execute immediate 'alter package '||r.object_name||' compile body';
    else
      execute immediate 'alter '||r.object_type||' '||r.object_name||' compile';
    end if;
    dbms_output.put_line('Recompiled '||r.object_type||' '||r.object_name);
  end loop;
end;
/

prompt ========================================================================
prompt 3. POST-CHECK: NEW COLUMNS AND ALL XXME_KB OBJECTS VALID
prompt ========================================================================

column table_name   format a25
column column_name  format a20
column data_type    format a20
column nullable     format a8
column data_default format a35

select utc.table_name,
       utc.column_name,
       utc.data_type,
       utc.data_length,
       utc.nullable,
       utc.data_default
from user_tab_cols utc
where
(utc.table_name='XXME_KB_PUBLISH_LOG' and utc.column_name='FORCED_FLAG') or
(utc.table_name='XXME_KB_TEST' and utc.column_name='UPDATED_AT')
order by utc.table_name,utc.column_name;

column constraint_name format a30
column search_condition format a40

select uc.table_name,
       uc.constraint_name,
       uc.status,
       uc.search_condition
from user_constraints uc
where
uc.table_name='XXME_KB_PUBLISH_LOG' and
uc.constraint_name='XXME_KB_PUB_FORCED_CK';

select count(*) as xxme_kb_object_count,
       count(case when uo.status='VALID' then 1 end) as valid_count,
       count(case when uo.status<>'VALID' then 1 end) as invalid_count
from user_objects uo
where
uo.object_name like 'XXME_KB%';

select ue.name,
       ue.type,
       ue.line,
       ue.text
from user_errors ue
where
ue.name like 'XXME_KB%'
order by ue.name,ue.type,ue.sequence;

prompt ========================================================================
prompt END OF 10_kb_fixes_ddl.sql
prompt ========================================================================

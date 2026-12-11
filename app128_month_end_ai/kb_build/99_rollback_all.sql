--------------------------------------------------------------------------------
-- 99_rollback_all.sql — Full Database Rollback for App 128 Knowledge Base
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
--
-- WARNING: DESTRUCTIVE SCRIPT. NEVER EXECUTE WITHOUT EXPLICIT USER APPROVAL.
-- Drops every XXME_KB_* object in dependency order (views -> package -> types ->
-- tables with cascade constraints purge -> sequence).
--
-- To ALSO roll back APEX App 128 pages 96-99, re-import from kb_build\apex_backup\:
--   Option A (SQL component backup, restores all 4 pages):
--     @C:/dev/gravity-apex/app128_month_end_ai/kb_build/apex_backup/pages_96_99/f128.sql
--   Option B (APEXlang single-page restore via SQLcl):
--     cd C:/dev/gravity-apex/app128_month_end_ai/kb_build/apex_backup/apexlang
--     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00096-ai-knowledge-manager.apx
--     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00097-knowledge-workspace.apx
--     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00098-knowledge-test-publish.apx
--     apex import -id 128 -workspaceid 100789 -input ./gbs-control-tower128 -files ./gbs-control-tower128/pages/p00099-knowledge-history-source-requests.apx
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on
set serveroutput on size unlimited

prompt ========================================================================
prompt 1. DROP VIEWS (XXME_KB_*_V)
prompt ========================================================================

declare
  procedure drop_if_exists(p_sql varchar2) is
  begin
    execute immediate p_sql;
    dbms_output.put_line('OK: ' || p_sql);
  exception
    when others then
      if sqlcode in (-942,-4043,-2289,-1418) then
        dbms_output.put_line('SKIP (not found): ' || p_sql);
      else
        raise;
      end if;
  end drop_if_exists;
begin
  -- 1. Views
  drop_if_exists('drop view xxme_kb_test_last_v');
  drop_if_exists('drop view xxme_kb_history_v');
  drop_if_exists('drop view xxme_kb_review_v');

  -- 2. Package
  drop_if_exists('drop package xxme_kb_pkg');

  -- 3. Object & collection types (collection before object)
  drop_if_exists('drop type xxme_kb_search_tt force');
  drop_if_exists('drop type xxme_kb_search_ot force');

  -- 4. Tables in reverse FK dependency order (purge removes LOBs and identity sequences)
  drop_if_exists('drop table xxme_kb_publish_log cascade constraints purge');
  drop_if_exists('drop table xxme_kb_test_run cascade constraints purge');
  drop_if_exists('drop table xxme_kb_test cascade constraints purge');
  drop_if_exists('drop table xxme_kb_chunk cascade constraints purge');
  drop_if_exists('drop table xxme_kb_item cascade constraints purge');

  -- 5. Sequence
  drop_if_exists('drop sequence xxme_kb_run_batch_s');
end;
/

prompt ========================================================================
prompt 2. POST-CHECK: VERIFY ZERO XXME_KB% OBJECTS REMAIN
prompt ========================================================================

select uo.object_name,
       uo.object_type,
       uo.status
from user_objects uo
where uo.object_name like 'XXME_KB%'
order by uo.object_type,uo.object_name;

select count(*) as remaining_xxme_kb_objects
from user_objects uo
where uo.object_name like 'XXME_KB%';

prompt ========================================================================
prompt END OF 99_rollback_all.sql
prompt ========================================================================

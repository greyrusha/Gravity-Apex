--------------------------------------------------------------------------------
-- 03_views_rollback.sql — Rollback for Gate G2 Views (03_views.sql)
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Version notes (23ai/26ai): uses DROP VIEW IF EXISTS
-- WARNING: Never run without explicit user approval.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on

prompt ========================================================================
prompt ROLLBACK GATE G2 (VIEWS): DROP XXME_KB_* VIEWS
prompt ========================================================================

drop view if exists xxme_kb_test_last_v;
drop view if exists xxme_kb_history_v;
drop view if exists xxme_kb_review_v;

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
prompt END OF 03_views_rollback.sql
prompt ========================================================================

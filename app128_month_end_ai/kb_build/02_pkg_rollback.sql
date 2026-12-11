--------------------------------------------------------------------------------
-- 02_pkg_rollback.sql — Rollback for Gate G2 Package & Types (02_pkg.sql)
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Version notes (23ai/26ai): uses DROP PACKAGE/TYPE IF EXISTS
-- WARNING: Never run without explicit user approval.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on

prompt ========================================================================
prompt ROLLBACK GATE G2 (PKG): DROP XXME_KB_PKG AND SEARCH TYPES
prompt ========================================================================

drop package if exists xxme_kb_pkg;
drop type if exists xxme_kb_search_tt force;
drop type if exists xxme_kb_search_ot force;

column object_name format a35
column object_type format a20
column status      format a12

select uo.object_name,
       uo.object_type,
       uo.status
from user_objects uo
where
uo.object_name in ('XXME_KB_PKG','XXME_KB_SEARCH_TT','XXME_KB_SEARCH_OT')
order by uo.object_type,uo.object_name;

prompt ========================================================================
prompt END OF 02_pkg_rollback.sql
prompt ========================================================================

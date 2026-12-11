--------------------------------------------------------------------------------
-- 01_tables_rollback.sql — Rollback for Gate G1 (01_tables.sql)
-- Target: APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai 23.26.1.0.0)
-- Version notes (23ai/26ai): uses DROP TABLE/SEQUENCE IF EXISTS
-- WARNING: Never run without explicit user approval.
--------------------------------------------------------------------------------
set autocommit off
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on

prompt ========================================================================
prompt ROLLBACK GATE G1: DROP XXME_KB_* TABLES AND SEQUENCE
prompt ========================================================================

drop table if exists xxme_kb_test_run    cascade constraints purge;
drop table if exists xxme_kb_test        cascade constraints purge;
drop table if exists xxme_kb_chunk       cascade constraints purge;
drop table if exists xxme_kb_publish_log cascade constraints purge;
drop table if exists xxme_kb_item        cascade constraints purge;
drop sequence if exists xxme_kb_run_batch_s;

prompt -- Post-check: remaining XXME_KB% objects (expect 0 rows)
column object_name format a35
column object_type format a20
column status      format a12

select uo.object_name,
       uo.object_type,
       uo.status
from user_objects uo
where
uo.object_name like 'XXME_KB%'
order by uo.object_type,uo.object_name;

prompt ========================================================================
prompt END OF 01_tables_rollback.sql
prompt ========================================================================

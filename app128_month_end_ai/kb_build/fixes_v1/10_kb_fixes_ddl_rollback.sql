--------------------------------------------------------------------------------
-- 10_kb_fixes_ddl_rollback.sql - Rollback for Gate H1 DDL (10_kb_fixes_ddl.sql)
-- Run ONLY after restoring APEX pages 96-99 and re-running kb_build/02_pkg.sql.
--------------------------------------------------------------------------------
set define off
set verify off
set feedback on
set pagesize 200
set linesize 240
set trimspool on

alter table xxme_kb_publish_log drop column forced_flag;
alter table xxme_kb_test drop column updated_at;

select utc.table_name,
       utc.column_name
from user_tab_cols utc
where
(utc.table_name='XXME_KB_PUBLISH_LOG' and utc.column_name='FORCED_FLAG') or
(utc.table_name='XXME_KB_TEST' and utc.column_name='UPDATED_AT');

-- =============================================================================
-- App 600 (CUST-ROLLOUT) — Migration 23: Background Incremental Catch-Up Load
-- Adds wave tracking & EBS drift detection columns, XXCR_ROLLOUT_PKG catch-up
-- engine (CATCHUP_PROJECT_DATA, START_CATCHUP_JOB, mode-aware RUN_EXTRACT_JOB),
-- wave-safe ENRICH_PROJECT_API_DATA & APPLY_MAPPING_RULES, and VAL-405 warning.
-- Idempotent re-runnable migration script for APEXQ_AWS (GL_ACCOUNTS)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited

prompt === [23] Adding incremental catch-up & EBS drift tracking columns (idempotent) ===
declare
  procedure add_col_if_missing(
    p_table_name in varchar2,
    p_col_name   in varchar2,
    p_col_def    in varchar2
  ) is
    l_cnt pls_integer := 0;
  begin
    select count(*)
      into l_cnt
      from user_tab_columns
     where table_name  = upper(p_table_name)
       and column_name = upper(p_col_name);
    if l_cnt = 0 then
      execute immediate 'alter table ' || p_table_name || ' add (' || p_col_name || ' ' || p_col_def || ')';
      dbms_output.put_line('Added ' || upper(p_table_name) || '.' || upper(p_col_name));
    else
      dbms_output.put_line('Exists ' || upper(p_table_name) || '.' || upper(p_col_name));
    end if;
  end add_col_if_missing;
begin
  add_col_if_missing('XXCR_PROJECTS',      'EXTRACT_WAVE_NO',      'number default 1 not null');
  add_col_if_missing('XXCR_PROJECTS',      'LAST_CATCHUP_AT',      'timestamp(6) with time zone');
  add_col_if_missing('XXCR_PROJECTS',      'LAST_CATCHUP_SUMMARY', 'varchar2(500)');

  add_col_if_missing('XXCR_STG_CUSTOMERS', 'LOAD_WAVE_NO',         'number default 1 not null');
  add_col_if_missing('XXCR_STG_CUSTOMERS', 'EBS_DRIFT_NOTE',       'varchar2(400)');

  add_col_if_missing('XXCR_STG_SITES',     'LOAD_WAVE_NO',         'number default 1 not null');
  add_col_if_missing('XXCR_STG_SITES',     'EBS_DRIFT_NOTE',       'varchar2(400)');

  add_col_if_missing('XXCR_STG_SITE_USES', 'LOAD_WAVE_NO',         'number default 1 not null');
  add_col_if_missing('XXCR_STG_CONTACTS',  'LOAD_WAVE_NO',         'number default 1 not null');
end;
/

prompt === [23] Deploying updated XXCR_ROLLOUT_PKG spec & body (sql/02) ===
@@02_xxcr_packages.sql

prompt === [23] Recompiling dependent XXCR packages ===
alter package xxcr_security_pkg compile body;
alter package xxcr_ai_pkg compile body;

prompt === [23] Checking compile errors and invalid XXCR objects ===
show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID'
 order by object_type, object_name;

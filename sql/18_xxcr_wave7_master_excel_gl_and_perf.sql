-- =============================================================================
-- App 600 (CUST-ROLLOUT) — Wave 3 (Migration 18): Master Workbook 2, GL/Tax
-- Completeness, Fail-Closed Guards, and Dedup/Delta Performance Optimization
-- Idempotent re-runnable migration script for APEXQ_AWS (GL_ACCOUNTS)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited

prompt === [Wave 3 / 18] Deploying updated site-use GL uppercase trigger (sql/07) ===
@@07_xxcr_wave1_hardening.sql

prompt === [Wave 3 / 18] Deploying updated XXCR_ROLLOUT_PKG spec & body (sql/02) ===
@@02_xxcr_packages.sql

prompt === [Wave 3 / 18] Recompiling dependent XXCR_AI_PKG body ===
alter package xxcr_ai_pkg compile body;

prompt === [Wave 3 / 18] Normalizing any lowercase GL concat values in XXCR_STG_SITE_USES ===
declare
  l_upd number := 0;
begin
  xxcr_ctx_pkg.begin_system_update;
  begin
    update xxcr_stg_site_uses
       set tgt_gl_rec_concat     = upper(trim(tgt_gl_rec_concat)),
           tgt_gl_rev_concat     = upper(trim(tgt_gl_rev_concat)),
           tgt_gl_tax_concat     = upper(trim(tgt_gl_tax_concat)),
           tgt_gl_freight_concat = upper(trim(tgt_gl_freight_concat))
     where (tgt_gl_rec_concat is not null and tgt_gl_rec_concat <> upper(trim(tgt_gl_rec_concat)))
        or (tgt_gl_rev_concat is not null and tgt_gl_rev_concat <> upper(trim(tgt_gl_rev_concat)))
        or (tgt_gl_tax_concat is not null and tgt_gl_tax_concat <> upper(trim(tgt_gl_tax_concat)))
        or (tgt_gl_freight_concat is not null and tgt_gl_freight_concat <> upper(trim(tgt_gl_freight_concat)));
    l_upd := sql%rowcount;
    commit;
    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end;
  dbms_output.put_line('Normalized GL concat rows: ' || l_upd);
end;
/

prompt === [Wave 3 / 18] Checking compile errors and invalid XXCR objects ===
show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg
show errors package xxcr_ai_pkg
show errors package body xxcr_ai_pkg
show errors trigger xxcr_stg_su_biu_trg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID'
 order by object_type, object_name;

prompt === [Wave 3 / 18] Gathering optimizer stats on XXCR tables ===
begin
  for t in (
    select table_name
      from user_tables
     where table_name like 'XXCR%'
       and temporary = 'N'
     order by table_name
  ) loop
    dbms_stats.gather_table_stats(
      ownname          => user,
      tabname          => t.table_name,
      estimate_percent => dbms_stats.auto_sample_size,
      cascade          => true
    );
  end loop;
end;
/

prompt === [Wave 3 / 18] Running Project 1 sync_deltas, find_duplicates, validate_project ===
declare
  l_t0 number;
  l_t1 number;
  l_t2 number;
  l_t3 number;
begin
  l_t0 := dbms_utility.get_time;
  xxcr_rollout_pkg.sync_deltas(1);
  l_t1 := dbms_utility.get_time;
  xxcr_rollout_pkg.find_duplicates(1);
  l_t2 := dbms_utility.get_time;
  xxcr_rollout_pkg.validate_project(1);
  l_t3 := dbms_utility.get_time;
  commit;
  dbms_output.put_line('POST_WAVE3_SYNC_DELTAS_MS=' || ((l_t1 - l_t0) * 10));
  dbms_output.put_line('POST_WAVE3_FIND_DUPLICATES_MS=' || ((l_t2 - l_t1) * 10));
  dbms_output.put_line('POST_WAVE3_VALIDATE_PROJECT_MS=' || ((l_t3 - l_t2) * 10));
end;
/

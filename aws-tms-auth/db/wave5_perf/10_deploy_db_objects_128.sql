rem ===========================================================================================
rem 10_deploy_db_objects_128.sql  -  Wave 5 (live-SQL performance), apps 115/128
rem Compiles the NEW _V2 packages into GL_ACCOUNTS@APEXQ_AWS. Creates new objects only:
rem nothing existing is replaced, so app 115 and every current page keep today's code until
rem app 128 components are repointed (step 2, separate).
rem   Page 41/42 : XXME_SLA_SUMMARY_PKG_V2, XXME_SLA_ERROR_DRILL_PKG_V2, XXME_EXC_CACHE_PKG_V2
rem   Page 61/62 : XXME_INV_PENDING_DTL_V3_PKG_V2, XXME_INV_PENDING_UI_PKG_V2
rem NOT included: XXME_INV_RECON_PKG_V2 (shared scheduler job, global change -> 11_*.sql).
rem Run from this folder:  sql -name APEXQ_AWS @10_deploy_db_objects_128.sql
rem ===========================================================================================
set define off
set serveroutput on
whenever sqlerror continue none

prompt == Pre-check: new names must be free ==
select object_name, object_type, status from user_objects
where object_name in ('XXME_SLA_SUMMARY_PKG_V2','XXME_SLA_ERROR_DRILL_PKG_V2','XXME_EXC_CACHE_PKG_V2',
                      'XXME_INV_PENDING_DTL_V3_PKG_V2','XXME_INV_PENDING_UI_PKG_V2')
order by 1,2;

prompt == 1/5 XXME_SLA_SUMMARY_PKG_V2 ==
@@02_ap_sla_xxme_sla_summary_pkg_v2.sql
prompt == 2/5 XXME_SLA_ERROR_DRILL_PKG_V2 ==
@@02_ap_sla_xxme_sla_error_drill_pkg_v2.sql
prompt == 3/5 XXME_EXC_CACHE_PKG_V2 ==
@@02_ap_sla_xxme_exc_cache_pkg_v2.sql
prompt == 4/5 XXME_INV_PENDING_DTL_V3_PKG_V2 ==
@@04_inv_pending_xxme_inv_pending_dtl_v3_pkg_v2.sql
prompt == 5/5 XXME_INV_PENDING_UI_PKG_V2 ==
@@04_inv_pending_xxme_inv_pending_ui_pkg_v2.sql

prompt == Post-check: all must be VALID with zero errors ==
select object_name, object_type, status, to_char(last_ddl_time,'YYYY-MM-DD HH24:MI') last_ddl from user_objects
where object_name in ('XXME_SLA_SUMMARY_PKG_V2','XXME_SLA_ERROR_DRILL_PKG_V2','XXME_EXC_CACHE_PKG_V2',
                      'XXME_INV_PENDING_DTL_V3_PKG_V2','XXME_INV_PENDING_UI_PKG_V2')
order by 1,2;
select name, type, line, position, text from user_errors
where name in ('XXME_SLA_SUMMARY_PKG_V2','XXME_SLA_ERROR_DRILL_PKG_V2','XXME_EXC_CACHE_PKG_V2',
               'XXME_INV_PENDING_DTL_V3_PKG_V2','XXME_INV_PENDING_UI_PKG_V2')
order by name, type, sequence;

rem ROLLBACK (only the new objects; nothing existing is touched):
rem   drop package xxme_exc_cache_pkg_v2;  drop package xxme_sla_error_drill_pkg_v2;  drop package xxme_sla_summary_pkg_v2;
rem   drop package xxme_inv_pending_ui_pkg_v2;  drop package xxme_inv_pending_dtl_v3_pkg_v2;

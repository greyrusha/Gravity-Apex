-- 05_import_apex_apps.sql
-- Imports the 5 validated APEXlang applications (115, 128, 300, 400, 600) into APEXQ_AWS (workspace GL_ACCOUNTS).
-- Use this script from a local SQLcl terminal (where autocommit defaults to OFF) because Steps 1 & 2
-- (01_auth_data_and_scheduler.sql and PL/SQL packages 02..04) are already deployed and verified on APEXQ_AWS.

set autocommit off
whenever sqlerror exit failure rollback
set define off
set serveroutput on

prompt ============================================================================
prompt Importing Updated APEXlang Applications (115, 128, 300, 400, 600)
prompt ============================================================================
apex import -id 115 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f115/gbs-control-tower -workspace GL_ACCOUNTS
apex import -id 128 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f128/gbs-control-tower128 -workspace GL_ACCOUNTS
apex import -id 300 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f300/awp-alpine-ic -workspace GL_ACCOUNTS
apex import -id 400 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f400/tms-admin-console -workspace GL_ACCOUNTS
apex import -id 600 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f600/cust-rollout -workspace GL_ACCOUNTS

prompt ============================================================================
prompt Post-Import APEX Metadata Verification
prompt ============================================================================
select application_id,
       authentication_scheme_name,
       is_current_authentication,
       cookie_name,
       cookie_path,
       cookie_secure
  from apex_application_auth
 where application_id in (115, 128, 300, 400, 600)
 order by application_id, authentication_scheme_name;

select application_id,
       maximum_session_life_seconds,
       maximum_session_idle_seconds,
       rejoin_existing_sessions,
       login_url,
       availability_status
  from apex_applications
 where application_id in (115, 128, 300, 400, 600)
 order by application_id;

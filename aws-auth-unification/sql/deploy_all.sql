-- deploy_all.sql
-- Master deployment script for AWS (APEXQ_AWS / GL_ACCOUNTS) login authentication unification.
-- IMPORTANT: Run ONLY on APEXQ_AWS as GL_ACCOUNTS via SQLcl after user approval.

whenever sqlerror exit failure rollback
set define off
set serveroutput on

prompt ============================================================================
prompt Step 1: Data, User Hygiene & Scheduler Migration
prompt ============================================================================
@@01_auth_data_and_scheduler.sql

prompt ============================================================================
prompt Step 2: Compile Updated PL/SQL Packages (Specs then Bodies)
prompt ============================================================================
@@02_xx_tms_security_pkg.pks
show errors package xx_tms_security_pkg
@@02_xx_tms_security_pkg.pkb
show errors package body xx_tms_security_pkg

@@03_xx_tms_admin_pkg.pks
show errors package xx_tms_admin_pkg
@@03_xx_tms_admin_pkg.pkb
show errors package body xx_tms_admin_pkg

@@04_xxcr_security_pkg.pks
show errors package xxcr_security_pkg
@@04_xxcr_security_pkg.pkb
show errors package body xxcr_security_pkg

declare
  l_err_cnt pls_integer;
begin
  select count(*)
    into l_err_cnt
    from user_errors
   where name in ('XX_TMS_SECURITY_PKG', 'XX_TMS_ADMIN_PKG', 'XXCR_SECURITY_PKG');

  if l_err_cnt > 0 then
    raise_application_error(-20900, 'PL/SQL compilation errors detected in security/admin packages.');
  end if;
  dbms_output.put_line('PL/SQL compilation verified: 0 errors.');
end;
/

prompt ============================================================================
prompt Step 3: Import Updated APEXlang Applications (115, 128, 300, 400, 600)
prompt ============================================================================
apex import -id 115 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f115/gbs-control-tower -workspace GL_ACCOUNTS
apex import -id 128 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f128/gbs-control-tower128 -workspace GL_ACCOUNTS
apex import -id 300 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f300/awp-alpine-ic -workspace GL_ACCOUNTS
apex import -id 400 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f400/tms-admin-console -workspace GL_ACCOUNTS
apex import -id 600 -input c:/Dev/Gravity-Apex/aws-auth-unification/apexlang/f600/cust-rollout -workspace GL_ACCOUNTS

prompt ============================================================================
prompt Step 4: Post-Deploy Verification
prompt ============================================================================
select application_id, authentication_scheme_name, is_current_authentication,
       cookie_name, cookie_path, cookie_secure
  from apex_application_auth
 where application_id in (115, 128, 300, 400, 600)
 order by application_id, authentication_scheme_name;

select application_id, maximum_session_life_seconds, maximum_session_idle_seconds, login_url
  from apex_applications
 where application_id in (115, 128, 300, 400, 600)
 order by application_id;

select application_code, apex_application_id, access_mode, enabled_yn
  from xx_tms_application
 order by apex_application_id;

select ebs_user_name, enabled_yn, is_console_admin_yn
  from xx_tms_users
 where ebs_user_name in ('ARTUR.RUSHEVICH', 'CAMERON.BURRY', 'JOHN.MULROE', 'CARRIELYN.WEBER')
 order by ebs_user_name;

select application_code, user_name
  from xx_tms_user_access
 where application_code = 'CUST_ROLLOUT'
 order by user_name;

select job_name, enabled, state
  from user_scheduler_jobs
 where job_name = 'XX_TMS_ADMIN_WORKER';

select object_name, object_type, status
  from user_objects
 where object_name in ('XX_TMS_SECURITY_PKG', 'XX_TMS_ADMIN_PKG', 'XXCR_SECURITY_PKG')
 order by object_name, object_type;

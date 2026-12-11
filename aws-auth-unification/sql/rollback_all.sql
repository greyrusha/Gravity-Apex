-- rollback_all.sql
-- Restores baseline PL/SQL packages, APEXlang applications, and pre-unification data flags on APEXQ_AWS.

whenever sqlerror exit failure rollback
set define off
set serveroutput on

prompt [1/3] Restoring baseline PL/SQL packages...
@@../baseline/plsql/xx_tms_security_pkg.sql
show errors package xx_tms_security_pkg
show errors package body xx_tms_security_pkg

@@../baseline/plsql/xx_tms_admin_pkg.sql
show errors package xx_tms_admin_pkg
show errors package body xx_tms_admin_pkg

@@../baseline/plsql/xxcr_security_pkg.sql
show errors package xxcr_security_pkg
show errors package body xxcr_security_pkg

prompt [2/3] Restoring baseline user/config/scheduler state...
delete from xx_tms_user_access where application_code = 'CUST_ROLLOUT';
delete from xx_tms_application where application_code = 'CUST_ROLLOUT';

update xx_tms_users
   set enabled_yn = 'Y',
       notes      = 'EBS FND_USER end-dated as of initial migration; local bridge preserved until review.',
       updated_on = systimestamp,
       updated_by = 'ROLLBACK'
 where ebs_user_name = 'CARRIELYN.WEBER';

update xxcr_app_users
   set enabled_yn = 'Y',
       notes      = 'Seeded Data Steward account from conversion workspace',
       updated_at = systimestamp,
       updated_by = 'ROLLBACK'
 where user_name = 'APEX.CONV';

update xxcr_sec_config
   set ebs_origin = 'https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp',
       enabled_yn = 'Y',
       updated_by = 'ROLLBACK',
       updated_at = systimestamp
 where application_id = 600;

commit;

declare
  l_enabled varchar2(10);
begin
  select enabled
    into l_enabled
    from user_scheduler_jobs
   where job_name = 'XX_TMS_ADMIN_WORKER';

  if l_enabled = 'FALSE' then
    dbms_scheduler.enable(name => 'XX_TMS_ADMIN_WORKER');
  end if;
exception
  when no_data_found then
    null;
end;
/

prompt [3/3] Re-importing baseline APEXlang applications...
apex import -id 115 -input c:/Dev/Gravity-Apex/aws-auth-unification/baseline/apexlang/f115/gbs-control-tower -workspace GL_ACCOUNTS
apex import -id 128 -input c:/Dev/Gravity-Apex/aws-auth-unification/baseline/apexlang/f128/gbs-control-tower128 -workspace GL_ACCOUNTS
apex import -id 300 -input c:/Dev/Gravity-Apex/aws-auth-unification/baseline/apexlang/f300/awp-alpine-ic -workspace GL_ACCOUNTS
apex import -id 400 -input c:/Dev/Gravity-Apex/aws-auth-unification/baseline/apexlang/f400/tms-admin-console -workspace GL_ACCOUNTS
apex import -id 600 -input c:/Dev/Gravity-Apex/aws-auth-unification/baseline/apexlang/f600/cust-rollout -workspace GL_ACCOUNTS

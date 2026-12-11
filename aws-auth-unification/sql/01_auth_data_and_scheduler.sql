-- 01_auth_data_and_scheduler.sql
-- Idempotent data, user-hygiene, and scheduler migration for AWS (APEXQ_AWS / GL_ACCOUNTS) auth unification.
-- Decisions implemented:
--   Issue 1 (Option A): Standardize on Prod EBS https://erptex.terex.com/OA_HTML/AppsLocalLogin.jsp
--   Issue 2 (Option A): Register App 600 (CUST_ROLLOUT) in XX_TMS_APPLICATION (CENTRAL)
--   Issue 4 (Option A): Grant CUST_ROLLOUT to CAMERON.BURRY & JOHN.MULROE; disable CARRIELYN.WEBER & APEX.CONV;
--                       keep ARTUR.RUSHEVICH as sole Console Admin; disable XX_TMS_ADMIN_WORKER job.

set define off

prompt [1/6] Ensuring XX_TMS_AUTH_CONFIG DEFAULT points to Prod EBS (erptex.terex.com)...
merge into xx_tms_auth_config t
using (
  select 'DEFAULT' as config_code,
         'https://erptex.terex.com/OA_HTML/AppsLocalLogin.jsp' as ebs_login_url,
         'Y' as enabled_yn
    from dual
) s
   on (t.config_code = s.config_code)
 when matched then
   update set
     t.ebs_login_url = s.ebs_login_url,
     t.enabled_yn    = s.enabled_yn,
     t.updated_on    = systimestamp,
     t.updated_by    = 'ARTUR.RUSHEVICH'
 when not matched then
   insert (config_code, ebs_login_url, enabled_yn, updated_on, updated_by)
   values (s.config_code, s.ebs_login_url, s.enabled_yn, systimestamp, 'ARTUR.RUSHEVICH');

prompt [2/6] Registering App 600 (CUST_ROLLOUT) in XX_TMS_APPLICATION...
merge into xx_tms_application d
using (
  select 'CUST_ROLLOUT' as application_code,
         600 as apex_application_id,
         'EBS Customer OU Rollout Workbench' as application_name,
         'CENTRAL' as access_mode,
         'Y' as enabled_yn
    from dual
) s
   on (d.application_code = s.application_code)
 when matched then
   update set
     d.apex_application_id = s.apex_application_id,
     d.application_name    = s.application_name,
     d.access_mode         = s.access_mode,
     d.enabled_yn          = s.enabled_yn
 when not matched then
   insert (application_code, apex_application_id, application_name, access_mode, enabled_yn, created_by)
   values (s.application_code, s.apex_application_id, s.application_name, s.access_mode, s.enabled_yn, 'ARTUR.RUSHEVICH');

insert into xx_tms_admin_audit (
  actor_email, target_email, application_code, action_name, action_status, action_detail
)
select 'ARTUR.RUSHEVICH', null, 'CUST_ROLLOUT', 'SAVE_APPLICATION', 'SUCCESS',
       'Registered App 600 (EBS Customer OU Rollout Workbench) for central TMS authentication.'
  from dual
 where not exists (
   select 1
     from xx_tms_admin_audit
    where application_code = 'CUST_ROLLOUT'
      and action_name = 'SAVE_APPLICATION'
      and action_status = 'SUCCESS'
 );

prompt [3/6] Granting CUST_ROLLOUT in XX_TMS_USER_ACCESS to existing App 600 non-Console-Admin users...
merge into xx_tms_user_access d
using (
  select lower(nvl(u.local_user_email, u.ebs_user_name)) as user_name,
         'CUST_ROLLOUT' as application_code
    from xx_tms_users u
   where u.ebs_user_name in ('CAMERON.BURRY', 'JOHN.MULROE')
     and u.enabled_yn = 'Y'
     and u.is_console_admin_yn = 'N'
) s
   on (d.user_name = s.user_name and d.application_code = s.application_code)
 when not matched then
   insert (user_name, application_code, granted_by)
   values (s.user_name, s.application_code, 'ARTUR.RUSHEVICH');

insert into xx_tms_admin_audit (
  actor_email, target_email, application_code, action_name, action_status, action_detail
)
select 'ARTUR.RUSHEVICH', u.ebs_user_name, 'CUST_ROLLOUT', 'SET_APPLICATION_ACCESS', 'SUCCESS',
       'Carried over App 600 access during auth unification.'
  from xx_tms_users u
 where u.ebs_user_name in ('CAMERON.BURRY', 'JOHN.MULROE')
   and u.enabled_yn = 'Y'
   and u.is_console_admin_yn = 'N'
   and not exists (
     select 1
       from xx_tms_admin_audit a
      where a.application_code = 'CUST_ROLLOUT'
        and a.target_email = u.ebs_user_name
        and a.action_name = 'SET_APPLICATION_ACCESS'
        and a.action_status = 'SUCCESS'
   );

prompt [4/6] Disabling end-dated CARRIELYN.WEBER in XX_TMS_USERS...
update xx_tms_users
   set enabled_yn = 'N',
       notes      = 'Disabled during auth unification: EBS FND_USER end-dated and @terex.com local bridge retired.',
       updated_on = systimestamp,
       updated_by = 'ARTUR.RUSHEVICH'
 where ebs_user_name = 'CARRIELYN.WEBER'
   and enabled_yn <> 'N';

insert into xx_tms_admin_audit (
  actor_email, target_email, application_code, action_name, action_status, action_detail
)
select 'ARTUR.RUSHEVICH', 'CARRIELYN.WEBER', null, 'SAVE_EBS_USER', 'SUCCESS',
       'Disabled CARRIELYN.WEBER in XX_TMS_USERS (EBS FND_USER end-dated; @terex.com local bridge retired).'
  from dual
 where not exists (
   select 1
     from xx_tms_admin_audit a
    where a.target_email = 'CARRIELYN.WEBER'
      and a.action_name = 'SAVE_EBS_USER'
      and a.action_detail like 'Disabled CARRIELYN.WEBER%'
 );

prompt [5/6] Disabling seeded non-EBS APEX.CONV in XXCR_APP_USERS and syncing XXCR_SEC_CONFIG...
update xxcr_app_users
   set enabled_yn = 'N',
       notes      = 'Disabled during auth unification: non-EBS seeded placeholder account.',
       updated_at = systimestamp,
       updated_by = 'ARTUR.RUSHEVICH'
 where user_name = 'APEX.CONV'
   and enabled_yn <> 'N';

update xxcr_sec_config
   set ebs_origin = 'https://erptex.terex.com/OA_HTML/AppsLocalLogin.jsp',
       enabled_yn = 'Y',
       updated_by = 'ARTUR.RUSHEVICH',
       updated_at = systimestamp
 where application_id = 600
   and ebs_origin <> 'https://erptex.terex.com/OA_HTML/AppsLocalLogin.jsp';

insert into xxcr_access_audit (actor, event_code, subject_user, details)
select 'ARTUR.RUSHEVICH', 'AUTH_UNIFICATION', 'APEX.CONV',
       'Disabled APEX.CONV placeholder account and migrated App 600 auth to central XX_TMS_SECURITY_PKG (Prod EBS).'
  from dual
 where not exists (
   select 1
     from xxcr_access_audit a
    where a.event_code = 'AUTH_UNIFICATION'
      and a.subject_user = 'APEX.CONV'
 );

prompt [6/6] Disabling obsolete XX_TMS_ADMIN_WORKER scheduler job and purging XX_TMS_ADMIN_KEY...
declare
  l_enabled varchar2(10);
begin
  select enabled
    into l_enabled
    from user_scheduler_jobs
   where job_name = 'XX_TMS_ADMIN_WORKER';

  if l_enabled = 'TRUE' then
    dbms_scheduler.disable(name => 'XX_TMS_ADMIN_WORKER', force => true);
  end if;
exception
  when no_data_found then
    null;
end;
/

delete from xx_tms_admin_key;

commit;

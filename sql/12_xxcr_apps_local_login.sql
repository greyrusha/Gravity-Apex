-- =============================================================================
-- 12_xxcr_apps_local_login.sql
-- Expand XXCR_SEC_CONFIG_CK2 to support /OA_HTML/AppsLocalLogin.jsp (and mLogin)
-- and configure App 600 EBS_ORIGIN = https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- =============================================================================

declare
  l_cnt pls_integer;
begin
  select count(*)
    into l_cnt
    from user_constraints
   where table_name = 'XXCR_SEC_CONFIG'
     and constraint_name = 'XXCR_SEC_CONFIG_CK2';

  if l_cnt > 0 then
    execute immediate 'alter table xxcr_sec_config drop constraint xxcr_sec_config_ck2';
  end if;

  execute immediate q'[
    alter table xxcr_sec_config add constraint xxcr_sec_config_ck2 check (
      regexp_like(
        ebs_origin,
        '^https://[A-Za-z0-9.-]+(:[0-9]+)?(/OA_HTML/AppsLocalLogin[.]jsp|/OA_HTML/RF[.]jsp[?]function_id=mLogin)?$',
        'i'
      )
    )
  ]';

  update xxcr_sec_config
     set ebs_origin = 'https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp',
         enabled_yn = 'Y',
         updated_by = coalesce(sys_context('APEX$SESSION', 'APP_USER'), user),
         updated_at = systimestamp
   where application_id = 600;

  if sql%rowcount = 0 then
    insert into xxcr_sec_config (application_id, ebs_origin, enabled_yn)
    values (600, 'https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp', 'Y');
  end if;

  insert into xxcr_access_audit (actor, event_code, details)
  values (
    coalesce(sys_context('APEX$SESSION', 'APP_USER'), user),
    'EBS_ORIGIN_SAVED',
    'Origin=https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp; enabled=Y (AppsLocalLogin.jsp X-Service AuthenticateUser)'
  );

  commit;
end;
/

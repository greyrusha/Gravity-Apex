-- =============================================================================
-- 14_xxcr_sec_role_cap.sql
-- B4 from applications/cust-rollout/app600_review_v4.md: demoting a user did not
-- demote their per-project overrides, so a FINANCE_APPROVER override kept working
-- after the user was demoted to VIEWER globally.
--   * effective_role caps any XXCR_PROJECT_ACCESS role at the user's global role
--     (same rank rule save_project_access already applies on save).
--   * save_user caps stored overrides above the new global role, notes it on the
--     row, and adds "project overrides capped=n" to the USER_ROLE_SAVED audit.
-- Body = live XXCR_SECURITY_PKG body on APEXQ_AWS (2026-12-03 16:44) + only these
-- edits. SPEC unchanged, so dependents (XXCR_ROLLOUT_PKG) are not invalidated.
-- Target: GL_ACCOUNTS on APEXQ_AWS. Run in SQLcl as GL_ACCOUNTS.
-- DEPLOYED 2026-12-10 18:50:19 on APEXQ_AWS: compiled in 10 s, no errors,
-- 0 invalid XXCR% objects, deployed user_source identical to this body.
-- Rollback: applications/cust-rollout/db/xxcr_security_pkg_body_aws_20261210_pre_b4.sql
-- =============================================================================
set define off
set sqlblanklines on

create or replace package body xxcr_security_pkg as
  c_application_id constant pls_integer := 600;


  function valid_username(p_username in varchar2) return boolean is
  begin
    return p_username is not null
       and length(p_username) <= 100
       and regexp_like(p_username, '^[A-Z0-9][A-Z0-9._@-]*$', 'c');
  end valid_username;

  -- Wave 1 (H1): True 4-role SoD lattice meet (ROLLOUT_ADMIN top, VIEWER bottom; FINANCE_APPROVER and DATA_STEWARD are incomparable peers)
  function sod_meet(p_role_a in varchar2, p_role_b in varchar2) return varchar2 deterministic is
    l_a varchar2(30) := upper(trim(p_role_a));
    l_b varchar2(30) := upper(trim(p_role_b));
  begin
    if l_a is null or l_b is null
       or l_a not in ('ROLLOUT_ADMIN', 'FINANCE_APPROVER', 'DATA_STEWARD', 'VIEWER')
       or l_b not in ('ROLLOUT_ADMIN', 'FINANCE_APPROVER', 'DATA_STEWARD', 'VIEWER') then
      return null;
    end if;
    if l_a = l_b then
      return l_a;
    elsif l_a = 'ROLLOUT_ADMIN' then
      return l_b;
    elsif l_b = 'ROLLOUT_ADMIN' then
      return l_a;
    else
      return 'VIEWER';
    end if;
  end sod_meet;

  function cap_role(p_proj_role in varchar2, p_global_role in varchar2) return varchar2 is
  begin
    if p_proj_role is null then
      return null;
    end if;
    return sod_meet(p_proj_role, p_global_role);
  end cap_role;


  function current_app_user return varchar2 is
  begin
    return upper(trim(coalesce(
      sys_context('APEX$SESSION', 'APP_USER'),
      apex_application.g_user,
      user
    )));
  end current_app_user;


  function provisioned_admin(p_user in varchar2) return boolean is
    l_cnt pls_integer;
  begin
    if not valid_username(p_user) then
      return false;
    end if;

    select count(*)
      into l_cnt
      from xxcr_app_users
     where user_name = p_user
       and enabled_yn = 'Y'
       and role_code = 'ROLLOUT_ADMIN';

    return l_cnt = 1;
  end provisioned_admin;


  procedure log_security_event(
    p_event_code   in varchar2,
    p_subject_user in varchar2 default null,
    p_project_id   in number   default null,
    p_details      in varchar2 default null
  ) is
    l_actor varchar2(100) := nvl(current_app_user, 'SYSTEM');
  begin
    insert into xxcr_access_audit (actor, event_code, subject_user, project_id, details)
    values (l_actor, p_event_code, upper(trim(p_subject_user)), p_project_id, substr(p_details, 1, 1000));
  end log_security_event;


  function authenticate(
    p_username in varchar2,
    p_password in varchar2
  ) return boolean is
  begin
    return xx_tms_security_pkg.authenticate_ebs(p_username, p_password);
  end authenticate;


  function effective_role(
    p_project_id in number   default null,
    p_user       in varchar2 default null
  ) return varchar2 is
    -- Wave 1 (M12): When p_user is omitted outside an APEX session, never fall back to schema owner (GL_ACCOUNTS)
    l_apex_user    varchar2(100) := upper(trim(coalesce(
                                      sys_context('APEX$SESSION', 'APP_USER'),
                                      case when apex_application.g_flow_id = c_application_id
                                           then nullif(upper(trim(apex_application.g_user)), 'NOBODY')
                                      end
                                    )));
    l_user         varchar2(100) := upper(trim(coalesce(p_user, l_apex_user)));
    l_global_role  xxcr_app_users.role_code%type;
    l_all_projects xxcr_app_users.all_projects_yn%type;
    l_user_enabled xxcr_app_users.enabled_yn%type;
    l_proj_role    xxcr_project_access.project_role_code%type;
    l_proj_enabled xxcr_project_access.enabled_yn%type;
  begin
    if l_user is null or not valid_username(l_user) then
      return null;
    end if;

    -- Gate 1: Master application admission governed centrally in App 400 (CUST_ROLLOUT)
    if not xx_tms_security_pkg.can_access(l_user, c_application_id) then
      return null;
    end if;

    -- Gate 2: App 600 SoD role lookup; any CUST_ROLLOUT-authorized TMS user defaults to VIEWER
    begin
      select role_code, all_projects_yn, enabled_yn
        into l_global_role, l_all_projects, l_user_enabled
        from xxcr_app_users
       where user_name = l_user;

      if l_user_enabled <> 'Y' then
        return null;
      end if;
    exception
      when no_data_found then
        l_global_role  := 'VIEWER';
        l_all_projects := 'Y';
    end;

    -- Global Rollout Administrator always holds ROLLOUT_ADMIN across all projects
    if l_global_role = 'ROLLOUT_ADMIN' then
      return 'ROLLOUT_ADMIN';
    end if;

    -- If no project specified yet, return global role only when user has all_projects_yn='Y' or at least 1 active project grant
    if p_project_id is null then
      if l_all_projects = 'Y' then
        return l_global_role;
      end if;
      begin
        select project_role_code
          into l_proj_role
          from xxcr_project_access
         where user_name = l_user
           and enabled_yn = 'Y'
         order by decode(project_role_code, 'FINANCE_APPROVER', 1, 'DATA_STEWARD', 2, 'VIEWER', 3, 9),
                  project_id
         fetch first 1 row only;
        return cap_role(l_proj_role, l_global_role);
      exception
        when no_data_found then
          return null;
      end;
    end if;

    -- Check project-specific override / grant first
    begin
      select project_role_code, enabled_yn
        into l_proj_role, l_proj_enabled
        from xxcr_project_access
       where project_id = p_project_id
         and user_name = l_user;

      if l_proj_enabled = 'N' then
        return null;
      end if;
      return cap_role(l_proj_role, l_global_role);
    exception
      when no_data_found then
        if l_all_projects = 'Y' then
          return l_global_role;
        else
          return null;
        end if;
    end;
  end effective_role;


  function role_label(p_role_code in varchar2) return varchar2 deterministic is
  begin
    return case p_role_code
      when 'ROLLOUT_ADMIN'    then 'Rollout Admin (IT / Lead)'
      when 'FINANCE_APPROVER' then 'Finance Approver (Checker)'
      when 'DATA_STEWARD'     then 'Data Steward (Maker)'
      when 'VIEWER'           then 'Read-Only Viewer'
      else 'No Access'
    end;
  end role_label;


  function can_access_app return boolean is
    l_user varchar2(100) := current_app_user;
  begin
    return apex_application.g_flow_id = c_application_id
       and apex_authentication.is_authenticated
       and xx_tms_security_pkg.can_access(l_user, c_application_id)
       and effective_role(null, l_user) is not null;
  end can_access_app;


  function is_admin return boolean is
    l_user varchar2(100) := current_app_user;
  begin
    return apex_application.g_flow_id = c_application_id
       and apex_authentication.is_authenticated
       and xx_tms_security_pkg.can_access(l_user, c_application_id)
       and provisioned_admin(l_user);
  end is_admin;


  function resolve_active_project(
    p_requested_id in number   default null,
    p_fallback_yn  in varchar2 default 'N'
  ) return number is
    l_user varchar2(100) := current_app_user;
    l_id   number;
  begin
    if p_requested_id is not null then
      select min(p.project_id)
        into l_id
        from xxcr_projects p
       where p.project_id = p_requested_id
         and effective_role(p.project_id, l_user) is not null;
      if l_id is not null or upper(nvl(p_fallback_yn, 'N')) <> 'Y' then
        return l_id;
      end if;
    end if;

    select min(p.project_id)
      into l_id
      from xxcr_projects p
     where effective_role(p.project_id, l_user) is not null;

    return l_id;
  end resolve_active_project;


  function can_admin_project(p_project_id in number default null) return boolean is
    l_proj_id number := resolve_active_project(p_project_id);
  begin
    return can_access_app
       and l_proj_id is not null
       and effective_role(l_proj_id, current_app_user) = 'ROLLOUT_ADMIN';
  end can_admin_project;


  function can_view_project(p_project_id in number default null) return boolean is
    l_proj_id number := resolve_active_project(p_project_id);
  begin
    return can_access_app
       and l_proj_id is not null
       and effective_role(l_proj_id, current_app_user) is not null;
  end can_view_project;


  function can_edit_data(p_project_id in number default null) return boolean is
    l_proj_id number := resolve_active_project(p_project_id);
  begin
    return can_access_app
       and l_proj_id is not null
       and effective_role(l_proj_id, current_app_user) in ('ROLLOUT_ADMIN', 'DATA_STEWARD');
  end can_edit_data;


  function can_approve_finance(p_project_id in number default null) return boolean is
    l_proj_id number := resolve_active_project(p_project_id);
  begin
    return can_access_app
       and l_proj_id is not null
       and effective_role(l_proj_id, current_app_user) in ('ROLLOUT_ADMIN', 'FINANCE_APPROVER');
  end can_approve_finance;


  function can_edit_or_approve(p_project_id in number default null) return boolean is
    l_proj_id number := resolve_active_project(p_project_id);
  begin
    return can_access_app
       and l_proj_id is not null
       and effective_role(l_proj_id, current_app_user) in ('ROLLOUT_ADMIN', 'DATA_STEWARD', 'FINANCE_APPROVER');
  end can_edit_or_approve;


  procedure save_user(
    p_username        in varchar2,
    p_role_code       in varchar2,
    p_all_projects_yn in varchar2 default 'Y',
    p_enabled_yn      in varchar2 default 'Y',
    p_full_name       in varchar2 default null,
    p_email_address   in varchar2 default null,
    p_notes           in varchar2 default null
  ) is
    l_user         varchar2(32767) := upper(trim(p_username));
    l_actor        varchar2(100)   := current_app_user;
    l_all_proj     varchar2(1)     := case when upper(trim(p_all_projects_yn)) = 'N' then 'N' else 'Y' end;
    l_enabled      varchar2(1)     := case when upper(trim(p_enabled_yn)) = 'N' then 'N' else 'Y' end;
    l_full_name    varchar2(240)   := trim(p_full_name);
    l_email        varchar2(240)   := trim(p_email_address);
    l_other_admins pls_integer := 0;
    l_new_proj_role xxcr_project_access.project_role_code%type;
    l_capped       pls_integer := 0;
  begin
    if not is_admin then
      raise_application_error(-20520, 'Rollout Administrator access is required to manage users.');
    end if;

    if not valid_username(l_user)
       or p_role_code is null
       or p_role_code not in ('ROLLOUT_ADMIN', 'FINANCE_APPROVER', 'DATA_STEWARD', 'VIEWER') then
      raise_application_error(-20521, 'Enter a valid EBS username and SoD role (ROLLOUT_ADMIN, FINANCE_APPROVER, DATA_STEWARD, or VIEWER).');
    end if;

    if p_role_code = 'ROLLOUT_ADMIN' then
      l_all_proj := 'Y';
    end if;

    -- Enrich Full Name & Email from central XX_TMS_USERS first, then EBS FND_USER@ADG when blank
    if l_full_name is null or l_email is null then
      begin
        select nvl(l_full_name, substr(tu.full_name, 1, 240)),
               nvl(l_email, substr(coalesce(tu.email_address, tu.local_user_email), 1, 240))
          into l_full_name, l_email
          from xx_tms_users tu
         where tu.ebs_user_name = l_user
         fetch first 1 row only;
      exception
        when no_data_found then
          null;
      end;
    end if;

    if l_full_name is null or l_email is null then
      begin
        select /*+ driving_site(fu) */
               nvl(l_full_name, substr(fu.description, 1, 240)),
               nvl(l_email, substr(fu.email_address, 1, 240))
          into l_full_name, l_email
          from apps.fnd_user@adg fu
         where fu.user_name = l_user
         fetch first 1 row only;
      exception
        when others then
          null;
      end;
    end if;

    -- Serialize user table updates to prevent locking out the last active ROLLOUT_ADMIN
    lock table xxcr_app_users in exclusive mode wait 10;

    if not is_admin then
      raise_application_error(-20520, 'Rollout Administrator access is required to manage users.');
    end if;

    if l_user = l_actor and (p_role_code <> 'ROLLOUT_ADMIN' or l_enabled <> 'Y') then
      raise_application_error(-20522, 'Anti-Lockout Guard: You cannot disable or demote your own Rollout Administrator account.');
    end if;

    if p_role_code <> 'ROLLOUT_ADMIN' or l_enabled <> 'Y' then
      -- Wave 1 (D3/M2): Only count other ROLLOUT_ADMINs who can actually authenticate to App 600 via TMS (App 400)
      l_other_admins := 0;
      for r_adm in (
        select user_name
          from xxcr_app_users
         where user_name <> l_user
           and role_code = 'ROLLOUT_ADMIN'
           and enabled_yn = 'Y'
      ) loop
        if xx_tms_security_pkg.can_access(r_adm.user_name, c_application_id) then
          l_other_admins := l_other_admins + 1;
        end if;
      end loop;
      if l_other_admins = 0 then
        raise_application_error(-20523, 'Anti-Lockout Guard: At least one active ROLLOUT_ADMIN user with App 600 TMS access must remain enabled.');
      end if;
    end if;

    merge into xxcr_app_users t
    using (select l_user as user_name from dual) s
       on (t.user_name = s.user_name)
     when matched then
       update set
         role_code       = p_role_code,
         all_projects_yn = l_all_proj,
         enabled_yn      = l_enabled,
         full_name       = coalesce(l_full_name, t.full_name),
         email_address   = coalesce(l_email, t.email_address),
         notes           = coalesce(trim(p_notes), t.notes),
         updated_at      = systimestamp,
         updated_by      = l_actor
     when not matched then
       insert (
         user_name, full_name, email_address, role_code,
         all_projects_yn, enabled_yn, notes, created_by, updated_by
       ) values (
         l_user, l_full_name, l_email, p_role_code,
         l_all_proj, l_enabled, trim(p_notes), l_actor, l_actor
       );

    -- Wave 1 (H1): Cap stored per-project overrides via SoD lattice meet (incompatible Maker/Checker roles drop to VIEWER)
    if p_role_code <> 'ROLLOUT_ADMIN' then
      for r_pa in (
        select access_id, project_role_code, notes
          from xxcr_project_access
         where user_name = l_user
      ) loop
        l_new_proj_role := sod_meet(r_pa.project_role_code, p_role_code);
        if l_new_proj_role is not null and l_new_proj_role <> r_pa.project_role_code then
          update xxcr_project_access
             set notes             = substr(trim(r_pa.notes || ' [Capped ' || r_pa.project_role_code || ' -> ' || l_new_proj_role || ' on global role change]'), 1, 500),
                 project_role_code = l_new_proj_role,
                 updated_at        = systimestamp,
                 updated_by        = l_actor
           where access_id = r_pa.access_id;
          l_capped := l_capped + 1;
        end if;
      end loop;
    end if;

    log_security_event(
      p_event_code   => 'USER_ROLE_SAVED',
      p_subject_user => l_user,
      p_details      => 'Role=' || p_role_code || '; all_projects=' || l_all_proj || '; enabled=' || l_enabled
                        || case when l_capped > 0 then '; project overrides capped=' || l_capped end
    );
  end save_user;


  procedure save_project_access(
    p_project_id        in number,
    p_username          in varchar2,
    p_project_role_code in varchar2,
    p_enabled_yn        in varchar2 default 'Y',
    p_notes             in varchar2 default null
  ) is
    l_user        varchar2(100) := upper(trim(p_username));
    l_actor       varchar2(100) := current_app_user;
    l_enabled     varchar2(1)   := case when upper(trim(p_enabled_yn)) = 'N' then 'N' else 'Y' end;
    l_global_role xxcr_app_users.role_code%type;
  begin
    if not is_admin then
      raise_application_error(-20520, 'Rollout Administrator access is required to assign project roles.');
    end if;

    if p_project_id is null or not valid_username(l_user) then
      raise_application_error(-20524, 'Select a valid Conversion Project, EBS User, and Project Role.');
    end if;

    if p_project_role_code is null
       or p_project_role_code not in ('FINANCE_APPROVER', 'DATA_STEWARD', 'VIEWER') then
      raise_application_error(-20534, 'Per-project overrides cannot grant ROLLOUT_ADMIN; choose FINANCE_APPROVER, DATA_STEWARD, or VIEWER.');
    end if;

    begin
      select role_code
        into l_global_role
        from xxcr_app_users
       where user_name = l_user;
    exception
      when no_data_found then
        if xx_tms_security_pkg.can_access(l_user, c_application_id) then
          l_global_role := 'VIEWER';
        else
          raise_application_error(
            -20525,
            'Grant "' || l_user || '" CUST_ROLLOUT access in TMS Administration Console (App 400) or add them on Tab 1 before assigning per-project overrides.'
          );
        end if;
    end;

    -- Wave 1 (H1): Enforce 4-role SoD lattice (FINANCE_APPROVER and DATA_STEWARD are incomparable peers)
    if sod_meet(p_project_role_code, l_global_role) <> p_project_role_code then
      raise_application_error(
        -20546,
        'Segregation of Duties Lattice Guard: Project role "' || p_project_role_code
        || '" is incompatible with or exceeds user "' || l_user || '" global role ("' || l_global_role || '").'
      );
    end if;

    merge into xxcr_project_access t
    using (select p_project_id as project_id, l_user as user_name from dual) s
       on (t.project_id = s.project_id and t.user_name = s.user_name)
     when matched then
       update set
         project_role_code = p_project_role_code,
         enabled_yn        = l_enabled,
         notes             = coalesce(trim(p_notes), t.notes),
         updated_at        = systimestamp,
         updated_by        = l_actor
     when not matched then
       insert (
         project_id, user_name, project_role_code, enabled_yn, notes, created_by, updated_by
       ) values (
         p_project_id, l_user, p_project_role_code, l_enabled, trim(p_notes), l_actor, l_actor
       );

    log_security_event(
      p_event_code   => 'PROJECT_ACCESS_SAVED',
      p_subject_user => l_user,
      p_project_id   => p_project_id,
      p_details      => 'ProjectRole=' || p_project_role_code || '; enabled=' || l_enabled
    );
  end save_project_access;


  procedure save_ebs_origin(
    p_ebs_origin in varchar2,
    p_enabled_yn in varchar2 default 'Y'
  ) is
  begin
    if not is_admin then
      raise_application_error(-20520, 'Rollout Administrator access is required.');
    end if;

    raise_application_error(
      -20535,
      'EBS authentication endpoint is managed centrally in TMS Administration Console (App 400).'
    );
  end save_ebs_origin;

end xxcr_security_pkg;
/

show errors package body xxcr_security_pkg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID';

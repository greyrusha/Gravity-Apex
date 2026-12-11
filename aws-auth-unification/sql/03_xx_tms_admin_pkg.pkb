create or replace package body xx_tms_admin_pkg as
  c_workspace constant varchar2(30) := 'GL_ACCOUNTS';


  function actor return varchar2 is
  begin
    return nvl(
      trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), apex_application.g_user)),
      user
    );
  end actor;


  procedure assert_workspace_admin(p_actor varchar2 default null) is
    l_actor varchar2(255) := nvl(trim(p_actor), actor);
  begin
    if not xx_tms_security_pkg.is_workspace_admin(l_actor) then
      raise_application_error(-20701,
        'TMS Console Administrator authorization is required.');
    end if;
  end assert_workspace_admin;


  procedure audit_action(
    p_actor_email      varchar2,
    p_target_email     varchar2,
    p_application_code varchar2,
    p_action_name      varchar2,
    p_action_status    varchar2,
    p_action_detail    varchar2,
    p_request_id       varchar2 default null
  ) is
    pragma autonomous_transaction;
    l_actor_email  varchar2(255) := substr(nvl(trim(p_actor_email), 'UNKNOWN'), 1, 255);
    l_target_email varchar2(255) := substr(trim(p_target_email), 1, 255);
  begin
    insert into xx_tms_admin_audit (
      actor_email, target_email, application_code, action_name,
      action_status, action_detail, request_id
    ) values (
      l_actor_email, l_target_email,
      upper(trim(p_application_code)), upper(trim(p_action_name)),
      upper(trim(p_action_status)), substr(p_action_detail, 1, 4000),
      p_request_id
    );
    commit;
  exception
    when others then
      rollback;
  end audit_action;


  function normalize_application_codes(p_codes varchar2) return varchar2 is
    l_result varchar2(4000);
    l_code   varchar2(30);
    l_count  number;
    l_seen   varchar2(4000) := ':';
    l_parts  apex_t_varchar2 := apex_string.split(nvl(p_codes, ''), ':');
  begin
    for i in 1 .. l_parts.count loop
      l_code := upper(trim(l_parts(i)));
      if l_code is not null then
        if not regexp_like(l_code, '^[A-Z][A-Z0-9_]{0,29}$') then
          raise_application_error(-20705,
            'Invalid application code: ' || substr(l_code, 1, 100));
        end if;
        select count(*)
          into l_count
          from xx_tms_application
         where application_code = l_code
           and access_mode = 'CENTRAL'
           and enabled_yn = 'Y';
        if l_count <> 1 then
          raise_application_error(-20706,
            'Application ' || l_code || ' is not enabled for central maintenance.');
        end if;
        if instr(l_seen, ':' || l_code || ':') = 0 then
          l_seen := l_seen || l_code || ':';
          l_result := case when l_result is null then l_code
                           else l_result || ':' || l_code end;
        end if;
      end if;
    end loop;
    return l_result;
  end normalize_application_codes;


  -- Resolves a provisioned EBS username in XX_TMS_USERS into the canonical lowercase key stored in XX_TMS_USER_ACCESS.
  procedure resolve_access_target(
    p_identifier     in  varchar2,
    p_access_key     out varchar2,
    p_alt_key        out varchar2,
    p_display_target out varchar2
  ) is
    l_ident         varchar2(255) := trim(p_identifier);
    l_ebs_user      xx_tms_users.ebs_user_name%type;
    l_local_email   xx_tms_users.local_user_email%type;
    l_console_admin xx_tms_users.is_console_admin_yn%type;
  begin
    if l_ident is null then
      raise_application_error(-20707, 'User account identifier is required.');
    end if;

    begin
      select ebs_user_name, local_user_email, is_console_admin_yn
        into l_ebs_user, l_local_email, l_console_admin
        from xx_tms_users
       where ebs_user_name = upper(l_ident)
          or local_user_email = lower(l_ident)
       order by case when ebs_user_name = upper(l_ident) then 0 else 1 end
       fetch first 1 row only;
    exception
      when no_data_found then
        raise_application_error(-20707, 'TMS user account was not found in XX_TMS_USERS.');
    end;

    if l_console_admin = 'Y' then
      raise_application_error(-20708,
        'Console administrators have automatic application access and are read-only here.');
    end if;

    p_access_key     := lower(nvl(l_local_email, l_ebs_user));
    p_alt_key        := case when l_local_email is not null then lower(l_ebs_user) else null end;
    p_display_target := l_ebs_user;
  end resolve_access_target;


  procedure apply_central_assignments(
    p_email             varchar2,
    p_application_codes varchar2,
    p_actor             varchar2,
    p_display_target    out varchar2
  ) is
    l_codes      varchar2(4000) := normalize_application_codes(p_application_codes);
    l_access_key varchar2(255);
    l_alt_key    varchar2(255);
    l_actor      varchar2(255)  := trim(p_actor);
  begin
    resolve_access_target(p_email, l_access_key, l_alt_key, p_display_target);

    if l_alt_key is not null then
      delete from xx_tms_user_access u
       where u.user_name = l_alt_key
         and exists (
           select 1
             from xx_tms_application a
            where a.application_code = u.application_code
              and a.access_mode = 'CENTRAL'
         );
    end if;

    delete from xx_tms_user_access u
     where u.user_name = l_access_key
       and exists (
         select 1
           from xx_tms_application a
          where a.application_code = u.application_code
            and a.access_mode = 'CENTRAL'
       )
       and (l_codes is null
            or instr(':' || l_codes || ':', ':' || u.application_code || ':') = 0);

    if l_codes is not null then
      for r in (
        select trim(column_value) as application_code
          from table(apex_string.split(l_codes, ':'))
      ) loop
        merge into xx_tms_user_access d
        using (
          select l_access_key       as user_name,
                 r.application_code as application_code
            from dual
        ) s
           on (d.user_name = s.user_name
               and d.application_code = s.application_code)
         when not matched then insert (
           user_name, application_code, granted_by
         ) values (
           s.user_name, s.application_code, l_actor
         );
      end loop;
    end if;
  end apply_central_assignments;


  procedure create_user(
    p_email             in  varchar2,
    p_first_name        in  varchar2,
    p_last_name         in  varchar2,
    p_temp_password     in  varchar2,
    p_application_codes in  varchar2,
    p_message           out varchar2
  ) is
    l_actor varchar2(255) := actor;
  begin
    assert_workspace_admin(l_actor);
    raise_application_error(-20750,
      'Legacy @terex.com local workspace bridge accounts have been retired; manage TMS (EBS) users instead.');
  end create_user;


  procedure reset_password(
    p_email         in  varchar2,
    p_temp_password in  varchar2,
    p_message       out varchar2
  ) is
    l_actor varchar2(255) := actor;
  begin
    assert_workspace_admin(l_actor);
    raise_application_error(-20750,
      'Legacy @terex.com local workspace bridge accounts have been retired; manage TMS (EBS) users instead.');
  end reset_password;


  procedure set_account_locked(
    p_email      in  varchar2,
    p_locked_yn  in  varchar2,
    p_message    out varchar2
  ) is
    l_actor varchar2(255) := actor;
  begin
    assert_workspace_admin(l_actor);
    raise_application_error(-20750,
      'Legacy @terex.com local workspace bridge accounts have been retired; manage TMS (EBS) users instead.');
  end set_account_locked;


  procedure set_user_applications(
    p_email             in  varchar2,
    p_application_codes in  varchar2,
    p_message           out varchar2
  ) is
    l_actor          varchar2(255) := actor;
    l_codes          varchar2(4000);
    l_display_target varchar2(255) := trim(p_email);
  begin
    assert_workspace_admin(l_actor);
    l_codes := normalize_application_codes(p_application_codes);
    apply_central_assignments(p_email, l_codes, l_actor, l_display_target);
    commit;
    p_message := case when l_codes is null
      then 'All centrally managed application access removed.'
      else 'Centrally managed application access set to: ' || l_codes || '.' end;
    audit_action(l_actor, l_display_target, null, 'SET_APPLICATIONS',
      'SUCCESS', p_message);
  exception
    when others then
      rollback;
      audit_action(l_actor, l_display_target, null, 'SET_APPLICATIONS',
        'ERROR', sqlerrm);
      raise;
  end set_user_applications;


  procedure set_user_application_access(
    p_email            in  varchar2,
    p_application_code in  varchar2,
    p_enabled_yn       in  varchar2,
    p_message          out varchar2
  ) is
    l_actor          varchar2(255) := actor;
    l_code           varchar2(30)  := upper(trim(p_application_code));
    l_enabled_yn     varchar2(1)   := upper(trim(p_enabled_yn));
    l_access_key     varchar2(255);
    l_alt_key        varchar2(255);
    l_display_target varchar2(255) := trim(p_email);
    l_count          number;
  begin
    assert_workspace_admin(l_actor);
    resolve_access_target(p_email, l_access_key, l_alt_key, l_display_target);
    if l_enabled_yn not in ('Y', 'N') then
      raise_application_error(-20712, 'Access Enabled must be Y or N.');
    end if;
    select count(*)
      into l_count
      from xx_tms_application
     where application_code = l_code
       and access_mode = 'CENTRAL'
       and enabled_yn = 'Y';
    if l_count <> 1 then
      raise_application_error(-20706,
        'Application ' || substr(l_code, 1, 100) ||
        ' is not enabled for central maintenance.');
    end if;

    if l_enabled_yn = 'Y' then
      if l_alt_key is not null then
        delete from xx_tms_user_access
         where user_name = l_alt_key
           and application_code = l_code;
      end if;

      merge into xx_tms_user_access d
      using (select l_access_key as user_name, l_code as application_code from dual) s
         on (d.user_name = s.user_name
             and d.application_code = s.application_code)
       when not matched then insert (user_name, application_code, granted_by)
         values (s.user_name, s.application_code, l_actor);
      p_message := 'Application access enabled.';
    else
      delete from xx_tms_user_access
       where user_name in (l_access_key, nvl(l_alt_key, l_access_key))
         and application_code = l_code;
      p_message := 'Application access disabled.';
    end if;
    commit;
    audit_action(l_actor, l_display_target, l_code, 'SET_APPLICATION_ACCESS',
      'SUCCESS', p_message);
  exception
    when others then
      rollback;
      audit_action(l_actor, l_display_target, l_code, 'SET_APPLICATION_ACCESS',
        'ERROR', sqlerrm);
      raise;
  end set_user_application_access;


  procedure save_application(
    p_application_code    in  varchar2,
    p_apex_application_id in  number,
    p_application_name    in  varchar2,
    p_access_mode         in  varchar2,
    p_enabled_yn          in  varchar2,
    p_message             out varchar2
  ) is
    l_actor             varchar2(255) := actor;
    l_code              varchar2(30)  := upper(trim(p_application_code));
    l_mode              varchar2(20)  := upper(trim(p_access_mode));
    l_enabled           varchar2(1)   := upper(trim(p_enabled_yn));
    l_live_name         varchar2(255);
    l_name              varchar2(255);
    l_count             number;
    l_existing_id       number;
    l_scheme_count      number;
    l_unprotected_pages number;
  begin
    assert_workspace_admin(l_actor);
    if not regexp_like(l_code, '^[A-Z][A-Z0-9_]{0,29}$') then
      raise_application_error(-20730,
        'Application Code must begin with a letter and contain only A-Z, 0-9, or underscore.');
    end if;
    if p_apex_application_id is null or p_apex_application_id = 400 then
      raise_application_error(-20731,
        'Select a governed application other than the administration console.');
    end if;
    if l_mode not in ('CENTRAL', 'LEGACY_READ_ONLY') then
      raise_application_error(-20732, 'Access Mode is invalid.');
    end if;
    if l_enabled not in ('Y', 'N') then
      raise_application_error(-20733, 'Enabled must be Y or N.');
    end if;

    select application_name
      into l_live_name
      from apex_applications
     where application_id = p_apex_application_id
       and workspace = c_workspace
       and owner = c_workspace;
    l_name := substr(nvl(trim(p_application_name), l_live_name), 1, 255);

    begin
      select apex_application_id
        into l_existing_id
        from xx_tms_application
       where application_code = l_code;
      if l_existing_id <> p_apex_application_id then
        raise_application_error(-20734,
          'An existing Application Code cannot be reassigned to another APEX application.');
      end if;
    exception
      when no_data_found then null;
    end;

    select count(*)
      into l_count
      from xx_tms_application
     where apex_application_id = p_apex_application_id
       and application_code <> l_code;
    if l_count > 0 then
      raise_application_error(-20735,
        'The selected APEX application is already registered under another code.');
    end if;

    if l_mode = 'CENTRAL' and l_enabled = 'Y' then
      select count(*)
        into l_scheme_count
        from apex_application_authorization
       where application_id = p_apex_application_id
         and (
           (authorization_scheme_name = 'TMS Application Access'
            and instr(lower(attributes), 'xx_tms_security_pkg.can_access') > 0)
           or
           (p_apex_application_id = 600
            and authorization_scheme_name = 'Application Access (Provisioned EBS User)'
            and instr(lower(attributes), 'xxcr_security_pkg.can_access_app') > 0)
         );

      select count(*)
        into l_unprotected_pages
        from apex_application_pages
       where application_id = p_apex_application_id
         and page_id not in (0, 9998, 9999)
         and p_apex_application_id <> 600
         and nvl(authorization_scheme, '-') <> 'TMS Application Access';

      if l_scheme_count <> 1 or l_unprotected_pages <> 0 then
        raise_application_error(-20736,
          'Central access cannot be enabled until TMS Application Access protects every business page.');
      end if;
    end if;

    merge into xx_tms_application d
    using (
      select l_code                as application_code,
             p_apex_application_id as apex_application_id,
             l_name                as application_name,
             l_mode                as access_mode,
             l_enabled             as enabled_yn
        from dual
    ) s
       on (d.application_code = s.application_code)
     when matched then update set
       d.application_name = s.application_name,
       d.access_mode      = s.access_mode,
       d.enabled_yn       = s.enabled_yn
     when not matched then insert (
       application_code, apex_application_id, application_name,
       access_mode, enabled_yn, created_by
     ) values (
       s.application_code, s.apex_application_id, s.application_name,
       s.access_mode, s.enabled_yn, l_actor
     );
    commit;
    p_message := case when l_enabled = 'Y' then
      'Application registered and enabled.' else
      'Application registered but disabled.' end;
    audit_action(l_actor, null, l_code, 'SAVE_APPLICATION',
      'SUCCESS', p_message || ' APEX application ' || p_apex_application_id || '.');
  exception
    when no_data_found then
      rollback;
      audit_action(l_actor, null, l_code, 'SAVE_APPLICATION',
        'ERROR', 'The selected application was not found in GL_ACCOUNTS.');
      raise_application_error(-20737,
        'The selected application was not found in GL_ACCOUNTS.');
    when others then
      rollback;
      audit_action(l_actor, null, l_code, 'SAVE_APPLICATION',
        'ERROR', sqlerrm);
      raise;
  end save_application;


  procedure save_ebs_user(
    p_ebs_user_name       in  varchar2,
    p_local_user_email    in  varchar2 default null,
    p_full_name           in  varchar2 default null,
    p_enabled_yn          in  varchar2 default 'Y',
    p_is_console_admin_yn in  varchar2 default 'N',
    p_notes               in  varchar2 default null,
    p_message             out varchar2
  ) is
    l_actor             varchar2(255) := actor;
    l_ebs_user          varchar2(100) := upper(trim(p_ebs_user_name));
    l_local_email       varchar2(255) := lower(trim(p_local_user_email));
    l_enabled           varchar2(1)   := upper(trim(nvl(p_enabled_yn, 'Y')));
    l_admin             varchar2(1)   := upper(trim(nvl(p_is_console_admin_yn, 'N')));
    l_ebs_email         varchar2(255);
    l_ebs_end_dated     varchar2(1)   := 'N';
    l_adg_warning       varchar2(255);
    l_dup_email         pls_integer;
    l_existing_admin_yn varchar2(1);
    l_other_admins      pls_integer;
  begin
    assert_workspace_admin(l_actor);

    if l_ebs_user is null or length(l_ebs_user) > 100
       or not regexp_like(l_ebs_user, '^[A-Z0-9][A-Z0-9._@-]*$', 'c') then
      raise_application_error(-20739,
        'EBS Username is required (uppercase letters, digits, ., _, @, or -).');
    end if;

    if l_local_email is not null
       and not regexp_like(l_local_email, '^[[:alnum:]._%+-]+@terex[.]com$', 'i') then
      raise_application_error(-20702,
        'Optional Email Address must end in @terex.com.');
    end if;

    if l_enabled not in ('Y', 'N') or l_admin not in ('Y', 'N') then
      raise_application_error(-20712, 'Enabled and Console Administrator flags must be Y or N.');
    end if;

    begin
      execute immediate
        'select lower(trim(email_address)),
                case when end_date is not null and end_date <= trunc(sysdate) then ''Y'' else ''N'' end
           from apps.fnd_user@ADG
          where upper(user_name) = :1
          fetch first 1 row only'
        into l_ebs_email, l_ebs_end_dated
        using l_ebs_user;
    exception
      when no_data_found then
        raise_application_error(-20740,
          'EBS user ' || l_ebs_user || ' was not found in TMS (FND_USER).');
      when others then
        if sqlcode = -20740 then
          raise;
        end if;
        l_adg_warning := ' (EBS FND_USER check unavailable; saved locally.)';
    end;

    if l_local_email is null
       and l_ebs_email is not null
       and regexp_like(l_ebs_email, '^[[:alnum:]._%+-]+@terex[.]com$', 'i') then
      select count(*)
        into l_dup_email
        from xx_tms_users
       where local_user_email = l_ebs_email
         and ebs_user_name <> l_ebs_user;
      if l_dup_email = 0 then
        l_local_email := l_ebs_email;
      end if;
    end if;

    if l_local_email is not null then
      select count(*)
        into l_dup_email
        from xx_tms_users
       where local_user_email = l_local_email
         and ebs_user_name <> l_ebs_user;
      if l_dup_email > 0 then
        raise_application_error(-20743,
          'Email ' || l_local_email || ' is already mapped to another EBS user.');
      end if;
    end if;

    if l_ebs_user = upper(trim(l_actor)) and (l_enabled = 'N' or l_admin = 'N') then
      raise_application_error(-20741,
        'You cannot disable or remove Console Administrator rights from your own account.');
    end if;

    begin
      select is_console_admin_yn
        into l_existing_admin_yn
        from xx_tms_users
       where ebs_user_name = l_ebs_user;
    exception
      when no_data_found then
        l_existing_admin_yn := 'N';
    end;

    if l_existing_admin_yn = 'Y' and (l_enabled = 'N' or l_admin = 'N') then
      select count(*)
        into l_other_admins
        from xx_tms_users
       where enabled_yn = 'Y'
         and is_console_admin_yn = 'Y'
         and ebs_user_name <> l_ebs_user;
      if l_other_admins = 0 then
        raise_application_error(-20742,
          'At least one enabled Console Administrator must remain.');
      end if;
    end if;

    merge into xx_tms_users t
    using (
      select l_ebs_user as ebs_user_name from dual
    ) s
       on (t.ebs_user_name = s.ebs_user_name)
     when matched then update set
       t.local_user_email    = coalesce(l_local_email, t.local_user_email),
       t.full_name           = coalesce(trim(p_full_name), t.full_name),
       t.email_address       = coalesce(l_ebs_email, l_local_email, t.email_address),
       t.enabled_yn          = l_enabled,
       t.is_console_admin_yn = l_admin,
       t.notes               = coalesce(trim(p_notes), t.notes),
       t.updated_on          = systimestamp,
       t.updated_by          = l_actor
     when not matched then insert (
       ebs_user_name, local_user_email, full_name, email_address,
       enabled_yn, is_console_admin_yn, notes,
       created_on, created_by, updated_on, updated_by
     ) values (
       l_ebs_user, l_local_email, substr(trim(p_full_name), 1, 255),
       coalesce(l_ebs_email, l_local_email),
       l_enabled, l_admin, substr(trim(p_notes), 1, 1000),
       systimestamp, l_actor, systimestamp, l_actor
     );

    commit;
    p_message := 'TMS user ' || l_ebs_user || ' saved (' ||
                 case when l_enabled = 'Y' then 'Enabled' else 'Disabled' end ||
                 case when l_admin = 'Y' then ', Console Administrator' else ', End User' end ||
                 ').' ||
                 case when l_ebs_end_dated = 'Y' then ' Warning: EBS FND_USER account is end-dated.' end ||
                 l_adg_warning;
    audit_action(l_actor, l_ebs_user, null, 'SAVE_EBS_USER', 'SUCCESS', p_message);
  exception
    when others then
      rollback;
      audit_action(l_actor, nvl(l_ebs_user, p_ebs_user_name), null, 'SAVE_EBS_USER',
        'ERROR', sqlerrm);
      raise;
  end save_ebs_user;


  procedure save_application_access_grid(
    p_application_code in  varchar2,
    p_all_users        in  apex_application_global.vc_arr2,
    p_checked_users    in  apex_application_global.vc_arr2,
    p_message          out varchar2
  ) is
    l_actor      varchar2(255) := actor;
    l_code       varchar2(30)  := upper(trim(p_application_code));
    l_changed    pls_integer   := 0;
    l_current    number;
    l_desired    boolean;
    l_msg        varchar2(4000);
    l_access_key varchar2(255);
    l_alt_key    varchar2(255);
    l_disp       varchar2(255);

    function is_checked(p_user varchar2) return boolean is
      l_target varchar2(255) := lower(trim(p_user));
    begin
      if p_checked_users.count > 0 then
        for j in 1 .. p_checked_users.count loop
          if lower(trim(p_checked_users(j))) = l_target then
            return true;
          end if;
        end loop;
      end if;
      return false;
    end is_checked;
  begin
    assert_workspace_admin(l_actor);
    if l_code is null then
      raise_application_error(-20830, 'Select an application.');
    end if;

    if p_all_users.count > 0 then
      for i in 1 .. p_all_users.count loop
        resolve_access_target(p_all_users(i), l_access_key, l_alt_key, l_disp);

        select count(*)
          into l_current
          from xx_tms_user_access
         where application_code = l_code
           and user_name in (l_access_key, nvl(l_alt_key, l_access_key));

        l_desired := is_checked(p_all_users(i));
        if (l_desired and l_current = 0) or (not l_desired and l_current > 0) then
          set_user_application_access(
            p_email            => p_all_users(i),
            p_application_code => l_code,
            p_enabled_yn       => case when l_desired then 'Y' else 'N' end,
            p_message          => l_msg
          );
          l_changed := l_changed + 1;
        end if;
      end loop;
    end if;

    p_message := case when l_changed = 0
      then 'No application access changes were required.'
      else l_changed || ' application access change(s) saved.' end;
  end save_application_access_grid;


  procedure save_auth_config(
    p_ebs_login_url in  varchar2,
    p_enabled_yn    in  varchar2 default 'Y',
    p_message       out varchar2
  ) is
    l_actor     varchar2(255) := actor;
    l_login_url varchar2(500);
    l_enabled   varchar2(1)   := upper(trim(nvl(p_enabled_yn, 'Y')));
  begin
    assert_workspace_admin(l_actor);
    l_login_url := trim(p_ebs_login_url);
    if regexp_like(l_login_url, '/OA_HTML/AppsLocalLogin[.]jsp[?]$', 'i') then
      l_login_url := substr(l_login_url, 1, length(l_login_url) - 1);
    end if;

    if l_login_url is null
       or not regexp_like(
         l_login_url,
         '^https://[A-Za-z0-9.-]+(:[0-9]+)?/OA_HTML/(AppsLocalLogin[.]jsp|RF[.]jsp[?]function_id=mLogin)$',
         'i'
       ) then
      raise_application_error(-20744,
        'EBS Local Login URL must be https://<host>/OA_HTML/AppsLocalLogin.jsp (root SSO URLs are not permitted).');
    end if;

    if l_enabled not in ('Y', 'N') then
      raise_application_error(-20712, 'Enabled flag must be Y or N.');
    end if;

    merge into xx_tms_auth_config t
    using (select 'DEFAULT' as config_code from dual) s
       on (t.config_code = s.config_code)
     when matched then update set
       t.ebs_login_url = l_login_url,
       t.enabled_yn    = l_enabled,
       t.updated_on    = systimestamp,
       t.updated_by    = l_actor
     when not matched then insert (
       config_code, ebs_login_url, enabled_yn, updated_on, updated_by
     ) values (
       'DEFAULT', l_login_url, l_enabled, systimestamp, l_actor
     );

    commit;
    p_message := 'EBS local login endpoint saved: ' || l_login_url ||
                 case when l_enabled = 'Y' then ' (Enabled).' else ' (Disabled).' end;
    audit_action(l_actor, null, 'APP_400', 'SAVE_AUTH_CONFIG', 'SUCCESS', p_message);
  exception
    when others then
      rollback;
      audit_action(l_actor, null, 'APP_400', 'SAVE_AUTH_CONFIG', 'ERROR', sqlerrm);
      raise;
  end save_auth_config;


  procedure run_pending_requests is
  begin
    delete from xx_tms_admin_key;
    commit;
  end run_pending_requests;
end xx_tms_admin_pkg;
/

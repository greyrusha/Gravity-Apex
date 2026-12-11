-- Baseline PL/SQL snapshot captured from APEXQ_AWS (GL_ACCOUNTS) on 2026-12-03
set define off

create or replace package xxcr_security_pkg authid definer as

  -- APEX Custom Authentication Callback (validates against EBS AppsLocalLogin.jsp X-Service: AuthenticateUser/logout, with mLogin fallback)
  function authenticate(
    p_username in varchar2,
    p_password in varchar2
  ) return boolean;

  -- SQL-callable Effective Role Resolver for a Project & User
  -- Returns ROLLOUT_ADMIN | FINANCE_APPROVER | DATA_STEWARD | VIEWER | NULL
  function effective_role(
    p_project_id in number   default null,
    p_user       in varchar2 default null
  ) return varchar2;

  -- Friendly Role Badge Label
  function role_label(p_role_code in varchar2) return varchar2 deterministic;

  -- APEX Authorization Scheme Helpers
  function can_access_app return boolean;
  function is_admin return boolean;
  function can_admin_project(p_project_id in number default null) return boolean;
  function can_view_project(p_project_id in number default null) return boolean;
  function can_edit_data(p_project_id in number default null) return boolean;
  function can_approve_finance(p_project_id in number default null) return boolean;
  function can_edit_or_approve(p_project_id in number default null) return boolean;

  -- Active Project Session Resolver (returns requested project_id if authorized, NULL if unauthorized, or fallback first authorized project when p_fallback_yn='Y')
  function resolve_active_project(
    p_requested_id in number   default null,
    p_fallback_yn  in varchar2 default 'N'
  ) return number;

  -- Administration & Provisioning APIs (Restricted to ROLLOUT_ADMIN)
  procedure save_user(
    p_username        in varchar2,
    p_role_code       in varchar2,
    p_all_projects_yn in varchar2 default 'Y',
    p_enabled_yn      in varchar2 default 'Y',
    p_full_name       in varchar2 default null,
    p_email_address   in varchar2 default null,
    p_notes           in varchar2 default null
  );

  procedure save_project_access(
    p_project_id        in number,
    p_username          in varchar2,
    p_project_role_code in varchar2,
    p_enabled_yn        in varchar2 default 'Y',
    p_notes             in varchar2 default null
  );

  procedure save_ebs_origin(
    p_ebs_origin in varchar2,
    p_enabled_yn in varchar2 default 'Y'
  );

  procedure log_security_event(
    p_event_code   in varchar2,
    p_subject_user in varchar2 default null,
    p_project_id   in number   default null,
    p_details      in varchar2 default null
  );

end xxcr_security_pkg;
/

create or replace package body xxcr_security_pkg as

  c_application_id constant pls_integer := 600;

  procedure clear_http_state is
  begin
    apex_web_service.clear_request_headers;
    apex_web_service.clear_request_cookies;
    apex_web_service.g_headers.delete;
    apex_web_service.g_response_cookies.delete;
  end clear_http_state;

  function valid_username(p_username in varchar2) return boolean is
  begin
    return p_username is not null
       and length(p_username) <= 100
       and regexp_like(p_username, '^[A-Z0-9][A-Z0-9._@-]*$', 'c');
  end valid_username;

  function current_app_user return varchar2 is
  begin
    return upper(trim(coalesce(
      sys_context('APEX$SESSION', 'APP_USER'),
      apex_application.g_user,
      user
    )));
  end current_app_user;

  function app_enabled return boolean is
    l_cnt pls_integer;
  begin
    if apex_application.g_flow_id is not null and apex_application.g_flow_id <> c_application_id then
      return false;
    end if;
    select count(*)
      into l_cnt
      from xxcr_sec_config
     where application_id = c_application_id
       and enabled_yn = 'Y';
    return l_cnt = 1;
  end app_enabled;

  function provisioned(
    p_user  in varchar2,
    p_admin in boolean default false
  ) return boolean is
    l_cnt pls_integer;
  begin
    if not app_enabled or not valid_username(p_user) then
      return false;
    end if;
    select count(*)
      into l_cnt
      from xxcr_app_users
     where user_name = p_user
       and enabled_yn = 'Y'
       and (not p_admin or role_code = 'ROLLOUT_ADMIN');
    return l_cnt = 1;
  end provisioned;

  procedure record_login(
    p_user    in varchar2,
    p_code    in varchar2,
    p_details in varchar2 default null
  ) is
    pragma autonomous_transaction;
    l_actor   varchar2(100) := 'UNKNOWN';
    l_subject varchar2(100);
  begin
    if valid_username(p_user) then
      l_actor   := p_user;
      l_subject := p_user;
    end if;
    insert into xxcr_access_audit (actor, event_code, subject_user, details)
    values (l_actor, p_code, l_subject, substr(p_details, 1, 1000));
    commit;
  exception
    when others then
      rollback;
  end record_login;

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

  procedure decode_login(
    p_response   in  clob,
    p_user       out varchar2,
    p_token_name out varchar2,
    p_token      out varchar2
  ) is
    l_root json_object_t;
    l_data json_object_t;
  begin
    if p_response is null then
      raise_application_error(-20510, 'Invalid EBS login response');
    end if;
    if regexp_like(ltrim(dbms_lob.substr(p_response, 20, 1)), '^<') then
      select x.user_name, x.token_name, x.token_value
        into p_user, p_token_name, p_token
        from xmltable(
               '/response/data'
               passing xmltype(p_response)
               columns
                 user_name   varchar2(4000) path 'userName',
                 token_name  varchar2(4000) path 'accessTokenName',
                 token_value varchar2(4000) path 'accessToken'
             ) x;
    else
      l_root       := json_object_t.parse(p_response);
      l_data       := l_root.get_object('data');
      p_user       := l_data.get_string('userName');
      p_token_name := l_data.get_string('accessTokenName');
      p_token      := l_data.get_string('accessToken');
    end if;
  end decode_login;

  function cookie_part_ok(
    p_value   in varchar2,
    p_is_name in boolean default false
  ) return boolean is
  begin
    return p_value is not null
       and length(p_value) <= 4000
       and instr(p_value, chr(10)) = 0
       and instr(p_value, chr(13)) = 0
       and instr(p_value, ';') = 0
       and instr(p_value, ',') = 0
       and not regexp_like(p_value, '[[:space:]]')
       and (not p_is_name or instr(p_value, '=') = 0);
  end cookie_part_ok;

  function encode_uri_component(p_val in varchar2) return varchar2 is
    l_raw  raw(32767);
    l_len  pls_integer;
    l_byte raw(1);
    l_code pls_integer;
    l_out  varchar2(32767);
  begin
    if p_val is null then
      return null;
    end if;

    l_raw := utl_i18n.string_to_raw(p_val, 'AL32UTF8');
    l_len := utl_raw.length(l_raw);
    for i in 1 .. l_len loop
      l_byte := utl_raw.substr(l_raw, i, 1);
      l_code := to_number(rawtohex(l_byte), 'XX');
      if (l_code between 65 and 90)
         or (l_code between 97 and 122)
         or (l_code between 48 and 57)
         or l_code in (45, 46, 95, 126) then
        l_out := l_out || utl_i18n.raw_to_char(l_byte, 'AL32UTF8');
      else
        l_out := l_out || '%' || upper(rawtohex(l_byte));
      end if;
    end loop;

    return l_out;
  end encode_uri_component;

  function unescape_js_string(p_val in varchar2) return varchar2 is
    l_len  pls_integer;
    l_pos  pls_integer := 1;
    l_next varchar2(1);
    l_hex  varchar2(4);
    l_out  varchar2(32767);
  begin
    if p_val is null then
      return null;
    end if;

    l_len := length(p_val);
    while l_pos <= l_len loop
      if substr(p_val, l_pos, 1) = '\' and l_pos < l_len then
        l_next := substr(p_val, l_pos + 1, 1);
        if l_next = 'x'
           and l_pos + 3 <= l_len
           and regexp_like(substr(p_val, l_pos + 2, 2), '^[0-9A-Fa-f]{2}$') then
          l_hex := '00' || substr(p_val, l_pos + 2, 2);
          l_out := l_out || unistr('\' || l_hex);
          l_pos := l_pos + 4;
        elsif l_next = 'u'
              and l_pos + 5 <= l_len
              and regexp_like(substr(p_val, l_pos + 2, 4), '^[0-9A-Fa-f]{4}$') then
          l_hex := substr(p_val, l_pos + 2, 4);
          l_out := l_out || unistr('\' || l_hex);
          l_pos := l_pos + 6;
        elsif l_next in ('\', '''', '"', '/') then
          l_out := l_out || l_next;
          l_pos := l_pos + 2;
        elsif l_next = 'n' then
          l_out := l_out || chr(10);
          l_pos := l_pos + 2;
        elsif l_next = 'r' then
          l_out := l_out || chr(13);
          l_pos := l_pos + 2;
        elsif l_next = 't' then
          l_out := l_out || chr(9);
          l_pos := l_pos + 2;
        else
          l_out := l_out || l_next;
          l_pos := l_pos + 2;
        end if;
      else
        l_out := l_out || substr(p_val, l_pos, 1);
        l_pos := l_pos + 1;
      end if;
    end loop;

    return l_out;
  end unescape_js_string;

  function js_field(
    p_body in varchar2,
    p_key  in varchar2
  ) return varchar2 is
  begin
    if p_body is null or p_key is null then
      return null;
    end if;

    if regexp_like(p_body, '(^|[,{[:space:]])[''"]?' || p_key || '[''"]?[[:space:]]*:[[:space:]]*''(([^''\\]|\\.)*)''', 'i') then
      return regexp_substr(p_body, '(^|[,{[:space:]])[''"]?' || p_key || '[''"]?[[:space:]]*:[[:space:]]*''(([^''\\]|\\.)*)''', 1, 1, 'i', 2);
    elsif regexp_like(p_body, '(^|[,{[:space:]])[''"]?' || p_key || '[''"]?[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"', 'i') then
      return regexp_substr(p_body, '(^|[,{[:space:]])[''"]?' || p_key || '[''"]?[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"', 1, 1, 'i', 2);
    else
      return regexp_substr(p_body, '(^|[,{[:space:]])[''"]?' || p_key || '[''"]?[[:space:]]*:[[:space:]]*([^,}' || chr(10) || chr(13) || '''"[:space:]]+)', 1, 1, 'i', 2);
    end if;
  end js_field;

  function validate_with_ebs(
    p_username in  varchar2,
    p_password in  varchar2,
    p_detail   out varchar2
  ) return boolean is
    l_login_url     xxcr_sec_config.ebs_origin%type;
    l_origin        varchar2(255);
    l_mode          varchar2(10) := 'LOCAL';
    l_req_body      varchar2(32767);
    l_response      clob;
    l_resp_vc       varchar2(8000);
    l_status        pls_integer;
    l_user          varchar2(4000);
    l_userid        varchar2(4000);
    l_auth_status   varchar2(4000);
    l_xsid          varchar2(4000);
    l_redir_url     varchar2(4000);
    l_err_code      varchar2(4000);
    l_token_name    varchar2(4000);
    l_token         varchar2(4000);
    l_cookie_header varchar2(32767);
    l_has_token     boolean := false;

    procedure append_cookie(p_name in varchar2, p_value in varchar2) is
    begin
      if not cookie_part_ok(p_name, true) or not cookie_part_ok(p_value) then
        raise_application_error(-20511, 'Invalid EBS cookie');
      end if;
      if l_cookie_header is not null then
        l_cookie_header := l_cookie_header || '; ';
      end if;
      l_cookie_header := l_cookie_header || p_name || '=' || p_value;
    end append_cookie;

    procedure collect_response_cookies is
      l_cookie_index pls_integer;
    begin
      l_cookie_index := apex_web_service.g_response_cookies.first;
      while l_cookie_index is not null loop
        if apex_web_service.g_response_cookies(l_cookie_index).name is not null
           and apex_web_service.g_response_cookies(l_cookie_index).value is not null then
          append_cookie(
            apex_web_service.g_response_cookies(l_cookie_index).name,
            apex_web_service.g_response_cookies(l_cookie_index).value
          );
          if upper(apex_web_service.g_response_cookies(l_cookie_index).name) <> 'JSESSIONID' then
            l_has_token := true;
          end if;
        end if;
        l_cookie_index := apex_web_service.g_response_cookies.next(l_cookie_index);
      end loop;
    end collect_response_cookies;

    procedure end_remote_session(p_mode in varchar2 default 'LOCAL') is
      l_logout_response clob;
    begin
      clear_http_state;
      if l_cookie_header is not null then
        if p_mode = 'LOCAL' and l_login_url is not null then
          apex_web_service.g_request_headers(1).name  := 'X-Service';
          apex_web_service.g_request_headers(1).value := 'logout';
          apex_web_service.g_request_headers(2).name  := 'Content-Type';
          apex_web_service.g_request_headers(2).value := 'application/x-www-form-urlencoded';
          apex_web_service.g_request_headers(3).name  := 'Cookie';
          apex_web_service.g_request_headers(3).value := l_cookie_header;
          l_logout_response := apex_web_service.make_rest_request(
            p_url              => l_login_url || '?',
            p_http_method      => 'POST',
            p_body             => 'username=' || encode_uri_component(p_username) || chr(38) || 'lang=US',
            p_transfer_timeout => 15
          );
        elsif p_mode = 'MLOGIN' and l_origin is not null then
          apex_web_service.g_request_headers(1).name  := 'Cookie';
          apex_web_service.g_request_headers(1).value := l_cookie_header;
          l_logout_response := apex_web_service.make_rest_request(
            p_url              => l_origin || '/OA_HTML/RF.jsp?function_id=mLogout',
            p_http_method      => 'GET',
            p_transfer_timeout => 15
          );
        end if;
      end if;
      l_logout_response := null;
      clear_http_state;
    exception
      when others then
        l_logout_response := null;
        clear_http_state;
    end end_remote_session;

    procedure scrub_locals is
    begin
      l_req_body      := null;
      l_response      := null;
      l_resp_vc       := null;
      l_xsid          := null;
      l_redir_url     := null;
      l_token_name    := null;
      l_token         := null;
      l_cookie_header := null;
    end scrub_locals;
  begin
    begin
      select ebs_origin
        into l_login_url
        from xxcr_sec_config
       where application_id = c_application_id
         and enabled_yn = 'Y';
    exception
      when no_data_found then
        p_detail := 'App 600 EBS authentication endpoint is not configured or is disabled.';
        return false;
    end;

    l_login_url := trim(l_login_url);
    if regexp_like(l_login_url, '/OA_HTML/AppsLocalLogin[.]jsp[?]$', 'i') then
      l_login_url := substr(l_login_url, 1, length(l_login_url) - 1);
    end if;

    if regexp_like(l_login_url, '^https://[A-Za-z0-9.-]+(:[0-9]+)?/OA_HTML/AppsLocalLogin[.]jsp$', 'i') then
      l_mode := 'LOCAL';
      clear_http_state;
      apex_web_service.g_request_headers(1).name  := 'X-Service';
      apex_web_service.g_request_headers(1).value := 'AuthenticateUser';
      apex_web_service.g_request_headers(2).name  := 'Content-Type';
      apex_web_service.g_request_headers(2).value := 'application/x-www-form-urlencoded';

      l_req_body := 'username=' || encode_uri_component(p_username) ||
                    chr(38) || 'password=' || encode_uri_component(p_password);
      l_response := apex_web_service.make_rest_request(
        p_url              => l_login_url || '?',
        p_http_method      => 'POST',
        p_body             => l_req_body,
        p_transfer_timeout => 20
      );
      l_req_body := null;
      l_status   := apex_web_service.g_status_code;
      collect_response_cookies;

      if l_status in (301, 302, 303, 307, 308) then
        end_remote_session('LOCAL');
        scrub_locals;
        p_detail := 'EBS login endpoint redirected to SSO (HTTP ' || l_status || '). Verify AppsLocalLogin.jsp URL.';
        return false;
      end if;

      if l_status is null or l_status <> 200 then
        end_remote_session('LOCAL');
        scrub_locals;
        p_detail := 'EBS AppsLocalLogin.jsp returned HTTP ' || nvl(to_char(l_status), 'NULL') || '.';
        return false;
      end if;

      l_resp_vc     := dbms_lob.substr(l_response, 8000, 1);
      l_auth_status := unescape_js_string(js_field(l_resp_vc, 'status'));
      l_userid      := unescape_js_string(js_field(l_resp_vc, 'userid'));
      l_user        := unescape_js_string(js_field(l_resp_vc, 'username'));
      l_xsid        := unescape_js_string(js_field(l_resp_vc, 'xsid'));
      l_redir_url   := unescape_js_string(js_field(l_resp_vc, 'url'));
      l_err_code    := coalesce(
        unescape_js_string(js_field(l_resp_vc, 'errCode')),
        unescape_js_string(js_field(l_resp_vc, 'errorCode'))
      );

      if lower(nvl(l_auth_status, 'failed')) <> 'success' then
        end_remote_session('LOCAL');
        scrub_locals;
        p_detail := 'EBS AppsLocalLogin.jsp rejected credentials (' || nvl(l_err_code, 'FND_APPL_LOGIN_FAILED') || ').';
        return false;
      end if;

      if nvl(l_userid, '-1') in ('-1', '0')
         or not regexp_like(l_userid, '^[1-9][0-9]*$')
         or l_user is null
         or upper(l_user) <> upper(trim(p_username))
         or instr(lower(nvl(l_redir_url, '')), 'errcode=') > 0
         or ((l_xsid is null or l_xsid = '-1') and l_cookie_header is null) then
        end_remote_session('LOCAL');
        scrub_locals;
        p_detail := 'EBS AppsLocalLogin.jsp returned an unauthenticated or mismatched user session.';
        return false;
      end if;

      -- Immediately close remote EBS session; zero tokens or passwords persist
      end_remote_session('LOCAL');
      scrub_locals;
      p_detail := 'Authenticated via EBS AppsLocalLogin.jsp (user_id=' || l_userid || ')';
      return true;
    elsif regexp_like(l_login_url, '^https://[A-Za-z0-9.-]+(:[0-9]+)?(/OA_HTML/RF[.]jsp[?]function_id=mLogin)?$', 'i') then
      l_mode   := 'MLOGIN';
      l_origin := regexp_replace(l_login_url, '/OA_HTML/.*$', '', 1, 1, 'i');

      clear_http_state;
      apex_web_service.g_request_headers(1).name  := 'Accept';
      apex_web_service.g_request_headers(1).value := 'application/json, application/xml';

      l_response := apex_web_service.make_rest_request(
        p_url              => l_origin || '/OA_HTML/RF.jsp?function_id=mLogin',
        p_http_method      => 'GET',
        p_username         => p_username,
        p_password         => p_password,
        p_scheme           => 'Basic',
        p_transfer_timeout => 20
      );
      l_status := apex_web_service.g_status_code;
      collect_response_cookies;

      if l_status is null or l_status <> 200 then
        end_remote_session('MLOGIN');
        scrub_locals;
        p_detail := 'EBS /OA_HTML/RF.jsp?function_id=mLogin rejected credentials (HTTP ' || nvl(to_char(l_status), 'NULL') || ').';
        return false;
      end if;

      decode_login(l_response, l_user, l_token_name, l_token);

      if l_token is not null and l_token <> '-1' then
        if l_token_name is null then
          raise_application_error(-20512, 'Invalid EBS token response');
        end if;
        append_cookie(l_token_name, l_token);
        l_has_token := true;
      end if;

      if l_user is null
         or upper(l_user) <> upper(trim(p_username))
         or l_token = '-1'
         or not l_has_token then
        end_remote_session('MLOGIN');
        scrub_locals;
        p_detail := 'EBS mLogin returned an unauthenticated or mismatched user session.';
        return false;
      end if;

      end_remote_session('MLOGIN');
      scrub_locals;
      p_detail := 'Authenticated via EBS HTTPS mLogin';
      return true;
    else
      p_detail := 'App 600 EBS login URL must be https://<host>/OA_HTML/AppsLocalLogin.jsp.';
      return false;
    end if;
  exception
    when others then
      p_detail := 'EBS local login verification failed: ' || substr(sqlerrm, 1, 500);
      end_remote_session(l_mode);
      scrub_locals;
      clear_http_state;
      return false;
  end validate_with_ebs;

  function authenticate(
    p_username in varchar2,
    p_password in varchar2
  ) return boolean is
    l_user   varchar2(32767) := upper(trim(p_username));
    l_detail varchar2(1000);
  begin
    if apex_application.g_flow_id is null or apex_application.g_flow_id <> c_application_id then
      return false;
    end if;

    if p_password is null or not provisioned(l_user) then
      record_login(l_user, 'LOGIN_DENIED', 'User not provisioned or disabled in XXCR_APP_USERS');
      return false;
    end if;

    if not validate_with_ebs(trim(p_username), p_password, l_detail) then
      record_login(l_user, 'LOGIN_FAILED', l_detail);
      return false;
    end if;

    -- Re-verify provisioning in case access was revoked while EBS responded
    if not provisioned(l_user) then
      record_login(l_user, 'LOGIN_DENIED', 'User disabled during EBS verification');
      return false;
    end if;

    record_login(l_user, 'LOGIN_OK', l_detail);
    return true;
  exception
    when others then
      clear_http_state;
      record_login(l_user, 'LOGIN_ERROR', sqlerrm);
      return false;
  end authenticate;

  function effective_role(
    p_project_id in number   default null,
    p_user       in varchar2 default null
  ) return varchar2 is
    l_user          varchar2(100) := upper(trim(nvl(p_user, current_app_user)));
    l_global_role   xxcr_app_users.role_code%type;
    l_all_projects  xxcr_app_users.all_projects_yn%type;
    l_proj_role     xxcr_project_access.project_role_code%type;
    l_proj_enabled  xxcr_project_access.enabled_yn%type;
  begin
    if not app_enabled or not valid_username(l_user) then
      return null;
    end if;

    begin
      select role_code, all_projects_yn
        into l_global_role, l_all_projects
        from xxcr_app_users
       where user_name = l_user
         and enabled_yn = 'Y';
    exception
      when no_data_found then
        return null;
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
        return l_proj_role;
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
      return l_proj_role;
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
  begin
    return apex_application.g_flow_id = c_application_id
       and apex_authentication.is_authenticated
       and provisioned(current_app_user);
  end can_access_app;

  function is_admin return boolean is
  begin
    return apex_application.g_flow_id = c_application_id
       and apex_authentication.is_authenticated
       and provisioned(current_app_user, true);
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
    l_other_admins pls_integer;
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

    -- Optional non-blocking enrichment of Full Name & Email from EBS FND_USER@ADG when blank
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
      select count(*)
        into l_other_admins
        from xxcr_app_users
       where user_name <> l_user
         and role_code = 'ROLLOUT_ADMIN'
         and enabled_yn = 'Y';
      if l_other_admins = 0 then
        raise_application_error(-20523, 'Anti-Lockout Guard: At least one active ROLLOUT_ADMIN user must remain enabled.');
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

    log_security_event(
      p_event_code   => 'USER_ROLE_SAVED',
      p_subject_user => l_user,
      p_details      => 'Role=' || p_role_code || '; all_projects=' || l_all_proj || '; enabled=' || l_enabled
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
    l_proj_rank   pls_integer;
    l_glob_rank   pls_integer;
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
        raise_application_error(-20525, 'Add EBS user "' || l_user || '" on Tab 1 (EBS Users & Global Roles) before granting per-project overrides.');
    end;

    l_proj_rank := case p_project_role_code
                     when 'FINANCE_APPROVER' then 3
                     when 'DATA_STEWARD'     then 2
                     when 'VIEWER'           then 1
                     else 9
                   end;
    l_glob_rank := case l_global_role
                     when 'ROLLOUT_ADMIN'    then 4
                     when 'FINANCE_APPROVER' then 3
                     when 'DATA_STEWARD'     then 2
                     when 'VIEWER'           then 1
                     else 0
                   end;

    if l_proj_rank > l_glob_rank then
      raise_application_error(
        -20534,
        'Segregation of Duties Guard: Project role "' || p_project_role_code
        || '" cannot exceed user "' || l_user || '" global role ("' || l_global_role || '").'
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
    l_origin  varchar2(255) := trim(p_ebs_origin);
    l_enabled varchar2(1)   := case when upper(trim(p_enabled_yn)) = 'N' then 'N' else 'Y' end;
    l_actor   varchar2(100) := current_app_user;
  begin
    if not is_admin then
      raise_application_error(-20520, 'Rollout Administrator access is required to update EBS Auth Origin.');
    end if;

    if l_enabled = 'N' then
      raise_application_error(-20531, 'Anti-Lockout Guard: EBS Authentication cannot be disabled from the UI; use SQLcl maintenance if intentionally taking App 600 offline.');
    end if;

    if regexp_like(l_origin, '/OA_HTML/AppsLocalLogin[.]jsp[?]$', 'i') then
      l_origin := substr(l_origin, 1, length(l_origin) - 1);
    end if;
    l_origin := rtrim(l_origin, '/');

    if regexp_like(l_origin, '^https://[A-Za-z0-9.-]+(:[0-9]+)?/OA_HTML/AppsLocalLogin[.]jsp$', 'i') then
      l_origin := lower(regexp_substr(l_origin, '^https://[A-Za-z0-9.-]+(:[0-9]+)?', 1, 1, 'i'))
                  || '/OA_HTML/AppsLocalLogin.jsp';
    elsif regexp_like(l_origin, '^https://[A-Za-z0-9.-]+(:[0-9]+)?/OA_HTML/RF[.]jsp[?]function_id=mLogin$', 'i') then
      l_origin := lower(regexp_substr(l_origin, '^https://[A-Za-z0-9.-]+(:[0-9]+)?', 1, 1, 'i'))
                  || '/OA_HTML/RF.jsp?function_id=mLogin';
    elsif regexp_like(l_origin, '^https://[A-Za-z0-9.-]+(:[0-9]+)?$', 'i') then
      l_origin := lower(l_origin);
    end if;

    if l_origin is null or not regexp_like(
      l_origin,
      '^https://[A-Za-z0-9.-]+(:[0-9]+)?(/OA_HTML/AppsLocalLogin[.]jsp|/OA_HTML/RF[.]jsp[?]function_id=mLogin)?$',
      'c'
    ) then
      raise_application_error(-20526, 'EBS Login URL must be https://<host>/OA_HTML/AppsLocalLogin.jsp (for example: https://erpdev4tex.terex.com/OA_HTML/AppsLocalLogin.jsp).');
    end if;

    update xxcr_sec_config
       set ebs_origin = l_origin,
           enabled_yn = l_enabled,
           updated_by = l_actor,
           updated_at = systimestamp
     where application_id = c_application_id;

    log_security_event(
      p_event_code => 'EBS_ORIGIN_SAVED',
      p_details    => 'Origin=' || l_origin || '; enabled=' || l_enabled
    );
  end save_ebs_origin;

end xxcr_security_pkg;
/

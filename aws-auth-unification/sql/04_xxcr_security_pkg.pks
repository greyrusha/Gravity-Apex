create or replace package xxcr_security_pkg authid definer as

  -- APEX Authentication Compatibility Wrapper (delegates to central xx_tms_security_pkg.authenticate_ebs)
  function authenticate(
    p_username in varchar2,
    p_password in varchar2
  ) return boolean;

  -- SQL-callable Effective Role Resolver for a Project & User
  -- Gate 1: Requires central CUST_ROLLOUT access in App 400 (xx_tms_security_pkg.can_access(..., 600)).
  -- Gate 2: Defaults to VIEWER unless overridden or disabled in XXCR_APP_USERS / XXCR_PROJECT_ACCESS.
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

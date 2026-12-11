create or replace package xx_tms_security_pkg authid definer as
  -- Returns true if the user is an enabled TMS Console Administrator in XX_TMS_USERS.
  function is_workspace_admin(
    p_user_name in varchar2
  ) return boolean;

  -- Returns true if the user is an active Console Administrator in XX_TMS_USERS.
  function is_console_admin(
    p_user_name in varchar2 default null
  ) return boolean;

  -- Central per-application authorization check enforced by TMS Application Access.
  function can_access(
    p_user_name      in varchar2,
    p_application_id in number
  ) return boolean;

  -- Custom authentication callback for APEX apps configured with EBS Credentials.
  -- Enforces XX_TMS_USERS provisioning, per-app access, and a 3-strike / 15-min
  -- Production EBS lockout shield before authenticating against the configured non-SSO
  -- EBS local login URL (https://erptex.terex.com/OA_HTML/AppsLocalLogin.jsp).
  function authenticate_ebs(
    p_username in varchar2,
    p_password in varchar2
  ) return boolean;
end xx_tms_security_pkg;
/

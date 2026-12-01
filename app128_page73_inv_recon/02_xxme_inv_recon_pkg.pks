set define off

create or replace package xxme_inv_recon_pkg authid definer as

  c_tolerance constant number:=1.00;
  c_keep_runs_per_scope constant pls_integer:=5;

  procedure run_reconciliation(
  p_ledger_id in number,
  p_period_name in varchar2,
  p_run_id out number
  );

  procedure submit_reconciliation(
  p_ledger_id in number,
  p_period_name in varchar2,
  p_requested_by in varchar2 default null,
  p_run_id out number,
  p_already_running out varchar2
  );

  procedure execute_queued_run(
  p_run_id in number
  );

  procedure run_scheduled_refresh;

  procedure prune_old_runs(
  p_ledger_id in number default null,
  p_period_name in varchar2 default null,
  p_keep_completed in pls_integer default c_keep_runs_per_scope
  );

  function get_latest_run_id(
  p_ledger_id in number,
  p_period_name in varchar2
  ) return number;

  function get_active_run_id(
  p_ledger_id in number,
  p_period_name in varchar2
  ) return number;

  function get_run_status_json(
  p_run_id in number
  ) return varchar2;

  procedure load_bucket_detail(
  p_run_id in number,
  p_ccid in number,
  p_org_id in number default null,
  p_bucket in varchar2 default 'ALL'
  );

  function render_status_and_kpis_html(
  p_run_id in number,
  p_ou_id in number default null,
  p_org_id in number default null,
  p_active_run_id in number default null
  ) return clob;

  function render_selected_account_html(
  p_run_id in number,
  p_ccid in number,
  p_org_id in number default null
  ) return clob;

end xxme_inv_recon_pkg;
/

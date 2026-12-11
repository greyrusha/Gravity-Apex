rem ===========================================================================================
rem 06_inv_recon_job_xxme_inv_recon_pkg_v2.sql
rem XXME_INV_RECON_PKG_V2 - performance copy of XXME_INV_RECON_PKG (Page 73 Inventory
rem Reconciliation capture, Scheduler job XXME_INV_RECON_REFRESH_JOB).
rem
rem Same public signatures, same snapshot tables (XXME_INV_RECON_*), same security checks
rem (XX_TMS_SECURITY_PKG.can_access via check_access, approved-ledger list in validate_scope).
rem Changes versus XXME_INV_RECON_PKG (all inside execute_run_core unless noted):
rem   1. Every remote ref cursor is fetched with BULK COLLECT ... LIMIT 1000 instead of one row per
rem      FETCH. Over @ADG each single-row FETCH is one network round trip (measured 5.4 ms/row);
rem      a capture fetches 430-1,470 rows, i.e. 2.3-8 s of pure latency per capture.
rem   2. Live on-hand (open orgs): CST_ITEM_COSTS is probed once per MOQD (org,sub,cost group,item)
rem      row, the rows are pre-aggregated to (org,sub,cost group) and only then unpivoted to the
rem      5 cost-element accounts. The original unpivoted first, so the 118M-row CST_ITEM_COSTS
rem      was joined per element.
rem   3. BOLINF on-hand (closed orgs): for charts 50310/50451/50551 (the approved ledgers) the
rem      GL_CODE_COMBINATIONS_KFV join is replaced by GL_CODE_COMBINATIONS with the identical
rem      SEGMENT1..SEGMENT9 '.' concatenation. Any other chart keeps the KFV statement.
rem   4. submit_reconciliation schedules XXME_INV_RECON_PKG_V2.EXECUTE_QUEUED_RUN.
rem   5. Per-stage timestamps are written with DBMS_OUTPUT (log_step). The refresh job has
rem      STORE_OUTPUT=TRUE, so they appear in USER_SCHEDULER_JOB_RUN_DETAILS.OUTPUT: per-step and
rem      per-run timing history without any table or DDL change.
rem   load_bucket_detail (dormant, not called by Page 73) and the HTML renderers are unchanged.
rem
rem Deploy: compile in GL_ACCOUNTS on APEXQ_AWS (spec, then body). Creating V2 changes nothing
rem until something calls it. The Scheduler job XXME_INV_RECON_REFRESH_JOB is shared by apps
rem 115 and 128 (both read the same snapshot tables); pointing it at V2 is a GLOBAL change -
rem see 06_inv_recon_job_switch_scheduler.sql and 06_inv_recon_job_FINDINGS.md.
rem ===========================================================================================
set define off

create or replace package xxme_inv_recon_pkg_v2 authid definer as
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
end xxme_inv_recon_pkg_v2;
/
show errors package xxme_inv_recon_pkg_v2

create or replace package body xxme_inv_recon_pkg_v2 as
type t_run_scope is record (
  period_name xxme_inv_recon_run.period_name%type,
  ledger_name xxme_inv_recon_run.ledger_name%type,
  currency_code xxme_inv_recon_run.currency_code%type,
  period_start_date xxme_inv_recon_run.period_start_date%type,
  period_end_date xxme_inv_recon_run.period_end_date%type
);
procedure check_access is
begin
  if v('APP_ID') is not null and v('APP_SESSION') is not null then
    if not xx_tms_security_pkg.can_access(v('APP_USER'),to_number(v('APP_ID') default null on conversion error)) then
      raise_application_error(-20730,'You are not authorized to access Inventory Reconciliation.');
    end if;
  end if;
end check_access;
procedure validate_id_list(
p_list in varchar2
) is
begin
  if p_list is null or not regexp_like(p_list,'^[0-9]+(,[0-9]+)*$','c') then
    raise_application_error(-20731,'Invalid numeric identifier scope.');
  end if;
end validate_id_list;
function fmt_amt(
p_val in number,
p_currency in varchar2 default null
) return varchar2 is
l_text varchar2(100);
begin
  if p_val is null then
    return '—';
  end if;
  l_text:=trim(to_char(p_val,'FM999G999G999G990D00'));
  if p_currency is not null then
    return l_text||' '||p_currency;
  end if;
  return l_text;
end fmt_amt;
function validate_scope(
p_ledger_id in number,
p_period_name in varchar2
) return t_run_scope is
l_period_name varchar2(32767):=upper(trim(p_period_name));
l_scope t_run_scope;
begin
  if p_ledger_id is null or p_ledger_id not in (1003,5001,10001) then
    raise_application_error(-20731,'Select one approved ledger (TEREX US, TEREX UK 120, or TEREX CH).');
  end if;
  if l_period_name is null or lengthb(l_period_name)>30 then
    raise_application_error(-20731,'Select a valid accounting period.');
  end if;
  select /*+ driving_site(gl) */
  gl.name,
  gl.currency_code,
  gp.start_date,
  gp.end_date
  into
  l_scope.ledger_name,
  l_scope.currency_code,
  l_scope.period_start_date,
  l_scope.period_end_date
  from
  apps.gl_ledgers@adg gl,
  apps.gl_periods@adg gp
  where
  gl.ledger_id=p_ledger_id and
  gl.period_set_name=gp.period_set_name and
  gl.accounted_period_type=gp.period_type and
  gp.period_name=l_period_name;
  l_scope.period_name:=l_period_name;
  return l_scope;
exception when no_data_found then
  raise_application_error(-20731,'Period '||l_period_name||' was not found for the selected ledger.');
end validate_scope;
-- V2: per-stage timestamps go to DBMS_OUTPUT. XXME_INV_RECON_REFRESH_JOB has STORE_OUTPUT=TRUE, so
-- they land in USER_SCHEDULER_JOB_RUN_DETAILS.OUTPUT (no table or DDL change); elsewhere they are discarded.
procedure log_step(
p_id in number,
p_text in varchar2
) is
begin
  dbms_output.put_line(to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS.FF2')||' run='||p_id||' '||substr(p_text,1,200));
exception when others then
  null;
end log_step;
procedure set_run_stage(
p_id in number,
p_stage in varchar2
) is
pragma autonomous_transaction;
begin
  log_step(p_id,'stage='||p_stage);
  update xxme_inv_recon_run r
  set r.stage_message=p_stage
  where r.run_id=p_id and
  r.status='RUNNING';
  if sql%rowcount=0 then
    raise_application_error(-20735,'Inventory reconciliation run is no longer active.');
  end if;
  commit;
exception when others then
  rollback;
  raise;
end set_run_stage;
procedure set_run_capture_mode(
p_id in number,
p_mode in varchar2
) is
pragma autonomous_transaction;
begin
  update xxme_inv_recon_run r
  set r.capture_mode=p_mode
  where r.run_id=p_id and
  r.status='RUNNING';
  commit;
exception when others then
  rollback;
  raise;
end set_run_capture_mode;
procedure mark_stale_runs(
p_ledger_id in number default null,
p_period_name in varchar2 default null
) is
pragma autonomous_transaction;
begin
  update xxme_inv_recon_run r
  set
  r.status='FAILED',
  r.error_message='Run timed out after 30 minutes',
  r.stage_message='Timed out',
  r.elapsed_seconds=round((cast(systimestamp as date)-cast(r.captured_at_utc as date))*86400,1)
  where r.status in ('QUEUED','RUNNING') and
  r.captured_at_utc<systimestamp-numtodsinterval(30,'MINUTE') and
  (p_ledger_id is null or r.ledger_id=p_ledger_id) and
  (p_period_name is null or r.period_name=p_period_name);
  commit;
exception when others then
  rollback;
  raise;
end mark_stale_runs;
procedure start_run_row(
p_ledger_id in number,
p_scope in t_run_scope,
p_status in varchar2,
p_stage in varchar2,
p_requested_by in varchar2,
p_run_id out number,
p_already_running out varchar2
) is
pragma autonomous_transaction;
l_period_name xxme_inv_recon_run.period_name%type:=p_scope.period_name;
begin
  -- Serialize the active-run check and insert across manual and scheduled callers.
  lock table xxme_inv_recon_run in share row exclusive mode;
  select max(r.run_id)
  into p_run_id
  from xxme_inv_recon_run r
  where r.ledger_id=p_ledger_id and
  r.period_name=l_period_name and
  r.status in ('QUEUED','RUNNING');
  if p_run_id is not null then
    p_already_running:='Y';
    commit;
    return;
  end if;
  insert into xxme_inv_recon_run r (
  ledger_id,ledger_name,currency_code,period_name,period_start_date,period_end_date,status,stage_message,captured_by
  ) values (
  p_ledger_id,p_scope.ledger_name,p_scope.currency_code,l_period_name,p_scope.period_start_date,p_scope.period_end_date,
  p_status,p_stage,coalesce(trim(p_requested_by),v('APP_USER'),user)
  ) returning r.run_id into p_run_id;
  p_already_running:='N';
  commit;
exception when others then
  rollback;
  raise;
end start_run_row;
procedure fail_run_row(
p_id in number,
p_err in varchar2
) is
pragma autonomous_transaction;
begin
  update xxme_inv_recon_run r
  set
  r.status='FAILED',
  r.stage_message='Capture failed',
  r.elapsed_seconds=round((cast(systimestamp as date)-cast(r.captured_at_utc as date))*86400,1),
  r.error_message=substr(p_err,1,4000)
  where r.run_id=p_id and
  r.status in ('QUEUED','RUNNING');
  commit;
exception when others then
  rollback;
end fail_run_row;
procedure execute_run_core(
p_ledger_id in number,
p_period_name in varchar2,
p_run_id in number
) is
type t_num_tab is table of number;
type t_v30_tab is table of varchar2(30);
type t_v100_tab is table of varchar2(100);
type t_v240_tab is table of varchar2(240);
type t_v500_tab is table of varchar2(500);
type t_v1000_tab is table of varchar2(1000);
type t_org_idx is table of pls_integer index by pls_integer;
-- V2: every remote cursor is array-fetched. A single-row FETCH from a ref cursor over @ADG costs
-- one network round trip per row (measured 5.4 ms/row); BULK COLLECT LIMIT fetches a batch per trip.
c_fetch_limit constant pls_integer:=1000;
type t_ccid_flag is table of boolean index by pls_integer;
type t_ccid_str is table of varchar2(500) index by pls_integer;
type t_ccid_num is table of number index by pls_integer;
l_started pls_integer:=dbms_utility.get_time;
l_period_name varchar2(30):=p_period_name;
l_ledger_name varchar2(100);
l_currency varchar2(15);
l_coa_id number;
l_start_date date;
l_end_date date;
l_end_excl date;
l_run_id number:=p_run_id;
l_org_id_list varchar2(32767);
l_closed_org_ids varchar2(32767);
l_closed_per_ids varchar2(32767);
l_open_org_ids varchar2(32767);
l_capture_mode varchar2(20);
l_all_org_ids t_num_tab:=t_num_tab();
l_all_org_codes t_v30_tab:=t_v30_tab();
l_all_org_names t_v240_tab:=t_v240_tab();
l_all_ou_ids t_num_tab:=t_num_tab();
l_all_ou_names t_v240_tab:=t_v240_tab();
l_all_acct_per_ids t_num_tab:=t_num_tab();
l_all_open_flags t_v30_tab:=t_v30_tab();
l_all_summ_flags t_v30_tab:=t_v30_tab();
l_org_map t_org_idx;
l_seen_ccid t_ccid_flag;
l_ccid_acct t_ccid_str;
l_ccid_list t_num_tab:=t_num_tab();
l_cur sys_refcursor;
l_sql varchar2(32767);
l_sn_ccids t_num_tab:=t_num_tab();
l_sn_accts t_v500_tab:=t_v500_tab();
l_sn_ou_ids t_num_tab:=t_num_tab();
l_sn_ou_names t_v240_tab:=t_v240_tab();
l_sn_org_ids t_num_tab:=t_num_tab();
l_sn_org_codes t_v30_tab:=t_v30_tab();
l_sn_org_names t_v240_tab:=t_v240_tab();
l_sn_buckets t_v30_tab:=t_v30_tab();
l_sn_subs t_v100_tab:=t_v100_tab();
l_sn_vals t_num_tab:=t_num_tab();
l_sn_rows t_num_tab:=t_num_tab();
l_org_oh_rows t_ccid_num;
l_org_oh_nulls t_ccid_num;
l_org_oh_val t_ccid_num;
l_org_exp_val t_ccid_num;
l_org_wip_val t_ccid_num;
l_org_int_rows t_ccid_num;
l_org_int_val t_ccid_num;
l_org_cpcs_oh t_ccid_num;
l_org_cpcs_int t_ccid_num;
l_org_pend_mmt t_ccid_num;
l_org_pend_mti t_ccid_num;
l_org_pend_wcti t_ccid_num;
l_gl_beg t_ccid_num;
l_gl_net t_ccid_num;
l_gl_end t_ccid_num;
l_gl_comp t_ccid_str;
l_gl_loc t_ccid_str;
l_gl_nat t_ccid_str;
l_gl_sub t_ccid_str;
l_gl_pl t_ccid_str;
l_cfg_owner_cnt t_ccid_num;
l_cfg_owner_codes t_ccid_str;
l_open_cnt number:=0;
l_missing_oh_cnt number:=0;
l_cpcs_diff_cnt number:=0;
l_active_org_cnt number:=0;
procedure register_ccid(
p_ccid in number,
p_acct in varchar2 default null
) is
begin
  if p_ccid is not null and not l_seen_ccid.exists(p_ccid) then
    l_seen_ccid(p_ccid):=true;
    if p_ccid>0 then
      l_ccid_list.extend;
      l_ccid_list(l_ccid_list.count):=p_ccid;
    end if;
  end if;
  if p_ccid is not null and p_acct is not null and not l_ccid_acct.exists(p_ccid) then
    l_ccid_acct(p_ccid):=substr(p_acct,1,500);
  end if;
end register_ccid;
procedure append_snap_line(
p_ccid in number,
p_acct in varchar2,
p_org_id in number,
p_bucket in varchar2,
p_sub in varchar2,
p_val in number,
p_rows in number
) is
l_idx pls_integer;
begin
  l_idx:=l_org_map(p_org_id);
  l_sn_ccids.extend;
  l_sn_accts.extend;
  l_sn_ou_ids.extend;
  l_sn_ou_names.extend;
  l_sn_org_ids.extend;
  l_sn_org_codes.extend;
  l_sn_org_names.extend;
  l_sn_buckets.extend;
  l_sn_subs.extend;
  l_sn_vals.extend;
  l_sn_rows.extend;
  l_sn_ccids(l_sn_ccids.count):=p_ccid;
  l_sn_accts(l_sn_accts.count):=substr(p_acct,1,500);
  l_sn_ou_ids(l_sn_ou_ids.count):=l_all_ou_ids(l_idx);
  l_sn_ou_names(l_sn_ou_names.count):=l_all_ou_names(l_idx);
  l_sn_org_ids(l_sn_org_ids.count):=p_org_id;
  l_sn_org_codes(l_sn_org_codes.count):=l_all_org_codes(l_idx);
  l_sn_org_names(l_sn_org_names.count):=l_all_org_names(l_idx);
  l_sn_buckets(l_sn_buckets.count):=p_bucket;
  l_sn_subs(l_sn_subs.count):=substr(p_sub,1,100);
  l_sn_vals(l_sn_vals.count):=nvl(p_val,0);
  l_sn_rows(l_sn_rows.count):=nvl(p_rows,0);
  register_ccid(p_ccid,p_acct);
end append_snap_line;
procedure append_id(
p_list in out varchar2,
p_id in number
) is
begin
  p_list:=p_list||case when p_list is not null then ',' end||to_char(trunc(p_id));
end append_id;
function build_chunk(
p_tab in t_num_tab,
p_from in pls_integer,
p_to in pls_integer
) return varchar2 is
l_res varchar2(32767);
begin
  for i in p_from..p_to loop
    if l_res is not null then
      l_res:=l_res||','||to_char(trunc(p_tab(i)));
    else
      l_res:=to_char(trunc(p_tab(i)));
    end if;
  end loop;
  validate_id_list(l_res);
  return l_res;
end build_chunk;
begin
  set_run_stage(p_run_id,'Initializing orgs & period metadata');
  select r.ledger_name,r.currency_code,r.period_start_date,r.period_end_date
  into l_ledger_name,l_currency,l_start_date,l_end_date
  from xxme_inv_recon_run r
  where r.run_id=p_run_id;
  select gl.chart_of_accounts_id
  into l_coa_id
  from apps.gl_ledgers@adg gl
  where gl.ledger_id=p_ledger_id;
  l_end_excl:=trunc(l_end_date)+1;
  -- Fetch live org and period metadata remotely once
  for c in (
  select /*+ driving_site(mp) */
  mp.organization_id,
  mp.organization_code,
  hou.name org_name,
  ood.operating_unit ou_id,
  hrou.name ou_name,
  oap.acct_period_id,
  oap.open_flag,
  oap.summarized_flag
  from
  apps.hr_organization_information@ADG hoi,
  apps.mtl_parameters@ADG mp,
  apps.hr_all_organization_units@ADG hou,
  apps.org_organization_definitions@ADG ood,
  apps.hr_operating_units@ADG hrou,
  apps.org_acct_periods@ADG oap
  where
  hoi.org_information_context='Accounting Information' and
  hoi.org_information1=to_char(p_ledger_id) and
  hoi.organization_id=mp.organization_id and
  mp.organization_id=hou.organization_id and
  mp.organization_id=ood.organization_id(+) and
  ood.operating_unit=hrou.organization_id(+) and
  mp.organization_id=oap.organization_id(+) and
  oap.period_name(+)=l_period_name
  order by
  mp.organization_code
  ) loop
    l_all_org_ids.extend;
    l_all_org_codes.extend;
    l_all_org_names.extend;
    l_all_ou_ids.extend;
    l_all_ou_names.extend;
    l_all_acct_per_ids.extend;
    l_all_open_flags.extend;
    l_all_summ_flags.extend;
    l_all_org_ids(l_all_org_ids.count):=c.organization_id;
    l_all_org_codes(l_all_org_codes.count):=c.organization_code;
    l_all_org_names(l_all_org_names.count):=c.org_name;
    l_all_ou_ids(l_all_ou_ids.count):=c.ou_id;
    l_all_ou_names(l_all_ou_names.count):=c.ou_name;
    l_all_acct_per_ids(l_all_acct_per_ids.count):=c.acct_period_id;
    l_all_open_flags(l_all_open_flags.count):=c.open_flag;
    l_all_summ_flags(l_all_summ_flags.count):=c.summarized_flag;
    l_org_map(c.organization_id):=l_all_org_ids.count;
    if c.acct_period_id is not null then
      append_id(l_org_id_list,c.organization_id);
      if c.open_flag='N' then
        append_id(l_closed_org_ids,c.organization_id);
        append_id(l_closed_per_ids,c.acct_period_id);
      elsif c.open_flag='Y' then
        append_id(l_open_org_ids,c.organization_id);
      else
        raise_application_error(-20732,'Unexpected inventory period state for org '||c.organization_code||'.');
      end if;
    end if;
  end loop;
  if l_org_id_list is null then
    raise_application_error(-20732,'No active inventory organizations found for ledger '||l_ledger_name||' and period '||l_period_name||'.');
  end if;
  validate_id_list(l_org_id_list);
  if l_closed_org_ids is not null then
    validate_id_list(l_closed_org_ids);
    validate_id_list(l_closed_per_ids);
  end if;
  if l_open_org_ids is not null then
    validate_id_list(l_open_org_ids);
  end if;
  l_capture_mode:=case
    when l_open_org_ids is null then 'BOLINF'
    when l_closed_org_ids is null then 'LIVE_EBS'
    else 'HYBRID'
  end;
  set_run_capture_mode(p_run_id,l_capture_mode);
  set_run_stage(p_run_id,'Extracting On-hand valuation');
  -- Extract 1: Use period-end BOLINF for closed orgs and current EBS for open orgs.
  declare
  procedure read_onhand is
  l_orgs t_num_tab;
  l_ccids t_num_tab;
  l_accts t_v500_tab;
  l_subs t_v100_tab;
  l_rcnts t_num_tab;
  l_ncnts t_num_tab;
  l_ohs t_num_tab;
  l_exps t_num_tab;
  l_org number;
  l_ccid number;
  l_acct varchar2(500);
  l_sub varchar2(100);
  l_rcnt number;
  l_ncnt number;
  l_oh number;
  l_exp number;
  begin
    loop
      fetch l_cur bulk collect into l_orgs,l_ccids,l_accts,l_subs,l_rcnts,l_ncnts,l_ohs,l_exps limit c_fetch_limit;
      for i in 1..l_orgs.count loop
        l_org:=l_orgs(i);
        l_ccid:=l_ccids(i);
        l_acct:=l_accts(i);
        l_sub:=l_subs(i);
        l_rcnt:=l_rcnts(i);
        l_ncnt:=l_ncnts(i);
        l_oh:=l_ohs(i);
        l_exp:=l_exps(i);
        l_org_oh_rows(l_org):=nvl(case when l_org_oh_rows.exists(l_org) then l_org_oh_rows(l_org) end,0)+l_rcnt;
        l_org_oh_nulls(l_org):=nvl(case when l_org_oh_nulls.exists(l_org) then l_org_oh_nulls(l_org) end,0)+l_ncnt;
        l_org_oh_val(l_org):=nvl(case when l_org_oh_val.exists(l_org) then l_org_oh_val(l_org) end,0)+l_oh;
        l_org_exp_val(l_org):=nvl(case when l_org_exp_val.exists(l_org) then l_org_exp_val(l_org) end,0)+l_exp;
        if abs(nvl(l_oh,0))>0.0001 or l_ncnt>0 then
          append_snap_line(l_ccid,l_acct,l_org,'ONHAND',l_sub,l_oh,l_rcnt);
        end if;
      end loop;
      exit when l_orgs.count<c_fetch_limit;
    end loop;
    close l_cur;
  end read_onhand;
  begin
    if l_closed_org_ids is not null then
      -- V2: GL_CODE_COMBINATIONS_KFV evaluates a 30-branch DECODE for every combination before the
      -- concatenated_segments join. For the approved ledgers' charts (50310/50451/50551) the KFV
      -- expression is exactly SEGMENT1..SEGMENT9 joined by '.', so the base table is used with that
      -- expression. Any other chart keeps the original KFV statement.
      if l_coa_id in (50310,50451,50551) then
        l_sql:=q'~select /*+ driving_site(gk) */
x.organization_id,
nvl(gk.code_combination_id,-1) ccid,
nvl(x.material_code,'[No GL account in TREX On-hand]') account_concat,
x.sub_inventory,
x.row_cnt,
x.null_cost_cnt,
x.oh_val,
x.exp_val
from
(
select /*+ no_merge */
t.organization_id,
t.material_code,
t.sub_inventory,
count(*) row_cnt,
sum(case when nvl(msi.asset_inventory,1)<>2 and t.ext_cost is null then 1 else 0 end) null_cost_cnt,
sum(decode(msi.asset_inventory,2,0,nvl(t.ext_cost,0))) oh_val,
sum(decode(msi.asset_inventory,2,nvl(t.ext_cost,0),0)) exp_val
from
bolinf.trex_back_dated_inventory@ADG t,
apps.mtl_secondary_inventories@ADG msi
where
t.organization_id in (~'||l_closed_org_ids||q'~) and
t.period_name=:b_period_name and
t.sub_inventory is not null and
t.category_concat_segs is not null and
t.organization_id=msi.organization_id(+) and
t.sub_inventory=msi.secondary_inventory_name(+)
group by
t.organization_id,
t.material_code,
t.sub_inventory
) x,
(
select /*+ no_merge */
g.code_combination_id,
g.segment1||'.'||g.segment2||'.'||g.segment3||'.'||g.segment4||'.'||g.segment5||'.'||g.segment6||'.'||g.segment7||'.'||g.segment8||'.'||g.segment9 concatenated_segments
from
apps.gl_code_combinations@ADG g
where
g.chart_of_accounts_id=:b_coa_id
) gk
where
x.material_code=gk.concatenated_segments(+)~';
      else
        l_sql:=q'~select /*+ driving_site(gcck) */
x.organization_id,
nvl(gcck.code_combination_id,-1) ccid,
nvl(x.material_code,'[No GL account in TREX On-hand]') account_concat,
x.sub_inventory,
x.row_cnt,
x.null_cost_cnt,
x.oh_val,
x.exp_val
from
(
select /*+ no_merge */
t.organization_id,
t.material_code,
t.sub_inventory,
count(*) row_cnt,
sum(case when nvl(msi.asset_inventory,1)<>2 and t.ext_cost is null then 1 else 0 end) null_cost_cnt,
sum(decode(msi.asset_inventory,2,0,nvl(t.ext_cost,0))) oh_val,
sum(decode(msi.asset_inventory,2,nvl(t.ext_cost,0),0)) exp_val
from
bolinf.trex_back_dated_inventory@ADG t,
apps.mtl_secondary_inventories@ADG msi
where
t.organization_id in (~'||l_closed_org_ids||q'~) and
t.period_name=:b_period_name and
t.sub_inventory is not null and
t.category_concat_segs is not null and
t.organization_id=msi.organization_id(+) and
t.sub_inventory=msi.secondary_inventory_name(+)
group by
t.organization_id,
t.material_code,
t.sub_inventory
) x,
apps.gl_code_combinations_kfv@ADG gcck
where
x.material_code=gcck.concatenated_segments(+) and
gcck.chart_of_accounts_id(+)=:b_coa_id~';
      end if;
      open l_cur for l_sql using l_period_name,l_coa_id;
      read_onhand;
    end if;
    if l_open_org_ids is not null then
      -- V2: cost each MOQD (org,sub,cost group,item) row once (nested-loop probe of CST_ITEM_COSTS_U1),
      -- pre-aggregate to (org,sub,cost group) and only then unpivot the 5 cost elements onto accounts.
      -- The original unpivoted (x5) before costing, so CST_ITEM_COSTS (118M rows) was probed per element.
      l_sql:=q'~select /*+ driving_site(g) */
v.organization_id,
nvl(v.ccid,-1) ccid,
case
when g.code_combination_id is not null then
  g.segment1||'.'||g.segment2||'.'||g.segment3||'.'||g.segment4||'.'||g.segment5||'.'||g.segment6||'.'||g.segment7||'.'||g.segment8||'.'||g.segment9
else '[No GL account in Live EBS On-hand]'
end account_concat,
v.sub_inventory,
v.row_cnt,
v.null_cost_cnt,
v.oh_val,
v.exp_val
from
(
select
s.organization_id,
case when nvl(msi.asset_inventory,1)<>2 then
  decode(e.k,
    1,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_account end,msi.material_account,mp.material_account),
    2,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_overhead_account end,msi.material_overhead_account,mp.material_overhead_account),
    3,coalesce(case when mp.wms_enabled_flag='Y' then ccga.resource_account end,msi.resource_account,mp.resource_account),
    4,coalesce(case when mp.wms_enabled_flag='Y' then ccga.outside_processing_account end,msi.outside_processing_account,mp.outside_processing_account),
    coalesce(case when mp.wms_enabled_flag='Y' then ccga.overhead_account end,msi.overhead_account,mp.overhead_account))
end ccid,
s.subinventory_code sub_inventory,
sum(case when e.k=1 then s.source_rows else 0 end) row_cnt,
sum(case when e.k=1 and nvl(msi.asset_inventory,1)<>2 then s.zero_cost_rows else 0 end) null_cost_cnt,
sum(case when nvl(msi.asset_inventory,1)<>2 then decode(e.k,1,s.v1,2,s.v2,3,s.v3,4,s.v4,s.v5) else 0 end) oh_val,
sum(case when msi.asset_inventory=2 then s.v_item else 0 end) exp_val
from
(
select /*+ no_merge leading(x) use_nl(cic) */
x.organization_id,x.subinventory_code,x.cost_group_id,
sum(x.source_rows) source_rows,
sum(case when x.qty<>0 and nvl(cic.item_cost,0)=0 then x.source_rows else 0 end) zero_cost_rows,
sum(x.qty*nvl(cic.material_cost,0)) v1,
sum(x.qty*nvl(cic.material_overhead_cost,0)) v2,
sum(x.qty*nvl(cic.resource_cost,0)) v3,
sum(x.qty*nvl(cic.outside_processing_cost,0)) v4,
sum(x.qty*nvl(cic.overhead_cost,0)) v5,
sum(x.qty*nvl(cic.item_cost,0)) v_item
from
(
select /*+ no_merge */
moqd.organization_id,moqd.subinventory_code,moqd.cost_group_id,moqd.inventory_item_id,
sum(nvl(moqd.primary_transaction_quantity,0)) qty,
count(*) source_rows
from apps.mtl_onhand_quantities_detail@adg moqd
where
nvl(moqd.is_consigned,2)=2 and
moqd.organization_id in (~'||l_open_org_ids||q'~)
group by
moqd.organization_id,moqd.subinventory_code,moqd.cost_group_id,moqd.inventory_item_id
) x,
apps.cst_item_costs@adg cic
where
x.organization_id=cic.organization_id(+) and
x.inventory_item_id=cic.inventory_item_id(+) and
cic.cost_type_id(+)=1
group by
x.organization_id,x.subinventory_code,x.cost_group_id
) s,
apps.mtl_secondary_inventories@adg msi,
apps.mtl_parameters@adg mp,
apps.cst_cost_group_accounts@adg ccga,
(select level k from dual@adg connect by level<=5) e
where
s.organization_id=msi.organization_id and
s.subinventory_code=msi.secondary_inventory_name and
s.organization_id=mp.organization_id and
s.cost_group_id=ccga.cost_group_id(+) and
s.organization_id=ccga.organization_id(+) and
(e.k=1 or nvl(msi.asset_inventory,1)<>2)
group by
s.organization_id,
case when nvl(msi.asset_inventory,1)<>2 then
  decode(e.k,
    1,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_account end,msi.material_account,mp.material_account),
    2,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_overhead_account end,msi.material_overhead_account,mp.material_overhead_account),
    3,coalesce(case when mp.wms_enabled_flag='Y' then ccga.resource_account end,msi.resource_account,mp.resource_account),
    4,coalesce(case when mp.wms_enabled_flag='Y' then ccga.outside_processing_account end,msi.outside_processing_account,mp.outside_processing_account),
    coalesce(case when mp.wms_enabled_flag='Y' then ccga.overhead_account end,msi.overhead_account,mp.overhead_account))
end,
s.subinventory_code
) v,
apps.gl_code_combinations@adg g
where v.ccid=g.code_combination_id(+)~';
      open l_cur for l_sql;
      read_onhand;
    end if;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  set_run_stage(p_run_id,'Extracting WIP balances');
  -- Extract 2: WIP closing valuation through selected period end (5 cost elements + scrap)
  l_sql:=q'~select /*+ driving_site(g) */
b.organization_id,
nvl(b.ccid,-2) ccid,
case
when g.code_combination_id is not null then
  g.segment1||'.'||g.segment2||'.'||g.segment3||'.'||g.segment4||'.'||g.segment5||'.'||g.segment6||'.'||g.segment7||'.'||g.segment8||'.'||g.segment9
else
  '[No WIP GL account]'
end account_concat,
b.cost_element,
b.amount,
b.source_rows
from
(
select /*+ no_merge */
v.organization_id,
decode(x.k,1,v.a1,2,v.a2,3,v.a3,4,v.a4,v.a5) ccid,
decode(x.k,1,'Material',2,'Material Overhead',3,'Resource',4,'OSP','Overhead') cost_element,
sum(decode(x.k,1,v.e1,2,v.e2,3,v.e3,4,v.e4,v.e5)) amount,
sum(v.source_rows) source_rows
from
(
select /*+ no_merge leading(oap w wdj wac) use_hash(w wdj wac) full(w) full(wdj) */
w.organization_id,
wdj.material_account a1,
wdj.material_overhead_account a2,
wdj.resource_account a3,
wdj.outside_processing_account a4,
wdj.overhead_account a5,
sum(nvl(w.pl_material_in,0)+nvl(w.tl_scrap_in,0)-nvl(w.pl_material_out,0)-nvl(w.tl_material_out,0)-nvl(w.tl_scrap_out,0)-nvl(w.pl_material_var,0)-nvl(w.tl_material_var,0)-nvl(w.tl_scrap_var,0)) e1,
sum(nvl(w.pl_material_overhead_in,0)-nvl(w.pl_material_overhead_out,0)-nvl(w.tl_material_overhead_out,0)-nvl(w.pl_material_overhead_var,0)-nvl(w.tl_material_overhead_var,0)) e2,
sum(nvl(w.pl_resource_in,0)+nvl(w.tl_resource_in,0)-nvl(w.pl_resource_out,0)-nvl(w.tl_resource_out,0)-nvl(w.pl_resource_var,0)-nvl(w.tl_resource_var,0)) e3,
sum(nvl(w.pl_outside_processing_in,0)+nvl(w.tl_outside_processing_in,0)-nvl(w.pl_outside_processing_out,0)-nvl(w.tl_outside_processing_out,0)-nvl(w.pl_outside_processing_var,0)-nvl(w.tl_outside_processing_var,0)) e4,
sum(nvl(w.pl_overhead_in,0)+nvl(w.tl_overhead_in,0)-nvl(w.pl_overhead_out,0)-nvl(w.tl_overhead_out,0)-nvl(w.pl_overhead_var,0)-nvl(w.tl_overhead_var,0)) e5,
count(*) source_rows
from
apps.wip_period_balances@ADG w,
apps.org_acct_periods@ADG oap,
apps.wip_discrete_jobs@ADG wdj,
apps.wip_accounting_classes@ADG wac
where
oap.organization_id in (~'||l_org_id_list||q'~) and
oap.period_start_date<:b_end_excl and
w.organization_id=oap.organization_id and
w.acct_period_id=oap.acct_period_id and
w.organization_id=wdj.organization_id and
w.wip_entity_id=wdj.wip_entity_id and
wdj.organization_id=wac.organization_id and
wdj.class_code=wac.class_code and
wac.class_type not in (4,6,7)
group by
w.organization_id,
wdj.material_account,
wdj.material_overhead_account,
wdj.resource_account,
wdj.outside_processing_account,
wdj.overhead_account
) v,
(select level k from dual@ADG connect by level<=5) x
group by
v.organization_id,
decode(x.k,1,v.a1,2,v.a2,3,v.a3,4,v.a4,v.a5),
decode(x.k,1,'Material',2,'Material Overhead',3,'Resource',4,'OSP','Overhead')
having abs(sum(decode(x.k,1,v.e1,2,v.e2,3,v.e3,4,v.e4,v.e5)))>0.005
) b,
apps.gl_code_combinations@ADG g
where
b.ccid=g.code_combination_id(+)~';
  declare
  l_orgs t_num_tab;
  l_ccids t_num_tab;
  l_accts t_v500_tab;
  l_elems t_v100_tab;
  l_vals t_num_tab;
  l_rcnts t_num_tab;
  l_org number;
  begin
    open l_cur for l_sql using l_end_excl;
    loop
      fetch l_cur bulk collect into l_orgs,l_ccids,l_accts,l_elems,l_vals,l_rcnts limit c_fetch_limit;
      for i in 1..l_orgs.count loop
        l_org:=l_orgs(i);
        l_org_wip_val(l_org):=nvl(case when l_org_wip_val.exists(l_org) then l_org_wip_val(l_org) end,0)+l_vals(i);
        append_snap_line(l_ccids(i),l_accts(i),l_org,'WIP',l_elems(i),l_vals(i),l_rcnts(i));
      end loop;
      exit when l_orgs.count<c_fetch_limit;
    end loop;
    close l_cur;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  set_run_stage(p_run_id,'Extracting Intransit valuation');
  -- Extract 3: Map both period-end and live intransit to the owning organization's account.
  declare
  procedure read_intransit is
  l_orgs t_num_tab;
  l_ccids t_num_tab;
  l_accts t_v500_tab;
  l_fobs t_v100_tab;
  l_rcnts t_num_tab;
  l_vals t_num_tab;
  l_org number;
  l_val number;
  begin
    loop
      fetch l_cur bulk collect into l_orgs,l_ccids,l_accts,l_fobs,l_rcnts,l_vals limit c_fetch_limit;
      for i in 1..l_orgs.count loop
        l_org:=l_orgs(i);
        l_val:=l_vals(i);
        l_org_int_rows(l_org):=nvl(case when l_org_int_rows.exists(l_org) then l_org_int_rows(l_org) end,0)+l_rcnts(i);
        l_org_int_val(l_org):=nvl(case when l_org_int_val.exists(l_org) then l_org_int_val(l_org) end,0)+l_val;
        if abs(nvl(l_val,0))>0.0001 then
          append_snap_line(l_ccids(i),l_accts(i),l_org,'INTRANSIT',l_fobs(i),l_val,l_rcnts(i));
        end if;
      end loop;
      exit when l_orgs.count<c_fetch_limit;
    end loop;
    close l_cur;
  end read_intransit;
  begin
    if l_closed_org_ids is not null then
      l_sql:=q'~select /*+ driving_site(g) */
x.owning_org_id,
x.ccid,
case
when g.code_combination_id is not null then
  g.segment1||'.'||g.segment2||'.'||g.segment3||'.'||g.segment4||'.'||g.segment5||'.'||g.segment6||'.'||g.segment7||'.'||g.segment8||'.'||g.segment9
else
  '[No Intransit GL account]'
end account_concat,
x.fob_point,
x.row_cnt,
x.intst_val
from
(
select /*+ no_merge */
t.owning_org_id,
nvl(coalesce(ip.intransit_inv_account,mp.intransit_inv_account),-3) ccid,
nvl(t.fob_point,'INTRANSIT') fob_point,
count(*) row_cnt,
sum(nvl(t.total_cost,0)) intst_val
from
bolinf.trex_back_dated_intst_value@ADG t,
apps.mtl_parameters@ADG mp,
apps.mtl_parameters@ADG mp_to,
apps.mtl_interorg_parameters@ADG ip
where
t.owning_org_id in (~'||l_closed_org_ids||q'~) and
t.period_name=:b_period_name and
t.owning_org_id=mp.organization_id and
t.to_org_code=mp_to.organization_code(+) and
t.from_org_id=ip.from_organization_id(+) and
mp_to.organization_id=ip.to_organization_id(+)
group by
t.owning_org_id,
nvl(coalesce(ip.intransit_inv_account,mp.intransit_inv_account),-3),
nvl(t.fob_point,'INTRANSIT')
) x,
apps.gl_code_combinations@ADG g
where
x.ccid=g.code_combination_id(+)~';
      open l_cur for l_sql using l_period_name;
      read_intransit;
    end if;
    if l_open_org_ids is not null then
      l_sql:=q'~select /*+ driving_site(g) */
x.owning_org_id,
x.ccid,
case
when g.code_combination_id is not null then
  g.segment1||'.'||g.segment2||'.'||g.segment3||'.'||g.segment4||'.'||g.segment5||'.'||g.segment6||'.'||g.segment7||'.'||g.segment8||'.'||g.segment9
else '[No Intransit GL account]'
end account_concat,
x.fob_point,
x.row_cnt,
x.intst_val
from
(
select /*+ no_merge */
ms.intransit_owning_org_id owning_org_id,
nvl(coalesce(ip.intransit_inv_account,mp.intransit_inv_account),-3) ccid,
decode(ip.fob_point,1,'Shipment',2,'Receipt','INTRANSIT') fob_point,
count(*) row_cnt,
sum(nvl(ms.to_org_primary_quantity,0)*nvl(cic.item_cost,0)) intst_val
from
apps.mtl_supply@adg ms,
apps.cst_item_costs@adg cic,
apps.mtl_parameters@adg mp,
apps.mtl_interorg_parameters@adg ip
where
ms.supply_type_code='SHIPMENT' and
ms.intransit_owning_org_id in (~'||l_open_org_ids||q'~) and
ms.intransit_owning_org_id=cic.organization_id(+) and
ms.item_id=cic.inventory_item_id(+) and
cic.cost_type_id(+)=1 and
ms.intransit_owning_org_id=mp.organization_id and
ms.from_organization_id=ip.from_organization_id(+) and
ms.to_organization_id=ip.to_organization_id(+)
group by
ms.intransit_owning_org_id,
nvl(coalesce(ip.intransit_inv_account,mp.intransit_inv_account),-3),
decode(ip.fob_point,1,'Shipment',2,'Receipt','INTRANSIT')
) x,
apps.gl_code_combinations@adg g
where x.ccid=g.code_combination_id(+)~';
      open l_cur for l_sql;
      read_intransit;
    end if;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  set_run_stage(p_run_id,'Checking TMS Period Close & pending transactions');
  -- Extract 4a: CPCS cross-check per org (cst_period_close_summary)
  if l_closed_org_ids is not null and l_closed_per_ids is not null then
    l_sql:=q'~select /*+ driving_site(c) */
c.organization_id,
sum(case when c.subinventory_code is not null then nvl(c.rollback_value,0) else 0 end) cpcs_oh,
sum(case when c.subinventory_code is null then nvl(c.rollback_value,0) else 0 end) cpcs_int
from
apps.cst_period_close_summary@ADG c
where
c.organization_id in (~'||l_closed_org_ids||q'~) and
c.acct_period_id in (~'||l_closed_per_ids||q'~)
group by
c.organization_id~';
    declare
    l_orgs t_num_tab;
    l_cohs t_num_tab;
    l_cints t_num_tab;
    begin
      open l_cur for l_sql;
      loop
        fetch l_cur bulk collect into l_orgs,l_cohs,l_cints limit c_fetch_limit;
        for i in 1..l_orgs.count loop
          l_org_cpcs_oh(l_orgs(i)):=l_cohs(i);
          l_org_cpcs_int(l_orgs(i)):=l_cints(i);
        end loop;
        exit when l_orgs.count<c_fetch_limit;
      end loop;
      close l_cur;
    exception when others then
      if l_cur%isopen then
        close l_cur;
      end if;
      raise;
    end;
  end if;
  -- Extract 4b: Pending Inventory & WIP transaction counts per org
  l_sql:=q'~select /*+ driving_site(mmt) */
mmt.organization_id,
count(*)
from
apps.mtl_material_transactions@ADG mmt
where
mmt.organization_id in (~'||l_org_id_list||q'~) and
mmt.transaction_date>=:b_start_dt and
mmt.transaction_date<:b_end_excl and
mmt.costed_flag in ('N','E')
group by
mmt.organization_id~';
  declare
  l_orgs t_num_tab;
  l_cnts t_num_tab;
  begin
    open l_cur for l_sql using l_start_date,l_end_excl;
    loop
      fetch l_cur bulk collect into l_orgs,l_cnts limit c_fetch_limit;
      for i in 1..l_orgs.count loop
        l_org_pend_mmt(l_orgs(i)):=l_cnts(i);
      end loop;
      exit when l_orgs.count<c_fetch_limit;
    end loop;
    close l_cur;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  l_sql:=q'~select /*+ driving_site(mti) */
mti.organization_id,
count(*)
from
apps.mtl_transactions_interface@ADG mti
where
mti.organization_id in (~'||l_org_id_list||q'~) and
mti.transaction_date<:b_end_excl
group by
mti.organization_id~';
  declare
  l_orgs t_num_tab;
  l_cnts t_num_tab;
  begin
    open l_cur for l_sql using l_end_excl;
    loop
      fetch l_cur bulk collect into l_orgs,l_cnts limit c_fetch_limit;
      for i in 1..l_orgs.count loop
        l_org_pend_mti(l_orgs(i)):=l_cnts(i);
      end loop;
      exit when l_orgs.count<c_fetch_limit;
    end loop;
    close l_cur;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  l_sql:=q'~select /*+ driving_site(wcti) */
wcti.organization_id,
count(*)
from
apps.wip_cost_txn_interface@ADG wcti
where
wcti.organization_id in (~'||l_org_id_list||q'~) and
wcti.transaction_date<:b_end_excl
group by
wcti.organization_id~';
  declare
  l_orgs t_num_tab;
  l_cnts t_num_tab;
  begin
    open l_cur for l_sql using l_end_excl;
    loop
      fetch l_cur bulk collect into l_orgs,l_cnts limit c_fetch_limit;
      for i in 1..l_orgs.count loop
        l_org_pend_wcti(l_orgs(i)):=l_cnts(i);
      end loop;
      exit when l_orgs.count<c_fetch_limit;
    end loop;
    close l_cur;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  -- Persist Org Status rows and compute health metrics
  declare
  l_oid number;
  l_org_code xxme_inv_recon_org_status.org_code%type;
  l_org_name xxme_inv_recon_org_status.org_name%type;
  l_ou_id xxme_inv_recon_org_status.ou_id%type;
  l_ou_name xxme_inv_recon_org_status.ou_name%type;
  l_acct_period_id xxme_inv_recon_org_status.acct_period_id%type;
  l_open_flag xxme_inv_recon_org_status.open_flag%type;
  l_summ_flag xxme_inv_recon_org_status.summarized_flag%type;
  l_source_mode xxme_inv_recon_org_status.source_mode%type;
  l_oh number;
  l_int number;
  l_wip number;
  l_oh_r number;
  l_oh_n number;
  l_int_r number;
  l_exp number;
  l_coh number;
  l_cint number;
  l_ctot number;
  l_cdiff number;
  l_pmmt number;
  l_pmti number;
  l_pwcti number;
  l_pending_cnt number;
  l_hstat varchar2(30);
  l_hnote varchar2(1000);
  begin
    for i in 1..l_all_org_ids.count loop
      l_acct_period_id:=l_all_acct_per_ids(i);
      if l_acct_period_id is not null then
        l_oid:=l_all_org_ids(i);
        l_org_code:=l_all_org_codes(i);
        l_org_name:=l_all_org_names(i);
        l_ou_id:=l_all_ou_ids(i);
        l_ou_name:=l_all_ou_names(i);
        l_open_flag:=l_all_open_flags(i);
        l_summ_flag:=l_all_summ_flags(i);
        l_source_mode:=case when l_open_flag='Y' then 'LIVE_EBS' else 'BOLINF' end;
        l_active_org_cnt:=l_active_org_cnt+1;
        l_oh_r:=case when l_org_oh_rows.exists(l_oid) then l_org_oh_rows(l_oid) else 0 end;
        l_oh_n:=case when l_org_oh_nulls.exists(l_oid) then l_org_oh_nulls(l_oid) else 0 end;
        l_oh:=case when l_org_oh_val.exists(l_oid) then l_org_oh_val(l_oid) else 0 end;
        l_exp:=case when l_org_exp_val.exists(l_oid) then l_org_exp_val(l_oid) else 0 end;
        l_int_r:=case when l_org_int_rows.exists(l_oid) then l_org_int_rows(l_oid) else 0 end;
        l_int:=case when l_org_int_val.exists(l_oid) then l_org_int_val(l_oid) else 0 end;
        l_wip:=case when l_org_wip_val.exists(l_oid) then l_org_wip_val(l_oid) else 0 end;
        l_coh:=case when l_org_cpcs_oh.exists(l_oid) then l_org_cpcs_oh(l_oid) end;
        l_cint:=case when l_org_cpcs_int.exists(l_oid) then l_org_cpcs_int(l_oid) end;
        if l_coh is not null or l_cint is not null then
          l_ctot:=nvl(l_coh,0)+nvl(l_cint,0);
          l_cdiff:=(l_oh+l_int)-l_ctot;
        else
          l_ctot:=null;
          l_cdiff:=null;
        end if;
        l_pmmt:=case when l_org_pend_mmt.exists(l_oid) then l_org_pend_mmt(l_oid) else 0 end;
        l_pmti:=case when l_org_pend_mti.exists(l_oid) then l_org_pend_mti(l_oid) else 0 end;
        l_pwcti:=case when l_org_pend_wcti.exists(l_oid) then l_org_pend_wcti(l_oid) else 0 end;
        l_pending_cnt:=l_pmmt+l_pmti+l_pwcti;
        if l_open_flag='Y' then
          l_open_cnt:=l_open_cnt+1;
          l_hstat:='OPEN_PERIOD';
          l_hnote:='Open period: provisional snapshot from live EBS MOQD and MTL_SUPPLY.';
          if l_oh_n>0 then
            l_missing_oh_cnt:=l_missing_oh_cnt+1;
            l_hnote:=l_hnote||' '||l_oh_n||' asset on-hand row(s) have missing or zero item cost.';
          end if;
          if l_pending_cnt>0 then
            l_hnote:=l_hnote||' '||l_pending_cnt||' pending/uncosted inventory or WIP transactions.';
          end if;
        elsif l_oh_r=0 and nvl(l_coh,0)<>0 then
          l_missing_oh_cnt:=l_missing_oh_cnt+1;
          l_hstat:='MISSING_OH_DATA';
          l_hnote:='TMS Period Close has '||fmt_amt(l_coh)||' but TREX Back Dated Inventory has 0 rows.';
        elsif l_oh_n>0 then
          l_missing_oh_cnt:=l_missing_oh_cnt+1;
          l_hstat:='MISSING_OH_DATA';
          l_hnote:=l_oh_n||' asset subinventory row(s) have NULL ext_cost.';
        elsif abs(nvl(l_cdiff,0))>c_tolerance then
          l_cpcs_diff_cnt:=l_cpcs_diff_cnt+1;
          l_hstat:='CPCS_MISMATCH';
          l_hnote:='TREX (On-hand+Intransit) differs from TMS Period Close by '||fmt_amt(l_cdiff)||'.';
        elsif l_pending_cnt>0 then
          l_hstat:='PENDING_TXNS';
          l_hnote:=l_pending_cnt||' pending/uncosted inventory or WIP transactions.';
        else
          l_hstat:='OK';
          l_hnote:='Closed and tied to TMS Period Close.';
        end if;
        insert into xxme_inv_recon_org_status st (
        run_id,
        org_id,
        org_code,
        org_name,
        ou_id,
        ou_name,
        acct_period_id,
        open_flag,
        summarized_flag,
        source_mode,
        oh_row_cnt,
        oh_null_cost_cnt,
        oh_value,
        expense_sub_value,
        intst_row_cnt,
        intst_value,
        wip_value,
        cpcs_oh_value,
        cpcs_intst_value,
        cpcs_total_value,
        trex_vs_cpcs_diff,
        pending_mmt_cnt,
        pending_mti_cnt,
        pending_wcti_cnt,
        health_status,
        health_notes
        ) values (
        l_run_id,
        l_oid,
        l_org_code,
        l_org_name,
        l_ou_id,
        l_ou_name,
        l_acct_period_id,
        l_open_flag,
        l_summ_flag,
        l_source_mode,
        l_oh_r,
        l_oh_n,
        l_oh,
        l_exp,
        l_int_r,
        l_int,
        l_wip,
        l_coh,
        l_cint,
        l_ctot,
        l_cdiff,
        l_pmmt,
        l_pmti,
        l_pwcti,
        l_hstat,
        l_hnote
        );
      end if;
    end loop;
  end;
  -- Bulk insert Org/Subinventory/Bucket snapshot lines
  if l_sn_ccids.count>0 then
    forall i in 1..l_sn_ccids.count
      insert into xxme_inv_recon_org_snap os (
      run_id,
      ccid,
      account_concat,
      ou_id,
      ou_name,
      org_id,
      org_code,
      org_name,
      bucket,
      subinventory_code,
      val_amount,
      source_row_cnt
      ) values (
      l_run_id,
      l_sn_ccids(i),
      l_sn_accts(i),
      l_sn_ou_ids(i),
      l_sn_ou_names(i),
      l_sn_org_ids(i),
      l_sn_org_codes(i),
      l_sn_org_names(i),
      l_sn_buckets(i),
      l_sn_subs(i),
      l_sn_vals(i),
      l_sn_rows(i)
      );
  end if;
  set_run_stage(p_run_id,'Extracting GL balances & SLA/JE bridge');
  -- Add live configured asset valuation accounts directly from @ADG so zero-stock GL residuals are always caught
  l_sql:=q'~select /*+ driving_site(g) */
s.ccid,
count(distinct s.organization_id) owner_cnt,
substr(listagg(distinct mp.organization_code,', ' on overflow truncate '...' without count) within group (order by mp.organization_code),1,1000) owner_codes
from
(
select
mp.organization_id,
decode(x.k,1,mp.material_account,2,mp.material_overhead_account,3,mp.resource_account,4,mp.outside_processing_account,5,mp.overhead_account,mp.intransit_inv_account) ccid
from
apps.mtl_parameters@ADG mp,
(select level k from dual@ADG connect by level<=6) x
where
mp.organization_id in (~'||l_org_id_list||q'~)
union all
select
msi.organization_id,
decode(x.k,1,msi.material_account,2,msi.material_overhead_account,3,msi.resource_account,4,msi.outside_processing_account,msi.overhead_account) ccid
from
apps.mtl_secondary_inventories@ADG msi,
(select level k from dual@ADG connect by level<=5) x
where
msi.organization_id in (~'||l_org_id_list||q'~) and
msi.asset_inventory=1
union all
select
wac.organization_id,
decode(x.k,1,wac.material_account,2,wac.material_overhead_account,3,wac.resource_account,4,wac.outside_processing_account,wac.overhead_account) ccid
from
apps.wip_accounting_classes@ADG wac,
(select level k from dual@ADG connect by level<=5) x
where
wac.organization_id in (~'||l_org_id_list||q'~) and
wac.class_type not in (4,6,7)
union all
select
mp.organization_id,
ip.intransit_inv_account ccid
from
apps.mtl_interorg_parameters@ADG ip,
apps.mtl_parameters@ADG mp
where
mp.organization_id in (~'||l_org_id_list||q'~) and
(ip.from_organization_id=mp.organization_id or ip.to_organization_id=mp.organization_id)
) s,
apps.mtl_parameters@ADG mp,
apps.gl_code_combinations@ADG g
where
s.ccid is not null and
s.organization_id=mp.organization_id and
s.ccid=g.code_combination_id and
g.account_type='A'
group by
s.ccid~';
  declare
  l_cfg_ccids t_num_tab;
  l_cfg_cnts t_num_tab;
  l_cfg_codes t_v1000_tab;
  begin
    open l_cur for l_sql;
    loop
      fetch l_cur bulk collect into l_cfg_ccids,l_cfg_cnts,l_cfg_codes limit c_fetch_limit;
      for i in 1..l_cfg_ccids.count loop
        register_ccid(l_cfg_ccids(i));
        l_cfg_owner_cnt(l_cfg_ccids(i)):=l_cfg_cnts(i);
        l_cfg_owner_codes(l_cfg_ccids(i)):=l_cfg_codes(i);
      end loop;
      exit when l_cfg_ccids.count<c_fetch_limit;
    end loop;
    close l_cur;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  -- Extract 5: GL Balances + Code Combination segments in <=500 CCID batches
  declare
  l_pos pls_integer:=1;
  l_end pls_integer;
  l_chunk varchar2(32767);
  l_ccids t_num_tab;
  l_accts t_v500_tab;
  l_s1s t_v30_tab;
  l_s2s t_v30_tab;
  l_s3s t_v30_tab;
  l_s5s t_v30_tab;
  l_s7s t_v30_tab;
  l_begs t_num_tab;
  l_nets t_num_tab;
  l_ebals t_num_tab;
  l_ccid number;
  begin
    while l_pos<=l_ccid_list.count loop
      l_end:=least(l_pos+499,l_ccid_list.count);
      l_chunk:=build_chunk(l_ccid_list,l_pos,l_end);
      l_sql:=q'~select /*+ driving_site(g) */
g.code_combination_id,
g.segment1||'.'||g.segment2||'.'||g.segment3||'.'||g.segment4||'.'||g.segment5||'.'||g.segment6||'.'||g.segment7||'.'||g.segment8||'.'||g.segment9 account_concat,
g.segment1,
g.segment2,
g.segment3,
g.segment4,
g.segment7,
nvl(bal.gl_beg,0) gl_beg,
nvl(bal.gl_net,0) gl_net,
nvl(bal.gl_end,0) gl_end
from
apps.gl_code_combinations@ADG g,
(
select /*+ no_merge */
b.code_combination_id,
sum(nvl(b.begin_balance_dr,0)-nvl(b.begin_balance_cr,0)) gl_beg,
sum(nvl(b.period_net_dr,0)-nvl(b.period_net_cr,0)) gl_net,
sum(nvl(b.begin_balance_dr,0)-nvl(b.begin_balance_cr,0)+nvl(b.period_net_dr,0)-nvl(b.period_net_cr,0)) gl_end
from
apps.gl_balances@ADG b
where
b.code_combination_id in (~'||l_chunk||q'~) and
b.ledger_id=:b_ledger_id and
b.currency_code=:b_currency and
b.period_name=:b_period_name and
b.actual_flag='A' and
b.translated_flag is null
group by
b.code_combination_id
) bal
where
g.code_combination_id in (~'||l_chunk||q'~) and
g.code_combination_id=bal.code_combination_id(+)~';
      open l_cur for l_sql using p_ledger_id,l_currency,l_period_name;
      loop
        fetch l_cur bulk collect into l_ccids,l_accts,l_s1s,l_s2s,l_s3s,l_s5s,l_s7s,l_begs,l_nets,l_ebals limit c_fetch_limit;
        for i in 1..l_ccids.count loop
          l_ccid:=l_ccids(i);
          l_ccid_acct(l_ccid):=l_accts(i);
          l_gl_comp(l_ccid):=l_s1s(i);
          l_gl_loc(l_ccid):=l_s2s(i);
          l_gl_nat(l_ccid):=l_s3s(i);
          l_gl_sub(l_ccid):=l_s5s(i);
          l_gl_pl(l_ccid):=l_s7s(i);
          l_gl_beg(l_ccid):=l_begs(i);
          l_gl_net(l_ccid):=l_nets(i);
          l_gl_end(l_ccid):=l_ebals(i);
        end loop;
        exit when l_ccids.count<c_fetch_limit;
      end loop;
      close l_cur;
      l_pos:=l_end+1;
    end loop;
  exception when others then
    if l_cur%isopen then
      close l_cur;
    end if;
    raise;
  end;
  -- Build Account Snap first (before GL Bridge so we know which CCIDs actually exist in this run)
  declare
  l_active_ccids t_num_tab:=t_num_tab();
  l_sub_tot number;
  l_gl_e number;
  l_pos pls_integer:=1;
  l_end pls_integer;
  l_chunk varchar2(32767);
  begin
    -- Aggregate org_snap by ccid and merge with GL balances
    for r in (
    select
    os.ccid,
    max(os.account_concat) acct,
    sum(case when os.bucket='ONHAND' then os.val_amount else 0 end) oh_val,
    sum(case when os.bucket='WIP' then os.val_amount else 0 end) wip_val,
    sum(case when os.bucket='INTRANSIT' then os.val_amount else 0 end) int_val,
    sum(os.val_amount) sub_tot,
    count(distinct os.org_id) org_cnt,
    listagg(distinct os.org_code,', ' on overflow truncate '...' without count) within group (order by os.org_code) org_codes,
    max(case when st.open_flag='Y' or st.health_status in ('OPEN_PERIOD','MISSING_OH_DATA','CPCS_MISMATCH') then 'Y' else 'N' end) prov_flag
    from
    xxme_inv_recon_org_snap os,
    xxme_inv_recon_org_status st
    where
    os.run_id=l_run_id and
    os.run_id=st.run_id(+) and
    os.org_id=st.org_id(+)
    group by
    os.ccid
    ) loop
      l_gl_e:=case when l_gl_end.exists(r.ccid) then l_gl_end(r.ccid) else 0 end;
      if abs(r.sub_tot)>0.005 or abs(l_gl_e)>0.005 or r.ccid<0 then
        declare
        l_btypes varchar2(60);
        l_acct_str varchar2(500):=case when l_ccid_acct.exists(r.ccid) then l_ccid_acct(r.ccid) else r.acct end;
        l_var number:=r.sub_tot-l_gl_e;
        l_comp varchar2(30);
        l_loc varchar2(30);
        l_nat varchar2(30);
        l_sub varchar2(30);
        l_pl varchar2(30);
        l_gb number;
        l_gn number;
        begin
          l_btypes:=trim('+' from
            case when abs(r.oh_val)>0.005 then 'ONHAND' end||
            case when abs(r.wip_val)>0.005 then '+WIP' end||
            case when abs(r.int_val)>0.005 then '+INTRANSIT' end);
          if l_btypes is null then
            l_btypes:='SUBLEDGER';
          end if;
          l_comp:=case when l_gl_comp.exists(r.ccid) then l_gl_comp(r.ccid) end;
          l_loc:=case when l_gl_loc.exists(r.ccid) then l_gl_loc(r.ccid) end;
          l_nat:=case when l_gl_nat.exists(r.ccid) then l_gl_nat(r.ccid) end;
          l_sub:=case when l_gl_sub.exists(r.ccid) then l_gl_sub(r.ccid) end;
          l_pl:=case when l_gl_pl.exists(r.ccid) then l_gl_pl(r.ccid) end;
          l_gb:=case when l_gl_beg.exists(r.ccid) then l_gl_beg(r.ccid) else 0 end;
          l_gn:=case when l_gl_net.exists(r.ccid) then l_gl_net(r.ccid) else 0 end;
          insert into xxme_inv_recon_acct_snap a (
          run_id,
          ccid,
          account_concat,
          company_seg,
          location_seg,
          natural_acct,
          sub_acct,
          product_line,
          bucket_types,
          onhand_val,
          wip_val,
          intransit_val,
          subledger_total,
          gl_begin_bal,
          gl_period_net,
          gl_end_bal,
          variance_amt,
          owner_org_count,
          owner_org_codes,
          shared_flag,
          provisional_flag
          ) values (
          l_run_id,
          r.ccid,
          l_acct_str,
          l_comp,
          l_loc,
          l_nat,
          l_sub,
          l_pl,
          l_btypes,
          r.oh_val,
          r.wip_val,
          r.int_val,
          r.sub_tot,
          l_gb,
          l_gn,
          l_gl_e,
          l_var,
          r.org_cnt,
          substr(r.org_codes,1,1000),
          case when r.org_cnt>1 then 'Y' else 'N' end,
          case when r.ccid<0 then 'Y' else r.prov_flag end
          );
          if r.ccid>0 and (abs(l_var)>c_tolerance or abs(l_gn)>0.005) then
            l_active_ccids.extend;
            l_active_ccids(l_active_ccids.count):=r.ccid;
          end if;
        end;
      end if;
    end loop;
    -- Insert GL-only residual accounts (where Subledger=0 but GL balance<>0)
    for i in 1..l_ccid_list.count loop
      declare
      l_c number:=l_ccid_list(i);
      l_exists number:=0;
      l_ge number;
      l_gn number;
      l_gb number;
      l_acct_str varchar2(500);
      l_comp varchar2(30);
      l_loc varchar2(30);
      l_nat varchar2(30);
      l_sub varchar2(30);
      l_pl varchar2(30);
      l_ocnt number;
      l_ocodes varchar2(1000);
      l_sh varchar2(1);
      begin
        l_ge:=case when l_gl_end.exists(l_c) then l_gl_end(l_c) else 0 end;
        l_gn:=case when l_gl_net.exists(l_c) then l_gl_net(l_c) else 0 end;
        l_gb:=case when l_gl_beg.exists(l_c) then l_gl_beg(l_c) else 0 end;
        if abs(l_ge)>0.005 or abs(l_gn)>0.005 then
          select count(*) into l_exists from xxme_inv_recon_acct_snap a where a.run_id=l_run_id and a.ccid=l_c;
          if l_exists=0 then
            l_acct_str:=case when l_ccid_acct.exists(l_c) then l_ccid_acct(l_c) else '[CCID '||to_char(l_c)||']' end;
            l_comp:=case when l_gl_comp.exists(l_c) then l_gl_comp(l_c) end;
            l_loc:=case when l_gl_loc.exists(l_c) then l_gl_loc(l_c) end;
            l_nat:=case when l_gl_nat.exists(l_c) then l_gl_nat(l_c) end;
            l_sub:=case when l_gl_sub.exists(l_c) then l_gl_sub(l_c) end;
            l_pl:=case when l_gl_pl.exists(l_c) then l_gl_pl(l_c) end;
            l_ocnt:=case when l_cfg_owner_cnt.exists(l_c) then l_cfg_owner_cnt(l_c) else 0 end;
            l_ocodes:=case when l_cfg_owner_codes.exists(l_c) then l_cfg_owner_codes(l_c) end;
            l_sh:=case when l_ocnt>1 then 'Y' else 'N' end;
            insert into xxme_inv_recon_acct_snap a (
            run_id,
            ccid,
            account_concat,
            company_seg,
            location_seg,
            natural_acct,
            sub_acct,
            product_line,
            bucket_types,
            onhand_val,
            wip_val,
            intransit_val,
            subledger_total,
            gl_begin_bal,
            gl_period_net,
            gl_end_bal,
            variance_amt,
            owner_org_count,
            owner_org_codes,
            shared_flag,
            provisional_flag
            ) values (
            l_run_id,
            l_c,
            l_acct_str,
            l_comp,
            l_loc,
            l_nat,
            l_sub,
            l_pl,
            'GL ONLY',
            0,
            0,
            0,
            0,
            l_gb,
            l_gn,
            l_ge,
            0-l_ge,
            l_ocnt,
            l_ocodes,
            l_sh,
            'N'
            );
            l_active_ccids.extend;
            l_active_ccids(l_active_ccids.count):=l_c;
          end if;
        end if;
      end;
    end loop;
    -- Extract 6: GL Journal Source Bridge & XLA Untransferred (<=500 CCID chunks)
    l_pos:=1;
    while l_pos<=l_active_ccids.count loop
      l_end:=least(l_pos+499,l_active_ccids.count);
      l_chunk:=build_chunk(l_active_ccids,l_pos,l_end);
      -- 6a. GL JE Lines (index GL_JE_LINES_N1 on code_combination_id, period_name)
      l_sql:=q'~select /*+ driving_site(l) */
l.code_combination_id,
h.je_source,
h.je_category,
case when h.status='P' then 'POSTED' else 'UNPOSTED' end entry_status,
nvl(sum(nvl(l.accounted_dr,0)-nvl(l.accounted_cr,0)),0) net_amt,
count(*) line_cnt
from
apps.gl_je_lines@ADG l,
apps.gl_je_headers@ADG h
where
l.ledger_id=:b_ledger_id and
l.period_name=:b_period_name and
l.code_combination_id in (~'||l_chunk||q'~) and
l.je_header_id=h.je_header_id and
h.actual_flag='A'
group by
l.code_combination_id,
h.je_source,
h.je_category,
case when h.status='P' then 'POSTED' else 'UNPOSTED' end~';
      declare
      l_ccids t_num_tab;
      l_srcs t_v100_tab;
      l_cats t_v100_tab;
      l_stats t_v30_tab;
      l_nets t_num_tab;
      l_cnts t_num_tab;
      l_ccid number;
      l_acct_str varchar2(500);
      begin
        open l_cur for l_sql using p_ledger_id,l_period_name;
        loop
          fetch l_cur bulk collect into l_ccids,l_srcs,l_cats,l_stats,l_nets,l_cnts limit c_fetch_limit;
          for i in 1..l_ccids.count loop
            l_ccid:=l_ccids(i);
            l_acct_str:=case when l_ccid_acct.exists(l_ccid) then l_ccid_acct(l_ccid) end;
            insert into xxme_inv_recon_gl_bridge b (
            run_id,
            ccid,
            account_concat,
            source_layer,
            je_source,
            je_category,
            entry_status,
            net_amount,
            line_count
            ) values (
            l_run_id,
            l_ccid,
            l_acct_str,
            'GL_JOURNAL',
            l_srcs(i),
            l_cats(i),
            l_stats(i),
            l_nets(i),
            l_cnts(i)
            );
          end loop;
          exit when l_ccids.count<c_fetch_limit;
        end loop;
        close l_cur;
      exception when others then
        if l_cur%isopen then
          close l_cur;
        end if;
        raise;
      end;
      -- 6b. XLA Untransferred Headers (application_id=707 + ledger_id + accounting_date + gl_transfer_status_code='N')
      l_sql:=q'~select /*+ driving_site(h) leading(h al) use_nl(al) */
al.code_combination_id,
nvl(sum(nvl(al.accounted_dr,0)-nvl(al.accounted_cr,0)),0) net_amt,
count(*) line_cnt
from
xla.xla_ae_headers@ADG h,
xla.xla_ae_lines@ADG al
where
h.application_id=707 and
h.ledger_id=:b_ledger_id and
h.accounting_date>=:b_start_dt and
h.accounting_date<:b_end_excl and
h.gl_transfer_status_code='N' and
h.balance_type_code='A' and
h.application_id=al.application_id and
h.ae_header_id=al.ae_header_id and
al.code_combination_id in (~'||l_chunk||q'~)
group by
al.code_combination_id~';
      declare
      l_ccids t_num_tab;
      l_nets t_num_tab;
      l_cnts t_num_tab;
      l_ccid number;
      l_net number;
      l_cnt number;
      l_acct_str varchar2(500);
      begin
        open l_cur for l_sql using p_ledger_id,l_start_date,l_end_excl;
        loop
          fetch l_cur bulk collect into l_ccids,l_nets,l_cnts limit c_fetch_limit;
          for i in 1..l_ccids.count loop
            l_ccid:=l_ccids(i);
            l_net:=l_nets(i);
            l_cnt:=l_cnts(i);
            if abs(l_net)>0.005 or l_cnt>0 then
              l_acct_str:=case when l_ccid_acct.exists(l_ccid) then l_ccid_acct(l_ccid) end;
              insert into xxme_inv_recon_gl_bridge b (
              run_id,
              ccid,
              account_concat,
              source_layer,
              je_source,
              je_category,
              entry_status,
              net_amount,
              line_count
              ) values (
              l_run_id,
              l_ccid,
              l_acct_str,
              'SLA_UNTRANSFERRED',
              'Cost Management',
              'Untransferred SLA',
              'NOT_TRANSFERRED',
              l_net,
              l_cnt
              );
            end if;
          end loop;
          exit when l_ccids.count<c_fetch_limit;
        end loop;
        close l_cur;
      exception when others then
        if l_cur%isopen then
          close l_cur;
        end if;
        raise;
      end;
      l_pos:=l_end+1;
    end loop;
  end;
  set_run_stage(p_run_id,'Finalizing reconciliation snapshot');
  -- Roll up GL Bridge metrics onto Account Snap
  update xxme_inv_recon_acct_snap a
  set
  (a.gl_cm_posted_net,a.gl_cm_unposted_net,a.gl_other_src_net,a.sla_untransferred_net)=(
  select
  nvl(sum(case when b.source_layer='GL_JOURNAL' and b.je_source='Cost Management' and b.entry_status='POSTED' then b.net_amount else 0 end),0),
  nvl(sum(case when b.source_layer='GL_JOURNAL' and b.je_source='Cost Management' and b.entry_status='UNPOSTED' then b.net_amount else 0 end),0),
  nvl(sum(case when b.source_layer='GL_JOURNAL' and b.je_source<>'Cost Management' then b.net_amount else 0 end),0),
  nvl(sum(case when b.source_layer='SLA_UNTRANSFERRED' then b.net_amount else 0 end),0)
  from
  xxme_inv_recon_gl_bridge b
  where
  b.run_id=a.run_id and
  b.ccid=a.ccid
  )
  where
  a.run_id=l_run_id;
  -- Assign recon_status and human-readable primary_driver
  update xxme_inv_recon_acct_snap a
  set
  a.recon_status=case
  when abs(a.variance_amt)<=c_tolerance and a.provisional_flag='N' then 'RECONCILED'
  when abs(a.variance_amt)<=c_tolerance and a.provisional_flag='Y' then 'PROVISIONAL'
  when a.subledger_total=0 and abs(a.gl_end_bal)>c_tolerance then 'GL_RESIDUAL'
  when a.provisional_flag='Y' then 'PROVISIONAL'
  else 'VARIANCE'
  end,
  a.primary_driver=case
  when a.ccid<0 then 'Unmapped Subledger GL Account'
  when abs(a.variance_amt)<=c_tolerance and a.provisional_flag='Y' then 'Within $1.00 Tolerance (Provisional)'
  when abs(a.variance_amt)<=c_tolerance then 'Within $1.00 Tolerance'
  when abs(a.gl_cm_unposted_net)>c_tolerance and abs(a.variance_amt-a.gl_cm_unposted_net)<=c_tolerance then 'Unposted INV JE'
  when abs(a.sla_untransferred_net)>c_tolerance and abs(a.variance_amt-a.sla_untransferred_net)<=c_tolerance then 'SLA Awaiting Transfer'
  when abs(a.gl_cm_unposted_net)>c_tolerance then 'Unposted INV JE'
  when abs(a.sla_untransferred_net)>c_tolerance then 'SLA Awaiting Transfer'
  when abs(a.gl_other_src_net)>c_tolerance then 'Non-INV GL Activity'
  when a.provisional_flag='Y' then 'TMS Period Close Timing or Open Period'
  when a.subledger_total=0 then 'Zero-Stock GL Residual'
  else 'Review Subledger vs GL'
  end
  where
  a.run_id=l_run_id;
  update xxme_inv_recon_run r
  set
  r.status='COMPLETED',
  r.stage_message='Completed',
  r.elapsed_seconds=round((dbms_utility.get_time-l_started)/100,2),
  r.org_count=l_active_org_cnt,
  r.open_org_count=l_open_cnt,
  r.missing_oh_org_count=l_missing_oh_cnt,
  r.cpcs_diff_org_count=l_cpcs_diff_cnt
  where
  r.run_id=l_run_id and
  r.status='RUNNING';
  if sql%rowcount=0 then
    raise_application_error(-20735,'Inventory reconciliation run is no longer active.');
  end if;
  commit;
  log_step(l_run_id,'COMPLETED ledger='||p_ledger_id||' period='||l_period_name||' mode='||l_capture_mode||
    ' elapsed_s='||to_char(round((dbms_utility.get_time-l_started)/100,2))||' snap_lines='||l_sn_ccids.count||' ccids='||l_ccid_list.count);
exception when others then
  rollback;
  log_step(l_run_id,'FAILED '||substr(sqlerrm,1,150));
  fail_run_row(l_run_id,dbms_utility.format_error_stack||dbms_utility.format_error_backtrace);
  if sqlcode between -20999 and -20000 then
    raise;
  end if;
  raise_application_error(-20735,'Inventory reconciliation failed: '||substr(sqlerrm,1,300));
end execute_run_core;
procedure submit_reconciliation(
p_ledger_id in number,
p_period_name in varchar2,
p_requested_by in varchar2 default null,
p_run_id out number,
p_already_running out varchar2
) is
l_scope t_run_scope;
procedure schedule_run(
p_id in number
) is
pragma autonomous_transaction;
l_job_name varchar2(128):='XXME_INV_RECON_R_'||to_char(p_id);
l_created boolean:=false;
begin
  dbms_scheduler.create_job(
    job_name=>l_job_name,
    job_type=>'STORED_PROCEDURE',
    job_action=>sys_context('USERENV','CURRENT_SCHEMA')||'.XXME_INV_RECON_PKG_V2.EXECUTE_QUEUED_RUN',
    number_of_arguments=>1,
    start_date=>systimestamp,
    enabled=>false,
    auto_drop=>true
  );
  l_created:=true;
  dbms_scheduler.set_job_argument_value(l_job_name,1,to_char(p_id));
  dbms_scheduler.enable(l_job_name);
  commit;
exception when others then
  if l_created then
    begin
      dbms_scheduler.drop_job(l_job_name);
    exception when others then
      null;
    end;
  end if;
  rollback;
  raise;
end schedule_run;
begin
  check_access;
  l_scope:=validate_scope(p_ledger_id,p_period_name);
  mark_stale_runs(p_ledger_id,l_scope.period_name);
  start_run_row(p_ledger_id,l_scope,'QUEUED','Queued for background capture...',p_requested_by,p_run_id,p_already_running);
  if p_already_running='Y' then
    return;
  end if;
  begin
    schedule_run(p_run_id);
  exception when others then
    fail_run_row(p_run_id,dbms_utility.format_error_stack||dbms_utility.format_error_backtrace);
    raise;
  end;
end submit_reconciliation;
procedure execute_queued_run(
p_run_id in number
) is
l_ledger_id number;
l_period_name xxme_inv_recon_run.period_name%type;
procedure claim_run is
pragma autonomous_transaction;
begin
  update xxme_inv_recon_run r
  set
  r.status='RUNNING',
  r.stage_message='Starting background capture...'
  where r.run_id=p_run_id and
  r.status='QUEUED'
  returning r.ledger_id,r.period_name into l_ledger_id,l_period_name;
  if sql%rowcount=0 then
    l_ledger_id:=null;
  end if;
  commit;
exception when others then
  rollback;
  raise;
end claim_run;
begin
  check_access;
  claim_run;
  if l_ledger_id is null then
    return;
  end if;
  execute_run_core(l_ledger_id,l_period_name,p_run_id);
  prune_old_runs(l_ledger_id,l_period_name);
end execute_queued_run;
procedure run_reconciliation(
p_ledger_id in number,
p_period_name in varchar2,
p_run_id out number
) is
l_scope t_run_scope;
l_already_running varchar2(1);
begin
  check_access;
  l_scope:=validate_scope(p_ledger_id,p_period_name);
  mark_stale_runs(p_ledger_id,l_scope.period_name);
  start_run_row(p_ledger_id,l_scope,'RUNNING','Starting capture...',null,p_run_id,l_already_running);
  if l_already_running='Y' then
    raise_application_error(-20735,'Inventory reconciliation run '||p_run_id||' is already active for this ledger and period.');
  end if;
  execute_run_core(p_ledger_id,l_scope.period_name,p_run_id);
  prune_old_runs(p_ledger_id,l_scope.period_name);
end run_reconciliation;
procedure prune_old_runs(
p_ledger_id in number default null,
p_period_name in varchar2 default null,
p_keep_completed in pls_integer default c_keep_runs_per_scope
) is
pragma autonomous_transaction;
l_period_name varchar2(32767):=upper(trim(p_period_name));
l_keep_completed pls_integer:=greatest(nvl(p_keep_completed,c_keep_runs_per_scope),1);
begin
  check_access;
  delete from xxme_inv_recon_run r
  where (p_ledger_id is null or r.ledger_id=p_ledger_id) and
  (l_period_name is null or r.period_name=l_period_name) and
  (
    r.status='FAILED' and r.captured_at_utc<systimestamp-interval '7' day or
    r.status='COMPLETED' and r.run_id in (
      select x.run_id
      from (
        select cr.run_id,
        row_number() over (partition by cr.ledger_id,cr.period_name order by cr.run_id desc) run_rank
        from xxme_inv_recon_run cr
        where cr.status='COMPLETED' and
        (p_ledger_id is null or cr.ledger_id=p_ledger_id) and
        (l_period_name is null or cr.period_name=l_period_name)
      ) x
      where x.run_rank>l_keep_completed
    )
  );
  commit;
exception when others then
  rollback;
  raise;
end prune_old_runs;
function get_latest_run_id(
p_ledger_id in number,
p_period_name in varchar2
) return number is
l_run_id number;
begin
  if p_ledger_id is null or p_period_name is null then
    return null;
  end if;
  for c in (
  select
  r.run_id
  from
  xxme_inv_recon_run r
  where
  r.ledger_id=p_ledger_id and
  r.period_name=upper(trim(p_period_name)) and
  r.status='COMPLETED'
  order by
  r.run_id desc
  fetch first 1 row only
  ) loop
    l_run_id:=c.run_id;
  end loop;
  return l_run_id;
end get_latest_run_id;
function get_active_run_id(
p_ledger_id in number,
p_period_name in varchar2
) return number is
l_period_name varchar2(32767):=upper(trim(p_period_name));
l_run_id number;
begin
  check_access;
  if p_ledger_id is null or l_period_name is null then
    return null;
  end if;
  mark_stale_runs(p_ledger_id,l_period_name);
  select max(r.run_id)
  into l_run_id
  from xxme_inv_recon_run r
  where r.ledger_id=p_ledger_id and
  r.period_name=l_period_name and
  r.status in ('QUEUED','RUNNING');
  return l_run_id;
end get_active_run_id;
function get_run_status_json(
p_run_id in number
) return varchar2 is
l_json varchar2(4000);
begin
  check_access;
  for c in (
    select r.ledger_id,r.period_name
    from xxme_inv_recon_run r
    where r.run_id=p_run_id and
    r.status in ('QUEUED','RUNNING') and
    r.captured_at_utc<systimestamp-interval '30' minute
  ) loop
    mark_stale_runs(c.ledger_id,c.period_name);
  end loop;
  select json_object(
    'runId' value r.run_id,
    'status' value r.status,
    'stage' value nvl(r.stage_message,r.status),
    'captureMode' value r.capture_mode,
    'elapsedSec' value nvl(r.elapsed_seconds,round((cast(systimestamp as date)-cast(r.captured_at_utc as date))*86400,1)),
    'error' value substr(r.error_message,1,300)
    returning varchar2(4000)
  )
  into l_json
  from xxme_inv_recon_run r
  where r.run_id=p_run_id;
  return l_json;
exception when no_data_found then
  return '{"status":"NOT_FOUND"}';
end get_run_status_json;
procedure run_scheduled_refresh is
cursor c_refresh_periods(p_ledger_id number) is
select
x.open_flag,
x.period_name,
x.period_end_date
from (
  select /*+ driving_site(oap) */
  oap.open_flag,
  oap.period_name,
  max(gp.end_date) period_end_date,
  row_number() over (
    partition by oap.open_flag
    order by max(oap.period_start_date) desc,oap.period_name desc
  ) period_rank
  from
  apps.gl_ledgers@adg gl,
  apps.gl_periods@adg gp,
  apps.hr_organization_information@adg hoi,
  apps.mtl_parameters@adg mp,
  apps.org_acct_periods@adg oap
  where
  gl.ledger_id=p_ledger_id and
  gp.period_set_name=gl.period_set_name and
  gp.period_type=gl.accounted_period_type and
  hoi.org_information_context='Accounting Information' and
  hoi.org_information1=to_char(gl.ledger_id) and
  mp.organization_id=hoi.organization_id and
  oap.organization_id=mp.organization_id and
  oap.period_name=gp.period_name and
  oap.open_flag in ('Y','N') and
  oap.period_start_date<=trunc(sysdate)
  group by oap.open_flag,oap.period_name
) x
where x.period_rank=1
order by x.open_flag desc;
type t_refresh_periods is table of c_refresh_periods%rowtype;
l_ledgers constant sys.odcinumberlist:=sys.odcinumberlist(5001,10001,1003);
l_periods t_refresh_periods;
l_period c_refresh_periods%rowtype;
l_ledger_id number;
l_run_id number;
l_open_period_name xxme_inv_recon_run.period_name%type;
begin
  check_access;
  dbms_output.enable(null);
  log_step(null,'scheduled refresh start');
  mark_stale_runs;
  for i in 1..l_ledgers.count loop
    l_ledger_id:=l_ledgers(i);
    l_open_period_name:=null;
    -- Close the remote cursor before captures perform commits.
    open c_refresh_periods(l_ledger_id);
    fetch c_refresh_periods bulk collect into l_periods;
    close c_refresh_periods;
    for j in 1..l_periods.count loop
      l_period:=l_periods(j);
      if l_period.open_flag='Y' then
        l_open_period_name:=l_period.period_name;
      elsif l_period.period_name=l_open_period_name then
        -- The open pass already covered this mixed-period scope.
        continue;
      end if;
      if (l_period.open_flag='Y' or l_period.period_end_date>=trunc(sysdate)-45 or
          get_latest_run_id(l_ledger_id,l_period.period_name) is null) and
          get_active_run_id(l_ledger_id,l_period.period_name) is null then
        begin
          run_reconciliation(l_ledger_id,l_period.period_name,l_run_id);
        exception when others then
          log_step(null,'scheduled capture failed ledger='||l_ledger_id||' period='||l_period.period_name||' '||substr(sqlerrm,1,120));
        end;
      end if;
    end loop;
  end loop;
  prune_old_runs;
  log_step(null,'scheduled refresh end');
end run_scheduled_refresh;
procedure load_bucket_detail(
p_run_id in number,
p_ccid in number,
p_org_id in number default null,
p_bucket in varchar2 default 'ALL'
) is
l_period_name varchar2(30);
l_end_excl date;
l_acct_concat varchar2(500);
l_bucket varchar2(20):=upper(nvl(trim(p_bucket),'ALL'));
l_org_list varchar2(32767);
l_sql varchar2(32767);
l_cur sys_refcursor;
begin
  check_access;
  if p_run_id is null or p_ccid is null then
    raise_application_error(-20736,'Select an account from the reconciliation report before loading detail.');
  end if;
  if l_bucket not in ('ALL','ONHAND','WIP','INTRANSIT') then
    raise_application_error(-20736,'Unsupported detail bucket requested.');
  end if;
  for c in (
  select
  r.period_name,
  trunc(r.period_end_date)+1 end_excl,
  a.account_concat
  from
  xxme_inv_recon_run r,
  xxme_inv_recon_acct_snap a
  where
  r.run_id=p_run_id and
  r.status='COMPLETED' and
  r.run_id=a.run_id and
  a.ccid=p_ccid
  ) loop
    l_period_name:=c.period_name;
    l_end_excl:=c.end_excl;
    l_acct_concat:=c.account_concat;
  end loop;
  if l_period_name is null then
    raise_application_error(-20736,'Selected account was not found in this reconciliation capture.');
  end if;
  if p_org_id is not null then
    l_org_list:=to_char(trunc(p_org_id));
  else
    for c in (
    select distinct
    os.org_id
    from
    xxme_inv_recon_org_snap os
    where
    os.run_id=p_run_id and
    os.ccid=p_ccid
    order by
    os.org_id
    ) loop
      if l_org_list is not null then
        l_org_list:=l_org_list||','||to_char(trunc(c.org_id));
      else
        l_org_list:=to_char(trunc(c.org_id));
      end if;
    end loop;
  end if;
  delete from xxme_inv_recon_dtl_snap d
  where
  d.run_id=p_run_id and
  d.ccid=p_ccid and
  (p_org_id is null or d.org_id=p_org_id) and
  (l_bucket='ALL' or d.bucket=l_bucket);
  if l_org_list is null then
    commit;
    return;
  end if;
  validate_id_list(l_org_list);
  -- On-hand detail (top 2000 by absolute extended cost)
  if l_bucket in ('ALL','ONHAND') and p_ccid<>-2 and p_ccid<>-3 then
    l_sql:=q'~select /*+ driving_site(t) */
t.organization_id,
substr(t.organization,1,30) org_code,
t.sub_inventory,
t.item,
t.description,
t.locator,
t.item_type,
t.onhand_qty,
t.item_cost,
t.ext_cost
from
bolinf.trex_back_dated_inventory@ADG t,
apps.mtl_secondary_inventories@ADG msi
where
t.organization_id in (~'||l_org_list||q'~) and
t.period_name=:b_period_name and
~'||case when p_ccid=-1 then 't.material_code is null' else 't.material_code=:b_acct_concat' end||q'~ and
t.sub_inventory is not null and
t.category_concat_segs is not null and
t.organization_id=msi.organization_id(+) and
t.sub_inventory=msi.secondary_inventory_name(+) and
nvl(msi.asset_inventory,1)<>2
order by
abs(nvl(t.ext_cost,0)) desc
fetch first 2000 rows only~';
    declare
    l_oid number;
    l_ocode varchar2(30);
    l_sub varchar2(100);
    l_item varchar2(240);
    l_desc varchar2(500);
    l_loc varchar2(120);
    l_itype varchar2(240);
    l_qty number;
    l_uc number;
    l_ext number;
    begin
      if p_ccid=-1 then
        open l_cur for l_sql using l_period_name;
      else
        open l_cur for l_sql using l_period_name,l_acct_concat;
      end if;
      loop
        fetch l_cur into l_oid,l_ocode,l_sub,l_item,l_desc,l_loc,l_itype,l_qty,l_uc,l_ext;
        exit when l_cur%notfound;
        insert into xxme_inv_recon_dtl_snap ds (
        run_id,
        ccid,
        org_id,
        org_code,
        bucket,
        subinventory_or_class,
        item_or_job_num,
        description_text,
        ref_num,
        ref_date,
        extra_info,
        quantity,
        unit_cost,
        ext_value
        ) values (
        p_run_id,
        p_ccid,
        l_oid,
        l_ocode,
        'ONHAND',
        l_sub,
        l_item,
        substr(l_desc,1,500),
        l_loc,
        null,
        l_itype,
        l_qty,
        l_uc,
        l_ext
        );
      end loop;
      close l_cur;
    exception when others then
      if l_cur%isopen then
        close l_cur;
      end if;
      raise;
    end;
  end if;
  -- WIP job-level detail (top 2000 by absolute net WIP balance)
  if l_bucket in ('ALL','WIP') and p_ccid>0 then
    l_sql:=q'~select
wv.organization_id,
wv.organization_code,
wv.class_code,
wv.wip_entity_name,
wv.description,
wv.status_meaning,
wv.date_released,
wv.extra_info,
wv.net_wip_val
from
(
select /*+ no_merge driving_site(wdj) */
wdj.organization_id,
mp.organization_code,
wdj.class_code,
we.wip_entity_name,
we.description,
nvl(ml.meaning,to_char(wdj.status_type)) status_meaning,
wdj.date_released,
'Job Type: '||decode(wdj.job_type,1,'Standard',3,'Non-standard',to_char(wdj.job_type)) extra_info,
sum(
  case when wdj.material_account=:b_ccid then nvl(w.pl_material_in,0)+nvl(w.tl_scrap_in,0)-nvl(w.pl_material_out,0)-nvl(w.tl_material_out,0)-nvl(w.tl_scrap_out,0)-nvl(w.pl_material_var,0)-nvl(w.tl_material_var,0)-nvl(w.tl_scrap_var,0) else 0 end+
  case when wdj.material_overhead_account=:b_ccid then nvl(w.pl_material_overhead_in,0)-nvl(w.pl_material_overhead_out,0)-nvl(w.tl_material_overhead_out,0)-nvl(w.pl_material_overhead_var,0)-nvl(w.tl_material_overhead_var,0) else 0 end+
  case when wdj.resource_account=:b_ccid then nvl(w.pl_resource_in,0)+nvl(w.tl_resource_in,0)-nvl(w.pl_resource_out,0)-nvl(w.tl_resource_out,0)-nvl(w.pl_resource_var,0)-nvl(w.tl_resource_var,0) else 0 end+
  case when wdj.outside_processing_account=:b_ccid then nvl(w.pl_outside_processing_in,0)+nvl(w.tl_outside_processing_in,0)-nvl(w.pl_outside_processing_out,0)-nvl(w.tl_outside_processing_out,0)-nvl(w.pl_outside_processing_var,0)-nvl(w.tl_outside_processing_var,0) else 0 end+
  case when wdj.overhead_account=:b_ccid then nvl(w.pl_overhead_in,0)+nvl(w.tl_overhead_in,0)-nvl(w.pl_overhead_out,0)-nvl(w.tl_overhead_out,0)-nvl(w.pl_overhead_var,0)-nvl(w.tl_overhead_var,0) else 0 end
) net_wip_val
from
apps.wip_period_balances@ADG w,
apps.org_acct_periods@ADG oap,
apps.wip_discrete_jobs@ADG wdj,
apps.wip_entities@ADG we,
apps.wip_accounting_classes@ADG wac,
apps.mtl_parameters@ADG mp,
apps.mfg_lookups@ADG ml
where
w.organization_id in (~'||l_org_list||q'~) and
w.organization_id=oap.organization_id and
w.acct_period_id=oap.acct_period_id and
oap.period_start_date<:b_end_excl and
w.organization_id=wdj.organization_id and
w.wip_entity_id=wdj.wip_entity_id and
:b_ccid in (wdj.material_account,wdj.material_overhead_account,wdj.resource_account,wdj.outside_processing_account,wdj.overhead_account) and
wdj.organization_id=we.organization_id and
wdj.wip_entity_id=we.wip_entity_id and
wdj.organization_id=wac.organization_id and
wdj.class_code=wac.class_code and
wac.class_type not in (4,6,7) and
wdj.organization_id=mp.organization_id and
ml.lookup_type(+)='WIP_JOB_STATUS' and
wdj.status_type=ml.lookup_code(+)
group by
wdj.organization_id,
mp.organization_code,
wdj.class_code,
we.wip_entity_name,
we.description,
nvl(ml.meaning,to_char(wdj.status_type)),
wdj.date_released,
decode(wdj.job_type,1,'Standard',3,'Non-standard',to_char(wdj.job_type))
) wv
where
abs(wv.net_wip_val)>0.005
order by
abs(wv.net_wip_val) desc
fetch first 2000 rows only~';
    declare
    l_oid number;
    l_ocode varchar2(30);
    l_cls varchar2(100);
    l_job varchar2(240);
    l_desc varchar2(500);
    l_jstat varchar2(120);
    l_dt date;
    l_extra varchar2(240);
    l_val number;
    begin
      open l_cur for l_sql using
        p_ccid,p_ccid,p_ccid,p_ccid,p_ccid,
        l_end_excl,p_ccid;
      loop
        fetch l_cur into l_oid,l_ocode,l_cls,l_job,l_desc,l_jstat,l_dt,l_extra,l_val;
        exit when l_cur%notfound;
        insert into xxme_inv_recon_dtl_snap ds (
        run_id,
        ccid,
        org_id,
        org_code,
        bucket,
        subinventory_or_class,
        item_or_job_num,
        description_text,
        ref_num,
        ref_date,
        extra_info,
        quantity,
        unit_cost,
        ext_value
        ) values (
        p_run_id,
        p_ccid,
        l_oid,
        l_ocode,
        'WIP',
        l_cls,
        l_job,
        substr(l_desc,1,500),
        l_jstat,
        l_dt,
        l_extra,
        null,
        null,
        l_val
        );
      end loop;
      close l_cur;
    exception when others then
      if l_cur%isopen then
        close l_cur;
      end if;
      raise;
    end;
  end if;
  -- Intransit shipment detail (top 2000 by absolute total cost)
  if l_bucket in ('ALL','INTRANSIT') and p_ccid>0 then
    l_sql:=q'~select /*+ driving_site(t) */
t.owning_org_id,
mp.organization_code,
nvl(t.fob_point,'INTRANSIT') fob_point,
t.item_number,
t.description,
t.shipment_num,
t.ship_date,
t.from_org_code||' -> '||t.to_org_code lane_info,
t.quantity,
t.unit_cost,
t.total_cost
from
bolinf.trex_back_dated_intst_value@ADG t,
apps.mtl_parameters@ADG mp,
apps.mtl_parameters@ADG mp_to,
apps.mtl_interorg_parameters@ADG ip
where
t.owning_org_id in (~'||l_org_list||q'~) and
t.period_name=:b_period_name and
t.owning_org_id=mp.organization_id and
t.to_org_code=mp_to.organization_code(+) and
t.from_org_id=ip.from_organization_id(+) and
mp_to.organization_id=ip.to_organization_id(+) and
coalesce(ip.intransit_inv_account,mp.intransit_inv_account)=:b_ccid
order by
abs(nvl(t.total_cost,0)) desc
fetch first 2000 rows only~';
    declare
    l_oid number;
    l_ocode varchar2(30);
    l_fob varchar2(100);
    l_item varchar2(240);
    l_desc varchar2(500);
    l_ship varchar2(120);
    l_sdt date;
    l_lane varchar2(240);
    l_qty number;
    l_uc number;
    l_val number;
    begin
      open l_cur for l_sql using l_period_name,p_ccid;
      loop
        fetch l_cur into l_oid,l_ocode,l_fob,l_item,l_desc,l_ship,l_sdt,l_lane,l_qty,l_uc,l_val;
        exit when l_cur%notfound;
        insert into xxme_inv_recon_dtl_snap ds (
        run_id,
        ccid,
        org_id,
        org_code,
        bucket,
        subinventory_or_class,
        item_or_job_num,
        description_text,
        ref_num,
        ref_date,
        extra_info,
        quantity,
        unit_cost,
        ext_value
        ) values (
        p_run_id,
        p_ccid,
        l_oid,
        l_ocode,
        'INTRANSIT',
        l_fob,
        l_item,
        substr(l_desc,1,500),
        l_ship,
        l_sdt,
        l_lane,
        l_qty,
        l_uc,
        l_val
        );
      end loop;
      close l_cur;
    exception when others then
      if l_cur%isopen then
        close l_cur;
      end if;
      raise;
    end;
  end if;
  commit;
end load_bucket_detail;
function render_status_and_kpis_html(
p_run_id in number,
p_ou_id in number default null,
p_org_id in number default null,
p_active_run_id in number default null
) return clob is
l_html clob;
l_ledger_name varchar2(100);
l_currency varchar2(15);
l_period_name varchar2(30);
l_captured_at varchar2(60);
l_captured_by varchar2(128);
l_elapsed number;
l_capture_mode xxme_inv_recon_run.capture_mode%type;
l_capture_label varchar2(100);
l_org_cnt number:=0;
l_open_cnt number:=0;
l_miss_cnt number:=0;
l_cpcs_cnt number:=0;
l_pend_cnt number:=0;
l_oh_tot number:=0;
l_wip_tot number:=0;
l_int_tot number:=0;
l_sub_tot number:=0;
l_gl_tot number:=0;
l_var_tot number:=0;
l_var_accts number:=0;
l_shared_accts number:=0;
l_scope_label varchar2(400):='Full Ledger';
l_found boolean:=false;
procedure append_html(
p_txt in varchar2
) is
begin
  if p_txt is not null then
    dbms_lob.writeappend(l_html,length(p_txt),p_txt);
  end if;
end append_html;
begin
  dbms_lob.createtemporary(l_html,true,dbms_lob.call);
  if p_active_run_id is not null then
    for r in (
    select
    rn.run_id,
    rn.status,
    nvl(rn.stage_message,rn.status) stage_message,
    round((cast(systimestamp as date)-cast(rn.captured_at_utc as date))*86400,1) elapsed_sec
    from xxme_inv_recon_run rn
    where
    rn.run_id=p_active_run_id and
    rn.status in ('QUEUED','RUNNING')
    ) loop
      append_html('<div class="inv73-progress-bar" role="status"><strong>Run '||to_char(r.run_id)||' · '||
        apex_escape.html(r.status)||'</strong> · '||apex_escape.html(r.stage_message)||
        ' · '||to_char(r.elapsed_sec,'FM999999990D0')||'s</div>');
    end loop;
  end if;
  if p_run_id is null then
    append_html('<div class="inv73-empty-box"><p>Select a <strong>Ledger</strong> and <strong>Period</strong>, then click <strong>Refresh Snapshot</strong> to capture On-hand, WIP, Intransit, and GL balances.</p></div>');
    return l_html;
  end if;
  for r in (
  select
  rn.ledger_name,
  rn.currency_code,
  rn.period_name,
  to_char(rn.captured_at_utc at time zone 'UTC','YYYY-MM-DD HH24:MI:SS')||' UTC' cap_time,
  rn.captured_by,
  rn.elapsed_seconds,
  rn.capture_mode
  from
  xxme_inv_recon_run rn
  where
  rn.run_id=p_run_id and
  rn.status='COMPLETED'
  ) loop
    l_found:=true;
    l_ledger_name:=r.ledger_name;
    l_currency:=r.currency_code;
    l_period_name:=r.period_name;
    l_captured_at:=r.cap_time;
    l_captured_by:=r.captured_by;
    l_elapsed:=r.elapsed_seconds;
    l_capture_mode:=r.capture_mode;
  end loop;
  if not l_found then
    append_html('<div class="inv73-empty-box"><p>No completed capture exists for the selected Ledger and Period. Click <strong>Refresh Snapshot</strong>.</p></div>');
    return l_html;
  end if;
  -- Scoped org health metrics
  for s in (
  select
  count(*) org_cnt,
  sum(case when st.open_flag='Y' then 1 else 0 end) open_cnt,
  sum(case when st.health_status='MISSING_OH_DATA' or st.oh_null_cost_cnt>0 then 1 else 0 end) miss_cnt,
  sum(case when st.health_status='CPCS_MISMATCH' then 1 else 0 end) cpcs_cnt,
  sum(case when (nvl(st.pending_mmt_cnt,0)+nvl(st.pending_mti_cnt,0)+nvl(st.pending_wcti_cnt,0))>0 then 1 else 0 end) pend_cnt,
  max(st.ou_name) ou_name,
  max(st.org_code||' - '||st.org_name) org_label
  from
  xxme_inv_recon_org_status st
  where
  st.run_id=p_run_id and
  (p_ou_id is null or st.ou_id=p_ou_id) and
  (p_org_id is null or st.org_id=p_org_id)
  ) loop
    l_org_cnt:=nvl(s.org_cnt,0);
    l_open_cnt:=nvl(s.open_cnt,0);
    l_miss_cnt:=nvl(s.miss_cnt,0);
    l_cpcs_cnt:=nvl(s.cpcs_cnt,0);
    l_pend_cnt:=nvl(s.pend_cnt,0);
    if p_org_id is not null and s.org_label is not null then
      l_scope_label:='Org '||s.org_label;
    elsif p_ou_id is not null and s.ou_name is not null then
      l_scope_label:='OU: '||s.ou_name;
    end if;
  end loop;
  -- KPI totals: unfiltered reads full ledger accounts; OU/Org filter matches Account Reconciliation IR scope
  if p_ou_id is null and p_org_id is null then
    for a in (
    select
    nvl(sum(ac.onhand_val),0) oh_tot,
    nvl(sum(ac.wip_val),0) wip_tot,
    nvl(sum(ac.intransit_val),0) int_tot,
    nvl(sum(ac.subledger_total),0) sub_tot,
    nvl(sum(ac.gl_end_bal),0) gl_tot,
    nvl(sum(ac.variance_amt),0) var_tot,
    sum(case when ac.abs_variance>c_tolerance then 1 else 0 end) var_accts,
    sum(case when ac.shared_flag='Y' then 1 else 0 end) shared_accts
    from
    xxme_inv_recon_acct_snap ac
    where
    ac.run_id=p_run_id
    ) loop
      l_oh_tot:=a.oh_tot;
      l_wip_tot:=a.wip_tot;
      l_int_tot:=a.int_tot;
      l_sub_tot:=a.sub_tot;
      l_gl_tot:=a.gl_tot;
      l_var_tot:=a.var_tot;
      l_var_accts:=nvl(a.var_accts,0);
      l_shared_accts:=nvl(a.shared_accts,0);
    end loop;
  else
    for a in (
    select
    nvl(sum(nvl(sc.oh_val,0)),0) oh_tot,
    nvl(sum(nvl(sc.wip_val,0)),0) wip_tot,
    nvl(sum(nvl(sc.int_val,0)),0) int_tot,
    nvl(sum(nvl(sc.oh_val,0)+nvl(sc.wip_val,0)+nvl(sc.int_val,0)),0) sub_tot,
    nvl(sum(ac.gl_end_bal),0) gl_tot,
    nvl(sum(ac.variance_amt),0) var_tot,
    sum(case when ac.abs_variance>c_tolerance then 1 else 0 end) var_accts,
    sum(case when ac.shared_flag='Y' then 1 else 0 end) shared_accts
    from
    xxme_inv_recon_acct_snap ac,
    (
    select
    os.ccid,
    sum(case when os.bucket='ONHAND' then os.val_amount else 0 end) oh_val,
    sum(case when os.bucket='WIP' then os.val_amount else 0 end) wip_val,
    sum(case when os.bucket='INTRANSIT' then os.val_amount else 0 end) int_val
    from
    xxme_inv_recon_org_snap os
    where
    os.run_id=p_run_id and
    (p_ou_id is null or os.ou_id=p_ou_id) and
    (p_org_id is null or os.org_id=p_org_id)
    group by
    os.ccid
    ) sc
    where
    ac.run_id=p_run_id and
    ac.ccid=sc.ccid(+) and
    (
    sc.ccid is not null or
    exists (
    select 1
    from xxme_inv_recon_org_status st
    where
    st.run_id=ac.run_id and
    (p_ou_id is null or st.ou_id=p_ou_id) and
    (p_org_id is null or st.org_id=p_org_id) and
    instr(', '||ac.owner_org_codes||', ',', '||st.org_code||', ')>0
    )
    )
    ) loop
      l_oh_tot:=a.oh_tot;
      l_wip_tot:=a.wip_tot;
      l_int_tot:=a.int_tot;
      l_sub_tot:=a.sub_tot;
      l_gl_tot:=a.gl_tot;
      l_var_tot:=a.var_tot;
      l_var_accts:=nvl(a.var_accts,0);
      l_shared_accts:=nvl(a.shared_accts,0);
    end loop;
  end if;
  append_html('<div class="inv73-health-bar">');
  append_html('<div class="inv73-health-meta"><strong>'||apex_escape.html(l_ledger_name)||' ('||apex_escape.html(l_currency)||') · '||apex_escape.html(l_period_name)||'</strong>');
  append_html(' <span>Scope: '||apex_escape.html(l_scope_label)||' ('||l_org_cnt||' orgs)</span>');
  append_html(' <span>Captured '||apex_escape.html(l_captured_at)||' by '||apex_escape.html(l_captured_by)||case when l_elapsed is not null then ' · '||to_char(l_elapsed,'FM990D00')||'s' end||'</span></div>');
  append_html('<div class="inv73-health-pills">');
  l_capture_label:=case l_capture_mode
    when 'LIVE_EBS' then 'Live EBS (Provisional)'
    when 'HYBRID' then 'Hybrid (BOLINF + Live EBS)'
    when 'BOLINF' then 'Closed Period (BOLINF)'
  end;
  if l_capture_label is not null then
    append_html('<span class="inv73-pill inv73-pill--info">'||l_capture_label||'</span>');
  end if;
  if l_open_cnt>0 then
    append_html('<span class="inv73-pill inv73-pill--warn">'||l_open_cnt||' Open Period Org(s) — Provisional</span>');
  end if;
  if l_miss_cnt>0 then
    append_html('<span class="inv73-pill inv73-pill--bad">'||l_miss_cnt||' Missing/Null On-hand Org(s)</span>');
  end if;
  if l_cpcs_cnt>0 then
    append_html('<span class="inv73-pill inv73-pill--warn">'||l_cpcs_cnt||' TREX vs TMS Period Close Diff Org(s)</span>');
  end if;
  if l_pend_cnt>0 then
    append_html('<span class="inv73-pill inv73-pill--info">'||l_pend_cnt||' Org(s) w/ Pending Txns</span>');
  end if;
  if (p_ou_id is not null or p_org_id is not null) and l_shared_accts>0 then
    append_html('<span class="inv73-pill inv73-pill--info">'||l_shared_accts||' Shared Account(s) — GL shown at full account level</span>');
  end if;
  if l_open_cnt=0 and l_miss_cnt=0 and l_cpcs_cnt=0 then
    append_html('<span class="inv73-pill inv73-pill--good">All Scoped Orgs Closed &amp; Tied to TMS Period Close</span>');
  end if;
  append_html('</div></div>');
  append_html('<div class="inv73-kpis">');
  append_html('<div class="inv73-kpi"><div class="inv73-kpi-label">On-hand Valuation</div><div class="inv73-kpi-value">'||apex_escape.html(fmt_amt(l_oh_tot,l_currency))||'</div><div class="inv73-kpi-sub">Asset subinventories</div></div>');
  append_html('<div class="inv73-kpi"><div class="inv73-kpi-label">WIP Valuation</div><div class="inv73-kpi-value">'||apex_escape.html(fmt_amt(l_wip_tot,l_currency))||'</div><div class="inv73-kpi-sub">Cumulative thru period end</div></div>');
  append_html('<div class="inv73-kpi"><div class="inv73-kpi-label">Intransit Valuation</div><div class="inv73-kpi-value">'||apex_escape.html(fmt_amt(l_int_tot,l_currency))||'</div><div class="inv73-kpi-sub">Owning-org interorg mapped</div></div>');
  append_html('<div class="inv73-kpi"><div class="inv73-kpi-label">Subledger vs GL</div><div class="inv73-kpi-value">'||apex_escape.html(fmt_amt(l_sub_tot,l_currency))||'</div><div class="inv73-kpi-sub">Touched GL End: '||apex_escape.html(fmt_amt(l_gl_tot,l_currency))||'</div></div>');
  append_html('<div class="inv73-kpi"><div class="inv73-kpi-label">Net Account Variance</div><div class="inv73-kpi-value '||case when abs(l_var_tot)>c_tolerance then 'inv73-text-warn' else 'inv73-text-good' end||'">'||apex_escape.html(fmt_amt(l_var_tot,l_currency))||'</div><div class="inv73-kpi-sub">'||l_var_accts||' account(s) &gt; $1.00</div></div>');
  append_html('</div>');
  return l_html;
end render_status_and_kpis_html;
function render_selected_account_html(
p_run_id in number,
p_ccid in number,
p_org_id in number default null
) return clob is
l_html clob;
l_found boolean:=false;
procedure append_html(
p_txt in varchar2
) is
begin
  if p_txt is not null then
    dbms_lob.writeappend(l_html,length(p_txt),p_txt);
  end if;
end append_html;
begin
  dbms_lob.createtemporary(l_html,true,dbms_lob.call);
  if p_run_id is null or p_ccid is null then
    append_html('<div class="inv73-drill-empty">Select any Account in <strong>Account Reconciliation</strong> above to inspect Org/Subinventory breakdown, GL &amp; SLA Variance Bridge, and Org Close &amp; Data Health.</div>');
    return l_html;
  end if;
  for r in (
  select
  rn.currency_code,
  a.account_concat,
  a.bucket_types,
  a.onhand_val,
  a.wip_val,
  a.intransit_val,
  a.subledger_total,
  a.gl_end_bal,
  a.variance_amt,
  a.primary_driver,
  a.shared_flag,
  a.owner_org_codes
  from
  xxme_inv_recon_run rn,
  xxme_inv_recon_acct_snap a
  where
  rn.run_id=p_run_id and
  rn.run_id=a.run_id and
  a.ccid=p_ccid
  ) loop
    l_found:=true;
    append_html('<div class="inv73-drill-bar">');
    append_html('<div><strong>Selected Account:</strong> <code class="inv73-acct-code">'||apex_escape.html(r.account_concat)||'</code>');
    if r.shared_flag='Y' then
      append_html(' <span class="inv73-pill inv73-pill--info">Shared Orgs: '||apex_escape.html(r.owner_org_codes)||'</span>');
    end if;
    if p_org_id is not null then
      append_html(' <span class="inv73-pill inv73-pill--info">Filtered Org ID: '||to_char(trunc(p_org_id))||'</span>');
    end if;
    append_html('</div>');
    append_html('<div class="inv73-drill-nums">');
    append_html('<span>OH: <strong>'||apex_escape.html(fmt_amt(r.onhand_val,r.currency_code))||'</strong></span>');
    append_html('<span>WIP: <strong>'||apex_escape.html(fmt_amt(r.wip_val,r.currency_code))||'</strong></span>');
    append_html('<span>Intransit: <strong>'||apex_escape.html(fmt_amt(r.intransit_val,r.currency_code))||'</strong></span>');
    append_html('<span>GL End: <strong>'||apex_escape.html(fmt_amt(r.gl_end_bal,r.currency_code))||'</strong></span>');
    append_html('<span>Variance: <strong class="'||case when abs(r.variance_amt)>c_tolerance then 'inv73-text-warn' else 'inv73-text-good' end||'">'||apex_escape.html(fmt_amt(r.variance_amt,r.currency_code))||'</strong></span>');
    append_html('<span>Driver: <strong>'||apex_escape.html(r.primary_driver)||'</strong></span>');
    append_html('</div></div>');
  end loop;
  if not l_found then
    append_html('<div class="inv73-drill-empty">Selected account is not present in the active capture.</div>');
  end if;
  return l_html;
end render_selected_account_html;
end xxme_inv_recon_pkg_v2;
/
show errors package body xxme_inv_recon_pkg_v2

set define off
whenever sqlerror exit sql.sqlcode rollback
set serveroutput on size unlimited

prompt === 1. Verify the package and tables ===

select ue.name,
       ue.type,
       ue.line,
       ue.position,
       ue.text
from user_errors ue
where
ue.name='XXME_INV_RECON_PKG' and
ue.attribute='ERROR'
order by ue.type,ue.sequence;

declare
l_count pls_integer;
begin
  select count(*) into l_count
  from user_errors ue
  where
  ue.name='XXME_INV_RECON_PKG' and
  ue.attribute='ERROR';

  if l_count<>0 then
    raise_application_error(-20901,'XXME_INV_RECON_PKG has '||l_count||' compilation error(s).');
  end if;

  select count(*) into l_count
  from user_objects uo
  where
  uo.object_name='XXME_INV_RECON_PKG' and
  uo.object_type in ('PACKAGE','PACKAGE BODY') and
  uo.status='VALID';

  if l_count<>2 then
    raise_application_error(-20902,'Expected a valid XXME_INV_RECON_PKG specification and body.');
  end if;

  select count(*) into l_count
  from user_tables ut
  where ut.table_name in (
    'XXME_INV_RECON_RUN',
    'XXME_INV_RECON_ORG_STATUS',
    'XXME_INV_RECON_ACCT_SNAP',
    'XXME_INV_RECON_ORG_SNAP',
    'XXME_INV_RECON_GL_BRIDGE',
    'XXME_INV_RECON_DTL_SNAP'
  );

  if l_count<>6 then
    raise_application_error(-20903,'Expected six XXME_INV_RECON tables, found '||l_count||'.');
  end if;

  select count(*) into l_count
  from user_tab_columns utc
  where (utc.table_name,utc.column_name,utc.data_type,utc.char_length) in (
    ('XXME_INV_RECON_RUN','CAPTURE_MODE','VARCHAR2',20),
    ('XXME_INV_RECON_RUN','STAGE_MESSAGE','VARCHAR2',400),
    ('XXME_INV_RECON_ORG_STATUS','SOURCE_MODE','VARCHAR2',20)
  );

  if l_count<>3 then
    raise_application_error(-20904,'Expected CAPTURE_MODE, STAGE_MESSAGE, and SOURCE_MODE with their declared types.');
  end if;
  dbms_output.put_line('Package specification and body are valid with zero errors. Six tables and all three columns exist.');
end;
/

prompt === 2 and 3. Verify closed OCT-2026 and live NOV-2026 captures across all three ledgers ===

declare
l_ledgers sys.odcinumberlist:=sys.odcinumberlist(5001,10001,1003);

procedure assert_check(p_passed in boolean,p_message in varchar2) is
begin
  if p_passed is null or not p_passed then
    raise_application_error(-20905,p_message);
  end if;
end assert_check;

procedure verify_capture(p_ledger_id in number,p_period_name in varchar2,p_mode in varchar2) is
l_scope varchar2(100):='Ledger '||p_ledger_id||', '||p_period_name;
l_run_id number;
l_run xxme_inv_recon_run%rowtype;
l_active_orgs number;
l_bad_orgs number;
l_account_count number;
l_onhand number;
l_wip number;
l_intransit number;
l_subledger number;
l_gl number;
l_variance number;
l_cpcs_org_id number;
l_cpcs_health varchar2(30);
l_cpcs_total number;
l_cpcs_diff number;
l_closed_value number;
l_json varchar2(4000);
l_status json_object_t;
l_html clob;
l_mode_label varchar2(50);
begin
  xxme_inv_recon_pkg.run_reconciliation(
  p_ledger_id=>p_ledger_id,
  p_period_name=>p_period_name,
  p_run_id=>l_run_id
  );

  select xirr.* into l_run
  from xxme_inv_recon_run xirr
  where xirr.run_id=l_run_id;

  assert_check(l_run.ledger_id=p_ledger_id and l_run.period_name=p_period_name,l_scope||' run scope differs.');
  assert_check(l_run.status='COMPLETED',
               l_scope||' run '||l_run_id||' has status '||l_run.status||'. '||substr(l_run.error_message,1,300));
  assert_check(l_run.capture_mode=p_mode,l_scope||' expected '||p_mode||', found '||l_run.capture_mode||'.');
  assert_check(l_run.elapsed_seconds>=0,l_scope||' expected a recorded elapsed time.');

  select count(*),
         count(case
           when nvl(xiros.source_mode,'MISSING')<>p_mode then 1
           when p_mode='LIVE_EBS' and
                (nvl(xiros.health_status,'MISSING')<>'OPEN_PERIOD' or xiros.cpcs_total_value is not null) then 1
         end)
  into l_active_orgs,l_bad_orgs
  from xxme_inv_recon_org_status xiros
  where
  xiros.run_id=l_run_id and
  xiros.acct_period_id is not null;

  assert_check(l_active_orgs>0 and l_bad_orgs=0,l_scope||' org source or open-period health is inconsistent.');

  select count(*),
         sum(xirac.onhand_val),
         sum(xirac.wip_val),
         sum(xirac.intransit_val),
         sum(xirac.subledger_total),
         sum(xirac.gl_end_bal),
         sum(xirac.variance_amt)
  into l_account_count,l_onhand,l_wip,l_intransit,l_subledger,l_gl,l_variance
  from xxme_inv_recon_acct_snap xirac
  where xirac.run_id=l_run_id;

  assert_check(l_account_count>0,l_scope||' captured no reconciliation accounts.');
  assert_check(round(l_subledger-l_onhand-l_wip-l_intransit,2)=0 and
               round(l_variance-l_subledger+l_gl,2)=0,l_scope||' account totals do not balance.');
  dbms_output.put_line(l_scope||' ('||l_run.currency_code||'), run '||l_run_id||', '||l_run.capture_mode||
                       ', elapsed '||l_run.elapsed_seconds||'s, accounts '||l_account_count||', active orgs '||l_active_orgs);
  dbms_output.put_line('  On-hand '||round(l_onhand,2)||', WIP '||round(l_wip,2)||', Intransit '||round(l_intransit,2)||
                       ', Subledger '||round(l_subledger,2)||', GL ending '||round(l_gl,2)||', Variance '||round(l_variance,2));

  if p_mode='BOLINF' and p_ledger_id=5001 then
    select xiros.org_id,xiros.health_status,xiros.cpcs_total_value,xiros.trex_vs_cpcs_diff,
           xiros.oh_value+xiros.intst_value
    into l_cpcs_org_id,l_cpcs_health,l_cpcs_total,l_cpcs_diff,l_closed_value
    from xxme_inv_recon_org_status xiros
    where
    xiros.run_id=l_run_id and
    xiros.org_code='326';

    assert_check(l_cpcs_health='CPCS_MISMATCH' and
                 abs(l_cpcs_diff)>xxme_inv_recon_pkg.c_tolerance and
                 round(l_closed_value-l_cpcs_total-l_cpcs_diff,2)=0,
                 l_scope||' org 326 CPCS variance or health status differs from the expected cross-check.');
    dbms_output.put_line('  Org 326 (ID '||l_cpcs_org_id||') CPCS '||round(l_cpcs_total,2)||
                         ', TREX vs CPCS '||round(l_cpcs_diff,2)||' (historical reference 25,985.00), '||l_cpcs_health);
  elsif p_mode='LIVE_EBS' then
    assert_check(l_onhand<>0 and l_wip<>0 and l_intransit<>0 and l_gl<>0,
                 l_scope||' expected nonzero On-hand, WIP, Intransit, and GL ending totals.');

    l_json:=xxme_inv_recon_pkg.get_run_status_json(p_run_id=>l_run_id);
    l_status:=json_object_t.parse(l_json);
    assert_check(l_status.get_number('runId')=l_run_id and
                 l_status.get_string('status')='COMPLETED' and
                 l_status.get_string('stage')=nvl(l_run.stage_message,l_run.status) and
                 l_status.get_string('captureMode')=p_mode and
                 l_status.get_number('elapsedSec')=l_run.elapsed_seconds,
                 l_scope||' polling JSON differs from the completed snapshot.');
    dbms_output.put_line('  Polling JSON '||l_json);
  end if;

  l_mode_label:=case p_mode
    when 'BOLINF' then 'Closed Period (BOLINF)'
    when 'LIVE_EBS' then 'Live EBS (Provisional)'
  end;
  l_html:=xxme_inv_recon_pkg.render_status_and_kpis_html(p_run_id=>l_run_id,p_active_run_id=>null);
  assert_check(dbms_lob.instr(l_html,'class="inv73-health-pills"')>0 and dbms_lob.instr(l_html,l_mode_label)>0,
               l_scope||' renderer output is missing the capture mode pill.');
  if dbms_lob.istemporary(l_html)=1 then
    dbms_lob.freetemporary(l_html);
  end if;
  dbms_output.put_line('  HTML mode pill '||l_mode_label);
end verify_capture;
begin
  for i in 1..l_ledgers.count loop
    verify_capture(l_ledgers(i),'OCT-2026','BOLINF');
  end loop;
  for i in 1..l_ledgers.count loop
    verify_capture(l_ledgers(i),'NOV-2026','LIVE_EBS');
  end loop;
end;
/

prompt === 4. Verify active-run polling, stale cleanup, and scoped retention ===

declare
procedure verify_retention is
pragma autonomous_transaction;
l_ledger_id constant number:=5001;
l_period_name varchar2(30):='VERIFY-'||substr(rawtohex(sys_guid()),1,23);
l_expected_keep constant pls_integer:=5;
l_oldest_completed number;
l_first_retained number;
l_completed_count number;
l_recent_failed_count number;
l_old_failed_count number;
l_active_count number;
l_timed_out_count number;
l_active_run_id number;
l_html clob;
l_status json_object_t;

procedure cleanup is
begin
  delete from xxme_inv_recon_run xirr
  where
  xirr.ledger_id=l_ledger_id and
  xirr.period_name=l_period_name;
  commit;
end cleanup;
begin
  insert into xxme_inv_recon_run xirr (ledger_id,period_name,status,captured_at_utc,stage_message)
  select l_ledger_id,l_period_name,
         case
           when f.fixture_no<=l_expected_keep+1 then 'COMPLETED'
           when f.fixture_no=l_expected_keep+4 then 'QUEUED'
           when f.fixture_no=l_expected_keep+5 then 'RUNNING'
           else 'FAILED'
         end,
         systimestamp-numtodsinterval(
           case
             when f.fixture_no=l_expected_keep+2 then 8*24*60
             when f.fixture_no=l_expected_keep+5 then 31
             else 0
           end,'MINUTE'
         ),
         case when f.fixture_no=l_expected_keep+4 then 'Queued for background capture...' end
  from (select level fixture_no from dual connect by level<=l_expected_keep+5) f;

  select min(xirr.run_id) into l_oldest_completed
  from xxme_inv_recon_run xirr
  where
  xirr.ledger_id=l_ledger_id and
  xirr.period_name=l_period_name and
  xirr.status='COMPLETED';
  commit;

  l_active_run_id:=xxme_inv_recon_pkg.get_active_run_id(p_ledger_id=>l_ledger_id,p_period_name=>l_period_name);
  if l_active_run_id is null then
    raise_application_error(-20907,'Expected the queued verification run to be visible.');
  end if;

  l_status:=json_object_t.parse(xxme_inv_recon_pkg.get_run_status_json(p_run_id=>l_active_run_id));
  if nvl(l_status.get_string('status'),'MISSING')<>'QUEUED' or
     nvl(l_status.get_string('stage'),'MISSING')<>'Queued for background capture...' or
     nvl(l_status.get_number('elapsedSec'),-1)<0 then
    raise_application_error(-20907,'Unexpected active-run polling output.');
  end if;

  l_html:=xxme_inv_recon_pkg.render_status_and_kpis_html(p_run_id=>null,p_active_run_id=>l_active_run_id);
  if nvl(dbms_lob.instr(l_html,'class="inv73-progress-bar"'),0)=0 or
     nvl(dbms_lob.instr(l_html,'Queued for background capture...'),0)=0 then
    raise_application_error(-20907,'Expected queued progress in the renderer before the first completed snapshot.');
  end if;
  if dbms_lob.istemporary(l_html)=1 then
    dbms_lob.freetemporary(l_html);
  end if;

  xxme_inv_recon_pkg.prune_old_runs(p_ledger_id=>l_ledger_id,p_period_name=>l_period_name);

  select count(case when xirr.status='COMPLETED' then 1 end),
         min(case when xirr.status='COMPLETED' then xirr.run_id end),
         count(case when xirr.status='FAILED' and xirr.captured_at_utc>=systimestamp-interval '7' day then 1 end),
         count(case when xirr.status='FAILED' and xirr.captured_at_utc<systimestamp-interval '7' day then 1 end),
         count(case when xirr.status='QUEUED' then 1 end),
         count(case
           when xirr.status='FAILED' and
                xirr.stage_message='Timed out' and
                xirr.error_message='Run timed out after 30 minutes' then 1
         end)
  into l_completed_count,l_first_retained,l_recent_failed_count,l_old_failed_count,l_active_count,l_timed_out_count
  from xxme_inv_recon_run xirr
  where
  xirr.ledger_id=l_ledger_id and
  xirr.period_name=l_period_name;

  if l_completed_count<>l_expected_keep or l_first_retained<=l_oldest_completed or
     l_recent_failed_count<>2 or l_old_failed_count<>0 or l_active_count<>1 or l_timed_out_count<>1 then
    raise_application_error(-20906,'Stale-run cleanup or scoped retention failed.');
  end if;

  cleanup;
  dbms_output.put_line('Verified queued polling and timeout. Retention kept the newest five completed runs, recent failures, and the queued run. Fixtures removed.');
exception
  when others then
    rollback;
    cleanup;
    raise;
end verify_retention;
begin
  verify_retention;
end;
/

whenever sqlerror continue

rem ===========================================================================================
rem 08_compare_recon_runs.sql  -  READ-ONLY. Compares two XXME_INV_RECON runs of the same
rem ledger/period (normally the latest V1 run vs a V2 manual run).
rem Usage (SQLcl, GL_ACCOUNTS on APEXQ_AWS):  @08_compare_recon_runs.sql <old_run_id> <new_run_id>
rem Surrogate keys (SNAP_LINE_ID, BRIDGE_ID, DTL_ID) and RUN_ID are excluded. Numbers rounded to 2 dp.
rem Every "only_in_*" count = 0 means the two runs hold identical snapshot content.
rem DTL_SNAP is filled only by load_bucket_detail (dormant), so it is not compared.
rem ===========================================================================================
set pages 200 lines 250
set feedback off
set verify off
define r_old=&1
define r_new=&2
col ledger_id format 99999
col capture_mode format a10
col period_name format a10
col status format a10

prompt === Run headers
select run_id,ledger_id,period_name,status,capture_mode,org_count,open_org_count,missing_oh_org_count,cpcs_diff_org_count,
       elapsed_seconds,to_char(captured_at_utc,'YYYY-MM-DD HH24:MI:SS') captured_utc
from xxme_inv_recon_run where run_id in (&r_old,&r_new) order by run_id;

prompt === Row counts per table (old / new)
select 'ORG_STATUS' tab,(select count(*) from xxme_inv_recon_org_status where run_id=&r_old) old_rows,(select count(*) from xxme_inv_recon_org_status where run_id=&r_new) new_rows from dual union all
select 'ORG_SNAP',(select count(*) from xxme_inv_recon_org_snap where run_id=&r_old),(select count(*) from xxme_inv_recon_org_snap where run_id=&r_new) from dual union all
select 'ACCT_SNAP',(select count(*) from xxme_inv_recon_acct_snap where run_id=&r_old),(select count(*) from xxme_inv_recon_acct_snap where run_id=&r_new) from dual union all
select 'GL_BRIDGE',(select count(*) from xxme_inv_recon_gl_bridge where run_id=&r_old),(select count(*) from xxme_inv_recon_gl_bridge where run_id=&r_new) from dual;

prompt === Content differences (rows only in old / only in new). All zeros = identical.
with
os_o as (select org_id,org_code,org_name,ou_id,ou_name,acct_period_id,open_flag,summarized_flag,oh_row_cnt,oh_null_cost_cnt,round(oh_value,2) oh_value,
  round(expense_sub_value,2) expense_sub_value,intst_row_cnt,round(intst_value,2) intst_value,round(wip_value,2) wip_value,round(cpcs_oh_value,2) cpcs_oh_value,
  round(cpcs_intst_value,2) cpcs_intst_value,round(cpcs_total_value,2) cpcs_total_value,round(trex_vs_cpcs_diff,2) trex_vs_cpcs_diff,pending_mmt_cnt,pending_mti_cnt,
  pending_wcti_cnt,health_status,health_notes,source_mode from xxme_inv_recon_org_status where run_id=&r_old),
os_n as (select org_id,org_code,org_name,ou_id,ou_name,acct_period_id,open_flag,summarized_flag,oh_row_cnt,oh_null_cost_cnt,round(oh_value,2) oh_value,
  round(expense_sub_value,2) expense_sub_value,intst_row_cnt,round(intst_value,2) intst_value,round(wip_value,2) wip_value,round(cpcs_oh_value,2) cpcs_oh_value,
  round(cpcs_intst_value,2) cpcs_intst_value,round(cpcs_total_value,2) cpcs_total_value,round(trex_vs_cpcs_diff,2) trex_vs_cpcs_diff,pending_mmt_cnt,pending_mti_cnt,
  pending_wcti_cnt,health_status,health_notes,source_mode from xxme_inv_recon_org_status where run_id=&r_new),
sn_o as (select ccid,account_concat,ou_id,ou_name,org_id,org_code,org_name,bucket,subinventory_code,round(val_amount,2) val_amount,source_row_cnt
  from xxme_inv_recon_org_snap where run_id=&r_old),
sn_n as (select ccid,account_concat,ou_id,ou_name,org_id,org_code,org_name,bucket,subinventory_code,round(val_amount,2) val_amount,source_row_cnt
  from xxme_inv_recon_org_snap where run_id=&r_new),
ac_o as (select ccid,account_concat,company_seg,location_seg,natural_acct,sub_acct,product_line,bucket_types,round(onhand_val,2) onhand_val,round(wip_val,2) wip_val,
  round(intransit_val,2) intransit_val,round(subledger_total,2) subledger_total,round(gl_begin_bal,2) gl_begin_bal,round(gl_period_net,2) gl_period_net,round(gl_end_bal,2) gl_end_bal,
  round(variance_amt,2) variance_amt,round(abs_variance,2) abs_variance,round(gl_cm_posted_net,2) gl_cm_posted_net,round(gl_cm_unposted_net,2) gl_cm_unposted_net,
  round(gl_other_src_net,2) gl_other_src_net,round(sla_untransferred_net,2) sla_untransferred_net,owner_org_count,owner_org_codes,shared_flag,provisional_flag,recon_status,primary_driver
  from xxme_inv_recon_acct_snap where run_id=&r_old),
ac_n as (select ccid,account_concat,company_seg,location_seg,natural_acct,sub_acct,product_line,bucket_types,round(onhand_val,2) onhand_val,round(wip_val,2) wip_val,
  round(intransit_val,2) intransit_val,round(subledger_total,2) subledger_total,round(gl_begin_bal,2) gl_begin_bal,round(gl_period_net,2) gl_period_net,round(gl_end_bal,2) gl_end_bal,
  round(variance_amt,2) variance_amt,round(abs_variance,2) abs_variance,round(gl_cm_posted_net,2) gl_cm_posted_net,round(gl_cm_unposted_net,2) gl_cm_unposted_net,
  round(gl_other_src_net,2) gl_other_src_net,round(sla_untransferred_net,2) sla_untransferred_net,owner_org_count,owner_org_codes,shared_flag,provisional_flag,recon_status,primary_driver
  from xxme_inv_recon_acct_snap where run_id=&r_new),
gb_o as (select ccid,account_concat,source_layer,je_source,je_category,entry_status,round(net_amount,2) net_amount,line_count from xxme_inv_recon_gl_bridge where run_id=&r_old),
gb_n as (select ccid,account_concat,source_layer,je_source,je_category,entry_status,round(net_amount,2) net_amount,line_count from xxme_inv_recon_gl_bridge where run_id=&r_new)
select 'ORG_STATUS' tab,(select count(*) from (select * from os_o minus select * from os_n)) only_in_old,(select count(*) from (select * from os_n minus select * from os_o)) only_in_new from dual union all
select 'ORG_SNAP',(select count(*) from (select * from sn_o minus select * from sn_n)),(select count(*) from (select * from sn_n minus select * from sn_o)) from dual union all
select 'ACCT_SNAP',(select count(*) from (select * from ac_o minus select * from ac_n)),(select count(*) from (select * from ac_n minus select * from ac_o)) from dual union all
select 'GL_BRIDGE',(select count(*) from (select * from gb_o minus select * from gb_n)),(select count(*) from (select * from gb_n minus select * from gb_o)) from dual;

prompt === ORG_STATUS orgs whose values differ (old vs new), first 30
select o.org_code,o.oh_value old_oh,n.oh_value new_oh,o.wip_value old_wip,n.wip_value new_wip,o.intst_value old_intst,n.intst_value new_intst,
       o.pending_mmt_cnt old_mmt,n.pending_mmt_cnt new_mmt,o.pending_wcti_cnt old_wcti,n.pending_wcti_cnt new_wcti,o.health_status old_health,n.health_status new_health
from xxme_inv_recon_org_status o,xxme_inv_recon_org_status n
where o.run_id=&r_old and n.run_id=&r_new and o.org_id=n.org_id and
  (decode(round(o.oh_value,2),round(n.oh_value,2),0,1)+decode(round(o.wip_value,2),round(n.wip_value,2),0,1)+decode(round(o.intst_value,2),round(n.intst_value,2),0,1)+
   decode(o.pending_mmt_cnt,n.pending_mmt_cnt,0,1)+decode(o.pending_mti_cnt,n.pending_mti_cnt,0,1)+decode(o.pending_wcti_cnt,n.pending_wcti_cnt,0,1)+
   decode(round(o.cpcs_total_value,2),round(n.cpcs_total_value,2),0,1)+decode(o.health_status,n.health_status,0,1))>0
order by o.org_code fetch first 30 rows only;

prompt === ACCT_SNAP totals (old / new)
select run_id,count(*) accts,round(sum(onhand_val),2) onhand,round(sum(wip_val),2) wip,round(sum(intransit_val),2) intransit,
       round(sum(gl_end_bal),2) gl_end,round(sum(variance_amt),2) variance
from xxme_inv_recon_acct_snap where run_id in (&r_old,&r_new) group by run_id order by run_id;
undefine 1 2 r_old r_new

rem ===========================================================================================
rem 06_inv_recon_job_bench.sql  -  READ-ONLY bench: XXME_INV_RECON_PKG (baseline) vs
rem                                 XXME_INV_RECON_PKG_V2 (candidate) remote extracts
rem
rem Usage (SQLcl / SQL*Plus, connection APEXQ_AWS, schema GL_ACCOUNTS):
rem   @06_inv_recon_job_bench.sql 1003 NOV-2026
rem   @06_inv_recon_job_bench.sql 5001 DEC-2026
rem   arg 1 = ledger id (1003 / 5001 / 10001), arg 2 = period name MON-YYYY
rem
rem What it does (no DML, no DDL, no commits, nothing is written anywhere):
rem   Section 1 replays the remote reads of execute_run_core for one ledger/period four times in
rem   one session: B1, C1, B2, C2.
rem     B = baseline: today's statement texts (verbatim from XXME_INV_RECON_PKG), fetched one row
rem         per FETCH exactly like the package's ref-cursor loops (1 network round trip per row).
rem     C = candidate: XXME_INV_RECON_PKG_V2 statement texts, array-fetched (1000 rows per trip)
rem         like V2's BULK COLLECT ... LIMIT 1000.
rem   The same in-memory bookkeeping the package does (snapshot CCIDs, GL-only residual CCIDs,
rem   500-CCID chunks for GL balances / JE / XLA) decides what the later statements read, so
rem   the downstream statements are also compared.
rem   Per step it prints seconds, rows, the sum of all numeric columns and an order-independent
rem   row hash (sum of dbms_utility.get_hash_value over every column, numerics rounded to 6 dp).
rem   PARITY: C1 must equal B1 and C2 must equal B2 (rows + hash). For an open period the live
rem   MOQD/MTL_SUPPLY data can move between runs: compare "B1=B2" to see live drift.
rem   Section 2 is a standalone SQL checksum (count, sums, sum(ora_hash(...))) of the two
rem   rewritten statements, baseline vs candidate, for the same ledger/period.
rem ===========================================================================================
set serveroutput on size unlimited
set feedback off verify off define on linesize 260 trimspool on pagesize 200
prompt
prompt ==== Section 1: B1 / C1 / B2 / C2 timings and parity ====
declare
  g_ledger number:=to_number(regexp_substr('&1','[0-9]+'));
  g_period varchar2(30):=upper(trim(replace('&2','''')));
  type t_stat is record(ms number,rws number,nsum number,h number,calls number);
  type t_stats is table of t_stat index by varchar2(60);
  st t_stats;
  l_steps sys.odcivarchar2list:=sys.odcivarchar2list();
  l_runs sys.odcivarchar2list:=sys.odcivarchar2list('B1','C1','B2','C2');
  procedure add_stat(p_run varchar2,p_step varchar2,p_ms number,p_rows number,p_nsum number,p_h number,p_calls number) is
    k varchar2(60):=p_run||'|'||p_step;
    l_new boolean:=true;
  begin
    if not st.exists(k) then
      st(k).ms:=0; st(k).rws:=0; st(k).nsum:=0; st(k).h:=0; st(k).calls:=0;
      for i in 1..l_steps.count loop
        if l_steps(i)=p_step then l_new:=false; end if;
      end loop;
      if l_new then
        l_steps.extend;
        l_steps(l_steps.count):=p_step;
      end if;
    end if;
    st(k).ms:=st(k).ms+p_ms;
    st(k).rws:=st(k).rws+p_rows;
    st(k).nsum:=st(k).nsum+p_nsum;
    st(k).h:=st(k).h+p_h;
    st(k).calls:=st(k).calls+p_calls;
  end add_stat;
  function g(p_run varchar2,p_step varchar2) return t_stat is
    l t_stat;
  begin
    if st.exists(p_run||'|'||p_step) then
      return st(p_run||'|'||p_step);
    end if;
    l.ms:=null; l.rws:=null; l.nsum:=null; l.h:=null; l.calls:=null;
    return l;
  end g;
  function same(p_a varchar2,p_b varchar2,p_step varchar2) return varchar2 is
    a t_stat:=g(p_a,p_step);
    b t_stat:=g(p_b,p_step);
  begin
    if a.rws is null and b.rws is null then return 'n/a'; end if;
    if nvl(a.rws,-1)=nvl(b.rws,-2) and nvl(a.h,-1)=nvl(b.h,-2) and round(nvl(a.nsum,0),6)=round(nvl(b.nsum,0),6) then
      return 'MATCH';
    end if;
    return 'DIFF';
  end same;
  procedure run_capture(p_mode varchar2,p_run varchar2) is
    p_ledger_id number:=g_ledger;
    l_period_name varchar2(30):=g_period;
    l_ledger_name varchar2(100);
    l_coa_id number;
    l_currency varchar2(15);
    l_start_date date;
    l_end_date date;
    l_end_excl date;
    l_org_id_list varchar2(32767);
    l_closed_org_ids varchar2(32767);
    l_closed_per_ids varchar2(32767);
    l_open_org_ids varchar2(32767);
    l_sql varchar2(32767);
    l_chunk varchar2(32767);
    l_pos pls_integer;
    l_end pls_integer;
    type t_num_tab is table of number;
    type t_map is table of number index by pls_integer;
    l_ccid_list t_num_tab:=t_num_tab();
    l_active t_num_tab:=t_num_tab();
    m_seen t_map;
    m_sub t_map;
    m_gl_end t_map;
    m_gl_net t_map;
    m_ins t_map;
    t_all pls_integer:=dbms_utility.get_time;
    t0 pls_integer;
    procedure reg(p_ccid number) is
    begin
      if p_ccid is not null and not m_seen.exists(p_ccid) then
        m_seen(p_ccid):=1;
        if p_ccid>0 then
          l_ccid_list.extend;
          l_ccid_list(l_ccid_list.count):=p_ccid;
        end if;
      end if;
    end reg;
    procedure snap(p_ccid number,p_val number) is
    begin
      m_sub(p_ccid):=case when m_sub.exists(p_ccid) then m_sub(p_ccid) else 0 end+nvl(p_val,0);
      reg(p_ccid);
    end snap;
    procedure append_id(p_list in out varchar2,p_id in number) is
    begin
      p_list:=p_list||case when p_list is not null then ',' end||to_char(trunc(p_id));
    end append_id;
    function build_chunk(p_tab t_num_tab,p_from pls_integer,p_to pls_integer) return varchar2 is
      l_res varchar2(32767);
    begin
      for i in p_from..p_to loop
        l_res:=l_res||case when l_res is not null then ',' end||to_char(trunc(p_tab(i)));
      end loop;
      return l_res;
    end build_chunk;
    -- B: one row per fetch (as the package's FETCH l_cur INTO loops); C: 1000-row array fetch.
    procedure run_q(p_step varchar2,p_kind varchar2,p_sql varchar2) is
      c integer;
      n integer;
      d dbms_sql.desc_tab2;
      nc integer;
      v varchar2(4000);
      vals sys.odcivarchar2list;
      type t_cols is table of dbms_sql.varchar2_table index by pls_integer;
      l_cols t_cols;
      l_empty dbms_sql.varchar2_table;
      k pls_integer;
      l_t0 pls_integer:=dbms_utility.get_time;
      procedure process_row is
        rs varchar2(32767);
        l_nsum number:=0;
      begin
        for i in 1..nc loop
          rs:=rs||'|'||case when d(i).col_type=2 and vals(i) is not null then to_char(round(to_number(vals(i)),6)) else vals(i) end;
          if d(i).col_type=2 then
            l_nsum:=l_nsum+nvl(to_number(vals(i)),0);
          end if;
        end loop;
        add_stat(p_run,p_step,0,1,l_nsum,dbms_utility.get_hash_value(rs,0,1073741824),0);
        if p_kind='OH' then
          if abs(nvl(to_number(vals(7)),0))>0.0001 or to_number(vals(6))>0 then
            snap(to_number(vals(2)),to_number(vals(7)));
          end if;
        elsif p_kind='WIP' then
          snap(to_number(vals(2)),to_number(vals(5)));
        elsif p_kind='INT' then
          if abs(nvl(to_number(vals(6)),0))>0.0001 then
            snap(to_number(vals(2)),to_number(vals(6)));
          end if;
        elsif p_kind='CFG' then
          reg(to_number(vals(1)));
        elsif p_kind='GLB' then
          m_gl_end(to_number(vals(1))):=to_number(vals(10));
          m_gl_net(to_number(vals(1))):=to_number(vals(9));
        end if;
      end process_row;
    begin
      c:=dbms_sql.open_cursor;
      dbms_sql.parse(c,p_sql,dbms_sql.native);
      if instr(p_sql,':b_period_name')>0 then dbms_sql.bind_variable(c,':b_period_name',l_period_name); end if;
      if instr(p_sql,':b_coa_id')>0 then dbms_sql.bind_variable(c,':b_coa_id',l_coa_id); end if;
      if instr(p_sql,':b_end_excl')>0 then dbms_sql.bind_variable(c,':b_end_excl',l_end_excl); end if;
      if instr(p_sql,':b_start_dt')>0 then dbms_sql.bind_variable(c,':b_start_dt',l_start_date); end if;
      if instr(p_sql,':b_ledger_id')>0 then dbms_sql.bind_variable(c,':b_ledger_id',p_ledger_id); end if;
      if instr(p_sql,':b_currency')>0 then dbms_sql.bind_variable(c,':b_currency',l_currency); end if;
      dbms_sql.describe_columns2(c,nc,d);
      for i in 1..nc loop
        if p_mode='C' then
          dbms_sql.define_array(c,i,l_empty,1000,1);
        else
          dbms_sql.define_column(c,i,v,4000);
        end if;
      end loop;
      n:=dbms_sql.execute(c);
      vals:=sys.odcivarchar2list();
      vals.extend(nc);
      loop
        n:=dbms_sql.fetch_rows(c);
        exit when n=0;
        if p_mode='C' then
          for i in 1..nc loop
            l_cols(i):=l_empty;
            dbms_sql.column_value(c,i,l_cols(i));
          end loop;
          k:=l_cols(1).first;
          while k is not null loop
            for i in 1..nc loop
              vals(i):=l_cols(i)(k);
            end loop;
            process_row;
            k:=l_cols(1).next(k);
          end loop;
          exit when n<1000;
        else
          for i in 1..nc loop
            dbms_sql.column_value(c,i,v);
            vals(i):=v;
          end loop;
          process_row;
        end if;
      end loop;
      dbms_sql.close_cursor(c);
      add_stat(p_run,p_step,(dbms_utility.get_time-l_t0)*10,0,0,0,1);
    exception when others then
      if dbms_sql.is_open(c) then
        dbms_sql.close_cursor(c);
      end if;
      raise_application_error(-20001,p_run||' '||p_step||': '||sqlerrm);
    end run_q;
  begin
    t0:=dbms_utility.get_time;
    select /*+ driving_site(gl) */ gl.name,gl.currency_code,gl.chart_of_accounts_id,gp.start_date,gp.end_date
    into l_ledger_name,l_currency,l_coa_id,l_start_date,l_end_date
    from apps.gl_ledgers@adg gl,apps.gl_periods@adg gp
    where gl.ledger_id=p_ledger_id and gl.period_set_name=gp.period_set_name and
    gl.accounted_period_type=gp.period_type and gp.period_name=l_period_name;
    l_end_excl:=trunc(l_end_date)+1;
    add_stat(p_run,'00 scope',(dbms_utility.get_time-t0)*10,1,0,0,1);
    -- 01 org metadata: static cursor FOR loop, identical in both versions (already array-fetched by PL/SQL).
    t0:=dbms_utility.get_time;
    declare
      l_h number:=0;
      l_n number:=0;
    begin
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
        l_n:=l_n+1;
        l_h:=l_h+dbms_utility.get_hash_value('|'||c.organization_id||'|'||c.organization_code||'|'||c.org_name||'|'||c.ou_id||'|'||
          c.ou_name||'|'||c.acct_period_id||'|'||c.open_flag||'|'||c.summarized_flag,0,1073741824);
        if c.acct_period_id is not null then
          append_id(l_org_id_list,c.organization_id);
          if c.open_flag='N' then
            append_id(l_closed_org_ids,c.organization_id);
            append_id(l_closed_per_ids,c.acct_period_id);
          elsif c.open_flag='Y' then
            append_id(l_open_org_ids,c.organization_id);
          end if;
        end if;
      end loop;
      add_stat(p_run,'01 orgs',(dbms_utility.get_time-t0)*10,l_n,0,l_h,1);
    end;
    if l_org_id_list is null then
      raise_application_error(-20732,'No active inventory organizations for '||p_ledger_id||' '||l_period_name);
    end if;
    -- 02 on-hand, closed orgs (BOLINF)
    if l_closed_org_ids is not null then
      if p_mode='C' and l_coa_id in (50310,50451,50551) then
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
      run_q('02 onhand closed','OH',l_sql);
    end if;
    -- 03 on-hand, open orgs (live MOQD)
    if l_open_org_ids is not null then
      if p_mode='C' then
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
      else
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
b.organization_id,b.ccid,b.sub_inventory,
sum(b.row_cnt) row_cnt,
sum(b.null_cost_cnt) null_cost_cnt,
sum(b.oh_val) oh_val,
sum(b.exp_val) exp_val
from
(
select /*+ no_merge */
x.organization_id,
x.subinventory_code sub_inventory,
case when nvl(msi.asset_inventory,1)<>2 then
  decode(e.k,
    1,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_account end,msi.material_account,mp.material_account),
    2,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_overhead_account end,msi.material_overhead_account,mp.material_overhead_account),
    3,coalesce(case when mp.wms_enabled_flag='Y' then ccga.resource_account end,msi.resource_account,mp.resource_account),
    4,coalesce(case when mp.wms_enabled_flag='Y' then ccga.outside_processing_account end,msi.outside_processing_account,mp.outside_processing_account),
    coalesce(case when mp.wms_enabled_flag='Y' then ccga.overhead_account end,msi.overhead_account,mp.overhead_account))
end ccid,
case when e.k=1 then x.source_rows else 0 end row_cnt,
case when e.k=1 and nvl(msi.asset_inventory,1)<>2 and x.qty<>0 and nvl(cic.item_cost,0)=0
     then x.source_rows else 0 end null_cost_cnt,
case when nvl(msi.asset_inventory,1)<>2 then
  x.qty*nvl(decode(e.k,1,cic.material_cost,2,cic.material_overhead_cost,3,cic.resource_cost,4,cic.outside_processing_cost,cic.overhead_cost),0)
else 0 end oh_val,
case when msi.asset_inventory=2 then x.qty*nvl(cic.item_cost,0) else 0 end exp_val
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
apps.mtl_secondary_inventories@adg msi,
apps.mtl_parameters@adg mp,
apps.cst_cost_group_accounts@adg ccga,
apps.cst_item_costs@adg cic,
(select level k from dual@adg connect by level<=5) e
where
x.organization_id=msi.organization_id and
x.subinventory_code=msi.secondary_inventory_name and
x.organization_id=mp.organization_id and
x.cost_group_id=ccga.cost_group_id(+) and
x.organization_id=ccga.organization_id(+) and
x.organization_id=cic.organization_id(+) and
x.inventory_item_id=cic.inventory_item_id(+) and
cic.cost_type_id(+)=1 and
(e.k=1 or nvl(msi.asset_inventory,1)<>2)
) b
group by b.organization_id,b.ccid,b.sub_inventory
) v,
apps.gl_code_combinations@adg g
where v.ccid=g.code_combination_id(+)~';
      end if;
      run_q('03 onhand open','OH',l_sql);
    end if;
    -- 04 WIP (statement unchanged in V2)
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
    run_q('04 wip','WIP',l_sql);
    -- 05/06 intransit (statements unchanged in V2)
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
      run_q('05 intransit closed','INT',l_sql);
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
      run_q('06 intransit open','INT',l_sql);
    end if;
    -- 07 CPCS (unchanged)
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
      run_q('07 cpcs','NONE',l_sql);
    end if;
    -- 08-10 pending counts (unchanged)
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
    run_q('08 pending mmt','NONE',l_sql);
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
    run_q('09 pending mti','NONE',l_sql);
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
    run_q('10 pending wcti','NONE',l_sql);
    -- 11 configured valuation accounts (unchanged)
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
    run_q('11 cfg accounts','CFG',l_sql);
    -- 12 GL balances in 500-CCID chunks (unchanged)
    l_pos:=1;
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
      run_q('12 gl balances','GLB',l_sql);
      l_pos:=l_end+1;
    end loop;
    -- derive the bridge CCIDs exactly like the acct_snap insert loop + GL-only residual loop
    declare
      k pls_integer;
      ge number;
      gn number;
      l_h number:=0;
    begin
      k:=m_sub.first;
      while k is not null loop
        ge:=case when m_gl_end.exists(k) then m_gl_end(k) else 0 end;
        gn:=case when m_gl_net.exists(k) then m_gl_net(k) else 0 end;
        if abs(m_sub(k))>0.005 or abs(ge)>0.005 or k<0 then
          m_ins(k):=1;
          if k>0 and (abs(m_sub(k)-ge)>1 or abs(gn)>0.005) then
            l_active.extend;
            l_active(l_active.count):=k;
          end if;
        end if;
        k:=m_sub.next(k);
      end loop;
      for i in 1..l_ccid_list.count loop
        k:=l_ccid_list(i);
        ge:=case when m_gl_end.exists(k) then m_gl_end(k) else 0 end;
        gn:=case when m_gl_net.exists(k) then m_gl_net(k) else 0 end;
        if (abs(ge)>0.005 or abs(gn)>0.005) and not m_ins.exists(k) then
          m_ins(k):=1;
          l_active.extend;
          l_active(l_active.count):=k;
        end if;
      end loop;
      for i in 1..l_ccid_list.count loop
        l_h:=l_h+l_ccid_list(i);
      end loop;
      add_stat(p_run,'zz snapshot+cfg ccids',0,l_ccid_list.count,l_h,0,0);
      l_h:=0;
      for i in 1..l_active.count loop
        l_h:=l_h+l_active(i);
      end loop;
      add_stat(p_run,'zz bridge ccids',0,l_active.count,l_h,0,0);
    end;
    -- 13/14 GL journal bridge + untransferred SLA in 500-CCID chunks (unchanged)
    l_pos:=1;
    while l_pos<=l_active.count loop
      l_end:=least(l_pos+499,l_active.count);
      l_chunk:=build_chunk(l_active,l_pos,l_end);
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
      run_q('13 gl je bridge','NONE',l_sql);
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
      run_q('14 sla untransferred','NONE',l_sql);
      l_pos:=l_end+1;
    end loop;
    add_stat(p_run,'TOTAL remote',(dbms_utility.get_time-t_all)*10,0,0,0,1);
  end run_capture;
begin
  for r in 1..l_runs.count loop
    run_capture(substr(l_runs(r),1,1),l_runs(r));
  end loop;
  dbms_output.put_line('ledger '||g_ledger||'  period '||g_period||'   B=XXME_INV_RECON_PKG statements, single-row fetch   C=XXME_INV_RECON_PKG_V2 statements, 1000-row array fetch');
  dbms_output.put_line(rpad('step',24)||lpad('B1 s',8)||lpad('C1 s',8)||lpad('B2 s',8)||lpad('C2 s',8)||
    lpad('rows B1',9)||lpad('C1',7)||lpad('B2',7)||lpad('C2',7)||'  '||rpad('C1=B1',7)||rpad('C2=B2',7)||rpad('B1=B2',7)||' hash B1 / C1');
  for i in 1..l_steps.count loop
    dbms_output.put_line(rpad(l_steps(i),24)||
      lpad(nvl(to_char(g('B1',l_steps(i)).ms/1000,'FM9990.00'),'-'),8)||
      lpad(nvl(to_char(g('C1',l_steps(i)).ms/1000,'FM9990.00'),'-'),8)||
      lpad(nvl(to_char(g('B2',l_steps(i)).ms/1000,'FM9990.00'),'-'),8)||
      lpad(nvl(to_char(g('C2',l_steps(i)).ms/1000,'FM9990.00'),'-'),8)||
      lpad(nvl(to_char(g('B1',l_steps(i)).rws),'-'),9)||
      lpad(nvl(to_char(g('C1',l_steps(i)).rws),'-'),7)||
      lpad(nvl(to_char(g('B2',l_steps(i)).rws),'-'),7)||
      lpad(nvl(to_char(g('C2',l_steps(i)).rws),'-'),7)||'  '||
      rpad(case when l_steps(i)='TOTAL remote' then ' ' else same('B1','C1',l_steps(i)) end,7)||
      rpad(case when l_steps(i)='TOTAL remote' then ' ' else same('B2','C2',l_steps(i)) end,7)||
      rpad(case when l_steps(i)='TOTAL remote' then ' ' else same('B1','B2',l_steps(i)) end,7)||' '||
      case when l_steps(i)<>'TOTAL remote' then to_char(g('B1',l_steps(i)).h)||' / '||to_char(g('C1',l_steps(i)).h) end);
  end loop;
end;
/
column coa_id new_value v_coa_id noprint
select l.chart_of_accounts_id coa_id from apps.gl_ledgers@ADG l where l.ledger_id=&1;
column version format a24
prompt
prompt ==== Section 2a: on-hand OPEN orgs (live MOQD) - baseline vs V2, standalone SQL checksum ====
select 'B XXME_INV_RECON_PKG' version,count(*) n,sum(z.oh_val) oh_val,sum(z.exp_val) exp_val,sum(z.row_cnt) row_cnt,sum(z.null_cost_cnt) null_cost_cnt,sum(ora_hash(z.organization_id||'|'||z.ccid||'|'||z.account_concat||'|'||z.sub_inventory||'|'||z.row_cnt||'|'||z.null_cost_cnt||'|'||round(z.oh_val,6)||'|'||round(z.exp_val,6))) row_hash from (
select /*+ driving_site(g) */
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
b.organization_id,b.ccid,b.sub_inventory,
sum(b.row_cnt) row_cnt,
sum(b.null_cost_cnt) null_cost_cnt,
sum(b.oh_val) oh_val,
sum(b.exp_val) exp_val
from
(
select /*+ no_merge */
x.organization_id,
x.subinventory_code sub_inventory,
case when nvl(msi.asset_inventory,1)<>2 then
  decode(e.k,
    1,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_account end,msi.material_account,mp.material_account),
    2,coalesce(case when mp.wms_enabled_flag='Y' then ccga.material_overhead_account end,msi.material_overhead_account,mp.material_overhead_account),
    3,coalesce(case when mp.wms_enabled_flag='Y' then ccga.resource_account end,msi.resource_account,mp.resource_account),
    4,coalesce(case when mp.wms_enabled_flag='Y' then ccga.outside_processing_account end,msi.outside_processing_account,mp.outside_processing_account),
    coalesce(case when mp.wms_enabled_flag='Y' then ccga.overhead_account end,msi.overhead_account,mp.overhead_account))
end ccid,
case when e.k=1 then x.source_rows else 0 end row_cnt,
case when e.k=1 and nvl(msi.asset_inventory,1)<>2 and x.qty<>0 and nvl(cic.item_cost,0)=0
     then x.source_rows else 0 end null_cost_cnt,
case when nvl(msi.asset_inventory,1)<>2 then
  x.qty*nvl(decode(e.k,1,cic.material_cost,2,cic.material_overhead_cost,3,cic.resource_cost,4,cic.outside_processing_cost,cic.overhead_cost),0)
else 0 end oh_val,
case when msi.asset_inventory=2 then x.qty*nvl(cic.item_cost,0) else 0 end exp_val
from
(
select /*+ no_merge */
moqd.organization_id,moqd.subinventory_code,moqd.cost_group_id,moqd.inventory_item_id,
sum(nvl(moqd.primary_transaction_quantity,0)) qty,
count(*) source_rows
from apps.mtl_onhand_quantities_detail@adg moqd
where
nvl(moqd.is_consigned,2)=2 and
moqd.organization_id in (select oap.organization_id from apps.hr_organization_information@ADG hoi,apps.mtl_parameters@ADG mp,apps.hr_all_organization_units@ADG hou,apps.org_acct_periods@ADG oap where hoi.org_information_context='Accounting Information' and hoi.org_information1='&1' and hoi.organization_id=mp.organization_id and mp.organization_id=hou.organization_id and oap.organization_id=mp.organization_id and oap.period_name=upper('&2') and oap.open_flag='Y')
group by
moqd.organization_id,moqd.subinventory_code,moqd.cost_group_id,moqd.inventory_item_id
) x,
apps.mtl_secondary_inventories@adg msi,
apps.mtl_parameters@adg mp,
apps.cst_cost_group_accounts@adg ccga,
apps.cst_item_costs@adg cic,
(select level k from dual@adg connect by level<=5) e
where
x.organization_id=msi.organization_id and
x.subinventory_code=msi.secondary_inventory_name and
x.organization_id=mp.organization_id and
x.cost_group_id=ccga.cost_group_id(+) and
x.organization_id=ccga.organization_id(+) and
x.organization_id=cic.organization_id(+) and
x.inventory_item_id=cic.inventory_item_id(+) and
cic.cost_type_id(+)=1 and
(e.k=1 or nvl(msi.asset_inventory,1)<>2)
) b
group by b.organization_id,b.ccid,b.sub_inventory
) v,
apps.gl_code_combinations@adg g
where v.ccid=g.code_combination_id(+)
) z
union all
select 'C XXME_INV_RECON_PKG_V2' version,count(*) n,sum(z.oh_val) oh_val,sum(z.exp_val) exp_val,sum(z.row_cnt) row_cnt,sum(z.null_cost_cnt) null_cost_cnt,sum(ora_hash(z.organization_id||'|'||z.ccid||'|'||z.account_concat||'|'||z.sub_inventory||'|'||z.row_cnt||'|'||z.null_cost_cnt||'|'||round(z.oh_val,6)||'|'||round(z.exp_val,6))) row_hash from (
select /*+ driving_site(g) */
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
moqd.organization_id in (select oap.organization_id from apps.hr_organization_information@ADG hoi,apps.mtl_parameters@ADG mp,apps.hr_all_organization_units@ADG hou,apps.org_acct_periods@ADG oap where hoi.org_information_context='Accounting Information' and hoi.org_information1='&1' and hoi.organization_id=mp.organization_id and mp.organization_id=hou.organization_id and oap.organization_id=mp.organization_id and oap.period_name=upper('&2') and oap.open_flag='Y')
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
where v.ccid=g.code_combination_id(+)
) z;
prompt
prompt ==== Section 2b: on-hand CLOSED orgs (BOLINF) - baseline vs V2, standalone SQL checksum ====
select 'B XXME_INV_RECON_PKG' version,count(*) n,sum(z.oh_val) oh_val,sum(z.exp_val) exp_val,sum(z.row_cnt) row_cnt,sum(z.null_cost_cnt) null_cost_cnt,sum(ora_hash(z.organization_id||'|'||z.ccid||'|'||z.account_concat||'|'||z.sub_inventory||'|'||z.row_cnt||'|'||z.null_cost_cnt||'|'||round(z.oh_val,6)||'|'||round(z.exp_val,6))) row_hash from (
select /*+ driving_site(gcck) */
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
t.organization_id in (select oap.organization_id from apps.hr_organization_information@ADG hoi,apps.mtl_parameters@ADG mp,apps.hr_all_organization_units@ADG hou,apps.org_acct_periods@ADG oap where hoi.org_information_context='Accounting Information' and hoi.org_information1='&1' and hoi.organization_id=mp.organization_id and mp.organization_id=hou.organization_id and oap.organization_id=mp.organization_id and oap.period_name=upper('&2') and oap.open_flag='N') and
t.period_name=upper('&2') and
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
gcck.chart_of_accounts_id(+)=&v_coa_id
) z
union all
select 'C XXME_INV_RECON_PKG_V2' version,count(*) n,sum(z.oh_val) oh_val,sum(z.exp_val) exp_val,sum(z.row_cnt) row_cnt,sum(z.null_cost_cnt) null_cost_cnt,sum(ora_hash(z.organization_id||'|'||z.ccid||'|'||z.account_concat||'|'||z.sub_inventory||'|'||z.row_cnt||'|'||z.null_cost_cnt||'|'||round(z.oh_val,6)||'|'||round(z.exp_val,6))) row_hash from (
select /*+ driving_site(gk) */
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
t.organization_id in (select oap.organization_id from apps.hr_organization_information@ADG hoi,apps.mtl_parameters@ADG mp,apps.hr_all_organization_units@ADG hou,apps.org_acct_periods@ADG oap where hoi.org_information_context='Accounting Information' and hoi.org_information1='&1' and hoi.organization_id=mp.organization_id and mp.organization_id=hou.organization_id and oap.organization_id=mp.organization_id and oap.period_name=upper('&2') and oap.open_flag='N') and
t.period_name=upper('&2') and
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
g.chart_of_accounts_id=&v_coa_id
) gk
where
x.material_code=gk.concatenated_segments(+)
) z;
set feedback on verify on

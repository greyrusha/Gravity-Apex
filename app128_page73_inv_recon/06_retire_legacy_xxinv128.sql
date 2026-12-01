set define off
whenever sqlerror continue
set serveroutput on size unlimited

-- ============================================================================
-- PARTIAL LEGACY RETIREMENT SCRIPT
-- Run ONLY AFTER App 115 / App 128 Page 73 (XXME_INV_RECON_*) is verified.
--
-- IMPORTANT: This script intentionally PRESERVES:
--   - XXINV128_ORG_PERIOD_MV (materialized view used for Page 73 Period/OU/Org LOVs)
--   - XXINV128_ORG_PERIOD_DAILY (scheduler job refreshing XXINV128_ORG_PERIOD_MV)
--   - XXINV128_PERIOD_PENDING_PKG (called by XXME_INV_PENDING_UI_PKG on Page 61)
-- ============================================================================

prompt === 1. Pre-check: verify no DB object still depends on target XXINV128_* objects ===

select ud.name referencing_object,
       ud.type referencing_type,
       ud.referenced_name,
       ud.referenced_type
  from user_dependencies ud
 where ud.referenced_owner = user
   and ud.referenced_name in (
         'XXINV128_RECON_PKG',
         'XXINV128_RECON_V2_PKG',
         'XXINV128_RECON_V4_PKG',
         'XXINV128_REPORT_PKG',
         'XXINV128_DIAG_PKG',
         'XXINV128_VAL_ACCT_MV'
       )
   and ud.name not in (
         'XXINV128_RECON_PKG',
         'XXINV128_RECON_V2_PKG',
         'XXINV128_RECON_V4_PKG',
         'XXINV128_REPORT_PKG',
         'XXINV128_DIAG_PKG',
         'XXINV128_VAL_ACCT_MV'
       )
 order by ud.name, ud.referenced_name;

prompt === 2. Pre-check: verify no APEX page in workspace still references target XXINV128_* objects ===

select ap.application_id,
       ap.page_id,
       ap.page_name,
       'REGION' component_type,
       ar.region_name component_name
  from apex_application_pages ap,
       apex_application_page_regions ar
 where ap.application_id = ar.application_id
   and ap.page_id = ar.page_id
   and regexp_like(ar.region_source, 'XXINV128_(RECON|RECON_V2|RECON_V4|REPORT|DIAG)_PKG|XXINV128_VAL_ACCT_MV', 'i')
union all
select ap.application_id,
       ap.page_id,
       ap.page_name,
       'PROCESS' component_type,
       pr.process_name component_name
  from apex_application_pages ap,
       apex_application_page_proc pr
 where ap.application_id = pr.application_id
   and ap.page_id = pr.page_id
   and regexp_like(pr.process_source, 'XXINV128_(RECON|RECON_V2|RECON_V4|REPORT|DIAG)_PKG|XXINV128_VAL_ACCT_MV', 'i')
union all
select ap.application_id,
       ap.page_id,
       ap.page_name,
       'DA_ACTION' component_type,
       da.dynamic_action_name component_name
  from apex_application_pages ap,
       apex_application_page_da da,
       apex_application_page_da_acts act
 where ap.application_id = da.application_id
   and ap.page_id = da.page_id
   and da.dynamic_action_id = act.dynamic_action_id
   and regexp_like(act.attribute_01 || ' ' || act.attribute_02 || ' ' || act.attribute_03, 'XXINV128_(RECON|RECON_V2|RECON_V4|REPORT|DIAG)_PKG|XXINV128_VAL_ACCT_MV', 'i')
 order by 1, 2, 4, 5;

prompt === 3. Guard check: abort automatically if any external dependency remains ===

declare
  l_dep_cnt  number;
  l_apex_cnt number;
begin
  select count(*)
    into l_dep_cnt
    from user_dependencies ud
   where ud.referenced_owner = user
     and ud.referenced_name in (
           'XXINV128_RECON_PKG',
           'XXINV128_RECON_V2_PKG',
           'XXINV128_RECON_V4_PKG',
           'XXINV128_REPORT_PKG',
           'XXINV128_DIAG_PKG',
           'XXINV128_VAL_ACCT_MV'
         )
     and ud.name not in (
           'XXINV128_RECON_PKG',
           'XXINV128_RECON_V2_PKG',
           'XXINV128_RECON_V4_PKG',
           'XXINV128_REPORT_PKG',
           'XXINV128_DIAG_PKG',
           'XXINV128_VAL_ACCT_MV'
         );

  select (
    select count(*)
      from apex_application_page_regions ar
     where regexp_like(ar.region_source, 'XXINV128_(RECON|RECON_V2|RECON_V4|REPORT|DIAG)_PKG|XXINV128_VAL_ACCT_MV', 'i')
  ) + (
    select count(*)
      from apex_application_page_proc pr
     where regexp_like(pr.process_source, 'XXINV128_(RECON|RECON_V2|RECON_V4|REPORT|DIAG)_PKG|XXINV128_VAL_ACCT_MV', 'i')
  ) + (
    select count(*)
      from apex_application_page_da_acts act
     where regexp_like(act.attribute_01 || ' ' || act.attribute_02 || ' ' || act.attribute_03, 'XXINV128_(RECON|RECON_V2|RECON_V4|REPORT|DIAG)_PKG|XXINV128_VAL_ACCT_MV', 'i')
  )
    into l_apex_cnt
    from dual;

  if l_dep_cnt > 0 or l_apex_cnt > 0 then
    raise_application_error(-20910, 'Aborting legacy drop: found ' || l_dep_cnt || ' DB dependency(s) and ' || l_apex_cnt || ' APEX reference(s).');
  end if;
end;
/

prompt === 4. Drop 5 unused XXINV128_* packages, update job, and drop XXINV128_VAL_ACCT_MV ===

drop package xxinv128_report_pkg;
drop package xxinv128_diag_pkg;
drop package xxinv128_recon_v4_pkg;
drop package xxinv128_recon_v2_pkg;
drop package xxinv128_recon_pkg;

begin
  dbms_scheduler.set_attribute(
    name      => 'XXINV128_ORG_PERIOD_DAILY',
    attribute => 'job_action',
    value     => q'~begin dbms_mview.refresh(list=>'XXINV128_ORG_PERIOD_MV',method=>'C',atomic_refresh=>true);end;~'
  );
end;
/

drop materialized view xxinv128_val_acct_mv;

prompt === 5. Confirm preserved objects remain VALID ===

select uo.object_name,
       uo.object_type,
       uo.status
  from user_objects uo
 where uo.object_name in (
         'XXINV128_ORG_PERIOD_MV',
         'XXINV128_ORG_PERIOD_DAILY',
         'XXINV128_PERIOD_PENDING_PKG',
         'XXME_INV_PENDING_UI_PKG',
         'XXME_INV_RECON_PKG',
         'XXME_EXC_CACHE_PKG'
       )
 order by uo.object_name, uo.object_type;

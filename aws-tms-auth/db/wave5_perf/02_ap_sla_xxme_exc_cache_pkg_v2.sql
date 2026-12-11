--------------------------------------------------------------------------------
-- 02_ap_sla_xxme_exc_cache_pkg_v2.sql
-- Wave 5 perf (target ap_sla) - App 128 only.
--
-- New package XXME_EXC_CACHE_PKG_V2: copy of XXME_EXC_CACHE_PKG (deployed
-- 2026-11-24 18:21) with the same public signatures. Only two calls change:
--   refresh_cm_sla_summary -> xxme_sla_summary_pkg_v2.get_summary
--   load_sla_errors        -> xxme_sla_error_drill_pkg_v2.get_errors
-- init_ap_ar_page and refresh_ap_ar_summary are unchanged and still call the
-- original XXME_AP_AR_DETAIL_PKG (Page 20/30 need no change, see FINDINGS).
-- App 115 keeps calling the original XXME_EXC_CACHE_PKG.
--
-- Depends on (compile first):
--   02_ap_sla_xxme_sla_summary_pkg_v2.sql
--   02_ap_sla_xxme_sla_error_drill_pkg_v2.sql
--
-- DO NOT RUN without approval. Compile spec before body; check show errors.
--------------------------------------------------------------------------------
set define off

create or replace package xxme_exc_cache_pkg_v2
  authid definer
as
  procedure init_ap_ar_page(
    p_collection_name in varchar2,
    p_period_name     in out varchar2,
    p_db_link         in out varchar2,
    p_run_period      in out varchar2,
    p_has_cache       out varchar2
  );
  procedure refresh_ap_ar_summary(
    p_application_id  in number,
    p_collection_name in varchar2,
    p_period_name     in varchar2,
    p_db_link         in varchar2,
    p_run_period      out varchar2,
    p_has_cache       out varchar2
  );
  procedure refresh_cm_sla_summary(
    p_period_name in varchar2,
    p_db_link     in varchar2,
    p_run_period  out varchar2,
    p_run_sla     out varchar2
  );
  procedure load_sla_errors(
    p_period_name    in varchar2,
    p_application_id in number,
    p_ledger_id      in number,
    p_org_id         in number,
    p_entity_code    in varchar2,
    p_exception_type in varchar2,
    p_db_link        in varchar2,
    p_force_refresh  in varchar2 default 'N'
  );
end xxme_exc_cache_pkg_v2;
/
show errors package xxme_exc_cache_pkg_v2

create or replace package body xxme_exc_cache_pkg_v2
as
  function default_period return varchar2
  is
  begin
    return upper(to_char(trunc(sysdate-7,'MM'),'MON-YYYY','NLS_DATE_LANGUAGE=English'));
  end default_period;
  function norm_period(
    p_period_name in varchar2
  ) return varchar2
  is
  begin
    return nvl(upper(trim(p_period_name)),default_period);
  end norm_period;
  function norm_db_link(
    p_db_link in varchar2
  ) return varchar2
  is
  begin
    return nvl(upper(trim(p_db_link)),'ADG');
  end norm_db_link;
  procedure init_ap_ar_page(
    p_collection_name in varchar2,
    p_period_name     in out varchar2,
    p_db_link         in out varchar2,
    p_run_period      in out varchar2,
    p_has_cache       out varchar2
  )
  is
  begin
    if trim(p_period_name) is null then
      p_period_name:=default_period;
    end if;
    if trim(p_db_link) is null then
      p_db_link:='ADG';
    end if;
    if trim(p_run_period) is not null and apex_collection.collection_exists(p_collection_name) then
      p_has_cache:='Y';
    else
      p_has_cache:='N';
    end if;
  end init_ap_ar_page;
  procedure refresh_ap_ar_summary(
    p_application_id  in number,
    p_collection_name in varchar2,
    p_period_name     in varchar2,
    p_db_link         in varchar2,
    p_run_period      out varchar2,
    p_has_cache       out varchar2
  )
  is
    l_period  varchar2(30):=norm_period(p_period_name);
    l_db_link varchar2(30):=norm_db_link(p_db_link);
  begin
    apex_collection.create_or_truncate_collection(p_collection_name=>p_collection_name);
    for r in (
      select
        s.ledger_id,
        s.ledger_name,
        s.org_id,
        s.operating_unit,
        s.entity_code,
        s.exception_type,
        s.event_count,
        s.transaction_count,
        s.earliest_exception_date,
        s.latest_exception_date,
        s.oldest_exception_age_days,
        s.severity,
        s.refresh_timestamp
      from
        table(xxme_ap_ar_detail_pkg.get_summary(p_application_id,l_period,l_db_link)) s
    ) loop
      apex_collection.add_member(
        p_collection_name=>p_collection_name,
        p_c001=>r.ledger_name,
        p_c002=>r.operating_unit,
        p_c003=>r.entity_code,
        p_c004=>r.exception_type,
        p_c005=>r.severity,
        p_c008=>l_period,
        p_n001=>r.ledger_id,
        p_n002=>r.org_id,
        p_n003=>r.event_count,
        p_n004=>r.transaction_count,
        p_n005=>r.oldest_exception_age_days,
        p_d001=>r.earliest_exception_date,
        p_d002=>r.latest_exception_date,
        p_d003=>r.refresh_timestamp
      );
    end loop;
    p_run_period:=l_period;
    p_has_cache:='Y';
  end refresh_ap_ar_summary;
  procedure refresh_cm_sla_summary(
    p_period_name in varchar2,
    p_db_link     in varchar2,
    p_run_period  out varchar2,
    p_run_sla     out varchar2
  )
  is
    l_period  varchar2(30):=norm_period(p_period_name);
    l_db_link varchar2(30):=norm_db_link(p_db_link);
  begin
    apex_collection.create_or_truncate_collection(p_collection_name=>'P41_CM_SLA');
    for r in (
      select
        s.ledger_id,
        s.ledger_name,
        s.org_id,
        s.operating_unit,
        s.application_id,
        s.sla_source,
        s.entity_code,
        s.exception_type,
        s.event_count,
        s.transaction_count,
        s.earliest_exception_date,
        s.latest_exception_date,
        s.oldest_exception_age_days,
        s.severity,
        s.refresh_timestamp
      from
        table(xxme_sla_summary_pkg_v2.get_summary(l_period,l_db_link)) s
    ) loop
      apex_collection.add_member(
        p_collection_name=>'P41_CM_SLA',
        p_c001=>r.ledger_name,
        p_c002=>r.operating_unit,
        p_c003=>r.entity_code,
        p_c004=>r.exception_type,
        p_c005=>r.severity,
        p_c006=>r.sla_source,
        p_c007=>to_char(r.application_id),
        p_c008=>l_period,
        p_n001=>r.ledger_id,
        p_n002=>r.org_id,
        p_n003=>r.event_count,
        p_n004=>r.transaction_count,
        p_n005=>r.oldest_exception_age_days,
        p_d001=>r.earliest_exception_date,
        p_d002=>r.latest_exception_date,
        p_d003=>r.refresh_timestamp
      );
    end loop;
    p_run_period:=l_period;
    p_run_sla:='Y';
  end refresh_cm_sla_summary;
  procedure load_sla_errors(
    p_period_name    in varchar2,
    p_application_id in number,
    p_ledger_id      in number,
    p_org_id         in number,
    p_entity_code    in varchar2,
    p_exception_type in varchar2,
    p_db_link        in varchar2,
    p_force_refresh  in varchar2 default 'N'
  )
  is
    l_period  varchar2(30):=upper(trim(p_period_name));
    l_db_link varchar2(30):=norm_db_link(p_db_link);
    l_key     varchar2(4000);
  begin
    l_key:=l_period||'|'||p_application_id||'|'||p_ledger_id||'|'||p_org_id||'|'||
           upper(trim(p_entity_code))||'|'||upper(trim(p_exception_type))||'|'||l_db_link;
    if nvl(upper(p_force_refresh),'N')<>'Y' and
       apex_collection.collection_exists('P42_SLA_ERR') and
       apex_util.get_session_state('P42_CACHE_KEY')=l_key then
      return;
    end if;
    apex_collection.create_or_truncate_collection(p_collection_name=>'P42_SLA_ERR');
    for r in (
      select
        e.accounting_error_id,
        e.application_id,
        e.sla_source,
        e.ledger_id,
        e.ledger_name,
        e.organization_id,
        e.entity_code,
        e.source_transaction_id,
        e.transaction_number,
        e.event_id,
        e.event_type_code,
        e.event_status_code,
        e.process_status_code,
        e.transaction_date,
        e.ae_header_id,
        e.ae_line_num,
        e.accounting_date,
        e.accounting_entry_status_code,
        e.gl_transfer_status_code,
        e.message_number,
        e.error_source_code,
        e.error_message,
        e.error_creation_date,
        e.error_age_days,
        e.exception_type,
        e.severity,
        e.refresh_timestamp
      from
        table(
          xxme_sla_error_drill_pkg_v2.get_errors(
            l_period,
            p_application_id,
            p_ledger_id,
            p_org_id,
            p_entity_code,
            l_db_link
          )
        ) e
      where
        (p_exception_type is null or upper(e.exception_type)=upper(p_exception_type))
    ) loop
      apex_collection.add_member(
        p_collection_name=>'P42_SLA_ERR',
        p_c001=>r.sla_source,
        p_c002=>r.ledger_name,
        p_c003=>r.entity_code,
        p_c004=>r.transaction_number,
        p_c005=>r.event_type_code,
        p_c006=>r.event_status_code,
        p_c007=>r.process_status_code,
        p_c008=>r.accounting_entry_status_code,
        p_c009=>r.gl_transfer_status_code,
        p_c010=>r.message_number,
        p_c011=>r.error_source_code,
        p_c012=>r.error_message,
        p_c013=>r.exception_type,
        p_c014=>r.severity,
        p_c015=>to_char(r.source_transaction_id),
        p_c016=>to_char(r.event_id),
        p_c017=>to_char(r.ae_header_id),
        p_c018=>to_char(r.ae_line_num),
        p_n001=>r.accounting_error_id,
        p_n002=>r.application_id,
        p_n003=>r.ledger_id,
        p_n004=>r.organization_id,
        p_n005=>r.error_age_days,
        p_d001=>r.transaction_date,
        p_d002=>r.accounting_date,
        p_d003=>r.error_creation_date,
        p_d004=>r.refresh_timestamp
      );
    end loop;
    apex_util.set_session_state(
      p_name=>'P42_CACHE_KEY',
      p_value=>l_key,
      p_commit=>false
    );
  end load_sla_errors;
end xxme_exc_cache_pkg_v2;
/
show errors package body xxme_exc_cache_pkg_v2

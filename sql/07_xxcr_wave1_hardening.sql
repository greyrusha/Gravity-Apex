-- =============================================================================
-- 07_xxcr_wave1_hardening.sql
-- Wave 1 Hardening (W1-0 + H3 Cleanup & Constraint):
--   1. Stateless-isolation context package (xxcr_ctx_pkg) for system vs user updates
--   2. Reliable user-edit audit columns (user_updated_by, user_updated_at) on all
--      7 xxcr_stg_* tables + BIU trigger updates preserving all existing logic
--   3. D1 cleanup (remove APEX.CONV Project 1 ROLLOUT_ADMIN override) + H3 check
--      constraint replacement (disallow ROLLOUT_ADMIN in xxcr_project_access)
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- =============================================================================

-- 1. System-Update Depth Context Package (isolates session state from xxcr_rollout_pkg)
create or replace package xxcr_ctx_pkg as
  procedure begin_system_update;
  procedure end_system_update;
  procedure reset_system_update;
  function is_system_update return boolean;
end xxcr_ctx_pkg;
/

create or replace package body xxcr_ctx_pkg as
  g_depth pls_integer := 0;

  procedure begin_system_update is
  begin
    g_depth := nvl(g_depth, 0) + 1;
  end begin_system_update;

  procedure end_system_update is
  begin
    if nvl(g_depth, 0) > 0 then
      g_depth := g_depth - 1;
    end if;
  end end_system_update;

  procedure reset_system_update is
  begin
    g_depth := 0;
  end reset_system_update;

  function is_system_update return boolean is
  begin
    return nvl(g_depth, 0) > 0;
  end is_system_update;
end xxcr_ctx_pkg;
/

-- 2. Add user_updated_by / user_updated_at to all 7 staging tables
declare
  procedure add_col(p_tbl in varchar2, p_col in varchar2, p_def in varchar2) is
    l_cnt pls_integer;
  begin
    select count(*)
      into l_cnt
      from user_tab_columns
     where table_name = upper(p_tbl)
       and column_name = upper(p_col);
    if l_cnt = 0 then
      execute immediate 'alter table ' || p_tbl || ' add (' || p_col || ' ' || p_def || ')';
    end if;
  end add_col;
begin
  add_col('xxcr_stg_customers',     'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_customers',     'user_updated_at', 'timestamp with time zone');
  add_col('xxcr_stg_sites',         'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_sites',         'user_updated_at', 'timestamp with time zone');
  add_col('xxcr_stg_site_uses',     'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_site_uses',     'user_updated_at', 'timestamp with time zone');
  add_col('xxcr_stg_contacts',      'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_contacts',      'user_updated_at', 'timestamp with time zone');
  add_col('xxcr_stg_profile_amts',  'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_profile_amts',  'user_updated_at', 'timestamp with time zone');
  add_col('xxcr_stg_acct_relates',  'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_acct_relates',  'user_updated_at', 'timestamp with time zone');
  add_col('xxcr_stg_payment_instr', 'user_updated_by', 'varchar2(100)');
  add_col('xxcr_stg_payment_instr', 'user_updated_at', 'timestamp with time zone');
end;
/

-- 3. Update all 7 BIU triggers to stamp user_updated_by/user_updated_at and log XXCR_STG_EDIT_LOG ONLY when a business column actually changes outside system updates (Wave 1 C1)
create or replace trigger xxcr_stg_cust_biu_trg
before insert or update on xxcr_stg_customers
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn              := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.action_code             := upper(trim(nvl(:new.action_code, 'EXTEND_OU')));
  :new.tgt_party_name          := trim(:new.tgt_party_name);
  :new.tgt_account_name        := trim(:new.tgt_account_name);
  :new.tgt_tax_reference       := trim(:new.tgt_tax_reference);
  :new.tgt_customer_class_code := trim(:new.tgt_customer_class_code);
  :new.tgt_profile_class_name  := trim(:new.tgt_profile_class_name);
  :new.tgt_collector_name      := trim(:new.tgt_collector_name);
  :new.tgt_payment_term_name   := trim(:new.tgt_payment_term_name);
  :new.tgt_credit_currency     := upper(trim(:new.tgt_credit_currency));

  -- Immutable Account Number Guard when extending an existing EBS Customer Account
  if :new.action_code = 'EXTEND_OU' and :new.src_account_number is not null then
    :new.tgt_account_number := :new.src_account_number;
  else
    :new.tgt_account_number := trim(:new.tgt_account_number);
  end if;

  -- Keep Immutable Source / System Columns Locked During Updates
  if updating then
    :new.scope_class := :old.scope_class;
    if not xxcr_ctx_pkg.is_system_update then
      l_biz_changed :=
           nvl(:new.include_yn, '~')                   <> nvl(:old.include_yn, '~')
        or nvl(:new.action_code, '~')                  <> nvl(:old.action_code, '~')
        or nvl(:new.tgt_account_number, '~')           <> nvl(:old.tgt_account_number, '~')
        or nvl(:new.tgt_party_name, '~')               <> nvl(:old.tgt_party_name, '~')
        or nvl(:new.tgt_account_name, '~')             <> nvl(:old.tgt_account_name, '~')
        or nvl(:new.tgt_tax_reference, '~')            <> nvl(:old.tgt_tax_reference, '~')
        or nvl(:new.tgt_customer_class_code, '~')      <> nvl(:old.tgt_customer_class_code, '~')
        or nvl(:new.tgt_sales_channel_code, '~')       <> nvl(:old.tgt_sales_channel_code, '~')
        or nvl(:new.tgt_profile_class_name, '~')       <> nvl(:old.tgt_profile_class_name, '~')
        or nvl(:new.tgt_payment_term_name, '~')        <> nvl(:old.tgt_payment_term_name, '~')
        or nvl(:new.tgt_credit_checking, '~')          <> nvl(:old.tgt_credit_checking, '~')
        or nvl(:new.tgt_credit_hold, '~')              <> nvl(:old.tgt_credit_hold, '~')
        or nvl(:new.tgt_collector_name, '~')           <> nvl(:old.tgt_collector_name, '~')
        or nvl(:new.tgt_credit_currency, '~')          <> nvl(:old.tgt_credit_currency, '~')
        or nvl(:new.tgt_overall_credit_limit, -999999999.9999) <> nvl(:old.tgt_overall_credit_limit, -999999999.9999)
        or nvl(:new.tgt_trx_credit_limit, -999999999.9999)     <> nvl(:old.tgt_trx_credit_limit, -999999999.9999)
        or nvl(:new.user_notes, '~')                   <> nvl(:old.user_notes, '~');
      if l_biz_changed then
        :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
        :new.user_updated_at := systimestamp;
        insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
        values (:new.project_id, 'CUSTOMER', :new.stg_cust_id, :new.user_updated_by);
      end if;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_sites_biu_trg
before insert or update on xxcr_stg_sites
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn           := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_country          := upper(trim(:new.tgt_country));
  :new.tgt_address1         := trim(:new.tgt_address1);
  :new.tgt_address2         := trim(:new.tgt_address2);
  :new.tgt_city             := trim(:new.tgt_city);
  :new.tgt_state            := trim(:new.tgt_state);
  :new.tgt_postal_code      := trim(:new.tgt_postal_code);
  :new.tgt_sales_currency   := upper(trim(:new.tgt_sales_currency));
  :new.tgt_rps_hold_flag    := upper(trim(:new.tgt_rps_hold_flag));
  :new.tgt_third_party_name := trim(:new.tgt_third_party_name);

  if updating then
    :new.site_ref_code      := :old.site_ref_code;
    :new.tgt_account_number := nvl(:new.tgt_account_number, :old.tgt_account_number);
    if not xxcr_ctx_pkg.is_system_update then
      l_biz_changed :=
           nvl(:new.include_yn, '~')               <> nvl(:old.include_yn, '~')
        or nvl(:new.tgt_org_id, -1)                <> nvl(:old.tgt_org_id, -1)
        or nvl(:new.tgt_party_site_number, '~')    <> nvl(:old.tgt_party_site_number, '~')
        or nvl(:new.tgt_party_site_name, '~')      <> nvl(:old.tgt_party_site_name, '~')
        or nvl(:new.tgt_country, '~')              <> nvl(:old.tgt_country, '~')
        or nvl(:new.tgt_address1, '~')             <> nvl(:old.tgt_address1, '~')
        or nvl(:new.tgt_address2, '~')             <> nvl(:old.tgt_address2, '~')
        or nvl(:new.tgt_address3, '~')             <> nvl(:old.tgt_address3, '~')
        or nvl(:new.tgt_address4, '~')             <> nvl(:old.tgt_address4, '~')
        or nvl(:new.tgt_city, '~')                 <> nvl(:old.tgt_city, '~')
        or nvl(:new.tgt_state, '~')                <> nvl(:old.tgt_state, '~')
        or nvl(:new.tgt_province, '~')             <> nvl(:old.tgt_province, '~')
        or nvl(:new.tgt_county, '~')               <> nvl(:old.tgt_county, '~')
        or nvl(:new.tgt_postal_code, '~')          <> nvl(:old.tgt_postal_code, '~')
        or nvl(:new.tgt_ece_tp_location_code, '~') <> nvl(:old.tgt_ece_tp_location_code, '~')
        or nvl(:new.tgt_customer_category, '~')    <> nvl(:old.tgt_customer_category, '~')
        or nvl(:new.tgt_dff_context, '~')          <> nvl(:old.tgt_dff_context, '~')
        or nvl(:new.tgt_sales_currency, '~')       <> nvl(:old.tgt_sales_currency, '~')
        or nvl(:new.tgt_rps_hold_flag, '~')        <> nvl(:old.tgt_rps_hold_flag, '~')
        or nvl(:new.tgt_third_party_name, '~')     <> nvl(:old.tgt_third_party_name, '~')
        or nvl(:new.tgt_pricing_cust_cat, '~')     <> nvl(:old.tgt_pricing_cust_cat, '~')
        or nvl(:new.tgt_vertex_geocode, '~')       <> nvl(:old.tgt_vertex_geocode, '~')
        or nvl(:new.tgt_ups_acct_num, '~')         <> nvl(:old.tgt_ups_acct_num, '~')
        or nvl(:new.tgt_fedex_acct_num, '~')       <> nvl(:old.tgt_fedex_acct_num, '~')
        or nvl(:new.tgt_frt_pay_term, '~')         <> nvl(:old.tgt_frt_pay_term, '~')
        or nvl(:new.tgt_reuse_party_site_id, -1)   <> nvl(:old.tgt_reuse_party_site_id, -1)
        or nvl(:new.tgt_reuse_location_id, -1)     <> nvl(:old.tgt_reuse_location_id, -1)
        or nvl(:new.user_notes, '~')               <> nvl(:old.user_notes, '~');
      if l_biz_changed then
        :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
        :new.user_updated_at := systimestamp;
        insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
        values (:new.project_id, 'SITE', :new.stg_site_id, :new.user_updated_by);
      end if;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_su_biu_trg
before insert or update on xxcr_stg_site_uses
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn               := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_primary_flag         := upper(trim(nvl(:new.tgt_primary_flag, 'N')));
  :new.tgt_location_code        := trim(:new.tgt_location_code);
  :new.tgt_tax_reference        := trim(:new.tgt_tax_reference);
  :new.tgt_profile_class_name   := trim(:new.tgt_profile_class_name);
  :new.tgt_collector_name       := trim(:new.tgt_collector_name);
  :new.tgt_payment_term_name    := trim(:new.tgt_payment_term_name);
  :new.tgt_credit_currency      := upper(trim(:new.tgt_credit_currency));
  :new.tgt_warehouse_code       := upper(trim(:new.tgt_warehouse_code));
  :new.tgt_order_type_name      := trim(:new.tgt_order_type_name);
  :new.tgt_price_list_name      := trim(:new.tgt_price_list_name);
  :new.tgt_fob_point            := trim(:new.tgt_fob_point);
  :new.tgt_freight_term         := trim(:new.tgt_freight_term);
  :new.tgt_ship_via             := trim(:new.tgt_ship_via);
  :new.tgt_gsa_indicator        := upper(trim(:new.tgt_gsa_indicator));
  :new.tgt_tax_code             := trim(:new.tgt_tax_code);
  :new.tgt_awp_genie_rep        := trim(:new.tgt_awp_genie_rep);
  :new.tgt_awp_util_rep         := trim(:new.tgt_awp_util_rep);
  :new.tgt_send_statements      := upper(trim(:new.tgt_send_statements));
  :new.tgt_statement_cycle_name := trim(:new.tgt_statement_cycle_name);
  :new.tgt_discount_terms       := upper(trim(:new.tgt_discount_terms));
  :new.tgt_override_terms       := upper(trim(:new.tgt_override_terms));
  :new.tgt_dunning_letters      := upper(trim(:new.tgt_dunning_letters));
  :new.tgt_dunning_letter_set   := trim(:new.tgt_dunning_letter_set);
  :new.tgt_autocash_rule_name   := trim(:new.tgt_autocash_rule_name);
  :new.tgt_grouping_rule_name   := trim(:new.tgt_grouping_rule_name);
  :new.tgt_gl_rec_concat        := upper(trim(:new.tgt_gl_rec_concat));
  :new.tgt_gl_rev_concat        := upper(trim(:new.tgt_gl_rev_concat));
  :new.tgt_gl_tax_concat        := upper(trim(:new.tgt_gl_tax_concat));
  :new.tgt_gl_freight_concat    := upper(trim(:new.tgt_gl_freight_concat));

  if updating then
    :new.scope_class        := :old.scope_class;
    :new.site_ref_code      := :old.site_ref_code;
    :new.tgt_site_use_code  := :old.tgt_site_use_code;
    :new.tgt_account_number := :old.tgt_account_number;
    if not xxcr_ctx_pkg.is_system_update then
      l_biz_changed :=
           nvl(:new.include_yn, '~')                 <> nvl(:old.include_yn, '~')
        or nvl(:new.tgt_location_code, '~')          <> nvl(:old.tgt_location_code, '~')
        or nvl(:new.tgt_primary_flag, '~')           <> nvl(:old.tgt_primary_flag, '~')
        or nvl(:new.tgt_bill_to_location_code, '~')  <> nvl(:old.tgt_bill_to_location_code, '~')
        or nvl(:new.tgt_payment_term_name, '~')      <> nvl(:old.tgt_payment_term_name, '~')
        or nvl(:new.tgt_salesrep_name, '~')          <> nvl(:old.tgt_salesrep_name, '~')
        or nvl(:new.tgt_order_type_name, '~')        <> nvl(:old.tgt_order_type_name, '~')
        or nvl(:new.tgt_price_list_name, '~')        <> nvl(:old.tgt_price_list_name, '~')
        or nvl(:new.tgt_warehouse_code, '~')         <> nvl(:old.tgt_warehouse_code, '~')
        or nvl(:new.tgt_fob_point, '~')              <> nvl(:old.tgt_fob_point, '~')
        or nvl(:new.tgt_freight_term, '~')           <> nvl(:old.tgt_freight_term, '~')
        or nvl(:new.tgt_tax_code, '~')               <> nvl(:old.tgt_tax_code, '~')
        or nvl(:new.tgt_tax_rounding_rule, '~')      <> nvl(:old.tgt_tax_rounding_rule, '~')
        or nvl(:new.tgt_tax_header_level_flag, '~')  <> nvl(:old.tgt_tax_header_level_flag, '~')
        or nvl(:new.tgt_gl_rec_concat, '~')          <> nvl(:old.tgt_gl_rec_concat, '~')
        or nvl(:new.tgt_gl_rev_concat, '~')          <> nvl(:old.tgt_gl_rev_concat, '~')
        or nvl(:new.tgt_gl_tax_concat, '~')          <> nvl(:old.tgt_gl_tax_concat, '~')
        or nvl(:new.tgt_gl_freight_concat, '~')      <> nvl(:old.tgt_gl_freight_concat, '~')
        or nvl(:new.tgt_profile_class_name, '~')     <> nvl(:old.tgt_profile_class_name, '~')
        or nvl(:new.tgt_collector_name, '~')         <> nvl(:old.tgt_collector_name, '~')
        or nvl(:new.tgt_credit_checking, '~')        <> nvl(:old.tgt_credit_checking, '~')
        or nvl(:new.tgt_credit_hold, '~')            <> nvl(:old.tgt_credit_hold, '~')
        or nvl(:new.tgt_credit_currency, '~')        <> nvl(:old.tgt_credit_currency, '~')
        or nvl(:new.tgt_overall_credit_limit, -999999999.9999) <> nvl(:old.tgt_overall_credit_limit, -999999999.9999)
        or nvl(:new.tgt_trx_credit_limit, -999999999.9999)     <> nvl(:old.tgt_trx_credit_limit, -999999999.9999)
        or nvl(:new.tgt_tax_reference, '~')          <> nvl(:old.tgt_tax_reference, '~')
        or nvl(:new.tgt_dff_context, '~')            <> nvl(:old.tgt_dff_context, '~')
        or nvl(:new.tgt_awp_genie_rep, '~')          <> nvl(:old.tgt_awp_genie_rep, '~')
        or nvl(:new.tgt_awp_util_rep, '~')           <> nvl(:old.tgt_awp_util_rep, '~')
        or nvl(:new.tgt_eu_vat_val, '~')             <> nvl(:old.tgt_eu_vat_val, '~')
        or nvl(:new.tgt_legacy_cust_num, '~')        <> nvl(:old.tgt_legacy_cust_num, '~')
        or nvl(:new.tgt_repository_id, '~')          <> nvl(:old.tgt_repository_id, '~')
        or nvl(:new.tgt_ship_via, '~')               <> nvl(:old.tgt_ship_via, '~')
        or nvl(:new.tgt_gsa_indicator, '~')          <> nvl(:old.tgt_gsa_indicator, '~')
        or nvl(:new.tgt_send_statements, '~')        <> nvl(:old.tgt_send_statements, '~')
        or nvl(:new.tgt_statement_cycle_name, '~')   <> nvl(:old.tgt_statement_cycle_name, '~')
        or nvl(:new.tgt_discount_terms, '~')         <> nvl(:old.tgt_discount_terms, '~')
        or nvl(:new.tgt_override_terms, '~')         <> nvl(:old.tgt_override_terms, '~')
        or nvl(:new.tgt_dunning_letters, '~')        <> nvl(:old.tgt_dunning_letters, '~')
        or nvl(:new.tgt_dunning_letter_set, '~')     <> nvl(:old.tgt_dunning_letter_set, '~')
        or nvl(:new.tgt_autocash_rule_name, '~')     <> nvl(:old.tgt_autocash_rule_name, '~')
        or nvl(:new.tgt_grouping_rule_name, '~')     <> nvl(:old.tgt_grouping_rule_name, '~')
        or nvl(:new.tgt_credit_rating, '~')          <> nvl(:old.tgt_credit_rating, '~')
        or nvl(:new.tgt_risk_code, '~')              <> nvl(:old.tgt_risk_code, '~')
        or nvl(:new.tgt_tolerance, -999999999.9999)  <> nvl(:old.tgt_tolerance, -999999999.9999)
        or nvl(:new.user_notes, '~')                 <> nvl(:old.user_notes, '~');
      if l_biz_changed then
        :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
        :new.user_updated_at := systimestamp;
        insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
        values (:new.project_id, 'SITE_USE', :new.stg_site_use_id, :new.user_updated_by);
      end if;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_cnt_biu_trg
before insert or update on xxcr_stg_contacts
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn             := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_primary_flag       := upper(trim(nvl(:new.tgt_primary_flag, 'N')));
  :new.tgt_first_name         := trim(:new.tgt_first_name);
  :new.tgt_last_name          := trim(:new.tgt_last_name);
  :new.tgt_job_title          := trim(:new.tgt_job_title);
  :new.tgt_department         := trim(:new.tgt_department);
  :new.tgt_email_address      := lower(trim(:new.tgt_email_address));
  :new.tgt_phone_country_code := trim(:new.tgt_phone_country_code);
  :new.tgt_phone_area_code    := trim(:new.tgt_phone_area_code);
  :new.tgt_phone_number       := trim(:new.tgt_phone_number);
  :new.tgt_mobile_number      := trim(:new.tgt_mobile_number);
  :new.tgt_fax_number         := trim(:new.tgt_fax_number);

  if updating then
    :new.contact_ref_code   := :old.contact_ref_code;
    :new.site_ref_code      := :old.site_ref_code;
    :new.tgt_account_number := :old.tgt_account_number;
    if not xxcr_ctx_pkg.is_system_update then
      l_biz_changed :=
           nvl(:new.include_yn, '~')             <> nvl(:old.include_yn, '~')
        or nvl(:new.tgt_first_name, '~')         <> nvl(:old.tgt_first_name, '~')
        or nvl(:new.tgt_last_name, '~')          <> nvl(:old.tgt_last_name, '~')
        or nvl(:new.tgt_job_title, '~')          <> nvl(:old.tgt_job_title, '~')
        or nvl(:new.tgt_department, '~')         <> nvl(:old.tgt_department, '~')
        or nvl(:new.tgt_primary_flag, '~')       <> nvl(:old.tgt_primary_flag, '~')
        or nvl(:new.tgt_responsibilities, '~')   <> nvl(:old.tgt_responsibilities, '~')
        or nvl(:new.tgt_email_address, '~')      <> nvl(:old.tgt_email_address, '~')
        or nvl(:new.tgt_phone_country_code, '~') <> nvl(:old.tgt_phone_country_code, '~')
        or nvl(:new.tgt_phone_area_code, '~')    <> nvl(:old.tgt_phone_area_code, '~')
        or nvl(:new.tgt_phone_number, '~')       <> nvl(:old.tgt_phone_number, '~')
        or nvl(:new.tgt_phone_extension, '~')    <> nvl(:old.tgt_phone_extension, '~')
        or nvl(:new.tgt_mobile_number, '~')      <> nvl(:old.tgt_mobile_number, '~')
        or nvl(:new.tgt_fax_number, '~')         <> nvl(:old.tgt_fax_number, '~')
        or nvl(:new.user_notes, '~')             <> nvl(:old.user_notes, '~');
      if l_biz_changed then
        :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
        :new.user_updated_at := systimestamp;
        insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
        values (:new.project_id, 'CONTACT', :new.stg_contact_id, :new.user_updated_by);
      end if;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_pa_biu_trg
before insert or update on xxcr_stg_profile_amts
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn        := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_currency_code := upper(trim(:new.tgt_currency_code));
  if updating then
    :new.profile_level      := :old.profile_level;
    :new.site_ref_code      := :old.site_ref_code;
    :new.src_currency_code  := :old.src_currency_code;
    :new.tgt_account_number := :old.tgt_account_number;
    l_biz_changed :=
         nvl(:new.tgt_overall_credit_limit, -999999999.9999) <> nvl(:old.tgt_overall_credit_limit, -999999999.9999)
      or nvl(:new.tgt_trx_credit_limit, -999999999.9999)     <> nvl(:old.tgt_trx_credit_limit, -999999999.9999)
      or nvl(:new.tgt_currency_code, '~')                    <> nvl(:old.tgt_currency_code, '~')
      or nvl(:new.tgt_exchange_rate_type, '~')               <> nvl(:old.tgt_exchange_rate_type, '~')
      or nvl(:new.tgt_min_stmt_amt, -999999999.9999)         <> nvl(:old.tgt_min_stmt_amt, -999999999.9999)
      or nvl(:new.tgt_min_dunning_amt, -999999999.9999)      <> nvl(:old.tgt_min_dunning_amt, -999999999.9999)
      or nvl(:new.include_yn, '~')                           <> nvl(:old.include_yn, '~')
      or nvl(:new.user_notes, '~')                           <> nvl(:old.user_notes, '~');
    if l_biz_changed then
      :new.modified_yn := 'Y';
    end if;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    :new.updated_at := systimestamp;
    if not xxcr_ctx_pkg.is_system_update and l_biz_changed then
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
      insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
      values (:new.project_id, 'PROFILE_AMT', :new.stg_prof_amt_id, :new.user_updated_by);
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_rel_biu_trg
before insert or update on xxcr_stg_acct_relates
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn          := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_bill_to_flag    := upper(trim(nvl(:new.tgt_bill_to_flag, 'N')));
  :new.tgt_ship_to_flag    := upper(trim(nvl(:new.tgt_ship_to_flag, 'N')));
  :new.tgt_reciprocal_flag := upper(trim(nvl(:new.tgt_reciprocal_flag, 'N')));
  if updating then
    :new.src_account_number      := :old.src_account_number;
    :new.src_related_account_num := :old.src_related_account_num;
    l_biz_changed :=
         nvl(:new.tgt_bill_to_flag, '~')      <> nvl(:old.tgt_bill_to_flag, '~')
      or nvl(:new.tgt_ship_to_flag, '~')      <> nvl(:old.tgt_ship_to_flag, '~')
      or nvl(:new.tgt_reciprocal_flag, '~')   <> nvl(:old.tgt_reciprocal_flag, '~')
      or nvl(:new.tgt_relationship_type, '~') <> nvl(:old.tgt_relationship_type, '~')
      or nvl(:new.tgt_comments, '~')          <> nvl(:old.tgt_comments, '~')
      or nvl(:new.include_yn, '~')            <> nvl(:old.include_yn, '~')
      or nvl(:new.user_notes, '~')            <> nvl(:old.user_notes, '~');
    if l_biz_changed then
      :new.modified_yn := 'Y';
    end if;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    :new.updated_at := systimestamp;
    if not xxcr_ctx_pkg.is_system_update and l_biz_changed then
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
      insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
      values (:new.project_id, 'ACCT_RELATE', :new.stg_relate_id, :new.user_updated_by);
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_pmt_biu_trg
before insert or update on xxcr_stg_payment_instr
for each row
declare
  l_biz_changed boolean := false;
begin
  :new.include_yn       := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_primary_flag := upper(trim(:new.tgt_primary_flag));
  if updating then
    :new.assignment_source        := :old.assignment_source;
    :new.instrument_type          := :old.instrument_type;
    :new.masked_account_or_method := :old.masked_account_or_method;
    l_biz_changed :=
         nvl(:new.tgt_primary_flag, '~')        <> nvl(:old.tgt_primary_flag, '~')
      or nvl(:new.tgt_order_of_pref, -1)        <> nvl(:old.tgt_order_of_pref, -1)
      or nvl(:new.tgt_receipt_method_name, '~') <> nvl(:old.tgt_receipt_method_name, '~')
      or nvl(:new.include_yn, '~')              <> nvl(:old.include_yn, '~')
      or nvl(:new.user_notes, '~')              <> nvl(:old.user_notes, '~');
    if l_biz_changed then
      :new.modified_yn := 'Y';
    end if;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    :new.updated_at := systimestamp;
    if not xxcr_ctx_pkg.is_system_update and l_biz_changed then
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
      insert into xxcr_stg_edit_log (project_id, entity_level, stg_row_id, edited_by)
      values (:new.project_id, 'PAYMENT_INSTR', :new.stg_pmt_id, :new.user_updated_by);
    end if;
  end if;
end;
/

-- 4. D1 Cleanup BEFORE H3 Constraint Replacement (C3)
declare
  l_del_cnt pls_integer := 0;
  l_bad_cnt pls_integer := 0;
  l_ck_cnt  pls_integer := 0;
begin
  delete from xxcr_project_access
   where project_id = 1
     and user_name = 'APEX.CONV'
     and project_role_code = 'ROLLOUT_ADMIN';
  l_del_cnt := sql%rowcount;

  if l_del_cnt > 0 then
    insert into xxcr_access_audit (actor, event_code, subject_user, project_id, details)
    values (
      user,
      'PROJECT_ACCESS_REVOKED',
      'APEX.CONV',
      1,
      'Wave 1 D1/H3 cleanup: removed Project 1 ROLLOUT_ADMIN override (reverts to global DATA_STEWARD).'
    );
  end if;
  commit;

  -- Pre-check for any remaining ROLLOUT_ADMIN or escalated per-project overrides
  select count(*)
    into l_bad_cnt
    from xxcr_project_access pa, xxcr_app_users u
   where u.user_name = pa.user_name
     and (pa.project_role_code = 'ROLLOUT_ADMIN'
          or (pa.enabled_yn = 'Y' and
              decode(pa.project_role_code,'FINANCE_APPROVER',3,'DATA_STEWARD',2,'VIEWER',1,9)
              > decode(u.role_code,'ROLLOUT_ADMIN',4,'FINANCE_APPROVER',3,'DATA_STEWARD',2,'VIEWER',1,0)));

  if l_bad_cnt > 0 then
    raise_application_error(-20534, 'Pre-check failed: ' || l_bad_cnt || ' xxcr_project_access row(s) still violate H3 role rules.');
  end if;

  select count(*)
    into l_ck_cnt
    from user_constraints
   where table_name = 'XXCR_PROJECT_ACCESS'
     and constraint_name = 'XXCR_PROJ_ACC_ROLE_CK';

  if l_ck_cnt > 0 then
    execute immediate 'alter table xxcr_project_access drop constraint xxcr_proj_acc_role_ck';
  end if;

  execute immediate q'[alter table xxcr_project_access add constraint xxcr_proj_acc_role_ck check (project_role_code in ('FINANCE_APPROVER', 'DATA_STEWARD', 'VIEWER'))]';
end;
/

-- =============================================================================
-- 16_xxcr_wave5_security_and_integrity.sql
-- App 600 (CUST-ROLLOUT / XXCR_*) Remediation Plan v3 — Wave 1:
--   1. C3: Expand XXCR_STG_SU_CODE_CK to all 15 standard EBS AR site_use_codes
--   2. C1/H6: Add SNAPSHOT_REVISION, EXCLUDED_REASON, AUTO_EXCLUDED_BY + backfill
--   3. M1/H3: Add 13 missing FK indexes + partial unique index for NEW_ACCT
--   4. C1: Recreate all 7 XXCR_STG_*_BIU_TRG triggers with business-column diff guard
--   5. H1/M2/D3/M12: Compile updated XXCR_SECURITY_PKG body (@@14_xxcr_sec_role_cap.sql)
--   6. C1/C3/H6/H8/M5: Compile updated XXCR_ROLLOUT_PKG (@@02_xxcr_packages.sql)
--   7. M11: Gather table optimizer statistics across all non-temporary XXCR% tables
-- Target: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- NOTE: Standalone App 600 / XXCR_* ONLY. Never modifies App 500, CNV_*, or XXDC_*.
-- =============================================================================
set define off
set sqlblanklines on

prompt === Wave 1 / Section 1: Schema Columns, Constraints & Indexes ===
declare
  l_ck_cnt pls_integer;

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

  procedure add_ck(p_tbl in varchar2, p_ck in varchar2, p_expr in varchar2) is
    l_cnt pls_integer;
  begin
    select count(*)
      into l_cnt
      from user_constraints
     where table_name = upper(p_tbl)
       and constraint_name = upper(p_ck);
    if l_cnt = 0 then
      execute immediate 'alter table ' || p_tbl || ' add constraint ' || p_ck || ' check (' || p_expr || ')';
    end if;
  end add_ck;

  procedure add_ix(p_ix in varchar2, p_ddl in varchar2) is
    l_cnt pls_integer;
  begin
    select count(*)
      into l_cnt
      from user_indexes
     where index_name = upper(p_ix);
    if l_cnt = 0 then
      execute immediate p_ddl;
    end if;
  end add_ix;
begin
  -- 1.1 C3: Expand XXCR_STG_SU_CODE_CK to all standard EBS AR site_use_codes
  select count(*)
    into l_ck_cnt
    from user_constraints
   where table_name = 'XXCR_STG_SITE_USES'
     and constraint_name = 'XXCR_STG_SU_CODE_CK';
  if l_ck_cnt > 0 then
    execute immediate 'alter table xxcr_stg_site_uses drop constraint xxcr_stg_su_code_ck';
  end if;
  execute immediate q'[alter table xxcr_stg_site_uses add constraint xxcr_stg_su_code_ck check (tgt_site_use_code in ('BILL_TO','SHIP_TO','STMTS','DUN','LEGAL','SOLD_TO','DELIVER_TO','DRAWEE','INV','ACK','BOL','LATE_CHARGE','SELF_SERVICE_USER','MARKET','INSTALL_AT'))]';

  -- 1.2 C1 / H6: SNAPSHOT_REVISION on XXCR_PROJECTS
  add_col('xxcr_projects', 'snapshot_revision', 'number default 1 not null');

  -- 1.3 H6: EXCLUDED_REASON on all 7 staging tables
  add_col('xxcr_stg_customers',     'excluded_reason', 'varchar2(30)');
  add_col('xxcr_stg_sites',         'excluded_reason', 'varchar2(30)');
  add_col('xxcr_stg_site_uses',     'excluded_reason', 'varchar2(30)');
  add_col('xxcr_stg_contacts',      'excluded_reason', 'varchar2(30)');
  add_col('xxcr_stg_profile_amts',  'excluded_reason', 'varchar2(30)');
  add_col('xxcr_stg_acct_relates',  'excluded_reason', 'varchar2(30)');
  add_col('xxcr_stg_payment_instr', 'excluded_reason', 'varchar2(30)');

  add_ck('xxcr_stg_customers',     'xxcr_stg_cust_excl_rsn_ck',  q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');
  add_ck('xxcr_stg_sites',         'xxcr_stg_sites_excl_rsn_ck', q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');
  add_ck('xxcr_stg_site_uses',     'xxcr_stg_su_excl_rsn_ck',    q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');
  add_ck('xxcr_stg_contacts',      'xxcr_stg_cnt_excl_rsn_ck',   q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');
  add_ck('xxcr_stg_profile_amts',  'xxcr_stg_pa_excl_rsn_ck',    q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');
  add_ck('xxcr_stg_acct_relates',  'xxcr_stg_rel_excl_rsn_ck',   q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');
  add_ck('xxcr_stg_payment_instr', 'xxcr_stg_pmt_excl_rsn_ck',   q'[excluded_reason is null or excluded_reason in ('DUPLICATE','MANUAL','AUTO_CASCADE')]');

  -- 1.4 H6: AUTO_EXCLUDED_BY on the 6 child staging tables
  add_col('xxcr_stg_sites',         'auto_excluded_by', 'varchar2(20)');
  add_col('xxcr_stg_site_uses',     'auto_excluded_by', 'varchar2(20)');
  add_col('xxcr_stg_contacts',      'auto_excluded_by', 'varchar2(20)');
  add_col('xxcr_stg_profile_amts',  'auto_excluded_by', 'varchar2(20)');
  add_col('xxcr_stg_acct_relates',  'auto_excluded_by', 'varchar2(20)');
  add_col('xxcr_stg_payment_instr', 'auto_excluded_by', 'varchar2(20)');

  add_ck('xxcr_stg_sites',         'xxcr_stg_sites_auto_ex_ck', q'[auto_excluded_by is null or auto_excluded_by in ('ACCOUNT','SITE','SITE_USE')]');
  add_ck('xxcr_stg_site_uses',     'xxcr_stg_su_auto_ex_ck',    q'[auto_excluded_by is null or auto_excluded_by in ('ACCOUNT','SITE','SITE_USE')]');
  add_ck('xxcr_stg_contacts',      'xxcr_stg_cnt_auto_ex_ck',   q'[auto_excluded_by is null or auto_excluded_by in ('ACCOUNT','SITE','SITE_USE')]');
  add_ck('xxcr_stg_profile_amts',  'xxcr_stg_pa_auto_ex_ck',    q'[auto_excluded_by is null or auto_excluded_by in ('ACCOUNT','SITE','SITE_USE')]');
  add_ck('xxcr_stg_acct_relates',  'xxcr_stg_rel_auto_ex_ck',   q'[auto_excluded_by is null or auto_excluded_by in ('ACCOUNT','SITE','SITE_USE')]');
  add_ck('xxcr_stg_payment_instr', 'xxcr_stg_pmt_auto_ex_ck',   q'[auto_excluded_by is null or auto_excluded_by in ('ACCOUNT','SITE','SITE_USE')]');

  -- 1.5 M1: 13 Missing Leading-Column FK Indexes
  add_ix('xxcr_proj_acc_fk2_ix', 'create index xxcr_proj_acc_fk2_ix on xxcr_project_access(user_name)');
  add_ix('xxcr_stg_rel_fk2_ix',  'create index xxcr_stg_rel_fk2_ix on xxcr_stg_acct_relates(stg_cust_id)');
  add_ix('xxcr_stg_rel_fk3_ix',  'create index xxcr_stg_rel_fk3_ix on xxcr_stg_acct_relates(related_stg_cust_id)');
  add_ix('xxcr_stg_cnt_fk2_ix',  'create index xxcr_stg_cnt_fk2_ix on xxcr_stg_contacts(stg_cust_id)');
  add_ix('xxcr_stg_cnt_fk3_ix',  'create index xxcr_stg_cnt_fk3_ix on xxcr_stg_contacts(stg_site_id)');
  add_ix('xxcr_stg_pmt_fk2_ix',  'create index xxcr_stg_pmt_fk2_ix on xxcr_stg_payment_instr(stg_cust_id)');
  add_ix('xxcr_stg_pmt_fk3_ix',  'create index xxcr_stg_pmt_fk3_ix on xxcr_stg_payment_instr(stg_site_use_id)');
  add_ix('xxcr_stg_pa_fk2_ix',   'create index xxcr_stg_pa_fk2_ix on xxcr_stg_profile_amts(stg_cust_id)');
  add_ix('xxcr_stg_pa_fk3_ix',   'create index xxcr_stg_pa_fk3_ix on xxcr_stg_profile_amts(stg_site_use_id)');
  add_ix('xxcr_stg_sites_fk2_ix','create index xxcr_stg_sites_fk2_ix on xxcr_stg_sites(stg_cust_id)');
  add_ix('xxcr_stg_su_fk2_ix',   'create index xxcr_stg_su_fk2_ix on xxcr_stg_site_uses(stg_cust_id)');
  add_ix('xxcr_stg_su_fk3_ix',   'create index xxcr_stg_su_fk3_ix on xxcr_stg_site_uses(stg_site_id)');
  add_ix('xxcr_xls_imp_fk1_ix',  'create index xxcr_xls_imp_fk1_ix on xxcr_xls_imports(project_id)');

  -- 1.6 H3: Partial Unique Index on NEW_ACCT Target Account Numbers
  add_ix(
    'xxcr_stg_cust_new_acct_uk1',
    q'[create unique index xxcr_stg_cust_new_acct_uk1 on xxcr_stg_customers (
         case when action_code = 'NEW_ACCT' and include_yn = 'Y' and trim(tgt_account_number) is not null then project_id end,
         case when action_code = 'NEW_ACCT' and include_yn = 'Y' and trim(tgt_account_number) is not null then upper(trim(tgt_account_number)) end
       )]'
  );
end;
/

-- 1.7 Backfill any legacy [AUTO-EXCLUDED: ...] user_notes tags into dedicated columns (system-update safe)
begin
  xxcr_ctx_pkg.begin_system_update;

  update xxcr_stg_sites
     set excluded_reason  = 'AUTO_CASCADE',
         auto_excluded_by = 'ACCOUNT',
         user_notes       = trim(replace(user_notes, '[AUTO-EXCLUDED: Account]', ''))
   where user_notes like '%[AUTO-EXCLUDED:%';

  update xxcr_stg_site_uses
     set excluded_reason  = 'AUTO_CASCADE',
         auto_excluded_by = case when instr(user_notes, '[AUTO-EXCLUDED: Account]') > 0 then 'ACCOUNT' else 'SITE' end,
         user_notes       = trim(replace(replace(user_notes, '[AUTO-EXCLUDED: Account]', ''), '[AUTO-EXCLUDED: Site]', ''))
   where user_notes like '%[AUTO-EXCLUDED:%';

  update xxcr_stg_contacts
     set excluded_reason  = 'AUTO_CASCADE',
         auto_excluded_by = case when instr(user_notes, '[AUTO-EXCLUDED: Account]') > 0 then 'ACCOUNT' else 'SITE' end,
         user_notes       = trim(replace(replace(user_notes, '[AUTO-EXCLUDED: Account]', ''), '[AUTO-EXCLUDED: Site]', ''))
   where user_notes like '%[AUTO-EXCLUDED:%';

  update xxcr_stg_profile_amts
     set excluded_reason  = 'AUTO_CASCADE',
         auto_excluded_by = 'ACCOUNT',
         user_notes       = trim(replace(user_notes, '[AUTO-EXCLUDED: Account]', ''))
   where user_notes like '%[AUTO-EXCLUDED:%';

  update xxcr_stg_acct_relates
     set excluded_reason  = 'AUTO_CASCADE',
         auto_excluded_by = 'ACCOUNT',
         user_notes       = trim(replace(user_notes, '[AUTO-EXCLUDED: Account]', ''))
   where user_notes like '%[AUTO-EXCLUDED:%';

  update xxcr_stg_payment_instr
     set excluded_reason  = 'AUTO_CASCADE',
         auto_excluded_by = 'ACCOUNT',
         user_notes       = trim(replace(user_notes, '[AUTO-EXCLUDED: Account]', ''))
   where user_notes like '%[AUTO-EXCLUDED:%';

  commit;
  xxcr_ctx_pkg.end_system_update;
exception
  when others then
    xxcr_ctx_pkg.end_system_update;
    raise;
end;
/

prompt === Wave 1 / Section 2: Diff-Guarded BIU Triggers (C1) ===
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

  if :new.action_code = 'EXTEND_OU' and :new.src_account_number is not null then
    :new.tgt_account_number := :new.src_account_number;
  else
    :new.tgt_account_number := trim(:new.tgt_account_number);
  end if;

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
  :new.tgt_gl_rec_concat        := trim(:new.tgt_gl_rec_concat);
  :new.tgt_gl_rev_concat        := trim(:new.tgt_gl_rev_concat);
  :new.tgt_gl_tax_concat        := trim(:new.tgt_gl_tax_concat);
  :new.tgt_gl_freight_concat    := trim(:new.tgt_gl_freight_concat);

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

prompt === Wave 1 / Section 3: Compile Updated XXCR_SECURITY_PKG Body (H1, D3/M2, M12) ===
@@14_xxcr_sec_role_cap.sql

prompt === Wave 1 / Section 4: Compile Updated XXCR_ROLLOUT_PKG (C1, C3, H6, H8, M5) ===
@@02_xxcr_packages.sql

prompt === Wave 1 / Section 5: Recompile Dependent Packages & Gather Optimizer Statistics (M11) ===
alter package xxcr_ai_pkg compile body;

begin
  for r in (
    select table_name
      from user_tables
     where table_name like 'XXCR%'
       and nvl(temporary, 'N') = 'N'
     order by table_name
  ) loop
    dbms_stats.gather_table_stats(ownname => user, tabname => r.table_name);
  end loop;
end;
/

show errors

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID';

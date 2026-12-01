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

-- 3. Update all 7 BIU triggers to stamp user_updated_by/user_updated_at ONLY outside system updates
create or replace trigger xxcr_stg_cust_biu_trg
before insert or update on xxcr_stg_customers
for each row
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
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_sites_biu_trg
before insert or update on xxcr_stg_sites
for each row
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
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_su_biu_trg
before insert or update on xxcr_stg_site_uses
for each row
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
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_cnt_biu_trg
before insert or update on xxcr_stg_contacts
for each row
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
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_pa_biu_trg
before insert or update on xxcr_stg_profile_amts
for each row
begin
  :new.include_yn        := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_currency_code := upper(trim(:new.tgt_currency_code));
  if updating then
    :new.profile_level      := :old.profile_level;
    :new.site_ref_code      := :old.site_ref_code;
    :new.src_currency_code  := :old.src_currency_code;
    :new.tgt_account_number := :old.tgt_account_number;
    if nvl(:new.tgt_overall_credit_limit, -1) != nvl(:old.tgt_overall_credit_limit, -1)
       or nvl(:new.tgt_trx_credit_limit, -1) != nvl(:old.tgt_trx_credit_limit, -1)
       or nvl(:new.tgt_currency_code, '~') != nvl(:old.tgt_currency_code, '~')
       or :new.include_yn != :old.include_yn then
      :new.modified_yn := 'Y';
    end if;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    :new.updated_at := systimestamp;
    if not xxcr_ctx_pkg.is_system_update then
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_rel_biu_trg
before insert or update on xxcr_stg_acct_relates
for each row
begin
  :new.include_yn          := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_bill_to_flag    := upper(trim(nvl(:new.tgt_bill_to_flag, 'N')));
  :new.tgt_ship_to_flag    := upper(trim(nvl(:new.tgt_ship_to_flag, 'N')));
  :new.tgt_reciprocal_flag := upper(trim(nvl(:new.tgt_reciprocal_flag, 'N')));
  if updating then
    :new.src_account_number      := :old.src_account_number;
    :new.src_related_account_num := :old.src_related_account_num;
    if :new.tgt_bill_to_flag != :old.tgt_bill_to_flag
       or :new.tgt_ship_to_flag != :old.tgt_ship_to_flag
       or :new.tgt_reciprocal_flag != :old.tgt_reciprocal_flag
       or :new.include_yn != :old.include_yn then
      :new.modified_yn := 'Y';
    end if;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    :new.updated_at := systimestamp;
    if not xxcr_ctx_pkg.is_system_update then
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
    end if;
  end if;
end;
/

create or replace trigger xxcr_stg_pmt_biu_trg
before insert or update on xxcr_stg_payment_instr
for each row
begin
  :new.include_yn       := upper(trim(nvl(:new.include_yn, 'Y')));
  :new.tgt_primary_flag := upper(trim(:new.tgt_primary_flag));
  if updating then
    :new.assignment_source        := :old.assignment_source;
    :new.instrument_type          := :old.instrument_type;
    :new.masked_account_or_method := :old.masked_account_or_method;
    if nvl(:new.tgt_primary_flag, '~') != nvl(:old.tgt_primary_flag, '~')
       or nvl(:new.tgt_order_of_pref, -1) != nvl(:old.tgt_order_of_pref, -1)
       or nvl(:new.tgt_receipt_method_name, '~') != nvl(:old.tgt_receipt_method_name, '~')
       or :new.include_yn != :old.include_yn then
      :new.modified_yn := 'Y';
    end if;
    :new.updated_by := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    :new.updated_at := systimestamp;
    if not xxcr_ctx_pkg.is_system_update then
      :new.user_updated_by := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
      :new.user_updated_at := systimestamp;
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

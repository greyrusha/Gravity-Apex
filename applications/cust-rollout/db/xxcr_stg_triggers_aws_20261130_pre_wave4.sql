trigger xxcr_stg_cnt_biu_trg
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
trigger xxcr_stg_cust_biu_trg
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
trigger xxcr_stg_pa_biu_trg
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
trigger xxcr_stg_pmt_biu_trg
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
trigger xxcr_stg_rel_biu_trg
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
trigger xxcr_stg_sites_biu_trg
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
trigger xxcr_stg_su_biu_trg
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

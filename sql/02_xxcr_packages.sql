set define off
whenever sqlerror exit failure rollback

-- =============================================================================
-- 02_xxcr_packages.sql
-- Oracle APEX 26.2 Customer Rollout Workbench (XXCR_ROLLOUT_PKG)
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- Source EBS DB link is selected per project. Remote SQL retains its DRIVING_SITE hints.
-- =============================================================================

declare
  l_pk_name user_constraints.constraint_name%type;
  l_pk_columns pls_integer;
  l_pk_matches pls_integer;

  procedure add_column_if_missing(
    p_table in varchar2, p_column in varchar2, p_definition in varchar2
  ) is
    l_count pls_integer;
  begin
    select count(*) into l_count
      from user_tab_columns c
     where c.table_name = upper(p_table)
       and c.column_name = upper(p_column);
    if l_count = 0 then
      execute immediate 'alter table ' || p_table || ' add (' || p_column || ' ' || p_definition || ')';
    end if;
  end add_column_if_missing;

  procedure ensure_ref_lov_index(p_index in varchar2, p_ddl in varchar2) is
    l_count pls_integer;
  begin
    select count(*) into l_count
      from user_ind_columns c
     where c.table_name = 'XXCR_EBS_REF_LOVS'
       and c.index_name = upper(p_index)
       and c.column_position = 1
       and c.column_name = 'DB_LINK_NAME';
    if l_count = 0 then
      begin
        execute immediate 'drop index ' || p_index;
      exception
        when others then
          if sqlcode <> -1418 then
            raise;
          end if;
      end;
      execute immediate p_ddl;
    end if;
  end ensure_ref_lov_index;
begin
  add_column_if_missing('xxcr_ebs_ou_cache', 'db_link_name', q'[varchar2(128) default 'ADG' not null]');
  select max(c.constraint_name), count(cc.column_name),
         count(case when cc.column_name in ('DB_LINK_NAME', 'ORG_ID') then 1 end)
    into l_pk_name, l_pk_columns, l_pk_matches
    from user_constraints c
    left join user_cons_columns cc
      on cc.constraint_name = c.constraint_name and cc.table_name = c.table_name
   where c.table_name = 'XXCR_EBS_OU_CACHE'
     and c.constraint_type = 'P';

  if l_pk_columns <> 2 or l_pk_matches <> 2 then
    if l_pk_name is not null then
      execute immediate 'alter table xxcr_ebs_ou_cache drop constraint '
        || dbms_assert.enquote_name(l_pk_name, false) || ' cascade drop index';
    end if;
    execute immediate 'alter table xxcr_ebs_ou_cache add constraint xxcr_ebs_ou_cache_pk primary key (db_link_name, org_id)';
  end if;

  add_column_if_missing('xxcr_ebs_ref_lovs', 'db_link_name', q'[varchar2(128) default 'ADG' not null]');
  ensure_ref_lov_index('xxcr_ebs_ref_lovs_uk1',
    'create unique index xxcr_ebs_ref_lovs_uk1 on xxcr_ebs_ref_lovs (db_link_name, domain_code, nvl(org_id, -1), return_value)');
  ensure_ref_lov_index('xxcr_ebs_ref_lovs_ix2',
    'create index xxcr_ebs_ref_lovs_ix2 on xxcr_ebs_ref_lovs (db_link_name, domain_code, org_id, upper(return_value))');

  add_column_if_missing('xxcr_projects', 'extracted_db_link_name', 'varchar2(128)');
  add_column_if_missing('xxcr_projects', 'extracted_src_org_id', 'number');
  add_column_if_missing('xxcr_stg_sites', 'src_invoice_email', 'varchar2(1000)');
  add_column_if_missing('xxcr_stg_sites', 'src_statement_email', 'varchar2(1000)');
  add_column_if_missing('xxcr_stg_sites', 'src_excel_stmt_email', 'varchar2(1000)');

  declare
    l_bg_cnt pls_integer;
  begin
    select count(*)
      into l_bg_cnt
      from user_tables t
     where t.table_name = 'XXCR_BG_PROGRESS';
    if l_bg_cnt = 0 then
      execute immediate q'[
        create table xxcr_bg_progress (
          project_id number        not null,
          job_type   varchar2(40)  not null,
          step_note  varchar2(400),
          started_at timestamp(6) with time zone default systimestamp not null,
          updated_at timestamp(6) with time zone default systimestamp not null,
          constraint xxcr_bg_progress_pk primary key (project_id)
        )
      ]';
    end if;
  end;
  execute immediate q'[
    update xxcr_projects
       set extracted_db_link_name = nvl(db_link_name, 'ADG'),
           extracted_src_org_id   = src_org_id,
           last_validate_at       = null
     where extracted_db_link_name is null
       and status not in ('DRAFT', 'EXTRACTING', 'CATCHING_UP', 'EXTRACT_ERROR')
       and (last_extract_at is not null or exists (
         select 1 from xxcr_stg_customers c where c.project_id = xxcr_projects.project_id
       ))
  ]';
  commit;
end;
/

create or replace package xxcr_rollout_pkg as

  -- Normalization & Hash Helpers
  function normalize_party_name(p_name in varchar2) return varchar2 deterministic;

  function normalize_address_key(
    p_country in varchar2,
    p_addr1   in varchar2,
    p_city    in varchar2,
    p_state   in varchar2,
    p_postal  in varchar2
  ) return varchar2 deterministic;

  function compute_addr_hash(
    p_country  in varchar2,
    p_addr1    in varchar2,
    p_addr2    in varchar2,
    p_addr3    in varchar2,
    p_addr4    in varchar2,
    p_city     in varchar2,
    p_state    in varchar2,
    p_province in varchar2,
    p_county   in varchar2,
    p_postal   in varchar2
  ) return varchar2 deterministic;

  function get_gl_segment(
    p_concat_segs in varchar2,
    p_seg_pos     in pls_integer default 1
  ) return varchar2 deterministic;

  function normalize_db_link(p_db_link_name in varchar2) return varchar2;
  function ebs_instance_code(p_db_link_name in varchar2) return varchar2;
  procedure assert_db_link_exists(p_db_link_name in varchar2);
  function active_project_db_link(p_project_id in number default null) return varchar2;
  procedure update_project_db_link(p_project_id in number, p_db_link_name in varchar2);

  function get_balancing_segment_num(
    p_coa_id in number,
    p_db_link_name in varchar2 default 'ADG'
  ) return pls_integer;

  function remap_gl_bsv(
    p_concat_segs in varchar2,
    p_new_bsv     in varchar2,
    p_bsv_seg_pos in pls_integer default 1
  ) return varchar2 deterministic;

  function normalize_product_line_filter(p_input in varchar2) return varchar2 deterministic;
  function is_valid_regex(p_pattern in varchar2) return boolean;

  -- Project & OU Metadata Management
  procedure refresh_ou_cache(p_db_link_name in varchar2 default 'ADG');
  procedure refresh_ebs_ref_lovs(p_db_link_name in varchar2 default 'ADG');
  procedure ensure_ebs_caches(p_db_link_name in varchar2);
  procedure sync_project_metadata(p_project_id in number);

  -- Immediate Pre-Save Row Validators (Returns NULL when valid, or error message text)
  function validate_cust_row(
    p_include_yn         in varchar2,
    p_action_code        in varchar2,
    p_tgt_party_name     in varchar2,
    p_tgt_account_number in varchar2,
    p_cust_class         in varchar2,
    p_profile_class      in varchar2,
    p_collector          in varchar2,
    p_payment_term       in varchar2,
    p_credit_curr        in varchar2,
    p_overall_limit      in varchar2,
    p_trx_limit          in varchar2,
    p_project_id         in number default null
  ) return varchar2;

  function validate_site_row(
    p_include_yn  in varchar2,
    p_country     in varchar2,
    p_address1    in varchar2,
    p_city        in varchar2,
    p_postal_code in varchar2,
    p_sales_curr  in varchar2 default null,
    p_rps_hold    in varchar2 default null,
    p_project_id  in number default null
  ) return varchar2;

  function validate_site_use_row(
    p_include_yn      in varchar2,
    p_primary_flag    in varchar2,
    p_location_code   in varchar2,
    p_profile_class   in varchar2,
    p_collector       in varchar2,
    p_payment_term    in varchar2,
    p_credit_curr     in varchar2,
    p_overall_limit   in varchar2,
    p_trx_limit       in varchar2,
    p_warehouse_code  in varchar2,
    p_order_type      in varchar2,
    p_price_list      in varchar2,
    p_tax_code        in varchar2,
    p_gl_rec          in varchar2,
    p_gl_rev          in varchar2,
    p_gl_tax          in varchar2,
    p_stmt_cycle      in varchar2 default null,
    p_dunning_set     in varchar2 default null,
    p_autocash_rule   in varchar2 default null,
    p_grouping_rule   in varchar2 default null,
    p_project_id      in number   default null,
    p_gl_freight      in varchar2 default null,
    p_tax_ref         in varchar2 default null
  ) return varchar2;

  function validate_prof_amt_row(
    p_include_yn      in varchar2,
    p_currency_code   in varchar2,
    p_overall_limit   in varchar2,
    p_trx_limit       in varchar2,
    p_project_id      in number default null
  ) return varchar2;

  function validate_contact_row(
    p_include_yn        in varchar2,
    p_primary_flag      in varchar2,
    p_first_name        in varchar2,
    p_last_name         in varchar2,
    p_email             in varchar2,
    p_validate_email_yn in varchar2 default 'Y'
  ) return varchar2;

  function validate_acct_relate_row(
    p_include_yn      in varchar2,
    p_bill_to_flag    in varchar2,
    p_ship_to_flag    in varchar2,
    p_reciprocal_flag in varchar2
  ) return varchar2;

  function validate_payment_instr_row(
    p_include_yn        in varchar2,
    p_primary_flag      in varchar2,
    p_order_of_pref     in varchar2,
    p_receipt_method    in varchar2,
    p_project_id        in number   default null,
    p_assignment_source in varchar2 default null
  ) return varchar2;
  procedure seed_default_project(p_project_id out number);
  procedure create_project(
    p_project_code    in  varchar2,
    p_project_name    in  varchar2,
    p_src_org_id      in  number,
    p_tgt_org_id      in  number   default null,
    p_tgt_bsv         in  varchar2 default null,
    p_awp_seg7_re     in  varchar2 default '^1[0-9]{3}$',
    p_active_months   in  number   default 36,
    p_description     in  varchar2 default null,
    p_new_project_id  out number,
    p_db_link_name    in  varchar2 default 'TMS'
  );
  procedure update_target_scope(
    p_project_id in number,
    p_tgt_org_id in number default null,
    p_tgt_bsv    in varchar2 default null
  );

  -- Project Work Guard & Core Extract from the project EBS link (100% DRIVING_SITE remote execution)
  procedure get_project_work_counts(
    p_project_id  in  number,
    p_mod_cnt     out number,
    p_dup_res_cnt out number,
    p_ack_cnt     out number
  );
  function get_unreviewed_ai_count(p_project_id in number) return number;
  procedure extract_project_data(
    p_project_id       in number,
    p_force_discard_yn in varchar2 default 'N'
  );
  function is_extract_running(p_project_id in number) return varchar2;
  function extract_status(p_project_id in number) return varchar2;
  procedure prepare_and_start_extract_job(
    p_project_id       in number,
    p_src_org_id       in number,
    p_db_link_name     in varchar2,
    p_awp_seg7_re      in varchar2 default '^1[0-9]{3}$',
    p_active_months    in number default 36,
    p_cust_name_like   in varchar2 default null,
    p_max_customers    in number default null,
    p_force_discard_yn in varchar2 default 'N'
  );
  procedure start_extract_job(
    p_project_id       in number,
    p_force_discard_yn in varchar2 default 'N'
  );
  procedure run_extract_job(
    p_project_id       in number,
    p_force_discard_yn in varchar2 default 'N',
    p_run_as           in varchar2 default null,
    p_mode             in varchar2 default 'FULL'
  );
  procedure catchup_project_data(p_project_id in number);
  procedure start_catchup_job(p_project_id in number);
  procedure clear_project_extract(
    p_project_id       in  number,
    p_force_discard_yn in  varchar2 default 'N',
    p_cleared_rows     out number
  );
  procedure delete_project(
    p_project_id       in  number,
    p_force_discard_yn in  varchar2 default 'N',
    p_next_project_id  out number
  );
  procedure enrich_project_api_data(
    p_project_id in number,
    p_wave_no    in number default null
  );
  procedure refresh_contact_responsibilities(p_project_id in number);
  procedure refresh_site_activity(p_project_id in number);
  procedure refresh_site_delivery_emails(
    p_project_id  in number,
    p_wave_no     in number default null,
    p_stg_site_id in number default null
  );

  -- Data Manipulation, Mapping & Delta Tracking
  procedure apply_mapping_rules(
    p_project_id in number,
    p_wave_no    in number default null
  );

  procedure bulk_manipulate_data(
    p_project_id       in number,
    p_new_bsv          in varchar2 default null,
    p_payment_term     in varchar2 default null,
    p_warehouse_code   in varchar2 default null,
    p_order_type       in varchar2 default null,
    p_price_list       in varchar2 default null,
    p_tax_code         in varchar2 default null,
    p_only_included    in varchar2 default 'Y',
    p_clean_non_tms_yn in varchar2 default 'N'
  );

  procedure sync_deltas(p_project_id in number);

  procedure cascade_exclusions(
    p_project_id in number,
    p_import_id  in number default null
  );

  -- "Find Duplicates" Engine & Resolution
  function is_resp_subset_yn(p_cand in varchar2, p_surv in varchar2) return varchar2 deterministic;
  procedure find_duplicates(p_project_id in number, p_bump_rev in boolean default false);
  function is_dup_scan_running(p_project_id in number) return varchar2;
  procedure assert_no_running_dup_scan_job(p_project_id in number);
  function dup_scan_status(p_project_id in number) return varchar2;
  procedure start_or_run_dup_scan(
    p_project_id   in  number,
    p_mode         out varchar2,
    p_message      out varchar2,
    p_bg_threshold in  number default 1000
  );
  procedure run_dup_scan_job(
    p_project_id in number,
    p_run_as     in varchar2 default null
  );

  procedure resolve_duplicate(
    p_dup_id in number,
    p_action in varchar2,
    p_note   in varchar2 default null,
    p_rescan in boolean  default true
  );

  procedure auto_exclude_dormant_duplicates(
    p_project_id   in number,
    p_excluded_cnt out number
  );

  -- 4-Stage Validation Engine & Maker-Checker Finance Acknowledgements
  function format_val401_invalid_value(
    p_country in varchar2, p_addr1 in varchar2, p_addr2 in varchar2,
    p_addr3 in varchar2, p_addr4 in varchar2, p_city in varchar2,
    p_state in varchar2, p_province in varchar2, p_county in varchar2, p_postal in varchar2
  ) return varchar2 deterministic;
  procedure validate_project(p_project_id in number);
  procedure refresh_val_rollup(p_project_id in number, p_stamp_validated_yn in varchar2 default 'N');

  procedure acknowledge_warning(
    p_error_id          in number,
    p_ack_yn            in varchar2,
    p_admin_override_yn in varchar2 default 'N',
    p_revalidate        in boolean  default true
  );

  procedure acknowledge_all_warnings(
    p_project_id        in  number,
    p_acked_cnt         out number,
    p_skipped_cnt       out number,
    p_admin_override_yn in  varchar2 default 'N'
  );

  procedure exclude_target_ou_existing(
    p_project_id        in  number,
    p_excl_site_use_cnt out number,
    p_excl_site_cnt     out number,
    p_excl_cust_cnt     out number,
    p_cascaded_cnt      out number
  );

  -- Connected Multi-Tab .xlsx Workbook Generator (Live Cross-Sheet Formulas)
  function generate_connected_xlsx(p_project_id in number) return blob;

  -- Excel Upload & Cell-Level Delta Application (via APEX_DATA_PARSER)
  function is_xls_import_running(
    p_project_id in number,
    p_wb_type    in varchar2 default 'ANY'
  ) return varchar2;

  procedure assert_no_running_xls_import_job(p_project_id in number);

  procedure process_excel_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_target_sheet      in  varchar2 default 'AUTO',
    p_import_id         out number,
    p_override_stale_yn in  varchar2 default 'N'
  );

  procedure start_or_run_excel_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_target_sheet      in  varchar2 default 'AUTO',
    p_override_stale_yn in  varchar2 default 'N',
    p_bg_threshold      in  number   default 1000,
    p_mode              out varchar2,
    p_import_id         out number,
    p_message           out varchar2
  );

  procedure run_excel_upload_job(
    p_project_id        in number,
    p_import_id         in number,
    p_target_sheet      in varchar2 default 'AUTO',
    p_override_stale_yn in varchar2 default 'N',
    p_run_as            in varchar2 default null
  );

  -- Workbook 1: Unified Duplicate & AI Review Workbook (.xlsx) & Reversible Merge
  function generate_dup_review_xlsx(p_project_id in number) return blob;

  procedure process_dup_review_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_override_stale_yn in  varchar2 default 'N',
    p_dup_import_id     out number,
    p_merged_cnt        out number,
    p_reversed_cnt      out number,
    p_error_cnt         out number
  );

  procedure start_or_run_dup_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_override_stale_yn in  varchar2 default 'N',
    p_bg_threshold      in  number   default 1000,
    p_mode              out varchar2,
    p_dup_import_id     out number,
    p_message           out varchar2
  );

  procedure run_dup_upload_job(
    p_project_id        in number,
    p_dup_import_id     in number,
    p_override_stale_yn in varchar2 default 'N',
    p_run_as            in varchar2 default null
  );

  -- Live Background Job Status JSON Emitter (AJAX Callback Poller)
  procedure write_bg_status_json(
    p_project_id in number,
    p_page_id    in number default null
  );

  -- Soft Excel Download / Checkout Notice Helpers ('DUP' = Workbook 1, 'CUST' = Workbook 2)
  function workbook_checkout_status(
    p_project_id in number,
    p_wb_type    in varchar2
  ) return varchar2;

  function workbook_other_user_warning(
    p_project_id in number,
    p_wb_type    in varchar2
  ) return varchar2;

  function can_clear_workbook_checkout(
    p_project_id in number,
    p_wb_type    in varchar2
  ) return boolean;

  procedure clear_workbook_checkout(
    p_project_id in number,
    p_wb_type    in varchar2
  );

end xxcr_rollout_pkg;
/

create or replace package body xxcr_rollout_pkg as

  c_staged_scope_error constant varchar2(240) :=
    'Cannot switch EBS Instance while staging data is loaded. Clear loaded data or run a full Load Customers from EBS with "Allow Erasing Existing Work?" enabled.';

  type t_coa_seg_cache is table of pls_integer index by varchar2(128);
  g_coa_bsv_seg        t_coa_seg_cache;
  g_in_dup_scan_job    boolean := false;
  g_in_xls_import_job  boolean := false;
  g_active_bg_job_type varchar2(40) := null;

  function format_relative_age(p_ts in timestamp with time zone) return varchar2 is
    l_mins number;
    l_hrs  number;
    l_days number;
    l_rel  varchar2(60);
  begin
    if p_ts is null then
      return null;
    end if;
    l_mins := greatest(
      0,
      round((cast(systimestamp at time zone 'UTC' as date) - cast(p_ts at time zone 'UTC' as date)) * 1440)
    );
    if l_mins < 1 then
      l_rel := 'just now';
    elsif l_mins = 1 then
      l_rel := '1 minute ago';
    elsif l_mins < 60 then
      l_rel := l_mins || ' minutes ago';
    elsif l_mins < 1440 then
      l_hrs := round(l_mins / 60);
      l_rel := case when l_hrs = 1 then '1 hour ago' else l_hrs || ' hours ago' end;
    else
      l_days := round(l_mins / 1440);
      l_rel := case when l_days = 1 then '1 day ago' else l_days || ' days ago' end;
    end if;
    return l_rel || ' (' || to_char(p_ts at time zone 'UTC', 'YYYY-MM-DD HH24:MI') || ' UTC)';
  end format_relative_age;

  function lookup_user_display(p_username in varchar2) return varchar2 is
    l_full varchar2(400);
    l_clean varchar2(200);
  begin
    if trim(p_username) is null then
      return 'Another user';
    end if;
    begin
      select full_name
        into l_full
        from xxcr_app_users
       where upper(user_name) = upper(trim(p_username))
       fetch first 1 row only;
    exception
      when no_data_found then
        l_full := null;
    end;
    l_clean := trim(regexp_substr(l_full, '^[^|]+'));
    if l_clean is not null then
      return l_clean;
    end if;
    return initcap(replace(trim(p_username), '.', ' '));
  end lookup_user_display;

  procedure record_workbook_download(
    p_project_id in number,
    p_wb_type    in varchar2
  ) is
    pragma autonomous_transaction;
    l_user varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
  begin
    if p_project_id is null or l_user is null then
      rollback;
      return;
    end if;
    -- View-Only downloads never trigger the editing notice banner
    if sys_context('APEX$SESSION', 'APP_USER') is not null
       and not xxcr_security_pkg.can_edit_data(p_project_id) then
      rollback;
      return;
    end if;

    if upper(trim(p_wb_type)) = 'DUP' then
      update xxcr_projects
         set dup_xls_dl_by = l_user,
             dup_xls_dl_at = systimestamp
       where project_id = p_project_id;
    else
      update xxcr_projects
         set cust_xls_dl_by = l_user,
             cust_xls_dl_at = systimestamp
       where project_id = p_project_id;
    end if;
    commit;
  exception
    when others then
      rollback;
  end record_workbook_download;

  procedure set_bg_progress(
    p_project_id  in number,
    p_job_type    in varchar2,
    p_step_note   in varchar2,
    p_reset_start in boolean default false
  ) is
    pragma autonomous_transaction;
    l_type varchar2(40)  := substr(nvl(upper(trim(p_job_type)), 'JOB'), 1, 40);
    l_note varchar2(400) := substr(trim(p_step_note), 1, 400);
  begin
    if p_project_id is null then
      rollback;
      return;
    end if;
    merge into xxcr_bg_progress t
    using (select p_project_id as project_id from dual) s
       on (t.project_id = s.project_id)
     when matched then update
        set t.job_type   = l_type,
            t.step_note  = l_note,
            t.started_at = case when p_reset_start or t.job_type <> l_type then systimestamp else t.started_at end,
            t.updated_at = systimestamp
     when not matched then insert (
       project_id, job_type, step_note, started_at, updated_at
     ) values (
       p_project_id, l_type, l_note, systimestamp, systimestamp
     );
    commit;
  exception
    when others then
      rollback;
  end set_bg_progress;

  procedure clear_bg_progress(p_project_id in number) is
    pragma autonomous_transaction;
  begin
    if p_project_id is null then
      rollback;
      return;
    end if;
    delete from xxcr_bg_progress
     where project_id = p_project_id;
    commit;
  exception
    when others then
      rollback;
  end clear_bg_progress;

  function get_bg_progress_note(p_project_id in number) return varchar2 is
    l_note varchar2(400);
  begin
    if p_project_id is null then
      return null;
    end if;
    select step_note
      into l_note
      from xxcr_bg_progress
     where project_id = p_project_id;
    return l_note;
  exception
    when no_data_found then
      return null;
  end get_bg_progress_note;

  function get_bg_progress_started_at(p_project_id in number) return timestamp with time zone is
    l_ts timestamp with time zone;
  begin
    if p_project_id is null then
      return null;
    end if;
    select started_at
      into l_ts
      from xxcr_bg_progress
     where project_id = p_project_id;
    return l_ts;
  exception
    when no_data_found then
      return null;
  end get_bg_progress_started_at;

  ------------------------------------------------------------------------------
  -- 1. Normalization & Hash Helpers
  ------------------------------------------------------------------------------
  function normalize_party_name(p_name in varchar2) return varchar2 deterministic is
    l_res varchar2(400);
  begin
    if p_name is null then
      return null;
    end if;
    l_res := upper(trim(p_name));
    -- Remove common legal entity suffixes and punctuation
    l_res := regexp_replace(l_res, '[^A-Z0-9 ]', ' ');
    l_res := regexp_replace(
      ' ' || l_res || ' ',
      ' (PTY|LTD|LIMITED|INC|INCORPORATED|LLC|CORP|CORPORATION|GMBH|SRL|SPA|SA|BV|NV|PLC|CO|COMPANY) ',
      ' '
    );
    l_res := regexp_replace(
      ' ' || l_res || ' ',
      ' (PTY|LTD|LIMITED|INC|INCORPORATED|LLC|CORP|CORPORATION|GMBH|SRL|SPA|SA|BV|NV|PLC|CO|COMPANY) ',
      ' '
    );
    l_res := trim(regexp_replace(l_res, '\s+', ' '));
    return substr(l_res, 1, 360);
  end normalize_party_name;

  function normalize_address_key(
    p_country in varchar2,
    p_addr1   in varchar2,
    p_city    in varchar2,
    p_state   in varchar2,
    p_postal  in varchar2
  ) return varchar2 deterministic is
    l_addr varchar2(300);
    l_city varchar2(100);
    l_post varchar2(60);
  begin
    l_addr := upper(nvl(p_addr1, ''));
    l_addr := regexp_replace(l_addr, '[^A-Z0-9 ]', ' ');
    l_addr := regexp_replace(' ' || l_addr || ' ', ' (STREET|STR) ', ' ST ');
    l_addr := regexp_replace(' ' || l_addr || ' ', ' (ROAD) ', ' RD ');
    l_addr := regexp_replace(' ' || l_addr || ' ', ' (AVENUE|AVE) ', ' AVE ');
    l_addr := regexp_replace(' ' || l_addr || ' ', ' (DRIVE|DR) ', ' DR ');
    l_addr := regexp_replace(' ' || l_addr || ' ', ' (BOULEVARD|BLVD) ', ' BLVD ');
    l_addr := regexp_replace(' ' || l_addr || ' ', ' (SUITE|STE|UNIT|APT) ', ' ');
    l_addr := trim(regexp_replace(l_addr, '\s+', ' '));

    l_city := trim(regexp_replace(upper(nvl(p_city, '')), '[^A-Z0-9 ]', ''));
    l_post := trim(regexp_replace(upper(nvl(p_postal, '')), '[^A-Z0-9]', ''));

    return substr(upper(trim(nvl(p_country, 'XX'))) || '|' || l_post || '|' || l_city || '|' || l_addr, 1, 400);
  end normalize_address_key;

  function compute_addr_hash(
    p_country  in varchar2,
    p_addr1    in varchar2,
    p_addr2    in varchar2,
    p_addr3    in varchar2,
    p_addr4    in varchar2,
    p_city     in varchar2,
    p_state    in varchar2,
    p_province in varchar2,
    p_county   in varchar2,
    p_postal   in varchar2
  ) return varchar2 deterministic is
    l_raw varchar2(2000);
    l_hash varchar2(64);
  begin
    l_raw := upper(trim(p_country))  || '|' ||
             upper(trim(p_addr1))    || '|' ||
             upper(trim(p_addr2))    || '|' ||
             upper(trim(p_addr3))    || '|' ||
             upper(trim(p_addr4))    || '|' ||
             upper(trim(p_city))     || '|' ||
             upper(trim(p_state))    || '|' ||
             upper(trim(p_province)) || '|' ||
             upper(trim(p_county))   || '|' ||
             upper(trim(p_postal));
    select standard_hash(l_raw, 'SHA256') into l_hash from dual;
    return l_hash;
  end compute_addr_hash;

  function normalize_product_line_filter(p_input in varchar2) return varchar2 deterministic is
    l_raw    varchar2(4000) := trim(p_input);
    l_tok    varchar2(4000);
    l_piece  varchar2(4000);
    l_joined varchar2(4000);
    l_cnt    pls_integer := 0;
  begin
    if l_raw is null then
      return '^1[0-9]{3}$';
    end if;

    -- Preserve full Oracle regex patterns untouched (POSIX ERE: ] first, ^ not first)
    if regexp_like(l_raw, '[][(){}|+?^$\\]') then
      return l_raw;
    end if;

    for i in 1 .. regexp_count(l_raw, '[^,;]+') loop
      l_tok := trim(regexp_substr(l_raw, '[^,;]+', 1, i));
      continue when l_tok is null;
      l_tok := regexp_replace(l_tok, '(\.?[*%])+', '%');
      if regexp_like(l_tok, '^[0-9]{1,3}$') then
        l_piece := l_tok || '.*';
      else
        l_piece := replace(l_tok, '%', '.*');
      end if;

      l_cnt := l_cnt + 1;
      if l_cnt = 1 then
        l_joined := l_piece;
      else
        l_joined := l_joined || '|' || l_piece;
      end if;
    end loop;

    if l_cnt = 0 then
      return '^1[0-9]{3}$';
    elsif l_cnt = 1 then
      return '^' || l_joined || '$';
    else
      return '^(' || l_joined || ')$';
    end if;
  end normalize_product_line_filter;

  function is_valid_regex(p_pattern in varchar2) return boolean is
    l_norm  varchar2(4000);
    l_dummy pls_integer;
  begin
    if trim(p_pattern) is null then
      return true;
    end if;
    l_norm := normalize_product_line_filter(p_pattern);
    if length(l_norm) > 60 then
      return false;
    end if;
    l_dummy := regexp_instr('1000', l_norm);
    return true;
  exception
    when others then
      return false;
  end is_valid_regex;

  function get_gl_segment(
    p_concat_segs in varchar2,
    p_seg_pos     in pls_integer default 1
  ) return varchar2 deterministic is
    l_str   varchar2(400) := trim(p_concat_segs);
    l_pos   pls_integer   := greatest(nvl(p_seg_pos, 1), 1);
    l_start pls_integer   := 1;
    l_dot   pls_integer;
  begin
    if l_str is null then
      return null;
    end if;
    for i in 1 .. l_pos loop
      l_dot := instr(l_str, '.', l_start);
      if i = l_pos then
        if l_dot = 0 then
          return substr(l_str, l_start);
        else
          return substr(l_str, l_start, l_dot - l_start);
        end if;
      end if;
      exit when l_dot = 0;
      l_start := l_dot + 1;
    end loop;
    return null;
  end get_gl_segment;

  function normalize_db_link(p_db_link_name in varchar2) return varchar2 is
    l_name varchar2(32767) := upper(trim(p_db_link_name));
  begin
    if l_name in ('ADG', 'PTRXI') then
      return 'ADG';
    elsif l_name in ('TMS', 'TTRXI') then
      return 'TMS';
    elsif l_name in ('TMS_DTRXI4', 'DTRXI4') then
      return 'TMS_DTRXI4';
    end if;
    raise_application_error(-20590, 'Use EBS instance PTRXI, TTRXI or DTRXI4 (DB link ADG, TMS or TMS_DTRXI4).');
  end normalize_db_link;

  function ebs_instance_code(p_db_link_name in varchar2) return varchar2 is
  begin
    return case normalize_db_link(p_db_link_name)
      when 'ADG' then 'PTRXI'
      when 'TMS' then 'TTRXI'
      when 'TMS_DTRXI4' then 'DTRXI4'
    end;
  end ebs_instance_code;

  procedure assert_db_link_exists(p_db_link_name in varchar2) is
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
    l_count pls_integer;
  begin
    select count(*)
      into l_count
      from all_db_links adl
     where upper(adl.db_link) = l_link
        or upper(adl.db_link) like replace(l_link, '_', '\_') || '.%' escape '\';
    if l_count = 0 then
      raise_application_error(-20591, 'EBS database link ' || l_link || ' is missing.');
    end if;
  end assert_db_link_exists;

  function dup_scan_job_name(p_project_id in number) return varchar2 is
  begin
    return 'XXCR_DUPSCAN_' || to_char(trunc(p_project_id));
  end dup_scan_job_name;

  function is_dup_scan_running(p_project_id in number) return varchar2 is
    l_running pls_integer := 0;
    l_job     varchar2(128);
  begin
    if p_project_id is null then
      return 'N';
    end if;
    l_job := dup_scan_job_name(p_project_id);
    select count(*)
      into l_running
      from user_scheduler_jobs
     where job_name = l_job
       and state in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');
    return case when l_running > 0 then 'Y' else 'N' end;
  end is_dup_scan_running;

  procedure assert_no_running_dup_scan_job(p_project_id in number) is
  begin
    if is_dup_scan_running(p_project_id) = 'Y' then
      raise_application_error(
        -20556,
        'A background duplicate scan is currently running for this project. Click "Check Status" on Step 2 (Find Duplicates) and wait for it to finish.'
      );
    end if;
  end assert_no_running_dup_scan_job;

  function xls_import_job_name(p_project_id in number) return varchar2 is
  begin
    return 'XXCR_XLSIMP_' || to_char(trunc(p_project_id));
  end xls_import_job_name;

  function dup_import_job_name(p_project_id in number) return varchar2 is
  begin
    return 'XXCR_DUPIMP_' || to_char(trunc(p_project_id));
  end dup_import_job_name;

  function is_xls_import_running(
    p_project_id in number,
    p_wb_type    in varchar2 default 'ANY'
  ) return varchar2 is
    l_running pls_integer := 0;
    l_wb      varchar2(10) := nvl(upper(trim(p_wb_type)), 'ANY');
    l_xls_job varchar2(128);
    l_dup_job varchar2(128);
  begin
    if p_project_id is null then
      return 'N';
    end if;
    l_xls_job := xls_import_job_name(p_project_id);
    l_dup_job := dup_import_job_name(p_project_id);
    select count(*)
      into l_running
      from user_scheduler_jobs usj
     where (usj.job_name = l_xls_job and l_wb <> 'DUP' or
            usj.job_name = l_dup_job and l_wb <> 'CUST') and
           (usj.state in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED') or
            usj.state = 'DISABLED' and exists (
              select 1
                from user_objects uo
               where uo.object_name = usj.job_name and
                     uo.object_type = 'JOB' and
                     uo.last_ddl_time > sysdate - (5/1440)
            ));
    return case when l_running > 0 then 'Y' else 'N' end;
  end is_xls_import_running;

  procedure assert_no_running_xls_import_job(p_project_id in number) is
  begin
    if not g_in_xls_import_job and is_xls_import_running(p_project_id, 'ANY') = 'Y' then
      raise_application_error(
        -20557,
        'A background Excel upload is currently running for this project. Wait for the live status banner to finish before making changes or downloading a new file.'
      );
    end if;
  end assert_no_running_xls_import_job;

  procedure lock_project_row(p_project_id in number) is
    l_dummy pls_integer;
  begin
    if p_project_id is null then
      raise_application_error(-20545, 'Conversion project not found.');
    end if;
    if not g_in_dup_scan_job then
      assert_no_running_dup_scan_job(p_project_id);
    end if;
    if not g_in_xls_import_job then
      assert_no_running_xls_import_job(p_project_id);
    end if;
    select 1
      into l_dummy
      from xxcr_projects p
     where p.project_id = p_project_id
       for update;
  exception
    when no_data_found then
      raise_application_error(-20545, 'Conversion project not found.');
  end lock_project_row;

  procedure supersede_export_batches(p_project_id in number) is
  begin
    if p_project_id is null then
      return;
    end if;
    execute immediate q'[
      update xxcr_export_batches
         set status = 'SUPERSEDED'
       where project_id = :project_id
         and status <> 'SUPERSEDED'
    ]' using p_project_id;
  exception
    when others then
      if sqlcode <> -942 then
        raise;
      end if;
  end supersede_export_batches;

  function active_project_db_link(p_project_id in number default null) return varchar2 is
    l_req_id     number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
    l_project_id number;
    l_link       varchar2(128);
  begin
    if l_req_id is null then
      return null;
    end if;
    l_project_id := xxcr_security_pkg.resolve_active_project(l_req_id, 'N');
    if l_project_id is null then
      return null;
    end if;
    select p.db_link_name into l_link
      from xxcr_projects p
     where p.project_id = l_project_id;
    return normalize_db_link(l_link);
  exception
    when no_data_found then
      return null;
  end active_project_db_link;

  procedure update_project_db_link(p_project_id in number, p_db_link_name in varchar2) is
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
    l_current_link varchar2(128);
    l_staged pls_integer;
  begin
    if p_project_id is null or not xxcr_security_pkg.can_admin_project(p_project_id) then
      raise_application_error(-20520, 'Administrator access on the active project is required to change its EBS instance.');
    end if;

    assert_db_link_exists(l_link);
    select p.db_link_name into l_current_link
      from xxcr_projects p
     where p.project_id = p_project_id
       for update;
    if l_link = normalize_db_link(l_current_link) then
      return;
    end if;

    select count(*) into l_staged
      from xxcr_stg_customers c
     where c.project_id = p_project_id
       and rownum = 1;
    if l_staged > 0 then
      raise_application_error(-20533, c_staged_scope_error);
    end if;
    if is_extract_running(p_project_id) = 'Y' then
      raise_application_error(-20555, 'A background EBS extract is already running for this project.');
    end if;
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    ensure_ebs_caches(l_link);
    update xxcr_projects p
       set db_link_name = l_link,
           last_validate_at = null,
           last_dup_scan_at = null,
           updated_at = systimestamp
     where p.project_id = p_project_id;
    sync_project_metadata(p_project_id);
  end update_project_db_link;

  function get_balancing_segment_num(
    p_coa_id in number,
    p_db_link_name in varchar2 default 'ADG'
  ) return pls_integer is
    l_key varchar2(128);
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
    l_pos pls_integer;
  begin
    if p_coa_id is null then
      raise_application_error(-20540, 'Chart of Accounts ID is NULL; cannot resolve GL_BALANCING segment position.');
    end if;
    assert_db_link_exists(l_link);
    l_key := l_link || ':' || p_coa_id;
    if g_coa_bsv_seg.exists(l_key) then
      return g_coa_bsv_seg(l_key);
    end if;

    begin
      execute immediate replace(q'~
      select /*+ driving_site(sav) */ s.rn
        from (
          select seg.application_column_name,
                 row_number() over (order by seg.segment_num) as rn
            from apps.fnd_id_flex_segments@#LINK# seg
           where seg.application_id = 101
             and seg.id_flex_code = 'GL#'
             and seg.id_flex_num = :coa_id
             and seg.enabled_flag = 'Y'
        ) s,
        apps.fnd_segment_attribute_values@#LINK# sav
       where sav.application_id = 101
         and sav.id_flex_code = 'GL#'
         and sav.id_flex_num = :coa_id
         and sav.application_column_name = s.application_column_name
         and sav.segment_attribute_type = 'GL_BALANCING'
         and sav.attribute_value = 'Y'
       fetch first 1 row only
      ~', '@#LINK#', '@' || lower(l_link))
        into l_pos
        using p_coa_id, p_coa_id;
    exception
      when no_data_found then
        raise_application_error(-20540, 'No enabled GL_BALANCING segment found in EBS (@' || l_link || ') for Chart of Accounts ID ' || p_coa_id || '.');
      when others then
        raise_application_error(-20540, 'Unable to resolve GL_BALANCING segment for COA ' || p_coa_id || ' over @' || l_link || ': ' || substr(sqlerrm, 1, 200));
    end;

    if l_pos is null or l_pos < 1 then
      raise_application_error(-20540, 'Invalid GL_BALANCING segment position resolved for COA ' || p_coa_id || '.');
    end if;
    g_coa_bsv_seg(l_key) := l_pos;
    return l_pos;
  end get_balancing_segment_num;

  function remap_gl_bsv(
    p_concat_segs in varchar2,
    p_new_bsv     in varchar2,
    p_bsv_seg_pos in pls_integer default 1
  ) return varchar2 deterministic is
    l_str   varchar2(400) := trim(p_concat_segs);
    l_bsv   varchar2(60)  := trim(p_new_bsv);
    l_pos   pls_integer   := greatest(nvl(p_bsv_seg_pos, 1), 1);
    l_start pls_integer   := 1;
    l_dot   pls_integer;
  begin
    if l_str is null or l_bsv is null then
      return p_concat_segs;
    end if;
    if l_pos = 1 then
      l_dot := instr(l_str, '.');
      if l_dot > 1 then
        return l_bsv || substr(l_str, l_dot);
      end if;
      return p_concat_segs;
    end if;

    for i in 1 .. l_pos loop
      l_dot := instr(l_str, '.', l_start);
      if i = l_pos then
        if l_dot = 0 then
          return substr(l_str, 1, l_start - 1) || l_bsv;
        else
          return substr(l_str, 1, l_start - 1) || l_bsv || substr(l_str, l_dot);
        end if;
      end if;
      exit when l_dot = 0;
      l_start := l_dot + 1;
    end loop;
    return p_concat_segs;
  end remap_gl_bsv;

  ------------------------------------------------------------------------------
  -- 2. Project & OU Metadata Management
  ------------------------------------------------------------------------------
  procedure refresh_ou_cache(p_db_link_name in varchar2 default 'ADG') is
    type r_ou is record (
      org_id               xxcr_ebs_ou_cache.org_id%type,
      operating_unit_name  xxcr_ebs_ou_cache.operating_unit_name%type,
      short_code           xxcr_ebs_ou_cache.short_code%type,
      ledger_id            xxcr_ebs_ou_cache.ledger_id%type,
      ledger_name          xxcr_ebs_ou_cache.ledger_name%type,
      currency_code        xxcr_ebs_ou_cache.currency_code%type,
      chart_of_accounts_id xxcr_ebs_ou_cache.chart_of_accounts_id%type,
      legal_entity_id      xxcr_ebs_ou_cache.legal_entity_id%type,
      legal_entity_name    xxcr_ebs_ou_cache.legal_entity_name%type,
      refreshed_at         xxcr_ebs_ou_cache.refreshed_at%type
    );
    type t_ou_tab is table of r_ou;
    l_tab t_ou_tab;
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
  begin
    assert_db_link_exists(l_link);
    execute immediate replace(q'~
    select /*+ driving_site(hou) */
           hou.organization_id,
           hou.name,
           hou.short_code,
           hou.set_of_books_id,
           gl.name,
           gl.currency_code,
           gl.chart_of_accounts_id,
           hou.default_legal_context_id,
           xep.name,
           systimestamp
      from apps.hr_operating_units@#LINK# hou
      left join apps.gl_ledgers@#LINK# gl
        on gl.ledger_id = hou.set_of_books_id
      left join apps.xle_entity_profiles@#LINK# xep
        on xep.legal_entity_id = hou.default_legal_context_id
     where nvl(hou.date_to, sysdate + 1) >= sysdate
    ~', '@#LINK#', '@' || lower(l_link))
      bulk collect into l_tab;

    delete from xxcr_ebs_ou_cache where db_link_name = l_link;
    forall i in 1 .. l_tab.count
      insert into xxcr_ebs_ou_cache (
        db_link_name, org_id, operating_unit_name, short_code, ledger_id, ledger_name,
        currency_code, chart_of_accounts_id, legal_entity_id, legal_entity_name, refreshed_at
      ) values (
        l_link, l_tab(i).org_id, l_tab(i).operating_unit_name, l_tab(i).short_code,
        l_tab(i).ledger_id, l_tab(i).ledger_name, l_tab(i).currency_code, l_tab(i).chart_of_accounts_id,
        l_tab(i).legal_entity_id, l_tab(i).legal_entity_name, l_tab(i).refreshed_at
      );
  end refresh_ou_cache;

  procedure refresh_ebs_ref_lovs(p_db_link_name in varchar2 default 'ADG') is
    type r_lov is record (
      domain_code   varchar2(40),
      org_id        number,
      return_value  varchar2(240),
      display_value varchar2(500),
      extra_info    varchar2(240)
    );
    type t_lov_tab is table of r_lov;
    l_lovs t_lov_tab;
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
  begin
    assert_db_link_exists(l_link);
    execute immediate replace(q'~
    select domain_code, org_id, return_value, display_value, extra_info
      from (
        -- 1. Payment Terms
        select /*+ driving_site(b) */
               'PAYMENT_TERM' as domain_code,
               cast(null as number) as org_id,
               substr(t.name, 1, 240) as return_value,
               substr(t.name || case when t.description is not null then ' — ' || t.description end, 1, 500) as display_value,
               to_char(b.term_id) as extra_info
          from apps.ra_terms_b@#LINK# b,
               apps.ra_terms_tl@#LINK# t
         where t.term_id = b.term_id
           and t.language = 'US'
           and trunc(sysdate) between nvl(b.start_date_active, trunc(sysdate)) and nvl(b.end_date_active, trunc(sysdate))
        union all
        -- 2. Collectors
        select /*+ driving_site(c) */
               'COLLECTOR',
               null,
               substr(c.name, 1, 240),
               substr(c.name || case when c.description is not null then ' — ' || c.description end, 1, 500),
               to_char(c.collector_id)
          from apps.ar_collectors@#LINK# c
         where c.status = 'A'
           and nvl(c.inactive_date, trunc(sysdate) + 1) >= trunc(sysdate)
        union all
        -- 3. Customer Profile Classes
        select /*+ driving_site(pc) */
               'PROFILE_CLASS',
               null,
               substr(pc.name, 1, 240),
               substr(pc.name || case when pc.description is not null then ' — ' || pc.description end, 1, 500),
               to_char(pc.profile_class_id)
          from apps.hz_cust_profile_classes@#LINK# pc
         where nvl(pc.status, 'A') = 'A'
        union all
        -- 4. Customer Classes
        select /*+ driving_site(l) */
               'CUSTOMER_CLASS',
               null,
               substr(l.lookup_code, 1, 240),
               substr(l.lookup_code || ' — ' || l.meaning, 1, 500),
               null
          from apps.ar_lookups@#LINK# l
         where l.lookup_type = 'CUSTOMER CLASS'
           and l.enabled_flag = 'Y'
           and trunc(sysdate) between nvl(l.start_date_active, trunc(sysdate)) and nvl(l.end_date_active, trunc(sysdate))
        union all
        -- 5. Currencies
        select /*+ driving_site(fc) */
               'CURRENCY',
               null,
               substr(fc.currency_code, 1, 240),
               substr(fc.currency_code, 1, 500),
               to_char(fc.precision)
          from apps.fnd_currencies@#LINK# fc
         where fc.enabled_flag = 'Y'
           and fc.currency_flag = 'Y'
           and trunc(sysdate) between nvl(fc.start_date_active, trunc(sysdate)) and nvl(fc.end_date_active, trunc(sysdate))
        union all
        -- 6. Countries (ISO Territory Codes)
        select /*+ driving_site(ft) */
               'COUNTRY',
               null,
               substr(ft.territory_code, 1, 240),
               substr(ft.territory_code || ' — ' || ft.territory_short_name, 1, 500),
               null
          from apps.fnd_territories_tl@#LINK# ft
         where ft.language = 'US'
        union all
        -- 7. Inventory Warehouses (OU-Striped via Operating Unit)
        select /*+ driving_site(ood) */
               'WAREHOUSE',
               ood.operating_unit,
               substr(ood.organization_code, 1, 240),
               substr(ood.organization_code || ' — ' || ood.organization_name, 1, 500),
               to_char(ood.organization_id)
          from apps.org_organization_definitions@#LINK# ood
         where nvl(ood.disable_date, trunc(sysdate) + 1) >= trunc(sysdate)
        union all
        -- 8. OM Order Types (OU-Striped Active Names)
        select /*+ driving_site(ot) */
               'ORDER_TYPE',
               ot.org_id,
               substr(ott.name, 1, 240),
               substr(ott.name || case when max(ott.description) is not null then ' — ' || max(ott.description) end, 1, 500),
               to_char(min(ot.transaction_type_id))
          from apps.oe_transaction_types_all@#LINK# ot,
               apps.oe_transaction_types_tl@#LINK# ott
         where ott.transaction_type_id = ot.transaction_type_id
           and ott.language = 'US'
           and ot.transaction_type_code = 'ORDER'
           and trunc(sysdate) between nvl(ot.start_date_active, trunc(sysdate)) and nvl(ot.end_date_active, trunc(sysdate))
         group by ot.org_id, ott.name
        union all
        -- 9. QP Price Lists (Distinct Active Names - Global)
        select /*+ driving_site(plb) */
               'PRICE_LIST',
               null,
               substr(plt.name, 1, 240),
               substr(plt.name, 1, 500),
               to_char(min(plb.list_header_id))
          from apps.qp_list_headers_b@#LINK# plb,
               apps.qp_list_headers_tl@#LINK# plt
         where plt.list_header_id = plb.list_header_id
           and plt.language = 'US'
           and plb.list_type_code = 'PRL'
           and plb.active_flag = 'Y'
           and trunc(sysdate) between nvl(plb.start_date_active, trunc(sysdate)) and nvl(plb.end_date_active, trunc(sysdate))
         group by plt.name
        union all
        -- 10. FOB Lookup Codes
        select /*+ driving_site(l) */
               'FOB',
               null,
               substr(l.lookup_code, 1, 240),
               substr(l.lookup_code || ' — ' || l.meaning, 1, 500),
               null
          from apps.ar_lookups@#LINK# l
         where l.lookup_type = 'FOB'
           and l.enabled_flag = 'Y'
        union all
        -- 11. Freight Terms
        select /*+ driving_site(ol) */
               'FREIGHT_TERM',
               null,
               substr(ol.lookup_code, 1, 240),
               substr(ol.lookup_code || ' — ' || ol.meaning, 1, 500),
               null
          from apps.oe_lookups@#LINK# ol
         where ol.lookup_type = 'FREIGHT_TERMS'
           and ol.enabled_flag = 'Y'
        union all
        -- 12. Active E-Business Tax Classification Codes (OU-Striped via ZX Setup)
        select /*+ driving_site(zr) */
               'TAX_CODE',
               ptp.party_id,
               substr(zr.tax_rate_code, 1, 240),
               substr(zr.tax_rate_code || ' — ' || max(zr.tax_regime_code), 1, 500),
               to_char(min(zr.tax_rate_id))
          from apps.zx_rates_b@#LINK# zr,
               apps.zx_subscription_details@#LINK# zsd,
               apps.zx_party_tax_profile@#LINK# ptp
         where zsd.parent_first_pty_org_id = zr.content_owner_id
           and zsd.tax_regime_code = zr.tax_regime_code
           and ptp.party_tax_profile_id = zsd.first_pty_org_id
           and ptp.party_type_code = 'OU'
           and zr.active_flag = 'Y'
           and nvl(zr.rate_type_code, 'PERCENTAGE') <> 'RECOVERY'
           and trunc(sysdate) between zr.effective_from and nvl(zr.effective_to, trunc(sysdate))
           and trunc(sysdate) between zsd.effective_from and nvl(zsd.effective_to, trunc(sysdate))
         group by ptp.party_id, zr.tax_rate_code
        union all
        -- 13. AR Statement Cycles
        select /*+ driving_site(sc) */
               'STATEMENT_CYCLE',
               null,
               substr(sc.name, 1, 240),
               substr(sc.name || case when sc.description is not null then ' — ' || sc.description end, 1, 500),
               to_char(sc.statement_cycle_id)
          from apps.ar_statement_cycles@#LINK# sc
         where sc.status = 'A'
        union all
        -- 14. AR AutoCash Rule Hierarchies
        select /*+ driving_site(ah) */
               'AUTOCASH_RULE',
               null,
               substr(ah.hierarchy_name, 1, 240),
               substr(ah.hierarchy_name || case when ah.description is not null then ' — ' || ah.description end, 1, 500),
               to_char(ah.autocash_hierarchy_id)
          from apps.ar_autocash_hierarchies@#LINK# ah
         where ah.status = 'A'
        union all
        -- 15. AR AutoInvoice Grouping Rules
        select /*+ driving_site(gr) */
               'GROUPING_RULE',
               null,
               substr(gr.name, 1, 240),
               substr(gr.name || case when gr.description is not null then ' — ' || gr.description end, 1, 500),
               to_char(gr.grouping_rule_id)
          from apps.ra_grouping_rules@#LINK# gr
        union all
        -- 16. AR Dunning Letter Sets
        select /*+ driving_site(dl) */
               'DUNNING_SET',
               null,
               substr(dl.name, 1, 240),
               substr(dl.name || case when dl.description is not null then ' — ' || dl.description end, 1, 500),
               to_char(dl.dunning_letter_set_id)
          from apps.ar_dunning_letter_sets@#LINK# dl
         where dl.status = 'A'
        union all
        -- 17. AR Active Receipt Methods (OU-Striped via AR_RECEIPT_METHOD_ACCOUNTS_ALL)
        select /*+ driving_site(rma) */
               'RECEIPT_METHOD',
               rma.org_id,
               substr(rm.name, 1, 240),
               substr(rm.name, 1, 500),
               to_char(min(rm.receipt_method_id))
          from apps.ar_receipt_methods@#LINK# rm,
               apps.ar_receipt_method_accounts_all@#LINK# rma
         where rma.receipt_method_id = rm.receipt_method_id
           and trunc(sysdate) between rm.start_date and nvl(rm.end_date, trunc(sysdate))
           and trunc(sysdate) between rma.start_date and nvl(rma.end_date, trunc(sysdate))
         group by rma.org_id, rm.name
      )
    ~', '@#LINK#', '@' || lower(l_link))
      bulk collect into l_lovs;

    delete from xxcr_ebs_ref_lovs where db_link_name = l_link;
    forall i in 1 .. l_lovs.count
      insert into xxcr_ebs_ref_lovs (
        db_link_name, domain_code, org_id, return_value, display_value, extra_info, active_yn, updated_at
      ) values (
        l_link, l_lovs(i).domain_code, l_lovs(i).org_id, l_lovs(i).return_value,
        l_lovs(i).display_value, l_lovs(i).extra_info, 'Y', systimestamp
      );
  end refresh_ebs_ref_lovs;

  procedure ensure_ebs_caches(p_db_link_name in varchar2) is
    pragma autonomous_transaction;
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
    l_ou_latest xxcr_ebs_ou_cache.refreshed_at%type;
    l_lov_latest xxcr_ebs_ref_lovs.updated_at%type;
  begin
    -- Simultaneous refreshes for an empty link can race on the first insert.
    for l_attempt in 1 .. 2 loop
      begin
        select max(c.refreshed_at) into l_ou_latest
          from xxcr_ebs_ou_cache c
         where c.db_link_name = l_link;
        if l_ou_latest is null or l_ou_latest < systimestamp - interval '1' day then
          refresh_ou_cache(l_link);
        end if;

        select max(l.updated_at) into l_lov_latest
          from xxcr_ebs_ref_lovs l
         where l.db_link_name = l_link;
        if l_lov_latest is null or l_lov_latest < systimestamp - interval '1' day then
          refresh_ebs_ref_lovs(l_link);
        end if;

        commit;
        return;
      exception
        when dup_val_on_index then
          rollback;
          if l_attempt = 2 then
            raise;
          end if;
      end;
    end loop;
  exception
    when others then
      rollback;
      raise;
  end ensure_ebs_caches;

  function lov_exists(
    p_domain       in varchar2,
    p_val          in varchar2,
    p_project_id   in number default null,
    p_db_link_name in varchar2 default null
  ) return boolean is
    l_cnt        pls_integer := 0;
    l_v          varchar2(240) := upper(trim(p_val));
    l_proj_id    number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
    l_tgt_org_id number;
    l_src_org_id number;
    l_eff_org_id number;
    l_link       varchar2(128);
    l_ou_striped boolean := p_domain in ('ORDER_TYPE', 'TAX_CODE', 'RECEIPT_METHOD');
  begin
    if l_v is null then
      return true;
    end if;

    if l_proj_id is null then
      l_proj_id := xxcr_security_pkg.resolve_active_project(null, 'N');
    end if;
    l_link := case when p_db_link_name is null then active_project_db_link(l_proj_id)
                   else normalize_db_link(p_db_link_name) end;
    if l_link is null then
      return false;
    end if;
    if l_proj_id is not null then
      for r_p in (
        select tgt_org_id, src_org_id
          from xxcr_projects
         where project_id = l_proj_id
      ) loop
        l_tgt_org_id := r_p.tgt_org_id;
        l_src_org_id := r_p.src_org_id;
      end loop;
      l_eff_org_id := coalesce(l_tgt_org_id, l_src_org_id);
    end if;

    -- Fail closed for OU-striped reference domains when effective org cannot be resolved
    if l_ou_striped and l_eff_org_id is null then
      return false;
    end if;

    select count(*)
      into l_cnt
      from xxcr_ebs_ref_lovs
     where db_link_name = l_link
       and domain_code = p_domain
       and upper(return_value) = l_v
       and active_yn = 'Y'
       and (p_domain = 'WAREHOUSE' or org_id is null or org_id = l_eff_org_id);
    if l_cnt > 0 then
      return true;
    end if;

    -- Historical EBS source fallback is scoped to the active project and only active in TBD mode (tgt_org_id IS NULL)
    if l_proj_id is null or l_tgt_org_id is not null or l_link <> active_project_db_link(l_proj_id) then
      return false;
    end if;

    if p_domain = 'CUSTOMER_CLASS' then
      select count(*) into l_cnt from xxcr_stg_customers where project_id = l_proj_id and upper(src_customer_class_code) = l_v and rownum = 1;
    elsif p_domain = 'PROFILE_CLASS' then
      select count(*) into l_cnt from xxcr_stg_customers where project_id = l_proj_id and upper(src_profile_class_name) = l_v and rownum = 1;
      if l_cnt = 0 then
        select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_profile_class_name) = l_v and rownum = 1;
      end if;
    elsif p_domain = 'COLLECTOR' then
      select count(*) into l_cnt from xxcr_stg_customers where project_id = l_proj_id and upper(src_collector_name) = l_v and rownum = 1;
      if l_cnt = 0 then
        select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_collector_name) = l_v and rownum = 1;
      end if;
    elsif p_domain = 'PAYMENT_TERM' then
      select count(*) into l_cnt from xxcr_stg_customers where project_id = l_proj_id and upper(src_payment_term_name) = l_v and rownum = 1;
      if l_cnt = 0 then
        select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_payment_term_name) = l_v and rownum = 1;
      end if;
    elsif p_domain = 'ORDER_TYPE' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_order_type_name) = l_v and rownum = 1;
    elsif p_domain = 'PRICE_LIST' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_price_list_name) = l_v and rownum = 1;
    elsif p_domain = 'WAREHOUSE' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_warehouse_code) = l_v and rownum = 1;
    elsif p_domain = 'TAX_CODE' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_tax_code) = l_v and rownum = 1;
    elsif p_domain = 'STATEMENT_CYCLE' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_statement_cycle_name) = l_v and rownum = 1;
    elsif p_domain = 'AUTOCASH_RULE' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_autocash_rule_name) = l_v and rownum = 1;
    elsif p_domain = 'GROUPING_RULE' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_grouping_rule_name) = l_v and rownum = 1;
    elsif p_domain = 'DUNNING_SET' then
      select count(*) into l_cnt from xxcr_stg_site_uses where project_id = l_proj_id and upper(src_dunning_letter_set) = l_v and rownum = 1;
    end if;
    return l_cnt > 0;
  end lov_exists;

  function valid_gl_9seg(p_gl in varchar2) return boolean is
  begin
    if trim(p_gl) is null then
      return true;
    end if;
    return regexp_like(trim(p_gl), '^[^.[:space:]]+(\.[^.[:space:]]+){8}$');
  end valid_gl_9seg;

  function parse_num_clean(p_str in varchar2, p_out out number) return boolean is
    -- R9: NLS-independent parsing of Excel numeric cells.
    --   "1,234.56" / "1234.56" / "$1,000"  -> US/AU style (comma = thousands)
    --   "1.234,56" / "1 234,56" / "12,5"   -> EU style  (comma = decimal)
    --   "1,000" / "12,345,678" (groups of 3) -> thousands separators
    l_s      varchar2(200) := replace(replace(replace(replace(trim(p_str), '$', ''), chr(160), ''), ' ', ''), '''', '');
    l_dec    varchar2(1)   := substr(to_char(1.5, 'FM0D0'), 2, 1); -- session decimal character
    l_last_c pls_integer;
    l_last_d pls_integer;
  begin
    if l_s is null then
      p_out := null;
      return true;
    end if;
    l_last_c := instr(l_s, ',', -1);
    l_last_d := instr(l_s, '.', -1);
    if l_last_c > 0 and l_last_d > 0 then
      if l_last_c > l_last_d then
        l_s := replace(replace(l_s, '.', ''), ',', '.');   -- 1.234,56
      else
        l_s := replace(l_s, ',', '');                      -- 1,234.56
      end if;
    elsif l_last_c > 0 then
      if regexp_like(l_s, '^[-+]?[0-9]{1,3}(,[0-9]{3})+$') then
        l_s := replace(l_s, ',', '');                      -- 1,000 / 12,345,678
      else
        l_s := replace(l_s, ',', '.');                     -- 12,5
      end if;
    end if;
    if not regexp_like(l_s, '^[-+]?([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][-+]?[0-9]+)?$') then
      p_out := null;
      return false;
    end if;
    p_out := to_number(replace(l_s, '.', l_dec));
    if p_out is not null and abs(p_out - round(p_out, 6)) <= 1e-9 then
      p_out := round(p_out, 6);
    end if;
    return true;
  exception
    when others then
      p_out := null;
      return false;
  end parse_num_clean;

  function validate_cust_row(
    p_include_yn         in varchar2,
    p_action_code        in varchar2,
    p_tgt_party_name     in varchar2,
    p_tgt_account_number in varchar2,
    p_cust_class         in varchar2,
    p_profile_class      in varchar2,
    p_collector          in varchar2,
    p_payment_term       in varchar2,
    p_credit_curr        in varchar2,
    p_overall_limit      in varchar2,
    p_trx_limit          in varchar2,
    p_project_id         in number default null
  ) return varchar2 is
    l_ovr     number;
    l_trx     number;
    l_proj_id number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Include must be Y or N.';
    end if;
    if upper(trim(nvl(p_action_code, 'X'))) not in ('EXTEND_OU', 'SKIP') then
      return 'Action must be EXTEND_OU or SKIP.';
    end if;
    if upper(trim(p_include_yn)) = 'N' then
      return null;
    end if;
    if trim(p_tgt_party_name) is null then
      return 'Target Party Name is required for included customers.';
    end if;
    if not parse_num_clean(p_overall_limit, l_ovr) or (l_ovr is not null and l_ovr < 0) then
      return 'Overall Credit Limit must be a non-negative number.';
    end if;
    if not parse_num_clean(p_trx_limit, l_trx) or (l_trx is not null and l_trx < 0) then
      return 'Order Credit Limit must be a non-negative number.';
    end if;
    if l_ovr is not null and l_trx is not null and l_ovr > 0 and l_trx > l_ovr then
      return 'Order Credit Limit (' || l_trx || ') cannot exceed Overall Credit Limit (' || l_ovr || ').';
    end if;
    if not lov_exists('CUSTOMER_CLASS', p_cust_class, l_proj_id) then
      return 'Customer Class "' || trim(p_cust_class) || '" is not an active EBS Customer Class.';
    end if;
    if not lov_exists('PROFILE_CLASS', p_profile_class, l_proj_id) then
      return 'Profile Class "' || trim(p_profile_class) || '" is not an active EBS Customer Profile Class.';
    end if;
    if not lov_exists('COLLECTOR', p_collector, l_proj_id) then
      return 'Collector "' || trim(p_collector) || '" is not an active EBS AR Collector.';
    end if;
    if not lov_exists('PAYMENT_TERM', p_payment_term, l_proj_id) then
      return 'Payment Term "' || trim(p_payment_term) || '" is not an active EBS Payment Term.';
    end if;
    if not lov_exists('CURRENCY', p_credit_curr, l_proj_id) then
      return 'Credit Currency "' || trim(p_credit_curr) || '" is not an enabled ISO Currency in EBS.';
    end if;
    return null;
  end validate_cust_row;

  function validate_site_row(
    p_include_yn  in varchar2,
    p_country     in varchar2,
    p_address1    in varchar2,
    p_city        in varchar2,
    p_postal_code in varchar2,
    p_sales_curr  in varchar2 default null,
    p_rps_hold    in varchar2 default null,
    p_project_id  in number default null
  ) return varchar2 is
    l_proj_id number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Site Include must be Y or N.';
    end if;
    if trim(p_rps_hold) is not null and upper(trim(p_rps_hold)) not in ('Y', 'N') then
      return 'Denied Party Hold (TREX_RP_SCREENING) must be Y, N, or blank.';
    end if;
    if upper(trim(p_include_yn)) = 'N' then
      return null;
    end if;
    if not lov_exists('CURRENCY', p_sales_curr, l_proj_id) then
      return 'Sales Currency "' || trim(p_sales_curr) || '" is not an enabled EBS Currency.';
    end if;
    if trim(p_country) is null or not lov_exists('COUNTRY', p_country, l_proj_id) then
      return 'Country "' || trim(p_country) || '" must be a valid 2-letter EBS ISO Country Code (e.g. AU, US, GB).';
    end if;
    if trim(p_address1) is null then
      return 'Address Line 1 is required for included sites.';
    end if;
    if trim(p_city) is null then
      return 'City is required for included sites.';
    end if;
    return null;
  end validate_site_row;

  function validate_site_use_row(
    p_include_yn      in varchar2,
    p_primary_flag    in varchar2,
    p_location_code   in varchar2,
    p_profile_class   in varchar2,
    p_collector       in varchar2,
    p_payment_term    in varchar2,
    p_credit_curr     in varchar2,
    p_overall_limit   in varchar2,
    p_trx_limit       in varchar2,
    p_warehouse_code  in varchar2,
    p_order_type      in varchar2,
    p_price_list      in varchar2,
    p_tax_code        in varchar2,
    p_gl_rec          in varchar2,
    p_gl_rev          in varchar2,
    p_gl_tax          in varchar2,
    p_stmt_cycle      in varchar2 default null,
    p_dunning_set     in varchar2 default null,
    p_autocash_rule   in varchar2 default null,
    p_grouping_rule   in varchar2 default null,
    p_project_id      in number   default null,
    p_gl_freight      in varchar2 default null,
    p_tax_ref         in varchar2 default null
  ) return varchar2 is
    l_ovr     number;
    l_trx     number;
    l_proj_id number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Site Use Include must be Y or N.';
    end if;
    if upper(trim(nvl(p_primary_flag, 'N'))) not in ('Y', 'N') then
      return 'Primary Flag must be Y or N.';
    end if;
    if upper(trim(p_include_yn)) = 'N' then
      return null;
    end if;
    if trim(p_location_code) is null then
      return 'Location Code is required for included site uses.';
    end if;
    if lengthb(trim(p_tax_ref)) > 50 then
      return 'Site Tax Reference exceeds the EBS 50-byte limit (' || lengthb(trim(p_tax_ref)) || ' bytes).';
    end if;
    if not parse_num_clean(p_overall_limit, l_ovr) or (l_ovr is not null and l_ovr < 0) then
      return 'Overall Credit Limit must be a non-negative number.';
    end if;
    if not parse_num_clean(p_trx_limit, l_trx) or (l_trx is not null and l_trx < 0) then
      return 'Order Credit Limit must be a non-negative number.';
    end if;
    if l_ovr is not null and l_trx is not null and l_ovr > 0 and l_trx > l_ovr then
      return 'Order Credit Limit (' || l_trx || ') cannot exceed Overall Credit Limit (' || l_ovr || ').';
    end if;
    if not lov_exists('PROFILE_CLASS', p_profile_class, l_proj_id) then
      return 'Profile Class "' || trim(p_profile_class) || '" is not an active EBS Profile Class.';
    end if;
    if not lov_exists('COLLECTOR', p_collector, l_proj_id) then
      return 'Collector "' || trim(p_collector) || '" is not an active EBS Collector.';
    end if;
    if not lov_exists('PAYMENT_TERM', p_payment_term, l_proj_id) then
      return 'Payment Term "' || trim(p_payment_term) || '" is not an active EBS Payment Term.';
    end if;
    if not lov_exists('CURRENCY', p_credit_curr, l_proj_id) then
      return 'Credit Currency "' || trim(p_credit_curr) || '" is not an enabled EBS Currency.';
    end if;
    if not lov_exists('WAREHOUSE', p_warehouse_code, l_proj_id) then
      return 'Warehouse "' || trim(p_warehouse_code) || '" is not a valid Inventory Organization for the project EBS instance.';
    end if;
    if not lov_exists('ORDER_TYPE', p_order_type, l_proj_id) then
      return 'Order Type "' || trim(p_order_type) || '" is not an active EBS OM Order Type for the active Operating Unit.';
    end if;
    if not lov_exists('PRICE_LIST', p_price_list, l_proj_id) then
      return 'Price List "' || trim(p_price_list) || '" is not an active EBS QP Price List.';
    end if;
    if not lov_exists('TAX_CODE', p_tax_code, l_proj_id) then
      return 'Tax Code "' || trim(p_tax_code) || '" is not an active E-Business Tax Rate Code for the active Operating Unit.';
    end if;
    if not lov_exists('STATEMENT_CYCLE', p_stmt_cycle, l_proj_id) then
      return 'Statement Cycle "' || trim(p_stmt_cycle) || '" is not an active EBS AR Statement Cycle.';
    end if;
    if not lov_exists('DUNNING_SET', p_dunning_set, l_proj_id) then
      return 'Dunning Letter Set "' || trim(p_dunning_set) || '" is not an active EBS AR Dunning Letter Set.';
    end if;
    if not lov_exists('AUTOCASH_RULE', p_autocash_rule, l_proj_id) then
      return 'AutoCash Rule "' || trim(p_autocash_rule) || '" is not an active EBS AR AutoCash Hierarchy.';
    end if;
    if not lov_exists('GROUPING_RULE', p_grouping_rule, l_proj_id) then
      return 'Grouping Rule "' || trim(p_grouping_rule) || '" is not a valid EBS AR AutoInvoice Grouping Rule.';
    end if;
    if not valid_gl_9seg(p_gl_rec) then
      return 'Receivable GL Account must have exactly 9 dot-separated segments (e.g. 010.0000.12100.000...).';
    end if;
    if not valid_gl_9seg(p_gl_rev) then
      return 'Revenue GL Account must have exactly 9 dot-separated segments.';
    end if;
    if not valid_gl_9seg(p_gl_tax) then
      return 'Tax GL Account must have exactly 9 dot-separated segments.';
    end if;
    if not valid_gl_9seg(p_gl_freight) then
      return 'Freight GL Account must have exactly 9 dot-separated segments.';
    end if;
    return null;
  end validate_site_use_row;

  function validate_prof_amt_row(
    p_include_yn      in varchar2,
    p_currency_code   in varchar2,
    p_overall_limit   in varchar2,
    p_trx_limit       in varchar2,
    p_project_id      in number default null
  ) return varchar2 is
    l_proj_id number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
    l_ovr number;
    l_trx number;
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Include must be Y or N.';
    end if;
    if upper(trim(p_include_yn)) = 'N' then
      return null;
    end if;
    if trim(p_currency_code) is null or not lov_exists('CURRENCY', p_currency_code, l_proj_id) then
      return 'Currency "' || trim(p_currency_code) || '" must be a valid enabled EBS Currency.';
    end if;
    if not parse_num_clean(p_overall_limit, l_ovr)
       or (l_ovr is not null and (l_ovr < 0 or l_ovr >= 1e18 or round(l_ovr, 6) <> l_ovr)) then
      return 'Overall Credit Limit must be a non-negative number below 1,000,000,000,000,000,000 with at most 6 decimal places.';
    end if;
    if not parse_num_clean(p_trx_limit, l_trx)
       or (l_trx is not null and (l_trx < 0 or l_trx >= 1e18 or round(l_trx, 6) <> l_trx)) then
      return 'Order Credit Limit must be a non-negative number below 1,000,000,000,000,000,000 with at most 6 decimal places.';
    end if;
    if l_ovr is not null and l_trx is not null and l_ovr > 0 and l_trx > l_ovr then
      return 'Order Credit Limit (' || l_trx || ') cannot exceed Overall Credit Limit (' || l_ovr || ').';
    end if;
    return null;
  end validate_prof_amt_row;

  function validate_contact_row(
    p_include_yn        in varchar2,
    p_primary_flag      in varchar2,
    p_first_name        in varchar2,
    p_last_name         in varchar2,
    p_email             in varchar2,
    p_validate_email_yn in varchar2 default 'Y'
  ) return varchar2 is
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Contact Include must be Y or N.';
    end if;
    if upper(trim(nvl(p_primary_flag, 'N'))) not in ('Y', 'N') then
      return 'Primary Flag must be Y or N.';
    end if;
    if upper(trim(p_include_yn)) = 'N' then
      return null;
    end if;
    if trim(p_last_name) is null and trim(p_email) is null then
      return 'Included Contacts must have at least a Last Name or an Email Address.';
    end if;
    if nvl(upper(trim(p_validate_email_yn)), 'Y') = 'Y'
       and trim(p_email) is not null
       and not regexp_like(trim(p_email), '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$') then
      return 'Email Address "' || trim(p_email) || '" is not a valid email format (user@domain.com).';
    end if;
    return null;
  end validate_contact_row;

  function validate_acct_relate_row(
    p_include_yn      in varchar2,
    p_bill_to_flag    in varchar2,
    p_ship_to_flag    in varchar2,
    p_reciprocal_flag in varchar2
  ) return varchar2 is
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Relationship Include must be Y or N.';
    end if;
    if upper(trim(nvl(p_bill_to_flag, 'N'))) not in ('Y', 'N') then
      return 'Bill-To Allowed flag must be Y or N.';
    end if;
    if upper(trim(nvl(p_ship_to_flag, 'N'))) not in ('Y', 'N') then
      return 'Ship-To Allowed flag must be Y or N.';
    end if;
    if upper(trim(nvl(p_reciprocal_flag, 'N'))) not in ('Y', 'N') then
      return 'Reciprocal Flag must be Y or N.';
    end if;
    return null;
  end validate_acct_relate_row;

  function validate_payment_instr_row(
    p_include_yn        in varchar2,
    p_primary_flag      in varchar2,
    p_order_of_pref     in varchar2,
    p_receipt_method    in varchar2,
    p_project_id        in number   default null,
    p_assignment_source in varchar2 default null
  ) return varchar2 is
    l_pref    number;
    l_proj_id number := coalesce(p_project_id, to_number(v('P0_PROJECT_ID') default null on conversion error));
  begin
    if upper(trim(nvl(p_include_yn, 'X'))) not in ('Y', 'N') then
      return 'Payment Instrument Include must be Y or N.';
    end if;
    if trim(p_primary_flag) is not null and upper(trim(p_primary_flag)) not in ('Y', 'N') then
      return 'Primary Flag must be Y or N.';
    end if;
    if upper(trim(p_include_yn)) = 'N' then
      return null;
    end if;
    if upper(trim(nvl(p_assignment_source, 'X'))) = 'AR_RECEIPT_METHOD' and trim(p_receipt_method) is null then
      return 'Target Receipt Method is required for included AR_RECEIPT_METHOD rows.';
    end if;
    if trim(p_order_of_pref) is not null then
      if not parse_num_clean(p_order_of_pref, l_pref) or l_pref < 1 or l_pref > 999 or trunc(l_pref) <> l_pref then
        return 'Preference Order must be a whole number between 1 and 999.';
      end if;
    end if;
    if trim(p_receipt_method) is not null and not lov_exists('RECEIPT_METHOD', p_receipt_method, l_proj_id) then
      return 'Receipt Method "' || trim(p_receipt_method) || '" is not an active AR Receipt Method for the active Operating Unit.';
    end if;
    return null;
  end validate_payment_instr_row;

  procedure sync_project_metadata(p_project_id in number) is
    l_link varchar2(128);
    l_cached pls_integer;
  begin
    begin
      select p.db_link_name into l_link
        from xxcr_projects p
       where p.project_id = p_project_id;
    exception
      when no_data_found then
        return;
    end;
    l_link := normalize_db_link(l_link);
    select count(*) into l_cached
      from xxcr_ebs_ou_cache c
     where c.db_link_name = l_link
       and rownum = 1;
    if l_cached = 0 then
      ensure_ebs_caches(l_link);
    end if;

    for r in (
      select p.project_id,
             p.src_org_id,
             p.tgt_org_id,
             src.operating_unit_name as src_ou_name,
             src.ledger_id           as src_ledger_id,
             src.ledger_name         as src_ledger_name,
             src.currency_code       as src_currency_code,
             src.chart_of_accounts_id as src_coa_id,
             tgt.operating_unit_name as tgt_ou_name,
             tgt.ledger_id           as tgt_ledger_id,
             tgt.ledger_name         as tgt_ledger_name,
             tgt.currency_code       as tgt_currency_code,
             tgt.chart_of_accounts_id as tgt_coa_id,
             tgt.legal_entity_id     as tgt_le_id,
             tgt.legal_entity_name   as tgt_le_name
        from xxcr_projects p
        left join xxcr_ebs_ou_cache src on src.db_link_name = l_link and src.org_id = p.src_org_id
        left join xxcr_ebs_ou_cache tgt on tgt.db_link_name = l_link and tgt.org_id = p.tgt_org_id
       where p.project_id = p_project_id
    ) loop
      update xxcr_projects
         set src_ou_name           = r.src_ou_name,
             src_ledger_id         = r.src_ledger_id,
             src_ledger_name       = r.src_ledger_name,
             src_currency_code     = r.src_currency_code,
             src_coa_id            = r.src_coa_id,
             tgt_ou_name           = case when r.tgt_org_id is null then null else r.tgt_ou_name end,
             tgt_ledger_id         = case when r.tgt_org_id is null then null else r.tgt_ledger_id end,
             tgt_ledger_name       = case when r.tgt_org_id is null then null else r.tgt_ledger_name end,
             tgt_currency_code     = case when r.tgt_org_id is null then null else r.tgt_currency_code end,
             tgt_coa_id            = case when r.tgt_org_id is null then null else r.tgt_coa_id end,
             tgt_legal_entity_id   = case when r.tgt_org_id is null then null else r.tgt_le_id end,
             tgt_legal_entity_name = case when r.tgt_org_id is null then null else r.tgt_le_name end,
             updated_at            = systimestamp
       where project_id = p_project_id;
    end loop;
  end sync_project_metadata;

  procedure update_target_scope(
    p_project_id in number,
    p_tgt_org_id in number default null,
    p_tgt_bsv    in varchar2 default null
  ) is
    l_bsv        varchar2(30) := trim(p_tgt_bsv);
    l_prev_org   number;
    l_prev_bsv   varchar2(30);
    l_coa_id     number;
    l_bsv_pos    pls_integer := 1;
    l_link       varchar2(128);
    l_began      boolean := false;
  begin
    if l_bsv is not null and (length(l_bsv) > 30 or regexp_like(l_bsv, '[.[:space:]]')) then
      raise_application_error(-20549, 'Target BSV must be at most 30 characters with no dots or whitespace.');
    end if;

    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    begin
      select tgt_org_id, trim(tgt_bsv)
        into l_prev_org, l_prev_bsv
        from xxcr_projects
       where project_id = p_project_id
         for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    xxcr_ctx_pkg.begin_system_update;
    l_began := true;

    if (l_prev_org is null and p_tgt_org_id is not null)
       or (l_prev_org is not null and p_tgt_org_id is null)
       or (l_prev_org <> p_tgt_org_id)
       or (l_prev_bsv is null and l_bsv is not null)
       or (l_prev_bsv is not null and l_bsv is null)
       or (l_prev_bsv <> l_bsv) then
      supersede_export_batches(p_project_id);
    end if;

    update xxcr_projects
       set tgt_org_id        = p_tgt_org_id,
           tgt_bsv           = l_bsv,
           snapshot_revision = nvl(snapshot_revision, 0) + 1,
           updated_at        = systimestamp
     where project_id = p_project_id;

    sync_project_metadata(p_project_id);

    select coalesce(tgt_coa_id, src_coa_id), db_link_name
      into l_coa_id, l_link
      from xxcr_projects
     where project_id = p_project_id;
    l_bsv_pos := get_balancing_segment_num(l_coa_id, l_link);

    update xxcr_stg_sites
       set tgt_org_id = p_tgt_org_id,
           updated_at = systimestamp
     where project_id = p_project_id;

    if l_bsv is not null then
      update xxcr_stg_site_uses
         set tgt_gl_rec_concat     = remap_gl_bsv(nvl(tgt_gl_rec_concat, src_gl_rec_concat), l_bsv, l_bsv_pos),
             tgt_gl_rev_concat     = remap_gl_bsv(nvl(tgt_gl_rev_concat, src_gl_rev_concat), l_bsv, l_bsv_pos),
             tgt_gl_tax_concat     = remap_gl_bsv(nvl(tgt_gl_tax_concat, src_gl_tax_concat), l_bsv, l_bsv_pos),
             tgt_gl_freight_concat = remap_gl_bsv(nvl(tgt_gl_freight_concat, src_gl_freight_concat), l_bsv, l_bsv_pos),
             updated_at            = systimestamp
       where project_id = p_project_id;
    else
      -- Target BSV is blank/TBD: restore GL_BALANCING segment back to each row's Source BSV while keeping remaining segments
      update xxcr_stg_site_uses
         set tgt_gl_rec_concat     = case when src_gl_rec_concat is not null and get_gl_segment(src_gl_rec_concat, l_bsv_pos) is not null
                                          then remap_gl_bsv(nvl(tgt_gl_rec_concat, src_gl_rec_concat), get_gl_segment(src_gl_rec_concat, l_bsv_pos), l_bsv_pos)
                                          else nvl(tgt_gl_rec_concat, src_gl_rec_concat) end,
             tgt_gl_rev_concat     = case when src_gl_rev_concat is not null and get_gl_segment(src_gl_rev_concat, l_bsv_pos) is not null
                                          then remap_gl_bsv(nvl(tgt_gl_rev_concat, src_gl_rev_concat), get_gl_segment(src_gl_rev_concat, l_bsv_pos), l_bsv_pos)
                                          else nvl(tgt_gl_rev_concat, src_gl_rev_concat) end,
             tgt_gl_tax_concat     = case when src_gl_tax_concat is not null and get_gl_segment(src_gl_tax_concat, l_bsv_pos) is not null
                                          then remap_gl_bsv(nvl(tgt_gl_tax_concat, src_gl_tax_concat), get_gl_segment(src_gl_tax_concat, l_bsv_pos), l_bsv_pos)
                                          else nvl(tgt_gl_tax_concat, src_gl_tax_concat) end,
             tgt_gl_freight_concat = case when src_gl_freight_concat is not null and get_gl_segment(src_gl_freight_concat, l_bsv_pos) is not null
                                          then remap_gl_bsv(nvl(tgt_gl_freight_concat, src_gl_freight_concat), get_gl_segment(src_gl_freight_concat, l_bsv_pos), l_bsv_pos)
                                          else nvl(tgt_gl_freight_concat, src_gl_freight_concat) end,
             updated_at            = systimestamp
       where project_id = p_project_id;
    end if;

    sync_deltas(p_project_id);
    validate_project(p_project_id);
    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'TARGET_SCOPE_UPDATED',
      p_project_id => p_project_id,
      p_details    => 'TgtOrg=' || nvl(to_char(p_tgt_org_id), 'TBD') || '; TgtBSV=' || nvl(l_bsv, 'TBD')
    );
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end update_target_scope;

  procedure seed_default_project(p_project_id out number) is
    l_id number;
  begin
    select min(project_id) into l_id from xxcr_projects;
    if l_id is not null then
      p_project_id := l_id;
      return;
    end if;

    insert into xxcr_projects (
      project_code,
      project_name,
      description,
      db_link_name,
      src_org_id,
      tgt_org_id,
      tgt_bsv,
      filter_active_months,
      filter_open_ar_only,
      max_customers,
      status
    ) values (
      'AU_AWP_17001_ROLLOUT',
      'Australia AWP (Ledger 17001) to New OU Customer Rollout',
      'Extracts AWP customers, addresses, site uses, GL accounts, credit limits, and contacts from Terex Australia (OU 14474 / Ledger 17001) over the ADG link. Target OU and Target BSV are optional until configured.',
      'ADG',
      14474,
      null,
      null,
      36,
      'N',
      null,
      'DRAFT'
    ) returning project_id into l_id;

    sync_project_metadata(l_id);
    p_project_id := l_id;
  end seed_default_project;

  procedure create_project(
    p_project_code    in  varchar2,
    p_project_name    in  varchar2,
    p_src_org_id      in  number,
    p_tgt_org_id      in  number   default null,
    p_tgt_bsv         in  varchar2 default null,
    p_awp_seg7_re     in  varchar2 default '^1[0-9]{3}$',
    p_active_months   in  number   default 36,
    p_description     in  varchar2 default null,
    p_new_project_id  out number,
    p_db_link_name    in  varchar2 default 'TMS'
  ) is
    l_raw_code varchar2(4000) := upper(regexp_replace(trim(p_project_code), '[^A-Za-z0-9_-]+', '_'));
    l_raw_name varchar2(4000) := trim(p_project_name);
    l_code     varchar2(50);
    l_name     varchar2(200);
    l_bsv      varchar2(30)   := trim(p_tgt_bsv);
    l_re       varchar2(60);
    l_mths     number         := nvl(p_active_months, 36);
    l_cnt      pls_integer;
    l_src_cnt  pls_integer;
    l_tgt_cnt  pls_integer;
    l_id       number;
    l_link varchar2(128) := normalize_db_link(p_db_link_name);
  begin
    assert_db_link_exists(l_link);
    if l_raw_code is null or l_raw_name is null or p_src_org_id is null then
      raise_application_error(-20410, 'Project Code, Project Name, and Source Operating Unit are required to create a conversion project.');
    end if;

    if length(l_raw_code) > 50 then
      raise_application_error(-20533, 'Project Code cannot exceed 50 characters (received ' || length(l_raw_code) || ' characters).');
    end if;

    if length(l_raw_name) > 200 then
      raise_application_error(-20533, 'Project Name cannot exceed 200 characters (received ' || length(l_raw_name) || ' characters).');
    end if;

    if l_bsv is not null and (length(l_bsv) > 30 or regexp_like(l_bsv, '[.[:space:]]')) then
      raise_application_error(-20549, 'Target BSV must be at most 30 characters with no dots or whitespace.');
    end if;

    if not is_valid_regex(p_awp_seg7_re) then
      raise_application_error(-20548, 'Invalid Product Line filter. Use a prefix/wildcard (e.g. 4%, 4010, 4%, 5%) or a valid Oracle regex (<= 60 chars).');
    end if;
    l_re := normalize_product_line_filter(p_awp_seg7_re);

    l_code := l_raw_code;
    l_name := l_raw_name;

    select count(*) into l_cnt from xxcr_projects where upper(project_code) = l_code;
    if l_cnt > 0 then
      raise_application_error(-20411, 'A conversion project with Project Code "' || l_code || '" already exists.');
    end if;

    select count(*) into l_cnt
      from xxcr_ebs_ou_cache c
     where c.db_link_name = l_link
       and rownum = 1;
    if l_cnt = 0 then
      ensure_ebs_caches(l_link);
    end if;
    select count(case when c.org_id = p_src_org_id then 1 end),
           count(case when c.org_id = p_tgt_org_id then 1 end)
      into l_src_cnt, l_tgt_cnt
      from xxcr_ebs_ou_cache c
     where c.db_link_name = l_link
       and c.org_id in (p_src_org_id, p_tgt_org_id);
    if l_src_cnt = 0 then
      raise_application_error(-20410, 'Source Operating Unit ' || p_src_org_id || ' is unavailable for EBS link ' || l_link || '.');
    end if;
    if p_tgt_org_id is not null and l_tgt_cnt = 0 then
      raise_application_error(-20410, 'Target Operating Unit ' || p_tgt_org_id || ' is unavailable for EBS link ' || l_link || '.');
    end if;

    insert into xxcr_projects (
      project_code,
      project_name,
      description,
      db_link_name,
      src_org_id,
      tgt_org_id,
      tgt_bsv,
      filter_active_months,
      filter_open_ar_only,
      filter_awp_seg7_re,
      max_customers,
      status
    ) values (
      l_code,
      l_name,
      nvl(trim(p_description), 'Concurrent Customer OU Rollout project extracted from Source OU ' || p_src_org_id || ' over @' || l_link || '.'),
      l_link,
      p_src_org_id,
      p_tgt_org_id,
      l_bsv,
      l_mths,
      'N',
      l_re,
      null,
      'DRAFT'
    ) returning project_id into l_id;

    sync_project_metadata(l_id);

    begin
      xxcr_security_pkg.log_security_event(
        p_event_code => 'PROJECT_CREATED',
        p_project_id => l_id,
        p_details    => 'Code=' || l_code || '; SrcOrg=' || p_src_org_id || '; TgtOrg=' || nvl(to_char(p_tgt_org_id), 'TBD') || '; TgtBSV=' || nvl(l_bsv, 'TBD')
      );
    exception
      when others then
        null;
    end;

    p_new_project_id := l_id;
  end create_project;

  ------------------------------------------------------------------------------
  -- 3. Core Extract from the project EBS link (100% DRIVING_SITE Remote Execution)
  --    Extracts ALL Customers, Sites, Site Uses, GL Accounts & Contacts related
  --    to AWP (Segment 7 matching filter_awp_seg7_re, default ^1[0-9]{3}$)
  --    across AR (36M or Open AR), Open Sales Orders, and Active Service/Warranty
  --    Contracts in the Source Ledger / Operating Unit.
  ------------------------------------------------------------------------------
  procedure get_project_work_counts(
    p_project_id  in  number,
    p_mod_cnt     out number,
    p_dup_res_cnt out number,
    p_ack_cnt     out number
  ) is
    l_last_ext timestamp with time zone;
    l_c1 number := 0;
    l_c2 number := 0;
    l_c3 number := 0;
    l_c4 number := 0;
    l_c5 number := 0;
    l_c6 number := 0;
    l_c7 number := 0;
    l_c8 number := 0;
  begin
    p_mod_cnt := 0;
    p_dup_res_cnt := 0;
    p_ack_cnt := 0;

    if p_project_id is null then
      return;
    end if;

    begin
      select nvl(last_extract_at, timestamp '1900-01-01 00:00:00 +00:00')
        into l_last_ext
        from xxcr_projects
       where project_id = p_project_id;
    exception
      when no_data_found then
        return;
    end;

    select count(*) into l_c1 from xxcr_stg_customers     where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c2 from xxcr_stg_sites         where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c3 from xxcr_stg_site_uses     where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c4 from xxcr_stg_contacts      where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c5 from xxcr_stg_profile_amts  where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c6 from xxcr_stg_acct_relates  where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c7 from xxcr_stg_payment_instr where project_id = p_project_id and user_updated_at > l_last_ext;
    select count(*) into l_c8 from xxcr_xls_deltas        where project_id = p_project_id and created_at > l_last_ext;

    p_mod_cnt := l_c1 + l_c2 + l_c3 + l_c4 + l_c5 + l_c6 + l_c7 + l_c8;

    select (select count(*)
              from xxcr_duplicates
             where project_id = p_project_id
               and resolution_action <> 'OPEN')
         + (select count(*)
              from xxcr_ai_dup_suggestions
             where project_id = p_project_id
               and status in ('APPLIED', 'RULE'))
      into p_dup_res_cnt
      from dual;

    select count(*)
      into p_ack_cnt
      from xxcr_val_errors
     where project_id = p_project_id
       and ack_yn = 'Y';
  end get_project_work_counts;

  function get_unreviewed_ai_count(p_project_id in number) return number is
    l_count number;
  begin
    if p_project_id is null then
      return 0;
    end if;

    select count(*)
      into l_count
      from xxcr_ai_dup_suggestions xads
     where xads.project_id=p_project_id and
           xads.status='NEW';

    return l_count;
  end get_unreviewed_ai_count;

  procedure assert_no_running_ai_jobs(p_project_id in number) is
    l_running pls_integer := 0;
    l_pattern varchar2(200) := 'XXCR\_AI\_REV\_' || to_char(trunc(p_project_id)) || '\_%';
  begin
    if p_project_id is null then
      return;
    end if;
    select count(*)
      into l_running
      from user_scheduler_jobs
     where job_name like l_pattern escape '\';
    if l_running > 0 then
      raise_application_error(
        -20609,
        'An AI duplicate review is currently running in the background for this project ('
        || l_running || ' active job(s)). Wait for it to finish before re-extracting, clearing, or deleting.'
      );
    end if;
  end assert_no_running_ai_jobs;

  function extract_job_name(p_project_id in number) return varchar2 is
  begin
    return 'XXCR_EXTRACT_' || to_char(trunc(p_project_id));
  end extract_job_name;

  function is_extract_running(p_project_id in number) return varchar2 is
    l_running pls_integer := 0;
    l_job     varchar2(128);
  begin
    if p_project_id is null then
      return 'N';
    end if;
    l_job := extract_job_name(p_project_id);
    select count(*)
      into l_running
      from user_scheduler_jobs
     where job_name = l_job
       and state in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');
    return case when l_running > 0 then 'Y' else 'N' end;
  end is_extract_running;

  procedure assert_no_running_extract_job(p_project_id in number) is
  begin
    if is_extract_running(p_project_id) = 'Y' then
      raise_application_error(
        -20555,
        'A background EBS extract is already running for this project. Click "Refresh Status" on Page 1 to monitor progress.'
      );
    end if;
  end assert_no_running_extract_job;

  procedure clear_project_extract(
    p_project_id       in  number,
    p_force_discard_yn in  varchar2 default 'N',
    p_cleared_rows     out number
  ) is
    l_proj        xxcr_projects%rowtype;
    l_mod_cnt     number := 0;
    l_dup_res_cnt number := 0;
    l_ack_cnt     number := 0;
    l_cleared     number := 0;
    l_cust_cnt    number := 0;
    l_began       boolean := false;
  begin
    p_cleared_rows := 0;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_admin_project(p_project_id)) then
      raise_application_error(-20520, 'Rollout Administrator access on the active project is required to clear extracted data.');
    end if;

    assert_no_running_dup_scan_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_extract_job(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    get_project_work_counts(
      p_project_id  => p_project_id,
      p_mod_cnt     => l_mod_cnt,
      p_dup_res_cnt => l_dup_res_cnt,
      p_ack_cnt     => l_ack_cnt
    );
    if upper(trim(nvl(p_force_discard_yn, 'N'))) <> 'Y'
       and (l_mod_cnt + l_dup_res_cnt + l_ack_cnt) > 0 then
      raise_application_error(
        -20530,
        'Clear Extract Blocked: Project "' || l_proj.project_code || '" has existing cleansing work ('
        || l_mod_cnt || ' user-edited row(s)/delta(s), '
        || l_dup_res_cnt || ' duplicate/AI decision(s), '
        || l_ack_cnt || ' acknowledged warning(s)). '
        || 'Set "Allow Erasing Existing Work?" to Yes before clearing.'
      );
    end if;

    xxcr_ctx_pkg.begin_system_update;
    l_began := true;

    delete from xxcr_gl_val_work where project_id = p_project_id;

    delete from xxcr_xls_deltas where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    update xxcr_xls_imports
       set status = 'SUPERSEDED'
     where project_id = p_project_id
       and status in ('APPLIED', 'APPLIED_WITH_ERRORS');

    update xxcr_dup_imports
       set status = 'SUPERSEDED'
     where project_id = p_project_id
       and status in ('MERGED', 'MERGED_WITH_ERRORS');

    supersede_export_batches(p_project_id);

    delete from xxcr_ai_dup_suggestions where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_val_errors where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_duplicates where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_edit_log where project_id = p_project_id;

    delete from xxcr_stg_payment_instr where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_acct_relates where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_profile_amts where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_contacts where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_site_uses where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_sites where project_id = p_project_id;
    l_cleared := l_cleared + sql%rowcount;

    delete from xxcr_stg_customers where project_id = p_project_id;
    l_cust_cnt := sql%rowcount;
    l_cleared  := l_cleared + l_cust_cnt;

    update xxcr_projects
       set status               = 'DRAFT',
           last_extract_at      = null,
           extracted_db_link_name = null,
           extracted_src_org_id   = null,
           extract_wave_no      = 1,
           last_catchup_at      = null,
           last_catchup_summary = null,
           dup_xls_dl_by        = null,
           dup_xls_dl_at        = null,
           cust_xls_dl_by       = null,
           cust_xls_dl_at       = null,
           snapshot_revision    = nvl(snapshot_revision, 0) + 1,
           updated_at           = systimestamp
     where project_id = p_project_id;

    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;

    p_cleared_rows := l_cleared;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'EXTRACT_CLEARED',
      p_project_id => p_project_id,
      p_details    => 'Code=' || l_proj.project_code || '; ClearedCustomers=' || l_cust_cnt || '; TotalRowsCleared=' || l_cleared
    );
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end clear_project_extract;

  procedure delete_project(
    p_project_id       in  number,
    p_force_discard_yn in  varchar2 default 'N',
    p_next_project_id  out number
  ) is
    l_proj        xxcr_projects%rowtype;
    l_other_cnt   pls_integer := 0;
    l_mod_cnt     number := 0;
    l_dup_res_cnt number := 0;
    l_ack_cnt     number := 0;
    l_cust_cnt    number := 0;
    l_began       boolean := false;
  begin
    p_next_project_id := null;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.is_admin) then
      raise_application_error(-20520, 'Global Rollout Administrator access is required to delete a conversion project.');
    end if;

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    select count(*) into l_other_cnt from xxcr_projects where project_id <> p_project_id;
    if l_other_cnt = 0 then
      raise_application_error(
        -20550,
        'Cannot delete the last remaining conversion project ("' || l_proj.project_code
        || '"). Create another project first, or use "Clear Extract Data" to empty its staged data.'
      );
    end if;

    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_extract_job(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    get_project_work_counts(
      p_project_id  => p_project_id,
      p_mod_cnt     => l_mod_cnt,
      p_dup_res_cnt => l_dup_res_cnt,
      p_ack_cnt     => l_ack_cnt
    );
    if upper(trim(nvl(p_force_discard_yn, 'N'))) <> 'Y'
       and (l_mod_cnt + l_dup_res_cnt + l_ack_cnt) > 0 then
      raise_application_error(
        -20530,
        'Delete Project Blocked: Project "' || l_proj.project_code || '" has existing cleansing work ('
        || l_mod_cnt || ' user-edited row(s)/delta(s), '
        || l_dup_res_cnt || ' duplicate/AI decision(s), '
        || l_ack_cnt || ' acknowledged warning(s)). '
        || 'Set "Allow Erasing Existing Work?" to Yes before deleting.'
      );
    end if;

    select count(*) into l_cust_cnt from xxcr_stg_customers where project_id = p_project_id;

    xxcr_ctx_pkg.begin_system_update;
    l_began := true;

    delete from xxcr_gl_val_work        where project_id = p_project_id;
    delete from xxcr_stg_edit_log       where project_id = p_project_id;
    delete from xxcr_xls_deltas         where project_id = p_project_id;
    delete from xxcr_xls_imports        where project_id = p_project_id;
    delete from xxcr_ai_dup_history     where project_id = p_project_id;
    delete from xxcr_ai_dup_suggestions where project_id = p_project_id;
    delete from xxcr_val_errors         where project_id = p_project_id;
    delete from xxcr_duplicates         where project_id = p_project_id;
    delete from xxcr_dup_imports        where project_id = p_project_id;
    delete from xxcr_stg_payment_instr  where project_id = p_project_id;
    delete from xxcr_stg_acct_relates   where project_id = p_project_id;
    delete from xxcr_stg_profile_amts   where project_id = p_project_id;
    delete from xxcr_stg_contacts       where project_id = p_project_id;
    delete from xxcr_stg_site_uses      where project_id = p_project_id;
    delete from xxcr_stg_sites          where project_id = p_project_id;
    delete from xxcr_stg_customers      where project_id = p_project_id;
    delete from xxcr_map_rules          where project_id = p_project_id;
    delete from xxcr_bg_progress        where project_id = p_project_id;
    delete from xxcr_project_access     where project_id = p_project_id;
    delete from xxcr_projects           where project_id = p_project_id;

    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;

    p_next_project_id := xxcr_security_pkg.resolve_active_project(null, 'Y');
    if p_next_project_id is null then
      select min(project_id) into p_next_project_id from xxcr_projects;
    end if;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'PROJECT_DELETED',
      p_project_id => p_project_id,
      p_details    => 'DeletedCode=' || l_proj.project_code || '; SrcOrg=' || l_proj.src_org_id
                      || '; DeletedCusts=' || l_cust_cnt || '; NextProjectID=' || nvl(to_char(p_next_project_id), 'NONE')
    );
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end delete_project;

  procedure extract_project_data(
    p_project_id       in number,
    p_force_discard_yn in varchar2 default 'N'
  ) is
    l_proj xxcr_projects%rowtype;
    l_link varchar2(128);
    l_mod_cnt     number := 0;
    l_dup_res_cnt number := 0;
    l_ack_cnt     number := 0;

    type t_num_map is table of number index by varchar2(40);
    type t_str_map is table of varchar2(60) index by varchar2(40);
    type t_id_list is table of number index by pls_integer;

    l_cust_id_map     t_num_map; -- to_char(src_cust_account_id)  -> stg_cust_id
    l_site_id_map     t_num_map; -- to_char(src_cust_acct_site_id)-> stg_site_id
    l_su_scope_map    t_str_map; -- to_char(site_use_id)          -> scope_class
    l_cust_scope_map  t_str_map; -- to_char(cust_account_id)      -> scope_class
    l_seen_cust       t_num_map;
    l_seen_site       t_num_map;
    l_seen_su         t_num_map;

    l_cust_ids        t_id_list;
    l_site_ids        t_id_list;
    l_su_ids          t_id_list;

    type r_scope_remote is record (
      site_use_id         number,
      cust_acct_site_id   number,
      cust_account_id     number,
      bill_to_site_use_id number,
      bill_to_acct_site_id number,
      scope_class         varchar2(60)
    );
    type t_scope_remote_tab is table of r_scope_remote;
    l_scope_remote t_scope_remote_tab;

    type r_cust_remote is record (
      party_id             number,
      party_number         varchar2(30),
      party_name           varchar2(360),
      party_type           varchar2(30),
      tax_reference        varchar2(60),
      jgzz_fiscal_code     varchar2(60),
      duns_number_c        varchar2(30),
      cust_account_id      number,
      account_number       varchar2(30),
      account_name         varchar2(240),
      customer_type        varchar2(30),
      customer_class_code  varchar2(30),
      sales_channel_code   varchar2(30),
      profile_class_id     number,
      profile_class_name   varchar2(60),
      payment_term_id      number,
      payment_term_name    varchar2(60),
      credit_checking      varchar2(1),
      credit_hold          varchar2(1),
      collector_name       varchar2(100),
      credit_currency      varchar2(15),
      overall_credit_limit number,
      trx_credit_limit     number,
      open_ar_amt          number,
      trx_cnt_recent       number,
      last_trx_date        date
    );
    type t_cust_remote_tab is table of r_cust_remote;
    l_cust_remote t_cust_remote_tab;

    type r_site_remote is record (
      cust_account_id      number,
      account_number       varchar2(30),
      cust_acct_site_id    number,
      party_site_id        number,
      party_site_number    varchar2(30),
      party_site_name      varchar2(240),
      location_id          number,
      country              varchar2(60),
      address1             varchar2(240),
      address2             varchar2(240),
      address3             varchar2(240),
      address4             varchar2(240),
      city                 varchar2(60),
      state                varchar2(60),
      province             varchar2(60),
      county               varchar2(60),
      postal_code          varchar2(60),
      ece_tp_location_code varchar2(60),
      customer_category    varchar2(30)
    );
    type t_site_remote_tab is table of r_site_remote;
    l_site_remote t_site_remote_tab;

    type r_su_remote is record (
      cust_account_id       number,
      account_number        varchar2(30),
      cust_acct_site_id     number,
      site_use_id           number,
      site_use_code         varchar2(30),
      location_code         varchar2(40),
      primary_flag          varchar2(1),
      bill_to_site_use_id   number,
      bill_to_location_code varchar2(40),
      payment_term_id       number,
      payment_term_name     varchar2(60),
      salesrep_id           number,
      salesrep_name         varchar2(240),
      order_type_id         number,
      order_type_name       varchar2(100),
      price_list_id         number,
      price_list_name       varchar2(240),
      warehouse_id          number,
      warehouse_code        varchar2(10),
      fob_point             varchar2(30),
      freight_term          varchar2(30),
      tax_code              varchar2(50),
      tax_rounding_rule     varchar2(30),
      tax_header_level_flag varchar2(1),
      gl_id_rec             number,
      gl_rec_concat         varchar2(240),
      gl_id_rev             number,
      gl_rev_concat         varchar2(240),
      gl_id_tax             number,
      gl_tax_concat         varchar2(240),
      gl_id_freight         number,
      gl_freight_concat     varchar2(240),
      profile_class_name    varchar2(60),
      collector_name        varchar2(100),
      credit_checking       varchar2(1),
      credit_hold           varchar2(1),
      credit_currency       varchar2(15),
      overall_credit_limit  number,
      trx_credit_limit      number
    );
    type t_su_remote_tab is table of r_su_remote;
    l_su_remote t_su_remote_tab;

    type r_cnt_remote is record (
      cust_account_id      number,
      account_number       varchar2(30),
      cust_acct_site_id    number,
      cust_account_role_id number,
      rel_party_id         number,
      person_party_id      number,
      org_contact_id       number,
      first_name           varchar2(150),
      last_name            varchar2(150),
      job_title            varchar2(100),
      department           varchar2(60),
      primary_flag         varchar2(1),
      email_address        varchar2(320),
      phone_country_code   varchar2(10),
      phone_area_code      varchar2(10),
      phone_number         varchar2(40),
      phone_extension      varchar2(20)
    );
    type t_cnt_remote_tab is table of r_cnt_remote;
    l_cnt_remote t_cnt_remote_tab;

    l_max_cust      number;
    l_active_months number;
    l_cutoff_date   date;
    l_awp_re        varchar2(60);
    l_name_filter   varchar2(240);
    l_stg_cust_id   number;
    l_stg_site_id   number;
    l_addr_hash     varchar2(64);
    l_first         pls_integer;
    l_last          pls_integer;
    l_csv           varchar2(32767);
    l_sql           clob;
    l_bsv_pos       pls_integer := 1;
    l_began         boolean := false;

    function build_id_csv(p_list in t_id_list, p_from in pls_integer, p_to in pls_integer) return varchar2 is
      l_res varchar2(32767);
    begin
      for idx in p_from .. p_to loop
        if l_res is not null then
          l_res := l_res || ',';
        end if;
        l_res := l_res || to_char(p_list(idx));
      end loop;
      return l_res;
    end build_id_csv;
  begin
    assert_no_running_ai_jobs(p_project_id);

    get_project_work_counts(
      p_project_id  => p_project_id,
      p_mod_cnt     => l_mod_cnt,
      p_dup_res_cnt => l_dup_res_cnt,
      p_ack_cnt     => l_ack_cnt
    );
    if upper(trim(nvl(p_force_discard_yn, 'N'))) <> 'Y'
       and (l_mod_cnt + l_dup_res_cnt + l_ack_cnt) > 0 then
      raise_application_error(
        -20530,
        'Re-Extract Blocked: Project has existing cleansing work ('
        || l_mod_cnt || ' user-edited row(s)/delta(s), '
        || l_dup_res_cnt || ' resolved duplicate(s), '
        || l_ack_cnt || ' acknowledged warning(s)). '
        || 'Set "Allow Erasing Existing Work?" to Yes before re-extracting.'
      );
    end if;

    xxcr_ctx_pkg.begin_system_update;
    l_began := true;
    lock_project_row(p_project_id);
    sync_project_metadata(p_project_id);
    select * into l_proj from xxcr_projects where project_id = p_project_id;
    l_link := normalize_db_link(l_proj.db_link_name);
    assert_db_link_exists(l_link);

    l_max_cust      := l_proj.max_customers; -- NULL means ALL qualifying customers
    l_active_months := nvl(l_proj.filter_active_months, 36);
    l_cutoff_date   := add_months(trunc(sysdate), -l_active_months);
    l_awp_re        := normalize_product_line_filter(l_proj.filter_awp_seg7_re);
    l_name_filter   := upper(trim(l_proj.filter_cust_name_like));

    -- Clear prior staged data and Excel delta lineage for this project before fresh extract
    delete from xxcr_xls_deltas    where project_id = p_project_id;
    update xxcr_xls_imports
       set status = 'SUPERSEDED'
     where project_id = p_project_id
       and status in ('APPLIED', 'APPLIED_WITH_ERRORS');
    update xxcr_dup_imports
       set status = 'SUPERSEDED'
     where project_id = p_project_id
       and status in ('MERGED', 'MERGED_WITH_ERRORS');
    supersede_export_batches(p_project_id);
    delete from xxcr_ai_dup_suggestions where project_id = p_project_id;
    delete from xxcr_val_errors    where project_id = p_project_id;
    delete from xxcr_duplicates    where project_id = p_project_id;
    delete from xxcr_stg_edit_log  where project_id = p_project_id;
    delete from xxcr_stg_payment_instr where project_id = p_project_id;
    delete from xxcr_stg_acct_relates  where project_id = p_project_id;
    delete from xxcr_stg_profile_amts  where project_id = p_project_id;
    delete from xxcr_stg_contacts  where project_id = p_project_id;
    delete from xxcr_stg_site_uses where project_id = p_project_id;
    delete from xxcr_stg_sites     where project_id = p_project_id;
    delete from xxcr_stg_customers where project_id = p_project_id;

    -- =========================================================================
    -- STEP 0: Single-Pass AWP Scope Discovery on the project EBS link (/*+ DRIVING_SITE(su) */)
    -- Finds ALL Site Uses, Sites, and Customers in Ledger 17001 / Source OU
    -- with AWP (Segment 7 matching l_awp_re, e.g. 1000-1999) activity in:
    --   1. AR Transactions (within l_active_months or Open AR)
    --   2. Open Sales Order Lines
    --   3. Active Service / Warranty Contracts
    -- =========================================================================
    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'EXTRACT'), 'Step 1/6: Discovering active customer scope in Oracle EBS (' || ebs_instance_code(l_link) || ')...');
    execute immediate replace(q'~
    select /*+ driving_site(su) */
           su.site_use_id,
           cas.cust_acct_site_id,
           cas.cust_account_id,
           case when hps_bt.party_site_id is not null then su.bill_to_site_use_id end as bill_to_site_use_id,
           case when hps_bt.party_site_id is not null then cas_bt.cust_acct_site_id end as bill_to_acct_site_id,
           case when x.other_cnt = 0 then 'AERIALS_ONLY' else 'SHARED' end
           || case when regexp_like(hp.party_name, '(^|[^A-Z])(TEREX|GENIE)([^A-Z]|$)', 'i') then ' / TEREX IC' end as scope_class
      from (
        select su_id,
               sum(aer_cnt) as aerials_cnt,
               sum(oth_cnt) as other_cnt
          from (
            -- 1. AR Revenue Distributions (36M or Open AR) with Segment 7 matching AWP
            select decode(g.n, 1, t.bill_to_site_use_id, t.ship_to_site_use_id) as su_id,
                   sign(t.aer_lines) as aer_cnt,
                   sign(t.oth_lines) as oth_cnt
              from (
                select trx.customer_trx_id,
                       trx.bill_to_site_use_id,
                       trx.ship_to_site_use_id,
                       sum(case when regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as aer_lines,
                       sum(case when cc.segment7 is not null and cc.segment7 <> '0000' and not regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as oth_lines
                  from apps.ra_customer_trx_all@#LINK# trx,
                       (select customer_trx_id
                          from apps.ar_payment_schedules_all@#LINK#
                         where status = 'OP'
                           and org_id = :src_org_id
                           and customer_trx_id is not null
                         group by customer_trx_id) op,
                       apps.ra_cust_trx_line_gl_dist_all@#LINK# gd,
                       apps.gl_code_combinations@#LINK# cc
                 where trx.org_id = :src_org_id
                   and op.customer_trx_id(+) = trx.customer_trx_id
                   and (trx.trx_date >= :cutoff_dt or op.customer_trx_id is not null)
                   and gd.customer_trx_id = trx.customer_trx_id
                   and gd.account_class = 'REV'
                   and gd.account_set_flag = 'N'
                   and cc.code_combination_id = gd.code_combination_id
                 group by trx.customer_trx_id, trx.bill_to_site_use_id, trx.ship_to_site_use_id
              ) t,
              (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
            union all
            -- 2. Open Sales Order Lines with Item Sales / COGS Segment 7 matching AWP
            select decode(g.n, 1, l.invoice_to_org_id, l.ship_to_org_id) as su_id,
                   case when regexp_like(nvl(cs.segment7, ss.segment7), :awp_re) then 1 else 0 end as aer_cnt,
                   case when nvl(cs.segment7, ss.segment7) is not null and nvl(cs.segment7, ss.segment7) <> '0000' and not regexp_like(nvl(cs.segment7, ss.segment7), :awp_re) then 1 else 0 end as oth_cnt
              from apps.oe_order_lines_all@#LINK# l,
                   apps.mtl_system_items_b@#LINK# msi,
                   apps.gl_code_combinations@#LINK# cs,
                   apps.gl_code_combinations@#LINK# ss,
                   (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
             where l.org_id = :src_org_id
               and l.open_flag = 'Y'
               and nvl(l.cancelled_flag, 'N') = 'N'
               and msi.organization_id(+) = l.ship_from_org_id
               and msi.inventory_item_id(+) = l.inventory_item_id
               and cs.code_combination_id(+) = msi.cost_of_sales_account
               and ss.code_combination_id(+) = msi.sales_account
            union all
            -- 3. Active Service & Warranty Contracts with Item COGS Segment 7 matching AWP
            select decode(g.n, 1, k.bill_to_site_use_id, k.ship_to_site_use_id) as su_id,
                   sign(k.aer_cnt) as aer_cnt,
                   sign(k.oth_cnt) as oth_cnt
              from (
                select h.id,
                       h.bill_to_site_use_id,
                       h.ship_to_site_use_id,
                       sum(case when regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as aer_cnt,
                       sum(case when cc.segment7 is not null and cc.segment7 <> '0000' and not regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as oth_cnt
                  from apps.okc_k_headers_all_b@#LINK# h,
                       apps.okc_statuses_b@#LINK# st,
                       apps.okc_k_items@#LINK# ki,
                       apps.csi_item_instances@#LINK# cii,
                       apps.mtl_system_items_b@#LINK# msi,
                       apps.gl_code_combinations@#LINK# cc
                 where h.authoring_org_id = :src_org_id
                   and h.scs_code in ('SERVICE', 'WARRANTY')
                   and st.code = h.sts_code
                   and st.ste_code in ('ACTIVE', 'SIGNED', 'ENTERED', 'HOLD')
                   and nvl(h.end_date, sysdate) >= trunc(sysdate)
                   and ki.dnz_chr_id = h.id
                   and ki.jtot_object1_code = 'OKX_CUSTPROD'
                   and cii.instance_id = to_number(ki.object1_id1)
                   and msi.inventory_item_id(+) = cii.inventory_item_id
                   and msi.organization_id(+) = cii.last_vld_organization_id
                   and cc.code_combination_id(+) = msi.cost_of_sales_account
                 group by h.id, h.bill_to_site_use_id, h.ship_to_site_use_id
              ) k,
              (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
          )
         where su_id is not null
         group by su_id
        having sum(aer_cnt) > 0
      ) x
      join apps.hz_cust_site_uses_all@#LINK# su
        on su.site_use_id = x.su_id
       and su.status = 'A'
      join apps.hz_cust_acct_sites_all@#LINK# cas
        on cas.cust_acct_site_id = su.cust_acct_site_id
       and cas.status = 'A'
      join apps.hz_party_sites@#LINK# hps
        on hps.party_site_id = cas.party_site_id
       and hps.status = 'A'
      join apps.hz_cust_accounts@#LINK# ca
        on ca.cust_account_id = cas.cust_account_id
       and ca.status = 'A'
      join apps.hz_parties@#LINK# hp
        on hp.party_id = ca.party_id
       and hp.status = 'A'
      left join apps.hz_cust_site_uses_all@#LINK# su_bt
        on su_bt.site_use_id = su.bill_to_site_use_id
       and su_bt.org_id = :src_org_id
       and su_bt.status = 'A'
      left join apps.hz_cust_acct_sites_all@#LINK# cas_bt
        on cas_bt.cust_acct_site_id = su_bt.cust_acct_site_id
       and cas_bt.status = 'A'
      left join apps.hz_party_sites@#LINK# hps_bt
        on hps_bt.party_site_id = cas_bt.party_site_id
       and hps_bt.status = 'A'
     where (:name_filter is null or upper(hp.party_name) like '%' || :name_filter || '%' or upper(ca.account_number) like '%' || :name_filter || '%')
    ~', '@#LINK#', '@' || lower(l_link))
      bulk collect into l_scope_remote
      using l_awp_re, l_awp_re, l_proj.src_org_id, l_proj.src_org_id, l_cutoff_date,
            l_awp_re, l_awp_re, l_proj.src_org_id, l_awp_re, l_awp_re, l_proj.src_org_id,
            l_proj.src_org_id, l_name_filter, l_name_filter, l_name_filter;

    -- Build deduplicated ID lists in memory (respecting optional l_max_cust cap if set)
    for i in 1 .. l_scope_remote.count loop
      declare
        l_cid_key varchar2(40) := to_char(l_scope_remote(i).cust_account_id);
        l_sid_key varchar2(40) := to_char(l_scope_remote(i).cust_acct_site_id);
        l_uid_key varchar2(40) := to_char(l_scope_remote(i).site_use_id);
      begin
        if not l_seen_cust.exists(l_cid_key) then
          if l_max_cust is null or l_cust_ids.count < l_max_cust then
            l_seen_cust(l_cid_key) := 1;
            l_cust_ids(l_cust_ids.count + 1) := l_scope_remote(i).cust_account_id;
            l_cust_scope_map(l_cid_key) := l_scope_remote(i).scope_class;
          end if;
        elsif l_scope_remote(i).scope_class like 'SHARED%' then
          l_cust_scope_map(l_cid_key) := l_scope_remote(i).scope_class;
        end if;

        if l_seen_cust.exists(l_cid_key) then
          if not l_seen_site.exists(l_sid_key) then
            l_seen_site(l_sid_key) := 1;
            l_site_ids(l_site_ids.count + 1) := l_scope_remote(i).cust_acct_site_id;
          end if;
          if not l_seen_su.exists(l_uid_key) then
            l_seen_su(l_uid_key) := 1;
            l_su_ids(l_su_ids.count + 1) := l_scope_remote(i).site_use_id;
          end if;
          l_su_scope_map(l_uid_key) := l_scope_remote(i).scope_class;
          -- Also include referenced Bill-To site use & site if present in same OU
          if l_scope_remote(i).bill_to_site_use_id is not null and l_scope_remote(i).bill_to_acct_site_id is not null then
            if not l_seen_site.exists(to_char(l_scope_remote(i).bill_to_acct_site_id)) then
              l_seen_site(to_char(l_scope_remote(i).bill_to_acct_site_id)) := 1;
              l_site_ids(l_site_ids.count + 1) := l_scope_remote(i).bill_to_acct_site_id;
            end if;
            if not l_seen_su.exists(to_char(l_scope_remote(i).bill_to_site_use_id)) then
              l_seen_su(to_char(l_scope_remote(i).bill_to_site_use_id)) := 1;
              l_su_ids(l_su_ids.count + 1) := l_scope_remote(i).bill_to_site_use_id;
              l_su_scope_map(to_char(l_scope_remote(i).bill_to_site_use_id)) := l_scope_remote(i).scope_class;
            end if;
          end if;
        end if;
      end;
    end loop;

    if l_cust_ids.count = 0 then
      update xxcr_projects
         set status               = 'EXTRACTED',
             last_extract_at      = systimestamp,
             extracted_db_link_name = l_link,
             extracted_src_org_id   = l_proj.src_org_id,
             extract_wave_no      = 1,
             last_catchup_at      = null,
             last_catchup_summary = null,
             dup_xls_dl_by        = null,
             dup_xls_dl_at        = null,
             cust_xls_dl_by       = null,
             cust_xls_dl_at       = null,
             snapshot_revision    = nvl(snapshot_revision, 0) + 1,
             updated_at           = systimestamp
       where project_id = p_project_id;
      if l_began then
        xxcr_ctx_pkg.end_system_update;
        l_began := false;
      end if;
      return;
    end if;

    -- =========================================================================
    -- STEP 1: Batch-Extract AWP Customers & Account Profiles (DRIVING_SITE)
    -- =========================================================================
    set_bg_progress(
      p_project_id,
      nvl(g_active_bg_job_type, 'EXTRACT'),
      'Step 2/6: Loading ' || to_char(l_cust_ids.count, 'FM999G999') || ' customer account(s) & '
      || to_char(l_site_ids.count, 'FM999G999') || ' address(es) from EBS...'
    );
    l_first := 1;
    while l_first <= l_cust_ids.count loop
      l_last := least(l_first + 499, l_cust_ids.count);
      l_csv  := build_id_csv(l_cust_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hca) */
               hp.party_id,
               hp.party_number,
               hp.party_name,
               hp.party_type,
               hp.tax_reference,
               hp.jgzz_fiscal_code,
               hp.duns_number_c,
               hca.cust_account_id,
               hca.account_number,
               hca.account_name,
               hca.customer_type,
               hca.customer_class_code,
               hca.sales_channel_code,
               hcp.profile_class_id,
               hcpc.name as profile_class_name,
               hcp.standard_terms as payment_term_id,
               rt.name as payment_term_name,
               hcp.credit_checking,
               hcp.credit_hold,
               ac.name as collector_name,
               hcpa.currency_code as credit_currency,
               hcpa.overall_credit_limit,
               hcpa.trx_credit_limit,
               nvl(ar_act.open_ar_amt, 0) as open_ar_amt,
               nvl(ar_act.trx_cnt, 0) as trx_cnt_recent,
               ar_act.last_trx_date
          from apps.hz_cust_accounts@#LINK# hca
          join apps.hz_parties@#LINK# hp
            on hp.party_id = hca.party_id
          left join apps.hz_customer_profiles@#LINK# hcp
            on hcp.cust_account_id = hca.cust_account_id
           and hcp.site_use_id is null
           and hcp.status = 'A'
          left join apps.hz_cust_profile_classes@#LINK# hcpc
            on hcpc.profile_class_id = hcp.profile_class_id
          left join apps.ra_terms_tl@#LINK# rt
            on rt.term_id = hcp.standard_terms
           and rt.language = 'US'
          left join apps.ar_collectors@#LINK# ac
            on ac.collector_id = hcp.collector_id
          left join (
            select cpa.cust_account_id,
                   max(cpa.currency_code) keep (dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), cpa.cust_acct_profile_amt_id) as currency_code,
                   max(cpa.overall_credit_limit) keep (dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), cpa.cust_acct_profile_amt_id) as overall_credit_limit,
                   max(cpa.trx_credit_limit) keep (dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), cpa.cust_acct_profile_amt_id) as trx_credit_limit
              from apps.hz_cust_profile_amts@#LINK# cpa
               join apps.hz_customer_profiles@#LINK# cp
                 on cp.cust_account_profile_id = cpa.cust_account_profile_id
                and cp.status = 'A'
             where cpa.site_use_id is null
               and cpa.cust_account_id in (#IDS#)
             group by cpa.cust_account_id
          ) hcpa
            on hcpa.cust_account_id = hca.cust_account_id
          left join (
            select customer_id as cust_account_id,
                   round(sum(case when status = 'OP' then nvl(acctd_amount_due_remaining, amount_due_remaining) else 0 end), 2) as open_ar_amt,
                   count(distinct customer_trx_id) as trx_cnt,
                   max(trx_date) as last_trx_date
              from apps.ar_payment_schedules_all@#LINK#
             where org_id = :src_org_id
               and customer_id in (#IDS#)
               and (trx_date >= :cutoff_dt or status = 'OP')
             group by customer_id
          ) ar_act
            on ar_act.cust_account_id = hca.cust_account_id
         where hca.cust_account_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql
        bulk collect into l_cust_remote
        using l_proj.src_currency_code, l_proj.src_currency_code, l_proj.src_currency_code,
              l_proj.src_org_id, l_cutoff_date;

      for i in 1 .. l_cust_remote.count loop
        insert into xxcr_stg_customers (
          project_id,
          include_yn,
          action_code,
          scope_class,
          src_party_id,
          src_party_number,
          src_party_name,
          src_party_type,
          src_tax_reference,
          src_jgzz_fiscal_code,
          src_duns_number,
          src_cust_account_id,
          src_account_number,
          src_account_name,
          src_customer_type,
          src_customer_class_code,
          src_sales_channel_code,
          src_profile_class_id,
          src_profile_class_name,
          src_payment_term_id,
          src_payment_term_name,
          src_credit_checking,
          src_credit_hold,
          src_collector_name,
          src_credit_currency,
          src_overall_credit_limit,
          src_trx_credit_limit,
          src_open_ar_amt,
          src_trx_cnt_recent,
          src_last_trx_date,
          tgt_account_number,
          tgt_party_name,
          tgt_account_name,
          tgt_tax_reference,
          tgt_customer_class_code,
          tgt_sales_channel_code,
          tgt_profile_class_name,
          tgt_payment_term_name,
          tgt_credit_checking,
          tgt_credit_hold,
          tgt_collector_name,
          tgt_credit_currency,
          tgt_overall_credit_limit,
          tgt_trx_credit_limit,
          norm_party_name,
          val_status
        ) values (
          p_project_id,
          'Y',
          'EXTEND_OU',
          l_cust_scope_map(to_char(l_cust_remote(i).cust_account_id)),
          l_cust_remote(i).party_id,
          l_cust_remote(i).party_number,
          l_cust_remote(i).party_name,
          l_cust_remote(i).party_type,
          l_cust_remote(i).tax_reference,
          l_cust_remote(i).jgzz_fiscal_code,
          l_cust_remote(i).duns_number_c,
          l_cust_remote(i).cust_account_id,
          l_cust_remote(i).account_number,
          l_cust_remote(i).account_name,
          l_cust_remote(i).customer_type,
          l_cust_remote(i).customer_class_code,
          l_cust_remote(i).sales_channel_code,
          l_cust_remote(i).profile_class_id,
          l_cust_remote(i).profile_class_name,
          l_cust_remote(i).payment_term_id,
          l_cust_remote(i).payment_term_name,
          l_cust_remote(i).credit_checking,
          l_cust_remote(i).credit_hold,
          l_cust_remote(i).collector_name,
          l_cust_remote(i).credit_currency,
          l_cust_remote(i).overall_credit_limit,
          l_cust_remote(i).trx_credit_limit,
          l_cust_remote(i).open_ar_amt,
          l_cust_remote(i).trx_cnt_recent,
          l_cust_remote(i).last_trx_date,
          l_cust_remote(i).account_number,
          l_cust_remote(i).party_name,
          l_cust_remote(i).account_name,
          l_cust_remote(i).tax_reference,
          l_cust_remote(i).customer_class_code,
          l_cust_remote(i).sales_channel_code,
          nvl(l_cust_remote(i).profile_class_name, 'DEFAULT'),
          l_cust_remote(i).payment_term_name,
          nvl(l_cust_remote(i).credit_checking, 'Y'),
          nvl(l_cust_remote(i).credit_hold, 'N'),
          l_cust_remote(i).collector_name,
          coalesce(l_cust_remote(i).credit_currency, l_proj.src_currency_code, l_proj.tgt_currency_code),
          l_cust_remote(i).overall_credit_limit,
          l_cust_remote(i).trx_credit_limit,
          normalize_party_name(l_cust_remote(i).party_name),
          'PENDING'
        ) returning stg_cust_id into l_stg_cust_id;

        l_cust_id_map(to_char(l_cust_remote(i).cust_account_id)) := l_stg_cust_id;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 2: Batch-Extract AWP Customer Sites & Locations (DRIVING_SITE)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_site_ids.count loop
      l_last := least(l_first + 499, l_site_ids.count);
      l_csv  := build_id_csv(l_site_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcasa) */
               hcasa.cust_account_id,
               hca.account_number,
               hcasa.cust_acct_site_id,
               hcasa.party_site_id,
               hps.party_site_number,
               hps.party_site_name,
               hps.location_id,
               hl.country,
               hl.address1,
               hl.address2,
               hl.address3,
               hl.address4,
               hl.city,
               hl.state,
               hl.province,
               hl.county,
               hl.postal_code,
               hcasa.ece_tp_location_code,
               hcasa.customer_category_code
          from apps.hz_cust_acct_sites_all@#LINK# hcasa
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
          join apps.hz_party_sites@#LINK# hps
            on hps.party_site_id = hcasa.party_site_id
          join apps.hz_locations@#LINK# hl
            on hl.location_id = hps.location_id
         where hcasa.cust_acct_site_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql bulk collect into l_site_remote;

      for i in 1 .. l_site_remote.count loop
        if l_cust_id_map.exists(to_char(l_site_remote(i).cust_account_id)) then
          l_stg_cust_id := l_cust_id_map(to_char(l_site_remote(i).cust_account_id));
          l_addr_hash := compute_addr_hash(
            l_site_remote(i).country,
            l_site_remote(i).address1,
            l_site_remote(i).address2,
            l_site_remote(i).address3,
            l_site_remote(i).address4,
            l_site_remote(i).city,
            l_site_remote(i).state,
            l_site_remote(i).province,
            l_site_remote(i).county,
            l_site_remote(i).postal_code
          );

          insert into xxcr_stg_sites (
            project_id,
            stg_cust_id,
            include_yn,
            site_ref_code,
            address_mode,
            src_cust_account_id,
            src_account_number,
            src_cust_acct_site_id,
            src_party_site_id,
            src_party_site_number,
            src_party_site_name,
            src_location_id,
            src_country,
            src_address1,
            src_address2,
            src_address3,
            src_address4,
            src_city,
            src_state,
            src_province,
            src_county,
            src_postal_code,
            src_ece_tp_location_code,
            src_customer_category,
            src_addr_hash,
            tgt_account_number,
            tgt_org_id,
            tgt_party_site_number,
            tgt_party_site_name,
            tgt_country,
            tgt_address1,
            tgt_address2,
            tgt_address3,
            tgt_address4,
            tgt_city,
            tgt_state,
            tgt_province,
            tgt_county,
            tgt_postal_code,
            tgt_ece_tp_location_code,
            tgt_customer_category,
            norm_address_key,
            addr_changed_yn,
            val_status
          ) values (
            p_project_id,
            l_stg_cust_id,
            'Y',
            'SITE-' || l_site_remote(i).cust_acct_site_id,
            'REUSE_PARTY_SITE',
            l_site_remote(i).cust_account_id,
            l_site_remote(i).account_number,
            l_site_remote(i).cust_acct_site_id,
            l_site_remote(i).party_site_id,
            l_site_remote(i).party_site_number,
            l_site_remote(i).party_site_name,
            l_site_remote(i).location_id,
            l_site_remote(i).country,
            l_site_remote(i).address1,
            l_site_remote(i).address2,
            l_site_remote(i).address3,
            l_site_remote(i).address4,
            l_site_remote(i).city,
            l_site_remote(i).state,
            l_site_remote(i).province,
            l_site_remote(i).county,
            l_site_remote(i).postal_code,
            l_site_remote(i).ece_tp_location_code,
            l_site_remote(i).customer_category,
            l_addr_hash,
            l_site_remote(i).account_number,
            l_proj.tgt_org_id,
            l_site_remote(i).party_site_number,
            l_site_remote(i).party_site_name,
            l_site_remote(i).country,
            l_site_remote(i).address1,
            l_site_remote(i).address2,
            l_site_remote(i).address3,
            l_site_remote(i).address4,
            l_site_remote(i).city,
            l_site_remote(i).state,
            l_site_remote(i).province,
            l_site_remote(i).county,
            l_site_remote(i).postal_code,
            l_site_remote(i).ece_tp_location_code,
            l_site_remote(i).customer_category,
            normalize_address_key(
              l_site_remote(i).country,
              l_site_remote(i).address1,
              l_site_remote(i).city,
              l_site_remote(i).state,
              l_site_remote(i).postal_code
            ),
            'N',
            'PENDING'
          ) returning stg_site_id into l_stg_site_id;

          l_site_id_map(to_char(l_site_remote(i).cust_acct_site_id)) := l_stg_site_id;
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 3: Batch-Extract AWP Site Uses & GL Accounts (DRIVING_SITE)
    -- =========================================================================
    if l_proj.tgt_bsv is not null then
      l_bsv_pos := get_balancing_segment_num(coalesce(l_proj.tgt_coa_id, l_proj.src_coa_id), l_link);
    end if;
    l_first := 1;
    while l_first <= l_su_ids.count loop
      l_last := least(l_first + 499, l_su_ids.count);
      l_csv  := build_id_csv(l_su_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcsua) */
               hcasa.cust_account_id,
               hca.account_number,
               hcasa.cust_acct_site_id,
               hcsua.site_use_id,
               hcsua.site_use_code,
               hcsua.location as location_code,
               hcsua.primary_flag,
               case when hps_bt.party_site_id is not null then hcsua.bill_to_site_use_id end as bill_to_site_use_id,
               case when hps_bt.party_site_id is not null then hcsua_bt.location end as bill_to_location_code,
               coalesce(hcsua.payment_term_id, hcp_su.standard_terms) as payment_term_id,
               coalesce(rt.name, rt_prof.name) as payment_term_name,
               hcsua.primary_salesrep_id,
               nvl(jrs.name, jre.resource_name) as salesrep_name,
               hcsua.order_type_id,
               ott.name as order_type_name,
               hcsua.price_list_id,
               qlh.name as price_list_name,
               hcsua.warehouse_id,
               mp.organization_code as warehouse_code,
               hcsua.fob_point,
               hcsua.freight_term,
               hcsua.tax_code,
               hcsua.tax_rounding_rule,
               hcsua.tax_header_level_flag,
               hcsua.gl_id_rec,
               gcc_rec.concatenated_segments as gl_rec_concat,
               hcsua.gl_id_rev,
               gcc_rev.concatenated_segments as gl_rev_concat,
               hcsua.gl_id_tax,
               gcc_tax.concatenated_segments as gl_tax_concat,
               hcsua.gl_id_freight,
               gcc_frt.concatenated_segments as gl_freight_concat,
               hcpc_su.name as profile_class_name,
               ac_su.name as collector_name,
               hcp_su.credit_checking,
               hcp_su.credit_hold,
               hcpa_su.currency_code as credit_currency,
               hcpa_su.overall_credit_limit,
               hcpa_su.trx_credit_limit
          from apps.hz_cust_site_uses_all@#LINK# hcsua
          join apps.hz_cust_acct_sites_all@#LINK# hcasa
            on hcasa.cust_acct_site_id = hcsua.cust_acct_site_id
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
          left join apps.hz_cust_site_uses_all@#LINK# hcsua_bt
            on hcsua_bt.site_use_id = hcsua.bill_to_site_use_id
           and hcsua_bt.status = 'A'
          left join apps.hz_cust_acct_sites_all@#LINK# hcasa_bt
            on hcasa_bt.cust_acct_site_id = hcsua_bt.cust_acct_site_id
           and hcasa_bt.status = 'A'
          left join apps.hz_party_sites@#LINK# hps_bt
            on hps_bt.party_site_id = hcasa_bt.party_site_id
           and hps_bt.status = 'A'
          left join apps.ra_terms_tl@#LINK# rt
            on rt.term_id = hcsua.payment_term_id
           and rt.language = 'US'
          left join apps.hz_customer_profiles@#LINK# hcp_su
            on hcp_su.site_use_id = hcsua.site_use_id
           and hcp_su.status = 'A'
          left join apps.hz_cust_profile_classes@#LINK# hcpc_su
            on hcpc_su.profile_class_id = hcp_su.profile_class_id
          left join apps.ar_collectors@#LINK# ac_su
            on ac_su.collector_id = hcp_su.collector_id
          left join apps.ra_terms_tl@#LINK# rt_prof
            on rt_prof.term_id = hcp_su.standard_terms
           and rt_prof.language = 'US'
          left join (
            select cpa.site_use_id,
                   max(cpa.currency_code) keep (
                     dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), nvl(cpa.overall_credit_limit, -1) desc, cpa.cust_acct_profile_amt_id
                   ) as currency_code,
                   max(cpa.overall_credit_limit) keep (
                     dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), nvl(cpa.overall_credit_limit, -1) desc, cpa.cust_acct_profile_amt_id
                   ) as overall_credit_limit,
                   max(cpa.trx_credit_limit) keep (
                     dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), nvl(cpa.overall_credit_limit, -1) desc, cpa.cust_acct_profile_amt_id
                   ) as trx_credit_limit
              from apps.hz_cust_profile_amts@#LINK# cpa
               join apps.hz_customer_profiles@#LINK# cp
                 on cp.cust_account_profile_id = cpa.cust_account_profile_id
                and cp.status = 'A'
             where cpa.site_use_id in (#IDS#)
             group by cpa.site_use_id
          ) hcpa_su
            on hcpa_su.site_use_id = hcsua.site_use_id
          left join apps.jtf_rs_salesreps@#LINK# jrs
            on jrs.salesrep_id = hcsua.primary_salesrep_id
           and jrs.org_id = hcsua.org_id
          left join apps.jtf_rs_resource_extns_vl@#LINK# jre
            on jre.resource_id = jrs.resource_id
          left join apps.oe_transaction_types_tl@#LINK# ott
            on ott.transaction_type_id = hcsua.order_type_id
           and ott.language = 'US'
          left join apps.qp_list_headers_tl@#LINK# qlh
            on qlh.list_header_id = hcsua.price_list_id
           and qlh.language = 'US'
          left join apps.mtl_parameters@#LINK# mp
            on mp.organization_id = hcsua.warehouse_id
          left join apps.gl_code_combinations_kfv@#LINK# gcc_rec
            on gcc_rec.code_combination_id = hcsua.gl_id_rec
          left join apps.gl_code_combinations_kfv@#LINK# gcc_rev
            on gcc_rev.code_combination_id = hcsua.gl_id_rev
          left join apps.gl_code_combinations_kfv@#LINK# gcc_tax
            on gcc_tax.code_combination_id = hcsua.gl_id_tax
          left join apps.gl_code_combinations_kfv@#LINK# gcc_frt
            on gcc_frt.code_combination_id = hcsua.gl_id_freight
         where hcsua.site_use_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql
        bulk collect into l_su_remote
        using l_proj.src_currency_code, l_proj.src_currency_code, l_proj.src_currency_code;

      for i in 1 .. l_su_remote.count loop
        if l_site_id_map.exists(to_char(l_su_remote(i).cust_acct_site_id))
           and l_cust_id_map.exists(to_char(l_su_remote(i).cust_account_id)) then
          declare
            l_su_scope varchar2(60) := 'AERIALS_ONLY';
          begin
            if l_su_scope_map.exists(to_char(l_su_remote(i).site_use_id)) then
              l_su_scope := l_su_scope_map(to_char(l_su_remote(i).site_use_id));
            end if;
            insert into xxcr_stg_site_uses (
              project_id,
              stg_cust_id,
              stg_site_id,
              include_yn,
              scope_class,
              site_ref_code,
              src_account_number,
              src_site_use_id,
              src_site_use_code,
              src_location_code,
              src_primary_flag,
              src_bill_to_site_use_id,
              src_bill_to_location_code,
              src_payment_term_id,
              src_payment_term_name,
              src_salesrep_id,
              src_salesrep_name,
              src_order_type_id,
              src_order_type_name,
              src_price_list_id,
              src_price_list_name,
              src_warehouse_id,
              src_warehouse_code,
              src_fob_point,
              src_freight_term,
              src_tax_code,
              src_tax_rounding_rule,
              src_tax_header_level_flag,
              src_gl_id_rec,
              src_gl_rec_concat,
              src_gl_id_rev,
              src_gl_rev_concat,
              src_gl_id_tax,
              src_gl_tax_concat,
              src_gl_id_freight,
              src_gl_freight_concat,
              src_profile_class_name,
              src_collector_name,
              src_credit_checking,
              src_credit_hold,
              src_credit_currency,
              src_overall_credit_limit,
              src_trx_credit_limit,
              tgt_account_number,
              tgt_site_use_code,
              tgt_location_code,
              tgt_primary_flag,
              tgt_bill_to_location_code,
              tgt_payment_term_name,
              tgt_salesrep_name,
              tgt_order_type_name,
              tgt_price_list_name,
              tgt_warehouse_code,
              tgt_fob_point,
              tgt_freight_term,
              tgt_tax_code,
              tgt_tax_rounding_rule,
              tgt_tax_header_level_flag,
              tgt_gl_rec_concat,
              tgt_gl_rev_concat,
              tgt_gl_tax_concat,
              tgt_gl_freight_concat,
              tgt_profile_class_name,
              tgt_collector_name,
              tgt_credit_checking,
              tgt_credit_hold,
              tgt_credit_currency,
              tgt_overall_credit_limit,
              tgt_trx_credit_limit,
              val_status
            ) values (
              p_project_id,
              l_cust_id_map(to_char(l_su_remote(i).cust_account_id)),
              l_site_id_map(to_char(l_su_remote(i).cust_acct_site_id)),
              'Y',
              l_su_scope,
              'SITE-' || l_su_remote(i).cust_acct_site_id,
              l_su_remote(i).account_number,
              l_su_remote(i).site_use_id,
              l_su_remote(i).site_use_code,
              l_su_remote(i).location_code,
              l_su_remote(i).primary_flag,
              l_su_remote(i).bill_to_site_use_id,
              l_su_remote(i).bill_to_location_code,
              l_su_remote(i).payment_term_id,
              l_su_remote(i).payment_term_name,
              l_su_remote(i).salesrep_id,
              l_su_remote(i).salesrep_name,
              l_su_remote(i).order_type_id,
              l_su_remote(i).order_type_name,
              l_su_remote(i).price_list_id,
              l_su_remote(i).price_list_name,
              l_su_remote(i).warehouse_id,
              l_su_remote(i).warehouse_code,
              l_su_remote(i).fob_point,
              l_su_remote(i).freight_term,
              l_su_remote(i).tax_code,
              l_su_remote(i).tax_rounding_rule,
              l_su_remote(i).tax_header_level_flag,
              l_su_remote(i).gl_id_rec,
              l_su_remote(i).gl_rec_concat,
              l_su_remote(i).gl_id_rev,
              l_su_remote(i).gl_rev_concat,
              l_su_remote(i).gl_id_tax,
              l_su_remote(i).gl_tax_concat,
              l_su_remote(i).gl_id_freight,
              l_su_remote(i).gl_freight_concat,
              l_su_remote(i).profile_class_name,
              l_su_remote(i).collector_name,
              l_su_remote(i).credit_checking,
              l_su_remote(i).credit_hold,
              l_su_remote(i).credit_currency,
              l_su_remote(i).overall_credit_limit,
              l_su_remote(i).trx_credit_limit,
              l_su_remote(i).account_number,
              l_su_remote(i).site_use_code,
              l_su_remote(i).location_code,
              l_su_remote(i).primary_flag,
              l_su_remote(i).bill_to_location_code,
              l_su_remote(i).payment_term_name,
              l_su_remote(i).salesrep_name,
              l_su_remote(i).order_type_name,
              l_su_remote(i).price_list_name,
              l_su_remote(i).warehouse_code,
              l_su_remote(i).fob_point,
              l_su_remote(i).freight_term,
              l_su_remote(i).tax_code,
              l_su_remote(i).tax_rounding_rule,
              l_su_remote(i).tax_header_level_flag,
              remap_gl_bsv(l_su_remote(i).gl_rec_concat, l_proj.tgt_bsv, l_bsv_pos),
              remap_gl_bsv(l_su_remote(i).gl_rev_concat, l_proj.tgt_bsv, l_bsv_pos),
              remap_gl_bsv(l_su_remote(i).gl_tax_concat, l_proj.tgt_bsv, l_bsv_pos),
              remap_gl_bsv(l_su_remote(i).gl_freight_concat, l_proj.tgt_bsv, l_bsv_pos),
              l_su_remote(i).profile_class_name,
              l_su_remote(i).collector_name,
              l_su_remote(i).credit_checking,
              l_su_remote(i).credit_hold,
              l_su_remote(i).credit_currency,
              l_su_remote(i).overall_credit_limit,
              l_su_remote(i).trx_credit_limit,
              'PENDING'
            );
          end;
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- Roll up Source OU Primary BILL_TO Credit Profile & Credit Limits onto Customer Accounts
    -- (In Terex Multi-OU EBS, OU-specific Credit Limits, Collectors, Terms & Profile Classes live on BILL_TO Site-Use Profiles)
    merge into xxcr_stg_customers c
    using (
      select stg_cust_id,
             max(src_profile_class_name)   keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_prof_class,
             max(src_payment_term_name)    keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_pay_term,
             max(src_collector_name)       keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_collector,
             max(src_credit_checking)      keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_cred_chk,
             max(src_credit_hold)          keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_cred_hold,
             max(src_credit_currency)      keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_curr,
             max(src_overall_credit_limit) keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_overall_lim,
             max(src_trx_credit_limit)     keep (dense_rank first order by decode(src_primary_flag,'Y',1,2), nvl(src_overall_credit_limit,-1) desc, stg_site_use_id) as bt_trx_lim
        from xxcr_stg_site_uses
       where project_id = p_project_id
         and src_site_use_code = 'BILL_TO'
       group by stg_cust_id
    ) bt
       on (c.stg_cust_id = bt.stg_cust_id)
     when matched then update
       set c.src_profile_class_name   = coalesce(bt.bt_prof_class, c.src_profile_class_name),
           c.tgt_profile_class_name   = coalesce(bt.bt_prof_class, c.tgt_profile_class_name),
           c.src_payment_term_name    = coalesce(bt.bt_pay_term, c.src_payment_term_name),
           c.tgt_payment_term_name    = coalesce(bt.bt_pay_term, c.tgt_payment_term_name),
           c.src_collector_name       = coalesce(bt.bt_collector, c.src_collector_name),
           c.tgt_collector_name       = coalesce(bt.bt_collector, c.tgt_collector_name),
           c.src_credit_checking      = coalesce(bt.bt_cred_chk, c.src_credit_checking),
           c.tgt_credit_checking      = coalesce(bt.bt_cred_chk, c.tgt_credit_checking),
           c.src_credit_hold          = coalesce(bt.bt_cred_hold, c.src_credit_hold),
           c.tgt_credit_hold          = coalesce(bt.bt_cred_hold, c.tgt_credit_hold),
           c.src_credit_currency      = coalesce(bt.bt_curr, c.src_credit_currency),
           c.tgt_credit_currency      = coalesce(bt.bt_curr, c.tgt_credit_currency),
           c.src_overall_credit_limit = coalesce(bt.bt_overall_lim, c.src_overall_credit_limit),
           c.tgt_overall_credit_limit = coalesce(bt.bt_overall_lim, c.tgt_overall_credit_limit),
           c.src_trx_credit_limit     = coalesce(bt.bt_trx_lim, c.src_trx_credit_limit),
           c.tgt_trx_credit_limit     = coalesce(bt.bt_trx_lim, c.tgt_trx_credit_limit);

    -- =========================================================================
    -- STEP 4: Batch-Extract AWP Contacts, Roles & Contact Points (DRIVING_SITE)
    -- =========================================================================
    set_bg_progress(
      p_project_id,
      nvl(g_active_bg_job_type, 'EXTRACT'),
      'Step 4/6: Loading ' || to_char(l_su_ids.count, 'FM999G999') || ' billing/shipping site use(s) & contacts from EBS...'
    );
    l_first := 1;
    while l_first <= l_site_ids.count loop
      l_last := least(l_first + 499, l_site_ids.count);
      l_csv  := build_id_csv(l_site_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcasa) */
               hcasa.cust_account_id,
               max(hca.account_number) as account_number,
               hcasa.cust_acct_site_id,
               hcar.cust_account_role_id,
               hcar.party_id as rel_party_id,
               max(hr.subject_id) as person_party_id,
               max(hoc.org_contact_id) as org_contact_id,
               max(hp_per.person_first_name) as first_name,
               max(hp_per.person_last_name) as last_name,
               max(hoc.job_title) as job_title,
               max(hoc.department) as department,
               max(hcar.primary_flag) as primary_flag,
               max(case when hcp.contact_point_type = 'EMAIL' then hcp.email_address end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'EMAIL' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as email_address,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_country_code end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_country_code,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_area_code end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_area_code,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_number end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_number,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_extension end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_extension
          from apps.hz_cust_acct_sites_all@#LINK# hcasa
          join apps.hz_party_sites@#LINK# hps
            on hps.party_site_id = hcasa.party_site_id
           and hps.status = 'A'
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
           and hca.status = 'A'
          join apps.hz_parties@#LINK# hp_org
            on hp_org.party_id = hca.party_id
           and hp_org.status = 'A'
          join apps.hz_cust_account_roles@#LINK# hcar
            on hcar.cust_acct_site_id = hcasa.cust_acct_site_id
           and hcar.status = 'A'
           and hcar.role_type = 'CONTACT'
          join apps.hz_relationships@#LINK# hr
            on hr.party_id = hcar.party_id
           and hr.object_id = hca.party_id
           and hr.subject_type = 'PERSON'
           and hr.object_type = 'ORGANIZATION'
           and hr.relationship_type = 'CONTACT'
           and hr.directional_flag = 'F'
           and hr.status = 'A'
           and trunc(sysdate) between trunc(hr.start_date) and trunc(nvl(hr.end_date, sysdate))
          join apps.hz_parties@#LINK# hp_per
            on hp_per.party_id = hr.subject_id
           and hp_per.status = 'A'
          left join apps.hz_org_contacts@#LINK# hoc
            on hoc.party_relationship_id = hr.relationship_id
          left join apps.hz_contact_points@#LINK# hcp
            on hcp.owner_table_name = 'HZ_PARTIES'
           and hcp.owner_table_id = hcar.party_id
           and hcp.status = 'A'
           and hcp.contact_point_type in ('EMAIL', 'PHONE')
         where hcasa.cust_acct_site_id in (#IDS#)
           and hcasa.status = 'A'
         group by hcasa.cust_account_id, hcasa.cust_acct_site_id, hcar.cust_account_role_id, hcar.party_id
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql bulk collect into l_cnt_remote;

      for i in 1 .. l_cnt_remote.count loop
        if l_site_id_map.exists(to_char(l_cnt_remote(i).cust_acct_site_id))
           and l_cust_id_map.exists(to_char(l_cnt_remote(i).cust_account_id)) then
          insert into xxcr_stg_contacts (
            project_id,
            stg_cust_id,
            stg_site_id,
            include_yn,
            contact_ref_code,
            site_ref_code,
            contact_action,
            src_account_number,
            src_cust_account_role_id,
            src_rel_party_id,
            src_person_party_id,
            src_org_contact_id,
            src_first_name,
            src_last_name,
            src_job_title,
            src_department,
            src_primary_flag,
            src_responsibilities,
            src_email_address,
            src_phone_country_code,
            src_phone_area_code,
            src_phone_number,
            src_phone_extension,
            tgt_account_number,
            tgt_first_name,
            tgt_last_name,
            tgt_job_title,
            tgt_department,
            tgt_primary_flag,
            tgt_responsibilities,
            tgt_email_address,
            tgt_phone_country_code,
            tgt_phone_area_code,
            tgt_phone_number,
            tgt_phone_extension,
            norm_contact_key,
            val_status
          ) values (
            p_project_id,
            l_cust_id_map(to_char(l_cnt_remote(i).cust_account_id)),
            l_site_id_map(to_char(l_cnt_remote(i).cust_acct_site_id)),
            'Y',
            'CNT-' || l_cnt_remote(i).cust_account_role_id,
            'SITE-' || l_cnt_remote(i).cust_acct_site_id,
            'REUSE_PERSON',
            l_cnt_remote(i).account_number,
            l_cnt_remote(i).cust_account_role_id,
            l_cnt_remote(i).rel_party_id,
            l_cnt_remote(i).person_party_id,
            l_cnt_remote(i).org_contact_id,
            l_cnt_remote(i).first_name,
            l_cnt_remote(i).last_name,
            l_cnt_remote(i).job_title,
            l_cnt_remote(i).department,
            l_cnt_remote(i).primary_flag,
            null,
            l_cnt_remote(i).email_address,
            l_cnt_remote(i).phone_country_code,
            l_cnt_remote(i).phone_area_code,
            l_cnt_remote(i).phone_number,
            l_cnt_remote(i).phone_extension,
            l_cnt_remote(i).account_number,
            l_cnt_remote(i).first_name,
            l_cnt_remote(i).last_name,
            l_cnt_remote(i).job_title,
            l_cnt_remote(i).department,
            l_cnt_remote(i).primary_flag,
            null,
            l_cnt_remote(i).email_address,
            l_cnt_remote(i).phone_country_code,
            l_cnt_remote(i).phone_area_code,
            l_cnt_remote(i).phone_number,
            l_cnt_remote(i).phone_extension,
            upper(trim(nvl(l_cnt_remote(i).email_address, l_cnt_remote(i).first_name || ' ' || l_cnt_remote(i).last_name))),
            'PENDING'
          );
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- Enrich Tier 1 & Tier 2 Public API Data Elements (DFFs, Site Tax Ref, Multi-Currency Credit,
    -- OU Account Relationships, Bill-To Profile Controls, IBY/AR Payment Instruments, Mobile/Fax, Sibling Site Uses)
    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'EXTRACT'), 'Step 5/6: Enriching DFFs, multi-currency credit, relationships & payment methods...');
    enrich_project_api_data(p_project_id);

    -- Populate per-Site-Use & rolled-up per-Site Open AR, 36m Trx & Open SO counts from the project EBS link
    refresh_site_activity(p_project_id);

    -- Apply cross-OU mapping rules, delta tracking, project stamp, then duplicate scan & validation
    apply_mapping_rules(p_project_id);
    sync_deltas(p_project_id);

    update xxcr_projects
       set status                 = 'EXTRACTED',
           last_extract_at        = systimestamp,
           extracted_db_link_name = l_link,
           extracted_src_org_id   = l_proj.src_org_id,
           extract_wave_no        = 1,
           last_catchup_at        = null,
           last_catchup_summary   = null,
           dup_xls_dl_by          = null,
           dup_xls_dl_at          = null,
           cust_xls_dl_by         = null,
           cust_xls_dl_at         = null,
           snapshot_revision      = nvl(snapshot_revision, 0) + 1,
           updated_at             = systimestamp
     where project_id = p_project_id;

    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'EXTRACT'), 'Step 6/6: Scanning for duplicates & running 4-stage EBS validation...');
    find_duplicates(p_project_id);
    validate_project(p_project_id);
    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'EXTRACT_COMPLETED',
      p_project_id => p_project_id,
      p_details    => 'SrcOrg=' || l_proj.src_org_id || '; Months=' || l_active_months || '; Custs=' || l_cust_ids.count
    );
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end extract_project_data;

  procedure catchup_project_data(p_project_id in number) is
    l_proj           xxcr_projects%rowtype;
    l_link varchar2(128);
    l_exist_cust_cnt number := 0;
    l_new_wave       number := 2;

    type t_num_map is table of number index by varchar2(40);
    type t_str_map is table of varchar2(60) index by varchar2(40);
    type t_id_list is table of number index by pls_integer;

    type r_cust_snap is record (
      src_party_name    varchar2(360),
      src_tax_reference varchar2(60)
    );
    type t_cust_snap_map is table of r_cust_snap index by varchar2(40);
    type t_hash_map is table of varchar2(64) index by varchar2(40);

    l_exist_cust_map  t_num_map;
    l_exist_cust_snap t_cust_snap_map;
    l_exist_site_map  t_num_map;
    l_exist_site_hash t_hash_map;
    l_exist_su_map    t_num_map;
    l_exist_cnt_map   t_num_map;

    l_cust_id_map         t_num_map;
    l_site_id_map         t_num_map;
    l_su_scope_map        t_str_map;
    l_cust_scope_map      t_str_map;
    l_exist_su_scope_map   t_str_map;
    l_exist_cust_scope_map t_str_map;

    l_seen_cust       t_num_map;
    l_seen_exist_cust t_num_map;
    l_seen_new_site   t_num_map;
    l_seen_all_site   t_num_map;
    l_seen_new_su     t_num_map;

    l_new_cust_ids    t_id_list;
    l_exist_cust_ids  t_id_list;
    l_new_site_ids    t_id_list;
    l_exist_site_ids  t_id_list;
    l_all_site_ids    t_id_list;
    l_new_su_ids      t_id_list;

    type r_scope_remote is record (
      site_use_id          number,
      cust_acct_site_id    number,
      cust_account_id      number,
      bill_to_site_use_id  number,
      bill_to_acct_site_id number,
      scope_class          varchar2(60)
    );
    type t_scope_remote_tab is table of r_scope_remote;
    l_scope_remote t_scope_remote_tab;

    type r_cust_remote is record (
      party_id             number,
      party_number         varchar2(30),
      party_name           varchar2(360),
      party_type           varchar2(30),
      tax_reference        varchar2(60),
      jgzz_fiscal_code     varchar2(60),
      duns_number_c        varchar2(30),
      cust_account_id      number,
      account_number       varchar2(30),
      account_name         varchar2(240),
      customer_type        varchar2(30),
      customer_class_code  varchar2(30),
      sales_channel_code   varchar2(30),
      profile_class_id     number,
      profile_class_name   varchar2(60),
      payment_term_id      number,
      payment_term_name    varchar2(60),
      credit_checking      varchar2(1),
      credit_hold          varchar2(1),
      collector_name       varchar2(100),
      credit_currency      varchar2(15),
      overall_credit_limit number,
      trx_credit_limit     number,
      open_ar_amt          number,
      trx_cnt_recent       number,
      last_trx_date        date
    );
    type t_cust_remote_tab is table of r_cust_remote;
    l_cust_remote t_cust_remote_tab;

    type r_cust_drift is record (
      cust_account_id number,
      party_name      varchar2(360),
      tax_reference   varchar2(60),
      open_ar_amt     number,
      trx_cnt_recent  number,
      last_trx_date   date
    );
    type t_cust_drift_tab is table of r_cust_drift;
    l_cust_drift t_cust_drift_tab;

    type r_site_remote is record (
      cust_account_id      number,
      account_number       varchar2(30),
      cust_acct_site_id    number,
      party_site_id        number,
      party_site_number    varchar2(30),
      party_site_name      varchar2(240),
      location_id          number,
      country              varchar2(60),
      address1             varchar2(240),
      address2             varchar2(240),
      address3             varchar2(240),
      address4             varchar2(240),
      city                 varchar2(60),
      state                varchar2(60),
      province             varchar2(60),
      county               varchar2(60),
      postal_code          varchar2(60),
      ece_tp_location_code varchar2(60),
      customer_category    varchar2(30)
    );
    type t_site_remote_tab is table of r_site_remote;
    l_site_remote t_site_remote_tab;

    type r_su_remote is record (
      cust_account_id       number,
      account_number        varchar2(30),
      cust_acct_site_id     number,
      site_use_id           number,
      site_use_code         varchar2(30),
      location_code         varchar2(40),
      primary_flag          varchar2(1),
      bill_to_site_use_id   number,
      bill_to_location_code varchar2(40),
      payment_term_id       number,
      payment_term_name     varchar2(60),
      salesrep_id           number,
      salesrep_name         varchar2(240),
      order_type_id         number,
      order_type_name       varchar2(100),
      price_list_id         number,
      price_list_name       varchar2(240),
      warehouse_id          number,
      warehouse_code        varchar2(10),
      fob_point             varchar2(30),
      freight_term          varchar2(30),
      tax_code              varchar2(50),
      tax_rounding_rule     varchar2(30),
      tax_header_level_flag varchar2(1),
      gl_id_rec             number,
      gl_rec_concat         varchar2(240),
      gl_id_rev             number,
      gl_rev_concat         varchar2(240),
      gl_id_tax             number,
      gl_tax_concat         varchar2(240),
      gl_id_freight         number,
      gl_freight_concat     varchar2(240),
      profile_class_name    varchar2(60),
      collector_name        varchar2(100),
      credit_checking       varchar2(1),
      credit_hold           varchar2(1),
      credit_currency       varchar2(15),
      overall_credit_limit  number,
      trx_credit_limit      number
    );
    type t_su_remote_tab is table of r_su_remote;
    l_su_remote t_su_remote_tab;

    type r_cnt_remote is record (
      cust_account_id      number,
      account_number       varchar2(30),
      cust_acct_site_id    number,
      cust_account_role_id number,
      rel_party_id         number,
      person_party_id      number,
      org_contact_id       number,
      first_name           varchar2(150),
      last_name            varchar2(150),
      job_title            varchar2(100),
      department           varchar2(60),
      primary_flag         varchar2(1),
      email_address        varchar2(320),
      phone_country_code   varchar2(10),
      phone_area_code      varchar2(10),
      phone_number         varchar2(40),
      phone_extension      varchar2(20)
    );
    type t_cnt_remote_tab is table of r_cnt_remote;
    l_cnt_remote t_cnt_remote_tab;

    l_max_cust       number;
    l_active_months  number;
    l_cutoff_date    date;
    l_awp_re         varchar2(60);
    l_name_filter    varchar2(240);
    l_stg_cust_id    number;
    l_stg_site_id    number;
    l_addr_hash      varchar2(64);
    l_first          pls_integer;
    l_last           pls_integer;
    l_csv            varchar2(32767);
    l_sql            clob;
    l_bsv_pos        pls_integer := 1;
    l_began          boolean := false;

    l_pre_su_cnt     number := 0;
    l_pre_pa_cnt     number := 0;
    l_pre_rel_cnt    number := 0;
    l_pre_pmt_cnt    number := 0;
    l_post_su_cnt    number := 0;
    l_post_pa_cnt    number := 0;
    l_post_rel_cnt   number := 0;
    l_post_pmt_cnt   number := 0;

    l_added_custs    pls_integer := 0;
    l_added_sites    pls_integer := 0;
    l_added_sus      pls_integer := 0;
    l_added_cnts     pls_integer := 0;
    l_added_extra    pls_integer := 0;
    l_total_added    pls_integer := 0;
    l_drift_cnt      pls_integer := 0;
    l_summary        varchar2(1000);

    function build_id_csv(p_list in t_id_list, p_from in pls_integer, p_to in pls_integer) return varchar2 is
      l_res varchar2(32767);
    begin
      for idx in p_from .. p_to loop
        if l_res is not null then
          l_res := l_res || ',';
        end if;
        l_res := l_res || to_char(p_list(idx));
      end loop;
      return l_res;
    end build_id_csv;
  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_admin_project(p_project_id)) then
      raise_application_error(-20520, 'Administrator access on the active project is required to pull new customers from EBS.');
    end if;

    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    if nvl(l_proj.extracted_db_link_name, l_proj.db_link_name) <> l_proj.db_link_name
       or nvl(l_proj.extracted_src_org_id, l_proj.src_org_id) <> l_proj.src_org_id then
      raise_application_error(-20533, 'The staged extract belongs to a different EBS instance or Source Operating Unit. Run a full Load Customers from EBS first.');
    end if;

    select count(*)
      into l_exist_cust_cnt
      from xxcr_stg_customers
     where project_id = p_project_id;

    if l_exist_cust_cnt = 0 then
      raise_application_error(
        -20531,
        'No initial data loaded yet. Click "Load Customers from EBS" first to do the initial load — then use "Pull New Customers from EBS (Keep Saved Work)" later whenever new customers are added in EBS.'
      );
    end if;

    xxcr_ctx_pkg.begin_system_update;
    l_began := true;
    sync_project_metadata(p_project_id);
    select * into l_proj from xxcr_projects where project_id = p_project_id;
    l_link := normalize_db_link(l_proj.db_link_name);
    assert_db_link_exists(l_link);

    l_new_wave      := nvl(l_proj.extract_wave_no, 1) + 1;
    l_max_cust      := l_proj.max_customers;
    l_active_months := nvl(l_proj.filter_active_months, 36);
    l_cutoff_date   := add_months(trunc(sysdate), -l_active_months);
    l_awp_re        := normalize_product_line_filter(l_proj.filter_awp_seg7_re);
    l_name_filter   := upper(trim(l_proj.filter_cust_name_like));

    -- Pre-load existing staged keys so all prior edits, exclusions & IDs are preserved
    for r in (
      select stg_cust_id, src_cust_account_id, src_party_name, src_tax_reference
        from xxcr_stg_customers
       where project_id = p_project_id
         and src_cust_account_id is not null
    ) loop
      declare
        l_k varchar2(40) := to_char(r.src_cust_account_id);
      begin
        l_exist_cust_map(l_k)                  := r.stg_cust_id;
        l_cust_id_map(l_k)                     := r.stg_cust_id;
        l_exist_cust_snap(l_k).src_party_name    := r.src_party_name;
        l_exist_cust_snap(l_k).src_tax_reference := r.src_tax_reference;
      end;
    end loop;

    for r in (
      select stg_site_id, src_cust_acct_site_id, src_addr_hash
        from xxcr_stg_sites
       where project_id = p_project_id
         and src_cust_acct_site_id is not null
    ) loop
      declare
        l_k varchar2(40) := to_char(r.src_cust_acct_site_id);
      begin
        l_exist_site_map(l_k)  := r.stg_site_id;
        l_site_id_map(l_k)     := r.stg_site_id;
        l_exist_site_hash(l_k) := r.src_addr_hash;
        l_exist_site_ids(l_exist_site_ids.count + 1) := r.src_cust_acct_site_id;
        if not l_seen_all_site.exists(l_k) then
          l_seen_all_site(l_k) := 1;
          l_all_site_ids(l_all_site_ids.count + 1) := r.src_cust_acct_site_id;
        end if;
      end;
    end loop;

    for r in (
      select stg_site_use_id, src_site_use_id
        from xxcr_stg_site_uses
       where project_id = p_project_id
         and src_site_use_id is not null
    ) loop
      l_exist_su_map(to_char(r.src_site_use_id)) := r.stg_site_use_id;
    end loop;

    for r in (
      select stg_contact_id, src_cust_account_role_id
        from xxcr_stg_contacts
       where project_id = p_project_id
         and src_cust_account_role_id is not null
    ) loop
      l_exist_cnt_map(to_char(r.src_cust_account_role_id)) := r.stg_contact_id;
    end loop;

    select count(*) into l_pre_su_cnt  from xxcr_stg_site_uses     where project_id = p_project_id;
    select count(*) into l_pre_pa_cnt  from xxcr_stg_profile_amts  where project_id = p_project_id;
    select count(*) into l_pre_rel_cnt from xxcr_stg_acct_relates  where project_id = p_project_id;
    select count(*) into l_pre_pmt_cnt from xxcr_stg_payment_instr where project_id = p_project_id;

    -- =========================================================================
    -- STEP 0: Single-Pass Scope Discovery on the project EBS link (/*+ DRIVING_SITE(su) */)
    -- =========================================================================
    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'CATCHUP'), 'Step 1/5: Comparing live EBS customer scope against saved project rows...');
    execute immediate replace(q'~
    select /*+ driving_site(su) */
           su.site_use_id,
           cas.cust_acct_site_id,
           cas.cust_account_id,
           case when hps_bt.party_site_id is not null then su.bill_to_site_use_id end as bill_to_site_use_id,
           case when hps_bt.party_site_id is not null then cas_bt.cust_acct_site_id end as bill_to_acct_site_id,
           case when x.other_cnt = 0 then 'AERIALS_ONLY' else 'SHARED' end
           || case when regexp_like(hp.party_name, '(^|[^A-Z])(TEREX|GENIE)([^A-Z]|$)', 'i') then ' / TEREX IC' end as scope_class
      from (
        select su_id,
               sum(aer_cnt) as aerials_cnt,
               sum(oth_cnt) as other_cnt
          from (
            select decode(g.n, 1, t.bill_to_site_use_id, t.ship_to_site_use_id) as su_id,
                   sign(t.aer_lines) as aer_cnt,
                   sign(t.oth_lines) as oth_cnt
              from (
                select trx.customer_trx_id,
                       trx.bill_to_site_use_id,
                       trx.ship_to_site_use_id,
                       sum(case when regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as aer_lines,
                       sum(case when cc.segment7 is not null and cc.segment7 <> '0000' and not regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as oth_lines
                  from apps.ra_customer_trx_all@#LINK# trx,
                       (select customer_trx_id
                          from apps.ar_payment_schedules_all@#LINK#
                         where status = 'OP'
                           and org_id = :src_org_id
                           and customer_trx_id is not null
                         group by customer_trx_id) op,
                       apps.ra_cust_trx_line_gl_dist_all@#LINK# gd,
                       apps.gl_code_combinations@#LINK# cc
                 where trx.org_id = :src_org_id
                   and op.customer_trx_id(+) = trx.customer_trx_id
                   and (trx.trx_date >= :cutoff_dt or op.customer_trx_id is not null)
                   and gd.customer_trx_id = trx.customer_trx_id
                   and gd.account_class = 'REV'
                   and gd.account_set_flag = 'N'
                   and cc.code_combination_id = gd.code_combination_id
                 group by trx.customer_trx_id, trx.bill_to_site_use_id, trx.ship_to_site_use_id
              ) t,
              (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
            union all
            select decode(g.n, 1, l.invoice_to_org_id, l.ship_to_org_id) as su_id,
                   case when regexp_like(nvl(cs.segment7, ss.segment7), :awp_re) then 1 else 0 end as aer_cnt,
                   case when nvl(cs.segment7, ss.segment7) is not null and nvl(cs.segment7, ss.segment7) <> '0000' and not regexp_like(nvl(cs.segment7, ss.segment7), :awp_re) then 1 else 0 end as oth_cnt
              from apps.oe_order_lines_all@#LINK# l,
                   apps.mtl_system_items_b@#LINK# msi,
                   apps.gl_code_combinations@#LINK# cs,
                   apps.gl_code_combinations@#LINK# ss,
                   (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
             where l.org_id = :src_org_id
               and l.open_flag = 'Y'
               and nvl(l.cancelled_flag, 'N') = 'N'
               and msi.organization_id(+) = l.ship_from_org_id
               and msi.inventory_item_id(+) = l.inventory_item_id
               and cs.code_combination_id(+) = msi.cost_of_sales_account
               and ss.code_combination_id(+) = msi.sales_account
            union all
            select decode(g.n, 1, k.bill_to_site_use_id, k.ship_to_site_use_id) as su_id,
                   sign(k.aer_cnt) as aer_cnt,
                   sign(k.oth_cnt) as oth_cnt
              from (
                select h.id,
                       h.bill_to_site_use_id,
                       h.ship_to_site_use_id,
                       sum(case when regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as aer_cnt,
                       sum(case when cc.segment7 is not null and cc.segment7 <> '0000' and not regexp_like(cc.segment7, :awp_re) then 1 else 0 end) as oth_cnt
                  from apps.okc_k_headers_all_b@#LINK# h,
                       apps.okc_statuses_b@#LINK# st,
                       apps.okc_k_items@#LINK# ki,
                       apps.csi_item_instances@#LINK# cii,
                       apps.mtl_system_items_b@#LINK# msi,
                       apps.gl_code_combinations@#LINK# cc
                 where h.authoring_org_id = :src_org_id
                   and h.scs_code in ('SERVICE', 'WARRANTY')
                   and st.code = h.sts_code
                   and st.ste_code in ('ACTIVE', 'SIGNED', 'ENTERED', 'HOLD')
                   and nvl(h.end_date, sysdate) >= trunc(sysdate)
                   and ki.dnz_chr_id = h.id
                   and ki.jtot_object1_code = 'OKX_CUSTPROD'
                   and cii.instance_id = to_number(ki.object1_id1)
                   and msi.inventory_item_id(+) = cii.inventory_item_id
                   and msi.organization_id(+) = cii.last_vld_organization_id
                   and cc.code_combination_id(+) = msi.cost_of_sales_account
                 group by h.id, h.bill_to_site_use_id, h.ship_to_site_use_id
              ) k,
              (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
          )
         where su_id is not null
         group by su_id
        having sum(aer_cnt) > 0
      ) x
      join apps.hz_cust_site_uses_all@#LINK# su
        on su.site_use_id = x.su_id
       and su.status = 'A'
      join apps.hz_cust_acct_sites_all@#LINK# cas
        on cas.cust_acct_site_id = su.cust_acct_site_id
       and cas.status = 'A'
      join apps.hz_party_sites@#LINK# hps
        on hps.party_site_id = cas.party_site_id
       and hps.status = 'A'
      join apps.hz_cust_accounts@#LINK# ca
        on ca.cust_account_id = cas.cust_account_id
       and ca.status = 'A'
      join apps.hz_parties@#LINK# hp
        on hp.party_id = ca.party_id
       and hp.status = 'A'
      left join apps.hz_cust_site_uses_all@#LINK# su_bt
        on su_bt.site_use_id = su.bill_to_site_use_id
       and su_bt.org_id = :src_org_id
       and su_bt.status = 'A'
      left join apps.hz_cust_acct_sites_all@#LINK# cas_bt
        on cas_bt.cust_acct_site_id = su_bt.cust_acct_site_id
       and cas_bt.status = 'A'
      left join apps.hz_party_sites@#LINK# hps_bt
        on hps_bt.party_site_id = cas_bt.party_site_id
       and hps_bt.status = 'A'
     where (:name_filter is null or upper(hp.party_name) like '%' || :name_filter || '%' or upper(ca.account_number) like '%' || :name_filter || '%')
    ~', '@#LINK#', '@' || lower(l_link))
      bulk collect into l_scope_remote
      using l_awp_re, l_awp_re, l_proj.src_org_id, l_proj.src_org_id, l_cutoff_date,
            l_awp_re, l_awp_re, l_proj.src_org_id, l_awp_re, l_awp_re, l_proj.src_org_id,
            l_proj.src_org_id, l_name_filter, l_name_filter, l_name_filter;

    -- Separate existing vs brand-new Customers, Sites & Site Uses
    for i in 1 .. l_scope_remote.count loop
      declare
        l_cid_key varchar2(40) := to_char(l_scope_remote(i).cust_account_id);
        l_sid_key varchar2(40) := to_char(l_scope_remote(i).cust_acct_site_id);
        l_uid_key varchar2(40) := to_char(l_scope_remote(i).site_use_id);
      begin
        if l_exist_cust_map.exists(l_cid_key) then
          l_seen_cust(l_cid_key) := 1;
          if not l_seen_exist_cust.exists(l_cid_key) then
            l_seen_exist_cust(l_cid_key) := 1;
            l_exist_cust_ids(l_exist_cust_ids.count + 1) := l_scope_remote(i).cust_account_id;
            l_exist_cust_scope_map(l_cid_key) := l_scope_remote(i).scope_class;
          elsif l_scope_remote(i).scope_class like 'SHARED%' then
            l_exist_cust_scope_map(l_cid_key) := l_scope_remote(i).scope_class;
          end if;
        elsif not l_seen_cust.exists(l_cid_key) then
          if l_max_cust is null or (l_exist_cust_map.count + l_new_cust_ids.count) < l_max_cust then
            l_seen_cust(l_cid_key) := 1;
            l_new_cust_ids(l_new_cust_ids.count + 1) := l_scope_remote(i).cust_account_id;
            l_cust_scope_map(l_cid_key) := l_scope_remote(i).scope_class;
          end if;
        elsif l_scope_remote(i).scope_class like 'SHARED%' then
          l_cust_scope_map(l_cid_key) := l_scope_remote(i).scope_class;
        end if;

        if l_seen_cust.exists(l_cid_key) then
          if not l_seen_all_site.exists(l_sid_key) then
            l_seen_all_site(l_sid_key) := 1;
            l_all_site_ids(l_all_site_ids.count + 1) := l_scope_remote(i).cust_acct_site_id;
          end if;
          if not l_exist_site_map.exists(l_sid_key) and not l_seen_new_site.exists(l_sid_key) then
            l_seen_new_site(l_sid_key) := 1;
            l_new_site_ids(l_new_site_ids.count + 1) := l_scope_remote(i).cust_acct_site_id;
          end if;
          if l_exist_su_map.exists(l_uid_key) then
            l_exist_su_scope_map(l_uid_key) := l_scope_remote(i).scope_class;
          else
            if not l_seen_new_su.exists(l_uid_key) then
              l_seen_new_su(l_uid_key) := 1;
              l_new_su_ids(l_new_su_ids.count + 1) := l_scope_remote(i).site_use_id;
            end if;
            l_su_scope_map(l_uid_key) := l_scope_remote(i).scope_class;
          end if;

          if l_scope_remote(i).bill_to_site_use_id is not null and l_scope_remote(i).bill_to_acct_site_id is not null then
            declare
              l_bt_sid_key varchar2(40) := to_char(l_scope_remote(i).bill_to_acct_site_id);
              l_bt_uid_key varchar2(40) := to_char(l_scope_remote(i).bill_to_site_use_id);
            begin
              if not l_seen_all_site.exists(l_bt_sid_key) then
                l_seen_all_site(l_bt_sid_key) := 1;
                l_all_site_ids(l_all_site_ids.count + 1) := l_scope_remote(i).bill_to_acct_site_id;
              end if;
              if not l_exist_site_map.exists(l_bt_sid_key) and not l_seen_new_site.exists(l_bt_sid_key) then
                l_seen_new_site(l_bt_sid_key) := 1;
                l_new_site_ids(l_new_site_ids.count + 1) := l_scope_remote(i).bill_to_acct_site_id;
              end if;
              if l_exist_su_map.exists(l_bt_uid_key) then
                if not l_exist_su_scope_map.exists(l_bt_uid_key) then
                  l_exist_su_scope_map(l_bt_uid_key) := l_scope_remote(i).scope_class;
                end if;
              elsif not l_seen_new_su.exists(l_bt_uid_key) then
                l_seen_new_su(l_bt_uid_key) := 1;
                l_new_su_ids(l_new_su_ids.count + 1) := l_scope_remote(i).bill_to_site_use_id;
                l_su_scope_map(l_bt_uid_key) := l_scope_remote(i).scope_class;
              end if;
            end;
          end if;
        end if;
      end;
    end loop;

    declare
      l_key       varchar2(40);
      l_stg_id    number;
      l_new_scope xxcr_stg_customers.scope_class%type;
      l_ic_scope  xxcr_stg_customers.scope_class%type;
    begin
      l_key := l_exist_cust_scope_map.first;
      while l_key is not null loop
        l_stg_id := l_exist_cust_map(l_key);
        l_new_scope := l_exist_cust_scope_map(l_key);
        l_ic_scope := regexp_replace(l_new_scope, ' [|/] TEREX IC$') || ' | TEREX IC';
        update xxcr_stg_customers c
           set c.scope_class = case when upper(c.scope_class) like '%TEREX IC%' then l_ic_scope else l_new_scope end
         where c.project_id = p_project_id
           and c.stg_cust_id = l_stg_id
           and decode(c.scope_class, case when upper(c.scope_class) like '%TEREX IC%' then l_ic_scope else l_new_scope end, 0, 1) = 1;
        l_key := l_exist_cust_scope_map.next(l_key);
      end loop;

      l_key := l_exist_su_scope_map.first;
      while l_key is not null loop
        l_stg_id := l_exist_su_map(l_key);
        l_new_scope := l_exist_su_scope_map(l_key);
        l_ic_scope := regexp_replace(l_new_scope, ' [|/] TEREX IC$') || ' | TEREX IC';
        update xxcr_stg_site_uses su
           set su.scope_class = case when upper(su.scope_class) like '%TEREX IC%' then l_ic_scope else l_new_scope end
         where su.project_id = p_project_id
           and su.stg_site_use_id = l_stg_id
           and decode(su.scope_class, case when upper(su.scope_class) like '%TEREX IC%' then l_ic_scope else l_new_scope end, 0, 1) = 1;
        l_key := l_exist_su_scope_map.next(l_key);
      end loop;
    end;

    -- Also ensure any existing staged customers not in l_scope_remote still get checked for drift/activity
    for r in (
      select src_cust_account_id
        from xxcr_stg_customers
       where project_id = p_project_id
         and src_cust_account_id is not null
    ) loop
      if not l_seen_exist_cust.exists(to_char(r.src_cust_account_id)) then
        l_seen_exist_cust(to_char(r.src_cust_account_id)) := 1;
        l_exist_cust_ids(l_exist_cust_ids.count + 1) := r.src_cust_account_id;
      end if;
    end loop;

    -- =========================================================================
    -- STEP 1A: Insert Brand-New Customers (load_wave_no = l_new_wave)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_new_cust_ids.count loop
      l_last := least(l_first + 499, l_new_cust_ids.count);
      l_csv  := build_id_csv(l_new_cust_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hca) */
               hp.party_id,
               hp.party_number,
               hp.party_name,
               hp.party_type,
               hp.tax_reference,
               hp.jgzz_fiscal_code,
               hp.duns_number_c,
               hca.cust_account_id,
               hca.account_number,
               hca.account_name,
               hca.customer_type,
               hca.customer_class_code,
               hca.sales_channel_code,
               hcp.profile_class_id,
               hcpc.name as profile_class_name,
               hcp.standard_terms as payment_term_id,
               rt.name as payment_term_name,
               hcp.credit_checking,
               hcp.credit_hold,
               ac.name as collector_name,
               hcpa.currency_code as credit_currency,
               hcpa.overall_credit_limit,
               hcpa.trx_credit_limit,
               nvl(ar_act.open_ar_amt, 0) as open_ar_amt,
               nvl(ar_act.trx_cnt, 0) as trx_cnt_recent,
               ar_act.last_trx_date
          from apps.hz_cust_accounts@#LINK# hca
          join apps.hz_parties@#LINK# hp
            on hp.party_id = hca.party_id
          left join apps.hz_customer_profiles@#LINK# hcp
            on hcp.cust_account_id = hca.cust_account_id
           and hcp.site_use_id is null
           and hcp.status = 'A'
          left join apps.hz_cust_profile_classes@#LINK# hcpc
            on hcpc.profile_class_id = hcp.profile_class_id
          left join apps.ra_terms_tl@#LINK# rt
            on rt.term_id = hcp.standard_terms
           and rt.language = 'US'
          left join apps.ar_collectors@#LINK# ac
            on ac.collector_id = hcp.collector_id
          left join (
            select cpa.cust_account_id,
                   max(cpa.currency_code) keep (dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), cpa.cust_acct_profile_amt_id) as currency_code,
                   max(cpa.overall_credit_limit) keep (dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), cpa.cust_acct_profile_amt_id) as overall_credit_limit,
                   max(cpa.trx_credit_limit) keep (dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), cpa.cust_acct_profile_amt_id) as trx_credit_limit
              from apps.hz_cust_profile_amts@#LINK# cpa
               join apps.hz_customer_profiles@#LINK# cp
                 on cp.cust_account_profile_id = cpa.cust_account_profile_id
                and cp.status = 'A'
             where cpa.site_use_id is null
               and cpa.cust_account_id in (#IDS#)
             group by cpa.cust_account_id
          ) hcpa
            on hcpa.cust_account_id = hca.cust_account_id
          left join (
            select customer_id as cust_account_id,
                   round(sum(case when status = 'OP' then nvl(acctd_amount_due_remaining, amount_due_remaining) else 0 end), 2) as open_ar_amt,
                   count(distinct customer_trx_id) as trx_cnt,
                   max(trx_date) as last_trx_date
              from apps.ar_payment_schedules_all@#LINK#
             where org_id = :src_org_id
               and customer_id in (#IDS#)
               and (trx_date >= :cutoff_dt or status = 'OP')
             group by customer_id
          ) ar_act
            on ar_act.cust_account_id = hca.cust_account_id
         where hca.cust_account_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql
        bulk collect into l_cust_remote
        using l_proj.src_currency_code, l_proj.src_currency_code, l_proj.src_currency_code,
              l_proj.src_org_id, l_cutoff_date;

      for i in 1 .. l_cust_remote.count loop
        if not l_cust_id_map.exists(to_char(l_cust_remote(i).cust_account_id)) then
          insert into xxcr_stg_customers (
            project_id,
            load_wave_no,
            include_yn,
            action_code,
            scope_class,
            src_party_id,
            src_party_number,
            src_party_name,
            src_party_type,
            src_tax_reference,
            src_jgzz_fiscal_code,
            src_duns_number,
            src_cust_account_id,
            src_account_number,
            src_account_name,
            src_customer_type,
            src_customer_class_code,
            src_sales_channel_code,
            src_profile_class_id,
            src_profile_class_name,
            src_payment_term_id,
            src_payment_term_name,
            src_credit_checking,
            src_credit_hold,
            src_collector_name,
            src_credit_currency,
            src_overall_credit_limit,
            src_trx_credit_limit,
            src_open_ar_amt,
            src_trx_cnt_recent,
            src_last_trx_date,
            tgt_account_number,
            tgt_party_name,
            tgt_account_name,
            tgt_tax_reference,
            tgt_customer_class_code,
            tgt_sales_channel_code,
            tgt_profile_class_name,
            tgt_payment_term_name,
            tgt_credit_checking,
            tgt_credit_hold,
            tgt_collector_name,
            tgt_credit_currency,
            tgt_overall_credit_limit,
            tgt_trx_credit_limit,
            norm_party_name,
            val_status
          ) values (
            p_project_id,
            l_new_wave,
            'Y',
            'EXTEND_OU',
            l_cust_scope_map(to_char(l_cust_remote(i).cust_account_id)),
            l_cust_remote(i).party_id,
            l_cust_remote(i).party_number,
            l_cust_remote(i).party_name,
            l_cust_remote(i).party_type,
            l_cust_remote(i).tax_reference,
            l_cust_remote(i).jgzz_fiscal_code,
            l_cust_remote(i).duns_number_c,
            l_cust_remote(i).cust_account_id,
            l_cust_remote(i).account_number,
            l_cust_remote(i).account_name,
            l_cust_remote(i).customer_type,
            l_cust_remote(i).customer_class_code,
            l_cust_remote(i).sales_channel_code,
            l_cust_remote(i).profile_class_id,
            l_cust_remote(i).profile_class_name,
            l_cust_remote(i).payment_term_id,
            l_cust_remote(i).payment_term_name,
            l_cust_remote(i).credit_checking,
            l_cust_remote(i).credit_hold,
            l_cust_remote(i).collector_name,
            l_cust_remote(i).credit_currency,
            l_cust_remote(i).overall_credit_limit,
            l_cust_remote(i).trx_credit_limit,
            l_cust_remote(i).open_ar_amt,
            l_cust_remote(i).trx_cnt_recent,
            l_cust_remote(i).last_trx_date,
            l_cust_remote(i).account_number,
            l_cust_remote(i).party_name,
            l_cust_remote(i).account_name,
            l_cust_remote(i).tax_reference,
            l_cust_remote(i).customer_class_code,
            l_cust_remote(i).sales_channel_code,
            nvl(l_cust_remote(i).profile_class_name, 'DEFAULT'),
            l_cust_remote(i).payment_term_name,
            nvl(l_cust_remote(i).credit_checking, 'Y'),
            nvl(l_cust_remote(i).credit_hold, 'N'),
            l_cust_remote(i).collector_name,
            coalesce(l_cust_remote(i).credit_currency, l_proj.src_currency_code, l_proj.tgt_currency_code),
            l_cust_remote(i).overall_credit_limit,
            l_cust_remote(i).trx_credit_limit,
            normalize_party_name(l_cust_remote(i).party_name),
            'PENDING'
          ) returning stg_cust_id into l_stg_cust_id;

          l_cust_id_map(to_char(l_cust_remote(i).cust_account_id)) := l_stg_cust_id;
          l_added_custs := l_added_custs + 1;
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 1B: Existing Customers — Refresh Live AR Activity & Detect EBS Drift
    -- (NEVER modifies src_party_name, src_tax_reference, tgt_*, include_yn, modified_yn)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_exist_cust_ids.count loop
      l_last := least(l_first + 499, l_exist_cust_ids.count);
      l_csv  := build_id_csv(l_exist_cust_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hca) */
               hca.cust_account_id,
               hp.party_name,
               hp.tax_reference,
               nvl(ar_act.open_ar_amt, 0) as open_ar_amt,
               nvl(ar_act.trx_cnt, 0) as trx_cnt_recent,
               ar_act.last_trx_date
          from apps.hz_cust_accounts@#LINK# hca
          join apps.hz_parties@#LINK# hp
            on hp.party_id = hca.party_id
          left join (
            select customer_id as cust_account_id,
                   round(sum(case when status = 'OP' then nvl(acctd_amount_due_remaining, amount_due_remaining) else 0 end), 2) as open_ar_amt,
                   count(distinct customer_trx_id) as trx_cnt,
                   max(trx_date) as last_trx_date
              from apps.ar_payment_schedules_all@#LINK#
             where org_id = :src_org_id
               and customer_id in (#IDS#)
               and (trx_date >= :cutoff_dt or status = 'OP')
             group by customer_id
          ) ar_act
            on ar_act.cust_account_id = hca.cust_account_id
         where hca.cust_account_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql
        bulk collect into l_cust_drift
        using l_proj.src_org_id, l_cutoff_date;

      for i in 1 .. l_cust_drift.count loop
        declare
          l_k     varchar2(40) := to_char(l_cust_drift(i).cust_account_id);
          l_drift varchar2(500) := null;
        begin
          if l_exist_cust_map.exists(l_k) then
            if nvl(trim(l_cust_drift(i).party_name), '~') <> nvl(trim(l_exist_cust_snap(l_k).src_party_name), '~') then
              l_drift := 'Customer Name is now "' || substr(nvl(l_cust_drift(i).party_name, '(Blank)'), 1, 140) || '" in live EBS';
            end if;
            if nvl(trim(l_cust_drift(i).tax_reference), '~') <> nvl(trim(l_exist_cust_snap(l_k).src_tax_reference), '~') then
              l_drift := l_drift || case when l_drift is not null then '; ' end
                         || 'Tax ID is now "' || substr(nvl(l_cust_drift(i).tax_reference, '(Blank)'), 1, 60) || '" in live EBS';
            end if;
            if l_drift is not null then
              l_drift_cnt := l_drift_cnt + 1;
            end if;

            update xxcr_stg_customers
               set src_open_ar_amt    = l_cust_drift(i).open_ar_amt,
                   src_trx_cnt_recent = l_cust_drift(i).trx_cnt_recent,
                   src_last_trx_date  = l_cust_drift(i).last_trx_date,
                   ebs_drift_note     = substr(l_drift, 1, 400)
             where stg_cust_id = l_exist_cust_map(l_k);
          end if;
        end;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 2A: Insert Brand-New Sites (load_wave_no = l_new_wave)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_new_site_ids.count loop
      l_last := least(l_first + 499, l_new_site_ids.count);
      l_csv  := build_id_csv(l_new_site_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcasa) */
               hcasa.cust_account_id,
               hca.account_number,
               hcasa.cust_acct_site_id,
               hcasa.party_site_id,
               hps.party_site_number,
               hps.party_site_name,
               hps.location_id,
               hl.country,
               hl.address1,
               hl.address2,
               hl.address3,
               hl.address4,
               hl.city,
               hl.state,
               hl.province,
               hl.county,
               hl.postal_code,
               hcasa.ece_tp_location_code,
               hcasa.customer_category_code
          from apps.hz_cust_acct_sites_all@#LINK# hcasa
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
          join apps.hz_party_sites@#LINK# hps
            on hps.party_site_id = hcasa.party_site_id
          join apps.hz_locations@#LINK# hl
            on hl.location_id = hps.location_id
         where hcasa.cust_acct_site_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql bulk collect into l_site_remote;

      for i in 1 .. l_site_remote.count loop
        if l_cust_id_map.exists(to_char(l_site_remote(i).cust_account_id))
           and not l_site_id_map.exists(to_char(l_site_remote(i).cust_acct_site_id)) then
          l_stg_cust_id := l_cust_id_map(to_char(l_site_remote(i).cust_account_id));
          l_addr_hash := compute_addr_hash(
            l_site_remote(i).country,
            l_site_remote(i).address1,
            l_site_remote(i).address2,
            l_site_remote(i).address3,
            l_site_remote(i).address4,
            l_site_remote(i).city,
            l_site_remote(i).state,
            l_site_remote(i).province,
            l_site_remote(i).county,
            l_site_remote(i).postal_code
          );

          insert into xxcr_stg_sites (
            project_id,
            load_wave_no,
            stg_cust_id,
            include_yn,
            site_ref_code,
            address_mode,
            src_cust_account_id,
            src_account_number,
            src_cust_acct_site_id,
            src_party_site_id,
            src_party_site_number,
            src_party_site_name,
            src_location_id,
            src_country,
            src_address1,
            src_address2,
            src_address3,
            src_address4,
            src_city,
            src_state,
            src_province,
            src_county,
            src_postal_code,
            src_ece_tp_location_code,
            src_customer_category,
            src_addr_hash,
            tgt_account_number,
            tgt_org_id,
            tgt_party_site_number,
            tgt_party_site_name,
            tgt_country,
            tgt_address1,
            tgt_address2,
            tgt_address3,
            tgt_address4,
            tgt_city,
            tgt_state,
            tgt_province,
            tgt_county,
            tgt_postal_code,
            tgt_ece_tp_location_code,
            tgt_customer_category,
            norm_address_key,
            addr_changed_yn,
            val_status
          ) values (
            p_project_id,
            l_new_wave,
            l_stg_cust_id,
            'Y',
            'SITE-' || l_site_remote(i).cust_acct_site_id,
            'REUSE_PARTY_SITE',
            l_site_remote(i).cust_account_id,
            l_site_remote(i).account_number,
            l_site_remote(i).cust_acct_site_id,
            l_site_remote(i).party_site_id,
            l_site_remote(i).party_site_number,
            l_site_remote(i).party_site_name,
            l_site_remote(i).location_id,
            l_site_remote(i).country,
            l_site_remote(i).address1,
            l_site_remote(i).address2,
            l_site_remote(i).address3,
            l_site_remote(i).address4,
            l_site_remote(i).city,
            l_site_remote(i).state,
            l_site_remote(i).province,
            l_site_remote(i).county,
            l_site_remote(i).postal_code,
            l_site_remote(i).ece_tp_location_code,
            l_site_remote(i).customer_category,
            l_addr_hash,
            l_site_remote(i).account_number,
            l_proj.tgt_org_id,
            l_site_remote(i).party_site_number,
            l_site_remote(i).party_site_name,
            l_site_remote(i).country,
            l_site_remote(i).address1,
            l_site_remote(i).address2,
            l_site_remote(i).address3,
            l_site_remote(i).address4,
            l_site_remote(i).city,
            l_site_remote(i).state,
            l_site_remote(i).province,
            l_site_remote(i).county,
            l_site_remote(i).postal_code,
            l_site_remote(i).ece_tp_location_code,
            l_site_remote(i).customer_category,
            normalize_address_key(
              l_site_remote(i).country,
              l_site_remote(i).address1,
              l_site_remote(i).city,
              l_site_remote(i).state,
              l_site_remote(i).postal_code
            ),
            'N',
            'PENDING'
          ) returning stg_site_id into l_stg_site_id;

          l_site_id_map(to_char(l_site_remote(i).cust_acct_site_id)) := l_stg_site_id;
          l_added_sites := l_added_sites + 1;
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 2B: Existing Sites — Detect EBS Address Drift (Zero Overwrites!)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_exist_site_ids.count loop
      l_last := least(l_first + 499, l_exist_site_ids.count);
      l_csv  := build_id_csv(l_exist_site_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcasa) */
               hcasa.cust_account_id,
               hca.account_number,
               hcasa.cust_acct_site_id,
               hcasa.party_site_id,
               hps.party_site_number,
               hps.party_site_name,
               hps.location_id,
               hl.country,
               hl.address1,
               hl.address2,
               hl.address3,
               hl.address4,
               hl.city,
               hl.state,
               hl.province,
               hl.county,
               hl.postal_code,
               hcasa.ece_tp_location_code,
               hcasa.customer_category_code
          from apps.hz_cust_acct_sites_all@#LINK# hcasa
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
          join apps.hz_party_sites@#LINK# hps
            on hps.party_site_id = hcasa.party_site_id
          join apps.hz_locations@#LINK# hl
            on hl.location_id = hps.location_id
         where hcasa.cust_acct_site_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql bulk collect into l_site_remote;

      for i in 1 .. l_site_remote.count loop
        declare
          l_k          varchar2(40) := to_char(l_site_remote(i).cust_acct_site_id);
          l_fresh_hash varchar2(64);
          l_drift      varchar2(500) := null;
        begin
          if l_exist_site_map.exists(l_k) then
            l_fresh_hash := compute_addr_hash(
              l_site_remote(i).country,
              l_site_remote(i).address1,
              l_site_remote(i).address2,
              l_site_remote(i).address3,
              l_site_remote(i).address4,
              l_site_remote(i).city,
              l_site_remote(i).state,
              l_site_remote(i).province,
              l_site_remote(i).county,
              l_site_remote(i).postal_code
            );
            if l_fresh_hash <> nvl(l_exist_site_hash(l_k), '~') then
              l_drift := substr(
                'Address in live EBS is now: '
                || trim(l_site_remote(i).address1 || ', ' || l_site_remote(i).city || ' '
                        || l_site_remote(i).state || ' ' || l_site_remote(i).postal_code)
                || ' (' || l_site_remote(i).country || ')',
                1, 400
              );
              l_drift_cnt := l_drift_cnt + 1;
            end if;
            update xxcr_stg_sites
               set ebs_drift_note = l_drift
             where stg_site_id = l_exist_site_map(l_k);
          end if;
        end;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 3: Insert Brand-New Site Uses (load_wave_no = l_new_wave)
    -- =========================================================================
    if l_proj.tgt_bsv is not null then
      l_bsv_pos := get_balancing_segment_num(coalesce(l_proj.tgt_coa_id, l_proj.src_coa_id), l_link);
    end if;
    l_first := 1;
    while l_first <= l_new_su_ids.count loop
      l_last := least(l_first + 499, l_new_su_ids.count);
      l_csv  := build_id_csv(l_new_su_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcsua) */
               hcasa.cust_account_id,
               hca.account_number,
               hcasa.cust_acct_site_id,
               hcsua.site_use_id,
               hcsua.site_use_code,
               hcsua.location as location_code,
               hcsua.primary_flag,
               case when hps_bt.party_site_id is not null then hcsua.bill_to_site_use_id end as bill_to_site_use_id,
               case when hps_bt.party_site_id is not null then hcsua_bt.location end as bill_to_location_code,
               coalesce(hcsua.payment_term_id, hcp_su.standard_terms) as payment_term_id,
               coalesce(rt.name, rt_prof.name) as payment_term_name,
               hcsua.primary_salesrep_id,
               nvl(jrs.name, jre.resource_name) as salesrep_name,
               hcsua.order_type_id,
               ott.name as order_type_name,
               hcsua.price_list_id,
               qlh.name as price_list_name,
               hcsua.warehouse_id,
               mp.organization_code as warehouse_code,
               hcsua.fob_point,
               hcsua.freight_term,
               hcsua.tax_code,
               hcsua.tax_rounding_rule,
               hcsua.tax_header_level_flag,
               hcsua.gl_id_rec,
               gcc_rec.concatenated_segments as gl_rec_concat,
               hcsua.gl_id_rev,
               gcc_rev.concatenated_segments as gl_rev_concat,
               hcsua.gl_id_tax,
               gcc_tax.concatenated_segments as gl_tax_concat,
               hcsua.gl_id_freight,
               gcc_frt.concatenated_segments as gl_freight_concat,
               hcpc_su.name as profile_class_name,
               ac_su.name as collector_name,
               hcp_su.credit_checking,
               hcp_su.credit_hold,
               hcpa_su.currency_code as credit_currency,
               hcpa_su.overall_credit_limit,
               hcpa_su.trx_credit_limit
          from apps.hz_cust_site_uses_all@#LINK# hcsua
          join apps.hz_cust_acct_sites_all@#LINK# hcasa
            on hcasa.cust_acct_site_id = hcsua.cust_acct_site_id
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
          left join apps.hz_cust_site_uses_all@#LINK# hcsua_bt
            on hcsua_bt.site_use_id = hcsua.bill_to_site_use_id
           and hcsua_bt.status = 'A'
          left join apps.hz_cust_acct_sites_all@#LINK# hcasa_bt
            on hcasa_bt.cust_acct_site_id = hcsua_bt.cust_acct_site_id
           and hcasa_bt.status = 'A'
          left join apps.hz_party_sites@#LINK# hps_bt
            on hps_bt.party_site_id = hcasa_bt.party_site_id
           and hps_bt.status = 'A'
          left join apps.ra_terms_tl@#LINK# rt
            on rt.term_id = hcsua.payment_term_id
           and rt.language = 'US'
          left join apps.hz_customer_profiles@#LINK# hcp_su
            on hcp_su.site_use_id = hcsua.site_use_id
           and hcp_su.status = 'A'
          left join apps.hz_cust_profile_classes@#LINK# hcpc_su
            on hcpc_su.profile_class_id = hcp_su.profile_class_id
          left join apps.ar_collectors@#LINK# ac_su
            on ac_su.collector_id = hcp_su.collector_id
          left join apps.ra_terms_tl@#LINK# rt_prof
            on rt_prof.term_id = hcp_su.standard_terms
           and rt_prof.language = 'US'
          left join (
            select cpa.site_use_id,
                   max(cpa.currency_code) keep (
                     dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), nvl(cpa.overall_credit_limit, -1) desc, cpa.cust_acct_profile_amt_id
                   ) as currency_code,
                   max(cpa.overall_credit_limit) keep (
                     dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), nvl(cpa.overall_credit_limit, -1) desc, cpa.cust_acct_profile_amt_id
                   ) as overall_credit_limit,
                   max(cpa.trx_credit_limit) keep (
                     dense_rank first order by decode(cpa.currency_code, :src_curr, 1, 2), nvl(cpa.overall_credit_limit, -1) desc, cpa.cust_acct_profile_amt_id
                   ) as trx_credit_limit
              from apps.hz_cust_profile_amts@#LINK# cpa
               join apps.hz_customer_profiles@#LINK# cp
                 on cp.cust_account_profile_id = cpa.cust_account_profile_id
                and cp.status = 'A'
             where cpa.site_use_id in (#IDS#)
             group by cpa.site_use_id
          ) hcpa_su
            on hcpa_su.site_use_id = hcsua.site_use_id
          left join apps.jtf_rs_salesreps@#LINK# jrs
            on jrs.salesrep_id = hcsua.primary_salesrep_id
           and jrs.org_id = hcsua.org_id
          left join apps.jtf_rs_resource_extns_vl@#LINK# jre
            on jre.resource_id = jrs.resource_id
          left join apps.oe_transaction_types_tl@#LINK# ott
            on ott.transaction_type_id = hcsua.order_type_id
           and ott.language = 'US'
          left join apps.qp_list_headers_tl@#LINK# qlh
            on qlh.list_header_id = hcsua.price_list_id
           and qlh.language = 'US'
          left join apps.mtl_parameters@#LINK# mp
            on mp.organization_id = hcsua.warehouse_id
          left join apps.gl_code_combinations_kfv@#LINK# gcc_rec
            on gcc_rec.code_combination_id = hcsua.gl_id_rec
          left join apps.gl_code_combinations_kfv@#LINK# gcc_rev
            on gcc_rev.code_combination_id = hcsua.gl_id_rev
          left join apps.gl_code_combinations_kfv@#LINK# gcc_tax
            on gcc_tax.code_combination_id = hcsua.gl_id_tax
          left join apps.gl_code_combinations_kfv@#LINK# gcc_frt
            on gcc_frt.code_combination_id = hcsua.gl_id_freight
         where hcsua.site_use_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql
        bulk collect into l_su_remote
        using l_proj.src_currency_code, l_proj.src_currency_code, l_proj.src_currency_code;

      for i in 1 .. l_su_remote.count loop
        if l_site_id_map.exists(to_char(l_su_remote(i).cust_acct_site_id))
           and l_cust_id_map.exists(to_char(l_su_remote(i).cust_account_id))
           and not l_exist_su_map.exists(to_char(l_su_remote(i).site_use_id)) then
          declare
            l_su_scope varchar2(60) := 'AERIALS_ONLY';
          begin
            if l_su_scope_map.exists(to_char(l_su_remote(i).site_use_id)) then
              l_su_scope := l_su_scope_map(to_char(l_su_remote(i).site_use_id));
            end if;
            insert into xxcr_stg_site_uses (
              project_id,
              load_wave_no,
              stg_cust_id,
              stg_site_id,
              include_yn,
              scope_class,
              site_ref_code,
              src_account_number,
              src_site_use_id,
              src_site_use_code,
              src_location_code,
              src_primary_flag,
              src_bill_to_site_use_id,
              src_bill_to_location_code,
              src_payment_term_id,
              src_payment_term_name,
              src_salesrep_id,
              src_salesrep_name,
              src_order_type_id,
              src_order_type_name,
              src_price_list_id,
              src_price_list_name,
              src_warehouse_id,
              src_warehouse_code,
              src_fob_point,
              src_freight_term,
              src_tax_code,
              src_tax_rounding_rule,
              src_tax_header_level_flag,
              src_gl_id_rec,
              src_gl_rec_concat,
              src_gl_id_rev,
              src_gl_rev_concat,
              src_gl_id_tax,
              src_gl_tax_concat,
              src_gl_id_freight,
              src_gl_freight_concat,
              src_profile_class_name,
              src_collector_name,
              src_credit_checking,
              src_credit_hold,
              src_credit_currency,
              src_overall_credit_limit,
              src_trx_credit_limit,
              tgt_account_number,
              tgt_site_use_code,
              tgt_location_code,
              tgt_primary_flag,
              tgt_bill_to_location_code,
              tgt_payment_term_name,
              tgt_salesrep_name,
              tgt_order_type_name,
              tgt_price_list_name,
              tgt_warehouse_code,
              tgt_fob_point,
              tgt_freight_term,
              tgt_tax_code,
              tgt_tax_rounding_rule,
              tgt_tax_header_level_flag,
              tgt_gl_rec_concat,
              tgt_gl_rev_concat,
              tgt_gl_tax_concat,
              tgt_gl_freight_concat,
              tgt_profile_class_name,
              tgt_collector_name,
              tgt_credit_checking,
              tgt_credit_hold,
              tgt_credit_currency,
              tgt_overall_credit_limit,
              tgt_trx_credit_limit,
              val_status
            ) values (
              p_project_id,
              l_new_wave,
              l_cust_id_map(to_char(l_su_remote(i).cust_account_id)),
              l_site_id_map(to_char(l_su_remote(i).cust_acct_site_id)),
              'Y',
              l_su_scope,
              'SITE-' || l_su_remote(i).cust_acct_site_id,
              l_su_remote(i).account_number,
              l_su_remote(i).site_use_id,
              l_su_remote(i).site_use_code,
              l_su_remote(i).location_code,
              l_su_remote(i).primary_flag,
              l_su_remote(i).bill_to_site_use_id,
              l_su_remote(i).bill_to_location_code,
              l_su_remote(i).payment_term_id,
              l_su_remote(i).payment_term_name,
              l_su_remote(i).salesrep_id,
              l_su_remote(i).salesrep_name,
              l_su_remote(i).order_type_id,
              l_su_remote(i).order_type_name,
              l_su_remote(i).price_list_id,
              l_su_remote(i).price_list_name,
              l_su_remote(i).warehouse_id,
              l_su_remote(i).warehouse_code,
              l_su_remote(i).fob_point,
              l_su_remote(i).freight_term,
              l_su_remote(i).tax_code,
              l_su_remote(i).tax_rounding_rule,
              l_su_remote(i).tax_header_level_flag,
              l_su_remote(i).gl_id_rec,
              l_su_remote(i).gl_rec_concat,
              l_su_remote(i).gl_id_rev,
              l_su_remote(i).gl_rev_concat,
              l_su_remote(i).gl_id_tax,
              l_su_remote(i).gl_tax_concat,
              l_su_remote(i).gl_id_freight,
              l_su_remote(i).gl_freight_concat,
              l_su_remote(i).profile_class_name,
              l_su_remote(i).collector_name,
              l_su_remote(i).credit_checking,
              l_su_remote(i).credit_hold,
              l_su_remote(i).credit_currency,
              l_su_remote(i).overall_credit_limit,
              l_su_remote(i).trx_credit_limit,
              l_su_remote(i).account_number,
              l_su_remote(i).site_use_code,
              l_su_remote(i).location_code,
              l_su_remote(i).primary_flag,
              l_su_remote(i).bill_to_location_code,
              l_su_remote(i).payment_term_name,
              l_su_remote(i).salesrep_name,
              l_su_remote(i).order_type_name,
              l_su_remote(i).price_list_name,
              l_su_remote(i).warehouse_code,
              l_su_remote(i).fob_point,
              l_su_remote(i).freight_term,
              l_su_remote(i).tax_code,
              l_su_remote(i).tax_rounding_rule,
              l_su_remote(i).tax_header_level_flag,
              remap_gl_bsv(l_su_remote(i).gl_rec_concat, l_proj.tgt_bsv, l_bsv_pos),
              remap_gl_bsv(l_su_remote(i).gl_rev_concat, l_proj.tgt_bsv, l_bsv_pos),
              remap_gl_bsv(l_su_remote(i).gl_tax_concat, l_proj.tgt_bsv, l_bsv_pos),
              remap_gl_bsv(l_su_remote(i).gl_freight_concat, l_proj.tgt_bsv, l_bsv_pos),
              l_su_remote(i).profile_class_name,
              l_su_remote(i).collector_name,
              l_su_remote(i).credit_checking,
              l_su_remote(i).credit_hold,
              l_su_remote(i).credit_currency,
              l_su_remote(i).overall_credit_limit,
              l_su_remote(i).trx_credit_limit,
              'PENDING'
            );
            l_exist_su_map(to_char(l_su_remote(i).site_use_id)) := 1;
            l_added_sus := l_added_sus + 1;
          end;
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- Roll up Primary BILL_TO Credit Profile ONLY onto brand-new Wave N customers
    if l_added_custs > 0 then
      merge into xxcr_stg_customers c
      using (
        select su.stg_cust_id,
               max(su.src_profile_class_name)   keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_prof_class,
               max(su.src_payment_term_name)    keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_pay_term,
               max(su.src_collector_name)       keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_collector,
               max(su.src_credit_checking)      keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_cred_chk,
               max(su.src_credit_hold)          keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_cred_hold,
               max(su.src_credit_currency)      keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_curr,
               max(su.src_overall_credit_limit) keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_overall_lim,
               max(su.src_trx_credit_limit)     keep (dense_rank first order by decode(su.src_primary_flag,'Y',1,2), nvl(su.src_overall_credit_limit,-1) desc, su.stg_site_use_id) as bt_trx_lim
          from xxcr_stg_site_uses su
          join xxcr_stg_customers cw
            on cw.stg_cust_id = su.stg_cust_id
           and cw.load_wave_no = l_new_wave
         where su.project_id = p_project_id
           and su.src_site_use_code = 'BILL_TO'
         group by su.stg_cust_id
      ) bt
         on (c.stg_cust_id = bt.stg_cust_id)
       when matched then update
         set c.src_profile_class_name   = coalesce(bt.bt_prof_class, c.src_profile_class_name),
             c.tgt_profile_class_name   = coalesce(bt.bt_prof_class, c.tgt_profile_class_name),
             c.src_payment_term_name    = coalesce(bt.bt_pay_term, c.src_payment_term_name),
             c.tgt_payment_term_name    = coalesce(bt.bt_pay_term, c.tgt_payment_term_name),
             c.src_collector_name       = coalesce(bt.bt_collector, c.src_collector_name),
             c.tgt_collector_name       = coalesce(bt.bt_collector, c.tgt_collector_name),
             c.src_credit_checking      = coalesce(bt.bt_cred_chk, c.src_credit_checking),
             c.tgt_credit_checking      = coalesce(bt.bt_cred_chk, c.tgt_credit_checking),
             c.src_credit_hold          = coalesce(bt.bt_cred_hold, c.src_credit_hold),
             c.tgt_credit_hold          = coalesce(bt.bt_cred_hold, c.tgt_credit_hold),
             c.src_credit_currency      = coalesce(bt.bt_curr, c.src_credit_currency),
             c.tgt_credit_currency      = coalesce(bt.bt_curr, c.tgt_credit_currency),
             c.src_overall_credit_limit = coalesce(bt.bt_overall_lim, c.src_overall_credit_limit),
             c.tgt_overall_credit_limit = coalesce(bt.bt_overall_lim, c.tgt_overall_credit_limit),
             c.src_trx_credit_limit     = coalesce(bt.bt_trx_lim, c.src_trx_credit_limit),
             c.tgt_trx_credit_limit     = coalesce(bt.bt_trx_lim, c.tgt_trx_credit_limit);
    end if;

    -- =========================================================================
    -- STEP 4: Insert Brand-New Contacts Across Existing & New Sites
    -- =========================================================================
    l_first := 1;
    while l_first <= l_all_site_ids.count loop
      l_last := least(l_first + 499, l_all_site_ids.count);
      l_csv  := build_id_csv(l_all_site_ids, l_first, l_last);

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(hcasa) */
               hcasa.cust_account_id,
               max(hca.account_number) as account_number,
               hcasa.cust_acct_site_id,
               hcar.cust_account_role_id,
               hcar.party_id as rel_party_id,
               max(hr.subject_id) as person_party_id,
               max(hoc.org_contact_id) as org_contact_id,
               max(hp_per.person_first_name) as first_name,
               max(hp_per.person_last_name) as last_name,
               max(hoc.job_title) as job_title,
               max(hoc.department) as department,
               max(hcar.primary_flag) as primary_flag,
               max(case when hcp.contact_point_type = 'EMAIL' then hcp.email_address end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'EMAIL' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as email_address,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_country_code end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_country_code,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_area_code end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_area_code,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_number end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_number,
               max(case when hcp.contact_point_type = 'PHONE' then hcp.phone_extension end)
                 keep (dense_rank first order by case when hcp.contact_point_type = 'PHONE' then decode(hcp.primary_flag,'Y',1,2) else 9 end, hcp.contact_point_id) as phone_extension
          from apps.hz_cust_acct_sites_all@#LINK# hcasa
          join apps.hz_party_sites@#LINK# hps
            on hps.party_site_id = hcasa.party_site_id
           and hps.status = 'A'
          join apps.hz_cust_accounts@#LINK# hca
            on hca.cust_account_id = hcasa.cust_account_id
           and hca.status = 'A'
          join apps.hz_parties@#LINK# hp_org
            on hp_org.party_id = hca.party_id
           and hp_org.status = 'A'
          join apps.hz_cust_account_roles@#LINK# hcar
            on hcar.cust_acct_site_id = hcasa.cust_acct_site_id
           and hcar.status = 'A'
           and hcar.role_type = 'CONTACT'
          join apps.hz_relationships@#LINK# hr
            on hr.party_id = hcar.party_id
           and hr.object_id = hca.party_id
           and hr.subject_type = 'PERSON'
           and hr.object_type = 'ORGANIZATION'
           and hr.relationship_type = 'CONTACT'
           and hr.directional_flag = 'F'
           and hr.status = 'A'
           and trunc(sysdate) between trunc(hr.start_date) and trunc(nvl(hr.end_date, sysdate))
          join apps.hz_parties@#LINK# hp_per
            on hp_per.party_id = hr.subject_id
           and hp_per.status = 'A'
          left join apps.hz_org_contacts@#LINK# hoc
            on hoc.party_relationship_id = hr.relationship_id
          left join apps.hz_contact_points@#LINK# hcp
            on hcp.owner_table_name = 'HZ_PARTIES'
           and hcp.owner_table_id = hcar.party_id
           and hcp.status = 'A'
           and hcp.contact_point_type in ('EMAIL', 'PHONE')
         where hcasa.cust_acct_site_id in (#IDS#)
           and hcasa.status = 'A'
         group by hcasa.cust_account_id, hcasa.cust_acct_site_id, hcar.cust_account_role_id, hcar.party_id
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);

      execute immediate l_sql bulk collect into l_cnt_remote;

      for i in 1 .. l_cnt_remote.count loop
        if not l_exist_cnt_map.exists(to_char(l_cnt_remote(i).cust_account_role_id))
           and l_site_id_map.exists(to_char(l_cnt_remote(i).cust_acct_site_id))
           and l_cust_id_map.exists(to_char(l_cnt_remote(i).cust_account_id)) then
          insert into xxcr_stg_contacts (
            project_id,
            load_wave_no,
            stg_cust_id,
            stg_site_id,
            include_yn,
            contact_ref_code,
            site_ref_code,
            contact_action,
            src_account_number,
            src_cust_account_role_id,
            src_rel_party_id,
            src_person_party_id,
            src_org_contact_id,
            src_first_name,
            src_last_name,
            src_job_title,
            src_department,
            src_primary_flag,
            src_responsibilities,
            src_email_address,
            src_phone_country_code,
            src_phone_area_code,
            src_phone_number,
            src_phone_extension,
            tgt_account_number,
            tgt_first_name,
            tgt_last_name,
            tgt_job_title,
            tgt_department,
            tgt_primary_flag,
            tgt_responsibilities,
            tgt_email_address,
            tgt_phone_country_code,
            tgt_phone_area_code,
            tgt_phone_number,
            tgt_phone_extension,
            norm_contact_key,
            val_status
          ) values (
            p_project_id,
            l_new_wave,
            l_cust_id_map(to_char(l_cnt_remote(i).cust_account_id)),
            l_site_id_map(to_char(l_cnt_remote(i).cust_acct_site_id)),
            'Y',
            'CNT-' || l_cnt_remote(i).cust_account_role_id,
            'SITE-' || l_cnt_remote(i).cust_acct_site_id,
            'REUSE_PERSON',
            l_cnt_remote(i).account_number,
            l_cnt_remote(i).cust_account_role_id,
            l_cnt_remote(i).rel_party_id,
            l_cnt_remote(i).person_party_id,
            l_cnt_remote(i).org_contact_id,
            l_cnt_remote(i).first_name,
            l_cnt_remote(i).last_name,
            l_cnt_remote(i).job_title,
            l_cnt_remote(i).department,
            l_cnt_remote(i).primary_flag,
            null,
            l_cnt_remote(i).email_address,
            l_cnt_remote(i).phone_country_code,
            l_cnt_remote(i).phone_area_code,
            l_cnt_remote(i).phone_number,
            l_cnt_remote(i).phone_extension,
            l_cnt_remote(i).account_number,
            l_cnt_remote(i).first_name,
            l_cnt_remote(i).last_name,
            l_cnt_remote(i).job_title,
            l_cnt_remote(i).department,
            l_cnt_remote(i).primary_flag,
            null,
            l_cnt_remote(i).email_address,
            l_cnt_remote(i).phone_country_code,
            l_cnt_remote(i).phone_area_code,
            l_cnt_remote(i).phone_number,
            l_cnt_remote(i).phone_extension,
            upper(trim(nvl(l_cnt_remote(i).email_address, l_cnt_remote(i).first_name || ' ' || l_cnt_remote(i).last_name))),
            'PENDING'
          );
          l_exist_cnt_map(to_char(l_cnt_remote(i).cust_account_role_id)) := 1;
          l_added_cnts := l_added_cnts + 1;
        end if;
      end loop;

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP 5: Wave-Safe Enrichment, Mapping, Cascade, Dedup & Validation
    -- =========================================================================
    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'CATCHUP'), 'Step 3/5: Enriching new records (DFFs, credit limits, relationships & payment methods)...');
    enrich_project_api_data(p_project_id => p_project_id, p_wave_no => l_new_wave);

    select count(*) into l_post_su_cnt  from xxcr_stg_site_uses     where project_id = p_project_id;
    select count(*) into l_post_pa_cnt  from xxcr_stg_profile_amts  where project_id = p_project_id;
    select count(*) into l_post_rel_cnt from xxcr_stg_acct_relates  where project_id = p_project_id;
    select count(*) into l_post_pmt_cnt from xxcr_stg_payment_instr where project_id = p_project_id;

    l_added_sus   := greatest(l_post_su_cnt - l_pre_su_cnt, l_added_sus);
    l_added_extra := greatest(l_post_pa_cnt - l_pre_pa_cnt, 0)
                   + greatest(l_post_rel_cnt - l_pre_rel_cnt, 0)
                   + greatest(l_post_pmt_cnt - l_pre_pmt_cnt, 0);

    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'CATCHUP'), 'Step 4/5: Refreshing site activity & applying mapping rules...');
    refresh_site_activity(p_project_id);
    apply_mapping_rules(p_project_id => p_project_id, p_wave_no => l_new_wave);
    cascade_exclusions(p_project_id => p_project_id, p_import_id => null);
    sync_deltas(p_project_id);

    -- =========================================================================
    -- STEP 6: Update Project Wave & Summary Before Duplicate Scan & Validation
    -- =========================================================================
    l_total_added := l_added_custs + l_added_sites + l_added_sus + l_added_cnts + l_added_extra;

    if l_total_added > 0 then
      l_summary := 'Wave #' || l_new_wave
        || ' (' || to_char(systimestamp at time zone 'UTC', 'YYYY-MM-DD HH24:MI') || ' UTC): Added '
        || l_added_custs || ' customer(s), '
        || l_added_sites || ' address(es), '
        || l_added_sus || ' bill/ship site(s), '
        || l_added_cnts || ' contact(s)'
        || case when l_added_extra > 0 then ', ' || l_added_extra || ' credit/relationship/payment row(s)' end
        || case when l_drift_cnt > 0 then ' | ' || l_drift_cnt || ' existing record(s) changed in live EBS (see Step 5 warnings)' end
        || ' — all saved edits kept.';
    else
      l_summary := 'Checked ' || to_char(systimestamp at time zone 'UTC', 'YYYY-MM-DD HH24:MI')
        || ' UTC: Already up to date (0 new records in EBS)'
        || case when l_drift_cnt > 0 then ' | ' || l_drift_cnt || ' existing record(s) changed in live EBS (see Step 5 warnings)' end
        || ' — all saved edits kept.';
    end if;

    update xxcr_projects
       set status               = 'EXTRACTED',
           extract_wave_no      = case when l_total_added > 0 then l_new_wave else nvl(extract_wave_no, 1) end,
           last_catchup_at      = systimestamp,
           last_catchup_summary = substr(l_summary, 1, 500),
           snapshot_revision    = case when l_total_added > 0 then nvl(snapshot_revision, 0) + 1 else nvl(snapshot_revision, 1) end,
           updated_at           = systimestamp
     where project_id = p_project_id;

    set_bg_progress(p_project_id, nvl(g_active_bg_job_type, 'CATCHUP'), 'Step 5/5: Scanning for duplicates & running 4-stage EBS validation...');
    find_duplicates(p_project_id);
    validate_project(p_project_id);

    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'CATCHUP_COMPLETED',
      p_project_id => p_project_id,
      p_details    => 'Wave=' || case when l_total_added > 0 then l_new_wave else nvl(l_proj.extract_wave_no, 1) end
                      || '; AddedCusts=' || l_added_custs
                      || '; AddedSites=' || l_added_sites
                      || '; AddedSiteUses=' || l_added_sus
                      || '; AddedContacts=' || l_added_cnts
                      || '; AddedExtra=' || l_added_extra
                      || '; DriftWarnings=' || l_drift_cnt
    );
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end catchup_project_data;

  function extract_status(p_project_id in number) return varchar2 is
    l_job        varchar2(128);
    l_proj       xxcr_projects%rowtype;
    l_custs      number := 0;
    l_sites      number := 0;
    l_uses       number := 0;
    l_dups       number := 0;
    l_errs       number := 0;
    l_err_detail varchar2(1000);
  begin
    if p_project_id is null then
      return null;
    end if;
    if sys_context('APEX$SESSION', 'APP_USER') is not null
       and not xxcr_security_pkg.can_view_project(p_project_id) then
      raise_application_error(-20545, 'Access denied to project ' || p_project_id || '.');
    end if;

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id;
    exception
      when no_data_found then
        return 'Project not found.';
    end;

    l_job := extract_job_name(p_project_id);
    for r_job in (
      select state, last_start_date
        from user_scheduler_jobs
       where job_name = l_job
         and state in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED')
    ) loop
      declare
        l_step varchar2(400) := get_bg_progress_note(p_project_id);
      begin
        if l_proj.status = 'CATCHING_UP' then
          return 'PULLING NEW CUSTOMERS IN BACKGROUND (Keeping Saved Work)'
                 || case when l_step is not null then ' — ' || l_step end
                 || case
                      when r_job.last_start_date is not null then
                        ' (Started ' || to_char(r_job.last_start_date at time zone 'UTC', 'HH24:MI:SS') || ' UTC)'
                    end
                 || ' — Updates automatically when finished.';
        end if;
        return 'LOADING DATA IN BACKGROUND'
               || case when l_step is not null then ' — ' || l_step end
               || case
                    when r_job.last_start_date is not null then
                      ' (Started ' || to_char(r_job.last_start_date at time zone 'UTC', 'HH24:MI:SS') || ' UTC)'
                  end
               || ' — Updates automatically when finished.';
      end;
    end loop;

    if l_proj.status = 'EXTRACT_ERROR' then
      begin
        select details
          into l_err_detail
          from xxcr_access_audit
         where project_id = p_project_id
           and event_code = 'EXTRACT_FAILED'
         order by audit_id desc
         fetch first 1 row only;
      exception
        when no_data_found then
          l_err_detail := null;
      end;
      return 'LAST DATA LOAD FAILED — '
             || substr(nvl(l_err_detail, 'Please contact IT or check the Activity Log.'), 1, 350);
    end if;

    if l_proj.status = 'CATCHING_UP' then
      return 'CATCH-UP STOPPED EARLY — Your saved data is safe. Click "Pull New Customers from EBS (Keep Saved Work)" to retry.';
    end if;

    if l_proj.status = 'EXTRACTING' then
      return 'DATA LOAD STOPPED EARLY — Click "Load Customers from EBS" to try again.';
    end if;

    select count(*) into l_custs from xxcr_stg_customers where project_id = p_project_id;
    select count(*) into l_sites from xxcr_stg_sites where project_id = p_project_id;
    select count(*) into l_uses  from xxcr_stg_site_uses where project_id = p_project_id;
    select count(*) into l_dups  from xxcr_duplicates where project_id = p_project_id and resolution_action = 'OPEN';
    select count(*) into l_errs  from xxcr_val_errors where project_id = p_project_id and severity = 'ERROR';

    if l_proj.status = 'EXTRACTED' then
      return 'READY (Version ' || nvl(l_proj.snapshot_revision, 1)
             || ' | Wave #' || nvl(l_proj.extract_wave_no, 1)
             || case
                  when l_proj.last_extract_at is not null then
                    ' | Loaded ' || to_char(l_proj.last_extract_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI') || ' UTC'
                end
             || ') — ' || to_char(l_custs, 'FM999G999') || ' Customers, '
             || to_char(l_sites, 'FM999G999') || ' Addresses, '
             || to_char(l_uses, 'FM999G999') || ' Billing/Shipping Sites, '
             || to_char(l_dups, 'FM999G999') || ' Possible Duplicates, '
             || to_char(l_errs, 'FM999G999') || ' Errors to Fix.'
             || case
                  when l_proj.last_catchup_summary is not null then
                    ' | Last Catch-Up: ' || l_proj.last_catchup_summary
                end;
    end if;

    return 'EMPTY (No customer data loaded yet) — Click "Load Customers from EBS" below to copy customers into this project.';
  end extract_status;

  procedure run_extract_job(
    p_project_id       in number,
    p_force_discard_yn in varchar2 default 'N',
    p_run_as           in varchar2 default null,
    p_mode             in varchar2 default 'FULL'
  ) is
    l_created          boolean := false;
    l_link             varchar2(128);
    l_mode             varchar2(20) := case when upper(trim(nvl(p_mode, 'FULL'))) = 'CATCHUP' then 'CATCHUP' else 'FULL' end;
    l_err_msg          varchar2(500);
    l_err              varchar2(1000);
  begin
    if sys_context('APEX$SESSION', 'APP_USER') is null then
      if trim(p_run_as) is null then
        raise_application_error(-20520, 'Background extract requires p_run_as (APP_USER) when invoked outside APEX.');
      end if;
      apex_session.create_session(
        p_app_id   => 600,
        p_page_id  => 1,
        p_username => upper(trim(p_run_as))
      );
      l_created := true;
    end if;

    if p_project_id is null or not xxcr_security_pkg.can_admin_project(p_project_id) then
      raise_application_error(-20520, 'Administrator access on the active project is required to run background EBS data loads.');
    end if;

    select p.db_link_name into l_link
      from xxcr_projects p
     where p.project_id = p_project_id
       for update;
    l_link := normalize_db_link(l_link);

    g_active_bg_job_type := case when l_mode = 'CATCHUP' then 'CATCHUP' else 'EXTRACT' end;
    set_bg_progress(p_project_id, g_active_bg_job_type, 'Refreshing EBS Business Units & Reference LOVs...', true);
    dbms_application_info.set_module('XXCR_EXTRACT', 'P' || trunc(p_project_id) || ':CACHES');
    ensure_ebs_caches(l_link);

    if l_mode = 'CATCHUP' then
      dbms_application_info.set_module('XXCR_EXTRACT', 'P' || trunc(p_project_id) || ':CATCHUP');
      catchup_project_data(p_project_id => p_project_id);
    else
      dbms_application_info.set_module('XXCR_EXTRACT', 'P' || trunc(p_project_id) || ':EXTRACT');
      extract_project_data(
        p_project_id       => p_project_id,
        p_force_discard_yn => nvl(p_force_discard_yn, 'N')
      );
    end if;
    commit;

    g_active_bg_job_type := null;
    clear_bg_progress(p_project_id);
    dbms_application_info.set_module(null, null);
    if l_created then
      apex_session.delete_session;
      l_created := false;
    end if;
  exception
    when others then
      g_active_bg_job_type := null;
      clear_bg_progress(p_project_id);
      l_err_msg := substr(sqlerrm, 1, 480);
      l_err     := substr(sqlerrm || ' | ' || dbms_utility.format_error_backtrace, 1, 1000);
      rollback;
      begin
        if l_mode = 'CATCHUP' then
          update xxcr_projects
             set status               = 'EXTRACTED',
                 last_catchup_summary = substr('FAILED: ' || l_err_msg, 1, 500),
                 updated_at           = systimestamp
           where project_id = p_project_id;
        else
          update xxcr_projects
             set status     = 'EXTRACT_ERROR',
                 updated_at = systimestamp
           where project_id = p_project_id;
        end if;
        commit;
      exception
        when others then
          null;
      end;
      begin
        xxcr_security_pkg.log_security_event(
          p_event_code => case when l_mode = 'CATCHUP' then 'CATCHUP_FAILED' else 'EXTRACT_FAILED' end,
          p_project_id => p_project_id,
          p_details    => l_err
        );
      exception
        when others then
          null;
      end;
      dbms_application_info.set_module(null, null);
      if l_created then
        begin
          apex_session.delete_session;
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end run_extract_job;

  procedure prepare_and_start_extract_job(
    p_project_id       in number,
    p_src_org_id       in number,
    p_db_link_name     in varchar2,
    p_awp_seg7_re      in varchar2 default '^1[0-9]{3}$',
    p_active_months    in number default 36,
    p_cust_name_like   in varchar2 default null,
    p_max_customers    in number default null,
    p_force_discard_yn in varchar2 default 'N'
  ) is
    l_proj        xxcr_projects%rowtype;
    l_user        varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_link        varchar2(128);
    l_re          xxcr_projects.filter_awp_seg7_re%type;
    l_force_yn    varchar2(1) := case when upper(trim(nvl(p_force_discard_yn, 'N'))) = 'Y' then 'Y' else 'N' end;
    l_mod_cnt     number;
    l_dup_res_cnt number;
    l_ack_cnt     number;
    l_cleared     number;
    l_count       pls_integer;
    l_clear       boolean := false;
    l_committed   boolean := false;
  begin
    savepoint xxcr_prepare_extract_sp;
    if p_project_id is null or not xxcr_security_pkg.can_admin_project(p_project_id) then
      raise_application_error(-20520, 'Administrator access on the active project is required to load customers from EBS.');
    end if;
    if l_user is null or not regexp_like(l_user, '^[A-Z0-9][A-Z0-9._@-]*$') then
      raise_application_error(-20521, 'Unexpected APEX username for background extract job.');
    end if;
    l_link := normalize_db_link(p_db_link_name);
    assert_db_link_exists(l_link);
    if not is_valid_regex(p_awp_seg7_re) then
      raise_application_error(-20548, 'Invalid Product Line filter. Use a prefix/wildcard (e.g. 4%, 4010, 4%, 5%) or a valid Oracle regex (<= 60 chars).');
    end if;
    l_re := normalize_product_line_filter(p_awp_seg7_re);

    assert_no_running_dup_scan_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;
    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    if l_link <> normalize_db_link(l_proj.db_link_name) or p_src_org_id <> l_proj.src_org_id then
      select count(*) into l_count
        from xxcr_stg_customers c
       where c.project_id = p_project_id
         and rownum = 1;
      l_clear := l_count > 0;
      if l_clear and l_force_yn <> 'Y' then
        raise_application_error(-20533, c_staged_scope_error);
      end if;
    end if;

    get_project_work_counts(p_project_id, l_mod_cnt, l_dup_res_cnt, l_ack_cnt);
    if l_force_yn <> 'Y' and (l_mod_cnt + l_dup_res_cnt + l_ack_cnt) > 0 then
      raise_application_error(
        -20530,
        'Data Load Blocked: Project "' || l_proj.project_code || '" has saved work ('
        || l_mod_cnt || ' edited row(s), ' || l_dup_res_cnt || ' duplicate choice(s), '
        || l_ack_cnt || ' approved warning(s)). '
        || 'Set "Allow Erasing Existing Work?" to Yes before re-extracting.'
      );
    end if;

    ensure_ebs_caches(l_link);
    select count(*) into l_count
      from xxcr_ebs_ou_cache c
     where c.db_link_name = l_link
       and c.org_id = p_src_org_id;
    if l_count = 0 then
      raise_application_error(-20410, 'Select an active Source Operating Unit for EBS link ' || l_link || '.');
    end if;

    if l_clear then
      clear_project_extract(p_project_id, 'Y', l_cleared);
      supersede_export_batches(p_project_id);
    end if;

    update xxcr_projects
       set src_org_id = p_src_org_id,
           db_link_name = l_link,
           filter_awp_seg7_re = l_re,
           filter_active_months = nvl(p_active_months, 36),
           filter_cust_name_like = trim(p_cust_name_like),
           max_customers = p_max_customers,
           last_validate_at = null,
           last_dup_scan_at = null,
           updated_at = systimestamp
     where project_id = p_project_id;
    sync_project_metadata(p_project_id);
    commit;
    l_committed := true;

    start_extract_job(p_project_id => p_project_id, p_force_discard_yn => p_force_discard_yn);
  exception
    when others then
      if not l_committed then
        rollback to xxcr_prepare_extract_sp;
      end if;
      raise;
  end prepare_and_start_extract_job;

  procedure start_extract_job(
    p_project_id       in number,
    p_force_discard_yn in varchar2 default 'N'
  ) is
    l_user              varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_proj              xxcr_projects%rowtype;
    l_job               varchar2(128);
    l_mod_cnt           number := 0;
    l_dup_res_cnt       number := 0;
    l_ack_cnt           number := 0;
    l_stale_cnt         pls_integer := 0;
    l_force_yn          varchar2(1) := case when upper(trim(nvl(p_force_discard_yn, 'N'))) = 'Y' then 'Y' else 'N' end;
    l_marked_extracting boolean := false;
    l_job_created       boolean := false;
  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_admin_project(p_project_id)) then
      raise_application_error(-20520, 'Administrator access on the active project is required to load customers from EBS.');
    end if;

    if l_user is null or not regexp_like(l_user, '^[A-Z0-9][A-Z0-9._@-]*$') then
      raise_application_error(-20521, 'Unexpected APEX username for background extract job.');
    end if;

    assert_no_running_dup_scan_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_extract_job(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    get_project_work_counts(
      p_project_id  => p_project_id,
      p_mod_cnt     => l_mod_cnt,
      p_dup_res_cnt => l_dup_res_cnt,
      p_ack_cnt     => l_ack_cnt
    );
    if l_force_yn <> 'Y' and (l_mod_cnt + l_dup_res_cnt + l_ack_cnt) > 0 then
      raise_application_error(
        -20530,
        'Data Load Blocked: Project "' || l_proj.project_code || '" has saved work ('
        || l_mod_cnt || ' edited row(s), '
        || l_dup_res_cnt || ' duplicate choice(s), '
        || l_ack_cnt || ' approved warning(s)). '
        || 'Switch "Allow Erasing Existing Work?" to Yes first, or click "Pull New Customers from EBS (Keep Saved Work)" to add only new customers.'
      );
    end if;

    l_job := extract_job_name(p_project_id);

    -- Drop any leftover inactive/stopped/failed residue with the same job name
    select count(*)
      into l_stale_cnt
      from user_scheduler_jobs
     where job_name = l_job
       and state not in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');
    if l_stale_cnt > 0 then
      begin
        dbms_scheduler.drop_job(job_name => l_job, force => false);
      exception
        when others then
          null;
      end;
    end if;

    update xxcr_projects
       set status     = 'EXTRACTING',
           updated_at = systimestamp,
           updated_by = l_user
     where project_id = p_project_id;
    set_bg_progress(p_project_id, 'EXTRACT', 'Queued background EBS customer load...', true);
    commit;
    l_marked_extracting := true;

    dbms_scheduler.create_job(
      job_name            => l_job,
      job_type            => 'STORED_PROCEDURE',
      job_action          => 'XXCR_ROLLOUT_PKG.RUN_EXTRACT_JOB',
      number_of_arguments => 4,
      enabled             => false,
      auto_drop           => true,
      comments            => 'App 600 background EBS extract for project ' || p_project_id || ' (' || l_proj.project_code || ')'
    );
    l_job_created := true;
    dbms_scheduler.set_job_argument_value(l_job, 1, to_char(p_project_id));
    dbms_scheduler.set_job_argument_value(l_job, 2, l_force_yn);
    dbms_scheduler.set_job_argument_value(l_job, 3, l_user);
    dbms_scheduler.set_job_argument_value(l_job, 4, 'FULL');
    dbms_scheduler.enable(l_job);
    l_job_created := false;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'EXTRACT_STARTED',
      p_project_id => p_project_id,
      p_details    => 'Job=' || l_job || '; SrcOrg=' || l_proj.src_org_id || '; ForceDiscard=' || l_force_yn
    );
  exception
    when others then
      if l_job_created then
        begin
          dbms_scheduler.drop_job(job_name => l_job, force => false);
        exception
          when others then
            null;
        end;
      end if;
      if l_marked_extracting then
        begin
          update xxcr_projects
             set status     = l_proj.status,
                 updated_at = systimestamp
           where project_id = p_project_id;
          commit;
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end start_extract_job;

  procedure start_catchup_job(p_project_id in number) is
    l_user              varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_proj              xxcr_projects%rowtype;
    l_job               varchar2(128);
    l_cust_cnt          number := 0;
    l_stale_cnt         pls_integer := 0;
    l_marked_catching   boolean := false;
    l_job_created       boolean := false;
  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_admin_project(p_project_id)) then
      raise_application_error(-20520, 'Administrator access on the active project is required to pull new customers from EBS.');
    end if;

    if l_user is null or not regexp_like(l_user, '^[A-Z0-9][A-Z0-9._@-]*$') then
      raise_application_error(-20521, 'Unexpected APEX username for background catch-up job.');
    end if;

    assert_no_running_dup_scan_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_extract_job(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    if nvl(l_proj.extracted_db_link_name, l_proj.db_link_name) <> l_proj.db_link_name
       or nvl(l_proj.extracted_src_org_id, l_proj.src_org_id) <> l_proj.src_org_id then
      raise_application_error(-20533, 'The staged extract belongs to a different EBS instance or Source Operating Unit. Run a full Load Customers from EBS first.');
    end if;

    select count(*)
      into l_cust_cnt
      from xxcr_stg_customers
     where project_id = p_project_id;

    if l_cust_cnt = 0 then
      raise_application_error(
        -20531,
        'No initial data loaded yet. Click "Load Customers from EBS" first to do the initial load — then use "Pull New Customers from EBS (Keep Saved Work)" later whenever new customers are added in EBS.'
      );
    end if;

    l_job := extract_job_name(p_project_id);

    select count(*)
      into l_stale_cnt
      from user_scheduler_jobs
     where job_name = l_job
       and state not in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');
    if l_stale_cnt > 0 then
      begin
        dbms_scheduler.drop_job(job_name => l_job, force => false);
      exception
        when others then
          null;
      end;
    end if;

    update xxcr_projects
       set status     = 'CATCHING_UP',
           updated_at = systimestamp,
           updated_by = l_user
     where project_id = p_project_id;
    set_bg_progress(p_project_id, 'CATCHUP', 'Queued background EBS catch-up load...', true);
    commit;
    l_marked_catching := true;

    dbms_scheduler.create_job(
      job_name            => l_job,
      job_type            => 'STORED_PROCEDURE',
      job_action          => 'XXCR_ROLLOUT_PKG.RUN_EXTRACT_JOB',
      number_of_arguments => 4,
      enabled             => false,
      auto_drop           => true,
      comments            => 'App 600 background EBS catch-up load for project ' || p_project_id || ' (' || l_proj.project_code || ')'
    );
    l_job_created := true;
    dbms_scheduler.set_job_argument_value(l_job, 1, to_char(p_project_id));
    dbms_scheduler.set_job_argument_value(l_job, 2, 'N');
    dbms_scheduler.set_job_argument_value(l_job, 3, l_user);
    dbms_scheduler.set_job_argument_value(l_job, 4, 'CATCHUP');
    dbms_scheduler.enable(l_job);
    l_job_created := false;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'CATCHUP_STARTED',
      p_project_id => p_project_id,
      p_details    => 'Job=' || l_job || '; SrcOrg=' || l_proj.src_org_id || '; CurrentWave=' || nvl(l_proj.extract_wave_no, 1)
    );
  exception
    when others then
      if l_job_created then
        begin
          dbms_scheduler.drop_job(job_name => l_job, force => false);
        exception
          when others then
            null;
        end;
      end if;
      if l_marked_catching then
        begin
          update xxcr_projects
             set status     = l_proj.status,
                 updated_at = systimestamp
           where project_id = p_project_id;
          commit;
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end start_catchup_job;

  procedure enrich_project_api_data(
    p_project_id in number,
    p_wave_no    in number default null
  ) is
    l_proj       xxcr_projects%rowtype;
    l_link varchar2(128);
    l_batch_size constant pls_integer := 800;
    l_first      pls_integer;
    l_last       pls_integer;
    l_csv        clob;
    l_sql        clob;

    type t_num_arr is table of number index by pls_integer;
    type t_id_map  is table of number index by varchar2(40);
    type t_str_map is table of varchar2(120) index by varchar2(40);

    l_cust_ids   t_num_arr;
    l_site_ids   t_num_arr;
    l_su_ids     t_num_arr;
    l_role_ids   t_num_arr;

    l_cust_map   t_id_map;
    l_cust_inc   t_str_map;
    l_cust_acct  t_str_map;
    l_site_map   t_id_map;
    l_site_inc   t_str_map;
    l_site_ref   t_str_map;
    l_site_cust  t_id_map;
    l_su_map     t_id_map;
    l_su_inc     t_str_map;
    l_su_ref     t_str_map;
    l_su_loc     t_str_map;
    l_role_map   t_id_map;

    -- Remote Bulk Fetch Record Types
    type r_sib_su is record (
      cust_account_id       number,
      account_number        varchar2(30),
      cust_acct_site_id     number,
      site_use_id           number,
      site_use_code         varchar2(30),
      location_code         varchar2(40),
      primary_flag          varchar2(1),
      bill_to_site_use_id   number,
      bill_to_location_code varchar2(40),
      payment_term_id       number,
      payment_term_name     varchar2(60),
      tax_code              varchar2(50),
      tax_reference         varchar2(60),
      ship_via              varchar2(30),
      gsa_indicator         varchar2(1)
    );
    type t_sib_su_tab is table of r_sib_su;
    l_sib_su     t_sib_su_tab;

    type r_site_dff is record (
      cust_acct_site_id number,
      dff_context       varchar2(30),
      sales_currency    varchar2(15),
      rps_hold_flag     varchar2(30),
      third_party_name  varchar2(150),
      pricing_cust_cat  varchar2(150),
      vertex_geocode    varchar2(150),
      ups_acct_num      varchar2(150),
      fedex_acct_num    varchar2(150),
      frt_pay_term      varchar2(150)
    );
    type t_site_dff_tab is table of r_site_dff;
    l_site_dff   t_site_dff_tab;

    type r_su_ext is record (
      site_use_id          number,
      tax_reference        varchar2(60),
      dff_context          varchar2(30),
      awp_genie_rep        varchar2(150),
      awp_util_rep         varchar2(150),
      eu_vat_val           varchar2(150),
      legacy_cust_num      varchar2(150),
      repository_id        varchar2(150),
      ship_via             varchar2(30),
      gsa_indicator        varchar2(1),
      send_statements      varchar2(1),
      statement_cycle_name varchar2(60),
      discount_terms       varchar2(1),
      override_terms       varchar2(1),
      dunning_letters      varchar2(1),
      dunning_letter_set   varchar2(60),
      autocash_rule_name   varchar2(60),
      grouping_rule_name   varchar2(60),
      credit_rating        varchar2(30),
      risk_code            varchar2(30),
      tolerance            number
    );
    type t_su_ext_tab is table of r_su_ext;
    l_su_ext     t_su_ext_tab;

    type r_prof_amt is record (
      cust_acct_prof_amt_id number,
      cust_acct_profile_id  number,
      cust_account_id       number,
      site_use_id           number,
      currency_code         varchar2(15),
      overall_credit_limit  number,
      trx_credit_limit      number,
      exchange_rate_type    varchar2(30),
      min_stmt_amt          number,
      min_dunning_amt       number
    );
    type t_prof_amt_tab is table of r_prof_amt;
    l_prof_amt   t_prof_amt_tab;

    type r_rel is record (
      cust_account_id       number,
      account_number        varchar2(30),
      party_name            varchar2(360),
      related_cust_acct_id  number,
      related_account_num   varchar2(30),
      related_party_name    varchar2(360),
      relationship_type     varchar2(30),
      bill_to_flag          varchar2(1),
      ship_to_flag          varchar2(1),
      reciprocal_flag       varchar2(1),
      comments              varchar2(240)
    );
    type t_rel_tab is table of r_rel;
    l_rel        t_rel_tab;

    type r_pmt is record (
      assignment_source  varchar2(30),
      assignment_level   varchar2(20),
      cust_account_id    number,
      site_use_id        number,
      instrument_type    varchar2(30),
      instrument_id      number,
      masked_display     varchar2(240),
      currency_code      varchar2(15),
      primary_flag       varchar2(1),
      order_of_pref      number,
      receipt_method_nm  varchar2(100)
    );
    type t_pmt_tab is table of r_pmt;
    l_pmt        t_pmt_tab;

    type r_cnt_ext is record (
      cust_account_role_id number,
      mobile_number        varchar2(60),
      fax_number           varchar2(60)
    );
    type t_cnt_ext_tab is table of r_cnt_ext;
    l_cnt_ext    t_cnt_ext_tab;

    type r_cnt_resp is record (
      cust_account_role_id number,
      responsibilities      varchar2(240)
    );
    type t_cnt_resp_tab is table of r_cnt_resp;
    l_cnt_resp t_cnt_resp_tab;

  begin
    xxcr_ctx_pkg.begin_system_update;
    select * into l_proj from xxcr_projects where project_id = p_project_id;
    l_link := normalize_db_link(l_proj.db_link_name);
    assert_db_link_exists(l_link);

    -- Build fast lookup maps of currently staged Customers & Sites
    for r in (
      select stg_cust_id, src_cust_account_id, tgt_account_number, include_yn, scope_class
        from xxcr_stg_customers
       where project_id = p_project_id
         and src_cust_account_id is not null
    ) loop
      l_cust_ids(l_cust_ids.count + 1) := r.src_cust_account_id;
      l_cust_map(to_char(r.src_cust_account_id))  := r.stg_cust_id;
      l_cust_inc(to_char(r.src_cust_account_id))  := r.include_yn;
      l_cust_acct(to_char(r.src_cust_account_id)) := r.tgt_account_number;
    end loop;

    if l_cust_ids.count = 0 then
      xxcr_ctx_pkg.end_system_update;
      return;
    end if;

    for r in (
      select stg_site_id, stg_cust_id, src_cust_acct_site_id, site_ref_code, include_yn
        from xxcr_stg_sites
       where project_id = p_project_id
         and src_cust_acct_site_id is not null
    ) loop
      l_site_ids(l_site_ids.count + 1) := r.src_cust_acct_site_id;
      l_site_map(to_char(r.src_cust_acct_site_id))  := r.stg_site_id;
      l_site_cust(to_char(r.src_cust_acct_site_id)) := r.stg_cust_id;
      l_site_ref(to_char(r.src_cust_acct_site_id))  := r.site_ref_code;
      l_site_inc(to_char(r.src_cust_acct_site_id))  := r.include_yn;
    end loop;

    -- =========================================================================
    -- STEP A (Tier 2 Item 9): Pull Sibling Secondary Site Uses (DELIVER_TO,
    --         SOLD_TO, INV, ACK, STMTS, DUN) on In-Scope Account Sites
    -- =========================================================================
    l_first := 1;
    while l_first <= l_site_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_site_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_site_ids(k))), to_char(l_site_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(su) */
               cas.cust_account_id,
               ca.account_number,
               cas.cust_acct_site_id,
               su.site_use_id,
               su.site_use_code,
               su.location as location_code,
               su.primary_flag,
               case when hps_bt.party_site_id is not null then su.bill_to_site_use_id end as bill_to_site_use_id,
               case when hps_bt.party_site_id is not null then su_bt.location end as bill_to_location_code,
               su.payment_term_id,
               rt.name as payment_term_name,
               su.tax_code,
               su.tax_reference,
               su.ship_via,
               su.gsa_indicator
          from apps.hz_cust_site_uses_all@#LINK# su
          join apps.hz_cust_acct_sites_all@#LINK# cas on cas.cust_acct_site_id = su.cust_acct_site_id and cas.status = 'A'
          join apps.hz_party_sites@#LINK# hps on hps.party_site_id = cas.party_site_id and hps.status = 'A'
          join apps.hz_cust_accounts@#LINK# ca on ca.cust_account_id = cas.cust_account_id and ca.status = 'A'
          join apps.hz_parties@#LINK# hp on hp.party_id = ca.party_id and hp.status = 'A'
          left join apps.hz_cust_site_uses_all@#LINK# su_bt on su_bt.site_use_id = su.bill_to_site_use_id and su_bt.status = 'A'
          left join apps.hz_cust_acct_sites_all@#LINK# cas_bt on cas_bt.cust_acct_site_id = su_bt.cust_acct_site_id and cas_bt.status = 'A'
          left join apps.hz_party_sites@#LINK# hps_bt on hps_bt.party_site_id = cas_bt.party_site_id and hps_bt.status = 'A'
          left join apps.ra_terms_tl@#LINK# rt on rt.term_id = su.payment_term_id and rt.language = 'US'
         where su.cust_acct_site_id in (#IDS#)
           and su.status = 'A'
           and su.site_use_code in (
                 'STMTS','DUN','LEGAL','SOLD_TO','DELIVER_TO','DRAWEE',
                 'INV','ACK','BOL','LATE_CHARGE','SELF_SERVICE_USER','MARKET','INSTALL_AT'
               )
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_sib_su;
      for i in 1 .. l_sib_su.count loop
        declare
          l_skey varchar2(40) := to_char(l_sib_su(i).cust_acct_site_id);
          l_ckey varchar2(40) := to_char(l_sib_su(i).cust_account_id);
          l_cnt  pls_integer;
        begin
          if l_site_map.exists(l_skey) and l_cust_map.exists(l_ckey) then
            select count(*) into l_cnt
              from xxcr_stg_site_uses
             where project_id = p_project_id
               and src_site_use_id = l_sib_su(i).site_use_id;
            if l_cnt = 0 then
              insert into xxcr_stg_site_uses (
                project_id, load_wave_no, stg_cust_id, stg_site_id, include_yn, excluded_reason, auto_excluded_by, scope_class, site_ref_code,
                src_account_number, src_site_use_id, src_site_use_code, src_location_code,
                src_primary_flag, src_bill_to_site_use_id, src_bill_to_location_code,
                src_payment_term_id, src_payment_term_name, src_tax_code, src_tax_reference,
                src_ship_via, src_gsa_indicator,
                tgt_account_number, tgt_site_use_code, tgt_location_code, tgt_primary_flag,
                tgt_bill_to_location_code, tgt_payment_term_name, tgt_tax_code, tgt_tax_reference,
                tgt_ship_via, tgt_gsa_indicator, val_status
              ) values (
                p_project_id, nvl(p_wave_no, 1), l_cust_map(l_ckey), l_site_map(l_skey),
                case when l_cust_inc(l_ckey) = 'N' or l_site_inc(l_skey) = 'N' then 'N' else 'Y' end,
                case when l_cust_inc(l_ckey) = 'N' or l_site_inc(l_skey) = 'N' then 'AUTO_CASCADE' else null end,
                case when l_cust_inc(l_ckey) = 'N' then 'ACCOUNT' when l_site_inc(l_skey) = 'N' then 'SITE' else null end,
                'AERIALS_ONLY', l_site_ref(l_skey),
                l_sib_su(i).account_number, l_sib_su(i).site_use_id, l_sib_su(i).site_use_code,
                l_sib_su(i).location_code, nvl(l_sib_su(i).primary_flag, 'N'),
                l_sib_su(i).bill_to_site_use_id, l_sib_su(i).bill_to_location_code,
                l_sib_su(i).payment_term_id, l_sib_su(i).payment_term_name,
                l_sib_su(i).tax_code, l_sib_su(i).tax_reference,
                l_sib_su(i).ship_via, l_sib_su(i).gsa_indicator,
                l_cust_acct(l_ckey), l_sib_su(i).site_use_code, l_sib_su(i).location_code,
                nvl(l_sib_su(i).primary_flag, 'N'), l_sib_su(i).bill_to_location_code,
                l_sib_su(i).payment_term_name, l_sib_su(i).tax_code, l_sib_su(i).tax_reference,
                l_sib_su(i).ship_via, l_sib_su(i).gsa_indicator, 'VALID'
              );
            end if;
          end if;
        end;
      end loop;
      l_first := l_last + 1;
    end loop;

    -- Refresh Site-Use & Contact Role maps (including any newly added sibling site uses)
    for r in (
      select stg_site_use_id, src_site_use_id, site_ref_code, tgt_location_code, include_yn
        from xxcr_stg_site_uses
       where project_id = p_project_id
         and src_site_use_id is not null
    ) loop
      l_su_ids(l_su_ids.count + 1) := r.src_site_use_id;
      l_su_map(to_char(r.src_site_use_id)) := r.stg_site_use_id;
      l_su_ref(to_char(r.src_site_use_id)) := r.site_ref_code;
      l_su_loc(to_char(r.src_site_use_id)) := r.tgt_location_code;
      l_su_inc(to_char(r.src_site_use_id)) := r.include_yn;
    end loop;

    for r in (
      select stg_contact_id, src_cust_account_role_id
        from xxcr_stg_contacts
       where project_id = p_project_id
         and src_cust_account_role_id is not null
    ) loop
      l_role_ids(l_role_ids.count + 1) := r.src_cust_account_role_id;
      l_role_map(to_char(r.src_cust_account_role_id)) := r.stg_contact_id;
    end loop;

    -- =========================================================================
    -- STEP B (Tier 1 Item 2): Account-Site Custom DFFs (RA_ADDRESSES_HZ)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_site_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_site_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_site_ids(k))), to_char(l_site_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(cas) */
               cas.cust_acct_site_id,
               cas.attribute_category,
               substr(trim(cas.attribute20), 1, 15),
               substr(trim(cas.attribute11), 1, 30),
               substr(trim(cas.attribute12), 1, 150),
               substr(trim(cas.attribute1),  1, 150),
               substr(trim(cas.attribute7),  1, 150),
               substr(trim(cas.attribute8),  1, 150),
               substr(trim(cas.attribute9),  1, 150),
               substr(trim(cas.attribute10), 1, 150)
          from apps.hz_cust_acct_sites_all@#LINK# cas
         where cas.cust_acct_site_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_site_dff;
      forall i in 1 .. l_site_dff.count
        update xxcr_stg_sites
           set src_dff_context      = l_site_dff(i).dff_context,
               src_sales_currency   = l_site_dff(i).sales_currency,
               src_rps_hold_flag    = l_site_dff(i).rps_hold_flag,
               src_third_party_name = l_site_dff(i).third_party_name,
               src_pricing_cust_cat = l_site_dff(i).pricing_cust_cat,
               src_vertex_geocode   = l_site_dff(i).vertex_geocode,
               src_ups_acct_num     = l_site_dff(i).ups_acct_num,
               src_fedex_acct_num   = l_site_dff(i).fedex_acct_num,
               src_frt_pay_term     = l_site_dff(i).frt_pay_term,
               tgt_dff_context      = coalesce(tgt_dff_context,      l_site_dff(i).dff_context),
               tgt_sales_currency   = coalesce(tgt_sales_currency,   l_site_dff(i).sales_currency),
               tgt_rps_hold_flag    = coalesce(tgt_rps_hold_flag,    l_site_dff(i).rps_hold_flag),
               tgt_third_party_name = coalesce(tgt_third_party_name, l_site_dff(i).third_party_name),
               tgt_pricing_cust_cat = coalesce(tgt_pricing_cust_cat, l_site_dff(i).pricing_cust_cat),
               tgt_vertex_geocode   = coalesce(tgt_vertex_geocode,   l_site_dff(i).vertex_geocode),
               tgt_ups_acct_num     = coalesce(tgt_ups_acct_num,     l_site_dff(i).ups_acct_num),
               tgt_fedex_acct_num   = coalesce(tgt_fedex_acct_num,   l_site_dff(i).fedex_acct_num),
               tgt_frt_pay_term     = coalesce(tgt_frt_pay_term,     l_site_dff(i).frt_pay_term)
         where project_id = p_project_id
           and src_cust_acct_site_id = l_site_dff(i).cust_acct_site_id
           and (p_wave_no is null or load_wave_no = p_wave_no);

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP C (Tier 1 Items 1 & 3 + Tier 2 Items 6 & 9): Site-Use Custom DFFs
    --         (AWP - GENIE), TAX_REFERENCE, SHIP_VIA, GSA & Bill-To Controls
    -- =========================================================================
    l_first := 1;
    while l_first <= l_su_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_su_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_su_ids(k))), to_char(l_su_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(su) */
               su.site_use_id,
               substr(trim(su.tax_reference), 1, 60),
               su.attribute_category,
               substr(trim(su.attribute10), 1, 150),
               substr(trim(su.attribute11), 1, 150),
               substr(trim(su.attribute2),  1, 150),
               substr(trim(su.attribute19), 1, 150),
               substr(trim(su.attribute20), 1, 150),
               substr(trim(su.ship_via),    1, 30),
               substr(trim(su.gsa_indicator), 1, 1),
               cp.send_statements,
               substr(sc.name, 1, 60),
               cp.discount_terms,
               cp.override_terms,
               cp.dunning_letters,
               substr(dl.name, 1, 60),
               substr(ah.hierarchy_name, 1, 60),
               substr(gr.name, 1, 60),
               cp.credit_rating,
               cp.risk_code,
               cp.tolerance
          from apps.hz_cust_site_uses_all@#LINK# su
          left join apps.hz_customer_profiles@#LINK# cp
            on cp.site_use_id = su.site_use_id and cp.status = 'A'
          left join apps.ar_statement_cycles@#LINK# sc
            on sc.statement_cycle_id = cp.statement_cycle_id
          left join apps.ar_dunning_letter_sets@#LINK# dl
            on dl.dunning_letter_set_id = cp.dunning_letter_set_id
          left join apps.ar_autocash_hierarchies@#LINK# ah
            on ah.autocash_hierarchy_id = cp.autocash_hierarchy_id
          left join apps.ra_grouping_rules@#LINK# gr
            on gr.grouping_rule_id = cp.grouping_rule_id
         where su.site_use_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_su_ext;
      forall i in 1 .. l_su_ext.count
        update xxcr_stg_site_uses
           set src_tax_reference        = l_su_ext(i).tax_reference,
               src_dff_context          = l_su_ext(i).dff_context,
               src_awp_genie_rep        = l_su_ext(i).awp_genie_rep,
               src_awp_util_rep         = l_su_ext(i).awp_util_rep,
               src_eu_vat_val           = l_su_ext(i).eu_vat_val,
               src_legacy_cust_num      = l_su_ext(i).legacy_cust_num,
               src_repository_id        = l_su_ext(i).repository_id,
               src_ship_via             = l_su_ext(i).ship_via,
               src_gsa_indicator        = l_su_ext(i).gsa_indicator,
               src_send_statements      = l_su_ext(i).send_statements,
               src_statement_cycle_name = l_su_ext(i).statement_cycle_name,
               src_discount_terms       = l_su_ext(i).discount_terms,
               src_override_terms       = l_su_ext(i).override_terms,
               src_dunning_letters      = l_su_ext(i).dunning_letters,
               src_dunning_letter_set   = l_su_ext(i).dunning_letter_set,
               src_autocash_rule_name   = l_su_ext(i).autocash_rule_name,
               src_grouping_rule_name   = l_su_ext(i).grouping_rule_name,
               src_credit_rating        = l_su_ext(i).credit_rating,
               src_risk_code            = l_su_ext(i).risk_code,
               src_tolerance            = l_su_ext(i).tolerance,
               tgt_tax_reference        = coalesce(tgt_tax_reference,        l_su_ext(i).tax_reference),
               tgt_dff_context          = coalesce(tgt_dff_context,          l_su_ext(i).dff_context),
               tgt_awp_genie_rep        = coalesce(tgt_awp_genie_rep,        l_su_ext(i).awp_genie_rep),
               tgt_awp_util_rep         = coalesce(tgt_awp_util_rep,         l_su_ext(i).awp_util_rep),
               tgt_eu_vat_val           = coalesce(tgt_eu_vat_val,           l_su_ext(i).eu_vat_val),
               tgt_legacy_cust_num      = coalesce(tgt_legacy_cust_num,      l_su_ext(i).legacy_cust_num),
               tgt_repository_id        = coalesce(tgt_repository_id,        l_su_ext(i).repository_id),
               tgt_ship_via             = coalesce(tgt_ship_via,             l_su_ext(i).ship_via),
               tgt_gsa_indicator        = coalesce(tgt_gsa_indicator,        l_su_ext(i).gsa_indicator),
               tgt_send_statements      = coalesce(tgt_send_statements,      l_su_ext(i).send_statements),
               tgt_statement_cycle_name = coalesce(tgt_statement_cycle_name, l_su_ext(i).statement_cycle_name),
               tgt_discount_terms       = coalesce(tgt_discount_terms,       l_su_ext(i).discount_terms),
               tgt_override_terms       = coalesce(tgt_override_terms,       l_su_ext(i).override_terms),
               tgt_dunning_letters      = coalesce(tgt_dunning_letters,      l_su_ext(i).dunning_letters),
               tgt_dunning_letter_set   = coalesce(tgt_dunning_letter_set,   l_su_ext(i).dunning_letter_set),
               tgt_autocash_rule_name   = coalesce(tgt_autocash_rule_name,   l_su_ext(i).autocash_rule_name),
               tgt_grouping_rule_name   = coalesce(tgt_grouping_rule_name,   l_su_ext(i).grouping_rule_name),
               tgt_credit_rating        = coalesce(tgt_credit_rating,        l_su_ext(i).credit_rating),
               tgt_risk_code            = coalesce(tgt_risk_code,            l_su_ext(i).risk_code),
               tgt_tolerance            = coalesce(tgt_tolerance,            l_su_ext(i).tolerance)
         where project_id = p_project_id
           and src_site_use_id = l_su_ext(i).site_use_id
           and (p_wave_no is null or load_wave_no = p_wave_no);

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP D (Tier 1 Item 4): Multi-Currency Credit Limits -> XXCR_STG_PROFILE_AMTS
    -- =========================================================================
    l_first := 1;
    while l_first <= l_su_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_su_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_su_ids(k))), to_char(l_su_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(cp) */
               cpa.cust_acct_profile_amt_id,
               cp.cust_account_profile_id,
               cp.cust_account_id,
               cp.site_use_id,
               cpa.currency_code,
               cpa.overall_credit_limit,
               cpa.trx_credit_limit,
               cpa.exchange_rate_type,
               cpa.min_statement_amount,
               cpa.min_dunning_amount
          from apps.hz_customer_profiles@#LINK# cp
          join apps.hz_cust_profile_amts@#LINK# cpa
            on cpa.cust_account_profile_id = cp.cust_account_profile_id
          join apps.hz_cust_site_uses_all@#LINK# su
            on su.site_use_id = cp.site_use_id
         where cp.site_use_id in (#IDS#)
           and cp.status = 'A'
           and su.site_use_code = 'BILL_TO'
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_prof_amt;
      for i in 1 .. l_prof_amt.count loop
        declare
          l_ukey varchar2(40) := to_char(l_prof_amt(i).site_use_id);
          l_ckey varchar2(40) := to_char(l_prof_amt(i).cust_account_id);
          l_cnt  pls_integer;
        begin
          if l_su_map.exists(l_ukey) and l_cust_map.exists(l_ckey) then
            select count(*) into l_cnt
              from xxcr_stg_profile_amts
             where project_id = p_project_id
               and stg_site_use_id = l_su_map(l_ukey)
               and src_currency_code = l_prof_amt(i).currency_code;
            if l_cnt = 0 then
              insert into xxcr_stg_profile_amts (
                project_id, stg_cust_id, stg_site_use_id, include_yn, excluded_reason, auto_excluded_by, profile_level, site_ref_code,
                src_cust_acct_prof_amt_id, src_cust_acct_profile_id, src_account_number,
                src_site_use_id, src_location_code, src_currency_code,
                src_overall_credit_limit, src_trx_credit_limit, src_exchange_rate_type,
                src_min_stmt_amt, src_min_dunning_amt,
                tgt_account_number, tgt_location_code, tgt_currency_code,
                tgt_overall_credit_limit, tgt_trx_credit_limit, tgt_exchange_rate_type,
                tgt_min_stmt_amt, tgt_min_dunning_amt
              ) values (
                p_project_id, l_cust_map(l_ckey), l_su_map(l_ukey), l_su_inc(l_ukey),
                case when l_su_inc(l_ukey) = 'N' then 'AUTO_CASCADE' else null end,
                case when l_su_inc(l_ukey) = 'N' then case when l_cust_inc(l_ckey) = 'N' then 'ACCOUNT' else 'SITE_USE' end else null end,
                'SITE_USE', l_su_ref(l_ukey),
                l_prof_amt(i).cust_acct_prof_amt_id, l_prof_amt(i).cust_acct_profile_id, l_cust_acct(l_ckey),
                l_prof_amt(i).site_use_id, l_su_loc(l_ukey), l_prof_amt(i).currency_code,
                l_prof_amt(i).overall_credit_limit, l_prof_amt(i).trx_credit_limit, l_prof_amt(i).exchange_rate_type,
                l_prof_amt(i).min_stmt_amt, l_prof_amt(i).min_dunning_amt,
                l_cust_acct(l_ckey), l_su_loc(l_ukey), l_prof_amt(i).currency_code,
                l_prof_amt(i).overall_credit_limit, l_prof_amt(i).trx_credit_limit, l_prof_amt(i).exchange_rate_type,
                l_prof_amt(i).min_stmt_amt, l_prof_amt(i).min_dunning_amt
              );
            end if;
          end if;
        end;
      end loop;
      l_first := l_last + 1;
    end loop;

    -- Stamp readable Multi-Currency Summary onto BILL_TO rows in XXCR_STG_SITE_USES
    update xxcr_stg_site_uses su
       set su.multi_curr_summary = (
             select substr(listagg(pa.tgt_currency_code || ': ' || nvl(to_char(pa.tgt_overall_credit_limit, 'FM999G999G990'), 'Unlim'), ' | '
                      on overflow truncate '...' without count)
                      within group (order by pa.tgt_currency_code), 1, 240)
               from xxcr_stg_profile_amts pa
              where pa.stg_site_use_id = su.stg_site_use_id
                and pa.include_yn = 'Y'
           )
     where su.project_id = p_project_id;

    -- =========================================================================
    -- STEP E (Tier 1 Item 5): OU-Striped Account Relationships -> XXCR_STG_ACCT_RELATES
    -- =========================================================================
    l_first := 1;
    while l_first <= l_cust_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_cust_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_cust_ids(k))), to_char(l_cust_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(rel) */
               rel.cust_account_id,
               ca1.account_number,
               hp1.party_name,
               rel.related_cust_account_id,
               ca2.account_number,
               hp2.party_name,
               rel.relationship_type,
               nvl(rel.bill_to_flag, 'N'),
               nvl(rel.ship_to_flag, 'N'),
               nvl(rel.customer_reciprocal_flag, 'N'),
               substr(rel.comments, 1, 240)
          from apps.hz_cust_acct_relate_all@#LINK# rel
          join apps.hz_cust_accounts@#LINK# ca1 on ca1.cust_account_id = rel.cust_account_id
          join apps.hz_parties@#LINK# hp1 on hp1.party_id = ca1.party_id
          join apps.hz_cust_accounts@#LINK# ca2 on ca2.cust_account_id = rel.related_cust_account_id
          join apps.hz_parties@#LINK# hp2 on hp2.party_id = ca2.party_id
         where rel.org_id = :org_id
           and rel.status = 'A'
           and ca1.status = 'A'
           and hp1.status = 'A'
           and ca2.status = 'A'
           and hp2.status = 'A'
           and rel.cust_account_id in (#IDS#)
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_rel using l_proj.src_org_id;
      for i in 1 .. l_rel.count loop
        declare
          l_ckey        varchar2(40) := to_char(l_rel(i).cust_account_id);
          l_rkey        varchar2(40) := to_char(l_rel(i).related_cust_acct_id);
          l_rel_stg_id  number       := null;
          l_rel_tgt_num varchar2(30) := l_rel(i).related_account_num;
          l_both_yn     varchar2(1)  := 'N';
          l_rel_inc     varchar2(1)  := 'Y';
          l_cnt         pls_integer;
        begin
          if l_cust_map.exists(l_ckey) then
            if l_cust_map.exists(l_rkey) then
              l_rel_stg_id  := l_cust_map(l_rkey);
              l_rel_tgt_num := l_cust_acct(l_rkey);
              l_both_yn     := 'Y';
            end if;
            l_rel_inc := case
              when l_cust_inc(l_ckey) = 'N'
                or (l_both_yn = 'Y' and l_cust_inc(l_rkey) = 'N')
              then 'N'
              else 'Y'
            end;
            select count(*) into l_cnt
              from xxcr_stg_acct_relates
             where project_id = p_project_id
               and src_cust_account_id = l_rel(i).cust_account_id
               and src_related_cust_acct_id = l_rel(i).related_cust_acct_id;
            if l_cnt = 0 then
              insert into xxcr_stg_acct_relates (
                project_id, stg_cust_id, related_stg_cust_id, include_yn, excluded_reason, auto_excluded_by,
                src_cust_account_id, src_account_number, src_party_name,
                src_related_cust_acct_id, src_related_account_num, src_related_party_name,
                src_relationship_type, src_bill_to_flag, src_ship_to_flag, src_reciprocal_flag, src_comments,
                tgt_account_number, tgt_related_account_num, tgt_relationship_type,
                tgt_bill_to_flag, tgt_ship_to_flag, tgt_reciprocal_flag, tgt_comments,
                both_in_scope_yn
              ) values (
                p_project_id, l_cust_map(l_ckey), l_rel_stg_id, l_rel_inc,
                case when l_rel_inc = 'N' then 'AUTO_CASCADE' else null end,
                case when l_rel_inc = 'N' then 'ACCOUNT' else null end,
                l_rel(i).cust_account_id, l_rel(i).account_number, l_rel(i).party_name,
                l_rel(i).related_cust_acct_id, l_rel(i).related_account_num, l_rel(i).related_party_name,
                l_rel(i).relationship_type, l_rel(i).bill_to_flag, l_rel(i).ship_to_flag,
                l_rel(i).reciprocal_flag, l_rel(i).comments,
                l_cust_acct(l_ckey), l_rel_tgt_num,
                l_rel(i).relationship_type, l_rel(i).bill_to_flag, l_rel(i).ship_to_flag,
                l_rel(i).reciprocal_flag, l_rel(i).comments,
                l_both_yn
              );
            elsif l_both_yn = 'Y' then
              update xxcr_stg_acct_relates
                 set related_stg_cust_id = l_rel_stg_id,
                     both_in_scope_yn    = 'Y',
                     include_yn          = case when include_yn = 'Y' and l_rel_inc = 'N' then 'N' else include_yn end,
                     excluded_reason     = case when include_yn = 'Y' and l_rel_inc = 'N' then 'AUTO_CASCADE' else excluded_reason end,
                     auto_excluded_by    = case when include_yn = 'Y' and l_rel_inc = 'N' then 'ACCOUNT' else auto_excluded_by end
               where project_id = p_project_id
                 and src_cust_account_id = l_rel(i).cust_account_id
                 and src_related_cust_acct_id = l_rel(i).related_cust_acct_id
                 and both_in_scope_yn = 'N';
            end if;
          end if;
        end;
      end loop;
      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP F (Tier 2 Item 7): OU-Striped Payment Instruments & Receipt Methods
    -- =========================================================================
    l_first := 1;
    while l_first <= l_cust_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_cust_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_cust_ids(k))), to_char(l_cust_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(iby) */
               'IBY_INSTRUMENT' as assignment_source,
                'SITE_USE' as assignment_level,
               iby.cust_account_id,
               iby.acct_site_use_id as site_use_id,
               piu.instrument_type,
               piu.instrument_id,
               substr(
                 case
                   when piu.instrument_type = 'BANKACCOUNT' then
                     'Bank: ' || coalesce(eba.masked_iban, eba.masked_bank_account_num, 'ID#' || piu.instrument_id)
                   when piu.instrument_type = 'CREDITCARD' then
                     nvl(cc.card_issuer_code, 'Card') || ': ' || nvl(cc.masked_cc_number, 'ID#' || piu.instrument_id)
                   else
                     piu.instrument_type || ' #' || piu.instrument_id
                 end, 1, 240
               ) as masked_display,
               eba.currency_code,
               case when piu.order_of_preference = 1 then 'Y' else 'N' end as primary_flag,
               piu.order_of_preference,
               cast(null as varchar2(100)) as receipt_method_nm
          from apps.iby_external_payers_all@#LINK# iby
          join apps.iby_pmt_instr_uses_all@#LINK# piu
            on piu.ext_pmt_party_id = iby.ext_payer_id
          left join apps.iby_ext_bank_accounts@#LINK# eba
            on eba.ext_bank_account_id = piu.instrument_id and piu.instrument_type = 'BANKACCOUNT'
          left join apps.iby_creditcard@#LINK# cc
            on cc.instrid = piu.instrument_id and piu.instrument_type = 'CREDITCARD'
         where iby.org_id = :org_id
           and iby.cust_account_id in (#IDS#)
           and iby.acct_site_use_id is not null
           and iby.org_type = 'OPERATING_UNIT'
           and iby.payment_function = 'CUSTOMER_PAYMENT'
           and piu.payment_flow = 'FUNDS_CAPTURE'
           and trunc(sysdate) between piu.start_date and nvl(piu.end_date, trunc(sysdate))
        union all
        select /*+ driving_site(rm) */
               'AR_RECEIPT_METHOD',
                'SITE_USE',
               rm.customer_id,
               rm.site_use_id,
               'RECEIPT_METHOD',
               rm.receipt_method_id,
               substr('Receipt Method: ' || arm.name, 1, 240),
               null,
               nvl(rm.primary_flag, 'N'),
               null,
               substr(arm.name, 1, 100)
          from apps.ra_cust_receipt_methods@#LINK# rm
          join apps.ar_receipt_methods@#LINK# arm on arm.receipt_method_id = rm.receipt_method_id
         where rm.customer_id in (#IDS#)
           and rm.site_use_id is not null
           and exists (
             select 1 from apps.hz_cust_site_uses_all@#LINK# su
              where su.site_use_id = rm.site_use_id
                and su.site_use_code = 'BILL_TO'
           )
           and trunc(sysdate) between rm.start_date and nvl(rm.end_date, trunc(sysdate))
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_pmt using l_proj.src_org_id;
      for i in 1 .. l_pmt.count loop
        declare
          l_ckey   varchar2(40) := to_char(l_pmt(i).cust_account_id);
          l_ukey   varchar2(40) := to_char(l_pmt(i).site_use_id);
          l_stg_su number       := null;
          l_sref   varchar2(60) := null;
          l_loc    varchar2(40) := null;
          l_inc    varchar2(1)  := 'Y';
          l_cnt    pls_integer;
        begin
          if l_cust_map.exists(l_ckey) then
            if l_pmt(i).site_use_id is not null then
              if l_su_map.exists(l_ukey) then
                l_stg_su := l_su_map(l_ukey);
                l_sref   := l_su_ref(l_ukey);
                l_loc    := l_su_loc(l_ukey);
                l_inc    := l_su_inc(l_ukey);
              else
                goto skip_pmt_row; -- Site use belongs to a different OU or out-of-scope site
              end if;
            else
              l_inc := l_cust_inc(l_ckey);
            end if;

             select count(*) into l_cnt
               from xxcr_stg_payment_instr pm
              where pm.project_id = p_project_id
                and pm.stg_cust_id = l_cust_map(l_ckey)
                and nvl(pm.stg_site_use_id, -1) = nvl(l_stg_su, -1)
                and pm.assignment_source = l_pmt(i).assignment_source
                and pm.src_instrument_id = l_pmt(i).instrument_id
                and nvl(pm.instrument_type, '~') = nvl(l_pmt(i).instrument_type, '~')
                and rownum = 1;

            if l_cnt = 0 then
              insert into xxcr_stg_payment_instr (
                project_id, stg_cust_id, stg_site_use_id, include_yn, excluded_reason, auto_excluded_by,
                assignment_source, assignment_level, site_ref_code,
                src_cust_account_id, src_account_number, src_site_use_id, src_location_code,
                instrument_type, src_instrument_id, masked_account_or_method, currency_code,
                src_primary_flag, src_order_of_pref,
                tgt_account_number, tgt_location_code, tgt_primary_flag, tgt_order_of_pref, tgt_receipt_method_name
              ) values (
                p_project_id, l_cust_map(l_ckey), l_stg_su, l_inc,
                case when l_inc = 'N' then 'AUTO_CASCADE' else null end,
                case when l_inc = 'N' then case when l_cust_inc(l_ckey) = 'N' then 'ACCOUNT' else 'SITE_USE' end else null end,
                l_pmt(i).assignment_source, l_pmt(i).assignment_level, l_sref,
                l_pmt(i).cust_account_id, l_cust_acct(l_ckey), l_pmt(i).site_use_id, l_loc,
                l_pmt(i).instrument_type, l_pmt(i).instrument_id, l_pmt(i).masked_display, l_pmt(i).currency_code,
                l_pmt(i).primary_flag, l_pmt(i).order_of_pref,
                l_cust_acct(l_ckey), l_loc, l_pmt(i).primary_flag, l_pmt(i).order_of_pref, l_pmt(i).receipt_method_nm
              );
            end if;
          end if;
          <<skip_pmt_row>>
          null;
        end;
      end loop;
      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP G (Tier 2 Item 8): Contact MOBILE & FAX Numbers -> XXCR_STG_CONTACTS
    -- =========================================================================
    l_first := 1;
    while l_first <= l_role_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_role_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_role_ids(k))), to_char(l_role_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(car) */
               car.cust_account_role_id,
               substr(max(case when cp.phone_line_type = 'MOBILE' then
                 trim(nvl2(cp.phone_country_code, '+' || cp.phone_country_code || ' ', '') ||
                      nvl2(cp.phone_area_code, cp.phone_area_code || ' ', '') || cp.phone_number)
               end), 1, 60) as mobile_number,
               substr(max(case when cp.phone_line_type = 'FAX' then
                 trim(nvl2(cp.phone_country_code, '+' || cp.phone_country_code || ' ', '') ||
                      nvl2(cp.phone_area_code, cp.phone_area_code || ' ', '') || cp.phone_number)
               end), 1, 60) as fax_number
          from apps.hz_cust_account_roles@#LINK# car
          join apps.hz_contact_points@#LINK# cp
            on cp.owner_table_name = 'HZ_PARTIES'
           and cp.owner_table_id = car.party_id
           and cp.status = 'A'
           and cp.contact_point_type = 'PHONE'
           and cp.phone_line_type in ('MOBILE', 'FAX')
         where car.cust_account_role_id in (#IDS#)
         group by car.cust_account_role_id
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_cnt_ext;
      forall i in 1 .. l_cnt_ext.count
        update xxcr_stg_contacts
           set src_mobile_number = l_cnt_ext(i).mobile_number,
               src_fax_number    = l_cnt_ext(i).fax_number,
               tgt_mobile_number = coalesce(tgt_mobile_number, l_cnt_ext(i).mobile_number),
               tgt_fax_number    = coalesce(tgt_fax_number,    l_cnt_ext(i).fax_number)
         where project_id = p_project_id
           and src_cust_account_role_id = l_cnt_ext(i).cust_account_role_id
           and (p_wave_no is null or load_wave_no = p_wave_no);

      l_first := l_last + 1;
    end loop;

    -- =========================================================================
    -- STEP H: Contact Role Responsibilities (APPS.HZ_ROLE_RESPONSIBILITY)
    -- =========================================================================
    l_first := 1;
    while l_first <= l_role_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_role_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_role_ids(k))), to_char(l_role_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(rr) */
               cust_account_role_id,
               substr(
                 listagg(responsibility_type, ';') within group (order by decode(prim_flag, 'Y', 1, 2), responsibility_type),
                 1, 240
               ) as responsibilities
          from (
            select rr.cust_account_role_id,
                   rr.responsibility_type,
                   max(rr.primary_flag) as prim_flag
              from apps.hz_role_responsibility@#LINK# rr
             where rr.cust_account_role_id in (#IDS#)
             group by rr.cust_account_role_id, rr.responsibility_type
          )
         group by cust_account_role_id
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_cnt_resp;
      forall i in 1 .. l_cnt_resp.count
        update xxcr_stg_contacts xsc
           set src_responsibilities = l_cnt_resp(i).responsibilities,
               tgt_responsibilities = coalesce(xsc.tgt_responsibilities, l_cnt_resp(i).responsibilities)
         where xsc.project_id=p_project_id and
               xsc.src_cust_account_role_id=l_cnt_resp(i).cust_account_role_id and
               (p_wave_no is null or xsc.load_wave_no=p_wave_no);

      l_first := l_last + 1;
    end loop;
    xxcr_ctx_pkg.end_system_update;

    -- =========================================================================
    -- STEP I (D-03): Terex Party-Site Invoice/Statement Delivery Emails
    -- =========================================================================
    refresh_site_delivery_emails(p_project_id => p_project_id, p_wave_no => p_wave_no);
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end enrich_project_api_data;

  procedure refresh_contact_responsibilities(p_project_id in number) is
    l_batch_size constant pls_integer := 800;
    l_first      pls_integer;
    l_last       pls_integer;
    l_csv        clob;
    l_sql        clob;
    l_link varchar2(128);

    type t_num_arr is table of number index by pls_integer;
    l_role_ids t_num_arr;

    type r_cnt_resp is record (
      cust_account_role_id number,
      responsibilities      varchar2(240)
    );
    type t_cnt_resp_tab is table of r_cnt_resp;
    l_cnt_resp t_cnt_resp_tab;
  begin
    xxcr_ctx_pkg.begin_system_update;
    select p.db_link_name into l_link
      from xxcr_projects p
     where p.project_id = p_project_id;
    l_link := normalize_db_link(l_link);
    assert_db_link_exists(l_link);

    update xxcr_stg_contacts xsc
       set src_responsibilities = null,
           tgt_responsibilities = case
             when xsc.user_updated_at is null and xsc.tgt_responsibilities='BILL_TO;STMTS' then null
             else xsc.tgt_responsibilities
           end
     where xsc.project_id=p_project_id;

    select distinct xsc.src_cust_account_role_id
      bulk collect into l_role_ids
      from xxcr_stg_contacts xsc
     where xsc.project_id=p_project_id and
           xsc.src_cust_account_role_id is not null;

    l_first := 1;
    while l_first <= l_role_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_role_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_role_ids(k))), to_char(l_role_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(rr) */
               cust_account_role_id,
               substr(
                 listagg(responsibility_type, ';') within group (order by decode(prim_flag, 'Y', 1, 2), responsibility_type),
                 1, 240
               ) as responsibilities
          from (
            select rr.cust_account_role_id,
                   rr.responsibility_type,
                   max(rr.primary_flag) as prim_flag
              from apps.hz_role_responsibility@#LINK# rr
             where rr.cust_account_role_id in (#IDS#)
             group by rr.cust_account_role_id, rr.responsibility_type
          )
         group by cust_account_role_id
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_cnt_resp;
      forall i in 1 .. l_cnt_resp.count
        update xxcr_stg_contacts xsc
           set src_responsibilities = l_cnt_resp(i).responsibilities,
               tgt_responsibilities = case
                 when xsc.user_updated_at is null then l_cnt_resp(i).responsibilities
                 else xsc.tgt_responsibilities
               end
         where xsc.project_id=p_project_id and
               xsc.src_cust_account_role_id=l_cnt_resp(i).cust_account_role_id;

      l_first := l_last + 1;
    end loop;
    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end refresh_contact_responsibilities;

  procedure refresh_site_activity(p_project_id in number) is
    l_proj          xxcr_projects%rowtype;
    l_link varchar2(128);
    l_active_months number;
    l_cutoff_date   date;

    type r_su_act is record (
      site_use_id    number,
      open_ar_amt    number,
      trx_cnt_recent number,
      open_so_cnt    number,
      last_act_date  date
    );
    type t_su_act_tab is table of r_su_act;
    l_su_act        t_su_act_tab;
  begin
    xxcr_ctx_pkg.begin_system_update;
    select * into l_proj from xxcr_projects where project_id = p_project_id;
    l_link := normalize_db_link(l_proj.db_link_name);
    assert_db_link_exists(l_link);
    l_active_months := nvl(l_proj.filter_active_months, 36);
    l_cutoff_date   := add_months(trunc(sysdate), -l_active_months);

    update xxcr_stg_site_uses
       set src_open_ar_amt    = 0,
           src_trx_cnt_recent = 0,
           src_open_so_cnt    = 0,
           src_last_trx_date  = null
     where project_id = p_project_id;

    -- Single-pass remote aggregation on the project EBS link (/*+ driving_site(ps) */) for the Source OU (~1.5s total)
    execute immediate replace(q'~
    select /*+ driving_site(su) */
           act.site_use_id,
           nvl(act.open_ar_amt, 0) as open_ar_amt,
           nvl(act.trx_cnt_recent, 0) as trx_cnt_recent,
           nvl(act.open_so_cnt, 0) as open_so_cnt,
           act.last_act_date
      from (
        select su_id as site_use_id,
               round(sum(open_ar_amt), 2) as open_ar_amt,
               sum(trx_cnt) as trx_cnt_recent,
               sum(open_so_cnt) as open_so_cnt,
               max(last_dt) as last_act_date
          from (
            -- 1. Open AR Balances on BILL_TO Site Uses in Source Ledger Functional Currency
            select ps.customer_site_use_id as su_id,
                   sum(nvl(ps.acctd_amount_due_remaining, ps.amount_due_remaining)) as open_ar_amt,
                   0 as trx_cnt,
                   0 as open_so_cnt,
                   max(ps.trx_date) as last_dt
              from apps.ar_payment_schedules_all@#LINK# ps
             where ps.status = 'OP'
               and ps.org_id = :src_org_id
               and ps.customer_site_use_id is not null
               and nvl(ps.acctd_amount_due_remaining, ps.amount_due_remaining) <> 0
             group by ps.customer_site_use_id
            union all
            -- 2. Recent AR Invoices (36m) across BILL_TO and SHIP_TO Site Uses
            select decode(g.n, 1, trx.bill_to_site_use_id, trx.ship_to_site_use_id) as su_id,
                   0 as open_ar_amt,
                   count(distinct trx.customer_trx_id) as trx_cnt,
                   0 as open_so_cnt,
                   max(trx.trx_date) as last_dt
              from apps.ra_customer_trx_all@#LINK# trx,
                   (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
             where trx.org_id = :src_org_id
               and trx.trx_date >= :cutoff_dt
               and decode(g.n, 1, trx.bill_to_site_use_id, trx.ship_to_site_use_id) is not null
             group by decode(g.n, 1, trx.bill_to_site_use_id, trx.ship_to_site_use_id)
            union all
            -- 3. Open Sales Order Lines across INVOICE_TO and SHIP_TO Site Uses
            select decode(g.n, 1, l.invoice_to_org_id, l.ship_to_org_id) as su_id,
                   0 as open_ar_amt,
                   0 as trx_cnt,
                   count(distinct l.line_id) as open_so_cnt,
                   max(trunc(l.creation_date)) as last_dt
              from apps.oe_order_lines_all@#LINK# l,
                   (select 1 as n from sys.dual@#LINK# union all select 2 from sys.dual@#LINK#) g
             where l.org_id = :src_org_id
               and l.open_flag = 'Y'
               and nvl(l.cancelled_flag, 'N') = 'N'
               and decode(g.n, 1, l.invoice_to_org_id, l.ship_to_org_id) is not null
             group by decode(g.n, 1, l.invoice_to_org_id, l.ship_to_org_id)
          )
         group by su_id
      ) act
      join apps.hz_cust_site_uses_all@#LINK# su
        on su.site_use_id = act.site_use_id
       and su.org_id = :src_org_id
    ~', '@#LINK#', '@' || lower(l_link))
      bulk collect into l_su_act
      using l_proj.src_org_id, l_proj.src_org_id, l_cutoff_date, l_proj.src_org_id,
            l_proj.src_org_id;

    forall i in 1 .. l_su_act.count
      update xxcr_stg_site_uses
         set src_open_ar_amt    = l_su_act(i).open_ar_amt,
             src_trx_cnt_recent = l_su_act(i).trx_cnt_recent,
             src_open_so_cnt    = l_su_act(i).open_so_cnt,
             src_last_trx_date  = l_su_act(i).last_act_date
       where project_id = p_project_id
         and src_site_use_id = l_su_act(i).site_use_id;

    -- Roll up Site-Use Open AR, 36m Trx Count, Open SO Count, and Latest Activity Date onto Parent Sites
    merge into xxcr_stg_sites s
    using (
      select stg_site_id,
             round(sum(nvl(src_open_ar_amt, 0)), 2) as site_open_ar,
             sum(nvl(src_trx_cnt_recent, 0)) as site_trx_cnt,
             sum(nvl(src_open_so_cnt, 0)) as site_so_cnt,
             max(src_last_trx_date) as site_last_dt
        from xxcr_stg_site_uses
       where project_id = p_project_id
       group by stg_site_id
    ) su_tot
       on (s.stg_site_id = su_tot.stg_site_id)
     when matched then update
       set s.src_open_ar_amt    = su_tot.site_open_ar,
           s.src_trx_cnt_recent = su_tot.site_trx_cnt,
           s.src_open_so_cnt    = su_tot.site_so_cnt,
           s.src_last_trx_date  = su_tot.site_last_dt
     where s.project_id = p_project_id;

    update xxcr_stg_sites
       set src_open_ar_amt    = nvl(src_open_ar_amt, 0),
           src_trx_cnt_recent = nvl(src_trx_cnt_recent, 0),
           src_open_so_cnt    = nvl(src_open_so_cnt, 0)
     where project_id = p_project_id
       and src_open_ar_amt is null;

    -- Refresh Customer-level Functional-Currency Open AR so existing projects update without full re-extract
    declare
      type r_cust_ar is record (
        cust_account_id number,
        open_ar_amt     number
      );
      type t_cust_ar_tab is table of r_cust_ar;
      l_cust_ar t_cust_ar_tab;
    begin
      update xxcr_stg_customers
         set src_open_ar_amt = 0
       where project_id = p_project_id;

      execute immediate replace(q'~
        select /*+ driving_site(ps) */
               ps.customer_id as cust_account_id,
               round(sum(nvl(ps.acctd_amount_due_remaining, ps.amount_due_remaining)), 2) as open_ar_amt
          from apps.ar_payment_schedules_all@#LINK# ps
         where ps.status = 'OP'
           and ps.org_id = :src_org_id
           and ps.customer_id is not null
           and nvl(ps.acctd_amount_due_remaining, ps.amount_due_remaining) <> 0
         group by ps.customer_id
      ~', '@#LINK#', '@' || lower(l_link))
        bulk collect into l_cust_ar
        using l_proj.src_org_id;

      forall i in 1 .. l_cust_ar.count
        update xxcr_stg_customers
           set src_open_ar_amt = l_cust_ar(i).open_ar_amt
         where project_id = p_project_id
           and src_cust_account_id = l_cust_ar(i).cust_account_id;
    end;

    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end refresh_site_activity;

  procedure refresh_site_delivery_emails(
    p_project_id  in number,
    p_wave_no     in number default null,
    p_stg_site_id in number default null
  ) is
    l_batch_size constant pls_integer := 800;
    l_first      pls_integer;
    l_last       pls_integer;
    l_csv        clob;
    l_sql        clob;
    l_link       varchar2(128);
    l_began      boolean := false;

    type t_num_arr is table of number index by pls_integer;
    l_ps_ids t_num_arr;

    type r_site_email is record (
      party_site_id   number,
      invoice_email   varchar2(1000),
      statement_email varchar2(1000),
      excel_stmt_mail varchar2(1000)
    );
    type t_site_email_tab is table of r_site_email;
    l_emails t_site_email_tab;
  begin
    xxcr_ctx_pkg.begin_system_update;
    l_began := true;

    select p.db_link_name
      into l_link
      from xxcr_projects p
     where p.project_id = p_project_id;
    l_link := normalize_db_link(l_link);
    assert_db_link_exists(l_link);

    update xxcr_stg_sites s
       set s.src_invoice_email    = null,
           s.src_statement_email  = null,
           s.src_excel_stmt_email = null
     where s.project_id = p_project_id
       and (p_wave_no is null or s.load_wave_no = p_wave_no)
       and (p_stg_site_id is null or s.stg_site_id = p_stg_site_id);

    select distinct coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id)
      bulk collect into l_ps_ids
      from xxcr_stg_sites s
     where s.project_id = p_project_id
       and (p_wave_no is null or s.load_wave_no = p_wave_no)
       and (p_stg_site_id is null or s.stg_site_id = p_stg_site_id)
       and coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is not null;

    l_first := 1;
    while l_first <= l_ps_ids.count loop
      l_last := least(l_first + l_batch_size - 1, l_ps_ids.count);
      dbms_lob.createtemporary(l_csv, true);
      for k in l_first .. l_last loop
        if k > l_first then dbms_lob.writeappend(l_csv, 1, ','); end if;
        dbms_lob.writeappend(l_csv, length(to_char(l_ps_ids(k))), to_char(l_ps_ids(k)));
      end loop;

      l_sql := replace(replace(to_clob(q'~
        select /*+ driving_site(e) */
               e.owner_table_id as party_site_id,
               substr(
                 listagg(case when e.contact_point_purpose = 'TX-CUS-INV' then e.email_addr end, '; ' on overflow truncate '...' without count)
                   within group (order by e.email_addr),
                 1, 1000
               ) as invoice_email,
               substr(
                 listagg(case when e.contact_point_purpose = 'TX-CUS-STM' then e.email_addr end, '; ' on overflow truncate '...' without count)
                   within group (order by e.email_addr),
                 1, 1000
               ) as statement_email,
               substr(
                 listagg(case when e.contact_point_purpose = 'TX-EXL-STMT' then e.email_addr end, '; ' on overflow truncate '...' without count)
                   within group (order by e.email_addr),
                 1, 1000
               ) as excel_stmt_mail
          from (
            select cp.owner_table_id,
                   upper(trim(cp.contact_point_purpose)) as contact_point_purpose,
                   lower(trim(cp.email_address)) as email_addr
              from apps.hz_contact_points@#LINK# cp
             where cp.owner_table_name = 'HZ_PARTY_SITES'
               and cp.owner_table_id in (#IDS#)
               and cp.contact_point_type = 'EMAIL'
               and cp.status = 'A'
               and upper(trim(cp.contact_point_purpose)) in ('TX-CUS-INV', 'TX-CUS-STM', 'TX-EXL-STMT')
               and trim(cp.email_address) is not null
             group by cp.owner_table_id, upper(trim(cp.contact_point_purpose)), lower(trim(cp.email_address))
          ) e
         group by e.owner_table_id
      ~'), '@#LINK#', '@' || lower(l_link)), '#IDS#', l_csv);
      dbms_lob.freetemporary(l_csv);

      execute immediate l_sql bulk collect into l_emails;
      forall i in 1 .. l_emails.count
        update xxcr_stg_sites s
           set s.src_invoice_email    = l_emails(i).invoice_email,
               s.src_statement_email  = l_emails(i).statement_email,
               s.src_excel_stmt_email = l_emails(i).excel_stmt_mail
         where s.project_id = p_project_id
           and (p_wave_no is null or s.load_wave_no = p_wave_no)
           and (p_stg_site_id is null or s.stg_site_id = p_stg_site_id)
           and coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) = l_emails(i).party_site_id;

      l_first := l_last + 1;
    end loop;

    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end refresh_site_delivery_emails;

  ------------------------------------------------------------------------------
  -- 4. Data Manipulation, Cross-OU Mapping & Delta Tracking
  ------------------------------------------------------------------------------
  procedure apply_mapping_rules(
    p_project_id in number,
    p_wave_no    in number default null
  ) is
    l_tgt_bsv varchar2(30);
    l_coa_id  number;
    l_bsv_pos pls_integer := 1;
    l_link varchar2(128);
  begin
    xxcr_ctx_pkg.begin_system_update;
    select tgt_bsv, coalesce(tgt_coa_id, src_coa_id), db_link_name
      into l_tgt_bsv, l_coa_id, l_link
      from xxcr_projects
     where project_id = p_project_id;

    if l_tgt_bsv is not null then
      l_bsv_pos := get_balancing_segment_num(l_coa_id, l_link);
      update xxcr_stg_site_uses
         set tgt_gl_rec_concat     = remap_gl_bsv(nvl(tgt_gl_rec_concat, src_gl_rec_concat), l_tgt_bsv, l_bsv_pos),
             tgt_gl_rev_concat     = remap_gl_bsv(nvl(tgt_gl_rev_concat, src_gl_rev_concat), l_tgt_bsv, l_bsv_pos),
             tgt_gl_tax_concat     = remap_gl_bsv(nvl(tgt_gl_tax_concat, src_gl_tax_concat), l_tgt_bsv, l_bsv_pos),
             tgt_gl_freight_concat = remap_gl_bsv(nvl(tgt_gl_freight_concat, src_gl_freight_concat), l_tgt_bsv, l_bsv_pos)
       where project_id = p_project_id
         and (p_wave_no is null or load_wave_no = p_wave_no);
    end if;

    for r in (
      select rule_domain, src_value, tgt_value
        from xxcr_map_rules
       where project_id = p_project_id
         and active_yn = 'Y'
    ) loop
      if r.rule_domain = 'PAYMENT_TERM' then
        update xxcr_stg_customers
           set tgt_payment_term_name = r.tgt_value
         where project_id = p_project_id
           and upper(trim(src_payment_term_name)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
        update xxcr_stg_site_uses
           set tgt_payment_term_name = r.tgt_value
         where project_id = p_project_id
           and tgt_site_use_code = 'BILL_TO'
           and upper(trim(src_payment_term_name)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      elsif r.rule_domain = 'WAREHOUSE' then
        update xxcr_stg_site_uses
           set tgt_warehouse_code = r.tgt_value
         where project_id = p_project_id
           and tgt_site_use_code = 'SHIP_TO'
           and upper(trim(src_warehouse_code)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      elsif r.rule_domain = 'ORDER_TYPE' then
        update xxcr_stg_site_uses
           set tgt_order_type_name = r.tgt_value
         where project_id = p_project_id
           and tgt_site_use_code = 'BILL_TO'
           and upper(trim(src_order_type_name)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      elsif r.rule_domain = 'PRICE_LIST' then
        update xxcr_stg_site_uses
           set tgt_price_list_name = r.tgt_value
         where project_id = p_project_id
           and tgt_site_use_code = 'BILL_TO'
           and upper(trim(src_price_list_name)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      elsif r.rule_domain = 'SALESREP' then
        update xxcr_stg_site_uses
           set tgt_salesrep_name = r.tgt_value
         where project_id = p_project_id
           and upper(trim(src_salesrep_name)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      elsif r.rule_domain = 'TAX_CODE' then
        update xxcr_stg_site_uses
           set tgt_tax_code = r.tgt_value
         where project_id = p_project_id
           and tgt_site_use_code = 'BILL_TO'
           and upper(trim(src_tax_code)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      elsif r.rule_domain = 'PROFILE_CLASS' then
        update xxcr_stg_customers
           set tgt_profile_class_name = r.tgt_value
         where project_id = p_project_id
           and upper(trim(src_profile_class_name)) = upper(trim(r.src_value))
           and (p_wave_no is null or load_wave_no = p_wave_no);
      end if;
    end loop;

    sync_deltas(p_project_id);
    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end apply_mapping_rules;

  procedure bulk_manipulate_data(
    p_project_id       in number,
    p_new_bsv          in varchar2 default null,
    p_payment_term     in varchar2 default null,
    p_warehouse_code   in varchar2 default null,
    p_order_type       in varchar2 default null,
    p_price_list       in varchar2 default null,
    p_tax_code         in varchar2 default null,
    p_only_included    in varchar2 default 'Y',
    p_clean_non_tms_yn in varchar2 default 'N'
  ) is
    l_new_bsv  varchar2(30)  := trim(p_new_bsv);
    l_pay_term varchar2(60)  := trim(p_payment_term);
    l_whse     varchar2(10)  := trim(p_warehouse_code);
    l_ord_type varchar2(100) := trim(p_order_type);
    l_plist    varchar2(240) := trim(p_price_list);
    l_tax_cd   varchar2(50)  := trim(p_tax_code);
    l_clean_yn varchar2(1)   := case when upper(trim(nvl(p_clean_non_tms_yn, 'N'))) = 'Y' then 'Y' else 'N' end;
    l_coa_id   number;
    l_bsv_pos  pls_integer := 1;
    l_link varchar2(128);
    l_began    boolean := false;
  begin
    lock_project_row(p_project_id);
    -- Phase A: System Update — Target BSV remap is a project-level scope operation (does not stamp user_updated_by)
    if l_new_bsv is not null then
      if length(l_new_bsv) > 30 or regexp_like(l_new_bsv, '[.[:space:]]') then
        raise_application_error(-20549, 'Target BSV must be at most 30 characters with no dots or whitespace.');
      end if;
      begin
        xxcr_ctx_pkg.begin_system_update;
        l_began := true;

        supersede_export_batches(p_project_id);

        update xxcr_projects
           set tgt_bsv           = l_new_bsv,
               snapshot_revision = nvl(snapshot_revision, 0) + 1,
               updated_at        = systimestamp
         where project_id = p_project_id;

        select coalesce(tgt_coa_id, src_coa_id), db_link_name
          into l_coa_id, l_link
          from xxcr_projects
         where project_id = p_project_id;
        l_bsv_pos := get_balancing_segment_num(l_coa_id, l_link);

        update xxcr_stg_site_uses
           set tgt_gl_rec_concat     = remap_gl_bsv(tgt_gl_rec_concat,     l_new_bsv, l_bsv_pos),
               tgt_gl_rev_concat     = remap_gl_bsv(tgt_gl_rev_concat,     l_new_bsv, l_bsv_pos),
               tgt_gl_tax_concat     = remap_gl_bsv(tgt_gl_tax_concat,     l_new_bsv, l_bsv_pos),
               tgt_gl_freight_concat = remap_gl_bsv(tgt_gl_freight_concat, l_new_bsv, l_bsv_pos),
               updated_at            = systimestamp
         where project_id = p_project_id
           and (p_only_included = 'N' or include_yn = 'Y');

        if l_began then
          xxcr_ctx_pkg.end_system_update;
          l_began := false;
        end if;
      exception
        when others then
          if l_began then
            xxcr_ctx_pkg.end_system_update;
            l_began := false;
          end if;
          raise;
      end;
    end if;

    -- Phase B: Maker Data Edits — TMS Site-Use ownership enforced (D-01):
    --   BILL_TO only: Payment Terms, Order Type, Price List, Tax Code
    --   SHIP_TO only: Warehouse
    --   Opt-in cleanup (p_clean_non_tms_yn = 'Y') clears legacy cross-type values
    if coalesce(l_pay_term, l_whse, l_ord_type, l_plist, l_tax_cd) is not null or l_clean_yn = 'Y' then
      if coalesce(l_pay_term, l_ord_type, l_plist, l_tax_cd) is not null then
        update xxcr_stg_site_uses
           set tgt_payment_term_name = coalesce(l_pay_term, tgt_payment_term_name),
               tgt_order_type_name   = coalesce(l_ord_type, tgt_order_type_name),
               tgt_price_list_name   = coalesce(l_plist,    tgt_price_list_name),
               tgt_tax_code          = coalesce(l_tax_cd,   tgt_tax_code),
               updated_at            = systimestamp
         where project_id = p_project_id
           and tgt_site_use_code = 'BILL_TO'
           and (p_only_included = 'N' or include_yn = 'Y');
      end if;

      if l_whse is not null then
        update xxcr_stg_site_uses
           set tgt_warehouse_code = l_whse,
               updated_at         = systimestamp
         where project_id = p_project_id
           and tgt_site_use_code = 'SHIP_TO'
           and (p_only_included = 'N' or include_yn = 'Y');
      end if;

      if l_clean_yn = 'Y' then
        update xxcr_stg_site_uses
           set tgt_warehouse_code = null,
               updated_at         = systimestamp
         where project_id = p_project_id
           and tgt_site_use_code = 'BILL_TO'
           and tgt_warehouse_code is not null
           and (p_only_included = 'N' or include_yn = 'Y');

        update xxcr_stg_site_uses
           set tgt_payment_term_name = null,
               tgt_order_type_name   = null,
               tgt_price_list_name   = null,
               tgt_tax_code          = null,
               updated_at            = systimestamp
         where project_id = p_project_id
           and tgt_site_use_code = 'SHIP_TO'
           and (tgt_payment_term_name is not null
             or tgt_order_type_name is not null
             or tgt_price_list_name is not null
             or tgt_tax_code is not null)
           and (p_only_included = 'N' or include_yn = 'Y');
      end if;

      if l_pay_term is not null then
        update xxcr_stg_customers
           set tgt_payment_term_name = l_pay_term,
               updated_at            = systimestamp
         where project_id = p_project_id
           and (p_only_included = 'N' or include_yn = 'Y');
      end if;

      if l_new_bsv is null then
        update xxcr_projects
           set snapshot_revision = nvl(snapshot_revision, 0) + 1,
               updated_at        = systimestamp
         where project_id = p_project_id;
      end if;
    end if;

    sync_deltas(p_project_id);
    validate_project(p_project_id);

    xxcr_security_pkg.log_security_event(
      p_event_code => 'BULK_REMAP_APPLIED',
      p_project_id => p_project_id,
      p_details    => 'BSV=' || nvl(l_new_bsv, '-')
                      || '; Term=' || nvl(l_pay_term, '-')
                      || '; Whse=' || nvl(l_whse, '-')
                      || '; OrdType=' || nvl(l_ord_type, '-')
                      || '; PriceList=' || nvl(l_plist, '-')
                      || '; Tax=' || nvl(l_tax_cd, '-')
                      || '; CleanNonTMS=' || l_clean_yn
    );
  end bulk_manipulate_data;

  procedure cascade_exclusions(
    p_project_id in number,
    p_import_id  in number default null
  ) is
  begin
    xxcr_ctx_pkg.begin_system_update;
    -- Wave 1 (H6): Use dedicated excluded_reason / auto_excluded_by columns instead of mutating user_notes
    -- A. Restore children that were ONLY auto-cascaded if parent Account/Site/Site-Use was re-enabled to 'Y'
    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'SITE', s.stg_site_id,
             s.site_ref_code, 'INCLUDE_YN', 'N', 'Y', 'CASCADE_RESTORE'
        from xxcr_stg_sites s
       where s.project_id = p_project_id
         and s.include_yn = 'N'
         and s.auto_excluded_by is not null
         and exists (
           select 1 from xxcr_stg_customers c
            where c.stg_cust_id = s.stg_cust_id
              and c.include_yn = 'Y'
         );
    end if;

    update xxcr_stg_sites s
       set s.include_yn       = 'Y',
           s.excluded_reason  = null,
           s.auto_excluded_by = null,
           s.updated_at       = systimestamp
     where s.project_id = p_project_id
       and s.include_yn = 'N'
       and s.auto_excluded_by is not null
       and exists (
         select 1 from xxcr_stg_customers c
          where c.stg_cust_id = s.stg_cust_id
            and c.include_yn = 'Y'
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'SITE_USE', su.stg_site_use_id,
             su.site_ref_code || ':' || su.tgt_site_use_code, 'INCLUDE_YN', 'N', 'Y', 'CASCADE_RESTORE'
        from xxcr_stg_site_uses su
       where su.project_id = p_project_id
         and su.include_yn = 'N'
         and su.auto_excluded_by is not null
         and exists (
           select 1
             from xxcr_stg_sites s
             join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
            where s.stg_site_id = su.stg_site_id
              and s.include_yn = 'Y'
              and c.include_yn = 'Y'
         );
    end if;

    update xxcr_stg_site_uses su
       set su.include_yn       = 'Y',
           su.excluded_reason  = null,
           su.auto_excluded_by = null,
           su.updated_at       = systimestamp
     where su.project_id = p_project_id
       and su.include_yn = 'N'
       and su.auto_excluded_by is not null
       and exists (
         select 1
           from xxcr_stg_sites s
           join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
          where s.stg_site_id = su.stg_site_id
            and s.include_yn = 'Y'
            and c.include_yn = 'Y'
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'CONTACT', ct.stg_contact_id,
             ct.contact_ref_code, 'INCLUDE_YN', 'N', 'Y', 'CASCADE_RESTORE'
        from xxcr_stg_contacts ct
       where ct.project_id = p_project_id
         and ct.include_yn = 'N'
         and ct.auto_excluded_by is not null
         and exists (
           select 1 from xxcr_stg_customers c
            where c.stg_cust_id = ct.stg_cust_id
              and c.include_yn = 'Y'
         )
         and (
           ct.stg_site_id is null
           or exists (
             select 1 from xxcr_stg_sites s
              where s.stg_site_id = ct.stg_site_id
                and s.include_yn = 'Y'
           )
         );
    end if;

    update xxcr_stg_contacts ct
       set ct.include_yn       = 'Y',
           ct.excluded_reason  = null,
           ct.auto_excluded_by = null,
           ct.updated_at       = systimestamp
     where ct.project_id = p_project_id
       and ct.include_yn = 'N'
       and ct.auto_excluded_by is not null
       and exists (
         select 1 from xxcr_stg_customers c
          where c.stg_cust_id = ct.stg_cust_id
            and c.include_yn = 'Y'
       )
       and (
         ct.stg_site_id is null
         or exists (
           select 1 from xxcr_stg_sites s
            where s.stg_site_id = ct.stg_site_id
              and s.include_yn = 'Y'
         )
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'MULTI_CURR', pa.stg_prof_amt_id,
             pa.tgt_account_number || ':' || pa.tgt_currency_code, 'INCLUDE_YN', 'N', 'Y', 'CASCADE_RESTORE'
        from xxcr_stg_profile_amts pa
       where pa.project_id = p_project_id
         and pa.include_yn = 'N'
         and pa.auto_excluded_by is not null
         and exists (
           select 1 from xxcr_stg_customers c
            where c.stg_cust_id = pa.stg_cust_id
              and c.include_yn = 'Y'
         )
         and (
           pa.stg_site_use_id is null
           or exists (
             select 1 from xxcr_stg_site_uses su
              where su.stg_site_use_id = pa.stg_site_use_id
                and su.include_yn = 'Y'
           )
         );
    end if;

    update xxcr_stg_profile_amts pa
       set pa.include_yn       = 'Y',
           pa.excluded_reason  = null,
           pa.auto_excluded_by = null,
           pa.updated_at       = systimestamp
     where pa.project_id = p_project_id
       and pa.include_yn = 'N'
       and pa.auto_excluded_by is not null
       and exists (
         select 1 from xxcr_stg_customers c
          where c.stg_cust_id = pa.stg_cust_id
            and c.include_yn = 'Y'
       )
       and (
         pa.stg_site_use_id is null
         or exists (
           select 1 from xxcr_stg_site_uses su
            where su.stg_site_use_id = pa.stg_site_use_id
              and su.include_yn = 'Y'
         )
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'ACCT_RELATES', rel.stg_relate_id,
             rel.tgt_account_number || '->' || rel.tgt_related_account_num, 'INCLUDE_YN', 'N', 'Y', 'CASCADE_RESTORE'
        from xxcr_stg_acct_relates rel
       where rel.project_id = p_project_id
         and rel.include_yn = 'N'
         and rel.auto_excluded_by is not null
         and exists (
           select 1 from xxcr_stg_customers c
            where c.stg_cust_id = rel.stg_cust_id
              and c.include_yn = 'Y'
         )
         and (
           rel.related_stg_cust_id is null
           or exists (
             select 1 from xxcr_stg_customers c2
              where c2.stg_cust_id = rel.related_stg_cust_id
                and c2.include_yn = 'Y'
           )
         );
    end if;

    update xxcr_stg_acct_relates rel
       set rel.include_yn       = 'Y',
           rel.excluded_reason  = null,
           rel.auto_excluded_by = null,
           rel.updated_at       = systimestamp
     where rel.project_id = p_project_id
       and rel.include_yn = 'N'
       and rel.auto_excluded_by is not null
       and exists (
         select 1 from xxcr_stg_customers c
          where c.stg_cust_id = rel.stg_cust_id
            and c.include_yn = 'Y'
       )
       and (
         rel.related_stg_cust_id is null
         or exists (
           select 1 from xxcr_stg_customers c2
            where c2.stg_cust_id = rel.related_stg_cust_id
              and c2.include_yn = 'Y'
         )
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'PAYMENT_INSTR', pmt.stg_pmt_id,
             pmt.tgt_account_number || ':' || pmt.instrument_type, 'INCLUDE_YN', 'N', 'Y', 'CASCADE_RESTORE'
        from xxcr_stg_payment_instr pmt
       where pmt.project_id = p_project_id
         and pmt.include_yn = 'N'
         and pmt.auto_excluded_by is not null
         and exists (
           select 1 from xxcr_stg_customers c
            where c.stg_cust_id = pmt.stg_cust_id
              and c.include_yn = 'Y'
         )
         and (
           pmt.stg_site_use_id is null
           or exists (
             select 1 from xxcr_stg_site_uses su
              where su.stg_site_use_id = pmt.stg_site_use_id
                and su.include_yn = 'Y'
           )
         );
    end if;

    update xxcr_stg_payment_instr pmt
       set pmt.include_yn       = 'Y',
           pmt.excluded_reason  = null,
           pmt.auto_excluded_by = null,
           pmt.updated_at       = systimestamp
     where pmt.project_id = p_project_id
       and pmt.include_yn = 'N'
       and pmt.auto_excluded_by is not null
       and exists (
         select 1 from xxcr_stg_customers c
          where c.stg_cust_id = pmt.stg_cust_id
            and c.include_yn = 'Y'
       )
       and (
         pmt.stg_site_use_id is null
         or exists (
           select 1 from xxcr_stg_site_uses su
            where su.stg_site_use_id = pmt.stg_site_use_id
              and su.include_yn = 'Y'
         )
       );

    -- B. Cascade Account-Level Exclusions (INCLUDE_YN = 'N') -> Sites
    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_ACCOUNT', 'SITE', s.stg_site_id,
             s.site_ref_code, 'INCLUDE_YN', 'Y', 'N', 'CASCADE_EXCLUDE'
        from xxcr_stg_sites s
        join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
       where s.project_id = p_project_id
         and s.include_yn = 'Y'
         and c.include_yn = 'N';
    end if;

    update xxcr_stg_sites s
       set s.include_yn       = 'N',
           s.excluded_reason  = 'AUTO_CASCADE',
           s.auto_excluded_by = 'ACCOUNT',
           s.updated_at       = systimestamp
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and exists (
         select 1 from xxcr_stg_customers c
          where c.stg_cust_id = s.stg_cust_id
            and c.include_yn = 'N'
       );

    -- C. Cascade Account-Level & Site-Level Exclusions -> Site Uses
    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'SITE_USE', su.stg_site_use_id,
             su.site_ref_code || ':' || su.tgt_site_use_code, 'INCLUDE_YN', 'Y', 'N', 'CASCADE_EXCLUDE'
        from xxcr_stg_site_uses su
        join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
        join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
       where su.project_id = p_project_id
         and su.include_yn = 'Y'
         and (c.include_yn = 'N' or s.include_yn = 'N');
    end if;

    update xxcr_stg_site_uses su
       set su.include_yn       = 'N',
           su.excluded_reason  = 'AUTO_CASCADE',
           su.auto_excluded_by = case
             when exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = su.stg_cust_id and c.include_yn = 'N') then 'ACCOUNT'
             else 'SITE'
           end,
           su.updated_at       = systimestamp
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and (
         exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = su.stg_cust_id and c.include_yn = 'N')
         or exists (select 1 from xxcr_stg_sites s where s.stg_site_id = su.stg_site_id and s.include_yn = 'N')
       );

    -- D. Cascade Account-Level & Site-Level Exclusions -> Contacts
    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'CONTACT', ct.stg_contact_id,
             ct.contact_ref_code, 'INCLUDE_YN', 'Y', 'N', 'CASCADE_EXCLUDE'
        from xxcr_stg_contacts ct
        join xxcr_stg_customers c on c.stg_cust_id = ct.stg_cust_id
        left join xxcr_stg_sites s on s.stg_site_id = ct.stg_site_id
       where ct.project_id = p_project_id
         and ct.include_yn = 'Y'
         and (c.include_yn = 'N' or (ct.stg_site_id is not null and s.include_yn = 'N'));
    end if;

    update xxcr_stg_contacts ct
       set ct.include_yn       = 'N',
           ct.excluded_reason  = 'AUTO_CASCADE',
           ct.auto_excluded_by = case
             when exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = ct.stg_cust_id and c.include_yn = 'N') then 'ACCOUNT'
             else 'SITE'
           end,
           ct.updated_at       = systimestamp
     where ct.project_id = p_project_id
       and ct.include_yn = 'Y'
       and (
         exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = ct.stg_cust_id and c.include_yn = 'N')
         or (
           ct.stg_site_id is not null
           and exists (select 1 from xxcr_stg_sites s where s.stg_site_id = ct.stg_site_id and s.include_yn = 'N')
         )
       );

    -- E. Cascade Account & Site-Use Exclusions -> Multi-Currency Credit, Account Relationships & Payment Instruments
    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'MULTI_CURR', pa.stg_prof_amt_id,
             pa.tgt_account_number || ':' || pa.tgt_currency_code, 'INCLUDE_YN', 'Y', 'N', 'CASCADE_EXCLUDE'
        from xxcr_stg_profile_amts pa
       where pa.project_id = p_project_id
         and pa.include_yn = 'Y'
         and (
           exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = pa.stg_cust_id and c.include_yn = 'N')
           or (pa.stg_site_use_id is not null and exists (select 1 from xxcr_stg_site_uses su where su.stg_site_use_id = pa.stg_site_use_id and su.include_yn = 'N'))
         );
    end if;

    update xxcr_stg_profile_amts pa
       set pa.include_yn       = 'N',
           pa.excluded_reason  = 'AUTO_CASCADE',
           pa.auto_excluded_by = case
             when exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = pa.stg_cust_id and c.include_yn = 'N') then 'ACCOUNT'
             else 'SITE_USE'
           end,
           pa.updated_at       = systimestamp
     where pa.project_id = p_project_id
       and pa.include_yn = 'Y'
       and (
         exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = pa.stg_cust_id and c.include_yn = 'N')
         or (pa.stg_site_use_id is not null and exists (select 1 from xxcr_stg_site_uses su where su.stg_site_use_id = pa.stg_site_use_id and su.include_yn = 'N'))
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_ACCOUNT', 'ACCT_RELATES', rel.stg_relate_id,
             rel.tgt_account_number || '->' || rel.tgt_related_account_num, 'INCLUDE_YN', 'Y', 'N', 'CASCADE_EXCLUDE'
        from xxcr_stg_acct_relates rel
       where rel.project_id = p_project_id
         and rel.include_yn = 'Y'
         and (
           exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = rel.stg_cust_id and c.include_yn = 'N')
           or (rel.related_stg_cust_id is not null and exists (select 1 from xxcr_stg_customers c2 where c2.stg_cust_id = rel.related_stg_cust_id and c2.include_yn = 'N'))
         );
    end if;

    update xxcr_stg_acct_relates rel
       set rel.include_yn       = 'N',
           rel.excluded_reason  = 'AUTO_CASCADE',
           rel.auto_excluded_by = 'ACCOUNT',
           rel.updated_at       = systimestamp
     where rel.project_id = p_project_id
       and rel.include_yn = 'Y'
       and (
         exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = rel.stg_cust_id and c.include_yn = 'N')
         or (rel.related_stg_cust_id is not null and exists (select 1 from xxcr_stg_customers c2 where c2.stg_cust_id = rel.related_stg_cust_id and c2.include_yn = 'N'))
       );

    if p_import_id is not null then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type
      )
      select p_import_id, p_project_id, 'CASCADE_FROM_PARENT', 'PAYMENT_INSTR', pmt.stg_pmt_id,
             pmt.tgt_account_number || ':' || pmt.instrument_type, 'INCLUDE_YN', 'Y', 'N', 'CASCADE_EXCLUDE'
        from xxcr_stg_payment_instr pmt
       where pmt.project_id = p_project_id
         and pmt.include_yn = 'Y'
         and (
           exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = pmt.stg_cust_id and c.include_yn = 'N')
           or (pmt.stg_site_use_id is not null and exists (select 1 from xxcr_stg_site_uses su where su.stg_site_use_id = pmt.stg_site_use_id and su.include_yn = 'N'))
         );
    end if;

    update xxcr_stg_payment_instr pmt
       set pmt.include_yn       = 'N',
           pmt.excluded_reason  = 'AUTO_CASCADE',
           pmt.auto_excluded_by = case
             when exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = pmt.stg_cust_id and c.include_yn = 'N') then 'ACCOUNT'
             else 'SITE_USE'
           end,
           pmt.updated_at       = systimestamp
     where pmt.project_id = p_project_id
       and pmt.include_yn = 'Y'
       and (
         exists (select 1 from xxcr_stg_customers c where c.stg_cust_id = pmt.stg_cust_id and c.include_yn = 'N')
         or (pmt.stg_site_use_id is not null and exists (select 1 from xxcr_stg_site_uses su where su.stg_site_use_id = pmt.stg_site_use_id and su.include_yn = 'N'))
       );
    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end cascade_exclusions;

  procedure sync_deltas(p_project_id in number) is
    l_src_curr varchar2(15);
  begin
    xxcr_ctx_pkg.begin_system_update;
    select nvl(src_currency_code, 'AUD') into l_src_curr from xxcr_projects where project_id = p_project_id;

    -- 0. Cascade any Account or Site Exclusions / Re-inclusions across all child tables
    cascade_exclusions(p_project_id => p_project_id, p_import_id => null);

    -- 1. Customers Delta
    update xxcr_stg_customers
       set norm_party_name = normalize_party_name(tgt_party_name),
           modified_yn = case
             when nvl(tgt_account_number, '~')       <> nvl(src_account_number, '~')
               or nvl(tgt_party_name, '~')           <> nvl(src_party_name, '~')
               or nvl(tgt_account_name, '~')         <> nvl(src_account_name, '~')
               or nvl(tgt_tax_reference, '~')        <> nvl(src_tax_reference, '~')
               or nvl(tgt_customer_class_code, '~')  <> nvl(src_customer_class_code, '~')
               or nvl(tgt_profile_class_name, '~')   <> nvl(nvl(src_profile_class_name, 'DEFAULT'), '~')
               or nvl(tgt_payment_term_name, '~')    <> nvl(src_payment_term_name, '~')
               or nvl(tgt_credit_currency, '~')      <> nvl(nvl(src_credit_currency, l_src_curr), '~')
               or nvl(tgt_overall_credit_limit, -1)  <> nvl(src_overall_credit_limit, -1)
               or nvl(tgt_trx_credit_limit, -1)      <> nvl(src_trx_credit_limit, -1)
             then 'Y' else 'N' end,
           change_summary = trim(both ';' from
             case when nvl(tgt_account_number, '~') <> nvl(src_account_number, '~') then 'Acct#; ' end ||
             case when nvl(tgt_party_name, '~') <> nvl(src_party_name, '~') then 'Party Name; ' end ||
             case when nvl(tgt_payment_term_name, '~') <> nvl(src_payment_term_name, '~') then 'Payment Term; ' end ||
             case when nvl(tgt_credit_currency, '~') <> nvl(nvl(src_credit_currency, l_src_curr), '~') then 'Currency; ' end ||
             case when nvl(tgt_overall_credit_limit, -1) <> nvl(src_overall_credit_limit, -1) then 'Credit Limit; ' end ||
             case when nvl(tgt_trx_credit_limit, -1) <> nvl(src_trx_credit_limit, -1) then 'Order Limit; ' end
           )
     where project_id = p_project_id;

    -- 2. Sites & Address Change Detection (Set-Based SQL standard_hash — preserves Reused Survivor Party Site!)
    update xxcr_stg_sites s
       set norm_address_key = normalize_address_key(s.tgt_country, s.tgt_address1, s.tgt_city, s.tgt_state, s.tgt_postal_code),
           addr_changed_yn  = case
             when coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is null
               or rawtohex(standard_hash(
                    upper(trim(s.tgt_country))  || '|' ||
                    upper(trim(s.tgt_address1)) || '|' ||
                    upper(trim(s.tgt_address2)) || '|' ||
                    upper(trim(s.tgt_address3)) || '|' ||
                    upper(trim(s.tgt_address4)) || '|' ||
                    upper(trim(s.tgt_city))     || '|' ||
                    upper(trim(s.tgt_state))    || '|' ||
                    upper(trim(s.tgt_province)) || '|' ||
                    upper(trim(s.tgt_county))   || '|' ||
                    upper(trim(s.tgt_postal_code)),
                    'SHA256'
                  )) <> nvl(
                    case
                      when s.tgt_reuse_party_site_id is not null
                       and s.tgt_reuse_party_site_id <> nvl(s.src_party_site_id, -1)
                      then coalesce(
                             (select max(s2.src_addr_hash)
                                from xxcr_stg_sites s2
                               where s2.project_id = p_project_id
                                 and s2.src_party_site_id = s.tgt_reuse_party_site_id),
                             s.src_addr_hash
                           )
                      else s.src_addr_hash
                    end, '~'
                  )
             then 'Y' else 'N' end,
           address_mode     = case
             when coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is null
               or rawtohex(standard_hash(
                    upper(trim(s.tgt_country))  || '|' ||
                    upper(trim(s.tgt_address1)) || '|' ||
                    upper(trim(s.tgt_address2)) || '|' ||
                    upper(trim(s.tgt_address3)) || '|' ||
                    upper(trim(s.tgt_address4)) || '|' ||
                    upper(trim(s.tgt_city))     || '|' ||
                    upper(trim(s.tgt_state))    || '|' ||
                    upper(trim(s.tgt_province)) || '|' ||
                    upper(trim(s.tgt_county))   || '|' ||
                    upper(trim(s.tgt_postal_code)),
                    'SHA256'
                  )) <> nvl(
                    case
                      when s.tgt_reuse_party_site_id is not null
                       and s.tgt_reuse_party_site_id <> nvl(s.src_party_site_id, -1)
                      then coalesce(
                             (select max(s2.src_addr_hash)
                                from xxcr_stg_sites s2
                               where s2.project_id = p_project_id
                                 and s2.src_party_site_id = s.tgt_reuse_party_site_id),
                             s.src_addr_hash
                           )
                      else s.src_addr_hash
                    end, '~'
                  )
             then 'NEW_ADDRESS' else 'REUSE_PARTY_SITE' end,
           modified_yn      = case
             when coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is null
               or rawtohex(standard_hash(
                    upper(trim(s.tgt_country))  || '|' ||
                    upper(trim(s.tgt_address1)) || '|' ||
                    upper(trim(s.tgt_address2)) || '|' ||
                    upper(trim(s.tgt_address3)) || '|' ||
                    upper(trim(s.tgt_address4)) || '|' ||
                    upper(trim(s.tgt_city))     || '|' ||
                    upper(trim(s.tgt_state))    || '|' ||
                    upper(trim(s.tgt_province)) || '|' ||
                    upper(trim(s.tgt_county))   || '|' ||
                    upper(trim(s.tgt_postal_code)),
                    'SHA256'
                  )) <> nvl(s.src_addr_hash, '~')
               or (s.tgt_reuse_party_site_id is not null and s.tgt_reuse_party_site_id <> nvl(s.src_party_site_id, -1))
               or nvl(s.tgt_ece_tp_location_code, '~') <> nvl(s.src_ece_tp_location_code, '~')
               or nvl(s.tgt_customer_category, '~') <> nvl(s.src_customer_category, '~')
             then 'Y' else 'N' end,
           change_summary   = case
             when coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is null
               or rawtohex(standard_hash(
                    upper(trim(s.tgt_country))  || '|' ||
                    upper(trim(s.tgt_address1)) || '|' ||
                    upper(trim(s.tgt_address2)) || '|' ||
                    upper(trim(s.tgt_address3)) || '|' ||
                    upper(trim(s.tgt_address4)) || '|' ||
                    upper(trim(s.tgt_city))     || '|' ||
                    upper(trim(s.tgt_state))    || '|' ||
                    upper(trim(s.tgt_province)) || '|' ||
                    upper(trim(s.tgt_county))   || '|' ||
                    upper(trim(s.tgt_postal_code)),
                    'SHA256'
                  )) <> nvl(
                    case
                      when s.tgt_reuse_party_site_id is not null
                       and s.tgt_reuse_party_site_id <> nvl(s.src_party_site_id, -1)
                      then coalesce(
                             (select max(s2.src_addr_hash)
                                from xxcr_stg_sites s2
                               where s2.project_id = p_project_id
                                 and s2.src_party_site_id = s.tgt_reuse_party_site_id),
                             s.src_addr_hash
                           )
                      else s.src_addr_hash
                    end, '~'
                  )
             then 'Physical Address Modified -> New Party Site'
             when s.tgt_reuse_party_site_id is not null and s.tgt_reuse_party_site_id <> nvl(s.src_party_site_id, -1)
             then 'Reused Survivor Party Site'
             when nvl(s.tgt_customer_category, '~') <> nvl(s.src_customer_category, '~')
             then 'Category Modified'
             else null end
     where s.project_id = p_project_id;

    -- 3a. Mirror authoritative Sheet 5 (5_Multi_Curr_Credit) limits back to BILL_TO inline read-only columns (B2)
    merge into xxcr_stg_site_uses su
    using (
      select su0.stg_site_use_id,
             p.tgt_currency_code,
             p.tgt_overall_credit_limit,
             p.tgt_trx_credit_limit
        from xxcr_stg_site_uses su0
        left join (
          select pa.stg_site_use_id,
                 pa.tgt_currency_code,
                 pa.tgt_overall_credit_limit,
                 pa.tgt_trx_credit_limit,
                 row_number() over (
                   partition by pa.stg_site_use_id
                   order by case
                              when upper(trim(pa.tgt_currency_code)) = upper(trim(su1.tgt_credit_currency)) then 1
                              when upper(trim(pa.tgt_currency_code)) = upper(trim(l_src_curr)) then 2
                              else 3
                            end,
                            pa.tgt_currency_code,
                            pa.stg_prof_amt_id
                 ) as rn
            from xxcr_stg_profile_amts pa
            join xxcr_stg_site_uses su1
              on su1.stg_site_use_id = pa.stg_site_use_id
             and su1.project_id = pa.project_id
           where pa.project_id = p_project_id
             and pa.include_yn = 'Y'
        ) p
          on p.stg_site_use_id = su0.stg_site_use_id
         and p.rn = 1
       where su0.project_id = p_project_id
         and su0.tgt_site_use_code = 'BILL_TO'
         and exists (
           select 1
             from xxcr_stg_profile_amts pa0
            where pa0.project_id = p_project_id
              and pa0.stg_site_use_id = su0.stg_site_use_id
         )
    ) src
       on (su.stg_site_use_id = src.stg_site_use_id)
    when matched then update
       set su.tgt_credit_currency      = coalesce(src.tgt_currency_code, su.tgt_credit_currency),
           su.tgt_overall_credit_limit = src.tgt_overall_credit_limit,
           su.tgt_trx_credit_limit     = src.tgt_trx_credit_limit
     where decode(su.tgt_credit_currency, coalesce(src.tgt_currency_code, su.tgt_credit_currency), 0, 1) = 1
        or decode(su.tgt_overall_credit_limit, src.tgt_overall_credit_limit, 0, 1) = 1
        or decode(su.tgt_trx_credit_limit, src.tgt_trx_credit_limit, 0, 1) = 1;

    -- 3. Site Uses Delta + Multi-Currency Summary Refresh (M1/M8)
    update xxcr_stg_site_uses su
       set modified_yn = case
             when nvl(su.tgt_gl_rec_concat, '~')        <> nvl(su.src_gl_rec_concat, '~')
               or nvl(su.tgt_gl_rev_concat, '~')        <> nvl(su.src_gl_rev_concat, '~')
               or nvl(su.tgt_gl_tax_concat, '~')        <> nvl(su.src_gl_tax_concat, '~')
               or nvl(su.tgt_gl_freight_concat, '~')    <> nvl(su.src_gl_freight_concat, '~')
               or nvl(su.tgt_payment_term_name, '~')    <> nvl(su.src_payment_term_name, '~')
               or nvl(su.tgt_salesrep_name, '~')        <> nvl(su.src_salesrep_name, '~')
               or nvl(su.tgt_order_type_name, '~')      <> nvl(su.src_order_type_name, '~')
               or nvl(su.tgt_price_list_name, '~')      <> nvl(su.src_price_list_name, '~')
               or nvl(su.tgt_warehouse_code, '~')       <> nvl(su.src_warehouse_code, '~')
               or nvl(su.tgt_tax_code, '~')             <> nvl(su.src_tax_code, '~')
               or nvl(su.tgt_profile_class_name, '~')   <> nvl(su.src_profile_class_name, '~')
               or nvl(su.tgt_collector_name, '~')       <> nvl(su.src_collector_name, '~')
               or nvl(su.tgt_credit_checking, '~')      <> nvl(su.src_credit_checking, '~')
               or nvl(su.tgt_credit_hold, '~')          <> nvl(su.src_credit_hold, '~')
               or nvl(su.tgt_overall_credit_limit, -1)  <> nvl(su.src_overall_credit_limit, -1)
               or nvl(su.tgt_trx_credit_limit, -1)      <> nvl(su.src_trx_credit_limit, -1)
             then 'Y' else 'N' end,
           change_summary = trim(both ';' from
             case when nvl(su.tgt_gl_rec_concat, '~') <> nvl(su.src_gl_rec_concat, '~') then 'GL Rec; ' end ||
             case when nvl(su.tgt_gl_rev_concat, '~') <> nvl(su.src_gl_rev_concat, '~') then 'GL Rev; ' end ||
             case when nvl(su.tgt_gl_tax_concat, '~') <> nvl(su.src_gl_tax_concat, '~') then 'GL Tax; ' end ||
             case when nvl(su.tgt_gl_freight_concat, '~') <> nvl(su.src_gl_freight_concat, '~') then 'GL Freight; ' end ||
             case when nvl(su.tgt_tax_code, '~') <> nvl(su.src_tax_code, '~') then 'Tax Code; ' end ||
             case when nvl(su.tgt_payment_term_name, '~') <> nvl(su.src_payment_term_name, '~') then 'Terms; ' end ||
             case when nvl(su.tgt_credit_checking, '~') <> nvl(su.src_credit_checking, '~') then 'Credit Check; ' end ||
             case when nvl(su.tgt_credit_hold, '~') <> nvl(su.src_credit_hold, '~') then 'Credit Hold; ' end ||
             case when nvl(su.tgt_overall_credit_limit, -1) <> nvl(su.src_overall_credit_limit, -1) then 'Credit Limit; ' end ||
             case when nvl(su.tgt_trx_credit_limit, -1) <> nvl(su.src_trx_credit_limit, -1) then 'Order Limit; ' end ||
             case when nvl(su.tgt_warehouse_code, '~') <> nvl(su.src_warehouse_code, '~') then 'Warehouse; ' end ||
             case when nvl(su.tgt_order_type_name, '~') <> nvl(su.src_order_type_name, '~') then 'Order Type; ' end ||
             case when nvl(su.tgt_price_list_name, '~') <> nvl(su.src_price_list_name, '~') then 'Price List; ' end
           ),
           multi_curr_summary = (
             select substr(listagg(
                      pa.tgt_currency_code || ':' || nvl(to_char(pa.tgt_overall_credit_limit, 'FM999999999990'), 'UNLIM'),
                      '; ' on overflow truncate '...' without count
                    ) within group (order by pa.tgt_currency_code), 1, 240)
               from xxcr_stg_profile_amts pa
              where pa.project_id = p_project_id
                and pa.stg_site_use_id = su.stg_site_use_id
                and pa.include_yn = 'Y'
           )
     where su.project_id = p_project_id;

    -- 4. Contacts Delta
    update xxcr_stg_contacts
       set norm_contact_key = upper(trim(nvl(tgt_email_address, tgt_first_name || ' ' || tgt_last_name))),
           contact_action   = case
             when src_person_party_id is null
               or upper(nvl(tgt_first_name, '~')) <> upper(nvl(src_first_name, '~'))
               or upper(nvl(tgt_last_name, '~'))  <> upper(nvl(src_last_name, '~'))
             then 'NEW_PERSON' else 'REUSE_PERSON' end,
           modified_yn      = case
             when nvl(tgt_first_name, '~')    <> nvl(src_first_name, '~')
               or nvl(tgt_last_name, '~')     <> nvl(src_last_name, '~')
               or nvl(tgt_email_address, '~') <> nvl(src_email_address, '~')
               or nvl(tgt_phone_number, '~')  <> nvl(src_phone_number, '~')
               or nvl(tgt_job_title, '~')     <> nvl(src_job_title, '~')
               or nvl(tgt_responsibilities, '~') <> nvl(src_responsibilities, '~')
             then 'Y' else 'N' end
     where project_id = p_project_id;
    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end sync_deltas;

  ------------------------------------------------------------------------------
  -- 5. "Find Duplicates" Engine (Exact-First Ranking, Pair-Scoped KEEP_BOTH,
  --    Safe Recommendations, Preserving Active AI_ONLY & Re-Stamping SQL+AI)
  ------------------------------------------------------------------------------
  function is_resp_subset_yn(p_cand in varchar2, p_surv in varchar2) return varchar2 deterministic is
    l_surv  varchar2(32767) := ';' || regexp_replace(upper(trim(p_surv)), ' *; *', ';') || ';';
    l_token varchar2(32767);
  begin
    for i in 1 .. nvl(regexp_count(p_cand, '[^;]+'), 0) loop
      l_token := upper(trim(regexp_substr(p_cand, '[^;]+', 1, i)));
      if l_token is not null and instr(l_surv, ';' || l_token || ';') = 0 then
        return 'N';
      end if;
    end loop;
    return 'Y';
  end is_resp_subset_yn;

  procedure find_duplicates(p_project_id in number, p_bump_rev in boolean default false) is
  begin
    lock_project_row(p_project_id);
    if g_active_bg_job_type is not null then
      set_bg_progress(p_project_id, g_active_bg_job_type, 'Scanning customers, addresses, site uses & contacts for duplicates...');
    end if;
    xxcr_ctx_pkg.begin_system_update;

    -- Keep stored norm_party_name aligned with current normalize_party_name rules
    update xxcr_stg_customers c
       set c.norm_party_name = normalize_party_name(c.tgt_party_name)
     where c.project_id = p_project_id
       and nvl(c.norm_party_name, '~') <> nvl(normalize_party_name(c.tgt_party_name), '~');

    -- Refresh OPEN SQL / SQL+AI rows; preserve active AI_ONLY semantic discoveries
    delete from xxcr_duplicates
     where project_id = p_project_id
       and resolution_action = 'OPEN'
       and detection_source in ('SQL', 'SQL+AI');

    -- Remove stale OPEN AI_ONLY rows if either candidate or survivor is no longer included
    delete from xxcr_duplicates d
     where d.project_id = p_project_id
       and d.resolution_action = 'OPEN'
       and d.detection_source = 'AI_ONLY'
       and (
         (d.entity_level = 'CUSTOMER' and (
           not exists (select 1 from xxcr_stg_customers c where c.project_id = p_project_id and c.stg_cust_id = d.stg_row_id and c.include_yn = 'Y')
           or not exists (select 1 from xxcr_stg_customers c where c.project_id = p_project_id and c.stg_cust_id = d.matched_stg_id and c.include_yn = 'Y')
         ))
         or (d.entity_level = 'ADDRESS_SITE' and (
           not exists (select 1 from xxcr_stg_sites s join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id where s.project_id = p_project_id and s.stg_site_id = d.stg_row_id and s.include_yn = 'Y' and c.include_yn = 'Y')
           or not exists (select 1 from xxcr_stg_sites s join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id where s.project_id = p_project_id and s.stg_site_id = d.matched_stg_id and s.include_yn = 'Y' and c.include_yn = 'Y')
         ))
         or (d.entity_level = 'SITE_USE' and (
           not exists (select 1 from xxcr_stg_site_uses u join xxcr_stg_sites s on s.stg_site_id = u.stg_site_id join xxcr_stg_customers c on c.stg_cust_id = u.stg_cust_id where u.project_id = p_project_id and u.stg_site_use_id = d.stg_row_id and u.include_yn = 'Y' and s.include_yn = 'Y' and c.include_yn = 'Y')
           or not exists (select 1 from xxcr_stg_site_uses u join xxcr_stg_sites s on s.stg_site_id = u.stg_site_id join xxcr_stg_customers c on c.stg_cust_id = u.stg_cust_id where u.project_id = p_project_id and u.stg_site_use_id = d.matched_stg_id and u.include_yn = 'Y' and s.include_yn = 'Y' and c.include_yn = 'Y')
         ))
       );

    -- 5.1 Customer-Level Intra-Batch Duplicates (Mathematically Lossless 4-Branch Hash-Blocked Matching)
    insert into xxcr_duplicates (
      project_id, entity_level, stg_row_id, account_number, site_ref_code,
      match_scope, match_rule, similarity_score,
      source_display, matched_display, matched_stg_id,
      dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
      resolution_action, detection_source, recommended_action, merged_yn
    )
    select project_id, entity_level, stg_row_id, account_number, null,
           match_scope, match_rule, similarity_score,
           source_display, matched_display, matched_stg_id,
           dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
           'OPEN', 'SQL', 'REVIEW', 'N'
      from (
        with cust_countries as (
          select /*+ materialize */ distinct
                 s.stg_cust_id,
                 upper(trim(s.tgt_country)) as country_code
            from xxcr_stg_sites s
           where s.project_id = p_project_id
             and s.include_yn = 'Y'
             and trim(s.tgt_country) is not null
        ),
        cust_ctry_agg as (
          select stg_cust_id,
                 count(*) as ctry_cnt,
                 case when count(*) = 1 then min(country_code) end as single_ctry
            from cust_countries
           group by stg_cust_id
        ),
        ranked_cust as (
          select /*+ materialize */
                 c.stg_cust_id,
                 c.tgt_account_number,
                 c.tgt_party_name,
                 c.tgt_account_name,
                 nvl(upper(trim(c.tgt_account_name)), '~') as acct_stream,
                 c.tgt_tax_reference,
                 c.norm_party_name,
                 substr(c.norm_party_name, 1, 1) as first_ch,
                 length(c.norm_party_name) as name_len,
                 nvl(c.src_open_ar_amt, 0) as open_ar_amt,
                 nvl(c.src_trx_cnt_recent, 0) as trx_cnt,
                 case
                   when upper(nvl(c.scope_class, '~')) like '%TEREX IC%'
                     or regexp_like(c.tgt_party_name, '(^|[^A-Z])(TEREX|GENIE)([^A-Z]|$)', 'i')
                   then 'Y' else 'N'
                 end as is_ic_yn,
                 nvl(ca.ctry_cnt, 0) as ctry_cnt,
                 ca.single_ctry,
                 row_number() over (
                   order by abs(nvl(c.src_open_ar_amt, 0)) desc,
                            nvl(c.src_trx_cnt_recent, 0) desc,
                            nvl(c.tgt_overall_credit_limit, 0) desc,
                            nvl(c.src_last_trx_date, date '1900-01-01') desc,
                            c.stg_cust_id asc
                 ) as surv_rnk
            from xxcr_stg_customers c
            left join cust_ctry_agg ca
              on ca.stg_cust_id = c.stg_cust_id
           where c.project_id = p_project_id
             and c.include_yn = 'Y'
             and c.norm_party_name is not null
        ),
        cand_pairs as (
          -- Branch 1: Exact Tax ID (hash join — allowed across countries & IC)
          select c1.stg_cust_id as stg_row_id, c1.tgt_account_number as account_number,
                 c1.tgt_party_name as c1_party_name, c1.tgt_account_name as c1_acct_name,
                 c2.tgt_account_number as c2_acct_num, c2.tgt_party_name as c2_party_name, c2.tgt_account_name as c2_acct_name,
                 c2.stg_cust_id as matched_stg_id,
                 c1.open_ar_amt as dup_open_ar_amt, c1.trx_cnt as dup_activity_cnt,
                 c2.open_ar_amt as survivor_open_ar_amt, c2.trx_cnt as survivor_activity_cnt,
                 'EXACT_TAX_ID' as match_rule, 100 as similarity_score, 1 as rule_prio, c2.surv_rnk
            from ranked_cust c1
            join ranked_cust c2
              on c2.acct_stream = c1.acct_stream
             and c2.tgt_tax_reference = c1.tgt_tax_reference
             and c2.surv_rnk < c1.surv_rnk
           where c1.tgt_tax_reference is not null
          union all
          -- Branch 2: Exact Normalized Party Name (requires overlapping site country when both have countries)
          select c1.stg_cust_id, c1.tgt_account_number,
                 c1.tgt_party_name, c1.tgt_account_name,
                 c2.tgt_account_number, c2.tgt_party_name, c2.tgt_account_name,
                 c2.stg_cust_id,
                 c1.open_ar_amt, c1.trx_cnt, c2.open_ar_amt, c2.trx_cnt,
                 'EXACT_NORM_PARTY_NAME', 100, 2, c2.surv_rnk
            from ranked_cust c1
            join ranked_cust c2
              on c2.acct_stream = c1.acct_stream
             and c2.norm_party_name = c1.norm_party_name
             and c2.surv_rnk < c1.surv_rnk
             and (
               c1.ctry_cnt = 0
               or c2.ctry_cnt = 0
               or (c1.single_ctry is not null and c2.single_ctry is not null and c1.single_ctry = c2.single_ctry)
               or ((c1.ctry_cnt > 1 or c2.ctry_cnt > 1) and exists (
                     select 1
                       from cust_countries cc1
                       join cust_countries cc2
                         on cc2.country_code = cc1.country_code
                      where cc1.stg_cust_id = c1.stg_cust_id
                        and cc2.stg_cust_id = c2.stg_cust_id
                   ))
             )
          union all
          -- Branch 3: Same First Character Fuzzy JW >= 88 (excludes TEREX IC; requires overlapping country)
          select c1.stg_cust_id, c1.tgt_account_number,
                 c1.tgt_party_name, c1.tgt_account_name,
                 c2.tgt_account_number, c2.tgt_party_name, c2.tgt_account_name,
                 c2.stg_cust_id,
                 c1.open_ar_amt, c1.trx_cnt, c2.open_ar_amt, c2.trx_cnt,
                 'FUZZY_PARTY_NAME',
                 utl_match.jaro_winkler_similarity(c1.norm_party_name, c2.norm_party_name),
                 3, c2.surv_rnk
            from ranked_cust c1
            join ranked_cust c2
              on c2.acct_stream = c1.acct_stream
             and c2.first_ch = c1.first_ch
             and c2.surv_rnk < c1.surv_rnk
             and c1.is_ic_yn = 'N'
             and c2.is_ic_yn = 'N'
             and c2.norm_party_name <> c1.norm_party_name
             and (
               c1.ctry_cnt = 0
               or c2.ctry_cnt = 0
               or (c1.single_ctry is not null and c2.single_ctry is not null and c1.single_ctry = c2.single_ctry)
               or ((c1.ctry_cnt > 1 or c2.ctry_cnt > 1) and exists (
                     select 1
                       from cust_countries cc1
                       join cust_countries cc2
                         on cc2.country_code = cc1.country_code
                      where cc1.stg_cust_id = c1.stg_cust_id
                        and cc2.stg_cust_id = c2.stg_cust_id
                   ))
             )
             and utl_match.jaro_winkler_similarity(c1.norm_party_name, c2.norm_party_name) >= 88
          union all
          -- Branch 4: Different First Character Fuzzy JW >= 88 (excludes TEREX IC; requires overlapping country)
          select c1.stg_cust_id, c1.tgt_account_number,
                 c1.tgt_party_name, c1.tgt_account_name,
                 c2.tgt_account_number, c2.tgt_party_name, c2.tgt_account_name,
                 c2.stg_cust_id,
                 c1.open_ar_amt, c1.trx_cnt, c2.open_ar_amt, c2.trx_cnt,
                 'FUZZY_PARTY_NAME',
                 utl_match.jaro_winkler_similarity(c1.norm_party_name, c2.norm_party_name),
                 3, c2.surv_rnk
            from ranked_cust c1
            join ranked_cust c2
              on c2.acct_stream = c1.acct_stream
             and c2.first_ch <> c1.first_ch
             and c2.surv_rnk < c1.surv_rnk
             and c1.is_ic_yn = 'N'
             and c2.is_ic_yn = 'N'
             and least(c1.name_len, c2.name_len) * 100 >= greatest(c1.name_len, c2.name_len) * 64
             and (
               c1.ctry_cnt = 0
               or c2.ctry_cnt = 0
               or (c1.single_ctry is not null and c2.single_ctry is not null and c1.single_ctry = c2.single_ctry)
               or ((c1.ctry_cnt > 1 or c2.ctry_cnt > 1) and exists (
                     select 1
                       from cust_countries cc1
                       join cust_countries cc2
                         on cc2.country_code = cc1.country_code
                      where cc1.stg_cust_id = c1.stg_cust_id
                        and cc2.stg_cust_id = c2.stg_cust_id
                   ))
             )
             and utl_match.jaro_winkler_similarity(c1.norm_party_name, c2.norm_party_name) >= 88
        )
        select p_project_id as project_id,
               'CUSTOMER' as entity_level,
               p.stg_row_id,
               p.account_number,
               'INTRA_BATCH' as match_scope,
               p.match_rule,
               p.similarity_score,
               p.account_number || ' - ' || p.c1_party_name ||
                 case when p.c1_acct_name is not null then ' (' || p.c1_acct_name || ')' end as source_display,
               p.c2_acct_num || ' - ' || p.c2_party_name ||
                 case when p.c2_acct_name is not null then ' (' || p.c2_acct_name || ')' end as matched_display,
               p.matched_stg_id,
               p.dup_open_ar_amt,
               p.dup_activity_cnt,
               p.survivor_open_ar_amt,
               p.survivor_activity_cnt,
               row_number() over (
                 partition by p.stg_row_id
                 order by p.rule_prio asc, p.similarity_score desc, p.surv_rnk asc
               ) as rn
          from cand_pairs p
         where not exists (
                 select 1 from xxcr_duplicates dk
                  where dk.project_id = p_project_id
                    and dk.entity_level = 'CUSTOMER'
                    and dk.resolution_action = 'KEEP_BOTH_OVERRIDE'
                    and ((dk.stg_row_id = p.stg_row_id and dk.matched_stg_id = p.matched_stg_id)
                      or (dk.stg_row_id = p.matched_stg_id and dk.matched_stg_id = p.stg_row_id))
               )
           and not exists (
                 select 1 from xxcr_duplicates d
                  where d.project_id = p_project_id
                    and d.entity_level = 'CUSTOMER'
                    and d.stg_row_id = p.stg_row_id
                    and d.resolution_action in ('EXCLUDE_DUPLICATE', 'REUSE_EXISTING', 'OPEN')
               )
      )
     where rn = 1;

    -- 5.2 Address / Site-Level Duplicates (Exact Normalized Address = 100% Priority -> Similarity Desc -> Survivor Activity Rank)
    insert into xxcr_duplicates (
      project_id, entity_level, stg_row_id, account_number, site_ref_code,
      match_scope, match_rule, similarity_score,
      source_display, matched_display, matched_stg_id,
      dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
      resolution_action, detection_source, recommended_action, merged_yn
    )
    select project_id, entity_level, stg_row_id, account_number, site_ref_code,
           match_scope, match_rule, similarity_score,
           source_display, matched_display, matched_stg_id,
           dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
           'OPEN', 'SQL', recommended_action, 'N'
      from (
        with ranked_sites as (
          select s.*,
                 (select count(*)
                    from xxcr_stg_site_uses su
                   where su.stg_site_id = s.stg_site_id
                     and su.include_yn = 'Y'
                     and su.tgt_primary_flag = 'Y') as prim_su_cnt,
                 row_number() over (
                   partition by s.stg_cust_id
                   order by abs(nvl(s.src_open_ar_amt, 0)) desc,
                            (nvl(s.src_trx_cnt_recent, 0) + nvl(s.src_open_so_cnt, 0)) desc,
                            (select count(*)
                               from xxcr_stg_site_uses su
                              where su.stg_site_id = s.stg_site_id
                                and su.include_yn = 'Y'
                                and su.tgt_primary_flag = 'Y') desc,
                            nvl(s.src_last_trx_date, date '1900-01-01') desc,
                            s.stg_site_id asc
                 ) as surv_rnk
            from xxcr_stg_sites s
            join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
           where s.project_id = p_project_id
             and s.include_yn = 'Y'
             and c.include_yn = 'Y'
        )
        select p_project_id as project_id,
               'ADDRESS_SITE' as entity_level,
               s1.stg_site_id as stg_row_id,
               s1.tgt_account_number as account_number,
               s1.site_ref_code,
               'INTRA_BATCH' as match_scope,
               case
                 when s1.norm_address_key = s2.norm_address_key then 'EXACT_NORMALIZED_ADDRESS'
                 else 'FUZZY_POSTAL_ADDRESS'
               end as match_rule,
               case
                 when s1.norm_address_key = s2.norm_address_key then 100
                 else utl_match.jaro_winkler_similarity(upper(s1.tgt_address1), upper(s2.tgt_address1))
               end as similarity_score,
               s1.site_ref_code || ' (PartySite ' || nvl(s1.tgt_party_site_number, 'NEW') || '): ' ||
                 s1.tgt_address1 || ', ' || s1.tgt_city || ' ' || s1.tgt_state || ' ' || s1.tgt_postal_code as source_display,
               s2.site_ref_code || ' (PartySite ' || nvl(s2.tgt_party_site_number, 'NEW') || '): ' ||
                 s2.tgt_address1 || ', ' || s2.tgt_city || ' ' || s2.tgt_state || ' ' || s2.tgt_postal_code as matched_display,
               s2.stg_site_id as matched_stg_id,
               nvl(s1.src_open_ar_amt, 0) as dup_open_ar_amt,
               nvl(s1.src_trx_cnt_recent, 0) + nvl(s1.src_open_so_cnt, 0) as dup_activity_cnt,
               nvl(s2.src_open_ar_amt, 0) as survivor_open_ar_amt,
               nvl(s2.src_trx_cnt_recent, 0) + nvl(s2.src_open_so_cnt, 0) as survivor_activity_cnt,
               case
                 when nvl(s1.src_open_ar_amt, 0) = 0 and nvl(s1.src_open_so_cnt, 0) = 0 then 'EXCLUDE_DUPLICATE'
                 else 'REVIEW'
               end as recommended_action,
               row_number() over (
                 partition by s1.stg_site_id
                 order by case when s1.norm_address_key = s2.norm_address_key then 1 else 2 end asc,
                          case when s1.norm_address_key = s2.norm_address_key then 100
                               else utl_match.jaro_winkler_similarity(upper(s1.tgt_address1), upper(s2.tgt_address1)) end desc,
                          s2.surv_rnk asc
               ) as rn
          from ranked_sites s1
          join ranked_sites s2
            on s2.stg_cust_id = s1.stg_cust_id
           and s2.surv_rnk < s1.surv_rnk
           and (
             (s1.norm_address_key is not null and s1.norm_address_key = s2.norm_address_key)
             or (
               nvl(s1.tgt_country, 'X') = nvl(s2.tgt_country, 'X')
               and nvl(upper(trim(s1.tgt_city)), 'X') = nvl(upper(trim(s2.tgt_city)), 'X')
               and nvl(upper(trim(s1.tgt_postal_code)), 'X') = nvl(upper(trim(s2.tgt_postal_code)), 'X')
               and utl_match.jaro_winkler_similarity(upper(s1.tgt_address1), upper(s2.tgt_address1)) >= 92
             )
           )
           and not exists (
             select 1 from xxcr_duplicates dk
              where dk.project_id = p_project_id
                and dk.entity_level = 'ADDRESS_SITE'
                and dk.resolution_action = 'KEEP_BOTH_OVERRIDE'
                and ((dk.stg_row_id = s1.stg_site_id and dk.matched_stg_id = s2.stg_site_id)
                  or (dk.stg_row_id = s2.stg_site_id and dk.matched_stg_id = s1.stg_site_id))
           )
         where not exists (
           select 1 from xxcr_duplicates d
            where d.project_id = p_project_id
              and d.entity_level = 'ADDRESS_SITE'
              and d.stg_row_id = s1.stg_site_id
              and d.resolution_action in ('EXCLUDE_DUPLICATE', 'REUSE_EXISTING', 'OPEN')
         )
      )
     where rn = 1;

    -- 5.3 Site-Use Duplicates (Same Customer + Same Site Use Code [BILL_TO / SHIP_TO] at Same Physical Address)
    insert into xxcr_duplicates (
      project_id, entity_level, stg_row_id, account_number, site_ref_code,
      match_scope, match_rule, similarity_score,
      source_display, matched_display, matched_stg_id,
      dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
      resolution_action, detection_source, recommended_action, merged_yn
    )
    select project_id, entity_level, stg_row_id, account_number, site_ref_code,
           match_scope, match_rule, similarity_score,
           source_display, matched_display, matched_stg_id,
           dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
           'OPEN', 'SQL', recommended_action, 'N'
      from (
        with ranked_su as (
          select su.stg_site_use_id,
                 su.stg_cust_id,
                 su.stg_site_id,
                 su.site_ref_code,
                 su.tgt_account_number,
                 su.tgt_site_use_code,
                 su.tgt_location_code,
                 su.tgt_primary_flag,
                 su.tgt_overall_credit_limit,
                 nvl(su.src_open_ar_amt, 0) as open_ar_amt,
                 nvl(su.src_open_so_cnt, 0) as open_so_cnt,
                 nvl(su.src_trx_cnt_recent, 0) + nvl(su.src_open_so_cnt, 0) as activity_cnt,
                 s.norm_address_key,
                 s.tgt_country,
                 s.tgt_address1,
                 s.tgt_city,
                 s.tgt_postal_code,
                 row_number() over (
                   partition by su.stg_cust_id, su.tgt_site_use_code
                   order by abs(nvl(su.src_open_ar_amt, 0)) desc,
                            (nvl(su.src_trx_cnt_recent, 0) + nvl(su.src_open_so_cnt, 0)) desc,
                            decode(nvl(su.tgt_primary_flag, 'N'), 'Y', 1, 0) desc,
                            nvl(su.tgt_overall_credit_limit, 0) desc,
                            nvl(su.src_last_trx_date, date '1900-01-01') desc,
                            su.stg_site_use_id asc
                 ) as surv_rnk
            from xxcr_stg_site_uses su
            join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
            join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
           where su.project_id = p_project_id
             and su.include_yn = 'Y'
             and s.include_yn = 'Y'
             and c.include_yn = 'Y'
        )
        select p_project_id as project_id,
               'SITE_USE' as entity_level,
               u1.stg_site_use_id as stg_row_id,
               u1.tgt_account_number as account_number,
               u1.site_ref_code,
               'INTRA_BATCH' as match_scope,
               case
                 when u1.stg_site_id = u2.stg_site_id then 'SAME_SITE_DUPLICATE_USE'
                 else 'SAME_ADDRESS_DUPLICATE_USE'
               end as match_rule,
               case
                 when u1.stg_site_id = u2.stg_site_id or u1.norm_address_key = u2.norm_address_key then 100
                 else utl_match.jaro_winkler_similarity(upper(u1.tgt_address1), upper(u2.tgt_address1))
               end as similarity_score,
               u1.tgt_site_use_code || ' Loc ' || u1.tgt_location_code || ' (' || u1.site_ref_code || '): ' ||
                 u1.tgt_address1 || ', ' || u1.tgt_city as source_display,
               u2.tgt_site_use_code || ' Loc ' || u2.tgt_location_code || ' (' || u2.site_ref_code || '): ' ||
                 u2.tgt_address1 || ', ' || u2.tgt_city as matched_display,
               u2.stg_site_use_id as matched_stg_id,
               u1.open_ar_amt as dup_open_ar_amt,
               u1.activity_cnt as dup_activity_cnt,
               u2.open_ar_amt as survivor_open_ar_amt,
               u2.activity_cnt as survivor_activity_cnt,
               case
                 when u1.open_ar_amt = 0 and u1.open_so_cnt = 0 then 'EXCLUDE_DUPLICATE'
                 else 'REVIEW'
               end as recommended_action,
               row_number() over (
                 partition by u1.stg_site_use_id
                 order by case
                            when u1.stg_site_id = u2.stg_site_id then 1
                            when u1.norm_address_key = u2.norm_address_key then 2
                            else 3
                          end asc,
                          case
                            when u1.stg_site_id = u2.stg_site_id or u1.norm_address_key = u2.norm_address_key then 100
                            else utl_match.jaro_winkler_similarity(upper(u1.tgt_address1), upper(u2.tgt_address1))
                          end desc,
                          u2.surv_rnk asc
               ) as rn
          from ranked_su u1
          join ranked_su u2
            on u2.stg_cust_id = u1.stg_cust_id
           and u2.tgt_site_use_code = u1.tgt_site_use_code
           and u2.surv_rnk < u1.surv_rnk
           and (
             u1.stg_site_id = u2.stg_site_id
             or (u1.norm_address_key is not null and u1.norm_address_key = u2.norm_address_key)
             or (
               nvl(u1.tgt_country, 'X') = nvl(u2.tgt_country, 'X')
               and nvl(upper(trim(u1.tgt_city)), 'X') = nvl(upper(trim(u2.tgt_city)), 'X')
               and nvl(upper(trim(u1.tgt_postal_code)), 'X') = nvl(upper(trim(u2.tgt_postal_code)), 'X')
               and utl_match.jaro_winkler_similarity(upper(u1.tgt_address1), upper(u2.tgt_address1)) >= 92
             )
           )
           and not exists (
             select 1 from xxcr_duplicates dk
              where dk.project_id = p_project_id
                and dk.entity_level = 'SITE_USE'
                and dk.resolution_action = 'KEEP_BOTH_OVERRIDE'
                and ((dk.stg_row_id = u1.stg_site_use_id and dk.matched_stg_id = u2.stg_site_use_id)
                  or (dk.stg_row_id = u2.stg_site_use_id and dk.matched_stg_id = u1.stg_site_use_id))
           )
         where not exists (
           select 1 from xxcr_duplicates d
            where d.project_id = p_project_id
              and d.entity_level = 'SITE_USE'
              and d.stg_row_id = u1.stg_site_use_id
              and d.resolution_action in ('EXCLUDE_DUPLICATE', 'REUSE_EXISTING', 'OPEN')
         )
      )
     where rn = 1;

    -- 5.4 Contact-Level Duplicates (Two-Pass: 4A Same-Person Clones -> EXCLUDE_DUPLICATE when safe; 4B Shared-Email Distinct People -> KEEP_BOTH_OVERRIDE)
    insert into xxcr_duplicates (
      project_id, entity_level, stg_row_id, account_number, site_ref_code,
      match_scope, match_rule, similarity_score,
      source_display, matched_display, matched_stg_id,
      dup_open_ar_amt, dup_activity_cnt, survivor_open_ar_amt, survivor_activity_cnt,
      resolution_action, detection_source, recommended_action, merged_yn
    )
    select project_id, entity_level, stg_row_id, account_number, site_ref_code,
           match_scope, match_rule, similarity_score,
           source_display, matched_display, matched_stg_id,
           0, 0, 0, 0, 'OPEN', 'SQL', recommended_action, 'N'
      from (
        with base_ct as (
          select ct.*,
                 lower(trim(ct.tgt_email_address)) as email_key,
                 upper(regexp_substr(trim(ct.tgt_first_name), '[^[:space:]]+', 1, 1)) as first_tok,
                 upper(trim(ct.tgt_last_name)) as last_key,
                 regexp_replace(ct.tgt_phone_number, '[^0-9]', '') as phone_digits,
                 regexp_replace(ct.tgt_mobile_number, '[^0-9]', '') as mobile_digits,
                 regexp_replace(ct.tgt_fax_number, '[^0-9]', '') as fax_digits,
                 case
                   when trim(ct.tgt_responsibilities) is null then 0
                   else regexp_count(trim(ct.tgt_responsibilities), ';') + 1
                 end as resp_cnt,
                 case
                   when lower(trim(ct.tgt_email_address)) is not null then
                     'E:' || lower(trim(ct.tgt_email_address)) || '|' || nvl(upper(regexp_substr(trim(ct.tgt_first_name), '[^[:space:]]+', 1, 1)), '~')
                   when trim(ct.tgt_first_name || ct.tgt_last_name) is not null then
                     'N:' || upper(trim(regexp_replace(trim(ct.tgt_first_name || ' ' || ct.tgt_last_name), '[[:space:]]+', ' ')))
                   else null
                 end as person_bucket
            from xxcr_stg_contacts ct
            join xxcr_stg_customers c on c.stg_cust_id = ct.stg_cust_id
            left join xxcr_stg_sites s on s.stg_site_id = ct.stg_site_id
           where ct.project_id = p_project_id
             and ct.include_yn = 'Y'
             and c.include_yn = 'Y'
             and (ct.stg_site_id is null or s.include_yn = 'Y')
        ),
        pass4a as (
          select b.*,
                 row_number() over (
                   partition by b.stg_cust_id, nvl(b.stg_site_id, -1), b.person_bucket
                   order by decode(nvl(b.tgt_primary_flag, 'N'), 'Y', 1, 0) desc,
                            case when b.last_key is not null then 1 else 0 end desc,
                            b.resp_cnt desc,
                            case when b.email_key is not null then 1 else 0 end desc,
                            case when b.phone_digits is not null then 1 else 0 end desc,
                            case when b.mobile_digits is not null then 1 else 0 end desc,
                            b.stg_contact_id asc
                 ) as rn_4a
            from base_ct b
           where b.person_bucket is not null
        ),
        pass4b as (
          select p.*,
                 row_number() over (
                   partition by p.stg_cust_id, nvl(p.stg_site_id, -1), p.email_key
                   order by decode(nvl(p.tgt_primary_flag, 'N'), 'Y', 1, 0) desc,
                            case when p.last_key is not null then 1 else 0 end desc,
                            p.resp_cnt desc,
                            p.stg_contact_id asc
                 ) as rn_4b
            from pass4a p
           where p.rn_4a = 1
             and p.email_key is not null
        )
        -- Pass 4A: Same-Person Clones on Same Account & Site
        select p_project_id as project_id,
               'CONTACT' as entity_level,
               ct1.stg_contact_id as stg_row_id,
               ct1.tgt_account_number as account_number,
               ct1.site_ref_code,
               'INTRA_BATCH' as match_scope,
               case
                 when ct1.email_key is not null and ct1.email_key = ct2.email_key
                 then 'SAME_PERSON_EMAIL_CLONE'
                 else 'SAME_CONTACT_ON_SITE'
               end as match_rule,
               100 as similarity_score,
               substrb(ct1.contact_ref_code || ' (' || ct1.site_ref_code || '): ' ||
                 trim(ct1.tgt_first_name || ' ' || ct1.tgt_last_name) || ' <' || nvl(ct1.tgt_email_address, ct1.tgt_phone_number) || '>'
                 || case when ct1.tgt_responsibilities is not null then ' [' || ct1.tgt_responsibilities || ']' end, 1, 490) as source_display,
               substrb(ct2.contact_ref_code || ' (' || ct2.site_ref_code || '): ' ||
                 trim(ct2.tgt_first_name || ' ' || ct2.tgt_last_name) || ' <' || nvl(ct2.tgt_email_address, ct2.tgt_phone_number) || '>'
                 || case when ct2.tgt_responsibilities is not null then ' [' || ct2.tgt_responsibilities || ']' end, 1, 490) as matched_display,
               ct2.stg_contact_id as matched_stg_id,
               case
                 when (ct1.last_key is null or ct1.last_key = ct2.last_key)
                  and (ct1.phone_digits is null or ct1.phone_digits = ct2.phone_digits)
                  and (ct1.mobile_digits is null or ct1.mobile_digits = ct2.mobile_digits)
                  and (ct1.fax_digits is null or ct1.fax_digits = ct2.fax_digits)
                  and (upper(trim(ct1.tgt_job_title)) is null or upper(trim(ct1.tgt_job_title)) = upper(trim(ct2.tgt_job_title)))
                  and xxcr_rollout_pkg.is_resp_subset_yn(ct1.tgt_responsibilities, ct2.tgt_responsibilities) = 'Y'
                 then 'EXCLUDE_DUPLICATE'
                 else 'KEEP_BOTH_OVERRIDE'
               end as recommended_action
          from pass4a ct1
          join pass4a ct2
            on ct2.stg_cust_id = ct1.stg_cust_id
           and nvl(ct2.stg_site_id, -1) = nvl(ct1.stg_site_id, -1)
           and ct2.person_bucket = ct1.person_bucket
           and ct2.rn_4a = 1
           and not exists (
             select 1 from xxcr_duplicates dk
              where dk.project_id = p_project_id
                and dk.entity_level = 'CONTACT'
                and dk.resolution_action = 'KEEP_BOTH_OVERRIDE'
                and ((dk.stg_row_id = ct1.stg_contact_id and dk.matched_stg_id = ct2.stg_contact_id)
                  or (dk.stg_row_id = ct2.stg_contact_id and dk.matched_stg_id = ct1.stg_contact_id))
           )
         where ct1.rn_4a > 1
           and not exists (
             select 1 from xxcr_duplicates d
              where d.project_id = p_project_id
                and d.entity_level = 'CONTACT'
                and d.stg_row_id = ct1.stg_contact_id
                and d.resolution_action in ('EXCLUDE_DUPLICATE', 'REUSE_EXISTING', 'OPEN')
           )
        union all
        -- Pass 4B: Shared-Email Distinct People (Survivors Only -> 1 clean review row per distinct person)
        select p_project_id as project_id,
               'CONTACT' as entity_level,
               ct1.stg_contact_id as stg_row_id,
               ct1.tgt_account_number as account_number,
               ct1.site_ref_code,
               'INTRA_BATCH' as match_scope,
               'SHARED_EMAIL_DIFF_PERSON' as match_rule,
               100 as similarity_score,
               substrb(ct1.contact_ref_code || ' (' || ct1.site_ref_code || '): ' ||
                 trim(ct1.tgt_first_name || ' ' || ct1.tgt_last_name) || ' <' || ct1.tgt_email_address || '>'
                 || case when ct1.tgt_responsibilities is not null then ' [' || ct1.tgt_responsibilities || ']' end, 1, 490) as source_display,
               substrb(ct2.contact_ref_code || ' (' || ct2.site_ref_code || '): ' ||
                 trim(ct2.tgt_first_name || ' ' || ct2.tgt_last_name) || ' <' || ct2.tgt_email_address || '>'
                 || case when ct2.tgt_responsibilities is not null then ' [' || ct2.tgt_responsibilities || ']' end, 1, 490) as matched_display,
               ct2.stg_contact_id as matched_stg_id,
               'KEEP_BOTH_OVERRIDE' as recommended_action
          from pass4b ct1
          join pass4b ct2
            on ct2.stg_cust_id = ct1.stg_cust_id
           and nvl(ct2.stg_site_id, -1) = nvl(ct1.stg_site_id, -1)
           and ct2.email_key = ct1.email_key
           and ct2.rn_4b = 1
           and not exists (
             select 1 from xxcr_duplicates dk
              where dk.project_id = p_project_id
                and dk.entity_level = 'CONTACT'
                and dk.resolution_action = 'KEEP_BOTH_OVERRIDE'
                and ((dk.stg_row_id = ct1.stg_contact_id and dk.matched_stg_id = ct2.stg_contact_id)
                  or (dk.stg_row_id = ct2.stg_contact_id and dk.matched_stg_id = ct1.stg_contact_id))
           )
         where ct1.rn_4b > 1
           and not exists (
             select 1 from xxcr_duplicates d
              where d.project_id = p_project_id
                and d.entity_level = 'CONTACT'
                and d.stg_row_id = ct1.stg_contact_id
                and d.resolution_action in ('EXCLUDE_DUPLICATE', 'REUSE_EXISTING', 'OPEN')
           )
      );

    -- 5.5 Re-stamp SQL+AI detection_source & AI recommended_action from existing AI suggestions
    update xxcr_duplicates d
       set d.detection_source = 'SQL+AI',
           d.recommended_action = (
             select s.suggested_action
               from xxcr_ai_dup_suggestions s
              where s.project_id = d.project_id
                and s.entity_level = d.entity_level
                and s.stg_row_id = d.stg_row_id
                and s.matched_stg_id = d.matched_stg_id
                and s.status in ('NEW', 'APPLIED', 'RULE')
                and s.suggested_action is not null
              fetch first 1 row only
           )
     where d.project_id = p_project_id
       and d.detection_source = 'SQL'
       and exists (
         select 1
           from xxcr_ai_dup_suggestions s
          where s.project_id = d.project_id
            and s.entity_level = d.entity_level
            and s.stg_row_id = d.stg_row_id
            and s.matched_stg_id = d.matched_stg_id
            and s.status in ('NEW', 'APPLIED', 'RULE')
            and s.suggested_action is not null
       );

    -- Stamp Duplicate Counts AND Explicit Dup Role (Set-Based Single-Pass MERGE per Entity Level)
    merge into xxcr_stg_customers c
    using (
      with d_agg as (
        select row_id,
               sum(open_cnt) as open_cnt,
               max(excl_dup_flag) as excl_dup_flag,
               max(dup_surv_id) as dup_surv_id,
               sum(surv_cnt) as surv_cnt
          from (
            select d.stg_row_id as row_id,
                   case when d.resolution_action = 'OPEN' then 1 else 0 end as open_cnt,
                   case when d.resolution_action = 'EXCLUDE_DUPLICATE' then 1 else 0 end as excl_dup_flag,
                   case when d.resolution_action = 'OPEN' then d.matched_stg_id end as dup_surv_id,
                   0 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'CUSTOMER'
               and d.resolution_action in ('OPEN', 'EXCLUDE_DUPLICATE')
            union all
            select d.matched_stg_id as row_id,
                   1 as open_cnt,
                   0 as excl_dup_flag,
                   null as dup_surv_id,
                   1 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'CUSTOMER'
               and d.resolution_action = 'OPEN'
               and d.matched_stg_id is not null
          )
         group by row_id
      )
      select c0.stg_cust_id,
             nvl(a.open_cnt, 0) as dup_count,
             case
               when c0.include_yn = 'N' then
                 case when nvl(a.excl_dup_flag, 0) > 0 then 'EXCLUDED (DUPLICATE)' else 'EXCLUDED' end
               when a.dup_surv_id is not null then
                 'DUPLICATE -> Acct ' || c_surv.tgt_account_number
               when nvl(a.surv_cnt, 0) > 0 then
                 'SURVIVOR (' || a.surv_cnt || ' dup)'
               else 'UNIQUE'
             end as dup_role
        from xxcr_stg_customers c0
        left join d_agg a on a.row_id = c0.stg_cust_id
        left join xxcr_stg_customers c_surv on c_surv.stg_cust_id = a.dup_surv_id
       where c0.project_id = p_project_id
    ) src
    on (c.stg_cust_id = src.stg_cust_id)
    when matched then update
       set c.dup_count = src.dup_count,
           c.dup_role  = src.dup_role
     where nvl(c.dup_count, -1) <> src.dup_count
        or nvl(c.dup_role, '~') <> nvl(src.dup_role, '~');

    merge into xxcr_stg_sites s
    using (
      with d_agg as (
        select row_id,
               sum(open_cnt) as open_cnt,
               max(excl_dup_flag) as excl_dup_flag,
               max(dup_surv_id) as dup_surv_id,
               sum(surv_cnt) as surv_cnt
          from (
            select d.stg_row_id as row_id,
                   case when d.resolution_action = 'OPEN' then 1 else 0 end as open_cnt,
                   case when d.resolution_action = 'EXCLUDE_DUPLICATE' then 1 else 0 end as excl_dup_flag,
                   case when d.resolution_action = 'OPEN' then d.matched_stg_id end as dup_surv_id,
                   0 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'ADDRESS_SITE'
               and d.resolution_action in ('OPEN', 'EXCLUDE_DUPLICATE')
            union all
            select d.matched_stg_id as row_id,
                   1 as open_cnt,
                   0 as excl_dup_flag,
                   null as dup_surv_id,
                   1 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'ADDRESS_SITE'
               and d.resolution_action = 'OPEN'
               and d.matched_stg_id is not null
          )
         group by row_id
      )
      select s0.stg_site_id,
             nvl(a.open_cnt, 0) as dup_count,
             case
               when s0.include_yn = 'N' then
                 case when nvl(a.excl_dup_flag, 0) > 0 then 'EXCLUDED (DUPLICATE)' else 'EXCLUDED' end
               when a.dup_surv_id is not null then
                 'DUPLICATE -> ' || s_surv.site_ref_code
               when nvl(a.surv_cnt, 0) > 0 then
                 'SURVIVOR (' || a.surv_cnt || ' dup)'
               else 'UNIQUE'
             end as dup_role
        from xxcr_stg_sites s0
        left join d_agg a on a.row_id = s0.stg_site_id
        left join xxcr_stg_sites s_surv on s_surv.stg_site_id = a.dup_surv_id
       where s0.project_id = p_project_id
    ) src
    on (s.stg_site_id = src.stg_site_id)
    when matched then update
       set s.dup_count = src.dup_count,
           s.dup_role  = src.dup_role
     where nvl(s.dup_count, -1) <> src.dup_count
        or nvl(s.dup_role, '~') <> nvl(src.dup_role, '~');

    merge into xxcr_stg_site_uses su
    using (
      with d_agg as (
        select row_id,
               sum(open_cnt) as open_cnt,
               max(excl_dup_flag) as excl_dup_flag,
               max(dup_surv_id) as dup_surv_id,
               sum(surv_cnt) as surv_cnt
          from (
            select d.stg_row_id as row_id,
                   case when d.resolution_action = 'OPEN' then 1 else 0 end as open_cnt,
                   case when d.resolution_action = 'EXCLUDE_DUPLICATE' then 1 else 0 end as excl_dup_flag,
                   case when d.resolution_action = 'OPEN' then d.matched_stg_id end as dup_surv_id,
                   0 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'SITE_USE'
               and d.resolution_action in ('OPEN', 'EXCLUDE_DUPLICATE')
            union all
            select d.matched_stg_id as row_id,
                   1 as open_cnt,
                   0 as excl_dup_flag,
                   null as dup_surv_id,
                   1 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'SITE_USE'
               and d.resolution_action = 'OPEN'
               and d.matched_stg_id is not null
          )
         group by row_id
      )
      select u0.stg_site_use_id,
             nvl(a.open_cnt, 0) as dup_count,
             case
               when u0.include_yn = 'N' then
                 case when nvl(a.excl_dup_flag, 0) > 0 then 'EXCLUDED (DUPLICATE)' else 'EXCLUDED' end
               when a.dup_surv_id is not null then
                 'DUPLICATE -> ' || u_surv.site_ref_code || ' (Loc ' || u_surv.tgt_location_code || ')'
               when nvl(a.surv_cnt, 0) > 0 then
                 'SURVIVOR (' || a.surv_cnt || ' dup)'
               else 'UNIQUE'
             end as dup_role
        from xxcr_stg_site_uses u0
        left join d_agg a on a.row_id = u0.stg_site_use_id
        left join xxcr_stg_site_uses u_surv on u_surv.stg_site_use_id = a.dup_surv_id
       where u0.project_id = p_project_id
    ) src
    on (su.stg_site_use_id = src.stg_site_use_id)
    when matched then update
       set su.dup_count = src.dup_count,
           su.dup_role  = src.dup_role
     where nvl(su.dup_count, -1) <> src.dup_count
        or nvl(su.dup_role, '~') <> nvl(src.dup_role, '~');

    merge into xxcr_stg_contacts ct
    using (
      with d_agg as (
        select row_id,
               sum(open_cnt) as open_cnt,
               max(is_dup_flag) as is_dup_flag,
               sum(surv_cnt) as surv_cnt
          from (
            select d.stg_row_id as row_id,
                   1 as open_cnt,
                   1 as is_dup_flag,
                   0 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'CONTACT'
               and d.resolution_action = 'OPEN'
            union all
            select d.matched_stg_id as row_id,
                   1 as open_cnt,
                   0 as is_dup_flag,
                   1 as surv_cnt
              from xxcr_duplicates d
             where d.project_id = p_project_id
               and d.entity_level = 'CONTACT'
               and d.resolution_action = 'OPEN'
               and d.matched_stg_id is not null
          )
         group by row_id
      )
      select ct0.stg_contact_id,
             nvl(a.open_cnt, 0) as dup_count,
             case
               when ct0.include_yn = 'N' then 'EXCLUDED'
               when nvl(a.is_dup_flag, 0) > 0 then 'DUPLICATE'
               when nvl(a.surv_cnt, 0) > 0 then 'SURVIVOR'
               else 'UNIQUE'
             end as dup_role
        from xxcr_stg_contacts ct0
        left join d_agg a on a.row_id = ct0.stg_contact_id
       where ct0.project_id = p_project_id
    ) src
    on (ct.stg_contact_id = src.stg_contact_id)
    when matched then update
       set ct.dup_count = src.dup_count,
           ct.dup_role  = src.dup_role
     where nvl(ct.dup_count, -1) <> src.dup_count
        or nvl(ct.dup_role, '~') <> nvl(src.dup_role, '~');

    if p_bump_rev then
      update xxcr_projects
         set last_dup_scan_at  = systimestamp,
             snapshot_revision = nvl(snapshot_revision, 0) + 1,
             updated_at        = systimestamp
       where project_id = p_project_id;
    else
      update xxcr_projects
         set last_dup_scan_at = systimestamp,
             updated_at       = systimestamp
       where project_id = p_project_id;
    end if;
    xxcr_ctx_pkg.end_system_update;
  exception
    when others then
      xxcr_ctx_pkg.end_system_update;
      raise;
  end find_duplicates;

  function dup_scan_status(p_project_id in number) return varchar2 is
    l_proj       xxcr_projects%rowtype;
    l_job        varchar2(128);
    l_custs      number := 0;
    l_open       number := 0;
    l_last_ev    varchar2(60);
    l_err_detail varchar2(1000);
  begin
    if p_project_id is null then
      return null;
    end if;
    if sys_context('APEX$SESSION', 'APP_USER') is not null
       and not xxcr_security_pkg.can_view_project(p_project_id) then
      raise_application_error(-20545, 'Access denied to project ' || p_project_id || '.');
    end if;

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id;
    exception
      when no_data_found then
        return 'Project not found.';
    end;

    select count(*) into l_custs from xxcr_stg_customers where project_id = p_project_id;
    l_job := dup_scan_job_name(p_project_id);

    for r_job in (
      select state, last_start_date
        from user_scheduler_jobs
       where job_name = l_job
         and state in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED')
    ) loop
      declare
        l_step varchar2(400) := get_bg_progress_note(p_project_id);
      begin
        return 'DUPLICATE SCAN IS RUNNING IN BACKGROUND ('
               || to_char(l_custs, 'FM999G999') || ' customers'
               || case
                    when r_job.last_start_date is not null then
                      ', started ' || to_char(r_job.last_start_date at time zone 'UTC', 'HH24:MI:SS') || ' UTC'
                  end
               || ')' || case when l_step is not null then ' — ' || l_step end
               || ' — Updates automatically when finished.';
      end;
    end loop;

    begin
      select event_code, details
        into l_last_ev, l_err_detail
        from xxcr_access_audit
       where project_id = p_project_id
         and event_code in ('DUP_SCAN_STARTED', 'DUP_SCAN_COMPLETED', 'DUP_SCAN_FAILED')
       order by audit_id desc
       fetch first 1 row only;
    exception
      when no_data_found then
        l_last_ev    := null;
        l_err_detail := null;
    end;

    if l_last_ev = 'DUP_SCAN_FAILED' then
      return 'LAST BACKGROUND DUPLICATE SCAN FAILED — '
             || substr(nvl(l_err_detail, 'Check Activity Log or click "1. Scan for Duplicates" to retry.'), 1, 320);
    elsif l_last_ev = 'DUP_SCAN_STARTED' then
      return 'LAST BACKGROUND DUPLICATE SCAN STOPPED EARLY — Click "1. Scan for Duplicates" to retry.';
    end if;

    select count(*)
      into l_open
      from xxcr_duplicates
     where project_id = p_project_id
       and resolution_action = 'OPEN';

    return 'Duplicate Scan ('
           || to_char(l_custs, 'FM999G999') || ' customers, '
           || case when l_custs > 1000 then 'Background mode > 1,000' else 'Instant mode <= 1,000' end
           || '): '
           || case
                when l_proj.last_dup_scan_at is not null then
                  'Last run ' || format_relative_age(l_proj.last_dup_scan_at) || ' — '
                else
                  'Not run yet — '
              end
           || to_char(l_open, 'FM999G999') || ' open pair(s)';
  end dup_scan_status;

  procedure run_dup_scan_job(
    p_project_id in number,
    p_run_as     in varchar2 default null
  ) is
    l_created  boolean := false;
    l_cust_cnt number := 0;
    l_open_cnt number := 0;
    l_err      varchar2(1000);
  begin
    if sys_context('APEX$SESSION', 'APP_USER') is null then
      if trim(p_run_as) is null then
        raise_application_error(-20520, 'Background duplicate scan requires p_run_as (APP_USER) when invoked outside APEX.');
      end if;
      apex_session.create_session(
        p_app_id   => 600,
        p_page_id  => 40,
        p_username => upper(trim(p_run_as))
      );
      l_created := true;
    end if;

    if p_project_id is null or not xxcr_security_pkg.can_edit_data(p_project_id) then
      raise_application_error(-20520, 'Data Editor or Rollout Administrator access is required to run duplicate scans.');
    end if;

    g_in_dup_scan_job    := true;
    g_active_bg_job_type := 'DUP_SCAN';
    select count(*) into l_cust_cnt from xxcr_stg_customers where project_id = p_project_id;
    set_bg_progress(p_project_id, 'DUP_SCAN', 'Step 1/2: Scanning ' || to_char(l_cust_cnt, 'FM999G999') || ' customers, addresses, site uses & contacts for duplicates...', true);
    dbms_application_info.set_module('XXCR_DUPSCAN', 'P' || trunc(p_project_id) || ':FIND_DUPS');
    find_duplicates(p_project_id => p_project_id, p_bump_rev => true);

    set_bg_progress(p_project_id, 'DUP_SCAN', 'Step 2/2: Refreshing 4-stage validation & EBS target checks...');
    dbms_application_info.set_module('XXCR_DUPSCAN', 'P' || trunc(p_project_id) || ':VALIDATE');
    validate_project(p_project_id);

    select count(*) into l_cust_cnt from xxcr_stg_customers where project_id = p_project_id;
    select count(*) into l_open_cnt from xxcr_duplicates where project_id = p_project_id and resolution_action = 'OPEN';
    commit;

    g_in_dup_scan_job    := false;
    g_active_bg_job_type := null;
    clear_bg_progress(p_project_id);
    dbms_application_info.set_module(null, null);

    xxcr_security_pkg.log_security_event(
      p_event_code => 'DUP_SCAN_COMPLETED',
      p_project_id => p_project_id,
      p_details    => 'Mode=BACKGROUND; Customers=' || l_cust_cnt || '; OpenPairs=' || l_open_cnt
    );

    if l_created then
      apex_session.delete_session;
      l_created := false;
    end if;
  exception
    when others then
      g_in_dup_scan_job    := false;
      g_active_bg_job_type := null;
      clear_bg_progress(p_project_id);
      l_err := substr(sqlerrm || ' | ' || dbms_utility.format_error_backtrace, 1, 1000);
      rollback;
      begin
        xxcr_security_pkg.log_security_event(
          p_event_code => 'DUP_SCAN_FAILED',
          p_project_id => p_project_id,
          p_details    => l_err
        );
      exception
        when others then
          null;
      end;
      dbms_application_info.set_module(null, null);
      if l_created then
        begin
          apex_session.delete_session;
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end run_dup_scan_job;

  procedure start_or_run_dup_scan(
    p_project_id   in  number,
    p_mode         out varchar2,
    p_message      out varchar2,
    p_bg_threshold in  number default 1000
  ) is
    l_user        varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_proj        xxcr_projects%rowtype;
    l_threshold   number := greatest(nvl(trunc(p_bg_threshold), 1000), 0);
    l_cust_cnt    number := 0;
    l_open_cnt    number := 0;
    l_job         varchar2(128);
    l_stale_cnt   pls_integer := 0;
    l_started_log boolean := false;
    l_job_created boolean := false;
  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_edit_data(p_project_id)) then
      raise_application_error(-20520, 'Data Editor or Rollout Administrator access on the active project is required to scan for duplicates.');
    end if;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    select count(*)
      into l_cust_cnt
      from xxcr_stg_customers
     where project_id = p_project_id;

    if l_cust_cnt <= l_threshold then
      p_mode := 'SYNC';
      find_duplicates(p_project_id => p_project_id, p_bump_rev => true);
      validate_project(p_project_id);
      select count(*)
        into l_open_cnt
        from xxcr_duplicates
       where project_id = p_project_id
         and resolution_action = 'OPEN';
      xxcr_security_pkg.log_security_event(
        p_event_code => 'DUP_SCAN_COMPLETED',
        p_project_id => p_project_id,
        p_details    => 'Mode=SYNC; Customers=' || l_cust_cnt || '; OpenPairs=' || l_open_cnt
      );
      p_message := 'Duplicate scan complete (' || to_char(l_cust_cnt, 'FM999G999')
                   || ' customer(s), instant mode): found '
                   || to_char(l_open_cnt, 'FM999G999') || ' possible duplicate pair(s).';
      return;
    end if;

    -- Large project (> threshold): run in background via DBMS_SCHEDULER
    if l_user is null or not regexp_like(l_user, '^[A-Z0-9][A-Z0-9._@-]*$') then
      raise_application_error(-20521, 'Unexpected APEX username for background duplicate scan job.');
    end if;

    p_mode := 'BACKGROUND';
    l_job  := dup_scan_job_name(p_project_id);

    select count(*)
      into l_stale_cnt
      from user_scheduler_jobs
     where job_name = l_job
       and state not in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');
    if l_stale_cnt > 0 then
      begin
        dbms_scheduler.drop_job(job_name => l_job, force => false);
      exception
        when others then
          null;
      end;
    end if;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'DUP_SCAN_STARTED',
      p_project_id => p_project_id,
      p_details    => 'Job=' || l_job || '; Customers=' || l_cust_cnt || '; Threshold=' || l_threshold
    );
    l_started_log := true;
    set_bg_progress(p_project_id, 'DUP_SCAN', 'Queued background duplicate scan (' || to_char(l_cust_cnt, 'FM999G999') || ' customers)...', true);
    commit;

    dbms_scheduler.create_job(
      job_name            => l_job,
      job_type            => 'STORED_PROCEDURE',
      job_action          => 'XXCR_ROLLOUT_PKG.RUN_DUP_SCAN_JOB',
      number_of_arguments => 2,
      enabled             => false,
      auto_drop           => true,
      comments            => 'App 600 background duplicate scan & validation for project ' || p_project_id || ' (' || l_proj.project_code || ')'
    );
    l_job_created := true;
    dbms_scheduler.set_job_argument_value(l_job, 1, to_char(p_project_id));
    dbms_scheduler.set_job_argument_value(l_job, 2, l_user);
    dbms_scheduler.enable(l_job);
    l_job_created := false;

    p_message := 'Large project (' || to_char(l_cust_cnt, 'FM999G999')
                 || ' customers > ' || to_char(l_threshold, 'FM999G999')
                 || '): duplicate scan & validation started in the background. Live progress updates automatically above.';
  exception
    when others then
      if l_job_created then
        begin
          dbms_scheduler.drop_job(job_name => l_job, force => false);
        exception
          when others then
            null;
        end;
      end if;
      if l_started_log then
        begin
          xxcr_security_pkg.log_security_event(
            p_event_code => 'DUP_SCAN_FAILED',
            p_project_id => p_project_id,
            p_details    => substr('Job launch failed: ' || sqlerrm, 1, 1000)
          );
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end start_or_run_dup_scan;

  procedure resolve_duplicate(
    p_dup_id in number,
    p_action in varchar2,
    p_note   in varchar2 default null,
    p_rescan in boolean  default true
  ) is
    l_dup           xxcr_duplicates%rowtype;
    l_raw_act       varchar2(60)  := upper(trim(p_action));
    l_action        varchar2(40);
    l_prev_action   varchar2(40);
    l_user          varchar2(100) := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
    l_needs_cascade boolean := false;
    l_needs_sync    boolean := false;
    l_needs_email_sync boolean := false;
  begin
    if l_raw_act in ('KEEP_BOTH', 'KEEP_BOTH_OVERRIDE') then
      l_action := 'KEEP_BOTH_OVERRIDE';
    elsif l_raw_act in ('REUSE_SURVIVOR_ADDRESS', 'REUSE_EXISTING') then
      l_action := 'REUSE_EXISTING';
    elsif l_raw_act in ('EXCLUDE_DUPLICATE', 'OPEN') then
      l_action := l_raw_act;
    else
      raise_application_error(
        -20541,
        'Invalid duplicate resolution action "' || substr(nvl(p_action, '<NULL>'), 1, 60)
        || '". Allowed values: EXCLUDE_DUPLICATE, REUSE_SURVIVOR_ADDRESS, KEEP_BOTH, OPEN.'
      );
    end if;

    select * into l_dup from xxcr_duplicates where dup_id = p_dup_id;
    lock_project_row(l_dup.project_id);
    l_prev_action := l_dup.resolution_action;

    if l_action = 'REUSE_EXISTING' and l_dup.entity_level <> 'ADDRESS_SITE' then
      raise_application_error(
        -20542,
        'REUSE_SURVIVOR_ADDRESS / REUSE_EXISTING is only supported on ADDRESS_SITE duplicate rows (not '
        || l_dup.entity_level || ').'
      );
    end if;

    update xxcr_duplicates
       set resolution_action = l_action,
           resolution_note   = substr(p_note, 1, 500),
           resolved_by       = case when l_action = 'OPEN' then null else l_user end,
           resolved_at       = case when l_action = 'OPEN' then null else systimestamp end,
           merged_yn         = case when l_action = 'OPEN' then 'N' else 'Y' end,
           merged_at         = case when l_action = 'OPEN' then null else systimestamp end
     where dup_id = p_dup_id;

    -- Clean reversal when moving away from EXCLUDE_DUPLICATE (only restores rows excluded as DUPLICATE)
    if l_prev_action = 'EXCLUDE_DUPLICATE' and l_action <> 'EXCLUDE_DUPLICATE' then
      if l_dup.entity_level = 'CUSTOMER' then
        update xxcr_stg_customers
           set include_yn      = 'Y',
               action_code     = 'EXTEND_OU',
               excluded_reason = null,
               updated_at      = systimestamp
         where stg_cust_id = l_dup.stg_row_id
           and excluded_reason = 'DUPLICATE';
      elsif l_dup.entity_level = 'ADDRESS_SITE' then
        update xxcr_stg_sites
           set include_yn      = 'Y',
               excluded_reason = null,
               updated_at      = systimestamp
         where stg_site_id = l_dup.stg_row_id
           and excluded_reason = 'DUPLICATE';
      elsif l_dup.entity_level = 'SITE_USE' then
        update xxcr_stg_site_uses
           set include_yn      = 'Y',
               excluded_reason = null,
               updated_at      = systimestamp
         where stg_site_use_id = l_dup.stg_row_id
           and excluded_reason = 'DUPLICATE';
      elsif l_dup.entity_level = 'CONTACT' then
        update xxcr_stg_contacts
           set include_yn      = 'Y',
               excluded_reason = null,
               updated_at      = systimestamp
         where stg_contact_id = l_dup.stg_row_id
           and excluded_reason = 'DUPLICATE';
      end if;
      l_needs_cascade := true;
    end if;

    -- Clean reversal when moving away from REUSE_EXISTING (restores untouched original src_* address)
    if l_prev_action = 'REUSE_EXISTING' and l_action <> 'REUSE_EXISTING' and l_dup.entity_level = 'ADDRESS_SITE' then
      update xxcr_stg_sites
         set tgt_reuse_party_site_id = null,
             tgt_reuse_location_id   = null,
             tgt_party_site_number   = src_party_site_number,
             tgt_country             = src_country,
             tgt_address1            = src_address1,
             tgt_address2            = src_address2,
             tgt_address3            = src_address3,
             tgt_address4            = src_address4,
             tgt_city                = src_city,
             tgt_state               = src_state,
             tgt_province            = src_province,
             tgt_county              = src_county,
             tgt_postal_code         = src_postal_code,
             norm_address_key        = normalize_address_key(src_country, src_address1, src_city, src_state, src_postal_code),
             address_mode            = case when src_party_site_id is not null then 'REUSE_PARTY_SITE' else 'NEW_ADDRESS' end,
             addr_changed_yn         = 'N',
             updated_at              = systimestamp
       where stg_site_id = l_dup.stg_row_id;
      l_needs_sync := true;
      l_needs_email_sync := true;
    end if;

    -- Apply new target decision
    if l_action = 'EXCLUDE_DUPLICATE' then
      if l_dup.entity_level = 'CUSTOMER' then
        update xxcr_stg_customers
           set include_yn      = 'N',
               action_code     = 'SKIP',
               excluded_reason = 'DUPLICATE',
               updated_at      = systimestamp
         where stg_cust_id = l_dup.stg_row_id;
      elsif l_dup.entity_level = 'ADDRESS_SITE' then
        update xxcr_stg_sites
           set include_yn      = 'N',
               excluded_reason = 'DUPLICATE',
               updated_at      = systimestamp
         where stg_site_id = l_dup.stg_row_id;
      elsif l_dup.entity_level = 'SITE_USE' then
        update xxcr_stg_site_uses
           set include_yn      = 'N',
               excluded_reason = 'DUPLICATE',
               updated_at      = systimestamp
         where stg_site_use_id = l_dup.stg_row_id;
      elsif l_dup.entity_level = 'CONTACT' then
        update xxcr_stg_contacts
           set include_yn      = 'N',
               excluded_reason = 'DUPLICATE',
               updated_at      = systimestamp
         where stg_contact_id = l_dup.stg_row_id;
      end if;
      l_needs_cascade := true;
    elsif l_action = 'REUSE_EXISTING' and l_dup.entity_level = 'ADDRESS_SITE' and l_dup.matched_stg_id is not null then
      for r_surv in (
        select src_party_site_id, src_party_site_number, src_location_id,
               tgt_reuse_party_site_id, tgt_reuse_location_id, tgt_party_site_number,
               address_mode,
               tgt_country, tgt_address1, tgt_address2, tgt_address3, tgt_address4,
               tgt_city, tgt_state, tgt_province, tgt_county, tgt_postal_code
          from xxcr_stg_sites
         where stg_site_id = l_dup.matched_stg_id
      ) loop
        declare
          l_reuse_ps_id  number;
          l_reuse_loc_id number;
          l_reuse_ps_num varchar2(30);
        begin
          -- Resolve chained/edited survivors cleanly; NEVER overwrite candidate src_addr_hash
          l_reuse_ps_id := coalesce(
            r_surv.tgt_reuse_party_site_id,
            case when r_surv.address_mode = 'REUSE_PARTY_SITE' then r_surv.src_party_site_id end
          );
          l_reuse_loc_id := coalesce(
            r_surv.tgt_reuse_location_id,
            case when r_surv.address_mode = 'REUSE_PARTY_SITE' then r_surv.src_location_id end
          );
          l_reuse_ps_num := coalesce(r_surv.tgt_party_site_number, r_surv.src_party_site_number);

          update xxcr_stg_sites
             set tgt_reuse_party_site_id = l_reuse_ps_id,
                 tgt_reuse_location_id   = l_reuse_loc_id,
                 tgt_party_site_number   = l_reuse_ps_num,
                 tgt_country             = r_surv.tgt_country,
                 tgt_address1            = r_surv.tgt_address1,
                 tgt_address2            = r_surv.tgt_address2,
                 tgt_address3            = r_surv.tgt_address3,
                 tgt_address4            = r_surv.tgt_address4,
                 tgt_city                = r_surv.tgt_city,
                 tgt_state               = r_surv.tgt_state,
                 tgt_province            = r_surv.tgt_province,
                 tgt_county              = r_surv.tgt_county,
                 tgt_postal_code         = r_surv.tgt_postal_code,
                 norm_address_key        = normalize_address_key(
                                             r_surv.tgt_country, r_surv.tgt_address1,
                                             r_surv.tgt_city, r_surv.tgt_state, r_surv.tgt_postal_code
                                           ),
                 address_mode            = case when l_reuse_ps_id is not null then 'REUSE_PARTY_SITE' else 'NEW_ADDRESS' end,
                 addr_changed_yn         = case when l_reuse_ps_id is not null then 'N' else 'Y' end,
                 updated_at              = systimestamp
           where stg_site_id = l_dup.stg_row_id;
        end;
      end loop;
      l_needs_sync := true;
      l_needs_email_sync := true;
    end if;

    if nvl(p_rescan, true) then
      if l_needs_cascade then
        cascade_exclusions(p_project_id => l_dup.project_id, p_import_id => null);
      end if;
      if l_needs_sync or l_needs_cascade then
        sync_deltas(l_dup.project_id);
      end if;
      if l_needs_email_sync then
        refresh_site_delivery_emails(p_project_id => l_dup.project_id, p_stg_site_id => l_dup.stg_row_id);
      end if;
      find_duplicates(l_dup.project_id);
      validate_project(l_dup.project_id);
    end if;
  end resolve_duplicate;

  procedure auto_exclude_dormant_duplicates(
    p_project_id   in number,
    p_excluded_cnt out number
  ) is
    l_cnt_sites pls_integer := 0;
    l_cnt_su    pls_integer := 0;
    l_cnt_ct    pls_integer := 0;
    l_user      varchar2(100) := coalesce(sys_context('APEX$SESSION','APP_USER'), user);
  begin
    lock_project_row(p_project_id);
    -- 1. Exclude Dormant Duplicate Sites ($0 Open AR and 0 Open Sales Orders across the entire site)
    update xxcr_stg_sites s
       set s.include_yn      = 'N',
           s.excluded_reason = 'DUPLICATE',
           s.updated_at      = systimestamp
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and nvl(s.src_open_ar_amt, 0) = 0
       and nvl(s.src_open_so_cnt, 0) = 0
       and exists (
         select 1 from xxcr_duplicates d
          where d.project_id = p_project_id
            and d.entity_level = 'ADDRESS_SITE'
            and d.stg_row_id = s.stg_site_id
            and d.resolution_action = 'OPEN'
       );
    l_cnt_sites := sql%rowcount;

    update xxcr_duplicates d
       set d.resolution_action = 'EXCLUDE_DUPLICATE',
           d.resolution_note   = 'Auto-excluded duplicate site ($0 Open AR, 0 Open Sales Orders)',
           d.resolved_by       = l_user,
           d.resolved_at       = systimestamp,
           d.merged_yn         = 'Y',
           d.merged_at         = systimestamp
     where d.project_id = p_project_id
       and d.entity_level = 'ADDRESS_SITE'
       and d.resolution_action = 'OPEN'
       and exists (
         select 1 from xxcr_stg_sites s
          where s.stg_site_id = d.stg_row_id
            and s.include_yn = 'N'
       );

    -- Cascade site exclusions down to child Site Uses and Contacts first
    cascade_exclusions(p_project_id => p_project_id, p_import_id => null);

    -- 2. Exclude Remaining Dormant Duplicate Site Uses ($0 Open AR and 0 Open Sales Orders)
    update xxcr_stg_site_uses su
       set su.include_yn      = 'N',
           su.excluded_reason = 'DUPLICATE',
           su.updated_at      = systimestamp
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and nvl(su.src_open_ar_amt, 0) = 0
       and nvl(su.src_open_so_cnt, 0) = 0
       and exists (
         select 1 from xxcr_duplicates d
          where d.project_id = p_project_id
            and d.entity_level = 'SITE_USE'
            and d.stg_row_id = su.stg_site_use_id
            and d.resolution_action = 'OPEN'
       );
    l_cnt_su := sql%rowcount;

    update xxcr_duplicates d
       set d.resolution_action = 'EXCLUDE_DUPLICATE',
           d.resolution_note   = 'Auto-excluded dormant duplicate site use ($0 Open AR, 0 Open Sales Orders)',
           d.resolved_by       = l_user,
           d.resolved_at       = systimestamp,
           d.merged_yn         = 'Y',
           d.merged_at         = systimestamp
     where d.project_id = p_project_id
       and d.entity_level = 'SITE_USE'
       and d.resolution_action = 'OPEN'
       and exists (
         select 1 from xxcr_stg_site_uses su
          where su.stg_site_use_id = d.stg_row_id
            and su.include_yn = 'N'
       );

    -- 3. Exclude Verbatim-Clone Contact Duplicates Only (Never exclude distinct-person/phone rows)
    update xxcr_stg_contacts ct
       set ct.include_yn      = 'N',
           ct.excluded_reason = 'DUPLICATE',
           ct.updated_at      = systimestamp
     where ct.project_id = p_project_id
       and ct.include_yn = 'Y'
       and exists (
         select 1 from xxcr_duplicates d
          where d.project_id = p_project_id
            and d.entity_level = 'CONTACT'
            and d.stg_row_id = ct.stg_contact_id
            and d.resolution_action = 'OPEN'
            and d.recommended_action = 'EXCLUDE_DUPLICATE'
       );
    l_cnt_ct := sql%rowcount;

    update xxcr_duplicates d
       set d.resolution_action = 'EXCLUDE_DUPLICATE',
           d.resolution_note   = 'Auto-excluded verbatim duplicate contact clone on site',
           d.resolved_by       = l_user,
           d.resolved_at       = systimestamp,
           d.merged_yn         = 'Y',
           d.merged_at         = systimestamp
     where d.project_id = p_project_id
       and d.entity_level = 'CONTACT'
       and d.resolution_action = 'OPEN'
       and d.recommended_action = 'EXCLUDE_DUPLICATE'
       and exists (
         select 1 from xxcr_stg_contacts ct
          where ct.stg_contact_id = d.stg_row_id
            and ct.include_yn = 'N'
       );

    p_excluded_cnt := l_cnt_sites + l_cnt_su + l_cnt_ct;

    find_duplicates(p_project_id);
    validate_project(p_project_id);
  end auto_exclude_dormant_duplicates;

  ------------------------------------------------------------------------------
  -- 6. 4-Stage Validation Phase Engine & Maker-Checker Finance Acknowledgements
  ------------------------------------------------------------------------------
  procedure refresh_val_rollup(p_project_id in number, p_stamp_validated_yn in varchar2 default 'N') is
    l_began  boolean := false;
    l_val_ts timestamp with time zone;
  begin
    xxcr_ctx_pkg.begin_system_update;
    l_began := true;

    update xxcr_stg_contacts ct
       set val_error_count = (
             select count(*) from xxcr_val_errors e
              where e.project_id = p_project_id
                and e.entity_level = 'CONTACT'
                and e.stg_row_id = ct.stg_contact_id
                and e.severity in ('ERROR', 'WARNING')
           ),
           val_status = coalesce((
             select case
                      when sum(case when e.severity = 'ERROR' then 1 else 0 end) > 0 then 'ERROR'
                      when sum(case when e.severity = 'WARNING' and e.ack_yn = 'N' then 1 else 0 end) > 0 then 'WARNING'
                      else 'VALID'
                    end
               from xxcr_val_errors e
              where e.project_id = p_project_id and e.entity_level = 'CONTACT' and e.stg_row_id = ct.stg_contact_id
           ), 'VALID')
     where ct.project_id = p_project_id;

    update xxcr_stg_site_uses su
       set val_error_count = (
             select count(*) from xxcr_val_errors e
              where e.project_id = p_project_id
                and e.severity in ('ERROR', 'WARNING')
                and (
                  (e.entity_level = 'SITE_USE' and e.stg_row_id = su.stg_site_use_id)
                  or (e.entity_level = 'PAYMENT_INSTR' and exists (
                        select 1 from xxcr_stg_payment_instr pmt
                         where pmt.stg_pmt_id = e.stg_row_id
                           and pmt.stg_site_use_id = su.stg_site_use_id
                           and pmt.include_yn = 'Y'
                      ))
                  or (e.entity_level = 'PROFILE_AMT' and exists (
                        select 1 from xxcr_stg_profile_amts pa
                         where pa.stg_prof_amt_id = e.stg_row_id
                           and pa.stg_site_use_id = su.stg_site_use_id
                           and pa.include_yn = 'Y'
                      ))
                )
           ),
           val_status = coalesce((
             select case
                      when sum(case when e.severity = 'ERROR' then 1 else 0 end) > 0 then 'ERROR'
                      when sum(case when e.severity = 'WARNING' and e.ack_yn = 'N' then 1 else 0 end) > 0 then 'WARNING'
                      else 'VALID'
                    end
               from xxcr_val_errors e
              where e.project_id = p_project_id
                and (
                  (e.entity_level = 'SITE_USE' and e.stg_row_id = su.stg_site_use_id)
                  or (e.entity_level = 'PAYMENT_INSTR' and exists (
                        select 1 from xxcr_stg_payment_instr pmt
                         where pmt.stg_pmt_id = e.stg_row_id
                           and pmt.stg_site_use_id = su.stg_site_use_id
                           and pmt.include_yn = 'Y'
                      ))
                  or (e.entity_level = 'PROFILE_AMT' and exists (
                        select 1 from xxcr_stg_profile_amts pa
                         where pa.stg_prof_amt_id = e.stg_row_id
                           and pa.stg_site_use_id = su.stg_site_use_id
                           and pa.include_yn = 'Y'
                      ))
                )
           ), 'VALID')
     where su.project_id = p_project_id;

    update xxcr_stg_sites s
       set val_error_count = (
             select count(*) from xxcr_val_errors e
              where e.project_id = p_project_id and e.entity_level = 'SITE' and e.stg_row_id = s.stg_site_id
           ) + (
             select nvl(sum(su.val_error_count), 0) from xxcr_stg_site_uses su
              where su.stg_site_id = s.stg_site_id and su.include_yn = 'Y'
           ),
           val_status = case
             when exists (
               select 1 from xxcr_val_errors e
                where e.project_id = p_project_id and e.entity_level = 'SITE' and e.stg_row_id = s.stg_site_id and e.severity = 'ERROR'
             ) or exists (
               select 1 from xxcr_stg_site_uses su
                where su.stg_site_id = s.stg_site_id and su.include_yn = 'Y' and su.val_status = 'ERROR'
             ) then 'ERROR'
             when exists (
               select 1 from xxcr_val_errors e
                where e.project_id = p_project_id and e.entity_level = 'SITE' and e.stg_row_id = s.stg_site_id and e.severity = 'WARNING' and e.ack_yn = 'N'
             ) or exists (
               select 1 from xxcr_stg_site_uses su
                where su.stg_site_id = s.stg_site_id and su.include_yn = 'Y' and su.val_status = 'WARNING'
             ) then 'WARNING'
             else 'VALID'
           end
     where s.project_id = p_project_id;

    -- All-or-Nothing Hierarchy Rollup to Customer Level (including Account-level PAYMENT_INSTR, PROFILE_AMT, ACCT_RELATE & CONTACT)
    update xxcr_stg_customers c
       set val_error_count = (
             select count(*) from xxcr_val_errors e
              where e.project_id = p_project_id
                and e.severity in ('ERROR', 'WARNING')
                and (
                  (e.entity_level = 'CUSTOMER' and e.stg_row_id = c.stg_cust_id)
                  or (e.entity_level = 'PAYMENT_INSTR' and exists (
                        select 1 from xxcr_stg_payment_instr pmt
                         where pmt.stg_pmt_id = e.stg_row_id
                           and pmt.stg_cust_id = c.stg_cust_id
                           and pmt.stg_site_use_id is null
                           and pmt.include_yn = 'Y'
                      ))
                  or (e.entity_level = 'PROFILE_AMT' and exists (
                        select 1 from xxcr_stg_profile_amts pa
                         where pa.stg_prof_amt_id = e.stg_row_id
                           and pa.stg_cust_id = c.stg_cust_id
                           and pa.stg_site_use_id is null
                           and pa.include_yn = 'Y'
                      ))
                  or (e.entity_level = 'ACCT_RELATE' and exists (
                        select 1 from xxcr_stg_acct_relates rel
                         where rel.stg_relate_id = e.stg_row_id
                           and rel.stg_cust_id = c.stg_cust_id
                           and rel.include_yn = 'Y'
                      ))
                )
           ) + (
             select nvl(sum(s.val_error_count), 0) from xxcr_stg_sites s
              where s.stg_cust_id = c.stg_cust_id and s.include_yn = 'Y'
           ) + (
             select nvl(sum(ct.val_error_count), 0) from xxcr_stg_contacts ct
              where ct.stg_cust_id = c.stg_cust_id and ct.include_yn = 'Y'
           ),
           val_status = case
             when exists (
               select 1 from xxcr_val_errors e
                where e.project_id = p_project_id
                  and e.severity = 'ERROR'
                  and (
                    (e.entity_level = 'CUSTOMER' and e.stg_row_id = c.stg_cust_id)
                    or (e.entity_level = 'PAYMENT_INSTR' and exists (
                          select 1 from xxcr_stg_payment_instr pmt
                           where pmt.stg_pmt_id = e.stg_row_id
                             and pmt.stg_cust_id = c.stg_cust_id
                             and pmt.stg_site_use_id is null
                             and pmt.include_yn = 'Y'
                        ))
                    or (e.entity_level = 'PROFILE_AMT' and exists (
                          select 1 from xxcr_stg_profile_amts pa
                           where pa.stg_prof_amt_id = e.stg_row_id
                             and pa.stg_cust_id = c.stg_cust_id
                             and pa.stg_site_use_id is null
                             and pa.include_yn = 'Y'
                        ))
                    or (e.entity_level = 'ACCT_RELATE' and exists (
                          select 1 from xxcr_stg_acct_relates rel
                           where rel.stg_relate_id = e.stg_row_id
                             and rel.stg_cust_id = c.stg_cust_id
                             and rel.include_yn = 'Y'
                        ))
                  )
             ) or exists (
               select 1 from xxcr_stg_sites s
                where s.stg_cust_id = c.stg_cust_id and s.include_yn = 'Y' and s.val_status = 'ERROR'
             ) or exists (
               select 1 from xxcr_stg_contacts ct
                where ct.stg_cust_id = c.stg_cust_id and ct.include_yn = 'Y' and ct.val_status = 'ERROR'
             ) then 'ERROR'
             when exists (
               select 1 from xxcr_val_errors e
                where e.project_id = p_project_id
                  and e.severity = 'WARNING'
                  and e.ack_yn = 'N'
                  and (
                    (e.entity_level = 'CUSTOMER' and e.stg_row_id = c.stg_cust_id)
                    or (e.entity_level = 'PAYMENT_INSTR' and exists (
                          select 1 from xxcr_stg_payment_instr pmt
                           where pmt.stg_pmt_id = e.stg_row_id
                             and pmt.stg_cust_id = c.stg_cust_id
                             and pmt.stg_site_use_id is null
                             and pmt.include_yn = 'Y'
                        ))
                    or (e.entity_level = 'PROFILE_AMT' and exists (
                          select 1 from xxcr_stg_profile_amts pa
                           where pa.stg_prof_amt_id = e.stg_row_id
                             and pa.stg_cust_id = c.stg_cust_id
                             and pa.stg_site_use_id is null
                             and pa.include_yn = 'Y'
                        ))
                    or (e.entity_level = 'ACCT_RELATE' and exists (
                          select 1 from xxcr_stg_acct_relates rel
                           where rel.stg_relate_id = e.stg_row_id
                             and rel.stg_cust_id = c.stg_cust_id
                             and rel.include_yn = 'Y'
                        ))
                  )
             ) or exists (
               select 1 from xxcr_stg_sites s
                where s.stg_cust_id = c.stg_cust_id and s.include_yn = 'Y' and s.val_status = 'WARNING'
             ) or exists (
               select 1 from xxcr_stg_contacts ct
                where ct.stg_cust_id = c.stg_cust_id and ct.include_yn = 'Y' and ct.val_status = 'WARNING'
             ) then 'WARNING'
             else 'VALID'
           end
     where c.project_id = p_project_id;

    if p_stamp_validated_yn = 'Y' then
      l_val_ts := systimestamp;
      update xxcr_projects
         set last_validate_at = l_val_ts,
             status = case when status = 'DRAFT' then 'VALIDATED' else status end,
             updated_at = l_val_ts
       where project_id = p_project_id;
    end if;

    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end refresh_val_rollup;

  function format_val401_invalid_value(
    p_country in varchar2, p_addr1 in varchar2, p_addr2 in varchar2,
    p_addr3 in varchar2, p_addr4 in varchar2, p_city in varchar2,
    p_state in varchar2, p_province in varchar2, p_county in varchar2, p_postal in varchar2
  ) return varchar2 deterministic is
    l_framed varchar2(32767);
    l_hash   varchar2(64);

    function frame_field(p_value in varchar2) return varchar2 is
      l_value varchar2(32767) := trim(p_value);
    begin
      return nvl(to_char(length(l_value)), 'N') || ':' || l_value || '|';
    end frame_field;
  begin
    l_framed := frame_field(p_country) || frame_field(p_addr1) || frame_field(p_addr2) ||
                frame_field(p_addr3) || frame_field(p_addr4) || frame_field(p_city) ||
                frame_field(p_state) || frame_field(p_province) || frame_field(p_county) ||
                frame_field(p_postal);
    select rawtohex(standard_hash(l_framed, 'SHA256')) into l_hash from dual;
    return substrb(trim(p_addr1) || ', ' || trim(p_city) ||
                   case when trim(p_postal) is not null then ' ' || trim(p_postal) end ||
                   ' (' || trim(p_country) || ')', 1, 420) || ' [#' || substr(l_hash, 1, 16) || ']';
  end format_val401_invalid_value;

  procedure validate_project(p_project_id in number) is
    l_proj xxcr_projects%rowtype;
    l_link varchar2(128);
    type r_ack_snap is record (
      ack_by varchar2(100),
      ack_at timestamp with time zone
    );
    type t_ack_map is table of r_ack_snap index by varchar2(1000);
    l_ack_map    t_ack_map;
    l_ack_key    varchar2(1000);
    l_bsv_pos    pls_integer := 1;
    l_eff_org_id   number;
    l_ou_sev       varchar2(10);
    l_tgt_ou_cnt   pls_integer := 0;
    l_began        boolean := false;
  begin
    xxcr_ctx_pkg.begin_system_update;
    l_began := true;
    if g_active_bg_job_type is not null then
      set_bg_progress(p_project_id, g_active_bg_job_type, 'Validating GL accounts & Target-OU rules against Oracle EBS...');
    end if;
    select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    l_link := normalize_db_link(l_proj.db_link_name);
    assert_db_link_exists(l_link);

    -- H1: Snapshot existing Finance Acknowledgements before refreshing findings
    for r_ack in (
      select entity_level, stg_row_id, error_code, column_name, invalid_value, ack_by, ack_at
        from xxcr_val_errors
       where project_id = p_project_id
         and ack_yn = 'Y'
    ) loop
      l_ack_key := r_ack.entity_level || '|' || r_ack.stg_row_id || '|' || r_ack.error_code
                   || '|' || nvl(r_ack.column_name, '~') || '|' || substr(nvl(r_ack.invalid_value, '~'), 1, 500);
      l_ack_map(l_ack_key).ack_by := r_ack.ack_by;
      l_ack_map(l_ack_key).ack_at := r_ack.ack_at;
    end loop;

    delete from xxcr_val_errors where project_id = p_project_id;

    -- =========================================================================
    -- STAGE 1: Structural & Mandatory Field Validation
    -- =========================================================================
    -- Included customers must extend an existing EBS account and party.
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '1_STRUCTURAL', 'CUSTOMER', c.stg_cust_id, c.tgt_account_number,
           'ACTION_CODE', c.action_code, 'ERROR', 'VAL-100',
           'Included customers must use EXTEND_OU and have an existing EBS account and party.',
           'Use EXTEND_OU with a source customer account and party, or exclude the customer.'
      from xxcr_stg_customers c
     where c.project_id = p_project_id
       and c.include_yn = 'Y'
       and (c.action_code <> 'EXTEND_OU' or c.src_cust_account_id is null or c.src_party_id is null);

    -- 1.1 Customer Mandatory Fields
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '1_STRUCTURAL', 'CUSTOMER', stg_cust_id, tgt_account_number,
           'TGT_PARTY_NAME', tgt_party_name, 'ERROR', 'VAL-101',
           'Party Name is mandatory for all included customers.',
           'Correct the party name in EBS and reload the customer, or exclude the customer.'
      from xxcr_stg_customers
     where project_id = p_project_id
       and include_yn = 'Y'
       and trim(tgt_party_name) is null;

    -- 1.2 Site Mandatory Address Fields
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '1_STRUCTURAL', 'SITE', stg_site_id, tgt_account_number, site_ref_code,
           'TGT_ADDRESS1 / TGT_COUNTRY', nvl(tgt_country, 'NULL') || ' / ' || nvl(tgt_address1, 'NULL'),
           'ERROR', 'VAL-102',
           'Country (2-char ISO) and Address Line 1 are mandatory for every included Customer Site.',
           'Enter a valid 2-character Country code and Street Address 1.'
      from xxcr_stg_sites
     where project_id = p_project_id
       and include_yn = 'Y'
       and (trim(tgt_country) is null or length(trim(tgt_country)) <> 2 or trim(tgt_address1) is null);

    -- =========================================================================
    -- STAGE 2: Cross-Tab Referential & Hierarchy Rules
    -- =========================================================================
    -- 2.1 Customer with zero included Sites
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '2_HIERARCHY', 'CUSTOMER', c.stg_cust_id, c.tgt_account_number,
           'SITES', '0 Included Sites', 'ERROR', 'VAL-201',
           'Customer has no included Sites to create in Target Operating Unit.',
           'Include at least one Site in Tab 2 or exclude this Customer.'
      from xxcr_stg_customers c
     where c.project_id = p_project_id
       and c.include_yn = 'Y'
       and not exists (
         select 1 from xxcr_stg_sites s
          where s.stg_cust_id = c.stg_cust_id
            and s.include_yn = 'Y'
       );

    -- 2.2 Multiple Primary Flags for the same Site Use Code under one Customer
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '2_HIERARCHY', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_PRIMARY_FLAG', su.tgt_site_use_code || ' (Primary=Y)', 'ERROR', 'VAL-202',
           'Multiple Primary ' || su.tgt_site_use_code || ' site uses found for Customer ' || su.tgt_account_number || ' in Target OU.',
           'Ensure only one site use per Site_Use_Code has Primary_Flag = ''Y'' per customer.'
      from xxcr_stg_site_uses su
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and su.tgt_primary_flag = 'Y'
       and exists (
         select 1 from xxcr_stg_site_uses su2
          where su2.project_id = su.project_id
            and su2.stg_cust_id = su.stg_cust_id
            and su2.include_yn = 'Y'
            and su2.tgt_site_use_code = su.tgt_site_use_code
            and su2.tgt_primary_flag = 'Y'
            and su2.stg_site_use_id <> su.stg_site_use_id
       );

    -- 2.3 Non-BILL_TO site uses referencing a Bill_To_Location_Code not in included BILL_TO rows (L-03)
    -- When Target OU is set & distinct, Target-OU-aware ERROR VAL-203 runs after VAL-313 using Target-OU BILL_TO lookup.
    if l_proj.tgt_org_id is null or l_proj.tgt_org_id = l_proj.src_org_id then
      insert into xxcr_val_errors (
        project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
        column_name, invalid_value, severity, error_code, error_message, suggested_fix
      )
      select p_project_id, '2_HIERARCHY', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
             'TGT_BILL_TO_LOCATION_CODE', su.tgt_bill_to_location_code, 'WARNING', 'VAL-203',
             su.tgt_site_use_code || ' references Bill-To Location ''' || su.tgt_bill_to_location_code || ''' which is not in the included BILL_TO rows for this customer.',
             'Include the referenced BILL_TO site use or clear TGT_BILL_TO_LOCATION_CODE.'
        from xxcr_stg_site_uses su
        join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id and s.include_yn = 'Y'
        join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id and c.include_yn = 'Y'
       where su.project_id = p_project_id
         and su.include_yn = 'Y'
         and su.tgt_site_use_code <> 'BILL_TO'
         and trim(su.tgt_bill_to_location_code) is not null
         and not exists (
           select 1
             from xxcr_stg_site_uses bt
             join xxcr_stg_sites bt_s on bt_s.stg_site_id = bt.stg_site_id and bt_s.include_yn = 'Y'
            where bt.project_id = su.project_id
              and bt.stg_cust_id = su.stg_cust_id
              and bt.include_yn = 'Y'
              and bt.tgt_site_use_code = 'BILL_TO'
              and trim(bt.tgt_location_code) = trim(su.tgt_bill_to_location_code)
         );
    end if;

    -- =========================================================================
    -- STAGE 3: Target Legal Entity, Ledger & Operating Unit EBS Rules
    -- =========================================================================
    -- 3.1 BILL_TO Missing Receivable GL Account
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_GL_REC_CONCAT', su.tgt_gl_rec_concat, 'ERROR', 'VAL-301',
           'BILL_TO Site Use requires a valid Receivable GL Account (TGT_GL_REC_CONCAT).',
           'Populate TGT_GL_REC_CONCAT with a valid 9-segment account for Target Ledger ' || nvl(l_proj.tgt_ledger_name, '(TBD)') || '.'
      from xxcr_stg_site_uses su
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and su.tgt_site_use_code = 'BILL_TO'
       and trim(su.tgt_gl_rec_concat) is null;

    -- 3.2 Target Legal Entity Balancing Segment Value (BSV) Mismatch on ALL 4 GL Accounts (Dynamic GL_BALANCING Segment)
    if l_proj.tgt_bsv is not null then
      l_bsv_pos := get_balancing_segment_num(coalesce(l_proj.tgt_coa_id, l_proj.src_coa_id), l_link);
      insert into xxcr_val_errors (
        project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
        column_name, invalid_value, severity, error_code, error_message, suggested_fix
      )
      select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', g.stg_site_use_id, g.tgt_account_number, g.site_ref_code,
             g.col_name, g.gl_concat, 'ERROR', 'VAL-302',
             g.col_label || ' Balancing Segment (Segment ' || l_bsv_pos || ') '''
             || get_gl_segment(g.gl_concat, l_bsv_pos)
             || ''' does not match Target Legal Entity BSV ''' || l_proj.tgt_bsv || '''.',
             'Run "Apply Target BSV Remapping" or update Segment ' || l_bsv_pos || ' to ' || l_proj.tgt_bsv || '.'
        from (
          select stg_site_use_id, tgt_account_number, site_ref_code,
                 'TGT_GL_REC_CONCAT' as col_name, 'Receivable GL Account' as col_label, upper(trim(tgt_gl_rec_concat)) as gl_concat
            from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_rec_concat) is not null
          union all
          select stg_site_use_id, tgt_account_number, site_ref_code,
                 'TGT_GL_REV_CONCAT', 'Revenue GL Account', upper(trim(tgt_gl_rev_concat))
            from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_rev_concat) is not null
          union all
          select stg_site_use_id, tgt_account_number, site_ref_code,
                 'TGT_GL_TAX_CONCAT', 'Tax GL Account', upper(trim(tgt_gl_tax_concat))
            from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_tax_concat) is not null
          union all
          select stg_site_use_id, tgt_account_number, site_ref_code,
                 'TGT_GL_FREIGHT_CONCAT', 'Freight GL Account', upper(trim(tgt_gl_freight_concat))
            from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_freight_concat) is not null
        ) g
       where get_gl_segment(g.gl_concat, l_bsv_pos) is not null
         and get_gl_segment(g.gl_concat, l_bsv_pos) <> upper(trim(l_proj.tgt_bsv));
    end if;

    -- 3.3BILL_TO Missing Payment Terms
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_PAYMENT_TERM_NAME', su.tgt_payment_term_name, 'WARNING', 'VAL-303',
           'BILL_TO Site Use has no Payment Term specified (will inherit from Customer Profile).',
           'Specify a Target OU Payment Term on BILL_TO or verify Account Profile Payment Term.'
      from xxcr_stg_site_uses su
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and su.tgt_site_use_code = 'BILL_TO'
       and trim(su.tgt_payment_term_name) is null;

    if l_proj.tgt_org_id is not null then
      if l_proj.src_org_id = l_proj.tgt_org_id then
        insert into xxcr_val_errors (
          project_id, val_stage, entity_level, stg_row_id, column_name, invalid_value,
          severity, error_code, error_message, suggested_fix
        ) values (
          p_project_id, '3_EBS_TARGET_RULES', 'PROJECT', p_project_id, 'TGT_ORG_ID', to_char(l_proj.tgt_org_id),
          'ERROR', 'VAL-300', 'Source and Target Operating Units must differ.',
          'Select a Target Operating Unit different from Source Operating Unit ' || l_proj.src_org_id || '.'
        );
      end if;

      select count(*)
        into l_tgt_ou_cnt
        from xxcr_ebs_ou_cache c
       where c.db_link_name = l_link
         and c.org_id = l_proj.tgt_org_id
         and c.chart_of_accounts_id is not null;

      if l_tgt_ou_cnt = 0 or l_proj.tgt_coa_id is null then
        insert into xxcr_val_errors (
          project_id, val_stage, entity_level, stg_row_id, column_name, invalid_value,
          severity, error_code, error_message, suggested_fix
        ) values (
          p_project_id, '3_EBS_TARGET_RULES', 'PROJECT', p_project_id, 'TGT_ORG_ID', to_char(l_proj.tgt_org_id),
          'ERROR', 'VAL-300', 'Target Operating Unit is unavailable in EBS link ' || l_link || ' or has no Target Chart of Accounts.',
          'Refresh the EBS Business Unit list and select an active Target Operating Unit for ' || l_link || '.'
        );
      end if;

      -- 2.4 All-'N' primary SITE_USE group on a customer without an active primary in Target OU
      execute immediate replace(q'~
        insert into xxcr_val_errors (
          project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
          column_name, invalid_value, severity, error_code, error_message, suggested_fix
        )
        select :project_id, '2_HIERARCHY', 'SITE_USE', g.stg_site_use_id, g.tgt_account_number, g.site_ref_code,
               'TGT_PRIMARY_FLAG', g.tgt_site_use_code || ' (Primary=N)', 'ERROR', 'VAL-204',
               'All included ' || g.tgt_site_use_code || ' site uses have Primary=N and no active primary exists in Target OU ' || :tgt_org_id || '; TCA would auto-promote a secondary site use.',
               'Set Primary Flag = Y on the intended primary ' || g.tgt_site_use_code || ' site use for this customer.'
          from (
            select su.stg_site_use_id, su.stg_cust_id, su.tgt_account_number, su.site_ref_code,
                   su.tgt_site_use_code, c.src_cust_account_id,
                   max(nvl(su.tgt_primary_flag, 'N')) over (partition by su.stg_cust_id, su.tgt_site_use_code) as max_prim
              from xxcr_stg_site_uses su
              join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
              join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
             where su.project_id = :project_id
               and su.include_yn = 'Y'
               and s.include_yn = 'Y'
               and c.include_yn = 'Y'
               and c.action_code = 'EXTEND_OU'
          ) g
         where g.max_prim <> 'Y'
           and not exists (
             select /*+ driving_site(hcasa) */ 1
               from apps.hz_cust_acct_sites_all@#LINK# hcasa,
                    apps.hz_cust_site_uses_all@#LINK# hcsua
              where hcasa.cust_account_id = g.src_cust_account_id
                and hcasa.org_id = :tgt_org_id
                and hcasa.status = 'A'
                and hcsua.cust_acct_site_id = hcasa.cust_acct_site_id
                and hcsua.org_id = :tgt_org_id
                and hcsua.site_use_code = g.tgt_site_use_code
                and hcsua.status = 'A'
                and hcsua.primary_flag = 'Y'
           )
      ~', '@#LINK#', '@' || lower(l_link))
        using p_project_id, l_proj.tgt_org_id, p_project_id, l_proj.tgt_org_id, l_proj.tgt_org_id;
    end if;

    if l_proj.tgt_org_id is not null and trim(l_proj.tgt_bsv) is null then
      insert into xxcr_val_errors (
        project_id, val_stage, entity_level, stg_row_id, column_name,
        severity, error_code, error_message, suggested_fix
      ) values (
        p_project_id, '3_EBS_TARGET_RULES', 'PROJECT', p_project_id, 'TGT_BSV',
        'ERROR', 'VAL-301', 'Target Company Code / BSV is required when Target Business Unit is set.',
        'Enter the Target Company Code / BSV in the project settings.'
      );
    end if;

    -- 3.4 H4: Instance reference values, with OU scope for order types, tax codes and receipt methods.
    l_eff_org_id := coalesce(l_proj.tgt_org_id, l_proj.src_org_id);
    l_ou_sev     := case when l_proj.tgt_org_id is not null then 'ERROR' else 'WARNING' end;

    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_ORDER_TYPE_NAME', su.tgt_order_type_name, l_ou_sev, 'VAL-304',
           'Order Type "' || su.tgt_order_type_name || '" is not active in effective Operating Unit (' || l_eff_org_id || ').',
           'Select an active OM Order Type valid for OU ' || l_eff_org_id || '.'
      from xxcr_stg_site_uses su
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and trim(su.tgt_order_type_name) is not null
       and not exists (
         select 1 from xxcr_ebs_ref_lovs l
           where l.db_link_name = l_link
             and l.domain_code = 'ORDER_TYPE'
            and l.active_yn = 'Y'
            and upper(l.return_value) = upper(trim(su.tgt_order_type_name))
            and (l.org_id is null or l_eff_org_id is null or l.org_id = l_eff_org_id)
       )
    union all
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_WAREHOUSE_CODE', su.tgt_warehouse_code, l_ou_sev, 'VAL-304',
           'Warehouse "' || su.tgt_warehouse_code || '" is not active for EBS link ' || l_link || '.',
           'Select an active Inventory Organization in this EBS instance.'
      from xxcr_stg_site_uses su
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and trim(su.tgt_warehouse_code) is not null
       and not exists (
         select 1 from xxcr_ebs_ref_lovs l
           where l.db_link_name = l_link
             and l.domain_code = 'WAREHOUSE'
            and l.active_yn = 'Y'
             and upper(l.return_value) = upper(trim(su.tgt_warehouse_code))
       )
    union all
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_TAX_CODE', su.tgt_tax_code, l_ou_sev, 'VAL-304',
           'Tax Rate Code "' || su.tgt_tax_code || '" is not subscribed/active in E-Business Tax (ZX) for Operating Unit (' || l_eff_org_id || ').',
           'Select an active ZX Output Tax Classification Code for OU ' || l_eff_org_id || '.'
      from xxcr_stg_site_uses su
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and trim(su.tgt_tax_code) is not null
       and not exists (
         select 1 from xxcr_ebs_ref_lovs l
           where l.db_link_name = l_link
             and l.domain_code = 'TAX_CODE'
            and l.active_yn = 'Y'
            and upper(l.return_value) = upper(trim(su.tgt_tax_code))
            and (l.org_id is null or l_eff_org_id is null or l.org_id = l_eff_org_id)
       )
    union all
    select p_project_id, '3_EBS_TARGET_RULES',
           'PAYMENT_INSTR',
           pmt.stg_pmt_id,
           pmt.tgt_account_number, pmt.site_ref_code,
           'TGT_RECEIPT_METHOD_NAME', pmt.tgt_receipt_method_name, l_ou_sev, 'VAL-304',
           'Receipt Method "' || pmt.tgt_receipt_method_name || '" has no active bank account assignment in Operating Unit (' || l_eff_org_id || ').',
           'Select an active AR Receipt Method enabled for OU ' || l_eff_org_id || '.'
      from xxcr_stg_payment_instr pmt
     where pmt.project_id = p_project_id
       and pmt.include_yn = 'Y'
       and trim(pmt.tgt_receipt_method_name) is not null
       and not exists (
         select 1 from xxcr_ebs_ref_lovs l
           where l.db_link_name = l_link
             and l.domain_code = 'RECEIPT_METHOD'
            and l.active_yn = 'Y'
            and upper(l.return_value) = upper(trim(pmt.tgt_receipt_method_name))
            and (l.org_id is null or l_eff_org_id is null or l.org_id = l_eff_org_id)
       )
    union all
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_TAX_REFERENCE', substr(trim(su.tgt_tax_reference), 1, 240), 'ERROR', 'VAL-304',
           'Site Tax Reference exceeds the EBS 50-byte limit (' || lengthb(trim(su.tgt_tax_reference)) || ' bytes).',
           'Shorten Site Tax Reference on Tab 3_Site_Uses_GL to 50 bytes or fewer.'
      from xxcr_stg_site_uses su
      join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id and s.include_yn = 'Y'
      join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id and c.include_yn = 'Y'
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and lengthb(trim(su.tgt_tax_reference)) > 50
    union all
    select p_project_id, '3_EBS_TARGET_RULES', 'PAYMENT_INSTR', pmt.stg_pmt_id, pmt.tgt_account_number, pmt.site_ref_code,
           'TGT_RECEIPT_METHOD_NAME', '(BLANK)', 'ERROR', 'VAL-304',
           'AR_RECEIPT_METHOD row is missing Target Receipt Method Name.',
           'Populate Target Receipt Method on Tab 7_Payment_Instr or exclude the row.'
      from xxcr_stg_payment_instr pmt
      join xxcr_stg_customers c on c.stg_cust_id = pmt.stg_cust_id and c.include_yn = 'Y'
     where pmt.project_id = p_project_id
       and pmt.include_yn = 'Y'
       and pmt.assignment_source = 'AR_RECEIPT_METHOD'
       and trim(pmt.tgt_receipt_method_name) is null
    union all
    select p_project_id, '3_EBS_TARGET_RULES', 'PAYMENT_INSTR', pmt.stg_pmt_id, pmt.tgt_account_number, pmt.site_ref_code,
           'TGT_PRIMARY_FLAG', 'Primary=' || pmt.tgt_primary_flag || ', Pref=' || nvl(to_char(pmt.tgt_order_of_pref), 'NULL'), 'ERROR', 'VAL-304',
           'IBY_INSTRUMENT Primary Flag must match Preference Order = 1 (Primary=Y only when Preference Order is 1).',
           'Update Preference Order on Tab 7_Payment_Instr (1 for primary, >1 for secondary) or re-upload the workbook.'
      from xxcr_stg_payment_instr pmt
      join xxcr_stg_customers c on c.stg_cust_id = pmt.stg_cust_id and c.include_yn = 'Y'
     where pmt.project_id = p_project_id
       and pmt.include_yn = 'Y'
       and pmt.assignment_source = 'IBY_INSTRUMENT'
       and pmt.tgt_primary_flag is not null
       and upper(trim(pmt.tgt_primary_flag)) <> case when nvl(pmt.tgt_order_of_pref, 0) = 1 then 'Y' else 'N' end;

    -- 3.4b Salesperson mapping completeness (unmapped positive source salesrep + active Target OU salesrep check)
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'TGT_SALESREP_NAME', 'SRC_SALESREP_ID=' || su.src_salesrep_id, 'WARNING', 'VAL-305',
           'Source site use had Salesrep ID ' || su.src_salesrep_id || ' but Target Salesperson is blank and will be dropped in Target OU.',
           'Enter a valid Target OU Salesperson name on 3_Site_Uses_GL or acknowledge dropping this salesrep.'
      from xxcr_stg_site_uses su
      join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
      join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and s.include_yn = 'Y'
       and c.include_yn = 'Y'
       and su.src_salesrep_id > 0
       and trim(su.tgt_salesrep_name) is null;

    if l_eff_org_id is not null then
      execute immediate replace(q'~
        insert into xxcr_val_errors (
          project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
          column_name, invalid_value, severity, error_code, error_message, suggested_fix
        )
        select :project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
               'TGT_SALESREP_NAME', su.tgt_salesrep_name, :ou_sev, 'VAL-304',
               'Salesperson "' || su.tgt_salesrep_name || '" is not active in effective Operating Unit (' || :eff_org_id || ').',
               'Select an active Salesperson valid for OU ' || :eff_org_id || ' or clear the field.'
          from xxcr_stg_site_uses su
          join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
          join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
         where su.project_id = :project_id
           and su.include_yn = 'Y'
           and s.include_yn = 'Y'
           and c.include_yn = 'Y'
           and trim(su.tgt_salesrep_name) is not null
           and not exists (
             select /*+ driving_site(jrs) */ 1
               from apps.jtf_rs_salesreps@#LINK# jrs,
                    apps.jtf_rs_resource_extns_vl@#LINK# jre
              where jrs.resource_id = jre.resource_id
                and jrs.org_id = :eff_org_id
                and upper(trim(nvl(jrs.name, jre.resource_name))) = upper(trim(su.tgt_salesrep_name))
                and jrs.status = 'A'
                and trunc(sysdate) between nvl(jrs.start_date_active, trunc(sysdate)) and nvl(jrs.end_date_active, trunc(sysdate))
           )
      ~', '@#LINK#', '@' || lower(l_link))
        using p_project_id, l_ou_sev, l_eff_org_id, l_eff_org_id, p_project_id, l_eff_org_id;
    end if;

    -- 3.5 M3: Set-Based Target COA CCID + Segment Values + Cross-Validation Rules (VAL-306)
    if l_proj.tgt_coa_id is not null then
      declare
        type t_vset_tab  is table of number index by pls_integer;
        type t_sname_tab is table of varchar2(60) index by pls_integer;
        type t_fv_map    is table of boolean index by varchar2(120);
        type t_seg_arr   is table of varchar2(60) index by pls_integer;
        type r_cvr_line  is record (
          rule_name varchar2(60),
          inc_excl  varchar2(1),
          low_vals  t_seg_arr,
          high_vals t_seg_arr
        );
        type t_cvr_lines is table of r_cvr_line;
        type t_rule_list is table of varchar2(60);

        l_vsets      t_vset_tab;
        l_snames     t_sname_tab;
        l_seg_cnt    pls_integer := 0;
        l_fv_ok      t_fv_map;
        l_cvr_lines  t_cvr_lines := t_cvr_lines();
        l_rule_names t_rule_list := t_rule_list();
        l_delim      varchar2(5) := '.';
        l_unfound    pls_integer := 0;
        type r_seg_meta is record (
          segment_name      varchar2(60),
          flex_value_set_id number
        );
        type t_seg_meta_tab is table of r_seg_meta;
        type t_fv_key_tab   is table of varchar2(120);
        type r_cvr_values is record (
          rule_name varchar2(60),
          inc_excl  varchar2(1),
          low_str   varchar2(4000),
          high_str  varchar2(4000)
        );
        type t_cvr_val_tab  is table of r_cvr_values;
        type r_gl_work_row is record (
          seg1 varchar2(60), seg2 varchar2(60), seg3 varchar2(60),
          seg4 varchar2(60), seg5 varchar2(60), seg6 varchar2(60),
          seg7 varchar2(60), seg8 varchar2(60), seg9 varchar2(60)
        );
        type t_gl_work_tab  is table of r_gl_work_row;
        type t_ccid_key_tab is table of varchar2(600);
        l_seg_rows  t_seg_meta_tab;
        l_fv_keys   t_fv_key_tab;
        l_cvr_rows  t_cvr_val_tab;
        l_work_rows t_gl_work_tab;

        function split_delim_seg(
          p_str   in varchar2,
          p_pos   in pls_integer,
          p_delim in varchar2
        ) return varchar2 is
          l_s     varchar2(400) := trim(p_str);
          l_start pls_integer   := 1;
          l_idx   pls_integer;
          l_d     varchar2(5)   := nvl(p_delim, '.');
        begin
          if l_s is null then
            return null;
          end if;
          for i in 1 .. p_pos loop
            l_idx := instr(l_s, l_d, l_start);
            if i = p_pos then
              if l_idx = 0 then
                return substr(l_s, l_start);
              else
                return substr(l_s, l_start, l_idx - l_start);
              end if;
            end if;
            exit when l_idx = 0;
            l_start := l_idx + length(l_d);
          end loop;
          return null;
        end split_delim_seg;

        function cvr_line_matches(
          p_segs in t_seg_arr,
          p_line in r_cvr_line
        ) return boolean is
        begin
          for k in 1 .. l_seg_cnt loop
            if p_segs(k) is null or p_line.low_vals(k) is null or p_line.high_vals(k) is null then
              return false;
            end if;
            if p_segs(k) < p_line.low_vals(k) or p_segs(k) > p_line.high_vals(k) then
              return false;
            end if;
          end loop;
          return true;
        end cvr_line_matches;
      begin
        delete from xxcr_gl_val_work where project_id = p_project_id;

        insert into xxcr_gl_val_work (
          project_id, gl_concat, seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8, seg9
        )
        select p_project_id,
               d.gl_concat,
               get_gl_segment(d.gl_concat, 1),
               get_gl_segment(d.gl_concat, 2),
               get_gl_segment(d.gl_concat, 3),
               get_gl_segment(d.gl_concat, 4),
               get_gl_segment(d.gl_concat, 5),
               get_gl_segment(d.gl_concat, 6),
               get_gl_segment(d.gl_concat, 7),
               get_gl_segment(d.gl_concat, 8),
               get_gl_segment(d.gl_concat, 9)
          from (
            select upper(trim(tgt_gl_rec_concat)) as gl_concat
              from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_rec_concat) is not null
            union
            select upper(trim(tgt_gl_rev_concat))
              from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_rev_concat) is not null
            union
            select upper(trim(tgt_gl_tax_concat))
              from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_tax_concat) is not null
            union
            select upper(trim(tgt_gl_freight_concat))
              from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_freight_concat) is not null
          ) d;

        select seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8, seg9
          bulk collect into l_work_rows
          from xxcr_gl_val_work
         where project_id = p_project_id
           and seg1 is not null and seg2 is not null and seg3 is not null
           and seg4 is not null and seg5 is not null and seg6 is not null
           and seg7 is not null and seg8 is not null and seg9 is not null;

        if l_work_rows.count > 0 then
          declare
            c_chunk_sz constant pls_integer := 50;
            l_lo       pls_integer := 1;
            l_hi       pls_integer;
            l_sql      clob;
            l_cur      integer;
            l_ret      integer;
            l_rc       sys_refcursor;
            l_hit_keys t_ccid_key_tab;
          begin
            while l_lo <= l_work_rows.count loop
              l_hi := least(l_lo + c_chunk_sz - 1, l_work_rows.count);
              l_sql := 'select /*+ driving_site(gcc) */ '
                    || 'gcc.segment1 || chr(31) || gcc.segment2 || chr(31) || gcc.segment3 || chr(31) || '
                    || 'gcc.segment4 || chr(31) || gcc.segment5 || chr(31) || gcc.segment6 || chr(31) || '
                    || 'gcc.segment7 || chr(31) || gcc.segment8 || chr(31) || gcc.segment9 as seg_key '
                    || 'from apps.gl_code_combinations@' || lower(l_link) || ' gcc '
                    || 'where gcc.chart_of_accounts_id = :coa_id '
                    || 'and gcc.enabled_flag = ''Y'' '
                    || 'and nvl(gcc.summary_flag, ''N'') = ''N'' '
                    || 'and gcc.detail_posting_allowed_flag = ''Y'' '
                    || 'and trunc(sysdate) between nvl(gcc.start_date_active, trunc(sysdate)) and nvl(gcc.end_date_active, trunc(sysdate)) '
                    || 'and (gcc.segment1, gcc.segment2, gcc.segment3, gcc.segment4, gcc.segment5, gcc.segment6, gcc.segment7, gcc.segment8, gcc.segment9) in (';
              for i in l_lo .. l_hi loop
                if i > l_lo then
                  l_sql := l_sql || ',';
                end if;
                l_sql := l_sql || '(:s1_' || i || ',:s2_' || i || ',:s3_' || i || ',:s4_' || i || ',:s5_' || i || ',:s6_' || i || ',:s7_' || i || ',:s8_' || i || ',:s9_' || i || ')';
              end loop;
              l_sql := l_sql || ')';

              l_cur := dbms_sql.open_cursor;
              begin
                dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
                dbms_sql.bind_variable(l_cur, ':coa_id', l_proj.tgt_coa_id);
                for i in l_lo .. l_hi loop
                  dbms_sql.bind_variable(l_cur, ':s1_' || i, l_work_rows(i).seg1);
                  dbms_sql.bind_variable(l_cur, ':s2_' || i, l_work_rows(i).seg2);
                  dbms_sql.bind_variable(l_cur, ':s3_' || i, l_work_rows(i).seg3);
                  dbms_sql.bind_variable(l_cur, ':s4_' || i, l_work_rows(i).seg4);
                  dbms_sql.bind_variable(l_cur, ':s5_' || i, l_work_rows(i).seg5);
                  dbms_sql.bind_variable(l_cur, ':s6_' || i, l_work_rows(i).seg6);
                  dbms_sql.bind_variable(l_cur, ':s7_' || i, l_work_rows(i).seg7);
                  dbms_sql.bind_variable(l_cur, ':s8_' || i, l_work_rows(i).seg8);
                  dbms_sql.bind_variable(l_cur, ':s9_' || i, l_work_rows(i).seg9);
                end loop;
                l_ret := dbms_sql.execute(l_cur);
                l_rc  := dbms_sql.to_refcursor(l_cur);
                fetch l_rc bulk collect into l_hit_keys;
                close l_rc;
              exception
                when others then
                  if l_cur is not null and dbms_sql.is_open(l_cur) then
                    dbms_sql.close_cursor(l_cur);
                  end if;
                  if l_rc%isopen then
                    close l_rc;
                  end if;
                  raise;
              end;

              if l_hit_keys.count > 0 then
                forall i in 1 .. l_hit_keys.count
                  update xxcr_gl_val_work w
                     set w.ccid_exists_yn = 'Y'
                   where w.project_id = p_project_id
                     and w.seg1 || chr(31) || w.seg2 || chr(31) || w.seg3 || chr(31) ||
                         w.seg4 || chr(31) || w.seg5 || chr(31) || w.seg6 || chr(31) ||
                         w.seg7 || chr(31) || w.seg8 || chr(31) || w.seg9 = l_hit_keys(i);
              end if;

              l_lo := l_hi + 1;
            end loop;
          end;
        end if;

        select count(*)
          into l_unfound
          from xxcr_gl_val_work
         where project_id = p_project_id
           and ccid_exists_yn = 'N';

        if l_unfound > 0 then
          begin
            execute immediate replace(q'~
            select /*+ driving_site(s) */ nvl(s.concatenated_segment_delimiter, '.')
              from apps.fnd_id_flex_structures@#LINK# s
             where s.application_id = 101
               and s.id_flex_code = 'GL#'
               and s.id_flex_num = :tgt_coa_id
            ~', '@#LINK#', '@' || lower(l_link))
              into l_delim
              using l_proj.tgt_coa_id;
          exception
            when no_data_found then
              l_delim   := '.';
          end;

          execute immediate replace(q'~
            select /*+ driving_site(seg) */
                   seg.segment_name,
                   seg.flex_value_set_id
              from apps.fnd_id_flex_segments@#LINK# seg
             where seg.application_id = 101
               and seg.id_flex_code = 'GL#'
               and seg.id_flex_num = :tgt_coa_id
               and seg.enabled_flag = 'Y'
             order by seg.segment_num
          ~', '@#LINK#', '@' || lower(l_link))
            bulk collect into l_seg_rows
            using l_proj.tgt_coa_id;
          for i in 1 .. least(l_seg_rows.count, 9) loop
            l_seg_cnt   := i;
            l_vsets(i)  := l_seg_rows(i).flex_value_set_id;
            l_snames(i) := l_seg_rows(i).segment_name;
          end loop;

          execute immediate replace(q'~
            select /*+ driving_site(fv) */
                   fv.flex_value_set_id || '|' || fv.flex_value as fv_key
              from apps.fnd_flex_values@#LINK# fv
             where fv.flex_value_set_id in (
                     select seg.flex_value_set_id
                       from apps.fnd_id_flex_segments@#LINK# seg
                      where seg.application_id = 101
                        and seg.id_flex_code = 'GL#'
                        and seg.id_flex_num = :tgt_coa_id
                        and seg.enabled_flag = 'Y'
                   )
               and fv.enabled_flag = 'Y'
               and nvl(fv.summary_flag, 'N') = 'N'
               and trunc(sysdate) between nvl(fv.start_date_active, trunc(sysdate)) and nvl(fv.end_date_active, trunc(sysdate))
          ~', '@#LINK#', '@' || lower(l_link))
            bulk collect into l_fv_keys
            using l_proj.tgt_coa_id;
          for i in 1 .. l_fv_keys.count loop
            l_fv_ok(l_fv_keys(i)) := true;
          end loop;

          execute immediate replace(q'~
            select /*+ driving_site(r) */
                   r.flex_validation_rule_name as rule_name,
                   l.include_exclude_indicator as inc_excl,
                   l.concatenated_segments_low  as low_str,
                   l.concatenated_segments_high as high_str
              from apps.fnd_flex_validation_rules@#LINK# r,
                   apps.fnd_flex_validation_rule_lines@#LINK# l
             where r.application_id = 101
               and r.id_flex_code = 'GL#'
               and r.id_flex_num = :tgt_coa_id
               and r.enabled_flag = 'Y'
               and trunc(sysdate) between nvl(r.start_date_active, trunc(sysdate)) and nvl(r.end_date_active, trunc(sysdate))
               and l.application_id = r.application_id
               and l.id_flex_code = r.id_flex_code
               and l.id_flex_num = r.id_flex_num
               and l.flex_validation_rule_name = r.flex_validation_rule_name
               and l.enabled_flag = 'Y'
             order by r.flex_validation_rule_name, l.include_exclude_indicator desc
          ~', '@#LINK#', '@' || lower(l_link))
            bulk collect into l_cvr_rows
            using l_proj.tgt_coa_id;
          for c_i in 1 .. l_cvr_rows.count loop
            declare
              l_idx  pls_integer;
              l_seen boolean := false;
            begin
              for i in 1 .. l_rule_names.count loop
                if l_rule_names(i) = l_cvr_rows(c_i).rule_name then
                  l_seen := true;
                  exit;
                end if;
              end loop;
              if not l_seen then
                l_rule_names.extend;
                l_rule_names(l_rule_names.count) := l_cvr_rows(c_i).rule_name;
              end if;

              l_cvr_lines.extend;
              l_idx := l_cvr_lines.count;
              l_cvr_lines(l_idx).rule_name := l_cvr_rows(c_i).rule_name;
              l_cvr_lines(l_idx).inc_excl  := l_cvr_rows(c_i).inc_excl;
              for k in 1 .. l_seg_cnt loop
                l_cvr_lines(l_idx).low_vals(k)  := split_delim_seg(l_cvr_rows(c_i).low_str,  k, l_delim);
                l_cvr_lines(l_idx).high_vals(k) := split_delim_seg(l_cvr_rows(c_i).high_str, k, l_delim);
              end loop;
            end;
          end loop;

          for r_w in (
            select gl_concat, seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8, seg9
              from xxcr_gl_val_work
             where project_id = p_project_id
               and ccid_exists_yn = 'N'
          ) loop
            declare
              l_segs     t_seg_arr;
              l_bad_segs varchar2(400) := null;
              l_fail_cvr varchar2(60)  := null;
              l_msg      varchar2(500);
            begin
              l_segs(1) := r_w.seg1;
              l_segs(2) := r_w.seg2;
              l_segs(3) := r_w.seg3;
              l_segs(4) := r_w.seg4;
              l_segs(5) := r_w.seg5;
              l_segs(6) := r_w.seg6;
              l_segs(7) := r_w.seg7;
              l_segs(8) := r_w.seg8;
              l_segs(9) := r_w.seg9;

              for k in 1 .. l_seg_cnt loop
                if l_segs(k) is null or not l_fv_ok.exists(l_vsets(k) || '|' || l_segs(k)) then
                  l_bad_segs := l_bad_segs
                                || case when l_bad_segs is not null then ', ' end
                                || l_snames(k) || '=' || nvl(l_segs(k), 'NULL');
                end if;
              end loop;

              if l_bad_segs is not null then
                l_msg := substr('Invalid or inactive segment value(s) in Target COA ' || l_proj.tgt_coa_id || ': ' || l_bad_segs, 1, 500);
              else
                for r_i in 1 .. l_rule_names.count loop
                  declare
                    l_rname    varchar2(60) := l_rule_names(r_i);
                    l_has_inc  boolean := false;
                    l_inc_hit  boolean := false;
                    l_excl_hit boolean := false;
                  begin
                    for l_i in 1 .. l_cvr_lines.count loop
                      if l_cvr_lines(l_i).rule_name = l_rname then
                        if l_cvr_lines(l_i).inc_excl = 'I' then
                          l_has_inc := true;
                          if cvr_line_matches(l_segs, l_cvr_lines(l_i)) then
                            l_inc_hit := true;
                          end if;
                        elsif l_cvr_lines(l_i).inc_excl = 'E' then
                          if cvr_line_matches(l_segs, l_cvr_lines(l_i)) then
                            l_excl_hit := true;
                          end if;
                        end if;
                      end if;
                    end loop;
                    if (l_has_inc and not l_inc_hit) or l_excl_hit then
                      l_fail_cvr := l_rname;
                      exit;
                    end if;
                  end;
                end loop;

                if l_fail_cvr is not null then
                  l_msg := 'Cross-Validation Rule violation (' || l_fail_cvr || ') in Target COA ' || l_proj.tgt_coa_id || '.';
                else
                  l_msg := 'No existing active, detail-postable combination in Target COA ' || l_proj.tgt_coa_id || '.';
                end if;
              end if;

              update xxcr_gl_val_work
                 set val_severity = 'ERROR',
                     val_message  = l_msg
               where project_id = p_project_id
                 and gl_concat = r_w.gl_concat;
            end;
          end loop;

          insert into xxcr_val_errors (
            project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
            column_name, invalid_value, severity, error_code, error_message, suggested_fix
          )
          select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', g.stg_site_use_id, g.tgt_account_number, g.site_ref_code,
                 g.col_name, g.gl_concat, w.val_severity, 'VAL-306', w.val_message,
                 'Enter an existing, active, detail-postable GL account combination in Target COA ' || l_proj.tgt_coa_id || '.'
            from (
              select stg_site_use_id, tgt_account_number, site_ref_code, 'TGT_GL_REC_CONCAT' as col_name, upper(trim(tgt_gl_rec_concat)) as gl_concat
                from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_rec_concat) is not null
              union all
              select stg_site_use_id, tgt_account_number, site_ref_code, 'TGT_GL_REV_CONCAT', upper(trim(tgt_gl_rev_concat))
                from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_rev_concat) is not null
              union all
              select stg_site_use_id, tgt_account_number, site_ref_code, 'TGT_GL_TAX_CONCAT', upper(trim(tgt_gl_tax_concat))
                from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_tax_concat) is not null
              union all
              select stg_site_use_id, tgt_account_number, site_ref_code, 'TGT_GL_FREIGHT_CONCAT', upper(trim(tgt_gl_freight_concat))
                from xxcr_stg_site_uses where project_id = p_project_id and include_yn = 'Y' and trim(tgt_gl_freight_concat) is not null
            ) g,
            xxcr_gl_val_work w
           where w.project_id = p_project_id
             and w.gl_concat = g.gl_concat
             and w.val_severity is not null;
        end if;

        delete from xxcr_gl_val_work where project_id = p_project_id;
      end;
    end if;

    -- Non-BILL_TO or orphaned PROF_AMT rows cannot load into EBS (D-05).
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'PROFILE_AMT', pa.stg_prof_amt_id, pa.tgt_account_number, pa.site_ref_code,
           'STG_SITE_USE_ID', nvl(su.tgt_site_use_code, 'MISSING'), 'ERROR', 'VAL-308',
           'Multi-currency credit limit row must belong to an included BILL_TO site use.',
           'Exclude this row on sheet 5_Multi_Curr_Credit or include its parent BILL_TO site use.'
      from xxcr_stg_profile_amts pa
      join xxcr_stg_customers c on c.stg_cust_id = pa.stg_cust_id
      left join xxcr_stg_site_uses su on su.stg_site_use_id = pa.stg_site_use_id and su.project_id = pa.project_id
     where pa.project_id = p_project_id
       and pa.include_yn = 'Y'
       and c.include_yn = 'Y'
       and (su.stg_site_use_id is null or su.include_yn <> 'Y' or nvl(su.tgt_site_use_code, '?') <> 'BILL_TO');

    -- Unextracted STEP D gap check: included BILL_TO with inline credit limits and zero 5_Multi_Curr_Credit rows (B2/D-02).
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
           'INLINE_CREDIT_LIMIT', 'ERROR', 'VAL-309',
           'This BILL_TO site use has inline credit limits with no extracted 5_Multi_Curr_Credit rows (Step D gap).',
           'Re-run enrichment/extract so 5_Multi_Curr_Credit rows are populated for this BILL_TO site use, or exclude this site use.'
      from xxcr_stg_site_uses su
      join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
      join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and s.include_yn = 'Y'
       and c.include_yn = 'Y'
       and su.tgt_site_use_code = 'BILL_TO'
       and (su.tgt_overall_credit_limit is not null or su.tgt_trx_credit_limit is not null)
       and not exists (
         select 1
           from xxcr_stg_profile_amts pa
          where pa.project_id = su.project_id
            and pa.stg_site_use_id = su.stg_site_use_id
       );

    -- Active ACCT_RELATE counterpart account & party validation on project EBS link (VAL-307)
    execute immediate replace(q'~
      insert into xxcr_val_errors (
        project_id, val_stage, entity_level, stg_row_id, account_number,
        column_name, invalid_value, severity, error_code, error_message, suggested_fix
      )
      select :project_id, '3_EBS_TARGET_RULES', 'ACCT_RELATE', ar.stg_relate_id, ar.tgt_account_number,
             'TGT_RELATED_ACCOUNT_NUM', ar.tgt_related_account_num, 'ERROR', 'VAL-307',
             'Related customer account "' || ar.tgt_related_account_num || '" is missing, inactive, has an inactive party, or no longer matches its source account ID in EBS.',
             'Exclude this relationship on sheet 6_Acct_Relationships or reactivate the counterpart account in EBS.'
        from xxcr_stg_acct_relates ar
        join xxcr_stg_customers c on c.stg_cust_id = ar.stg_cust_id
       where ar.project_id = :project_id
         and ar.include_yn = 'Y'
         and c.include_yn = 'Y'
         and not exists (
           select /*+ driving_site(hca) */ 1
             from apps.hz_cust_accounts@#LINK# hca,
                  apps.hz_parties@#LINK# hp
            where hca.account_number = ar.tgt_related_account_num
              and hca.status = 'A'
              and hp.party_id = hca.party_id
              and hp.status = 'A'
              and (ar.src_related_cust_acct_id is null or hca.cust_account_id = ar.src_related_cust_acct_id)
         )
    ~', '@#LINK#', '@' || lower(l_link))
      using p_project_id, p_project_id;

    -- Active source FUNDS_CAPTURE / CUSTOMER_PAYMENT / OPERATING_UNIT IBY_INSTRUMENT validation (VAL-312, outside COA gate)
    execute immediate replace(q'~
      insert into xxcr_val_errors (
        project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
        column_name, invalid_value, severity, error_code, error_message, suggested_fix
      )
      select :project_id, '3_EBS_TARGET_RULES', 'PAYMENT_INSTR', pm.stg_pmt_id, pm.tgt_account_number, pm.site_ref_code,
             'SRC_INSTRUMENT_ID', pm.instrument_type || ':' || pm.src_instrument_id, 'ERROR', 'VAL-312',
             'IBY payment instrument is not an active FUNDS_CAPTURE / CUSTOMER_PAYMENT / OPERATING_UNIT assignment owned by this customer in source EBS.',
             'Exclude this payment instrument row on sheet 7_Payment_Instr or verify its active FUNDS_CAPTURE setup in EBS.'
        from xxcr_stg_payment_instr pm
        join xxcr_stg_customers c on c.stg_cust_id = pm.stg_cust_id
        join xxcr_stg_site_uses su on su.stg_site_use_id = pm.stg_site_use_id
        join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
       where pm.project_id = :project_id
         and pm.include_yn = 'Y'
         and c.include_yn = 'Y'
         and su.include_yn = 'Y'
         and s.include_yn = 'Y'
         and pm.assignment_source = 'IBY_INSTRUMENT'
         and not exists (
           select /*+ driving_site(ep) */ 1
             from apps.iby_external_payers_all@#LINK# ep,
                  apps.iby_pmt_instr_uses_all@#LINK# piu
            where ep.ext_payer_id = piu.ext_pmt_party_id
              and ep.org_id = :src_org_id
              and ep.org_type = 'OPERATING_UNIT'
              and ep.payment_function = 'CUSTOMER_PAYMENT'
              and ep.cust_account_id = pm.src_cust_account_id
              and ep.acct_site_use_id is not null
              and ep.acct_site_use_id = pm.src_site_use_id
              and piu.payment_flow = 'FUNDS_CAPTURE'
              and piu.instrument_id = pm.src_instrument_id
              and piu.instrument_type = pm.instrument_type
              and trunc(sysdate) between piu.start_date and nvl(piu.end_date, trunc(sysdate))
              and (
                (pm.instrument_type = 'BANKACCOUNT' and exists (
                  select 1
                    from apps.iby_ext_bank_accounts@#LINK# ieba,
                         apps.iby_account_owners@#LINK# iao
                   where ieba.ext_bank_account_id = pm.src_instrument_id
                     and trunc(sysdate) between nvl(ieba.start_date, trunc(sysdate)) and nvl(ieba.end_date, trunc(sysdate))
                     and iao.ext_bank_account_id = ieba.ext_bank_account_id
                     and iao.account_owner_party_id = c.src_party_id
                     and nvl(iao.end_date, trunc(sysdate)) >= trunc(sysdate)
                ))
                or
                (pm.instrument_type = 'CREDITCARD' and exists (
                  select 1
                    from apps.iby_creditcard@#LINK# ic
                   where ic.instrid = pm.src_instrument_id
                     and ic.card_owner_id = c.src_party_id
                     and ic.active_flag = 'Y'
                ))
              )
         )
    ~', '@#LINK#', '@' || lower(l_link))
      using p_project_id, p_project_id, l_proj.src_org_id;

    -- Target-OU pre-existence & conflict guard (VAL-313), Target-OU Bill-To check (VAL-203),
    -- and Source EBS active-entity & lineage guard (VAL-314) — shared 250-ID chunks & verified CUTOVER lineage (B1/H-01/H1/H2/L-03/M-01)
    declare
      type t_num_tab is table of number;
      type t_num_map is table of number index by varchar2(160);
      type t_bool_map is table of boolean index by varchar2(160);
      type t_pls_map is table of pls_integer index by varchar2(160);
      type t_str_map is table of varchar2(400) index by varchar2(160);
      type t_tgt_row is record (
        cust_account_id   number,
        party_site_id     number,
        cust_acct_site_id number,
        site_status       varchar2(10),
        site_use_id       number,
        site_use_code     varchar2(30),
        location_code     varchar2(60),
        primary_flag      varchar2(5),
        su_status         varchar2(10)
      );
      type t_tgt_tab is table of t_tgt_row;
      type t_cust_sum is record (
        site_cnt pls_integer := 0,
        su_cnt   pls_integer := 0,
        detail   varchar2(350)
      );
      type t_cust_sum_map is table of t_cust_sum index by varchar2(40);
      type t_src_cust_rec is record (
        cust_account_id number,
        party_id        number,
        account_number  varchar2(60),
        acct_status     varchar2(10),
        party_status    varchar2(10),
        party_type      varchar2(60)
      );
      type t_src_cust_tab is table of t_src_cust_rec;
      type t_src_cust_map is table of t_src_cust_rec index by varchar2(40);
      type t_src_ps_rec is record (
        party_site_id     number,
        party_id          number,
        location_id       number,
        party_site_number varchar2(60),
        ps_status         varchar2(10)
      );
      type t_src_ps_tab is table of t_src_ps_rec;
      type t_src_ps_map is table of t_src_ps_rec index by varchar2(40);
      type t_id_stat_rec is record (
        ebs_id     number,
        ebs_status varchar2(30)
      );
      type t_id_stat_tab is table of t_id_stat_rec;
      type t_stat_map is table of varchar2(30) index by varchar2(40);
      type t_rel_rec is record (
        rel_party_id number,
        org_party_id number,
        subj_id      number,
        active_cnt   number
      );
      type t_rel_tab is table of t_rel_rec;
      type t_rel_map is table of number index by varchar2(140);

      l_chunk_sz         constant pls_integer := 250;
      l_ver_site_by_stg  t_num_map;
      l_ver_ebs_sites    t_bool_map;
      l_ver_su_by_stg    t_num_map;
      l_ver_ebs_sus      t_bool_map;
      l_active_tgt_sites t_bool_map;
      l_active_tgt_sus   t_bool_map;
      l_tgt_bt_loc       t_bool_map;
      l_lin_rc           sys_refcursor;
      l_lin_etype        varchar2(30);
      l_lin_stg_id       number;
      l_lin_ebs_id       number;

      l_cust_ids         t_num_tab;
      l_tgt_rows         t_tgt_tab;
      l_cust_sum         t_cust_sum_map;
      l_seen_site        t_bool_map;
      l_seen_su          t_bool_map;
      l_inact_site       t_str_map;
      l_ps_su            t_str_map;
      l_ps_su_cnt        t_pls_map;
      l_ps_su_id         t_num_map;
      l_ps_su_stat       t_str_map;
      l_ps_su_loc        t_str_map;
      l_ps_su_prim       t_str_map;
      l_prim_su          t_str_map;
      l_prim_cnt         t_pls_map;
      l_prim_su_id       t_num_map;
      l_ids              t_num_tab;
      l_lo               pls_integer;
      l_hi               pls_integer;
      l_sql              varchar2(32767);
      l_cur              integer;
      l_ret              integer;
      l_rc               sys_refcursor;

      l_ckey             varchar2(40);
      l_skey             varchar2(160);
      l_ps_key           varchar2(160);
      l_ps_su_key        varchar2(160);
      l_prim_key         varchar2(160);
      l_tag              varchar2(120);
      l_csum             t_cust_sum;
      l_is_ver_su_match  boolean;
      l_is_ver_prim      boolean;

      l_cust_rows        t_src_cust_tab;
      l_cust_map         t_src_cust_map;
      l_ps_rows          t_src_ps_tab;
      l_ps_map           t_src_ps_map;
      l_stat_rows        t_id_stat_tab;
      l_cas_map          t_stat_map;
      l_su_map           t_stat_map;
      l_role_map         t_stat_map;
      l_rel_rows         t_rel_tab;
      l_rel_map          t_rel_map;
      l_rel_subj_map     t_rel_map;

      l_eff_ps_id        number;
      l_eff_loc_id       number;
      l_ps_rec           t_src_ps_rec;
      l_cas_key          varchar2(40);
      l_su_key           varchar2(40);
      l_role_key         varchar2(40);
      l_rel_key          varchar2(140);
      l_rel_subj_key     varchar2(140);
      l_rel_cnt          number;
      l_reason           varchar2(1000);
      l_inv_val          varchar2(240);
      l_ver_site_active  boolean;
      l_ver_su_active    boolean;
    begin
      -- Load reconciled CUTOVER lineage for this project / Target OU / EBS instance (dynamic SQL for fresh-install ordering)
      if l_proj.tgt_org_id is not null and l_proj.tgt_org_id <> l_proj.src_org_id then
        begin
          open l_lin_rc for
            q'~select l.record_type, l.stg_row_id, l.ebs_primary_id
                 from xxcr_export_lines l
                 join xxcr_export_batches b on b.batch_id = l.batch_id
                where b.project_id = :p1
                  and b.tgt_org_id = :p2
                  and upper(b.target_ebs_env) = upper(:p3)
                  and b.status in ('RECONCILED_OK', 'RECONCILED_PARTIAL')
                  and l.record_type in ('SITE', 'SITE_USE')
                  and l.recon_status = 'VERIFIED_IN_EBS'
                  and l.stg_row_id is not null
                  and l.ebs_primary_id is not null
                order by b.batch_id, l.seq_no~'
            using p_project_id, l_proj.tgt_org_id, ebs_instance_code(l_link);
          loop
            fetch l_lin_rc into l_lin_etype, l_lin_stg_id, l_lin_ebs_id;
            exit when l_lin_rc%notfound;
            if l_lin_etype = 'SITE' then
              l_ver_site_by_stg(to_char(l_lin_stg_id)) := l_lin_ebs_id;
              l_ver_ebs_sites(to_char(l_lin_ebs_id))   := true;
            elsif l_lin_etype = 'SITE_USE' then
              l_ver_su_by_stg(to_char(l_lin_stg_id)) := l_lin_ebs_id;
              l_ver_ebs_sus(to_char(l_lin_ebs_id))   := true;
            end if;
          end loop;
          close l_lin_rc;
        exception
          when others then
            if l_lin_rc%isopen then
              close l_lin_rc;
            end if;
            if sqlcode <> -942 then
              raise;
            end if;
        end;

        select distinct c.src_cust_account_id
          bulk collect into l_cust_ids
          from xxcr_stg_customers c
         where c.project_id = p_project_id
           and c.include_yn = 'Y'
           and c.src_cust_account_id is not null;

        l_lo := 1;
        while l_lo <= l_cust_ids.count loop
          l_hi := least(l_lo + l_chunk_sz - 1, l_cust_ids.count);
          l_sql := 'select /*+ driving_site(hcasa) */ '
                || 'hcasa.cust_account_id, hcasa.party_site_id, hcasa.cust_acct_site_id, '
                || 'nvl(hcasa.status, ''A'') as site_status, '
                || 'hcsua.site_use_id, hcsua.site_use_code, hcsua.location as location_code, '
                || 'nvl(hcsua.primary_flag, ''N'') as primary_flag, nvl(hcsua.status, ''A'') as su_status '
                || 'from apps.hz_cust_acct_sites_all@' || lower(l_link) || ' hcasa '
                || 'left join apps.hz_cust_site_uses_all@' || lower(l_link) || ' hcsua '
                || 'on hcsua.cust_acct_site_id = hcasa.cust_acct_site_id and hcsua.org_id = hcasa.org_id '
                || 'where hcasa.org_id = :tgt_org_id '
                || 'and hcasa.cust_account_id in (';
          for i in l_lo .. l_hi loop
            if i > l_lo then
              l_sql := l_sql || ',';
            end if;
            l_sql := l_sql || ':c_' || i;
          end loop;
          l_sql := l_sql || ')';

          l_cur := dbms_sql.open_cursor;
          begin
            dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
            dbms_sql.bind_variable(l_cur, ':tgt_org_id', l_proj.tgt_org_id);
            for i in l_lo .. l_hi loop
              dbms_sql.bind_variable(l_cur, ':c_' || i, l_cust_ids(i));
            end loop;
            l_ret := dbms_sql.execute(l_cur);
            l_rc  := dbms_sql.to_refcursor(l_cur);
            l_cur := null;
            fetch l_rc bulk collect into l_tgt_rows;
            close l_rc;
          exception
            when others then
              if l_cur is not null and dbms_sql.is_open(l_cur) then
                dbms_sql.close_cursor(l_cur);
              end if;
              if l_rc%isopen then
                close l_rc;
              end if;
              raise;
          end;

          for i in 1 .. l_tgt_rows.count loop
            l_ckey := to_char(l_tgt_rows(i).cust_account_id);
            if l_tgt_rows(i).site_status = 'A' then
              l_active_tgt_sites(to_char(l_tgt_rows(i).cust_acct_site_id)) := true;
            end if;

            l_skey := l_ckey || '|' || to_char(l_tgt_rows(i).cust_acct_site_id);
            if not l_seen_site.exists(l_skey) then
              l_seen_site(l_skey) := true;
              if not l_ver_ebs_sites.exists(to_char(l_tgt_rows(i).cust_acct_site_id)) then
                if not l_cust_sum.exists(l_ckey) then
                  l_cust_sum(l_ckey).site_cnt := 0;
                  l_cust_sum(l_ckey).su_cnt   := 0;
                  l_cust_sum(l_ckey).detail   := null;
                end if;
                l_cust_sum(l_ckey).site_cnt := l_cust_sum(l_ckey).site_cnt + 1;
              end if;
            end if;

            l_ps_key := l_ckey || '|' || to_char(l_tgt_rows(i).party_site_id);
            if l_tgt_rows(i).site_status <> 'A' and not l_inact_site.exists(l_ps_key) then
              l_inact_site(l_ps_key) := 'CUST_ACCT_SITE_ID=' || l_tgt_rows(i).cust_acct_site_id
                                        || ' (STATUS=' || l_tgt_rows(i).site_status || ')';
            end if;

            if l_tgt_rows(i).site_use_id is not null then
              if l_tgt_rows(i).site_status = 'A' and l_tgt_rows(i).su_status = 'A' then
                l_active_tgt_sus(to_char(l_tgt_rows(i).site_use_id)) := true;
                if upper(trim(l_tgt_rows(i).site_use_code)) = 'BILL_TO'
                   and trim(l_tgt_rows(i).location_code) is not null then
                  l_tgt_bt_loc(l_ckey || '|' || trim(l_tgt_rows(i).location_code)) := true;
                end if;
              end if;

              if not l_seen_su.exists(to_char(l_tgt_rows(i).site_use_id)) then
                l_seen_su(to_char(l_tgt_rows(i).site_use_id)) := true;
                if not l_ver_ebs_sus.exists(to_char(l_tgt_rows(i).site_use_id)) then
                  if not l_cust_sum.exists(l_ckey) then
                    l_cust_sum(l_ckey).site_cnt := 0;
                    l_cust_sum(l_ckey).su_cnt   := 0;
                    l_cust_sum(l_ckey).detail   := null;
                  end if;
                  l_cust_sum(l_ckey).su_cnt := l_cust_sum(l_ckey).su_cnt + 1;
                  l_tag := l_tgt_rows(i).site_use_code || '@' || nvl(l_tgt_rows(i).location_code, '?')
                           || '[' || case when l_tgt_rows(i).primary_flag = 'Y' then 'P,' else '' end
                           || l_tgt_rows(i).su_status || ']';
                  if nvl(length(l_cust_sum(l_ckey).detail), 0) + length(l_tag) + 2 <= 320 then
                    l_cust_sum(l_ckey).detail := l_cust_sum(l_ckey).detail
                      || case when l_cust_sum(l_ckey).detail is not null then ', ' end || l_tag;
                  elsif instr(nvl(l_cust_sum(l_ckey).detail, ' '), '...') = 0 then
                    l_cust_sum(l_ckey).detail := l_cust_sum(l_ckey).detail || ', ...';
                  end if;
                end if;
              end if;

              l_ps_su_key := l_ps_key || '|' || upper(trim(l_tgt_rows(i).site_use_code));
              if not l_ps_su_cnt.exists(l_ps_su_key) then
                l_ps_su_cnt(l_ps_su_key)  := 1;
                l_ps_su_id(l_ps_su_key)   := l_tgt_rows(i).site_use_id;
                l_ps_su_stat(l_ps_su_key) := case when l_tgt_rows(i).site_status = 'A' and l_tgt_rows(i).su_status = 'A' then 'A' else 'I' end;
                l_ps_su_loc(l_ps_su_key)  := l_tgt_rows(i).location_code;
                l_ps_su_prim(l_ps_su_key) := l_tgt_rows(i).primary_flag;
                l_ps_su(l_ps_su_key)      := nvl(l_tgt_rows(i).location_code, '?')
                  || ' (Primary=' || l_tgt_rows(i).primary_flag
                  || ', Status=' || l_tgt_rows(i).su_status || ')';
              else
                l_ps_su_cnt(l_ps_su_key) := l_ps_su_cnt(l_ps_su_key) + 1;
              end if;

              if l_tgt_rows(i).site_status = 'A'
                 and l_tgt_rows(i).su_status = 'A'
                 and l_tgt_rows(i).primary_flag = 'Y' then
                l_prim_key := l_ckey || '|' || upper(trim(l_tgt_rows(i).site_use_code));
                if not l_prim_cnt.exists(l_prim_key) then
                  l_prim_cnt(l_prim_key)   := 1;
                  l_prim_su_id(l_prim_key) := l_tgt_rows(i).site_use_id;
                  l_prim_su(l_prim_key)    := nvl(l_tgt_rows(i).location_code, '?');
                else
                  l_prim_cnt(l_prim_key) := l_prim_cnt(l_prim_key) + 1;
                end if;
              end if;
            end if;
          end loop;

          l_lo := l_hi + 1;
        end loop;

        if l_inact_site.count > 0 or l_ps_su.count > 0 or l_prim_su.count > 0 or l_cust_sum.count > 0 then
          -- 313-A: Inactive Target-OU account site on effective reused Party Site (H1: coalesce reuse PS)
          for r_s in (
            select s.stg_site_id, s.tgt_account_number, s.site_ref_code,
                   coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) as eff_party_site_id,
                   coalesce(s.tgt_party_site_number, s.src_party_site_number) as eff_party_site_number,
                   c.src_cust_account_id
              from xxcr_stg_sites s
              join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
             where s.project_id = p_project_id
               and s.include_yn = 'Y'
               and c.include_yn = 'Y'
               and c.src_cust_account_id is not null
               and coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is not null
               and nvl(s.addr_changed_yn, 'N') <> 'Y'
          ) loop
            l_ps_key := to_char(r_s.src_cust_account_id) || '|' || to_char(r_s.eff_party_site_id);
            if l_inact_site.exists(l_ps_key) then
              insert into xxcr_val_errors (
                project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
                column_name, invalid_value, severity, error_code, error_message, suggested_fix
              ) values (
                p_project_id, '3_EBS_TARGET_RULES', 'SITE', r_s.stg_site_id, r_s.tgt_account_number, r_s.site_ref_code,
                'TARGET_OU_SITE', l_inact_site(l_ps_key), 'ERROR', 'VAL-313',
                'Target OU ' || l_proj.tgt_org_id || ' already has an INACTIVE account site for Party Site #'
                || nvl(r_s.eff_party_site_number, to_char(r_s.eff_party_site_id)) || ' (' || l_inact_site(l_ps_key) || ').',
                'Reactivate the existing site in Target OU ' || l_proj.tgt_org_id || ' or exclude this site (Include = N on Tab 2_Sites).'
              );
            end if;
          end loop;

          -- 313-B & 313-C: Already-existing site use on effective Party Site or conflicting active Primary in Target OU (B1/H-01/H1)
          for r_su in (
            select su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
                   su.tgt_site_use_code, su.tgt_location_code, nvl(su.tgt_primary_flag, 'N') as tgt_primary_flag,
                   coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) as eff_party_site_id,
                   nvl(s.addr_changed_yn, 'N') as addr_changed_yn,
                   c.src_cust_account_id
              from xxcr_stg_site_uses su
              join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
              join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
             where su.project_id = p_project_id
               and su.include_yn = 'Y'
               and s.include_yn = 'Y'
               and c.include_yn = 'Y'
               and c.src_cust_account_id is not null
          ) loop
            l_ps_su_key := to_char(r_su.src_cust_account_id) || '|' || to_char(r_su.eff_party_site_id)
                           || '|' || upper(trim(r_su.tgt_site_use_code));
            l_prim_key  := to_char(r_su.src_cust_account_id) || '|' || upper(trim(r_su.tgt_site_use_code));

            l_is_ver_su_match := false;
            if l_ps_su.exists(l_ps_su_key)
               and l_ver_su_by_stg.exists(to_char(r_su.stg_site_use_id))
               and l_ps_su_cnt(l_ps_su_key) = 1
               and l_ps_su_id(l_ps_su_key) = l_ver_su_by_stg(to_char(r_su.stg_site_use_id))
               and l_ps_su_stat(l_ps_su_key) = 'A'
               and nvl(trim(l_ps_su_loc(l_ps_su_key)), '~') = nvl(trim(r_su.tgt_location_code), '~')
               and nvl(l_ps_su_prim(l_ps_su_key), 'N') = nvl(r_su.tgt_primary_flag, 'N') then
              l_is_ver_su_match := true;
            end if;

            l_is_ver_prim := false;
            if l_prim_su.exists(l_prim_key)
               and l_ver_su_by_stg.exists(to_char(r_su.stg_site_use_id))
               and l_prim_cnt(l_prim_key) = 1
               and l_prim_su_id(l_prim_key) = l_ver_su_by_stg(to_char(r_su.stg_site_use_id)) then
              l_is_ver_prim := true;
            end if;

            if r_su.eff_party_site_id is not null
               and r_su.addr_changed_yn <> 'Y'
               and l_ps_su.exists(l_ps_su_key)
               and not l_is_ver_su_match then
              insert into xxcr_val_errors (
                project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
                column_name, invalid_value, severity, error_code, error_message, suggested_fix
              ) values (
                p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', r_su.stg_site_use_id, r_su.tgt_account_number, r_su.site_ref_code,
                'TARGET_OU_SITE_USE', r_su.tgt_site_use_code || ' -> Existing Loc ' || l_ps_su(l_ps_su_key), 'ERROR', 'VAL-313',
                'Target OU ' || l_proj.tgt_org_id || ' already has a ' || r_su.tgt_site_use_code
                || ' site use on this exact Party Site (Existing Location=' || l_ps_su(l_ps_su_key) || ').',
                'Exclude this already-existing site use (set Include = N on Tab 3_Site_Uses_GL) so only missing Target-OU site uses are created.'
              );
            elsif r_su.tgt_primary_flag = 'Y'
                  and l_prim_su.exists(l_prim_key)
                  and not l_is_ver_prim then
              insert into xxcr_val_errors (
                project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
                column_name, invalid_value, severity, error_code, error_message, suggested_fix
              ) values (
                p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', r_su.stg_site_use_id, r_su.tgt_account_number, r_su.site_ref_code,
                'TGT_PRIMARY_FLAG', r_su.tgt_site_use_code || ' (Existing Primary Loc=' || l_prim_su(l_prim_key) || ')', 'ERROR', 'VAL-313',
                'Customer already has an active Primary ' || r_su.tgt_site_use_code
                || ' site use (Location=' || l_prim_su(l_prim_key) || ') in Target OU ' || l_proj.tgt_org_id || '.',
                'Set Primary = N on Tab 3_Site_Uses_GL for this site use, or exclude it (Include = N).'
              );
            end if;
          end loop;

          -- 313-D: Unowned Existing Customer Footprint in Target OU (WARNING — excludes verified CUTOVER lineage)
          for r_c in (
            select c.stg_cust_id, c.tgt_account_number, c.src_cust_account_id
              from xxcr_stg_customers c
             where c.project_id = p_project_id
               and c.include_yn = 'Y'
               and c.src_cust_account_id is not null
          ) loop
            l_ckey := to_char(r_c.src_cust_account_id);
            if l_cust_sum.exists(l_ckey)
               and (l_cust_sum(l_ckey).site_cnt > 0 or l_cust_sum(l_ckey).su_cnt > 0) then
              l_csum := l_cust_sum(l_ckey);
              insert into xxcr_val_errors (
                project_id, val_stage, entity_level, stg_row_id, account_number,
                column_name, invalid_value, severity, error_code, error_message, suggested_fix
              ) values (
                p_project_id, '3_EBS_TARGET_RULES', 'CUSTOMER', r_c.stg_cust_id, r_c.tgt_account_number,
                'TARGET_OU_EXISTING',
                'OU ' || l_proj.tgt_org_id || ': ' || l_csum.site_cnt || ' site(s), ' || l_csum.su_cnt || ' site use(s)',
                'WARNING', 'VAL-313',
                'Customer already has records in Target OU ' || l_proj.tgt_org_id || ' ('
                || l_csum.site_cnt || ' site(s), ' || l_csum.su_cnt || ' site use(s)'
                || case when l_csum.detail is not null then ': ' || l_csum.detail end || ').',
                'Review existing Target-OU setup, exclude already-present site uses in Excel (or exclude customer on Tab 1), and approve this warning on Step 5 to extend missing records.'
              );
            end if;
          end loop;
        end if;

        -- Target-OU-aware VAL-203 (L-03): ERROR when a non-BILL_TO site use references a Bill-To Location
        -- absent from both included staging BILL_TO rows AND active Target-OU BILL_TO site uses.
        for r_bt in (
          select su.stg_site_use_id, su.tgt_account_number, su.site_ref_code,
                 su.tgt_site_use_code, su.tgt_bill_to_location_code, c.src_cust_account_id
            from xxcr_stg_site_uses su
            join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id and s.include_yn = 'Y'
            join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id and c.include_yn = 'Y'
           where su.project_id = p_project_id
             and su.include_yn = 'Y'
             and su.tgt_site_use_code <> 'BILL_TO'
             and trim(su.tgt_bill_to_location_code) is not null
             and not exists (
               select 1
                 from xxcr_stg_site_uses bt
                 join xxcr_stg_sites bt_s on bt_s.stg_site_id = bt.stg_site_id and bt_s.include_yn = 'Y'
                where bt.project_id = su.project_id
                  and bt.stg_cust_id = su.stg_cust_id
                  and bt.include_yn = 'Y'
                  and bt.tgt_site_use_code = 'BILL_TO'
                  and trim(bt.tgt_location_code) = trim(su.tgt_bill_to_location_code)
             )
        ) loop
          if r_bt.src_cust_account_id is null
             or not l_tgt_bt_loc.exists(to_char(r_bt.src_cust_account_id) || '|' || trim(r_bt.tgt_bill_to_location_code)) then
            insert into xxcr_val_errors (
              project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
              column_name, invalid_value, severity, error_code, error_message, suggested_fix
            ) values (
              p_project_id, '2_HIERARCHY', 'SITE_USE', r_bt.stg_site_use_id, r_bt.tgt_account_number, r_bt.site_ref_code,
              'TGT_BILL_TO_LOCATION_CODE', r_bt.tgt_bill_to_location_code, 'ERROR', 'VAL-203',
              r_bt.tgt_site_use_code || ' references Bill-To Location ''' || r_bt.tgt_bill_to_location_code
              || ''' which is neither in included staging BILL_TO rows nor an active BILL_TO in Target OU ' || l_proj.tgt_org_id || '.',
              'Include the referenced BILL_TO site use, verify it exists actively in Target OU ' || l_proj.tgt_org_id || ', or clear TGT_BILL_TO_LOCATION_CODE.'
            );
          end if;
        end loop;
      end if;

      -- 314-A: Included EXTEND_OU CUSTOMER active account/party/lineage parity
      select distinct c.src_cust_account_id
        bulk collect into l_ids
        from xxcr_stg_customers c
       where c.project_id = p_project_id
         and c.include_yn = 'Y'
         and c.action_code = 'EXTEND_OU'
         and c.src_cust_account_id is not null;

      l_lo := 1;
      while l_lo <= l_ids.count loop
        l_hi := least(l_lo + l_chunk_sz - 1, l_ids.count);
        l_sql := 'select /*+ driving_site(hca) */ '
              || 'hca.cust_account_id, hca.party_id, hca.account_number, '
              || 'nvl(hca.status, ''I'') as acct_status, '
              || 'nvl(hp.status, ''I'') as party_status, '
              || 'upper(trim(hp.party_type)) as party_type '
              || 'from apps.hz_cust_accounts@' || lower(l_link) || ' hca '
              || 'left join apps.hz_parties@' || lower(l_link) || ' hp '
              || 'on hp.party_id = hca.party_id '
              || 'where hca.cust_account_id in (';
        for i in l_lo .. l_hi loop
          if i > l_lo then l_sql := l_sql || ','; end if;
          l_sql := l_sql || ':c_' || i;
        end loop;
        l_sql := l_sql || ')';

        l_cur := dbms_sql.open_cursor;
        begin
          dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
          for i in l_lo .. l_hi loop
            dbms_sql.bind_variable(l_cur, ':c_' || i, l_ids(i));
          end loop;
          l_ret := dbms_sql.execute(l_cur);
          l_rc  := dbms_sql.to_refcursor(l_cur);
          l_cur := null;
          fetch l_rc bulk collect into l_cust_rows;
          close l_rc;
        exception
          when others then
            if l_cur is not null and dbms_sql.is_open(l_cur) then dbms_sql.close_cursor(l_cur); end if;
            if l_rc%isopen then close l_rc; end if;
            raise;
        end;

        for i in 1 .. l_cust_rows.count loop
          l_cust_map(to_char(l_cust_rows(i).cust_account_id)) := l_cust_rows(i);
        end loop;
        l_lo := l_hi + 1;
      end loop;

      for r_c in (
        select c.stg_cust_id, c.src_cust_account_id, c.src_party_id,
               nvl(c.tgt_account_number, c.src_account_number) as eff_acct_num,
               upper(trim(nvl(c.src_party_type, 'ORGANIZATION'))) as eff_party_type
          from xxcr_stg_customers c
         where c.project_id = p_project_id
           and c.include_yn = 'Y'
           and c.action_code = 'EXTEND_OU'
           and c.src_cust_account_id is not null
      ) loop
        l_ckey   := to_char(r_c.src_cust_account_id);
        l_reason := null;
        l_inv_val := null;
        if not l_cust_map.exists(l_ckey) then
          l_reason  := 'Source EBS Customer Account ID ' || r_c.src_cust_account_id || ' does not exist in EBS.';
          l_inv_val := 'CUST_ACCOUNT_ID=' || r_c.src_cust_account_id || ' (MISSING)';
        else
          if l_cust_map(l_ckey).acct_status <> 'A' or l_cust_map(l_ckey).party_status <> 'A' then
            l_reason  := 'Source EBS Customer Account ' || r_c.eff_acct_num || ' (Account STATUS='
                         || l_cust_map(l_ckey).acct_status || ', Party STATUS=' || l_cust_map(l_ckey).party_status
                         || ') is inactive in EBS.';
            l_inv_val := 'ACCT=' || l_cust_map(l_ckey).acct_status || ', PARTY=' || l_cust_map(l_ckey).party_status;
          elsif nvl(l_cust_map(l_ckey).party_id, -1) <> nvl(r_c.src_party_id, -2)
                or nvl(l_cust_map(l_ckey).account_number, '~') <> nvl(r_c.eff_acct_num, '~')
                or (r_c.eff_party_type is not null and nvl(l_cust_map(l_ckey).party_type, '~') <> r_c.eff_party_type) then
            l_reason  := 'Source EBS Customer Account ID ' || r_c.src_cust_account_id
                         || ' no longer matches staged Party ID / Account Number / Party Type in EBS.';
            l_inv_val := 'CUST_ACCOUNT_ID=' || r_c.src_cust_account_id || ' (MISMATCH)';
          end if;
        end if;

        if l_reason is not null then
          insert into xxcr_val_errors (
            project_id, val_stage, entity_level, stg_row_id, account_number,
            column_name, invalid_value, severity, error_code, error_message, suggested_fix
          ) values (
            p_project_id, '3_EBS_TARGET_RULES', 'CUSTOMER', r_c.stg_cust_id, r_c.eff_acct_num,
            'SRC_CUST_ACCOUNT_ID', l_inv_val, 'ERROR', 'VAL-314', l_reason,
            'Exclude this inactive or mismatched customer (set Include = N on Tab 1_Customers in Excel), or reactivate the Customer Account / Party in EBS.'
          );
        end if;
      end loop;

      -- 314-B: Included REUSE_PARTY_SITE active Party Site & Source Account Site parity
      select distinct coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id)
        bulk collect into l_ids
        from xxcr_stg_sites s
        join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
       where s.project_id = p_project_id
         and s.include_yn = 'Y'
         and c.include_yn = 'Y'
         and c.action_code = 'EXTEND_OU'
         and nvl(s.address_mode, 'REUSE_PARTY_SITE') = 'REUSE_PARTY_SITE'
         and coalesce(s.tgt_reuse_party_site_id, s.src_party_site_id) is not null;

      l_lo := 1;
      while l_lo <= l_ids.count loop
        l_hi := least(l_lo + l_chunk_sz - 1, l_ids.count);
        l_sql := 'select /*+ driving_site(hps) */ '
              || 'hps.party_site_id, hps.party_id, hps.location_id, hps.party_site_number, '
              || 'nvl(hps.status, ''I'') as ps_status '
              || 'from apps.hz_party_sites@' || lower(l_link) || ' hps '
              || 'where hps.party_site_id in (';
        for i in l_lo .. l_hi loop
          if i > l_lo then l_sql := l_sql || ','; end if;
          l_sql := l_sql || ':p_' || i;
        end loop;
        l_sql := l_sql || ')';

        l_cur := dbms_sql.open_cursor;
        begin
          dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
          for i in l_lo .. l_hi loop
            dbms_sql.bind_variable(l_cur, ':p_' || i, l_ids(i));
          end loop;
          l_ret := dbms_sql.execute(l_cur);
          l_rc  := dbms_sql.to_refcursor(l_cur);
          l_cur := null;
          fetch l_rc bulk collect into l_ps_rows;
          close l_rc;
        exception
          when others then
            if l_cur is not null and dbms_sql.is_open(l_cur) then dbms_sql.close_cursor(l_cur); end if;
            if l_rc%isopen then close l_rc; end if;
            raise;
        end;

        for i in 1 .. l_ps_rows.count loop
          l_ps_map(to_char(l_ps_rows(i).party_site_id)) := l_ps_rows(i);
        end loop;
        l_lo := l_hi + 1;
      end loop;

      select distinct s.src_cust_acct_site_id
        bulk collect into l_ids
        from xxcr_stg_sites s
        join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
       where s.project_id = p_project_id
         and s.include_yn = 'Y'
         and c.include_yn = 'Y'
         and c.action_code = 'EXTEND_OU'
         and nvl(s.address_mode, 'REUSE_PARTY_SITE') = 'REUSE_PARTY_SITE'
         and s.tgt_reuse_party_site_id is null
         and s.src_cust_acct_site_id is not null;

      l_lo := 1;
      while l_lo <= l_ids.count loop
        l_hi := least(l_lo + l_chunk_sz - 1, l_ids.count);
        l_sql := 'select /*+ driving_site(cas) */ '
              || 'cas.cust_acct_site_id, nvl(cas.status, ''I'') as cas_status '
              || 'from apps.hz_cust_acct_sites_all@' || lower(l_link) || ' cas '
              || 'where cas.cust_acct_site_id in (';
        for i in l_lo .. l_hi loop
          if i > l_lo then l_sql := l_sql || ','; end if;
          l_sql := l_sql || ':s_' || i;
        end loop;
        l_sql := l_sql || ')';

        l_cur := dbms_sql.open_cursor;
        begin
          dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
          for i in l_lo .. l_hi loop
            dbms_sql.bind_variable(l_cur, ':s_' || i, l_ids(i));
          end loop;
          l_ret := dbms_sql.execute(l_cur);
          l_rc  := dbms_sql.to_refcursor(l_cur);
          l_cur := null;
          fetch l_rc bulk collect into l_stat_rows;
          close l_rc;
        exception
          when others then
            if l_cur is not null and dbms_sql.is_open(l_cur) then dbms_sql.close_cursor(l_cur); end if;
            if l_rc%isopen then close l_rc; end if;
            raise;
        end;

        for i in 1 .. l_stat_rows.count loop
          l_cas_map(to_char(l_stat_rows(i).ebs_id)) := l_stat_rows(i).ebs_status;
        end loop;
        l_lo := l_hi + 1;
      end loop;

      for r_s in (
        select s.stg_site_id,
               nvl(s.tgt_account_number, nvl(c.tgt_account_number, c.src_account_number)) as eff_acct_num,
               s.site_ref_code,
               s.src_cust_acct_site_id,
               s.src_party_site_id,
               s.src_location_id,
               s.tgt_reuse_party_site_id,
               s.tgt_reuse_location_id,
               c.src_party_id
          from xxcr_stg_sites s
          join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
         where s.project_id = p_project_id
           and s.include_yn = 'Y'
           and c.include_yn = 'Y'
           and c.action_code = 'EXTEND_OU'
           and nvl(s.address_mode, 'REUSE_PARTY_SITE') = 'REUSE_PARTY_SITE'
      ) loop
        l_eff_ps_id  := coalesce(r_s.tgt_reuse_party_site_id, r_s.src_party_site_id);
        l_eff_loc_id := coalesce(r_s.tgt_reuse_location_id, r_s.src_location_id);
        l_reason     := null;
        l_inv_val    := null;

        if l_eff_ps_id is null then
          l_reason  := 'Missing Party Site ID for REUSE_PARTY_SITE.';
          l_inv_val := 'PARTY_SITE_ID=NULL';
        elsif not l_ps_map.exists(to_char(l_eff_ps_id)) then
          l_reason  := 'Party Site ID ' || l_eff_ps_id || ' does not exist in EBS.';
          l_inv_val := 'PARTY_SITE_ID=' || l_eff_ps_id || ' (MISSING)';
        else
          l_ps_rec := l_ps_map(to_char(l_eff_ps_id));
          if l_ps_rec.ps_status <> 'A' then
            l_reason  := 'Source EBS Party Site #' || nvl(l_ps_rec.party_site_number, to_char(l_eff_ps_id))
                         || ' (ID ' || l_eff_ps_id || ') is inactive in EBS (STATUS=' || l_ps_rec.ps_status || ')';
            l_inv_val := 'PARTY_SITE_ID=' || l_eff_ps_id || ' (STATUS=' || l_ps_rec.ps_status || ')';
          elsif l_ps_rec.party_id <> r_s.src_party_id then
            l_reason  := 'Source EBS Party Site ID ' || l_eff_ps_id || ' belongs to Party ID ' || l_ps_rec.party_id
                         || ' instead of Customer Party ID ' || r_s.src_party_id;
            l_inv_val := 'PARTY_SITE_ID=' || l_eff_ps_id || ' (PARTY_MISMATCH)';
          elsif l_eff_loc_id is not null and nvl(l_ps_rec.location_id, -1) <> l_eff_loc_id then
            l_reason  := 'Source EBS Party Site ID ' || l_eff_ps_id || ' has Location ID '
                         || nvl(to_char(l_ps_rec.location_id), 'NULL') || ' instead of staged Location ID ' || l_eff_loc_id;
            l_inv_val := 'PARTY_SITE_ID=' || l_eff_ps_id || ' (LOC_MISMATCH)';
          end if;
        end if;

        l_ver_site_active := l_ver_site_by_stg.exists(to_char(r_s.stg_site_id))
                             and l_active_tgt_sites.exists(to_char(l_ver_site_by_stg(to_char(r_s.stg_site_id))));

        if r_s.tgt_reuse_party_site_id is null
           and r_s.src_cust_acct_site_id is not null
           and not l_ver_site_active then
          l_cas_key := to_char(r_s.src_cust_acct_site_id);
          if not l_cas_map.exists(l_cas_key) then
            l_reason  := case when l_reason is not null then l_reason || '; ' end
                         || 'Source Account Site ' || r_s.src_cust_acct_site_id || ' does not exist in EBS';
            l_inv_val := nvl(l_inv_val, 'CUST_ACCT_SITE_ID=' || r_s.src_cust_acct_site_id || ' (MISSING)');
          elsif l_cas_map(l_cas_key) <> 'A' then
            l_reason  := case when l_reason is not null then l_reason || '; ' end
                         || 'Source Account Site ' || r_s.src_cust_acct_site_id
                         || ' is inactive in EBS (STATUS=' || l_cas_map(l_cas_key) || ')';
            l_inv_val := case
                           when l_inv_val is not null then substr(l_inv_val || ', ACCT_SITE=' || l_cas_map(l_cas_key), 1, 240)
                           else 'CUST_ACCT_SITE_ID=' || r_s.src_cust_acct_site_id || ' (STATUS=' || l_cas_map(l_cas_key) || ')'
                         end;
          end if;
        end if;

        if l_reason is not null then
          insert into xxcr_val_errors (
            project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
            column_name, invalid_value, severity, error_code, error_message, suggested_fix
          ) values (
            p_project_id, '3_EBS_TARGET_RULES', 'SITE', r_s.stg_site_id, r_s.eff_acct_num, r_s.site_ref_code,
            'SRC_PARTY_SITE_ID', l_inv_val, 'ERROR', 'VAL-314',
            r_s.site_ref_code || ': ' || l_reason || ' — EBS rejects inactive or mismatched Party Sites.',
            'Exclude this inactive site (set Include = N on Tab 2_Sites in Excel, which automatically excludes its child site uses and credit rows), or reactivate the Party Site / Account Site in EBS.'
          );
        end if;
      end loop;

      -- 314-C: Included SITE_USE active source site use parity (exempt only if verified active in Target OU)
      select distinct su.src_site_use_id
        bulk collect into l_ids
        from xxcr_stg_site_uses su
        join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
        join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
       where su.project_id = p_project_id
         and su.include_yn = 'Y'
         and s.include_yn = 'Y'
         and c.include_yn = 'Y'
         and c.action_code = 'EXTEND_OU'
         and su.src_site_use_id is not null;

      l_lo := 1;
      while l_lo <= l_ids.count loop
        l_hi := least(l_lo + l_chunk_sz - 1, l_ids.count);
        l_sql := 'select /*+ driving_site(su) */ '
              || 'su.site_use_id, nvl(su.status, ''I'') as su_status '
              || 'from apps.hz_cust_site_uses_all@' || lower(l_link) || ' su '
              || 'where su.site_use_id in (';
        for i in l_lo .. l_hi loop
          if i > l_lo then l_sql := l_sql || ','; end if;
          l_sql := l_sql || ':u_' || i;
        end loop;
        l_sql := l_sql || ')';

        l_cur := dbms_sql.open_cursor;
        begin
          dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
          for i in l_lo .. l_hi loop
            dbms_sql.bind_variable(l_cur, ':u_' || i, l_ids(i));
          end loop;
          l_ret := dbms_sql.execute(l_cur);
          l_rc  := dbms_sql.to_refcursor(l_cur);
          l_cur := null;
          fetch l_rc bulk collect into l_stat_rows;
          close l_rc;
        exception
          when others then
            if l_cur is not null and dbms_sql.is_open(l_cur) then dbms_sql.close_cursor(l_cur); end if;
            if l_rc%isopen then close l_rc; end if;
            raise;
        end;

        for i in 1 .. l_stat_rows.count loop
          l_su_map(to_char(l_stat_rows(i).ebs_id)) := l_stat_rows(i).ebs_status;
        end loop;
        l_lo := l_hi + 1;
      end loop;

      for r_su in (
        select su.stg_site_use_id,
               nvl(su.tgt_account_number, nvl(c.tgt_account_number, c.src_account_number)) as eff_acct_num,
               su.site_ref_code,
               su.src_site_use_id,
               su.tgt_site_use_code,
               su.tgt_location_code
          from xxcr_stg_site_uses su
          join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
          join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
         where su.project_id = p_project_id
           and su.include_yn = 'Y'
           and s.include_yn = 'Y'
           and c.include_yn = 'Y'
           and c.action_code = 'EXTEND_OU'
           and su.src_site_use_id is not null
      ) loop
        l_ver_su_active := l_ver_su_by_stg.exists(to_char(r_su.stg_site_use_id))
                           and l_active_tgt_sus.exists(to_char(l_ver_su_by_stg(to_char(r_su.stg_site_use_id))));
        l_su_key := to_char(r_su.src_site_use_id);
        if not l_ver_su_active
           and (not l_su_map.exists(l_su_key) or l_su_map(l_su_key) <> 'A') then
          if l_su_map.exists(l_su_key) then
            l_inv_val := r_su.tgt_site_use_code || ' ' || nvl(r_su.tgt_location_code, to_char(r_su.src_site_use_id))
                         || ' (STATUS=' || l_su_map(l_su_key) || ')';
            l_reason  := 'Source EBS ' || r_su.tgt_site_use_code || ' Site Use (Location ' || nvl(r_su.tgt_location_code, '?')
                         || ', ID ' || r_su.src_site_use_id || ') is inactive in EBS (STATUS=' || l_su_map(l_su_key) || ').';
          else
            l_inv_val := r_su.tgt_site_use_code || ' ' || nvl(r_su.tgt_location_code, to_char(r_su.src_site_use_id))
                         || ' (STATUS=MISSING)';
            l_reason  := 'Source EBS ' || r_su.tgt_site_use_code || ' Site Use (Location ' || nvl(r_su.tgt_location_code, '?')
                         || ', ID ' || r_su.src_site_use_id || ') is missing in EBS.';
          end if;
          insert into xxcr_val_errors (
            project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
            column_name, invalid_value, severity, error_code, error_message, suggested_fix
          ) values (
            p_project_id, '3_EBS_TARGET_RULES', 'SITE_USE', r_su.stg_site_use_id, r_su.eff_acct_num, r_su.site_ref_code,
            'SRC_SITE_USE_ID', l_inv_val, 'ERROR', 'VAL-314', l_reason,
            'Exclude this inactive site use (set Include = N on Tab 3_Site_Uses_GL, or set Include = N on its parent site on Tab 2_Sites), or reactivate it in EBS.'
          );
        end if;
      end loop;

      -- 314-D: Included REUSE_PERSON CONTACT active relationship, person subject_id & source role parity (H2)
      select distinct ct.src_rel_party_id
        bulk collect into l_ids
        from xxcr_stg_contacts ct
        join xxcr_stg_sites s on s.stg_site_id = ct.stg_site_id
        join xxcr_stg_customers c on c.stg_cust_id = ct.stg_cust_id
       where ct.project_id = p_project_id
         and ct.include_yn = 'Y'
         and s.include_yn = 'Y'
         and c.include_yn = 'Y'
         and c.action_code = 'EXTEND_OU'
         and nvl(ct.contact_action, 'REUSE_PERSON') = 'REUSE_PERSON'
         and ct.src_rel_party_id is not null;

      l_lo := 1;
      while l_lo <= l_ids.count loop
        l_hi := least(l_lo + l_chunk_sz - 1, l_ids.count);
        l_sql := 'select /*+ driving_site(hr) */ '
              || 'hr.party_id as rel_party_id, hr.object_id as org_party_id, hr.subject_id as subj_id, count(*) as active_cnt '
              || 'from apps.hz_relationships@' || lower(l_link) || ' hr '
              || 'join apps.hz_parties@' || lower(l_link) || ' hp_per '
              || 'on hp_per.party_id = hr.subject_id and hp_per.status = ''A'' '
              || 'where hr.subject_type = ''PERSON'' '
              || 'and hr.relationship_type = ''CONTACT'' '
              || 'and hr.directional_flag = ''F'' '
              || 'and hr.status = ''A'' '
              || 'and trunc(sysdate) between trunc(hr.start_date) and trunc(nvl(hr.end_date, sysdate)) '
              || 'and hr.party_id in (';
        for i in l_lo .. l_hi loop
          if i > l_lo then l_sql := l_sql || ','; end if;
          l_sql := l_sql || ':r_' || i;
        end loop;
        l_sql := l_sql || ') group by hr.party_id, hr.object_id, hr.subject_id';

        l_cur := dbms_sql.open_cursor;
        begin
          dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
          for i in l_lo .. l_hi loop
            dbms_sql.bind_variable(l_cur, ':r_' || i, l_ids(i));
          end loop;
          l_ret := dbms_sql.execute(l_cur);
          l_rc  := dbms_sql.to_refcursor(l_cur);
          l_cur := null;
          fetch l_rc bulk collect into l_rel_rows;
          close l_rc;
        exception
          when others then
            if l_cur is not null and dbms_sql.is_open(l_cur) then dbms_sql.close_cursor(l_cur); end if;
            if l_rc%isopen then close l_rc; end if;
            raise;
        end;

        for i in 1 .. l_rel_rows.count loop
          l_rel_key      := to_char(l_rel_rows(i).rel_party_id) || '|' || to_char(l_rel_rows(i).org_party_id);
          l_rel_subj_key := l_rel_key || '|' || to_char(l_rel_rows(i).subj_id);
          l_rel_map(l_rel_key) := case when l_rel_map.exists(l_rel_key) then l_rel_map(l_rel_key) else 0 end + l_rel_rows(i).active_cnt;
          l_rel_subj_map(l_rel_subj_key) := l_rel_rows(i).active_cnt;
        end loop;
        l_lo := l_hi + 1;
      end loop;

      select distinct ct.src_cust_account_role_id
        bulk collect into l_ids
        from xxcr_stg_contacts ct
        join xxcr_stg_sites s on s.stg_site_id = ct.stg_site_id
        join xxcr_stg_customers c on c.stg_cust_id = ct.stg_cust_id
       where ct.project_id = p_project_id
         and ct.include_yn = 'Y'
         and s.include_yn = 'Y'
         and c.include_yn = 'Y'
         and c.action_code = 'EXTEND_OU'
         and nvl(ct.contact_action, 'REUSE_PERSON') = 'REUSE_PERSON'
         and ct.src_cust_account_role_id is not null;

      l_lo := 1;
      while l_lo <= l_ids.count loop
        l_hi := least(l_lo + l_chunk_sz - 1, l_ids.count);
        l_sql := 'select /*+ driving_site(hcar) */ '
              || 'hcar.cust_account_role_id, '
              || 'case when hcar.status = ''A'' and hcar.role_type = ''CONTACT'' then ''A'' '
              || 'else nvl(hcar.status, ''I'') || ''/'' || nvl(hcar.role_type, ''NULL'') end as role_stat '
              || 'from apps.hz_cust_account_roles@' || lower(l_link) || ' hcar '
              || 'where hcar.cust_account_role_id in (';
        for i in l_lo .. l_hi loop
          if i > l_lo then l_sql := l_sql || ','; end if;
          l_sql := l_sql || ':rl_' || i;
        end loop;
        l_sql := l_sql || ')';

        l_cur := dbms_sql.open_cursor;
        begin
          dbms_sql.parse(l_cur, l_sql, dbms_sql.native);
          for i in l_lo .. l_hi loop
            dbms_sql.bind_variable(l_cur, ':rl_' || i, l_ids(i));
          end loop;
          l_ret := dbms_sql.execute(l_cur);
          l_rc  := dbms_sql.to_refcursor(l_cur);
          l_cur := null;
          fetch l_rc bulk collect into l_stat_rows;
          close l_rc;
        exception
          when others then
            if l_cur is not null and dbms_sql.is_open(l_cur) then dbms_sql.close_cursor(l_cur); end if;
            if l_rc%isopen then close l_rc; end if;
            raise;
        end;

        for i in 1 .. l_stat_rows.count loop
          l_role_map(to_char(l_stat_rows(i).ebs_id)) := l_stat_rows(i).ebs_status;
        end loop;
        l_lo := l_hi + 1;
      end loop;

      for r_ct in (
        select ct.stg_contact_id,
               nvl(ct.tgt_account_number, nvl(c.tgt_account_number, c.src_account_number)) as eff_acct_num,
               s.site_ref_code,
               ct.src_rel_party_id,
               ct.src_person_party_id,
               ct.src_cust_account_role_id,
               c.src_party_id
          from xxcr_stg_contacts ct
          join xxcr_stg_sites s on s.stg_site_id = ct.stg_site_id
          join xxcr_stg_customers c on c.stg_cust_id = ct.stg_cust_id
         where ct.project_id = p_project_id
           and ct.include_yn = 'Y'
           and s.include_yn = 'Y'
           and c.include_yn = 'Y'
           and c.action_code = 'EXTEND_OU'
           and nvl(ct.contact_action, 'REUSE_PERSON') = 'REUSE_PERSON'
      ) loop
        l_rel_key      := to_char(r_ct.src_rel_party_id) || '|' || to_char(r_ct.src_party_id);
        l_rel_subj_key := l_rel_key || '|' || to_char(r_ct.src_person_party_id);
        l_reason       := null;
        l_inv_val      := null;

        if r_ct.src_person_party_id is not null then
          l_rel_cnt := case when l_rel_subj_map.exists(l_rel_subj_key) then l_rel_subj_map(l_rel_subj_key) else 0 end;
        else
          l_rel_cnt := case when l_rel_map.exists(l_rel_key) then l_rel_map(l_rel_key) else 0 end;
        end if;

        if r_ct.src_rel_party_id is null or l_rel_cnt <> 1 then
          if r_ct.src_rel_party_id is not null and l_rel_cnt > 1 then
            l_inv_val := 'REL_PARTY_ID=' || r_ct.src_rel_party_id || ' (AMBIGUOUS:' || l_rel_cnt || ')';
            l_reason  := 'Source EBS CONTACT relationship (REL_PARTY_ID=' || r_ct.src_rel_party_id || ') matches multiple active rows in EBS.';
          else
            l_inv_val := 'REL_PARTY_ID=' || nvl(to_char(r_ct.src_rel_party_id), 'NULL') || ' (INACTIVE_OR_MISSING)';
            l_reason  := 'Source EBS REUSE_PERSON CONTACT relationship (REL_PARTY_ID=' || nvl(to_char(r_ct.src_rel_party_id), 'NULL')
                         || ') is missing, inactive, expired, has an inactive person, or no longer matches the staged organization/person in EBS.';
          end if;
        end if;

        if r_ct.src_cust_account_role_id is not null then
          l_role_key := to_char(r_ct.src_cust_account_role_id);
          if not l_role_map.exists(l_role_key) or l_role_map(l_role_key) <> 'A' then
            l_reason := case when l_reason is not null then l_reason || '; ' end
                        || 'Source EBS Contact Account Role ID ' || r_ct.src_cust_account_role_id
                        || ' is missing, inactive, or not a CONTACT role ('
                        || case when l_role_map.exists(l_role_key) then l_role_map(l_role_key) else 'MISSING' end || ').';
            l_inv_val := nvl(l_inv_val, 'ROLE_ID=' || r_ct.src_cust_account_role_id || ' ('
                         || case when l_role_map.exists(l_role_key) then l_role_map(l_role_key) else 'MISSING' end || ')');
          end if;
        end if;

        if l_reason is not null then
          insert into xxcr_val_errors (
            project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
            column_name, invalid_value, severity, error_code, error_message, suggested_fix
          ) values (
            p_project_id, '3_EBS_TARGET_RULES', 'CONTACT', r_ct.stg_contact_id, r_ct.eff_acct_num, r_ct.site_ref_code,
            'SRC_REL_PARTY_ID', substr(l_inv_val, 1, 240), 'ERROR', 'VAL-314', substr(l_reason, 1, 1000),
            'Exclude this contact (set Include = N on Tab 4_Contacts in Excel) or reactivate the Contact relationship / Person / Account Role in EBS.'
          );
        end if;
      end loop;
    end;

    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'PROFILE_AMT', pa.stg_prof_amt_id, pa.tgt_account_number, pa.site_ref_code,
           'TGT_CURRENCY_CODE', pa.currency_code, 'ERROR', 'VAL-310',
           'Multiple included credit rows use this currency for the same site use.',
           'Keep one included credit row per site use and currency.'
      from (
        select a.stg_prof_amt_id, a.tgt_account_number, a.site_ref_code,
               upper(trim(a.tgt_currency_code)) as currency_code,
               count(*) over (partition by a.stg_site_use_id, upper(trim(a.tgt_currency_code))) as currency_count
          from xxcr_stg_profile_amts a
         where a.project_id = p_project_id
           and a.include_yn = 'Y'
           and a.stg_site_use_id is not null
      ) pa
     where pa.currency_count > 1;

    -- =========================================================================
    -- STAGE 4: TCA Shared-Object Protection & Duplicate Guards
    -- =========================================================================
    -- D-01: The frozen source snapshots are stored in the SRC_* columns.
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number,
      column_name, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'CUSTOMER', c.stg_cust_id, c.tgt_account_number,
           'SHARED_ACCOUNT', 'ERROR', 'VAL-311',
           'D-01 EXTEND_OU does not mutate shared accounts or parties. Shared values differ from the source snapshot.',
           'Restore the source account and party values or exclude the customer.'
      from xxcr_stg_customers c
     where c.project_id = p_project_id
       and c.include_yn = 'Y'
       and (decode(trim(c.tgt_account_number), trim(c.src_account_number), 0, 1) = 1
         or decode(trim(c.tgt_party_name), trim(c.src_party_name), 0, 1) = 1
         or decode(trim(c.tgt_account_name), trim(c.src_account_name), 0, 1) = 1
         or decode(trim(c.tgt_tax_reference), trim(c.src_tax_reference), 0, 1) = 1)
    union all
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'CONTACT', ct.stg_contact_id, ct.tgt_account_number,
           'SHARED_PERSON', 'ERROR', 'VAL-311',
           'D-01 REUSE_PERSON does not mutate shared people. Shared values differ from the source snapshot.',
           'Restore the source person values or exclude the contact.'
      from xxcr_stg_contacts ct
     where ct.project_id = p_project_id
       and ct.include_yn = 'Y'
       and ct.src_person_party_id is not null
       and (decode(trim(ct.tgt_first_name), trim(ct.src_first_name), 0, 1) = 1
         or decode(trim(ct.tgt_last_name), trim(ct.src_last_name), 0, 1) = 1
         or decode(trim(ct.tgt_job_title), trim(ct.src_job_title), 0, 1) = 1
         or decode(trim(ct.tgt_department), trim(ct.src_department), 0, 1) = 1
         or decode(lower(trim(ct.tgt_email_address)), lower(trim(ct.src_email_address)), 0, 1) = 1
         or decode(trim(ct.tgt_phone_country_code), trim(ct.src_phone_country_code), 0, 1) = 1
         or decode(trim(ct.tgt_phone_area_code), trim(ct.src_phone_area_code), 0, 1) = 1
         or decode(trim(ct.tgt_phone_number), trim(ct.src_phone_number), 0, 1) = 1
         or decode(trim(ct.tgt_phone_extension), trim(ct.src_phone_extension), 0, 1) = 1
         or decode(trim(ct.tgt_mobile_number), trim(ct.src_mobile_number), 0, 1) = 1
         or decode(trim(ct.tgt_fax_number), trim(ct.src_fax_number), 0, 1) = 1);

    -- 4.1 Modified Shared Address Notification (Creates new HZ_PARTY_SITE instead of corrupting source OU)
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'SITE', s.stg_site_id, s.tgt_account_number, s.site_ref_code,
           'ADDRESS_MODE', xxcr_rollout_pkg.format_val401_invalid_value(
             s.tgt_country, s.tgt_address1, s.tgt_address2, s.tgt_address3, s.tgt_address4,
             s.tgt_city, s.tgt_state, s.tgt_province, s.tgt_county, s.tgt_postal_code
           ), 'WARNING', 'VAL-401',
           'Physical address was modified from Source Party Site #' || s.src_party_site_number ||
           '. Mode switched to NEW_ADDRESS so Source OU address is not overwritten.',
           'Review and acknowledge if a new Party Site / Location is intended for the Target OU.'
      from xxcr_stg_sites s
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and s.addr_changed_yn = 'Y'
       and s.src_party_site_id is not null;

    -- 4.2 Unresolved Duplicate Candidates Warning (Customer, Site, Site Use)
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '4_SHARED_OBJECT_GUARD',
           decode(d.entity_level, 'ADDRESS_SITE', 'SITE', d.entity_level),
           d.stg_row_id, d.account_number, d.site_ref_code,
           'DUPLICATE_CHECK', d.match_rule || ' (' || d.similarity_score || '%) | Surv#' || d.matched_stg_id, 'WARNING', 'VAL-402',
           'Unresolved duplicate candidate (' || d.detection_source || ', ' || d.match_rule || ', Score ' || d.similarity_score || '%): ' || d.matched_display,
           'Open "Find Duplicates" tab, download Workbook 1 (.xlsx), review decisions, and upload to merge.'
      from xxcr_duplicates d
     where d.project_id = p_project_id
       and d.resolution_action = 'OPEN'
       and d.entity_level <> 'CONTACT';

    -- 4.2b M2: Separate Informational Duplicate Contact Candidates into VAL-404 (INFO)
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'CONTACT',
           d.stg_row_id, d.account_number, d.site_ref_code,
           'DUPLICATE_CHECK', d.match_rule || ' (' || d.similarity_score || '%) | Surv#' || d.matched_stg_id, 'INFO', 'VAL-404',
           'Informational duplicate contact candidate (' || d.match_rule || ', Score ' || d.similarity_score || '%): ' || d.matched_display,
           'Review in Workbook 1 Tab 3 (3_Contact_Duplicates): verbatim clones default to EXCLUDE_DUPLICATE, distinct persons default to KEEP_BOTH.'
      from xxcr_duplicates d
     where d.project_id = p_project_id
       and d.resolution_action = 'OPEN'
       and d.entity_level = 'CONTACT';

    -- 4.3 Restricted Party Screening / Denied Party Hold Compliance Warning (Tier 1 DFF TREX_RP_SCREENING = 'Y')
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'SITE', s.stg_site_id, s.tgt_account_number, s.site_ref_code,
           'TGT_RPS_HOLD_FLAG', s.tgt_rps_hold_flag, 'WARNING', 'VAL-403',
           'Site carries Denied Party Hold (TREX_RP_SCREENING = Y) in Source OU.',
           'Review with Trade Compliance whether this site should be excluded (INCLUDE_YN = N) or carried over on RPS Hold.'
      from xxcr_stg_sites s
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and upper(trim(s.tgt_rps_hold_flag)) = 'Y';

    -- 4.4 Multi-Currency Credit Limit Guard (Order Limit > Overall Limit on XXCR_STG_PROFILE_AMTS — Account & Site-Use levels)
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '3_EBS_TARGET_RULES', 'PROFILE_AMT', pa.stg_prof_amt_id, pa.tgt_account_number, pa.site_ref_code,
           'MULTI_CURR_CREDIT_LIMIT', pa.tgt_currency_code || ': ' || pa.tgt_trx_credit_limit || ' > ' || pa.tgt_overall_credit_limit,
           'ERROR', 'VAL-305',
           'Multi-Currency Credit Limit (' || pa.tgt_currency_code || ') Order Limit (' || pa.tgt_trx_credit_limit ||
           ') exceeds Overall Credit Limit (' || pa.tgt_overall_credit_limit || ').',
           'Correct the currency row on Tab 5 (Multi-Currency Credit) so Order Limit <= Overall Limit.'
      from xxcr_stg_profile_amts pa
     where pa.project_id = p_project_id
       and pa.include_yn = 'Y'
       and pa.tgt_overall_credit_limit > 0
       and pa.tgt_trx_credit_limit > pa.tgt_overall_credit_limit;

    -- 4.5 Live EBS Drift Detection from Catch-Up Load (VAL-405 WARNING)
    insert into xxcr_val_errors (
      project_id, val_stage, entity_level, stg_row_id, account_number, site_ref_code,
      column_name, invalid_value, severity, error_code, error_message, suggested_fix
    )
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'CUSTOMER', c.stg_cust_id, c.tgt_account_number, null,
           'EBS_DRIFT_NOTE', substr(c.ebs_drift_note, 1, 500), 'WARNING', 'VAL-405',
           'Live EBS changed after this customer was copied: ' || c.ebs_drift_note,
           'D-01 shared account and party attributes are read-only on Excel Tab 1. Review the source change in EBS, then approve this warning on Step 5 if the saved snapshot is acceptable.'
      from xxcr_stg_customers c
     where c.project_id = p_project_id
       and c.include_yn = 'Y'
       and c.ebs_drift_note is not null
    union all
    select p_project_id, '4_SHARED_OBJECT_GUARD', 'SITE', s.stg_site_id, s.tgt_account_number, s.site_ref_code,
           'EBS_DRIFT_NOTE', substr(s.ebs_drift_note, 1, 500), 'WARNING', 'VAL-405',
           'Live EBS changed after this address was copied: ' || s.ebs_drift_note,
           'Your saved edits were kept. Update this address in Excel (Tab 2) if you want the new EBS address, or approve this warning on Step 5 to keep your current address.'
      from xxcr_stg_sites s
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and s.ebs_drift_note is not null;

    -- H1: Restore prior Finance Acknowledgements where key and invalid_value are unchanged
    if l_ack_map.count > 0 then
      for r_new in (
        select error_id, entity_level, stg_row_id, error_code, column_name, invalid_value
          from xxcr_val_errors
         where project_id = p_project_id
           and severity = 'WARNING'
      ) loop
        l_ack_key := r_new.entity_level || '|' || r_new.stg_row_id || '|' || r_new.error_code
                     || '|' || nvl(r_new.column_name, '~') || '|' || substr(nvl(r_new.invalid_value, '~'), 1, 500);
        if l_ack_map.exists(l_ack_key) then
          update xxcr_val_errors
             set ack_yn = 'Y',
                 ack_by = l_ack_map(l_ack_key).ack_by,
                 ack_at = l_ack_map(l_ack_key).ack_at
           where error_id = r_new.error_id;
        end if;
      end loop;
    end if;

    -- =========================================================================
    -- Roll up Validation Status onto Staging Rows
    -- =========================================================================
    refresh_val_rollup(p_project_id, 'Y');

    if l_began then
      xxcr_ctx_pkg.end_system_update;
      l_began := false;
    end if;
  exception
    when others then
      if l_began then
        xxcr_ctx_pkg.end_system_update;
      end if;
      raise;
  end validate_project;

  function get_row_editor(
    p_entity_level in varchar2,
    p_stg_row_id   in number
  ) return varchar2 is
    -- R9: returns the CURRENT user when they edited this row at any time (xxcr_stg_edit_log),
    -- otherwise the last editor recorded on the row. Callers compare the result with the current user.
    l_user   varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
    l_editor varchar2(100);
    l_cnt    pls_integer := 0;
  begin
    if p_stg_row_id is null then
      return null;
    end if;
    select count(*)
      into l_cnt
      from xxcr_stg_edit_log l
     where l.entity_level = p_entity_level
       and l.stg_row_id   = p_stg_row_id
       and l.edited_by    = l_user
       and rownum = 1;
    if l_cnt > 0 then
      return l_user;
    end if;

    if p_entity_level = 'CUSTOMER' then
      select user_updated_by into l_editor from xxcr_stg_customers where stg_cust_id = p_stg_row_id;
    elsif p_entity_level = 'SITE' then
      select user_updated_by into l_editor from xxcr_stg_sites where stg_site_id = p_stg_row_id;
    elsif p_entity_level = 'SITE_USE' then
      select user_updated_by into l_editor from xxcr_stg_site_uses where stg_site_use_id = p_stg_row_id;
    elsif p_entity_level = 'CONTACT' then
      select user_updated_by into l_editor from xxcr_stg_contacts where stg_contact_id = p_stg_row_id;
    elsif p_entity_level = 'PROFILE_AMT' then
      select user_updated_by into l_editor from xxcr_stg_profile_amts where stg_prof_amt_id = p_stg_row_id;
    elsif p_entity_level = 'ACCT_RELATE' then
      select user_updated_by into l_editor from xxcr_stg_acct_relates where stg_relate_id = p_stg_row_id;
    elsif p_entity_level = 'PAYMENT_INSTR' then
      select user_updated_by into l_editor from xxcr_stg_payment_instr where stg_pmt_id = p_stg_row_id;
    end if;
    return upper(trim(l_editor));
  exception
    when no_data_found then
      return null;
  end get_row_editor;

  function user_edited_project(
    p_project_id in number,
    p_user       in varchar2
  ) return boolean is
    l_last_ext timestamp with time zone;
    l_user     varchar2(100) := upper(trim(p_user));
    l_cnt      pls_integer := 0;
  begin
    select nvl(last_extract_at, timestamp '1900-01-01 00:00:00 +00:00')
      into l_last_ext
      from xxcr_projects
     where project_id = p_project_id;
    -- R9: any edit by this user since extraction (edit history), not only rows where they are the last editor
    select count(*) into l_cnt from xxcr_stg_edit_log      where project_id = p_project_id and edited_by = l_user and edited_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;

    select count(*) into l_cnt from xxcr_stg_customers     where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;
    select count(*) into l_cnt from xxcr_stg_sites         where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;
    select count(*) into l_cnt from xxcr_stg_site_uses     where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;
    select count(*) into l_cnt from xxcr_stg_contacts      where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;
    select count(*) into l_cnt from xxcr_stg_profile_amts  where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;
    select count(*) into l_cnt from xxcr_stg_acct_relates  where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    if l_cnt > 0 then return true; end if;
    select count(*) into l_cnt from xxcr_stg_payment_instr where project_id = p_project_id and upper(user_updated_by) = l_user and user_updated_at > l_last_ext and rownum = 1;
    return l_cnt > 0;
  end user_edited_project;

  procedure acknowledge_warning(
    p_error_id          in number,
    p_ack_yn            in varchar2,
    p_admin_override_yn in varchar2 default 'N',
    p_revalidate        in boolean  default true
  ) is
    l_err        xxcr_val_errors%rowtype;
    l_project_id number;
    l_ack        varchar2(1)   := upper(trim(nvl(p_ack_yn, 'N')));
    l_ovr        varchar2(1)   := upper(trim(nvl(p_admin_override_yn, 'N')));
    l_user       varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
    l_role       varchar2(30);
    l_editor     varchar2(100);
  begin
    begin
      select project_id into l_project_id from xxcr_val_errors where error_id = p_error_id;
    exception
      when no_data_found then
        raise_application_error(-20535, 'Validation finding #' || p_error_id || ' no longer exists (refresh the grid).');
    end;

    lock_project_row(l_project_id);

    begin
      select * into l_err from xxcr_val_errors where error_id = p_error_id and project_id = l_project_id;
    exception
      when no_data_found then
        raise_application_error(-20535, 'Validation finding #' || p_error_id || ' was refreshed by a concurrent validation run (refresh the grid).');
    end;

    if not xxcr_security_pkg.can_approve_finance(l_err.project_id) then
      raise_application_error(-20534, 'Finance Approver or Rollout Administrator access is required to acknowledge validation warnings.');
    end if;

    if l_ack not in ('Y', 'N') then
      raise_application_error(-20535, 'Acknowledge flag must be Y or N.');
    end if;

    if l_ack = 'Y' then
      if l_err.severity <> 'WARNING' then
        raise_application_error(-20535, 'Only WARNING findings can be acknowledged; ERROR findings must be fixed in Excel and INFO findings require no sign-off.');
      end if;

      if nvl(l_err.ack_yn, 'N') = 'Y' then
        return;
      end if;

      l_role := xxcr_security_pkg.effective_role(l_err.project_id, l_user);

      if l_role = 'FINANCE_APPROVER' and user_edited_project(l_err.project_id, l_user) then
        raise_application_error(
          -20536,
          'Maker-Checker SoD Violation: You edited staging records on this project since extraction and cannot acknowledge warnings on the same project.'
        );
      end if;

      l_editor := get_row_editor(l_err.entity_level, l_err.stg_row_id);
      if l_editor = l_user and not (l_role = 'ROLLOUT_ADMIN' and l_ovr = 'Y') then
        raise_application_error(
          -20536,
          'Maker-Checker SoD Violation: You edited this staging record (' || l_err.entity_level || ' #' || l_err.stg_row_id
          || '); another Finance Approver must acknowledge its warning.'
        );
      end if;

      update xxcr_val_errors
         set ack_yn = 'Y',
             ack_by = l_user,
             ack_at = systimestamp
       where error_id = p_error_id
         and project_id = l_project_id;

      if sql%rowcount <> 1 then
        raise_application_error(-20535, 'Validation finding #' || p_error_id || ' no longer exists (refresh the grid).');
      end if;

      xxcr_security_pkg.log_security_event(
        p_event_code => 'WARNING_ACK',
        p_project_id => l_err.project_id,
        p_details    => 'ErrorID=' || p_error_id || '; Code=' || l_err.error_code
                        || case when l_editor = l_user and l_ovr = 'Y' then '; AdminOverride=Y' end
      );
    else
      if nvl(l_err.ack_yn, 'N') = 'Y' then
        update xxcr_val_errors
           set ack_yn = 'N',
               ack_by = null,
               ack_at = null
         where error_id = p_error_id
           and project_id = l_project_id;

        if sql%rowcount <> 1 then
          raise_application_error(-20535, 'Validation finding #' || p_error_id || ' no longer exists (refresh the grid).');
        end if;

        xxcr_security_pkg.log_security_event(
          p_event_code => 'WARNING_UNACK',
          p_project_id => l_err.project_id,
          p_details    => 'ErrorID=' || p_error_id || '; Code=' || l_err.error_code
        );
      end if;
    end if;

    if nvl(p_revalidate, true) then
      refresh_val_rollup(l_err.project_id, 'N');
    end if;
  end acknowledge_warning;

  procedure acknowledge_all_warnings(
    p_project_id        in  number,
    p_acked_cnt         out number,
    p_skipped_cnt       out number,
    p_admin_override_yn in  varchar2 default 'N'
  ) is
    l_user   varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION','APP_USER'), user)));
    l_role   varchar2(30);
    l_ovr    varchar2(1)   := upper(trim(nvl(p_admin_override_yn, 'N')));
    l_editor varchar2(100);
  begin
    p_acked_cnt   := 0;
    p_skipped_cnt := 0;

    if not xxcr_security_pkg.can_approve_finance(p_project_id) then
      raise_application_error(-20534, 'Finance Approver or Rollout Administrator access is required to acknowledge validation warnings.');
    end if;
    lock_project_row(p_project_id);

    l_role := xxcr_security_pkg.effective_role(p_project_id, l_user);

    if l_role = 'FINANCE_APPROVER' and user_edited_project(p_project_id, l_user) then
      raise_application_error(
        -20536,
        'Maker-Checker SoD Violation: You edited staging records on this project since extraction and cannot acknowledge warnings on the same project.'
      );
    end if;

    for r in (
      select error_id, entity_level, stg_row_id
        from xxcr_val_errors
       where project_id = p_project_id
         and severity = 'WARNING'
         and ack_yn = 'N'
    ) loop
      l_editor := get_row_editor(r.entity_level, r.stg_row_id);
      if l_editor = l_user and not (l_role = 'ROLLOUT_ADMIN' and l_ovr = 'Y') then
        p_skipped_cnt := p_skipped_cnt + 1;
      else
        update xxcr_val_errors
           set ack_yn = 'Y',
               ack_by = l_user,
               ack_at = systimestamp
         where error_id = r.error_id
           and project_id = p_project_id
           and severity = 'WARNING'
           and ack_yn = 'N';
        if sql%rowcount = 1 then
          p_acked_cnt := p_acked_cnt + 1;
        end if;
      end if;
    end loop;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'WARNINGS_SIGNED_OFF',
      p_project_id => p_project_id,
      p_details    => 'Acked=' || p_acked_cnt || '; Skipped(Maker-Checker)=' || p_skipped_cnt
                      || case when l_role = 'ROLLOUT_ADMIN' and l_ovr = 'Y' then '; AdminOverride=Y' end
    );

    refresh_val_rollup(p_project_id, 'N');
  end acknowledge_all_warnings;

  procedure exclude_target_ou_existing(
    p_project_id        in  number,
    p_excl_site_use_cnt out number,
    p_excl_site_cnt     out number,
    p_excl_cust_cnt     out number,
    p_cascaded_cnt      out number
  ) is
    c_epoch        constant timestamp with time zone := timestamp '1900-01-01 00:00:00 +00:00';
    l_proj         xxcr_projects%rowtype;
    l_latest_stg   timestamp with time zone := c_epoch;
    l_latest_recon timestamp with time zone;
    l_direct_sites pls_integer := 0;
    l_pruned_sites pls_integer := 0;
    l_child_before number := 0;
    l_child_after  number := 0;
    l_began        boolean := false;
  begin
    p_excl_site_use_cnt := 0;
    p_excl_site_cnt     := 0;
    p_excl_cust_cnt     := 0;
    p_cascaded_cnt      := 0;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_edit_data(p_project_id)) then
      raise_application_error(
        -20520,
        'Data Editor or Rollout Administrator access on the active project is required to exclude pre-existing Target-OU records.'
      );
    end if;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    if l_proj.tgt_org_id is null or l_proj.tgt_org_id = l_proj.src_org_id then
      raise_application_error(
        -20546,
        'Configure a Target Business Unit (different from Source Business Unit) on Step 3 before excluding pre-existing Target-OU records.'
      );
    end if;

    select greatest(
             nvl(max(x.updated_at), c_epoch),
             nvl(max(x.user_updated_at), c_epoch)
           )
      into l_latest_stg
      from (
        select max(c.updated_at) as updated_at, max(c.user_updated_at) as user_updated_at
          from xxcr_stg_customers c where c.project_id = p_project_id
        union all
        select max(s.updated_at), max(s.user_updated_at)
          from xxcr_stg_sites s where s.project_id = p_project_id
        union all
        select max(su.updated_at), max(su.user_updated_at)
          from xxcr_stg_site_uses su where su.project_id = p_project_id
        union all
        select max(ct.updated_at), max(ct.user_updated_at)
          from xxcr_stg_contacts ct where ct.project_id = p_project_id
        union all
        select max(pa.updated_at), max(pa.user_updated_at)
          from xxcr_stg_profile_amts pa where pa.project_id = p_project_id
        union all
        select max(ar.updated_at), max(ar.user_updated_at)
          from xxcr_stg_acct_relates ar where ar.project_id = p_project_id
        union all
        select max(pm.updated_at), max(pm.user_updated_at)
          from xxcr_stg_payment_instr pm where pm.project_id = p_project_id
      ) x;

    begin
      execute immediate 'select max(b.last_recon_at) from xxcr_export_batches b where b.project_id = :1'
        into l_latest_recon using p_project_id;
    exception
      when others then
        if sqlcode <> -942 then
          raise;
        end if;
    end;

    if l_proj.last_validate_at is null
       or l_proj.last_validate_at < greatest(l_latest_stg, nvl(l_proj.updated_at, c_epoch), nvl(l_latest_recon, c_epoch)) then
      validate_project(p_project_id);
      select * into l_proj from xxcr_projects where project_id = p_project_id;
    end if;

    select (select count(*) from xxcr_stg_site_uses     where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_contacts      where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_profile_amts  where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_acct_relates  where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_payment_instr where project_id = p_project_id and include_yn = 'Y')
      into l_child_before
      from dual;

    -- Step A: Exclude 313-A inactive Target-OU account sites
    update xxcr_stg_sites s
       set s.include_yn       = 'N',
           s.excluded_reason  = 'MANUAL',
           s.auto_excluded_by = null,
           s.updated_at       = systimestamp
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and exists (
         select 1
           from xxcr_val_errors e
          where e.project_id = p_project_id
            and e.entity_level = 'SITE'
            and e.stg_row_id = s.stg_site_id
            and e.error_code = 'VAL-313'
            and e.severity = 'ERROR'
            and e.column_name = 'TARGET_OU_SITE'
       );
    l_direct_sites := sql%rowcount;

    -- Step B: Exclude 313-B pre-existing Target-OU site uses (never 313-C TGT_PRIMARY_FLAG or 313-D WARNING)
    update xxcr_stg_site_uses su
       set su.include_yn       = 'N',
           su.excluded_reason  = 'MANUAL',
           su.auto_excluded_by = null,
           su.updated_at       = systimestamp
     where su.project_id = p_project_id
       and su.include_yn = 'Y'
       and exists (
         select 1
           from xxcr_val_errors e
          where e.project_id = p_project_id
            and e.entity_level = 'SITE_USE'
            and e.stg_row_id = su.stg_site_use_id
            and e.error_code = 'VAL-313'
            and e.severity = 'ERROR'
            and e.column_name = 'TARGET_OU_SITE_USE'
       );
    p_excl_site_use_cnt := sql%rowcount;

    if l_direct_sites = 0 and p_excl_site_use_cnt = 0 then
      return;
    end if;

    -- Step C: Cascade exclusions downward to child site uses, contacts, credit limits, and payment instruments
    cascade_exclusions(p_project_id => p_project_id, p_import_id => null);

    -- Step D: Upward-prune touched Sites that now have 0 remaining included Site Uses
    update xxcr_stg_sites s
       set s.include_yn       = 'N',
           s.excluded_reason  = 'MANUAL',
           s.auto_excluded_by = null,
           s.updated_at       = systimestamp
     where s.project_id = p_project_id
       and s.include_yn = 'Y'
       and exists (
         select 1
           from xxcr_stg_site_uses su
           join xxcr_val_errors e
             on e.project_id = su.project_id
            and e.entity_level = 'SITE_USE'
            and e.stg_row_id = su.stg_site_use_id
          where su.project_id = p_project_id
            and su.stg_site_id = s.stg_site_id
            and e.error_code = 'VAL-313'
            and e.severity = 'ERROR'
            and e.column_name = 'TARGET_OU_SITE_USE'
       )
       and not exists (
         select 1
           from xxcr_stg_site_uses su2
          where su2.project_id = p_project_id
            and su2.stg_site_id = s.stg_site_id
            and su2.include_yn = 'Y'
       );
    l_pruned_sites  := sql%rowcount;
    p_excl_site_cnt := l_direct_sites + l_pruned_sites;

    if l_pruned_sites > 0 then
      cascade_exclusions(p_project_id => p_project_id, p_import_id => null);
    end if;

    -- Step E: Upward-prune touched Customers that now have 0 remaining included Sites (prevents VAL-201)
    update xxcr_stg_customers c
       set c.include_yn      = 'N',
           c.action_code     = 'SKIP',
           c.excluded_reason = 'MANUAL',
           c.updated_at      = systimestamp
     where c.project_id = p_project_id
       and c.include_yn = 'Y'
       and (
         exists (
           select 1
             from xxcr_stg_sites s
             join xxcr_val_errors e
               on e.project_id = s.project_id
              and e.entity_level = 'SITE'
              and e.stg_row_id = s.stg_site_id
            where s.project_id = p_project_id
              and s.stg_cust_id = c.stg_cust_id
              and e.error_code = 'VAL-313'
              and e.severity = 'ERROR'
              and e.column_name = 'TARGET_OU_SITE'
         )
         or exists (
           select 1
             from xxcr_stg_site_uses su
             join xxcr_val_errors e
               on e.project_id = su.project_id
              and e.entity_level = 'SITE_USE'
              and e.stg_row_id = su.stg_site_use_id
            where su.project_id = p_project_id
              and su.stg_cust_id = c.stg_cust_id
              and e.error_code = 'VAL-313'
              and e.severity = 'ERROR'
              and e.column_name = 'TARGET_OU_SITE_USE'
         )
       )
       and not exists (
         select 1
           from xxcr_stg_sites s2
          where s2.project_id = p_project_id
            and s2.stg_cust_id = c.stg_cust_id
            and s2.include_yn = 'Y'
       );
    p_excl_cust_cnt := sql%rowcount;

    if p_excl_cust_cnt > 0 then
      cascade_exclusions(p_project_id => p_project_id, p_import_id => null);
    end if;

    -- Step F: Compute cascaded child count, sync deltas, bump snapshot revision, refresh dup/validation state & audit
    select (select count(*) from xxcr_stg_site_uses     where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_contacts      where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_profile_amts  where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_acct_relates  where project_id = p_project_id and include_yn = 'Y')
         + (select count(*) from xxcr_stg_payment_instr where project_id = p_project_id and include_yn = 'Y')
      into l_child_after
      from dual;
    p_cascaded_cnt := greatest((l_child_before - l_child_after) - p_excl_site_use_cnt, 0);

    sync_deltas(p_project_id);

    update xxcr_projects
       set snapshot_revision = nvl(snapshot_revision, 0) + 1,
           updated_at        = systimestamp
     where project_id = p_project_id;

    if l_proj.last_dup_scan_at is not null then
      find_duplicates(p_project_id => p_project_id, p_bump_rev => false);
    else
      begin
        xxcr_ctx_pkg.begin_system_update;
        l_began := true;
        update xxcr_stg_customers
           set dup_role = 'EXCLUDED', dup_count = 0
         where project_id = p_project_id and include_yn = 'N'
           and (nvl(dup_role, '~') <> 'EXCLUDED' or nvl(dup_count, 0) <> 0);
        update xxcr_stg_sites
           set dup_role = 'EXCLUDED', dup_count = 0
         where project_id = p_project_id and include_yn = 'N'
           and (nvl(dup_role, '~') <> 'EXCLUDED' or nvl(dup_count, 0) <> 0);
        update xxcr_stg_site_uses
           set dup_role = 'EXCLUDED', dup_count = 0
         where project_id = p_project_id and include_yn = 'N'
           and (nvl(dup_role, '~') <> 'EXCLUDED' or nvl(dup_count, 0) <> 0);
        update xxcr_stg_contacts
           set dup_role = 'EXCLUDED', dup_count = 0
         where project_id = p_project_id and include_yn = 'N'
           and (nvl(dup_role, '~') <> 'EXCLUDED' or nvl(dup_count, 0) <> 0);
        xxcr_ctx_pkg.end_system_update;
        l_began := false;
      exception
        when others then
          if l_began then
            xxcr_ctx_pkg.end_system_update;
          end if;
          raise;
      end;
    end if;

    validate_project(p_project_id);

    xxcr_security_pkg.log_security_event(
      p_event_code => 'VAL313_MASS_EXCLUDED',
      p_project_id => p_project_id,
      p_details    => 'TargetOU=' || l_proj.tgt_org_id
                      || '; SiteUses=' || p_excl_site_use_cnt
                      || '; Sites=' || p_excl_site_cnt
                      || '; Customers=' || p_excl_cust_cnt
                      || '; CascadedChildren=' || p_cascaded_cnt
    );
  end exclude_target_ou_existing;

  ------------------------------------------------------------------------------
  -- 7. Connected Multi-Tab .xlsx Workbook Generator (OpenXML + Live Formulas)
  ------------------------------------------------------------------------------
  function xml_esc_text(p_val in varchar2) return varchar2 deterministic is
    l_s varchar2(32767);
  begin
    if p_val is null then
      return null;
    end if;
    l_s := regexp_replace(p_val, '[' || chr(1) || '-' || chr(8) || chr(11) || chr(12) || chr(14) || '-' || chr(31) || ']', '');
    l_s := replace(l_s, '&', '&amp;');
    l_s := replace(l_s, '<', '&lt;');
    l_s := replace(l_s, '>', '&gt;');
    l_s := replace(l_s, '"', '&quot;');
    l_s := replace(l_s, '''', '&apos;');
    return l_s;
  end xml_esc_text;

  function xml_esc_formula(p_val in varchar2) return varchar2 deterministic is
    l_s varchar2(32767);
  begin
    if p_val is null then
      return null;
    end if;
    l_s := replace(p_val, '&', '&amp;');
    l_s := replace(l_s, '<', '&lt;');
    l_s := replace(l_s, '>', '&gt;');
    return l_s;
  end xml_esc_formula;

  function clob_to_utf8_blob(p_clob in clob) return blob is
    l_blob         blob;
    l_dest_offset  integer := 1;
    l_src_offset   integer := 1;
    l_lang_context integer := dbms_lob.default_lang_ctx;
    l_warning      integer;
  begin
    dbms_lob.createtemporary(l_blob, true);
    dbms_lob.converttoblob(
      dest_lob     => l_blob,
      src_clob     => p_clob,
      amount       => dbms_lob.lobmaxsize,
      dest_offset  => l_dest_offset,
      src_offset   => l_src_offset,
      blob_csid    => nls_charset_id('AL32UTF8'),
      lang_context => l_lang_context,
      warning      => l_warning
    );
    return l_blob;
  end clob_to_utf8_blob;

  function exclusion_status_label(
    p_include_yn       in varchar2,
    p_excluded_reason  in varchar2,
    p_auto_excluded_by in varchar2 default null
  ) return varchar2 is
  begin
    if nvl(p_include_yn, 'Y') = 'Y' then
      return 'INCLUDED';
    elsif p_excluded_reason = 'DUPLICATE' then
      return 'EXCLUDED_DUPLICATE';
    elsif p_auto_excluded_by = 'ACCOUNT' then
      return 'AUTO_EXCLUDED_ACCOUNT';
    elsif p_auto_excluded_by = 'SITE' then
      return 'AUTO_EXCLUDED_SITE';
    elsif p_auto_excluded_by = 'SITE_USE' then
      return 'AUTO_EXCLUDED_SITE_USE';
    else
      return 'EXCLUDED_MANUAL';
    end if;
  end exclusion_status_label;

  function generate_connected_xlsx(p_project_id in number) return blob is
    l_zip         blob;
    l_clob        clob;
    l_buf         varchar2(32767);
    l_proj        xxcr_projects%rowtype;
    l_link        varchar2(128);
    l_eff_org_id  number;
    l_cust_cnt    pls_integer := 0;
    l_site_cnt    pls_integer := 0;
    l_su_cnt      pls_integer := 0;
    l_ct_cnt      pls_integer := 0;
    l_pa_cnt      pls_integer := 0;
    l_rel_cnt     pls_integer := 0;
    l_pmt_cnt     pls_integer := 0;
    l_cust_rng    pls_integer;
    l_site_rng    pls_integer;
    l_su_rng      pls_integer;
    l_ct_rng      pls_integer;
    l_row_num     pls_integer;
    l_rn          varchar2(15);

    type t_str_list     is table of varchar2(240) index by pls_integer;
    type t_col_matrix   is table of t_str_list    index by pls_integer;
    type t_end_map      is table of pls_integer   index by pls_integer;
    type t_val_rule_map is table of varchar2(400) index by varchar2(80);
    l_lov_cols    t_col_matrix;
    l_lov_end     t_end_map;
    l_lov_max_row pls_integer := 2;
    l_val_rules   t_val_rule_map;
    l_curr_lbl    varchar2(30);

    function get_val_rules(p_entity in varchar2, p_row_id in number) return varchar2 is
      l_key varchar2(80) := p_entity || '|' || to_char(p_row_id);
    begin
      if l_val_rules.exists(l_key) then
        return l_val_rules(l_key);
      end if;
      return null;
    end get_val_rules;

    function get_val_rules_rolled(p_entity in varchar2, p_row_id in number) return varchar2 is
      l_direct varchar2(400) := get_val_rules(p_entity, p_row_id);
      l_child  varchar2(400) := get_val_rules(p_entity || '_CHILD', p_row_id);
    begin
      if l_direct is not null and l_child is not null then
        return substr(l_direct || ' | ' || l_child, 1, 400);
      end if;
      return coalesce(l_direct, l_child);
    end get_val_rules_rolled;

    procedure load_lov_col(p_col_idx in pls_integer, p_domain in varchar2) is
      l_idx pls_integer := 0;
    begin
      for r_l in (
         select distinct l.return_value
           from xxcr_ebs_ref_lovs l
          where l.db_link_name = l_link
            and l.domain_code = p_domain
            and l.active_yn = 'Y'
            and (p_domain = 'WAREHOUSE' or l.org_id is null or l.org_id = l_eff_org_id)
          order by l.return_value
      ) loop
        l_idx := l_idx + 1;
        l_lov_cols(p_col_idx)(l_idx) := r_l.return_value;
      end loop;
      l_lov_end(p_col_idx) := greatest(l_idx + 1, 2);
      if l_idx + 1 > l_lov_max_row then
        l_lov_max_row := l_idx + 1;
      end if;
    end load_lov_col;

    procedure buf_init is
    begin
      dbms_lob.createtemporary(l_clob, true);
      l_buf := '';
    end buf_init;

    procedure buf_add(p_str in varchar2) is
    begin
      if p_str is null then
        return;
      end if;
      if lengthb(l_buf) + lengthb(p_str) > 31500 then
        dbms_lob.writeappend(l_clob, length(l_buf), l_buf);
        l_buf := p_str;
      else
        l_buf := l_buf || p_str;
      end if;
    end buf_add;

    procedure buf_push_zip(p_path in varchar2) is
      l_part_blob blob;
    begin
      if length(l_buf) > 0 then
        dbms_lob.writeappend(l_clob, length(l_buf), l_buf);
        l_buf := '';
      end if;
      l_part_blob := clob_to_utf8_blob(l_clob);
      apex_zip.add_file(
        p_zipped_blob => l_zip,
        p_file_name   => p_path,
        p_content     => l_part_blob
      );
      dbms_lob.freetemporary(l_part_blob);
      dbms_lob.freetemporary(l_clob);
    end buf_push_zip;

    procedure add_str(p_ref in varchar2, p_val in varchar2, p_style in pls_integer default 0) is
    begin
      if p_val is null then
        if p_style > 0 then
          buf_add('<c r="' || p_ref || '" s="' || p_style || '"/>');
        end if;
      else
        buf_add(
          '<c r="' || p_ref || '"' ||
          case when p_style > 0 then ' s="' || p_style || '"' end ||
          ' t="inlineStr"><is><t xml:space="preserve">' || xml_esc_text(p_val) || '</t></is></c>'
        );
      end if;
    end add_str;

    function fmt_num(p_val in number) return varchar2 is
      l_s varchar2(100);
    begin
      if p_val is null then
        return null;
      end if;
      l_s := rtrim(to_char(p_val, 'FM9999999999999999999990.9999999999', 'NLS_NUMERIC_CHARACTERS=''.,'''), '.');
      if l_s = '-0' then
        return '0';
      end if;
      return l_s;
    end fmt_num;

    procedure add_num(p_ref in varchar2, p_val in number, p_style in pls_integer default 0) is
    begin
      if p_val is null then
        if p_style > 0 then
          buf_add('<c r="' || p_ref || '" s="' || p_style || '"/>');
        end if;
      else
        buf_add(
          '<c r="' || p_ref || '"' ||
          case when p_style > 0 then ' s="' || p_style || '"' end ||
          ' t="n"><v>' || fmt_num(p_val) || '</v></c>'
        );
      end if;
    end add_num;

    procedure add_f_str(p_ref in varchar2, p_formula in varchar2, p_cached in varchar2, p_style in pls_integer default 3) is
    begin
      buf_add(
        '<c r="' || p_ref || '"' ||
        case when p_style > 0 then ' s="' || p_style || '"' end ||
        ' t="str"><f>' || xml_esc_formula(p_formula) || '</f><v>' || xml_esc_text(p_cached) || '</v></c>'
      );
    end add_f_str;

    procedure add_f_num(p_ref in varchar2, p_formula in varchar2, p_cached in number, p_style in pls_integer default 5) is
    begin
      buf_add(
        '<c r="' || p_ref || '"' ||
        case when p_style > 0 then ' s="' || p_style || '"' end ||
        ' t="n"><f>' || xml_esc_formula(p_formula) || '</f><v>' || fmt_num(nvl(p_cached, 0)) || '</v></c>'
      );
    end add_f_num;

  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_view_project(p_project_id)) then
      raise_application_error(-20545, 'Select an authorized active conversion project before downloading the Customer Master Workbook.');
    end if;
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    select * into l_proj from xxcr_projects where project_id = p_project_id;
    l_link := normalize_db_link(l_proj.db_link_name);
    l_eff_org_id := coalesce(l_proj.tgt_org_id, l_proj.src_org_id);
    l_curr_lbl := nvl(l_proj.src_currency_code, 'Ledger');

    -- Pre-load OU-scoped deduplicated LOV columns so exact dynamic $2:$<N> ranges are known for all dataValidations
    l_lov_cols(1)(1) := 'EXTEND_OU';
    l_lov_cols(1)(2) := 'SKIP';
    l_lov_end(1)     := 3;
    l_lov_max_row    := 3;
    load_lov_col(2,  'CUSTOMER_CLASS');
    load_lov_col(3,  'PROFILE_CLASS');
    load_lov_col(4,  'COLLECTOR');
    load_lov_col(5,  'PAYMENT_TERM');
    load_lov_col(6,  'CURRENCY');
    load_lov_col(7,  'COUNTRY');
    load_lov_col(8,  'ORDER_TYPE');
    load_lov_col(9,  'PRICE_LIST');
    load_lov_col(10, 'WAREHOUSE');
    load_lov_col(11, 'TAX_CODE');
    load_lov_col(12, 'STATEMENT_CYCLE');
    load_lov_col(13, 'AUTOCASH_RULE');
    load_lov_col(14, 'GROUPING_RULE');
    load_lov_col(15, 'DUNNING_SET');
    load_lov_col(16, 'RECEIPT_METHOD');

    select count(*) into l_cust_cnt from xxcr_stg_customers     where project_id = p_project_id;
    select count(*) into l_site_cnt from xxcr_stg_sites         where project_id = p_project_id;
    select count(*) into l_su_cnt   from xxcr_stg_site_uses     where project_id = p_project_id;
    select count(*) into l_ct_cnt   from xxcr_stg_contacts      where project_id = p_project_id;
    select count(*) into l_pa_cnt   from xxcr_stg_profile_amts  where project_id = p_project_id;
    select count(*) into l_rel_cnt  from xxcr_stg_acct_relates  where project_id = p_project_id;
    select count(*) into l_pmt_cnt  from xxcr_stg_payment_instr where project_id = p_project_id;

    for r_ve in (
      select entity_level,
             stg_row_id,
             listagg(rule_token, ', ' on overflow truncate '...' without count)
               within group (order by min_sev_ord, rule_token) as rule_codes
        from (
          select entity_level,
                 stg_row_id,
                 error_code || case
                   when error_code = 'VAL-313' and column_name is not null then ':' || column_name
                   when severity = 'WARNING' and nvl(ack_yn, 'N') = 'Y' then '(ACK)'
                   else ''
                 end as rule_token,
                 min(case severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end) as min_sev_ord
            from xxcr_val_errors
           where project_id = p_project_id
           group by entity_level,
                    stg_row_id,
                    error_code || case
                      when error_code = 'VAL-313' and column_name is not null then ':' || column_name
                      when severity = 'WARNING' and nvl(ack_yn, 'N') = 'Y' then '(ACK)'
                      else ''
                    end
        )
       group by entity_level, stg_row_id
    ) loop
      l_val_rules(r_ve.entity_level || '|' || to_char(r_ve.stg_row_id)) := r_ve.rule_codes;
    end loop;

    -- Roll up child Site-Use / Profile-Amt / Payment-Instr findings onto Parent Sites
    for r_sc in (
      select stg_site_id,
             'CHILD(SITE_USE): ' || listagg(rule_token, ', ' on overflow truncate '...' without count)
               within group (order by min_sev_ord, rule_token) as rule_codes
        from (
          select su.stg_site_id,
                 e.error_code || case
                   when e.error_code = 'VAL-313' and e.column_name is not null then ':' || e.column_name
                   when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)'
                   else ''
                 end as rule_token,
                 min(case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end) as min_sev_ord
            from xxcr_val_errors e
            join xxcr_stg_site_uses su
              on su.project_id = e.project_id
             and su.include_yn = 'Y'
             and (
               (e.entity_level = 'SITE_USE' and su.stg_site_use_id = e.stg_row_id)
               or (e.entity_level = 'PROFILE_AMT' and exists (
                    select 1 from xxcr_stg_profile_amts pa
                     where pa.stg_prof_amt_id = e.stg_row_id
                       and pa.stg_site_use_id = su.stg_site_use_id
                       and pa.include_yn = 'Y'
                  ))
               or (e.entity_level = 'PAYMENT_INSTR' and exists (
                    select 1 from xxcr_stg_payment_instr pm
                     where pm.stg_pmt_id = e.stg_row_id
                       and pm.stg_site_use_id = su.stg_site_use_id
                       and pm.include_yn = 'Y'
                  ))
             )
           where e.project_id = p_project_id
             and e.severity in ('ERROR', 'WARNING')
           group by su.stg_site_id,
                    e.error_code || case
                      when e.error_code = 'VAL-313' and e.column_name is not null then ':' || e.column_name
                      when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)'
                      else ''
                    end
        )
       group by stg_site_id
    ) loop
      l_val_rules('SITE_CHILD|' || to_char(r_sc.stg_site_id)) := substr(r_sc.rule_codes, 1, 400);
    end loop;

    -- Roll up child Site / Site-Use / Contact / Credit / Relate / Payment findings onto Parent Customers
    for r_cc in (
      select stg_cust_id,
             'CHILD: ' || listagg(rule_token, ', ' on overflow truncate '...' without count)
               within group (order by min_sev_ord, rule_token) as rule_codes
        from (
          select child_cust_id as stg_cust_id,
                 rule_token,
                 min(sev_ord) as min_sev_ord
            from (
              select s.stg_cust_id as child_cust_id,
                     e.error_code || case
                       when e.error_code = 'VAL-313' and e.column_name is not null then ':' || e.column_name
                       when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)'
                       else ''
                     end as rule_token,
                     case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end as sev_ord
                from xxcr_val_errors e
                join xxcr_stg_sites s on s.stg_site_id = e.stg_row_id and s.include_yn = 'Y'
               where e.project_id = p_project_id and e.entity_level = 'SITE' and e.severity in ('ERROR', 'WARNING')
              union all
              select su.stg_cust_id,
                     e.error_code || case
                       when e.error_code = 'VAL-313' and e.column_name is not null then ':' || e.column_name
                       when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)'
                       else ''
                     end,
                     case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end
                from xxcr_val_errors e
                join xxcr_stg_site_uses su on su.stg_site_use_id = e.stg_row_id and su.include_yn = 'Y'
               where e.project_id = p_project_id and e.entity_level = 'SITE_USE' and e.severity in ('ERROR', 'WARNING')
              union all
              select ct.stg_cust_id,
                     e.error_code || case when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)' else '' end,
                     case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end
                from xxcr_val_errors e
                join xxcr_stg_contacts ct on ct.stg_contact_id = e.stg_row_id and ct.include_yn = 'Y'
               where e.project_id = p_project_id and e.entity_level = 'CONTACT' and e.severity in ('ERROR', 'WARNING')
              union all
              select pa.stg_cust_id,
                     e.error_code || case when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)' else '' end,
                     case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end
                from xxcr_val_errors e
                join xxcr_stg_profile_amts pa on pa.stg_prof_amt_id = e.stg_row_id and pa.include_yn = 'Y'
               where e.project_id = p_project_id and e.entity_level = 'PROFILE_AMT' and e.severity in ('ERROR', 'WARNING')
              union all
              select ar.stg_cust_id,
                     e.error_code || case when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)' else '' end,
                     case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end
                from xxcr_val_errors e
                join xxcr_stg_acct_relates ar on ar.stg_relate_id = e.stg_row_id and ar.include_yn = 'Y'
               where e.project_id = p_project_id and e.entity_level = 'ACCT_RELATE' and e.severity in ('ERROR', 'WARNING')
              union all
              select pm.stg_cust_id,
                     e.error_code || case when e.severity = 'WARNING' and nvl(e.ack_yn, 'N') = 'Y' then '(ACK)' else '' end,
                     case e.severity when 'ERROR' then 1 when 'WARNING' then 2 else 3 end
                from xxcr_val_errors e
                join xxcr_stg_payment_instr pm on pm.stg_pmt_id = e.stg_row_id and pm.include_yn = 'Y'
               where e.project_id = p_project_id and e.entity_level = 'PAYMENT_INSTR' and e.severity in ('ERROR', 'WARNING')
            )
           group by child_cust_id, rule_token
        )
       group by stg_cust_id
    ) loop
      l_val_rules('CUSTOMER_CHILD|' || to_char(r_cc.stg_cust_id)) := substr(r_cc.rule_codes, 1, 400);
    end loop;

    l_cust_rng := greatest(l_cust_cnt + 200, 10);
    l_site_rng := greatest(l_site_cnt + 500, 10);
    l_su_rng   := greatest(l_su_cnt   + 500, 10);
    l_ct_rng   := greatest(l_ct_cnt   + 500, 10);

    -- 1. [Content_Types].xml
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">');
    buf_add('<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>');
    buf_add('<Default Extension="xml" ContentType="application/xml"/>');
    buf_add('<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>');
    buf_add('<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet4.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet5.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet6.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet7.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet8.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet9.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet10.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('</Types>');
    buf_push_zip('[Content_Types].xml');

    -- 2. _rels/.rels
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">');
    buf_add('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>');
    buf_add('</Relationships>');
    buf_push_zip('_rels/.rels');

    -- 3. xl/_rels/workbook.xml.rels
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">');
    buf_add('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>');
    buf_add('<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>');
    buf_add('<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>');
    buf_add('<Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet4.xml"/>');
    buf_add('<Relationship Id="rId5" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet5.xml"/>');
    buf_add('<Relationship Id="rId6" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet6.xml"/>');
    buf_add('<Relationship Id="rId7" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet7.xml"/>');
    buf_add('<Relationship Id="rId8" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet8.xml"/>');
    buf_add('<Relationship Id="rId9" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet9.xml"/>');
    buf_add('<Relationship Id="rId10" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet10.xml"/>');
    buf_add('<Relationship Id="rId11" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>');
    buf_add('</Relationships>');
    buf_push_zip('xl/_rels/workbook.xml.rels');

    -- 4. xl/workbook.xml (fullCalcOnLoad="1" + _xlnm._FilterDatabase definedNames + 8_Validation_Rules + hidden 9_EBS_LOVs sheet)
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">');
    buf_add('<workbookPr date1904="false"/>');
    buf_add('<bookViews><workbookView xWindow="0" yWindow="0" windowWidth="24000" windowHeight="15000"/></bookViews>');
    buf_add('<sheets>');
    buf_add('<sheet name="0_Rollout_Summary" sheetId="1" r:id="rId1"/>');
    buf_add('<sheet name="1_Customers" sheetId="2" r:id="rId2"/>');
    buf_add('<sheet name="2_Addresses_Sites" sheetId="3" r:id="rId3"/>');
    buf_add('<sheet name="3_Site_Uses_GL" sheetId="4" r:id="rId4"/>');
    buf_add('<sheet name="4_Contacts" sheetId="5" r:id="rId5"/>');
    buf_add('<sheet name="5_Multi_Curr_Credit" sheetId="6" r:id="rId6"/>');
    buf_add('<sheet name="6_Acct_Relationships" sheetId="7" r:id="rId7"/>');
    buf_add('<sheet name="7_Payment_Instr" sheetId="8" r:id="rId8"/>');
    buf_add('<sheet name="8_Validation_Rules" sheetId="9" r:id="rId9"/>');
    buf_add('<sheet name="9_EBS_LOVs" sheetId="10" state="hidden" r:id="rId10"/>');
    buf_add('</sheets>');
    buf_add('<definedNames>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="1" hidden="1">''1_Customers''!$A$1:$X$' || greatest(l_cust_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="2" hidden="1">''2_Addresses_Sites''!$A$1:$AF$' || greatest(l_site_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="3" hidden="1">''3_Site_Uses_GL''!$A$1:$BC$' || greatest(l_su_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="4" hidden="1">''4_Contacts''!$A$1:$AB$' || greatest(l_ct_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="5" hidden="1">''5_Multi_Curr_Credit''!$A$1:$O$' || greatest(l_pa_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="6" hidden="1">''6_Acct_Relationships''!$A$1:$N$' || greatest(l_rel_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="7" hidden="1">''7_Payment_Instr''!$A$1:$O$' || greatest(l_pmt_cnt + 1, 2) || '</definedName>');
    buf_add('<definedName name="_xlnm._FilterDatabase" localSheetId="8" hidden="1">''8_Validation_Rules''!$A$1:$F$32</definedName>');
    buf_add('</definedNames>');
    buf_add('<calcPr calcId="191029" fullCalcOnLoad="1"/>');
    buf_add('</workbook>');
    buf_push_zip('xl/workbook.xml');

    -- 5. xl/styles.xml
    --    s="0": Default
    --    s="1": Dark Navy Header (White Bold)
    --    s="2": Editable Include Y/N Input Cell (Soft Gold #FFF8E1, Bold Center, Thin Border)
    --    s="3": Connected Formula Cell (Soft Ice Blue #E8F0FE, Navy Text)
    --    s="4": Currency/Decimal (#,##0.00)
    --    s="5": Integer (#,##0)
    --    s="6": Key ID Column (Light Gray #F1F3F4)
    --    dxfId="0": Conditional Formatting for Excluded Rows (Soft Rose #FCE8E6 + Crimson Strikethrough)
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<numFmts count="2">');
    buf_add('<numFmt numFmtId="164" formatCode="#,##0.00"/>');
    buf_add('<numFmt numFmtId="165" formatCode="#,##0"/>');
    buf_add('</numFmts>');
    buf_add('<fonts count="5">');
    buf_add('<font><sz val="10"/><color rgb="FF202124"/><name val="Calibri"/></font>');
    buf_add('<font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>');
    buf_add('<font><b/><sz val="10"/><color rgb="FF1F1F1F"/><name val="Calibri"/></font>');
    buf_add('<font><b/><sz val="10"/><color rgb="FF174EA6"/><name val="Calibri"/></font>');
    buf_add('<font><sz val="10"/><color rgb="FF5F6368"/><name val="Calibri"/></font>');
    buf_add('</fonts>');
    buf_add('<fills count="6">');
    buf_add('<fill><patternFill patternType="none"/></fill>');
    buf_add('<fill><patternFill patternType="gray125"/></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FF1B365D"/></patternFill></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FFFFF8E1"/></patternFill></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FFE8F0FE"/></patternFill></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FFF1F3F4"/></patternFill></fill>');
    buf_add('</fills>');
    buf_add('<borders count="2">');
    buf_add('<border><left/><right/><top/><bottom/><diagonal/></border>');
    buf_add('<border><left style="thin"><color rgb="FFDADCE0"/></left><right style="thin"><color rgb="FFDADCE0"/></right><top style="thin"><color rgb="FFDADCE0"/></top><bottom style="thin"><color rgb="FFDADCE0"/></bottom><diagonal/></border>');
    buf_add('</borders>');
    buf_add('<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>');
    buf_add('<cellXfs count="8">');
    buf_add('<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>');
    buf_add('<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('<xf numFmtId="0" fontId="2" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center"/></xf>');
    buf_add('<xf numFmtId="0" fontId="3" fillId="4" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>');
    buf_add('<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>');
    buf_add('<xf numFmtId="0" fontId="4" fillId="5" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('<xf numFmtId="164" fontId="4" fillId="5" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('</cellXfs>');
    buf_add('<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>');
    buf_add('<dxfs count="1">');
    buf_add('<dxf><font><strike/><color rgb="FFA50E0E"/></font><fill><patternFill><bgColor rgb="FFFCE8E6"/></patternFill></fill></dxf>');
    buf_add('</dxfs>');
    buf_add('</styleSheet>');
    buf_push_zip('xl/styles.xml');

    -- =========================================================================
    -- Sheet 1: 0_Rollout_Summary (Live Connected KPI Dashboard & Instructions)
    -- =========================================================================
    declare
      l_c_inc pls_integer;
      l_s_inc pls_integer;
      l_u_inc pls_integer;
      l_t_inc pls_integer;
    begin
      select count(*) into l_c_inc from xxcr_stg_customers where project_id = p_project_id and include_yn = 'Y';
      select count(*) into l_s_inc from xxcr_stg_sites s join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
       where s.project_id = p_project_id and s.include_yn = 'Y' and c.include_yn = 'Y';
      select count(*) into l_u_inc from xxcr_stg_site_uses u join xxcr_stg_sites s on s.stg_site_id = u.stg_site_id join xxcr_stg_customers c on c.stg_cust_id = u.stg_cust_id
       where u.project_id = p_project_id and u.include_yn = 'Y' and s.include_yn = 'Y' and c.include_yn = 'Y';
      select count(*) into l_t_inc from xxcr_stg_contacts t join xxcr_stg_customers c on c.stg_cust_id = t.stg_cust_id left join xxcr_stg_sites s on s.stg_site_id = t.stg_site_id
       where t.project_id = p_project_id and t.include_yn = 'Y' and c.include_yn = 'Y' and (t.stg_site_id is null or s.include_yn = 'Y');

      buf_init;
      buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
      buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
      buf_add('<cols>');
      buf_add('<col min="1" max="1" width="32" customWidth="1"/>');
      buf_add('<col min="2" max="5" width="22" customWidth="1"/>');
      buf_add('</cols>');
      buf_add('<sheetData>');
      buf_add('<row r="1">');
      add_str('A1', 'Customer Master Spreadsheet', 1);
      add_str('B1', l_proj.project_code, 1);
      add_str('C1', 'From: ' || l_proj.src_ou_name, 1);
      add_str('D1', 'Moving To: ' || nvl(l_proj.tgt_ou_name, 'Not Set Yet') || ' | Company Code (BSV): ' || nvl(l_proj.tgt_bsv, 'Not Set Yet'), 1);
      add_str('E1', 'Downloaded: ' || to_char(systimestamp, 'YYYY-MM-DD HH24:MI'), 1);
      buf_add('</row>');

      buf_add('<row r="2">');
      add_str('A2', 'File Version (Leave B1 & B2 alone)', 3);
      add_num('B2', nvl(l_proj.snapshot_revision, 1), 3);
      add_str('C2', 'Dropdown List For OU: ' || nvl(to_char(l_eff_org_id), 'All'), 3);
      add_str('D2', 'Includes both Active (Y) and Excluded (N) records', 3);
      buf_add('</row>');

      buf_add('<row r="4">');
      add_str('A4', 'STEP 1 - REMOVE A CUSTOMER:', 2);
      add_str('B4', 'On tab "1_Customers", change "Include (Y/N)" from Y to N. All of that customer''s addresses, billing/shipping sites, and contacts will automatically be crossed out on the other tabs.');
      buf_add('</row>');
      buf_add('<row r="5">');
      add_str('A5', 'STEP 2 - REMOVE ONE ADDRESS:', 2);
      add_str('B5', 'To remove just one location (and keep the customer), go to tab "2_Addresses_Sites" and change "Include (Y/N)" to N. Only that address and its billing/shipping sites and contacts will be crossed out.');
      buf_add('</row>');
      buf_add('<row r="6">');
      add_str('A6', 'STEP 3 - EDIT OR CLEAR CELLS:', 2);
      add_str('B6', 'Only edit white or yellow cells (do not edit blue formula cells or add new rows). Leaving a cell blank keeps its current value. To wipe out a value completely, type #CLEAR# in that cell. Edit credit limits only on 5_Multi_Curr_Credit.');
      buf_add('</row>');
      buf_add('<row r="7">');
      add_str('A7', 'STEP 4 - SAVE & UPLOAD BACK:', 2);
      add_str('B7', 'Save this Excel file, open "4. Customer List & Excel" -> "8. Upload Excel & History" in the app, drop this file in the box, and click Upload. All checks run automatically.');
      buf_add('</row>');

      buf_add('<row r="9">');
      add_str('A9', 'Spreadsheet Tab', 1);
      add_str('B9', 'Total Rows', 1);
      add_str('C9', 'Keeping (Y)', 1);
      add_str('D9', 'Removing (N)', 1);
      add_str('E9', '% Keeping', 1);
      buf_add('</row>');

      buf_add('<row r="10">');
      add_str('A10', '1. Customers', 3);
      add_f_num('B10', 'COUNTA(''1_Customers''!A2:A' || l_cust_rng || ')', l_cust_cnt, 5);
      add_f_num('C10', 'COUNTIF(''1_Customers''!B2:B' || l_cust_rng || ',"Y")', l_c_inc, 5);
      add_f_num('D10', 'COUNTIF(''1_Customers''!B2:B' || l_cust_rng || ',"N")', l_cust_cnt - l_c_inc, 5);
      add_f_num('E10', 'IF(B10=0,0,ROUND(C10*100/B10,2))', case when l_cust_cnt > 0 then round(l_c_inc * 100 / l_cust_cnt, 2) else 0 end, 4);
      buf_add('</row>');

      buf_add('<row r="11">');
      add_str('A11', '2. Addresses', 3);
      add_f_num('B11', 'COUNTA(''2_Addresses_Sites''!A2:A' || l_site_rng || ')', l_site_cnt, 5);
      add_f_num('C11', 'COUNTIF(''2_Addresses_Sites''!C2:C' || l_site_rng || ',"Y")', l_s_inc, 5);
      add_f_num('D11', 'COUNTIF(''2_Addresses_Sites''!C2:C' || l_site_rng || ',"N")', l_site_cnt - l_s_inc, 5);
      add_f_num('E11', 'IF(B11=0,0,ROUND(C11*100/B11,2))', case when l_site_cnt > 0 then round(l_s_inc * 100 / l_site_cnt, 2) else 0 end, 4);
      buf_add('</row>');

      buf_add('<row r="12">');
      add_str('A12', '3. Billing & Shipping (GL)', 3);
      add_f_num('B12', 'COUNTA(''3_Site_Uses_GL''!A2:A' || l_su_rng || ')', l_su_cnt, 5);
      add_f_num('C12', 'COUNTIF(''3_Site_Uses_GL''!C2:C' || l_su_rng || ',"Y")', l_u_inc, 5);
      add_f_num('D12', 'COUNTIF(''3_Site_Uses_GL''!C2:C' || l_su_rng || ',"N")', l_su_cnt - l_u_inc, 5);
      add_f_num('E12', 'IF(B12=0,0,ROUND(C12*100/B12,2))', case when l_su_cnt > 0 then round(l_u_inc * 100 / l_su_cnt, 2) else 0 end, 4);
      buf_add('</row>');

      buf_add('<row r="13">');
      add_str('A13', '4. Contacts', 3);
      add_f_num('B13', 'COUNTA(''4_Contacts''!A2:A' || l_ct_rng || ')', l_ct_cnt, 5);
      add_f_num('C13', 'COUNTIF(''4_Contacts''!C2:C' || l_ct_rng || ',"Y")', l_t_inc, 5);
      add_f_num('D13', 'COUNTIF(''4_Contacts''!C2:C' || l_ct_rng || ',"N")', l_ct_cnt - l_t_inc, 5);
      add_f_num('E13', 'IF(B13=0,0,ROUND(C13*100/B13,2))', case when l_ct_cnt > 0 then round(l_t_inc * 100 / l_ct_cnt, 2) else 0 end, 4);
      buf_add('</row>');

      buf_add('</sheetData>');
      buf_add('</worksheet>');
      buf_push_zip('xl/worksheets/sheet1.xml');
    end;

    -- =========================================================================
    -- Sheet 2: 1_Customers (Parent Account & Profile Master)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="13" customWidth="1"/>');
    buf_add('<col min="2" max="2" width="15" customWidth="1"/>');
    buf_add('<col min="3" max="3" width="22" customWidth="1"/>');
    buf_add('<col min="4" max="6" width="18" customWidth="1"/>');
    buf_add('<col min="7" max="7" width="38" customWidth="1"/>');
    buf_add('<col min="8" max="16" width="19" customWidth="1"/>');
    buf_add('<col min="17" max="22" width="18" customWidth="1"/>');
    buf_add('<col min="23" max="23" width="32" customWidth="1"/>');
    buf_add('<col min="24" max="24" width="28" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Cust ID', 1);
    add_str('B1', 'Include (Y/N)', 1);
    add_str('C1', 'Exclusion Status', 1);
    add_str('D1', 'Action', 1);
    add_str('E1', 'Product Scope', 1);
    add_str('F1', 'Target Acct #', 1);
    add_str('G1', 'Target Party Name', 1);
    add_str('H1', 'Target Account Name', 1);
    add_str('I1', 'Tax Reference', 1);
    add_str('J1', 'Customer Class', 1);
    add_str('K1', 'Profile Class', 1);
    add_str('L1', 'Collector', 1);
    add_str('M1', 'Payment Term', 1);
    add_str('N1', 'Credit Currency', 1);
    add_str('O1', 'Overall Credit Limit', 1);
    add_str('P1', 'Order Credit Limit', 1);
    add_str('Q1', 'Open AR (' || l_curr_lbl || ')', 1);
    add_str('R1', nvl(l_proj.filter_active_months, 36) || 'm Trx Cnt', 1);
    add_str('S1', 'Dup Role', 1);
    add_str('T1', 'Duplicates', 1);
    add_str('U1', 'Val Status', 1);
    add_str('V1', 'Modified', 1);
    add_str('W1', 'User Notes', 1);
    add_str('X1', 'Val Rules', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select *
        from xxcr_stg_customers
       where project_id = p_project_id
       order by stg_cust_id
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_cust_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_f_str(
        'C' || l_rn,
        'IF(UPPER(B' || l_rn || ')="N","'
        || case when r.excluded_reason = 'DUPLICATE' then 'EXCLUDED_DUPLICATE' else 'EXCLUDED_MANUAL' end
        || '","INCLUDED")',
        exclusion_status_label(r.include_yn, r.excluded_reason, null),
        3
      );
      add_str('D' || l_rn, r.action_code, 6);
      add_str('E' || l_rn, r.scope_class, 6);
      add_str('F' || l_rn, r.tgt_account_number, 6);
      add_str('G' || l_rn, r.tgt_party_name, 6);
      add_str('H' || l_rn, r.tgt_account_name, 6);
      add_str('I' || l_rn, r.tgt_tax_reference, 6);
      add_str('J' || l_rn, r.tgt_customer_class_code, 6);
      add_str('K' || l_rn, r.tgt_profile_class_name, 6);
      add_str('L' || l_rn, r.tgt_collector_name, 6);
      add_str('M' || l_rn, r.tgt_payment_term_name, 6);
      add_str('N' || l_rn, r.tgt_credit_currency, 6);
      add_num('O' || l_rn, r.tgt_overall_credit_limit, 7);
      add_num('P' || l_rn, r.tgt_trx_credit_limit, 7);
      add_num('Q' || l_rn, r.src_open_ar_amt, 4);
      add_num('R' || l_rn, r.src_trx_cnt_recent, 5);
      add_str('S' || l_rn, nvl(r.dup_role, 'UNIQUE'), 6);
      add_num('T' || l_rn, r.dup_count, 5);
      add_str('U' || l_rn, r.val_status, 6);
      add_str('V' || l_rn, r.modified_yn, 6);
      add_str('W' || l_rn, r.user_notes);
      add_str('X' || l_rn, get_val_rules_rolled('CUSTOMER', r.stg_cust_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:X' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<conditionalFormatting sqref="A2:X' || l_row_num || '"><cfRule type="expression" dxfId="0" priority="1"><formula>UPPER($B2)="N"</formula></cfRule></conditionalFormatting>');
      buf_add('<dataValidations count="1">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || l_cust_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet2.xml');

    -- =========================================================================
    -- Sheet 3: 2_Addresses_Sites (Connected to 1_Customers via Stg Cust ID)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="13" customWidth="1"/>');
    buf_add('<col min="2" max="3" width="17" customWidth="1"/>');
    buf_add('<col min="4" max="4" width="13" customWidth="1"/>');
    buf_add('<col min="5" max="7" width="20" customWidth="1"/>');
    buf_add('<col min="8" max="8" width="34" customWidth="1"/>');
    buf_add('<col min="9" max="9" width="26" customWidth="1"/>');
    buf_add('<col min="10" max="16" width="16" customWidth="1"/>');
    buf_add('<col min="17" max="17" width="12" customWidth="1"/>');
    buf_add('<col min="18" max="19" width="30" customWidth="1"/>');
    buf_add('<col min="20" max="24" width="15" customWidth="1"/>');
    buf_add('<col min="25" max="25" width="32" customWidth="1"/>');
    buf_add('<col min="26" max="26" width="24" customWidth="1"/>');
    buf_add('<col min="27" max="29" width="30" customWidth="1"/>');
    buf_add('<col min="30" max="31" width="20" customWidth="1"/>');
    buf_add('<col min="32" max="32" width="34" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Site ID', 1);
    add_str('B1', 'Site Include (Y/N)', 1);
    add_str('C1', 'Effective Include', 1);
    add_str('D1', 'Stg Cust ID', 1);
    add_str('E1', 'Exclusion Status', 1);
    add_str('F1', 'Site Ref Code', 1);
    add_str('G1', 'Target Acct #', 1);
    add_str('H1', 'Customer Party Name (Linked)', 1);
    add_str('I1', 'Dup Role', 1);
    add_str('J1', 'Duplicates', 1);
    add_str('K1', 'Open AR (' || l_curr_lbl || ')', 1);
    add_str('L1', nvl(l_proj.filter_active_months, 36) || 'm Trx Cnt', 1);
    add_str('M1', 'Open SO Cnt', 1);
    add_str('N1', 'Last Activity Date', 1);
    add_str('O1', 'Address Mode', 1);
    add_str('P1', 'Party Site #', 1);
    add_str('Q1', 'Country', 1);
    add_str('R1', 'Address 1', 1);
    add_str('S1', 'Address 2', 1);
    add_str('T1', 'City', 1);
    add_str('U1', 'State', 1);
    add_str('V1', 'Postal Code', 1);
    add_str('W1', 'Customer Category', 1);
    add_str('X1', 'Sales Currency (DFF)', 1);
    add_str('Y1', 'Denied Party Hold (DFF)', 1);
    add_str('Z1', '3rd Party Cust Name (DFF)', 1);
    add_str('AA1', 'Invoice Email (TX-CUS-INV)', 1);
    add_str('AB1', 'Statement Email (TX-CUS-STM)', 1);
    add_str('AC1', 'Excel Stmt Email (TX-EXL-STMT)', 1);
    add_str('AD1', 'Val Status', 1);
    add_str('AE1', 'User Notes', 1);
    add_str('AF1', 'Val Rules', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select s.*,
             c.include_yn as cust_include_yn,
             c.tgt_party_name as cust_party_name
        from xxcr_stg_sites s
        join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
       where s.project_id = p_project_id
       order by s.stg_site_id
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_site_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_f_str(
        'C' || l_rn,
        'IF(IFERROR(UPPER(INDEX(''1_Customers''!$B$2:$B$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0))),"Y")="N","N",IF(UPPER(B' || l_rn || ')="N","N","Y"))',
        case when r.cust_include_yn = 'N' or r.include_yn = 'N' then 'N' else 'Y' end,
        3
      );
      add_num('D' || l_rn, r.stg_cust_id, 6);
      add_f_str(
        'E' || l_rn,
        'IF(IFERROR(UPPER(INDEX(''1_Customers''!$B$2:$B$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0))),"Y")="N","AUTO_EXCLUDED_ACCOUNT",IF(UPPER(B' || l_rn || ')="N","'
        || case when r.excluded_reason = 'DUPLICATE' then 'EXCLUDED_DUPLICATE' else 'EXCLUDED_MANUAL' end
        || '","INCLUDED"))',
        exclusion_status_label(r.include_yn, r.excluded_reason, r.auto_excluded_by),
        3
      );
      add_str('F' || l_rn, r.site_ref_code, 6);
      add_str('G' || l_rn, r.tgt_account_number, 6);
      add_f_str(
        'H' || l_rn,
        'IFERROR(INDEX(''1_Customers''!$G$2:$G$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0)),"")',
        r.cust_party_name,
        3
      );
      add_str('I' || l_rn, nvl(r.dup_role, 'UNIQUE'), 6);
      add_num('J' || l_rn, r.dup_count, 5);
      add_num('K' || l_rn, nvl(r.src_open_ar_amt, 0), 4);
      add_num('L' || l_rn, nvl(r.src_trx_cnt_recent, 0), 5);
      add_num('M' || l_rn, nvl(r.src_open_so_cnt, 0), 5);
      add_str('N' || l_rn, to_char(r.src_last_trx_date, 'YYYY-MM-DD'), 6);
      add_str('O' || l_rn, r.address_mode, 6);
      add_str('P' || l_rn, r.tgt_party_site_number);
      add_str('Q' || l_rn, r.tgt_country);
      add_str('R' || l_rn, r.tgt_address1);
      add_str('S' || l_rn, r.tgt_address2);
      add_str('T' || l_rn, r.tgt_city);
      add_str('U' || l_rn, r.tgt_state);
      add_str('V' || l_rn, r.tgt_postal_code);
      add_str('W' || l_rn, r.tgt_customer_category);
      add_str('X' || l_rn, r.tgt_sales_currency);
      add_str('Y' || l_rn, r.tgt_rps_hold_flag);
      add_str('Z' || l_rn, r.tgt_third_party_name);
      add_str('AA' || l_rn, r.src_invoice_email, 6);
      add_str('AB' || l_rn, r.src_statement_email, 6);
      add_str('AC' || l_rn, r.src_excel_stmt_email, 6);
      add_str('AD' || l_rn, r.val_status, 6);
      add_str('AE' || l_rn, r.user_notes);
      add_str('AF' || l_rn, get_val_rules_rolled('SITE', r.stg_site_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:AF' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<conditionalFormatting sqref="A2:AF' || l_row_num || '"><cfRule type="expression" dxfId="0" priority="1"><formula>$C2="N"</formula></cfRule></conditionalFormatting>');
      buf_add('<dataValidations count="4">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || l_site_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="Q2:Q' || l_site_rng || '"><formula1>''9_EBS_LOVs''!$G$2:$G$' || l_lov_end(7) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="X2:X' || l_site_rng || '"><formula1>''9_EBS_LOVs''!$F$2:$F$' || l_lov_end(6) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="Y2:Y' || l_site_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet3.xml');

    -- =========================================================================
    -- Sheet 4: 3_Site_Uses_GL (Connected to 1_Customers & 2_Addresses_Sites)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="15" customWidth="1"/>');
    buf_add('<col min="2" max="3" width="18" customWidth="1"/>');
    buf_add('<col min="4" max="5" width="13" customWidth="1"/>');
    buf_add('<col min="6" max="9" width="20" customWidth="1"/>');
    buf_add('<col min="10" max="11" width="32" customWidth="1"/>');
    buf_add('<col min="12" max="14" width="14" customWidth="1"/>');
    buf_add('<col min="15" max="15" width="28" customWidth="1"/>');
    buf_add('<col min="16" max="32" width="18" customWidth="1"/>');
    buf_add('<col min="33" max="35" width="38" customWidth="1"/>');
    buf_add('<col min="36" max="37" width="24" customWidth="1"/>');
    buf_add('<col min="50" max="52" width="18" customWidth="1"/>');
    buf_add('<col min="53" max="54" width="30" customWidth="1"/>');
    buf_add('<col min="55" max="55" width="28" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Site Use ID', 1);
    add_str('B1', 'Site Use Include (Y/N)', 1);
    add_str('C1', 'Effective Include', 1);
    add_str('D1', 'Stg Cust ID', 1);
    add_str('E1', 'Stg Site ID', 1);
    add_str('F1', 'Exclusion Status', 1);
    add_str('G1', 'Product Scope', 1);
    add_str('H1', 'Site Ref Code', 1);
    add_str('I1', 'Target Acct #', 1);
    add_str('J1', 'Customer Party Name (Linked)', 1);
    add_str('K1', 'Site Address (Linked)', 1);
    add_str('L1', 'Site Use', 1);
    add_str('M1', 'Location Code', 1);
    add_str('N1', 'Primary', 1);
    add_str('O1', 'Dup Role', 1);
    add_str('P1', 'Duplicates', 1);
    add_str('Q1', 'Open AR (' || l_curr_lbl || ')', 1);
    add_str('R1', nvl(l_proj.filter_active_months, 36) || 'm Trx Cnt', 1);
    add_str('S1', 'Open SO Cnt', 1);
    add_str('T1', 'Last Activity Date', 1);
    add_str('U1', 'Bill-To Location', 1);
    add_str('V1', 'Profile Class', 1);
    add_str('W1', 'Collector', 1);
    add_str('X1', 'Payment Term', 1);
    add_str('Y1', 'Credit Currency', 1);
    add_str('Z1', 'Overall Credit Limit', 1);
    add_str('AA1', 'Order Credit Limit', 1);
    add_str('AB1', 'Salesperson', 1);
    add_str('AC1', 'Order Type', 1);
    add_str('AD1', 'Price List', 1);
    add_str('AE1', 'Warehouse', 1);
    add_str('AF1', 'Tax Code', 1);
    add_str('AG1', 'Site Tax Registration', 1);
    add_str('AH1', 'AWP - Genie Rep (DFF)', 1);
    add_str('AI1', 'Ship Via (Carrier)', 1);
    add_str('AJ1', 'Send Stmts', 1);
    add_str('AK1', 'Stmt Cycle', 1);
    add_str('AL1', 'Discount Terms', 1);
    add_str('AM1', 'AutoCash Rule', 1);
    add_str('AN1', 'Grouping Rule', 1);
    add_str('AO1', 'Multi-Curr Summary', 1);
    add_str('AP1', 'Receivable GL Account', 1);
    add_str('AQ1', 'Revenue GL Account', 1);
    add_str('AR1', 'Tax GL Account', 1);
    add_str('AS1', 'Freight GL Account', 1);
    add_str('AT1', 'Val Status', 1);
    add_str('AU1', 'User Notes', 1);
    add_str('AV1', 'Freight Term', 1);
    add_str('AW1', 'FOB Point', 1);
    add_str('AX1', 'Credit Check (Y/N)', 1);
    add_str('AY1', 'Credit Hold', 1);
    add_str('AZ1', 'Dunning Letters (Y/N)', 1);
    add_str('BA1', 'Site Invoice Email (Linked)', 1);
    add_str('BB1', 'Site Statement Email (Linked)', 1);
    add_str('BC1', 'Val Rules', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select su.*,
             c.include_yn as cust_include_yn,
             c.tgt_party_name as cust_party_name,
             s.include_yn as site_include_yn,
             s.tgt_address1 || ', ' || s.tgt_city as site_addr_disp,
             s.src_invoice_email as site_invoice_email,
             s.src_statement_email as site_statement_email
        from xxcr_stg_site_uses su
        join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
        join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
       where su.project_id = p_project_id
       order by su.stg_site_use_id
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_site_use_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_f_str(
        'C' || l_rn,
        'IF(IFERROR(UPPER(INDEX(''2_Addresses_Sites''!$C$2:$C$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0))),"Y")="N","N",IF(UPPER(B' || l_rn || ')="N","N","Y"))',
        case when r.cust_include_yn = 'N' or r.site_include_yn = 'N' or r.include_yn = 'N' then 'N' else 'Y' end,
        3
      );
      add_num('D' || l_rn, r.stg_cust_id, 6);
      add_num('E' || l_rn, r.stg_site_id, 6);
      add_f_str(
        'F' || l_rn,
        'IF(IFERROR(UPPER(INDEX(''1_Customers''!$B$2:$B$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0))),"Y")="N","AUTO_EXCLUDED_ACCOUNT",IF(IFERROR(UPPER(INDEX(''2_Addresses_Sites''!$B$2:$B$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0))),"Y")="N","AUTO_EXCLUDED_SITE",IF(UPPER(B' || l_rn || ')="N","'
        || case when r.excluded_reason = 'DUPLICATE' then 'EXCLUDED_DUPLICATE' else 'EXCLUDED_MANUAL' end
        || '","INCLUDED")))',
        exclusion_status_label(r.include_yn, r.excluded_reason, r.auto_excluded_by),
        3
      );
      add_str('G' || l_rn, r.scope_class, 6);
      add_str('H' || l_rn, r.site_ref_code, 6);
      add_str('I' || l_rn, r.tgt_account_number, 6);
      add_f_str(
        'J' || l_rn,
        'IFERROR(INDEX(''1_Customers''!$G$2:$G$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0)),"")',
        r.cust_party_name,
        3
      );
      add_f_str(
        'K' || l_rn,
        'IFERROR(INDEX(''2_Addresses_Sites''!$R$2:$R$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0))&", "&INDEX(''2_Addresses_Sites''!$T$2:$T$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0)),"")',
        r.site_addr_disp,
        3
      );
      add_str('L' || l_rn, r.tgt_site_use_code, 6);
      add_str('M' || l_rn, r.tgt_location_code);
      add_str('N' || l_rn, r.tgt_primary_flag);
      add_str('O' || l_rn, nvl(r.dup_role, 'UNIQUE'), 6);
      add_num('P' || l_rn, r.dup_count, 5);
      add_num('Q' || l_rn, nvl(r.src_open_ar_amt, 0), 4);
      add_num('R' || l_rn, nvl(r.src_trx_cnt_recent, 0), 5);
      add_num('S' || l_rn, nvl(r.src_open_so_cnt, 0), 5);
      add_str('T' || l_rn, to_char(r.src_last_trx_date, 'YYYY-MM-DD'), 6);
      add_str('U' || l_rn, r.tgt_bill_to_location_code);
      add_str('V' || l_rn, r.tgt_profile_class_name);
      add_str('W' || l_rn, r.tgt_collector_name);
      add_str('X' || l_rn, r.tgt_payment_term_name);
      add_str('Y' || l_rn, r.tgt_credit_currency, 6);
      add_num('Z' || l_rn, r.tgt_overall_credit_limit, 7);
      add_num('AA' || l_rn, r.tgt_trx_credit_limit, 7);
      add_str('AB' || l_rn, r.tgt_salesrep_name);
      add_str('AC' || l_rn, r.tgt_order_type_name);
      add_str('AD' || l_rn, r.tgt_price_list_name);
      add_str('AE' || l_rn, r.tgt_warehouse_code);
      add_str('AF' || l_rn, r.tgt_tax_code);
      add_str('AG' || l_rn, r.tgt_tax_reference);
      add_str('AH' || l_rn, r.tgt_awp_genie_rep);
      add_str('AI' || l_rn, r.tgt_ship_via);
      add_str('AJ' || l_rn, r.tgt_send_statements);
      add_str('AK' || l_rn, r.tgt_statement_cycle_name);
      add_str('AL' || l_rn, r.tgt_discount_terms);
      add_str('AM' || l_rn, r.tgt_autocash_rule_name);
      add_str('AN' || l_rn, r.tgt_grouping_rule_name);
      add_str('AO' || l_rn, r.multi_curr_summary, 6);
      add_str('AP' || l_rn, r.tgt_gl_rec_concat);
      add_str('AQ' || l_rn, r.tgt_gl_rev_concat);
      add_str('AR' || l_rn, r.tgt_gl_tax_concat);
      add_str('AS' || l_rn, r.tgt_gl_freight_concat);
      add_str('AT' || l_rn, r.val_status, 6);
      add_str('AU' || l_rn, r.user_notes);
      add_str('AV' || l_rn, r.tgt_freight_term);
      add_str('AW' || l_rn, r.tgt_fob_point);
      add_str('AX' || l_rn, r.tgt_credit_checking);
      add_str('AY' || l_rn, r.tgt_credit_hold);
      add_str('AZ' || l_rn, r.tgt_dunning_letters);
      add_f_str(
        'BA' || l_rn,
        'IFERROR(INDEX(''2_Addresses_Sites''!$AA$2:$AA$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0)),"")',
        r.site_invoice_email,
        3
      );
      add_f_str(
        'BB' || l_rn,
        'IFERROR(INDEX(''2_Addresses_Sites''!$AB$2:$AB$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0)),"")',
        r.site_statement_email,
        3
      );
      add_str('BC' || l_rn, get_val_rules('SITE_USE', r.stg_site_use_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:BC' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<conditionalFormatting sqref="A2:BC' || l_row_num || '"><cfRule type="expression" dxfId="0" priority="1"><formula>$C2="N"</formula></cfRule></conditionalFormatting>');
      buf_add('<dataValidations count="15">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || l_su_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="N2:N' || l_su_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="V2:V' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$C$2:$C$' || l_lov_end(3) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="W2:W' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$D$2:$D$' || l_lov_end(4) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="X2:X' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$E$2:$E$' || l_lov_end(5) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AC2:AC' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$H$2:$H$' || l_lov_end(8) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AD2:AD' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$I$2:$I$' || l_lov_end(9) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AE2:AE' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$J$2:$J$' || l_lov_end(10) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AF2:AF' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$K$2:$K$' || l_lov_end(11) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AJ2:AJ' || l_su_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AK2:AK' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$L$2:$L$' || l_lov_end(12) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AL2:AL' || l_su_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AM2:AM' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$M$2:$M$' || l_lov_end(13) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AN2:AN' || l_su_rng || '"><formula1>''9_EBS_LOVs''!$N$2:$N$' || l_lov_end(14) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="AX2:AZ' || l_su_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet4.xml');

    -- =========================================================================
    -- Sheet 5: 4_Contacts (Connected to 1_Customers & 2_Addresses_Sites)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="15" customWidth="1"/>');
    buf_add('<col min="2" max="3" width="18" customWidth="1"/>');
    buf_add('<col min="4" max="5" width="13" customWidth="1"/>');
    buf_add('<col min="6" max="9" width="20" customWidth="1"/>');
    buf_add('<col min="10" max="10" width="32" customWidth="1"/>');
    buf_add('<col min="11" max="19" width="18" customWidth="1"/>');
    buf_add('<col min="20" max="22" width="20" customWidth="1"/>');
    buf_add('<col min="26" max="27" width="30" customWidth="1"/>');
    buf_add('<col min="28" max="28" width="28" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Contact ID', 1);
    add_str('B1', 'Contact Include (Y/N)', 1);
    add_str('C1', 'Effective Include', 1);
    add_str('D1', 'Stg Cust ID', 1);
    add_str('E1', 'Stg Site ID', 1);
    add_str('F1', 'Exclusion Status', 1);
    add_str('G1', 'Contact Ref Code', 1);
    add_str('H1', 'Site Ref Code', 1);
    add_str('I1', 'Target Acct #', 1);
    add_str('J1', 'Customer Party Name (Linked)', 1);
    add_str('K1', 'First Name', 1);
    add_str('L1', 'Last Name', 1);
    add_str('M1', 'Job Title', 1);
    add_str('N1', 'Department', 1);
    add_str('O1', 'Role Primary', 1);
    add_str('P1', 'Email Address', 1);
    add_str('Q1', 'Country Code', 1);
    add_str('R1', 'Area Code', 1);
    add_str('S1', 'Phone Number', 1);
    add_str('T1', 'Mobile Number', 1);
    add_str('U1', 'Fax Number', 1);
    add_str('V1', 'Duplicates', 1);
    add_str('W1', 'Val Status', 1);
    add_str('X1', 'User Notes', 1);
    add_str('Y1', 'Responsibilities', 1);
    add_str('Z1', 'Site Invoice Email (TX-CUS-INV)', 1);
    add_str('AA1', 'Site Statement Email (TX-CUS-STM)', 1);
    add_str('AB1', 'Val Rules', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select ct.*,
             c.include_yn as cust_include_yn,
             c.tgt_party_name as cust_party_name,
             s.include_yn as site_include_yn,
             s.src_invoice_email as site_invoice_email,
             s.src_statement_email as site_statement_email
        from xxcr_stg_contacts ct
        join xxcr_stg_customers c on c.stg_cust_id = ct.stg_cust_id
        left join xxcr_stg_sites s on s.stg_site_id = ct.stg_site_id
       where ct.project_id = p_project_id
       order by ct.stg_contact_id
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_contact_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_f_str(
        'C' || l_rn,
        'IF(IFERROR(UPPER(INDEX(''1_Customers''!$B$2:$B$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0))),"Y")="N","N",IF(AND(ISNUMBER(E' || l_rn || '),IFERROR(UPPER(INDEX(''2_Addresses_Sites''!$C$2:$C$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0))),"Y")="N"),"N",IF(UPPER(B' || l_rn || ')="N","N","Y")))',
        case when r.cust_include_yn = 'N' or (r.stg_site_id is not null and r.site_include_yn = 'N') or r.include_yn = 'N' then 'N' else 'Y' end,
        3
      );
      add_num('D' || l_rn, r.stg_cust_id, 6);
      add_num('E' || l_rn, r.stg_site_id, 6);
      add_f_str(
        'F' || l_rn,
        'IF(IFERROR(UPPER(INDEX(''1_Customers''!$B$2:$B$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0))),"Y")="N","AUTO_EXCLUDED_ACCOUNT",IF(AND(ISNUMBER(E' || l_rn || '),IFERROR(UPPER(INDEX(''2_Addresses_Sites''!$B$2:$B$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0))),"Y")="N"),"AUTO_EXCLUDED_SITE",IF(UPPER(B' || l_rn || ')="N","'
        || case when r.excluded_reason = 'DUPLICATE' then 'EXCLUDED_DUPLICATE' else 'EXCLUDED_MANUAL' end
        || '","INCLUDED")))',
        exclusion_status_label(r.include_yn, r.excluded_reason, r.auto_excluded_by),
        3
      );
      add_str('G' || l_rn, r.contact_ref_code, 6);
      add_str('H' || l_rn, r.site_ref_code, 6);
      add_str('I' || l_rn, r.tgt_account_number, 6);
      add_f_str(
        'J' || l_rn,
        'IFERROR(INDEX(''1_Customers''!$G$2:$G$' || l_cust_rng || ',MATCH(D' || l_rn || ',''1_Customers''!$A$2:$A$' || l_cust_rng || ',0)),"")',
        r.cust_party_name,
        3
      );
      add_str('K' || l_rn, r.tgt_first_name);
      add_str('L' || l_rn, r.tgt_last_name);
      add_str('M' || l_rn, r.tgt_job_title);
      add_str('N' || l_rn, r.tgt_department);
      add_str('O' || l_rn, r.tgt_primary_flag);
      add_str('P' || l_rn, r.tgt_email_address);
      add_str('Q' || l_rn, r.tgt_phone_country_code);
      add_str('R' || l_rn, r.tgt_phone_area_code);
      add_str('S' || l_rn, r.tgt_phone_number);
      add_str('T' || l_rn, r.tgt_mobile_number);
      add_str('U' || l_rn, r.tgt_fax_number);
      add_num('V' || l_rn, r.dup_count, 5);
      add_str('W' || l_rn, r.val_status, 6);
      add_str('X' || l_rn, r.user_notes);
      add_str('Y' || l_rn, r.tgt_responsibilities);
      add_f_str(
        'Z' || l_rn,
        'IF(ISNUMBER(E' || l_rn || '),IFERROR(INDEX(''2_Addresses_Sites''!$AA$2:$AA$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0)),""),"")',
        r.site_invoice_email,
        3
      );
      add_f_str(
        'AA' || l_rn,
        'IF(ISNUMBER(E' || l_rn || '),IFERROR(INDEX(''2_Addresses_Sites''!$AB$2:$AB$' || l_site_rng || ',MATCH(E' || l_rn || ',''2_Addresses_Sites''!$A$2:$A$' || l_site_rng || ',0)),""),"")',
        r.site_statement_email,
        3
      );
      add_str('AB' || l_rn, get_val_rules('CONTACT', r.stg_contact_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:AB' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<conditionalFormatting sqref="A2:AB' || l_row_num || '"><cfRule type="expression" dxfId="0" priority="1"><formula>$C2="N"</formula></cfRule></conditionalFormatting>');
      buf_add('<dataValidations count="2">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || l_ct_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="O2:O' || l_ct_rng || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet5.xml');

    -- =========================================================================
    -- Sheet 6: 5_Multi_Curr_Credit (HZ_CUST_PROFILE_AMTS — AUD / USD / NZD / EUR)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols><col min="1" max="14" width="20" customWidth="1"/><col min="15" max="15" width="28" customWidth="1"/></cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Prof Amt ID', 1);
    add_str('B1', 'Include (Y/N)', 1);
    add_str('C1', 'Exclusion Status', 1);
    add_str('D1', 'Target Acct #', 1);
    add_str('E1', 'Customer Party Name', 1);
    add_str('F1', 'Site Ref Code', 1);
    add_str('G1', 'Bill-To Location', 1);
    add_str('H1', 'Source Currency', 1);
    add_str('I1', 'Target Currency', 1);
    add_str('J1', 'Src Overall Limit', 1);
    add_str('K1', 'Target Overall Limit', 1);
    add_str('L1', 'Target Order Limit', 1);
    add_str('M1', 'Exchange Rate Type', 1);
    add_str('N1', 'User Notes', 1);
    add_str('O1', 'Val Rules', 1);
    buf_add('</row>');
    l_row_num := 1;
    for r in (
      select pa.*, c.tgt_party_name
        from xxcr_stg_profile_amts pa
        join xxcr_stg_customers c on c.stg_cust_id = pa.stg_cust_id
       where pa.project_id = p_project_id
       order by pa.tgt_account_number, pa.tgt_location_code, pa.tgt_currency_code
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_prof_amt_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_str('C' || l_rn, exclusion_status_label(r.include_yn, r.excluded_reason, r.auto_excluded_by), 6);
      add_str('D' || l_rn, r.tgt_account_number, 6);
      add_str('E' || l_rn, r.tgt_party_name, 6);
      add_str('F' || l_rn, r.site_ref_code, 6);
      add_str('G' || l_rn, r.tgt_location_code, 6);
      add_str('H' || l_rn, r.src_currency_code, 6);
      add_str('I' || l_rn, r.tgt_currency_code);
      add_num('J' || l_rn, r.src_overall_credit_limit, 4);
      add_num('K' || l_rn, r.tgt_overall_credit_limit, 4);
      add_num('L' || l_rn, r.tgt_trx_credit_limit, 4);
      add_str('M' || l_rn, r.tgt_exchange_rate_type, 6);
      add_str('N' || l_rn, r.user_notes);
      add_str('O' || l_rn, get_val_rules('PROFILE_AMT', r.stg_prof_amt_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:O' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<dataValidations count="3">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || greatest(l_row_num + 100, 10) || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="I2:I' || greatest(l_row_num + 100, 10) || '"><formula1>''9_EBS_LOVs''!$F$2:$F$' || l_lov_end(6) || '</formula1></dataValidation>');
      buf_add('<dataValidation type="decimal" operator="greaterThanOrEqual" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="K2:L' || greatest(l_row_num + 100, 10) || '"><formula1>0</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet6.xml');

    -- =========================================================================
    -- Sheet 7: 6_Acct_Relationships (HZ_CUST_ACCT_RELATE_ALL)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols><col min="1" max="13" width="22" customWidth="1"/><col min="14" max="14" width="28" customWidth="1"/></cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Relate ID', 1);
    add_str('B1', 'Include (Y/N)', 1);
    add_str('C1', 'Exclusion Status', 1);
    add_str('D1', 'Account #', 1);
    add_str('E1', 'Account Party Name', 1);
    add_str('F1', 'Related Account #', 1);
    add_str('G1', 'Related Party Name', 1);
    add_str('H1', 'Both In Scope', 1);
    add_str('I1', 'Relationship Type', 1);
    add_str('J1', 'Bill-To Allowed', 1);
    add_str('K1', 'Ship-To Allowed', 1);
    add_str('L1', 'Reciprocal Flag', 1);
    add_str('M1', 'User Notes', 1);
    add_str('N1', 'Val Rules', 1);
    buf_add('</row>');
    l_row_num := 1;
    for r in (
      select * from xxcr_stg_acct_relates
       where project_id = p_project_id
       order by tgt_account_number, tgt_related_account_num
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_relate_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_str('C' || l_rn, exclusion_status_label(r.include_yn, r.excluded_reason, r.auto_excluded_by), 6);
      add_str('D' || l_rn, r.tgt_account_number, 6);
      add_str('E' || l_rn, r.src_party_name, 6);
      add_str('F' || l_rn, r.tgt_related_account_num, 6);
      add_str('G' || l_rn, r.src_related_party_name, 6);
      add_str('H' || l_rn, r.both_in_scope_yn, 6);
      add_str('I' || l_rn, r.tgt_relationship_type, 6);
      add_str('J' || l_rn, r.tgt_bill_to_flag);
      add_str('K' || l_rn, r.tgt_ship_to_flag);
      add_str('L' || l_rn, r.tgt_reciprocal_flag);
      add_str('M' || l_rn, r.user_notes);
      add_str('N' || l_rn, get_val_rules('ACCT_RELATE', r.stg_relate_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:N' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<dataValidations count="2">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || greatest(l_row_num + 100, 10) || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="J2:L' || greatest(l_row_num + 100, 10) || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet7.xml');

    -- =========================================================================
    -- Sheet 8: 7_Payment_Instr (IBY_EXTERNAL_PAYERS_ALL & RA_CUST_RECEIPT_METHODS)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A2" sqref="A2"/></sheetView></sheetViews>');
    buf_add('<cols><col min="1" max="14" width="22" customWidth="1"/><col min="15" max="15" width="28" customWidth="1"/></cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Stg Pmt ID', 1);
    add_str('B1', 'Include (Y/N)', 1);
    add_str('C1', 'Exclusion Status', 1);
    add_str('D1', 'Assignment Source', 1);
    add_str('E1', 'Level', 1);
    add_str('F1', 'Target Acct #', 1);
    add_str('G1', 'Site-Use Location', 1);
    add_str('H1', 'Instrument Type', 1);
    add_str('I1', 'Masked Account / Receipt Method', 1);
    add_str('J1', 'Currency', 1);
    add_str('K1', 'Primary Flag', 1);
    add_str('L1', 'Preference Order', 1);
    add_str('M1', 'Target Receipt Method', 1);
    add_str('N1', 'User Notes', 1);
    add_str('O1', 'Val Rules', 1);
    buf_add('</row>');
    l_row_num := 1;
    for r in (
      select * from xxcr_stg_payment_instr
       where project_id = p_project_id
       order by tgt_account_number, tgt_location_code, src_order_of_pref nulls last
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.stg_pmt_id, 6);
      add_str('B' || l_rn, nvl(r.include_yn, 'Y'), 2);
      add_str('C' || l_rn, exclusion_status_label(r.include_yn, r.excluded_reason, r.auto_excluded_by), 6);
      add_str('D' || l_rn, r.assignment_source, 6);
      add_str('E' || l_rn, r.assignment_level, 6);
      add_str('F' || l_rn, r.tgt_account_number, 6);
      add_str('G' || l_rn, r.tgt_location_code, 6);
      add_str('H' || l_rn, r.instrument_type, 6);
      add_str('I' || l_rn, r.masked_account_or_method, 6);
      add_str('J' || l_rn, r.currency_code, 6);
      if r.assignment_source = 'IBY_INSTRUMENT' then
        add_str('K' || l_rn, case when nvl(r.tgt_order_of_pref, 0) = 1 then 'Y' else 'N' end, 6);
      else
        add_str('K' || l_rn, r.tgt_primary_flag);
      end if;
      add_num('L' || l_rn, r.tgt_order_of_pref, 5);
      add_str('M' || l_rn, r.tgt_receipt_method_name);
      add_str('N' || l_rn, r.user_notes);
      add_str('O' || l_rn, get_val_rules('PAYMENT_INSTR', r.stg_pmt_id), 6);
      buf_add('</row>');
    end loop;
    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:O' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<dataValidations count="3">');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="B2:B' || greatest(l_row_num + 100, 10) || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="K2:K' || greatest(l_row_num + 100, 10) || '"><formula1>"Y,N"</formula1></dataValidation>');
      buf_add('<dataValidation type="list" allowBlank="1" showInputMessage="1" showErrorMessage="1" sqref="M2:M' || greatest(l_row_num + 100, 10) || '"><formula1>''9_EBS_LOVs''!$P$2:$P$' || l_lov_end(16) || '</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet8.xml');

    -- =========================================================================
    -- Sheet 9: 8_Validation_Rules (Read-Only Reference Catalog of App 600 Rules)
    -- =========================================================================
    declare
      procedure add_vr_row(
        p_r     in pls_integer,
        p_code  in varchar2,
        p_stage in varchar2,
        p_sev   in varchar2,
        p_ent   in varchar2,
        p_desc  in varchar2,
        p_fix   in varchar2
      ) is
        l_r varchar2(10) := to_char(p_r);
      begin
        buf_add('<row r="' || l_r || '">');
        add_str('A' || l_r, p_code, 6);
        add_str('B' || l_r, p_stage);
        add_str('C' || l_r, p_sev, 3);
        add_str('D' || l_r, p_ent);
        add_str('E' || l_r, p_desc);
        add_str('F' || l_r, p_fix);
        buf_add('</row>');
      end add_vr_row;
    begin
      buf_init;
      buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
      buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
      buf_add('<sheetViews><sheetView rightToLeft="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>');
      buf_add('<cols>');
      buf_add('<col min="1" max="1" width="26" customWidth="1"/>');
      buf_add('<col min="2" max="2" width="24" customWidth="1"/>');
      buf_add('<col min="3" max="3" width="16" customWidth="1"/>');
      buf_add('<col min="4" max="4" width="24" customWidth="1"/>');
      buf_add('<col min="5" max="5" width="54" customWidth="1"/>');
      buf_add('<col min="6" max="6" width="54" customWidth="1"/>');
      buf_add('</cols>');
      buf_add('<sheetData>');
      buf_add('<row r="1">');
      add_str('A1', 'Rule Code', 1);
      add_str('B1', 'Validation Stage', 1);
      add_str('C1', 'Severity', 1);
      add_str('D1', 'Applies To', 1);
      add_str('E1', 'What Is Checked', 1);
      add_str('F1', 'How To Fix', 1);
      buf_add('</row>');
      add_vr_row(2,  'VAL-100', '1_STRUCTURAL', 'ERROR', 'CUSTOMER', 'Included customer must use EXTEND_OU with an existing EBS account and party.', 'Keep Action = EXTEND_OU on existing EBS accounts or set Include = N.');
      add_vr_row(3,  'VAL-101', '1_STRUCTURAL', 'ERROR', 'CUSTOMER', 'Party Name is mandatory for every included customer.', 'Correct the party name in EBS and reload, or exclude the customer.');
      add_vr_row(4,  'VAL-102', '1_STRUCTURAL', 'ERROR', 'SITE', '2-char ISO Country code and Address Line 1 are mandatory for every included site.', 'Populate valid Country (e.g. AU, NL, US) and Address 1 on Tab 2_Addresses_Sites.');
      add_vr_row(5,  'VAL-201', '2_HIERARCHY', 'ERROR', 'CUSTOMER', 'Included customer has zero included Sites.', 'Include at least one Site on Tab 2_Addresses_Sites or exclude the Customer on Tab 1.');
      add_vr_row(6,  'VAL-202', '2_HIERARCHY', 'ERROR', 'SITE_USE', 'Multiple Primary = Y site uses of the same type under one customer.', 'Set Primary = Y on only one BILL_TO and one SHIP_TO per customer on Tab 3_Site_Uses_GL.');
      add_vr_row(7,  'VAL-203', '2_HIERARCHY', 'ERROR / WARNING', 'SITE_USE', 'SHIP_TO references a Bill-To Location missing from included BILL_TOs and Target OU.', 'Include the referenced BILL_TO site use or clear Bill-To Location on Tab 3_Site_Uses_GL.');
      add_vr_row(8,  'VAL-204', '2_HIERARCHY', 'ERROR', 'SITE_USE', 'All included site uses of a type have Primary = N and no active primary exists in Target OU.', 'Set Primary = Y on the intended primary BILL_TO or SHIP_TO row on Tab 3_Site_Uses_GL.');
      add_vr_row(9,  'VAL-300', '3_EBS_TARGET_RULES', 'ERROR', 'PROJECT', 'Target OU equals Source OU, is missing from EBS cache, or has no Chart of Accounts.', 'Select a distinct active Target OU in Project Settings and refresh Business Units.');
      add_vr_row(10, 'VAL-301', '3_EBS_TARGET_RULES', 'ERROR', 'SITE_USE / PROJECT', 'BILL_TO is missing Receivable GL Account, or Target BSV is blank when Target OU is set.', 'Populate Receivable GL Account on Tab 3_Site_Uses_GL and set Target BSV in Project Settings.');
      add_vr_row(11, 'VAL-302', '3_EBS_TARGET_RULES', 'ERROR', 'SITE_USE', 'GL Account Balancing Segment (BSV) does not match the project Target BSV.', 'Run Step 3 Bulk Updates to remap Target BSV or update the GL Account on Tab 3_Site_Uses_GL.');
      add_vr_row(12, 'VAL-303', '3_EBS_TARGET_RULES', 'WARNING', 'SITE_USE', 'BILL_TO site use has no Payment Term (will inherit from Customer Profile).', 'Set Payment Term on Tab 3_Site_Uses_GL / Step 3 Bulk Updates, or approve warning on Step 5.');
      add_vr_row(13, 'VAL-304', '3_EBS_TARGET_RULES', 'ERROR / WARNING', 'SITE_USE / PAYMENT_INSTR', 'Order Type, Warehouse, Tax Code, Salesperson, Receipt Method, or Tax Reg is invalid for Target OU.', 'Select a valid Target-OU value from Excel dropdowns (or clear legacy non-TMS fields on Step 3).');
      add_vr_row(14, 'VAL-305 (Salesrep)', '3_EBS_TARGET_RULES', 'WARNING', 'SITE_USE', 'Source site use had a Salesperson ID, but Target Salesperson is blank and will be dropped.', 'Enter an active Target OU Salesperson on Tab 3_Site_Uses_GL or approve warning on Step 5.');
      add_vr_row(15, 'VAL-305 (Credit Limit)', '3_EBS_TARGET_RULES', 'ERROR', 'PROFILE_AMT', 'Multi-Currency Order Credit Limit exceeds Overall Credit Limit.', 'Fix Order Credit Limit <= Overall Credit Limit on Tab 5_Multi_Curr_Credit.');
      add_vr_row(16, 'VAL-306', '3_EBS_TARGET_RULES', 'ERROR', 'SITE_USE', 'GL Account fails Target COA validation (invalid segment value, disabled CCID, or CVR violation).', 'Enter a valid enabled 9-segment Target COA GL Account on Tab 3_Site_Uses_GL.');
      add_vr_row(17, 'VAL-307', '3_EBS_TARGET_RULES', 'ERROR', 'ACCT_RELATE', 'Related customer account is missing, inactive, or mismatched in EBS.', 'Exclude the row on Tab 6_Acct_Relationships or reactivate the related account in EBS.');
      add_vr_row(18, 'VAL-308', '3_EBS_TARGET_RULES', 'ERROR', 'PROFILE_AMT', 'Multi-currency credit limit row does not belong to an included BILL_TO site use.', 'Exclude the row on Tab 5_Multi_Curr_Credit or include its parent BILL_TO site use.');
      add_vr_row(19, 'VAL-309', '3_EBS_TARGET_RULES', 'ERROR', 'SITE_USE', 'BILL_TO has inline credit limits with zero rows on Tab 5_Multi_Curr_Credit.', 'Re-run extract/enrichment so multi-currency credit rows are populated, or exclude the site use.');
      add_vr_row(20, 'VAL-310', '3_EBS_TARGET_RULES', 'ERROR', 'PROFILE_AMT', 'Multiple included credit rows use the same currency for one site use.', 'Keep one included row per site use and currency on Tab 5_Multi_Curr_Credit.');
      add_vr_row(21, 'VAL-312', '3_EBS_TARGET_RULES', 'ERROR', 'PAYMENT_INSTR', 'IBY payment instrument is not an active FUNDS_CAPTURE assignment owned by this customer.', 'Exclude the row on Tab 7_Payment_Instr or verify its active FUNDS_CAPTURE setup in EBS.');
      add_vr_row(22, 'VAL-313:TARGET_OU_SITE', '3_EBS_TARGET_RULES', 'ERROR', 'SITE', 'Target OU already has an INACTIVE account site for this Party Site.', 'Click "Exclude Pre-Existing Target-OU Records (VAL-313)" on Step 5 or reactivate site in EBS.');
      add_vr_row(23, 'VAL-313:TARGET_OU_SITE_USE', '3_EBS_TARGET_RULES', 'ERROR', 'SITE_USE', 'Target OU already has this exact BILL_TO/SHIP_TO site use on this Party Site.', 'Click "Exclude Pre-Existing Target-OU Records (VAL-313)" on Step 5 or set Include = N.');
      add_vr_row(24, 'VAL-313:TGT_PRIMARY_FLAG', '3_EBS_TARGET_RULES', 'ERROR', 'SITE_USE', 'Customer already has an active Primary site use of this type in Target OU.', 'Set Primary = N on Tab 3_Site_Uses_GL so existing Target OU primary is preserved.');
      add_vr_row(25, 'VAL-313:TARGET_OU_EXISTING', '3_EBS_TARGET_RULES', 'WARNING', 'CUSTOMER', 'Customer already has some sites/site uses in Target OU (outside this rollout batch).', 'Review existing Target OU setup and approve warning on Step 5 to extend missing sites.');
      add_vr_row(26, 'VAL-314', '3_EBS_TARGET_RULES', 'ERROR', 'CUSTOMER / SITE / SITE_USE / CONTACT', 'Source EBS entity is inactive, missing, or mismatched since extraction.', 'Exclude the inactive record in Excel or reactivate the source record in Oracle EBS.');
      add_vr_row(27, 'VAL-311', '4_SHARED_OBJECT_GUARD', 'ERROR', 'CUSTOMER / CONTACT', 'D-01 shared account, party, or person values differ from the source snapshot.', 'Restore the source values or exclude the affected customer or contact.');
      add_vr_row(28, 'VAL-401', '4_SHARED_OBJECT_GUARD', 'WARNING', 'SITE', 'Physical address was modified; loader will create a NEW_ADDRESS instead of editing shared Party Site.', 'Review the modified address and approve the warning on Step 5 if a new Party Site is intended.');
      add_vr_row(29, 'VAL-402', '4_SHARED_OBJECT_GUARD', 'WARNING', 'CUSTOMER / SITE / SITE_USE', 'Unresolved blocking duplicate candidate (Customer, Address, or Site Use).', 'Resolve in Step 2 (Find Duplicates / Workbook 1) before Production Cutover.');
      add_vr_row(30, 'VAL-403', '4_SHARED_OBJECT_GUARD', 'WARNING', 'SITE', 'Site carries Denied Party / Restricted Party Screening Hold (TREX_RP_SCREENING = Y).', 'Confirm with Trade Compliance whether to exclude the site or carry the hold forward.');
      add_vr_row(31, 'VAL-404', '4_SHARED_OBJECT_GUARD', 'INFO', 'CONTACT', 'Informational contact duplicate candidate (same-person clone or shared email).', 'Optional review in Workbook 1 Tab 3; never blocks Production Cutover.');
      add_vr_row(32, 'VAL-405', '4_SHARED_OBJECT_GUARD', 'WARNING', 'CUSTOMER / SITE', 'Live EBS changed after this record was copied (detected during Catch-Up load).', 'D-01 shared account and party attributes are read-only on Excel Tab 1. Review the source change in EBS. Edit an address on Tab 2 to adopt the new EBS address, or approve the warning on Step 5 if the saved values are acceptable.');
      buf_add('</sheetData>');
      buf_add('<autoFilter ref="A1:F32"/>');
      buf_add('</worksheet>');
      buf_push_zip('xl/worksheets/sheet9.xml');
    end;

    -- =========================================================================
    -- Sheet 10: 9_EBS_LOVs (Hidden OU-Scoped Deduplicated Reference Sheet)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'ACTION_CODE', 1);
    add_str('B1', 'CUSTOMER_CLASS', 1);
    add_str('C1', 'PROFILE_CLASS', 1);
    add_str('D1', 'COLLECTOR', 1);
    add_str('E1', 'PAYMENT_TERM', 1);
    add_str('F1', 'CURRENCY', 1);
    add_str('G1', 'COUNTRY', 1);
    add_str('H1', 'ORDER_TYPE', 1);
    add_str('I1', 'PRICE_LIST', 1);
    add_str('J1', 'WAREHOUSE', 1);
    add_str('K1', 'TAX_CODE', 1);
    add_str('L1', 'STATEMENT_CYCLE', 1);
    add_str('M1', 'AUTOCASH_RULE', 1);
    add_str('N1', 'GROUPING_RULE', 1);
    add_str('O1', 'DUNNING_SET', 1);
    add_str('P1', 'RECEIPT_METHOD', 1);
    buf_add('</row>');

    for r_i in 2 .. l_lov_max_row loop
      l_rn := to_char(r_i);
      buf_add('<row r="' || l_rn || '">');
      if l_lov_cols.exists(1)  and l_lov_cols(1).exists(r_i - 1)  then add_str('A' || l_rn, l_lov_cols(1)(r_i - 1));  end if;
      if l_lov_cols.exists(2)  and l_lov_cols(2).exists(r_i - 1)  then add_str('B' || l_rn, l_lov_cols(2)(r_i - 1));  end if;
      if l_lov_cols.exists(3)  and l_lov_cols(3).exists(r_i - 1)  then add_str('C' || l_rn, l_lov_cols(3)(r_i - 1));  end if;
      if l_lov_cols.exists(4)  and l_lov_cols(4).exists(r_i - 1)  then add_str('D' || l_rn, l_lov_cols(4)(r_i - 1));  end if;
      if l_lov_cols.exists(5)  and l_lov_cols(5).exists(r_i - 1)  then add_str('E' || l_rn, l_lov_cols(5)(r_i - 1));  end if;
      if l_lov_cols.exists(6)  and l_lov_cols(6).exists(r_i - 1)  then add_str('F' || l_rn, l_lov_cols(6)(r_i - 1));  end if;
      if l_lov_cols.exists(7)  and l_lov_cols(7).exists(r_i - 1)  then add_str('G' || l_rn, l_lov_cols(7)(r_i - 1));  end if;
      if l_lov_cols.exists(8)  and l_lov_cols(8).exists(r_i - 1)  then add_str('H' || l_rn, l_lov_cols(8)(r_i - 1));  end if;
      if l_lov_cols.exists(9)  and l_lov_cols(9).exists(r_i - 1)  then add_str('I' || l_rn, l_lov_cols(9)(r_i - 1));  end if;
      if l_lov_cols.exists(10) and l_lov_cols(10).exists(r_i - 1) then add_str('J' || l_rn, l_lov_cols(10)(r_i - 1)); end if;
      if l_lov_cols.exists(11) and l_lov_cols(11).exists(r_i - 1) then add_str('K' || l_rn, l_lov_cols(11)(r_i - 1)); end if;
      if l_lov_cols.exists(12) and l_lov_cols(12).exists(r_i - 1) then add_str('L' || l_rn, l_lov_cols(12)(r_i - 1)); end if;
      if l_lov_cols.exists(13) and l_lov_cols(13).exists(r_i - 1) then add_str('M' || l_rn, l_lov_cols(13)(r_i - 1)); end if;
      if l_lov_cols.exists(14) and l_lov_cols(14).exists(r_i - 1) then add_str('N' || l_rn, l_lov_cols(14)(r_i - 1)); end if;
      if l_lov_cols.exists(15) and l_lov_cols(15).exists(r_i - 1) then add_str('O' || l_rn, l_lov_cols(15)(r_i - 1)); end if;
      if l_lov_cols.exists(16) and l_lov_cols(16).exists(r_i - 1) then add_str('P' || l_rn, l_lov_cols(16)(r_i - 1)); end if;
      buf_add('</row>');
    end loop;

    buf_add('</sheetData>');
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet10.xml');

    apex_zip.finish(p_zipped_blob => l_zip);

    xxcr_security_pkg.log_security_event(
      p_event_code => 'WORKBOOK_DOWNLOADED',
      p_project_id => p_project_id,
      p_details    => 'Type=MASTER_DATA; SnapshotRev=' || nvl(l_proj.snapshot_revision, 1)
                      || '; EffOrg=' || nvl(to_char(l_eff_org_id), 'GLOBAL')
                      || '; Rows(Cust=' || l_cust_cnt || ',Site=' || l_site_cnt || ',SU=' || l_su_cnt || ',Ct=' || l_ct_cnt || ')'
    );

    record_workbook_download(p_project_id, 'CUST');

    return l_zip;
  end generate_connected_xlsx;

  ------------------------------------------------------------------------------
  -- 8. Excel Upload & Cell-Level Delta Application (Header-Driven + Cascading)
  ------------------------------------------------------------------------------
  procedure log_delta(
    p_import_id    in number,
    p_project_id   in number,
    p_sheet_name   in varchar2,
    p_entity_level in varchar2,
    p_stg_row_id   in number,
    p_record_key   in varchar2,
    p_col_name     in varchar2,
    p_old_val      in varchar2,
    p_new_val      in varchar2,
    p_change_type  in varchar2 default 'CELL_EDIT',
    p_applied_yn   in varchar2 default 'Y'
  ) is
    l_applied varchar2(1) := case
                               when p_change_type = 'ERROR' then 'N'
                               when upper(trim(p_applied_yn)) = 'N' then 'N'
                               else 'Y'
                             end;
  begin
    if p_change_type = 'ERROR'
       or (trim(p_old_val) is null and trim(p_new_val) is not null)
       or (trim(p_old_val) is not null and trim(p_new_val) is null)
       or trim(p_old_val) <> trim(p_new_val) then
      insert into xxcr_xls_deltas (
        import_id, project_id, sheet_name, entity_level, stg_row_id,
        record_key, column_name, old_value, new_value, change_type, applied_yn
      ) values (
        p_import_id,
        p_project_id,
        substr(nvl(p_sheet_name, 'UNKNOWN'), 1, 60),
        substr(nvl(p_entity_level, 'UNKNOWN'), 1, 30),
        p_stg_row_id,
        substr(nvl(p_record_key, 'ROW'), 1, 120),
        substr(nvl(p_col_name, 'VALUE'), 1, 60),
        substr(p_old_val, 1, 1000),
        substr(p_new_val, 1, 1000),
        substr(nvl(p_change_type, 'CELL_EDIT'), 1, 30),
        l_applied
      );
    end if;
  end log_delta;

  function create_import_header(
    p_project_id in number,
    p_file_name  in varchar2,
    p_mime_type  in varchar2,
    p_file_blob  in blob
  ) return number is
    pragma autonomous_transaction;
    l_id number;
  begin
    insert into xxcr_xls_imports (
      project_id, file_name, mime_type, file_blob, status
    ) values (
      p_project_id, p_file_name, p_mime_type, p_file_blob, 'PARSED'
    ) returning import_id into l_id;
    commit;
    return l_id;
  end create_import_header;

  procedure mark_import_failed(
    p_import_id in number,
    p_err_msg   in varchar2
  ) is
    pragma autonomous_transaction;
  begin
    update xxcr_xls_imports
       set status        = 'FAILED',
           error_message = substr(p_err_msg, 1, 4000)
     where import_id = p_import_id and
           status = 'PARSED';
    commit;
  exception
    when others then
      rollback;
  end mark_import_failed;

  procedure verify_master_xlsx_summary(
    p_proj              in xxcr_projects%rowtype,
    p_file_name         in varchar2,
    p_file_blob         in blob,
    p_override_stale_yn in varchar2 default 'N'
  ) is
    l_sum_found boolean := false;
    l_file_code varchar2(4000);
    l_file_rev  number;
  begin
    if p_file_blob is null or dbms_lob.getlength(p_file_blob) = 0 then
      raise_application_error(-20544, 'Uploaded file is empty. Please upload a valid .xlsx Master Data Workbook downloaded from this app.');
    end if;

    if lower(trim(nvl(p_file_name, ''))) not like '%.xlsx' then
      raise_application_error(-20544, 'Only Excel (.xlsx) workbooks downloaded from this app are accepted for Master Data upload.');
    end if;

    for r_sum in (
      select sheet_file_name
        from table(apex_data_parser.get_xlsx_worksheets(p_content => p_file_blob))
       where upper(sheet_display_name) like '0%ROLLOUT%SUMMARY%'
          or upper(sheet_display_name) = '0_SUMMARY'
       fetch first 1 row only
    ) loop
      l_sum_found := true;
      begin
        for r_s in (
          select line_number, col002
            from table(apex_data_parser.parse(
                   p_content         => p_file_blob,
                   p_file_name       => p_file_name,
                   p_xlsx_sheet_name => r_sum.sheet_file_name,
                   p_max_rows        => 2
                 ))
        ) loop
          if r_s.line_number = 1 then
            l_file_code := trim(r_s.col002);
          elsif r_s.line_number = 2 then
            l_file_rev := to_number(trim(r_s.col002) default null on conversion error);
          end if;
        end loop;
      exception
        when others then
          if sqlcode = -20987 and lower(sqlerrm) like '%no data found in worksheet%' then
            null;
          else
            raise;
          end if;
      end;
    end loop;

    if not l_sum_found or l_file_code is null then
      raise_application_error(
        -20544,
        'Invalid Master Data Workbook: Missing 0_Rollout_Summary worksheet or blank project marker in cell B1. Download a fresh Workbook 2 from Page 10.'
      );
    end if;

    if upper(l_file_code) <> upper(p_proj.project_code) then
      raise_application_error(
        -20401,
        'Project Mismatch: Uploaded workbook belongs to project "' || l_file_code
        || '", whereas your Active Project in APEX is "' || p_proj.project_code
        || '". Please switch your Active Project in the top bar before uploading.'
      );
    end if;

    if (l_file_rev is null or l_file_rev <> nvl(p_proj.snapshot_revision, 1))
       and upper(trim(nvl(p_override_stale_yn, 'N'))) <> 'Y' then
      raise_application_error(
        -20547,
        'Stale Master Data Workbook: Exported at Snapshot Revision ' || nvl(to_char(l_file_rev), 'UNKNOWN')
        || ', but current project Snapshot Revision is ' || nvl(p_proj.snapshot_revision, 1)
        || '. Download a fresh Workbook 2 or tick "Override Stale Snapshot Revision Check" to force upload.'
      );
    end if;
  end verify_master_xlsx_summary;

  procedure exec_excel_upload_core(
    p_project_id         in  number,
    p_file_name          in  varchar2,
    p_mime_type          in  varchar2,
    p_file_blob          in  blob,
    p_target_sheet       in  varchar2 default 'AUTO',
    p_import_id          out number,
    p_override_stale_yn  in  varchar2 default 'N',
    p_existing_import_id in  number   default null
  ) is
    l_proj        xxcr_projects%rowtype;
    l_import_id   number;
    l_rows_parsed number := 0;
    l_cells_mod   number := 0;
    l_err_cnt     number := 0;
    l_recognized_sheets pls_integer := 0;
    l_new_rows    number := 0; -- Update-only round-trip: new_rows_added remains 0 (existing Stg_*_ID rows only)
    l_dup_was_fresh boolean := false;
    l_dup_dirty_cnt pls_integer := 0;

    type t_col_arr is varray(60) of varchar2(4000);
    type t_hdr_map is table of pls_integer index by varchar2(100);
    type t_seen_id_map is table of pls_integer index by varchar2(160);
    type r_sheet_rec is record (
      sheet_display_name varchar2(4000),
      sheet_file_name    varchar2(4000),
      sheet_sequence     number
    );
    type t_sheet_tab is table of r_sheet_rec;
    l_sheets t_sheet_tab := t_sheet_tab();

    function norm_hdr(p_hdr in varchar2) return varchar2 is
    begin
      return trim(both '_' from regexp_replace(upper(nvl(p_hdr, '')), '[^A-Z0-9]+', '_'));
    end norm_hdr;

    function get_cell(
      p_cols in t_col_arr,
      p_map  in t_hdr_map,
      p_key1 in varchar2,
      p_key2 in varchar2 default null,
      p_key3 in varchar2 default null
    ) return varchar2 is
    begin
      if p_key1 is not null and p_map.exists(p_key1) then
        return trim(p_cols(p_map(p_key1)));
      elsif p_key2 is not null and p_map.exists(p_key2) then
        return trim(p_cols(p_map(p_key2)));
      elsif p_key3 is not null and p_map.exists(p_key3) then
        return trim(p_cols(p_map(p_key3)));
      end if;
      return null;
    end get_cell;

    function resolve_cell(
      p_cell in varchar2,
      p_cur  in varchar2
    ) return varchar2 is
    begin
      if p_cell is null then
        return p_cur;
      elsif upper(trim(p_cell)) = '#CLEAR#' then
        return null;
      end if;
      return p_cell;
    end resolve_cell;

    function is_diff(
      p_old in varchar2,
      p_new in varchar2,
      p_ignore_case in boolean default false
    ) return boolean is
      l_old varchar2(4000) := trim(p_old);
      l_new varchar2(4000) := trim(p_new);
    begin
      if l_old is null then
        return l_new is not null;
      elsif l_new is null then
        return true;
      elsif p_ignore_case then
        return upper(l_old) <> upper(l_new);
      end if;
      return l_old <> l_new;
    end is_diff;

    function is_num_diff(
      p_old in number,
      p_new in number
    ) return boolean is
    begin
      if p_old is null then
        return p_new is not null;
      elsif p_new is null then
        return true;
      end if;
      return p_old <> p_new;
    end is_num_diff;

    function resolve_site_use_cell(
      p_cell in varchar2,
      p_current in varchar2,
      p_uppercase in boolean default false
    ) return varchar2 is
      l_value varchar2(4000) := trim(resolve_cell(p_cell, p_current));
    begin
      if not is_diff(p_current, l_value, p_uppercase) then
        return p_current;
      elsif p_uppercase then
        return upper(l_value);
      end if;
      return l_value;
    end resolve_site_use_cell;

    function resolve_num_cell(
      p_cell    in  varchar2,
      p_cur     in  number,
      p_sheet   in  varchar2,
      p_entity  in  varchar2,
      p_row_id  in  number,
      p_key     in  varchar2,
      p_col     in  varchar2,
      p_had_err in out boolean
    ) return number is
      l_num number;
    begin
      if p_cell is null then
        return p_cur;
      elsif upper(trim(p_cell)) = '#CLEAR#' then
        return null;
      elsif parse_num_clean(p_cell, l_num) then
        return l_num;
      else
        log_delta(l_import_id, p_project_id, p_sheet, p_entity, p_row_id, p_key, p_col, to_char(p_cur), p_cell, 'ERROR', 'N');
        p_had_err := true;
        return p_cur;
      end if;
    end resolve_num_cell;

    procedure check_inline_credit_limit(
      p_cell    in varchar2,
      p_cur     in number,
      p_sheet   in varchar2,
      p_entity  in varchar2,
      p_row_id  in number,
      p_key     in varchar2,
      p_col     in varchar2,
      p_had_err in out boolean
    ) is
      l_num number;
    begin
      if p_cell is null then
        return;
      elsif upper(trim(p_cell)) = '#CLEAR#' then
        if p_cur is null then
          return;
        end if;
      elsif parse_num_clean(p_cell, l_num) and l_num = p_cur then
        return;
      end if;

      log_delta(l_import_id, p_project_id, p_sheet, p_entity, p_row_id, p_key, p_col, to_char(p_cur),
                'Inline credit limits are read-only; edit credit limits on sheet 5_Multi_Curr_Credit.', 'ERROR', 'N');
      p_had_err := true;
    end check_inline_credit_limit;

    function resolve_yn_strict(
      p_cell       in  varchar2,
      p_cur        in  varchar2,
      p_allow_null in  boolean,
      p_sheet      in  varchar2,
      p_entity     in  varchar2,
      p_row_id     in  number,
      p_key        in  varchar2,
      p_col        in  varchar2,
      p_had_err    in out boolean
    ) return varchar2 is
      l_v varchar2(30) := upper(trim(p_cell));
    begin
      if l_v is null then
        return p_cur;
      elsif l_v = '#CLEAR#' then
        if p_allow_null then
          return null;
        else
          log_delta(l_import_id, p_project_id, p_sheet, p_entity, p_row_id, p_key, p_col, p_cur, p_cell || ' (cannot clear mandatory Y/N)', 'ERROR', 'N');
          p_had_err := true;
          return p_cur;
        end if;
      elsif l_v in ('N', 'NO', 'FALSE', '0') or
            p_col = 'INCLUDE_YN' and (l_v like 'N %' or l_v like 'EXCL%') then
        return 'N';
      elsif l_v in ('Y', 'YES', 'TRUE', '1') or
            p_col = 'INCLUDE_YN' and l_v = 'INCLUDED' then
        return 'Y';
      else
        log_delta(l_import_id, p_project_id, p_sheet, p_entity, p_row_id, p_key, p_col, p_cur, 'Invalid Y/N value: ' || substr(p_cell, 1, 60), 'ERROR', 'N');
        p_had_err := true;
        return p_cur;
      end if;
    end resolve_yn_strict;

    function is_cust_excluded(p_stg_cust_id in number) return boolean is
      l_cnt pls_integer;
    begin
      if p_stg_cust_id is null then
        return false;
      end if;
      select count(*)
        into l_cnt
        from xxcr_stg_customers c
       where c.project_id = p_project_id
         and c.stg_cust_id = p_stg_cust_id
         and c.include_yn = 'N';
      return l_cnt > 0;
    end is_cust_excluded;

    function is_site_excluded(p_stg_site_id in number) return boolean is
      l_cnt pls_integer;
    begin
      if p_stg_site_id is null then
        return false;
      end if;
      select count(*)
        into l_cnt
        from xxcr_stg_sites s
        join xxcr_stg_customers c on c.stg_cust_id = s.stg_cust_id
       where s.project_id = p_project_id
         and s.stg_site_id = p_stg_site_id
         and (s.include_yn = 'N' or c.include_yn = 'N');
      return l_cnt > 0;
    end is_site_excluded;

    function is_site_use_excluded(p_stg_site_use_id in number) return boolean is
      l_cnt pls_integer;
    begin
      if p_stg_site_use_id is null then
        return false;
      end if;
      select count(*)
        into l_cnt
        from xxcr_stg_site_uses su
        join xxcr_stg_sites s on s.stg_site_id = su.stg_site_id
        join xxcr_stg_customers c on c.stg_cust_id = su.stg_cust_id
       where su.project_id = p_project_id
         and su.stg_site_use_id = p_stg_site_use_id
         and (su.include_yn = 'N' or s.include_yn = 'N' or c.include_yn = 'N');
      return l_cnt > 0;
    end is_site_use_excluded;

    function clamp_auto_excluded_child(
      p_eff_inc      in varchar2,
      p_cur_inc      in varchar2,
      p_auto_excl_by in varchar2,
      p_parent_excl  in boolean
    ) return varchar2 is
    begin
      if p_parent_excl and p_eff_inc = 'Y' and p_cur_inc = 'N' and p_auto_excl_by is not null then
        return 'N';
      end if;
      return p_eff_inc;
    end clamp_auto_excluded_child;

    procedure reopen_excluded_duplicate(
      p_entity_level in varchar2,
      p_stg_row_id   in number
    ) is
    begin
      update xxcr_duplicates
         set resolution_action = 'OPEN',
             merged_yn         = 'N',
             merged_at         = null,
             resolved_by       = null,
             resolved_at       = null,
             resolution_note   = substr(
               trim(resolution_note || case when resolution_note is not null then '; ' end || 'Re-included via Master Data Excel upload'),
               1, 500
             )
       where project_id = p_project_id
         and entity_level = p_entity_level
         and stg_row_id = p_stg_row_id
         and resolution_action = 'EXCLUDE_DUPLICATE';
    end reopen_excluded_duplicate;

  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_edit_data(p_project_id)) then
      raise_application_error(-20545, 'Data Steward or Rollout Administrator access on an active project is required to upload the Master Data Workbook.');
    end if;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    select * into l_proj from xxcr_projects where project_id = p_project_id for update;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    l_dup_was_fresh := l_proj.last_dup_scan_at is not null
                       and (l_proj.last_extract_at is null or l_proj.last_dup_scan_at >= l_proj.last_extract_at)
                       and (l_proj.last_xls_import_at is null or l_proj.last_dup_scan_at >= l_proj.last_xls_import_at);

    -- Fail-closed check of 0_Rollout_Summary!B1 (PROJECT_CODE) and B2 (SNAPSHOT_REVISION) on .xlsx uploads
    verify_master_xlsx_summary(
      p_proj              => l_proj,
      p_file_name         => p_file_name,
      p_file_blob         => p_file_blob,
      p_override_stale_yn => p_override_stale_yn
    );

    if p_existing_import_id is not null then
      l_import_id := p_existing_import_id;
    else
      l_import_id := create_import_header(
        p_project_id => p_project_id,
        p_file_name  => p_file_name,
        p_mime_type  => p_mime_type,
        p_file_blob  => p_file_blob
      );
    end if;

    p_import_id := l_import_id;

    select sheet_display_name, sheet_file_name, sheet_sequence
      bulk collect into l_sheets
      from table(apex_data_parser.get_xlsx_worksheets(p_content => p_file_blob))
     where upper(sheet_display_name) not like '0%SUMMARY%'
       and upper(sheet_display_name) not like '8%VALIDATION%RULE%'
       and upper(sheet_display_name) not like '9%LOV%'
     order by sheet_sequence;

    -- Iterate through worksheets in dependency order (Customers -> Sites -> Site Uses -> Contacts -> Child Tabs)
    for si in 1 .. l_sheets.count loop
      if g_active_bg_job_type is not null then
        set_bg_progress(
          p_project_id,
          g_active_bg_job_type,
          'Parsing worksheet ' || si || ' of ' || l_sheets.count || ' (' || l_sheets(si).sheet_display_name || ')...'
        );
      end if;
      declare
        r_sheet         r_sheet_rec := l_sheets(si);
        l_hdrs          t_col_arr;
        l_map           t_hdr_map;
        l_seen_ids      t_seen_id_map;
        l_detected_mode varchar2(30);
        l_mode          varchar2(30);
        l_req_sheet     varchar2(30) := upper(nvl(trim(p_target_sheet), 'AUTO'));
      begin
        begin
          for r_h in (
            select col001, col002, col003, col004, col005, col006, col007, col008, col009, col010,
                   col011, col012, col013, col014, col015, col016, col017, col018, col019, col020,
                   col021, col022, col023, col024, col025, col026, col027, col028, col029, col030,
                   col031, col032, col033, col034, col035, col036, col037, col038, col039, col040,
                   col041, col042, col043, col044, col045, col046, col047, col048, col049, col050,
                   col051, col052, col053, col054, col055, col056, col057, col058, col059, col060
              from table(apex_data_parser.parse(
                     p_content         => p_file_blob,
                     p_file_name       => p_file_name,
                     p_xlsx_sheet_name => r_sheet.sheet_file_name,
                     p_max_rows        => 1
                   ))
          ) loop
            l_hdrs := t_col_arr(
              r_h.col001, r_h.col002, r_h.col003, r_h.col004, r_h.col005,
              r_h.col006, r_h.col007, r_h.col008, r_h.col009, r_h.col010,
              r_h.col011, r_h.col012, r_h.col013, r_h.col014, r_h.col015,
              r_h.col016, r_h.col017, r_h.col018, r_h.col019, r_h.col020,
              r_h.col021, r_h.col022, r_h.col023, r_h.col024, r_h.col025,
              r_h.col026, r_h.col027, r_h.col028, r_h.col029, r_h.col030,
              r_h.col031, r_h.col032, r_h.col033, r_h.col034, r_h.col035,
              r_h.col036, r_h.col037, r_h.col038, r_h.col039, r_h.col040,
              r_h.col041, r_h.col042, r_h.col043, r_h.col044, r_h.col045,
              r_h.col046, r_h.col047, r_h.col048, r_h.col049, r_h.col050,
              r_h.col051, r_h.col052, r_h.col053, r_h.col054, r_h.col055,
              r_h.col056, r_h.col057, r_h.col058, r_h.col059, r_h.col060
            );
            for idx in 1 .. 60 loop
              if norm_hdr(l_hdrs(idx)) is not null and not l_map.exists(norm_hdr(l_hdrs(idx))) then
                l_map(norm_hdr(l_hdrs(idx))) := idx;
              end if;
            end loop;
          end loop;
        exception
          when others then
            if sqlcode = -20987 and lower(sqlerrm) like '%no data found in worksheet%' then
              null;
            else
              raise;
            end if;
        end;

        -- Skip XLSX tabs with no header row before detecting a mode by sheet name.
        if l_hdrs is null and r_sheet.sheet_file_name is not null then
          continue;
        end if;

        if l_map.exists('STG_PROF_AMT_ID') or upper(r_sheet.sheet_display_name) like '%MULTI%CURR%' then
          l_detected_mode := 'MULTI_CURR';
        elsif l_map.exists('STG_RELATE_ID') or upper(r_sheet.sheet_display_name) like '%RELAT%' then
          l_detected_mode := 'ACCT_RELATES';
        elsif l_map.exists('STG_PMT_ID') or upper(r_sheet.sheet_display_name) like '%PAYMENT%' then
          l_detected_mode := 'PAYMENT_INSTR';
        elsif l_map.exists('STG_SITE_USE_ID') or upper(r_sheet.sheet_display_name) like '%SITE%USE%' then
          l_detected_mode := 'SITE_USES';
        elsif l_map.exists('STG_CONTACT_ID') or upper(r_sheet.sheet_display_name) like '%CONTACT%' then
          l_detected_mode := 'CONTACTS';
        elsif (l_map.exists('STG_SITE_ID') and not l_map.exists('STG_SITE_USE_ID') and not l_map.exists('STG_CONTACT_ID'))
           or upper(r_sheet.sheet_display_name) like '%ADDRESS%'
           or upper(r_sheet.sheet_display_name) like '2_SITES%' then
          l_detected_mode := 'SITES';
        elsif l_map.exists('STG_CUST_ID') or upper(r_sheet.sheet_display_name) like '%CUST%' then
          l_detected_mode := 'CUSTOMERS';
        else
          l_detected_mode := null;
        end if;

        if l_req_sheet in ('AUTO', 'ALL') then
          l_mode := l_detected_mode;
        elsif l_detected_mode = l_req_sheet then
          l_mode := l_detected_mode;
        else
          l_mode := null;
        end if;

        if l_mode is not null then
          l_recognized_sheets := l_recognized_sheets + 1;
          begin
            for r_data in (
              select line_number,
                     col001, col002, col003, col004, col005, col006, col007, col008, col009, col010,
                     col011, col012, col013, col014, col015, col016, col017, col018, col019, col020,
                     col021, col022, col023, col024, col025, col026, col027, col028, col029, col030,
                     col031, col032, col033, col034, col035, col036, col037, col038, col039, col040,
                     col041, col042, col043, col044, col045, col046, col047, col048, col049, col050,
                     col051, col052, col053, col054, col055, col056, col057, col058, col059, col060
                from table(apex_data_parser.parse(
                       p_content         => p_file_blob,
                       p_file_name       => p_file_name,
                       p_xlsx_sheet_name => r_sheet.sheet_file_name,
                       p_skip_rows       => 1
                     ))
            ) loop
              begin
                savepoint xxcr_xls_row_sp;
                declare
                  l_cols t_col_arr := t_col_arr(
                    r_data.col001, r_data.col002, r_data.col003, r_data.col004, r_data.col005,
                    r_data.col006, r_data.col007, r_data.col008, r_data.col009, r_data.col010,
                    r_data.col011, r_data.col012, r_data.col013, r_data.col014, r_data.col015,
                    r_data.col016, r_data.col017, r_data.col018, r_data.col019, r_data.col020,
                    r_data.col021, r_data.col022, r_data.col023, r_data.col024, r_data.col025,
                    r_data.col026, r_data.col027, r_data.col028, r_data.col029, r_data.col030,
                    r_data.col031, r_data.col032, r_data.col033, r_data.col034, r_data.col035,
                    r_data.col036, r_data.col037, r_data.col038, r_data.col039, r_data.col040,
                    r_data.col041, r_data.col042, r_data.col043, r_data.col044, r_data.col045,
                    r_data.col046, r_data.col047, r_data.col048, r_data.col049, r_data.col050,
                    r_data.col051, r_data.col052, r_data.col053, r_data.col054, r_data.col055,
                    r_data.col056, r_data.col057, r_data.col058, r_data.col059, r_data.col060
                  );
                  l_has_any boolean := false;
                begin
                  for k in 1 .. 55 loop
                    if trim(l_cols(k)) is not null then
                      l_has_any := true;
                      exit;
                    end if;
                  end loop;
                  continue when not l_has_any;

                  if l_mode = 'CUSTOMERS' then
                    declare
                      l_id        number := to_number(get_cell(l_cols, l_map, 'STG_CUST_ID') default null on conversion error);
                      l_inc_r     varchar2(4000) := get_cell(l_cols, l_map, 'INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_acct_raw  varchar2(4000) := get_cell(l_cols, l_map, 'TARGET_ACCT', 'TGT_ACCOUNT_NUMBER', 'ACCOUNT_NUMBER');
                      l_notes_raw varchar2(4000) := get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_found     boolean := false;
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Cust ID in Column A on row ' || r_data.line_number || '.', 'ERROR', 'N');
                        continue;
                      else
                        for r_cur in (
                          select * from xxcr_stg_customers
                           where project_id = p_project_id
                             and stg_cust_id = l_id
                           fetch first 1 row only
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_cust_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER',
                                      r_cur.stg_cust_id, r_cur.tgt_account_number, 'STG_ROW_ID', null,
                                      'Duplicate customer row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_cust_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_cust_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc  varchar2(1);
                            l_eff_act  varchar2(30);
                            l_notes    varchar2(1000);
                            l_cell_err boolean := false;
                            l_val_err  varchar2(1000);

                            procedure check_read_only(
                              p_column in varchar2,
                              p_cell in varchar2,
                              p_current in varchar2,
                              p_ignore_case in boolean default false
                            ) is
                            begin
                              if p_cell is not null and is_diff(p_current, resolve_cell(p_cell, p_current), p_ignore_case) then
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER',
                                          r_cur.stg_cust_id, r_cur.tgt_account_number, p_column, p_current,
                                          'D-01 EXTEND_OU does not mutate shared accounts. Tab 1 accepts only Include and User Notes edits.',
                                          'ERROR', 'N');
                                l_cell_err := true;
                              end if;
                            end check_read_only;
                          begin
                            l_eff_inc := resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id, r_cur.tgt_account_number, 'INCLUDE_YN', l_cell_err);
                            l_notes   := resolve_cell(l_notes_raw, r_cur.user_notes);

                            declare
                              l_act_cell varchar2(4000) := trim(get_cell(l_cols, l_map, 'ACTION', 'ACTION_CODE'));
                            begin
                              if l_act_cell is not null
                                 and (upper(l_act_cell) not in ('EXTEND_OU', 'SKIP')
                                      or (r_cur.include_yn = 'Y' and l_eff_inc = 'Y' and upper(l_act_cell) = 'SKIP')) then
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER',
                                          r_cur.stg_cust_id, r_cur.tgt_account_number, 'ACTION_CODE', r_cur.action_code,
                                          case
                                            when upper(l_act_cell) = 'SKIP' then
                                              'To exclude a customer, set Include (Y/N) = N rather than editing Action to SKIP.'
                                            else
                                              'D-01 EXTEND_OU does not mutate shared accounts or create NEW_ACCT. Action must remain EXTEND_OU / SKIP.'
                                          end,
                                          'ERROR', 'N');
                                l_cell_err := true;
                              end if;
                            end;
                            check_read_only('TGT_ACCOUNT_NUMBER', l_acct_raw, r_cur.tgt_account_number);
                            check_read_only('TGT_PARTY_NAME', get_cell(l_cols, l_map, 'TARGET_PARTY_NAME', 'TGT_PARTY_NAME', 'PARTY_NAME'), r_cur.tgt_party_name);
                            check_read_only('TGT_ACCOUNT_NAME', get_cell(l_cols, l_map, 'TARGET_ACCOUNT_NAME', 'TGT_ACCOUNT_NAME', 'ACCOUNT_NAME'), r_cur.tgt_account_name);
                            check_read_only('TGT_TAX_REFERENCE', get_cell(l_cols, l_map, 'TAX_REFERENCE', 'TGT_TAX_REFERENCE'), r_cur.tgt_tax_reference);
                            check_read_only('SRC_JGZZ_FISCAL_CODE', get_cell(l_cols, l_map, 'JGZZ_FISCAL_CODE', 'SRC_JGZZ_FISCAL_CODE', 'TGT_JGZZ_FISCAL_CODE'), r_cur.src_jgzz_fiscal_code);
                            check_read_only('GSA_INDICATOR_FLAG', get_cell(l_cols, l_map, 'GSA_INDICATOR_FLAG', 'TGT_GSA_INDICATOR_FLAG', 'GSA_INDICATOR'), null, true);
                            check_read_only('TGT_CUSTOMER_CLASS_CODE', get_cell(l_cols, l_map, 'CUSTOMER_CLASS', 'TGT_CUSTOMER_CLASS_CODE'), r_cur.tgt_customer_class_code);
                            check_read_only('TGT_PROFILE_CLASS_NAME', get_cell(l_cols, l_map, 'PROFILE_CLASS', 'TGT_PROFILE_CLASS_NAME'), r_cur.tgt_profile_class_name);
                            check_read_only('TGT_COLLECTOR_NAME', get_cell(l_cols, l_map, 'COLLECTOR', 'TGT_COLLECTOR_NAME'), r_cur.tgt_collector_name);
                            check_read_only('TGT_PAYMENT_TERM_NAME', get_cell(l_cols, l_map, 'PAYMENT_TERM', 'TGT_PAYMENT_TERM_NAME'), r_cur.tgt_payment_term_name);
                            check_read_only('TGT_CREDIT_CURRENCY', get_cell(l_cols, l_map, 'CREDIT_CURRENCY', 'TGT_CREDIT_CURRENCY'), r_cur.tgt_credit_currency, true);
                            check_inline_credit_limit(get_cell(l_cols, l_map, 'OVERALL_CREDIT_LIMIT', 'TGT_OVERALL_CREDIT_LIMIT'),
                              r_cur.tgt_overall_credit_limit, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id,
                              r_cur.tgt_account_number, 'TGT_OVERALL_CREDIT_LIMIT', l_cell_err);
                            check_inline_credit_limit(get_cell(l_cols, l_map, 'ORDER_CREDIT_LIMIT', 'TGT_TRX_CREDIT_LIMIT'),
                              r_cur.tgt_trx_credit_limit, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id,
                              r_cur.tgt_account_number, 'TGT_TRX_CREDIT_LIMIT', l_cell_err);

                            if not l_cell_err and (is_diff(r_cur.include_yn, l_eff_inc) or is_diff(r_cur.user_notes, l_notes)) then
                              l_eff_act := case
                                             when l_eff_inc = 'N' then 'SKIP'
                                             when r_cur.action_code = 'SKIP' then 'EXTEND_OU'
                                             else r_cur.action_code
                                           end;
                              l_val_err := validate_cust_row(
                                p_include_yn         => l_eff_inc,
                                p_action_code        => l_eff_act,
                                p_tgt_party_name     => r_cur.tgt_party_name,
                                p_tgt_account_number => r_cur.tgt_account_number,
                                p_cust_class         => r_cur.tgt_customer_class_code,
                                p_profile_class      => r_cur.tgt_profile_class_name,
                                p_collector          => r_cur.tgt_collector_name,
                                p_payment_term       => r_cur.tgt_payment_term_name,
                                p_credit_curr        => r_cur.tgt_credit_currency,
                                p_overall_limit      => to_char(r_cur.tgt_overall_credit_limit),
                                p_trx_limit          => to_char(r_cur.tgt_trx_credit_limit),
                                p_project_id         => p_project_id
                              );
                              if l_val_err is not null then
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id, r_cur.tgt_account_number, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id, r_cur.tgt_account_number, 'INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id, r_cur.tgt_account_number, 'ACTION_CODE', r_cur.action_code, l_eff_act);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', r_cur.stg_cust_id, r_cur.tgt_account_number, 'USER_NOTES', r_cur.user_notes, l_notes);

                                update xxcr_stg_customers
                                   set include_yn      = l_eff_inc,
                                       excluded_reason = case
                                                           when l_eff_inc <> r_cur.include_yn then
                                                             case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                           else excluded_reason
                                                         end,
                                       action_code     = l_eff_act,
                                       user_notes      = l_notes,
                                       updated_at      = systimestamp
                                 where stg_cust_id = r_cur.stg_cust_id;

                                if r_cur.include_yn = 'N' and r_cur.excluded_reason = 'DUPLICATE' and l_eff_inc = 'Y' then
                                  reopen_excluded_duplicate('CUSTOMER', r_cur.stg_cust_id);
                                end if;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CUSTOMER', l_id,
                                    to_char(l_id),
                                    'STG_ROW_ID', null, 'Customer row not found in active project (update-only upload).', 'ERROR', 'N');
                        end if;
                      end if;
                    end;

                  elsif l_mode = 'SITES' then
                    declare
                      l_id        number        := to_number(get_cell(l_cols, l_map, 'STG_SITE_ID') default null on conversion error);
                      l_inc_r     varchar2(4000):= get_cell(l_cols, l_map, 'SITE_INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_ctry_r    varchar2(4000):= get_cell(l_cols, l_map, 'COUNTRY', 'TGT_COUNTRY');
                      l_addr1_r   varchar2(4000):= get_cell(l_cols, l_map, 'ADDRESS_1', 'TGT_ADDRESS1');
                      l_addr2_r   varchar2(4000):= get_cell(l_cols, l_map, 'ADDRESS_2', 'TGT_ADDRESS2');
                      l_city_r    varchar2(4000):= get_cell(l_cols, l_map, 'CITY', 'TGT_CITY');
                      l_state_r   varchar2(4000):= get_cell(l_cols, l_map, 'STATE', 'TGT_STATE');
                      l_postal_r  varchar2(4000):= get_cell(l_cols, l_map, 'POSTAL_CODE', 'TGT_POSTAL_CODE');
                      l_cat_r     varchar2(4000):= get_cell(l_cols, l_map, 'CUSTOMER_CATEGORY', 'TGT_CUSTOMER_CATEGORY');
                      l_scurr_r   varchar2(4000):= get_cell(l_cols, l_map, 'SALES_CURRENCY_DFF', 'TGT_SALES_CURRENCY');
                      l_rps_r     varchar2(4000):= get_cell(l_cols, l_map, 'DENIED_PARTY_HOLD_DFF', 'TGT_RPS_HOLD_FLAG');
                      l_3rd_r     varchar2(4000):= get_cell(l_cols, l_map, '3RD_PARTY_CUST_NAME_DFF', 'TGT_THIRD_PARTY_NAME');
                      l_notes_r   varchar2(4000):= get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_ctry      varchar2(60);
                      l_addr1     varchar2(240);
                      l_addr2     varchar2(240);
                      l_city      varchar2(60);
                      l_state     varchar2(60);
                      l_postal    varchar2(60);
                      l_cat       varchar2(30);
                      l_scurr     varchar2(15);
                      l_rps       varchar2(30);
                      l_3rd_nm    varchar2(150);
                      l_notes     varchar2(1000);
                      l_found     boolean := false;
                      l_cell_err  boolean := false;
                      l_val_err   varchar2(1000);
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Site ID in Column A on row ' || r_data.line_number || '.', 'ERROR', 'N');
                        continue;
                      else
                        for r_cur in (
                          select * from xxcr_stg_sites
                           where project_id = p_project_id
                             and stg_site_id = l_id
                           fetch first 1 row only
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_site_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE',
                                      r_cur.stg_site_id, r_cur.site_ref_code, 'STG_ROW_ID', null,
                                      'Duplicate site row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_site_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_site_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc     varchar2(1);
                            l_row_changed boolean;
                          begin
                            l_eff_inc := clamp_auto_excluded_child(
                              resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'INCLUDE_YN', l_cell_err),
                              r_cur.include_yn,
                              r_cur.auto_excluded_by,
                              is_cust_excluded(r_cur.stg_cust_id)
                            );
                            l_ctry    := resolve_cell(l_ctry_r,   r_cur.tgt_country);
                            l_addr1   := resolve_cell(l_addr1_r,  r_cur.tgt_address1);
                            l_addr2   := resolve_cell(l_addr2_r,  r_cur.tgt_address2);
                            l_city    := resolve_cell(l_city_r,   r_cur.tgt_city);
                            l_state   := resolve_cell(l_state_r,  r_cur.tgt_state);
                            l_postal  := resolve_cell(l_postal_r, r_cur.tgt_postal_code);
                            l_cat     := resolve_cell(l_cat_r,    r_cur.tgt_customer_category);
                            l_scurr   := resolve_cell(l_scurr_r,  r_cur.tgt_sales_currency);
                            l_rps     := resolve_yn_strict(l_rps_r, r_cur.tgt_rps_hold_flag, true, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_RPS_HOLD_FLAG', l_cell_err);
                            l_3rd_nm  := resolve_cell(l_3rd_r,    r_cur.tgt_third_party_name);
                            l_notes   := resolve_cell(l_notes_r,  r_cur.user_notes);

                            l_row_changed :=
                                 is_diff(r_cur.include_yn, l_eff_inc)
                              or is_diff(r_cur.tgt_country, l_ctry, true)
                              or is_diff(r_cur.tgt_address1, l_addr1)
                              or is_diff(r_cur.tgt_address2, l_addr2)
                              or is_diff(r_cur.tgt_city, l_city)
                              or is_diff(r_cur.tgt_state, l_state)
                              or is_diff(r_cur.tgt_postal_code, l_postal)
                              or is_diff(r_cur.tgt_customer_category, l_cat)
                              or is_diff(r_cur.tgt_sales_currency, l_scurr, true)
                              or is_diff(r_cur.tgt_rps_hold_flag, l_rps, true)
                              or is_diff(r_cur.tgt_third_party_name, l_3rd_nm)
                              or is_diff(r_cur.user_notes, l_notes);

                            if l_row_changed and not l_cell_err then
                              l_val_err := validate_site_row(
                                p_include_yn  => l_eff_inc,
                                p_country     => l_ctry,
                                p_address1    => l_addr1,
                                p_city        => l_city,
                                p_postal_code => l_postal,
                                p_sales_curr  => l_scurr,
                                p_rps_hold    => l_rps,
                                p_project_id  => p_project_id
                              );
                              if l_val_err is not null then
                                rollback to xxcr_xls_row_sp;
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_COUNTRY', r_cur.tgt_country, l_ctry);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_ADDRESS1', r_cur.tgt_address1, l_addr1);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_ADDRESS2', r_cur.tgt_address2, l_addr2);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_CITY', r_cur.tgt_city, l_city);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_STATE', r_cur.tgt_state, l_state);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_POSTAL_CODE', r_cur.tgt_postal_code, l_postal);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_CUSTOMER_CATEGORY', r_cur.tgt_customer_category, l_cat);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_SALES_CURRENCY', r_cur.tgt_sales_currency, l_scurr);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_RPS_HOLD_FLAG', r_cur.tgt_rps_hold_flag, l_rps);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'TGT_THIRD_PARTY_NAME', r_cur.tgt_third_party_name, l_3rd_nm);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', r_cur.stg_site_id, r_cur.site_ref_code, 'USER_NOTES', r_cur.user_notes, l_notes);

                                update xxcr_stg_sites
                                   set include_yn            = l_eff_inc,
                                       excluded_reason       = case
                                                                 when l_eff_inc <> r_cur.include_yn then
                                                                   case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                                 else excluded_reason
                                                               end,
                                       auto_excluded_by      = case
                                                                 when l_eff_inc <> r_cur.include_yn then null
                                                                 else auto_excluded_by
                                                               end,
                                       tgt_country           = l_ctry,
                                       tgt_address1          = l_addr1,
                                       tgt_address2          = l_addr2,
                                       tgt_city              = l_city,
                                       tgt_state             = l_state,
                                       tgt_postal_code       = l_postal,
                                       tgt_customer_category = l_cat,
                                       tgt_sales_currency    = l_scurr,
                                       tgt_rps_hold_flag     = l_rps,
                                       tgt_third_party_name  = l_3rd_nm,
                                       user_notes            = l_notes,
                                       updated_at            = systimestamp
                                 where stg_site_id = r_cur.stg_site_id;

                                if r_cur.include_yn = 'N' and r_cur.excluded_reason = 'DUPLICATE' and l_eff_inc = 'Y' then
                                  reopen_excluded_duplicate('ADDRESS_SITE', r_cur.stg_site_id);
                                end if;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE', l_id,
                                    to_char(l_id),
                                    'STG_ROW_ID', null, 'Site row not found in active project (update-only upload).', 'ERROR', 'N');
                        end if;
                      end if;
                    end;

                  elsif l_mode = 'SITE_USES' then
                    declare
                      l_id         number        := to_number(get_cell(l_cols, l_map, 'STG_SITE_USE_ID') default null on conversion error);
                      l_inc_r      varchar2(4000):= get_cell(l_cols, l_map, 'SITE_USE_INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_loc_r      varchar2(4000):= get_cell(l_cols, l_map, 'LOCATION_CODE', 'TGT_LOCATION_CODE');
                      l_prim_r     varchar2(4000):= get_cell(l_cols, l_map, 'PRIMARY', 'TGT_PRIMARY_FLAG');
                      l_bt_loc_r   varchar2(4000):= get_cell(l_cols, l_map, 'BILL_TO_LOCATION', 'TGT_BILL_TO_LOCATION_CODE');
                      l_prof_cls_r varchar2(4000):= get_cell(l_cols, l_map, 'PROFILE_CLASS', 'TGT_PROFILE_CLASS_NAME');
                      l_coll_r     varchar2(4000):= get_cell(l_cols, l_map, 'COLLECTOR', 'TGT_COLLECTOR_NAME');
                      l_pay_term_r varchar2(4000):= get_cell(l_cols, l_map, 'PAYMENT_TERM', 'TGT_PAYMENT_TERM_NAME');
                      l_curr_r     varchar2(4000):= get_cell(l_cols, l_map, 'CREDIT_CURRENCY', 'TGT_CREDIT_CURRENCY');
                      l_cred_str   varchar2(200) := get_cell(l_cols, l_map, 'OVERALL_CREDIT_LIMIT', 'TGT_OVERALL_CREDIT_LIMIT');
                      l_trx_str    varchar2(200) := get_cell(l_cols, l_map, 'ORDER_CREDIT_LIMIT', 'TGT_TRX_CREDIT_LIMIT');
                      l_srep_r     varchar2(4000):= get_cell(l_cols, l_map, 'SALESPERSON', 'TGT_SALESREP_NAME');
                      l_ord_type_r varchar2(4000):= get_cell(l_cols, l_map, 'ORDER_TYPE', 'TGT_ORDER_TYPE_NAME');
                      l_plist_r    varchar2(4000):= get_cell(l_cols, l_map, 'PRICE_LIST', 'TGT_PRICE_LIST_NAME');
                      l_whse_r     varchar2(4000):= get_cell(l_cols, l_map, 'WAREHOUSE', 'TGT_WAREHOUSE_CODE');
                      l_tax_r      varchar2(4000):= get_cell(l_cols, l_map, 'TAX_CODE', 'TGT_TAX_CODE', 'TAX_CLASSIFICATION');
                      l_tax_ref_r  varchar2(4000):= get_cell(l_cols, l_map, 'SITE_TAX_REGISTRATION', 'SITE_TAX_REF_ABN', 'TGT_TAX_REFERENCE');
                      l_genie_r    varchar2(4000):= get_cell(l_cols, l_map, 'AWP_GENIE_REP_DFF', 'TGT_AWP_GENIE_REP');
                      l_ship_via_r varchar2(4000):= get_cell(l_cols, l_map, 'SHIP_VIA_CARRIER', 'TGT_SHIP_VIA');
                      l_snd_stmt_r varchar2(4000):= get_cell(l_cols, l_map, 'SEND_STMTS', 'TGT_SEND_STATEMENTS', 'STATEMENTS_YN');
                      l_stmt_cyc_r varchar2(4000):= get_cell(l_cols, l_map, 'STMT_CYCLE', 'TGT_STATEMENT_CYCLE_NAME');
                      l_disc_trm_r varchar2(4000):= get_cell(l_cols, l_map, 'DISCOUNT_TERMS', 'TGT_DISCOUNT_TERMS');
                      l_acash_r    varchar2(4000):= get_cell(l_cols, l_map, 'AUTOCASH_RULE', 'TGT_AUTOCASH_RULE_NAME');
                      l_grule_r    varchar2(4000):= get_cell(l_cols, l_map, 'GROUPING_RULE', 'TGT_GROUPING_RULE_NAME');
                      l_gl_rec_r   varchar2(4000):= get_cell(l_cols, l_map, 'RECEIVABLE_GL_ACCOUNT', 'TGT_GL_REC_CONCAT');
                      l_gl_rev_r   varchar2(4000):= get_cell(l_cols, l_map, 'REVENUE_GL_ACCOUNT', 'TGT_GL_REV_CONCAT');
                      l_gl_tax_r   varchar2(4000):= get_cell(l_cols, l_map, 'TAX_GL_ACCOUNT', 'TGT_GL_TAX_CONCAT');
                      l_gl_frt_r   varchar2(4000):= get_cell(l_cols, l_map, 'FREIGHT_GL_ACCOUNT', 'TGT_GL_FREIGHT_CONCAT');
                      l_notes_r    varchar2(4000):= get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_freight_r  varchar2(4000):= get_cell(l_cols, l_map, 'FREIGHT_TERM', 'TGT_FREIGHT_TERM');
                      l_fob_r      varchar2(4000):= get_cell(l_cols, l_map, 'FOB_POINT', 'TGT_FOB_POINT');
                      l_cred_chk_r varchar2(4000):= get_cell(l_cols, l_map, 'CREDIT_CHECK_Y_N', 'TGT_CREDIT_CHECKING', 'CREDIT_CHECKING');
                      l_hold_r     varchar2(4000):= get_cell(l_cols, l_map, 'CREDIT_HOLD', 'TGT_CREDIT_HOLD');
                      l_dunning_r  varchar2(4000):= get_cell(l_cols, l_map, 'DUNNING_LETTERS_Y_N', 'TGT_DUNNING_LETTERS', 'DUNNING_LETTERS_YN');
                      l_loc_cd     varchar2(40);
                      l_prim       varchar2(1);
                      l_bt_loc     varchar2(40);
                      l_prof_cls   varchar2(60);
                      l_coll       varchar2(100);
                      l_pay_term   varchar2(60);
                      l_srep       varchar2(240);
                      l_ord_type   varchar2(100);
                      l_plist      varchar2(240);
                      l_whse       varchar2(10);
                      l_tax        varchar2(50);
                      l_tax_ref    varchar2(60);
                      l_genie_rep  varchar2(150);
                      l_ship_via   varchar2(30);
                      l_snd_stmt   varchar2(1);
                      l_stmt_cyc   varchar2(60);
                      l_disc_trm   varchar2(1);
                      l_acash      varchar2(60);
                      l_grule      varchar2(60);
                      l_gl_rec     varchar2(240);
                      l_gl_rev     varchar2(240);
                      l_gl_tax     varchar2(240);
                      l_gl_frt     varchar2(240);
                      l_notes      varchar2(1000);
                      l_freight_term    xxcr_stg_site_uses.tgt_freight_term%type;
                      l_fob_point       xxcr_stg_site_uses.tgt_fob_point%type;
                      l_credit_checking xxcr_stg_site_uses.tgt_credit_checking%type;
                      l_credit_hold     xxcr_stg_site_uses.tgt_credit_hold%type;
                      l_dunning_letters xxcr_stg_site_uses.tgt_dunning_letters%type;
                      l_found      boolean := false;
                      l_cell_err   boolean := false;
                      l_val_err    varchar2(1000);
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Site Use ID in Column A on row ' || r_data.line_number || '.', 'ERROR', 'N');
                        continue;
                      else
                        for r_cur in (
                          select * from xxcr_stg_site_uses
                           where project_id = p_project_id
                             and stg_site_use_id = l_id
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_site_use_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE',
                                      r_cur.stg_site_use_id, r_cur.site_ref_code || ':' || r_cur.tgt_site_use_code, 'STG_ROW_ID', null,
                                      'Duplicate site use row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_site_use_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_site_use_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc     varchar2(1);
                            l_key         varchar2(120) := r_cur.site_ref_code || ':' || r_cur.tgt_site_use_code;
                            l_row_changed boolean;

                            procedure log_change(p_col in varchar2, p_old in varchar2, p_new in varchar2) is
                            begin
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE',
                                        r_cur.stg_site_use_id, l_key, p_col, p_old, p_new);
                            end log_change;

                            function resolve_credit_flag(
                              p_cell in varchar2,
                              p_current in varchar2,
                              p_column in varchar2,
                              p_label in varchar2
                            ) return varchar2 is
                            begin
                              if nvl(r_cur.tgt_site_use_code, '~') <> 'BILL_TO' and
                                 p_cell is not null and upper(p_cell) <> '#CLEAR#' and
                                 is_diff(p_current, p_cell, true) then
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE',
                                          r_cur.stg_site_use_id, l_key, p_column, p_current,
                                          p_label || ' applies only to BILL_TO site uses. Leave it blank on other rows.', 'ERROR', 'N');
                                l_cell_err := true;
                                return p_current;
                              end if;
                              return resolve_yn_strict(p_cell, p_current, true, r_sheet.sheet_display_name, 'SITE_USE',
                                                       r_cur.stg_site_use_id, l_key, p_column, l_cell_err);
                            end resolve_credit_flag;
                          begin
                            l_eff_inc   := clamp_auto_excluded_child(
                              resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key, 'INCLUDE_YN', l_cell_err),
                              r_cur.include_yn,
                              r_cur.auto_excluded_by,
                              is_site_excluded(r_cur.stg_site_id)
                            );
                            l_loc_cd    := resolve_site_use_cell(l_loc_r,      r_cur.tgt_location_code);
                            l_prim      := resolve_yn_strict(l_prim_r, r_cur.tgt_primary_flag, false, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key, 'TGT_PRIMARY_FLAG', l_cell_err);
                            l_bt_loc    := resolve_site_use_cell(l_bt_loc_r,   r_cur.tgt_bill_to_location_code);
                            l_prof_cls  := resolve_site_use_cell(l_prof_cls_r, r_cur.tgt_profile_class_name);
                            l_coll      := resolve_site_use_cell(l_coll_r,     r_cur.tgt_collector_name);
                            l_pay_term  := resolve_site_use_cell(l_pay_term_r, r_cur.tgt_payment_term_name);
                            check_inline_credit_limit(l_cred_str, r_cur.tgt_overall_credit_limit,
                              r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key,
                              'TGT_OVERALL_CREDIT_LIMIT', l_cell_err);
                            check_inline_credit_limit(l_trx_str, r_cur.tgt_trx_credit_limit,
                              r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key,
                              'TGT_TRX_CREDIT_LIMIT', l_cell_err);
                            if nvl(upper(resolve_cell(l_curr_r, r_cur.tgt_credit_currency)), '~')
                               <> nvl(upper(r_cur.tgt_credit_currency), '~') then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key,
                                        'TGT_CREDIT_CURRENCY', r_cur.tgt_credit_currency,
                                        'Inline credit currency is read-only; edit credit currency on sheet 5_Multi_Curr_Credit.', 'ERROR', 'N');
                              l_cell_err := true;
                            end if;
                            l_srep      := resolve_site_use_cell(l_srep_r,     r_cur.tgt_salesrep_name);
                            l_ord_type  := resolve_site_use_cell(l_ord_type_r, r_cur.tgt_order_type_name);
                            l_plist     := resolve_site_use_cell(l_plist_r,    r_cur.tgt_price_list_name);
                            l_whse      := resolve_site_use_cell(l_whse_r,     r_cur.tgt_warehouse_code, true);
                            l_tax       := resolve_site_use_cell(l_tax_r,      r_cur.tgt_tax_code);
                            l_tax_ref   := resolve_site_use_cell(l_tax_ref_r,  r_cur.tgt_tax_reference);
                            l_genie_rep := resolve_site_use_cell(l_genie_r,    r_cur.tgt_awp_genie_rep);
                            l_ship_via  := resolve_site_use_cell(l_ship_via_r, r_cur.tgt_ship_via);
                            l_snd_stmt  := resolve_yn_strict(l_snd_stmt_r, r_cur.tgt_send_statements, true, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key, 'TGT_SEND_STATEMENTS', l_cell_err);
                            l_stmt_cyc  := resolve_site_use_cell(l_stmt_cyc_r, r_cur.tgt_statement_cycle_name);
                            l_disc_trm  := resolve_yn_strict(l_disc_trm_r, r_cur.tgt_discount_terms, true, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key, 'TGT_DISCOUNT_TERMS', l_cell_err);
                            l_acash     := resolve_site_use_cell(l_acash_r,    r_cur.tgt_autocash_rule_name);
                            l_grule     := resolve_site_use_cell(l_grule_r,    r_cur.tgt_grouping_rule_name);
                            l_gl_rec    := resolve_site_use_cell(l_gl_rec_r, r_cur.tgt_gl_rec_concat, true);
                            l_gl_rev    := resolve_site_use_cell(l_gl_rev_r, r_cur.tgt_gl_rev_concat, true);
                            l_gl_tax    := resolve_site_use_cell(l_gl_tax_r, r_cur.tgt_gl_tax_concat, true);
                            l_gl_frt    := resolve_site_use_cell(l_gl_frt_r, r_cur.tgt_gl_freight_concat, true);
                            l_notes     := resolve_site_use_cell(l_notes_r,    r_cur.user_notes);

                            l_freight_term := resolve_site_use_cell(l_freight_r, r_cur.tgt_freight_term);
                            l_fob_point := resolve_site_use_cell(l_fob_r, r_cur.tgt_fob_point);
                            l_credit_checking := resolve_credit_flag(l_cred_chk_r, r_cur.tgt_credit_checking, 'TGT_CREDIT_CHECKING', 'Credit Check (Y/N)');
                            l_credit_hold := resolve_credit_flag(l_hold_r, r_cur.tgt_credit_hold, 'TGT_CREDIT_HOLD', 'Credit Hold');
                            l_dunning_letters := resolve_yn_strict(l_dunning_r, r_cur.tgt_dunning_letters, true, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key, 'TGT_DUNNING_LETTERS', l_cell_err);

                            if not is_diff(r_cur.tgt_primary_flag, l_prim, true) then
                              l_prim := r_cur.tgt_primary_flag;
                            end if;
                            if not is_diff(r_cur.tgt_credit_checking, l_credit_checking, true) then
                              l_credit_checking := r_cur.tgt_credit_checking;
                            end if;
                            if not is_diff(r_cur.tgt_credit_hold, l_credit_hold, true) then
                              l_credit_hold := r_cur.tgt_credit_hold;
                            end if;
                            if not is_diff(r_cur.tgt_dunning_letters, l_dunning_letters, true) then
                              l_dunning_letters := r_cur.tgt_dunning_letters;
                            end if;
                            if not is_diff(r_cur.tgt_send_statements, l_snd_stmt, true) then
                              l_snd_stmt := r_cur.tgt_send_statements;
                            end if;
                            if not is_diff(r_cur.tgt_discount_terms, l_disc_trm, true) then
                              l_disc_trm := r_cur.tgt_discount_terms;
                            end if;

                            l_row_changed :=
                                 is_diff(r_cur.include_yn, l_eff_inc)
                              or is_diff(r_cur.tgt_location_code, l_loc_cd)
                              or is_diff(r_cur.tgt_primary_flag, l_prim, true)
                              or is_diff(r_cur.tgt_bill_to_location_code, l_bt_loc)
                              or is_diff(r_cur.tgt_profile_class_name, l_prof_cls)
                              or is_diff(r_cur.tgt_collector_name, l_coll)
                              or is_diff(r_cur.tgt_payment_term_name, l_pay_term)
                              or is_diff(r_cur.tgt_salesrep_name, l_srep)
                              or is_diff(r_cur.tgt_order_type_name, l_ord_type)
                              or is_diff(r_cur.tgt_price_list_name, l_plist)
                              or is_diff(r_cur.tgt_warehouse_code, l_whse, true)
                              or is_diff(r_cur.tgt_tax_code, l_tax)
                              or is_diff(r_cur.tgt_tax_reference, l_tax_ref)
                              or is_diff(r_cur.tgt_awp_genie_rep, l_genie_rep)
                              or is_diff(r_cur.tgt_ship_via, l_ship_via)
                              or is_diff(r_cur.tgt_freight_term, l_freight_term)
                              or is_diff(r_cur.tgt_fob_point, l_fob_point)
                              or is_diff(r_cur.tgt_credit_checking, l_credit_checking, true)
                              or is_diff(r_cur.tgt_credit_hold, l_credit_hold, true)
                              or is_diff(r_cur.tgt_dunning_letters, l_dunning_letters, true)
                              or is_diff(r_cur.tgt_send_statements, l_snd_stmt, true)
                              or is_diff(r_cur.tgt_statement_cycle_name, l_stmt_cyc)
                              or is_diff(r_cur.tgt_discount_terms, l_disc_trm, true)
                              or is_diff(r_cur.tgt_autocash_rule_name, l_acash)
                              or is_diff(r_cur.tgt_grouping_rule_name, l_grule)
                              or is_diff(r_cur.tgt_gl_rec_concat, l_gl_rec, true)
                              or is_diff(r_cur.tgt_gl_rev_concat, l_gl_rev, true)
                              or is_diff(r_cur.tgt_gl_tax_concat, l_gl_tax, true)
                              or is_diff(r_cur.tgt_gl_freight_concat, l_gl_frt, true)
                              or is_diff(r_cur.user_notes, l_notes);

                            if l_row_changed and not l_cell_err then
                              l_val_err := validate_site_use_row(
                                p_include_yn     => l_eff_inc,
                                p_primary_flag   => l_prim,
                                p_location_code  => l_loc_cd,
                                p_profile_class  => l_prof_cls,
                                p_collector      => l_coll,
                                p_payment_term   => l_pay_term,
                                p_credit_curr    => r_cur.tgt_credit_currency,
                                p_overall_limit  => to_char(r_cur.tgt_overall_credit_limit),
                                p_trx_limit      => to_char(r_cur.tgt_trx_credit_limit),
                                p_warehouse_code => l_whse,
                                p_order_type     => l_ord_type,
                                p_price_list     => l_plist,
                                p_tax_code       => l_tax,
                                p_gl_rec         => l_gl_rec,
                                p_gl_rev         => l_gl_rev,
                                p_gl_tax         => l_gl_tax,
                                p_stmt_cycle     => l_stmt_cyc,
                                p_dunning_set    => r_cur.tgt_dunning_letter_set,
                                p_autocash_rule  => l_acash,
                                p_grouping_rule  => l_grule,
                                p_project_id     => p_project_id,
                                p_gl_freight     => l_gl_frt,
                                p_tax_ref        => l_tax_ref
                              );
                              if l_val_err is not null then
                                rollback to xxcr_xls_row_sp;
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE', r_cur.stg_site_use_id, l_key, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_change('INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_change('TGT_LOCATION_CODE', r_cur.tgt_location_code, l_loc_cd);
                                log_change('TGT_PRIMARY_FLAG', r_cur.tgt_primary_flag, l_prim);
                                log_change('TGT_BILL_TO_LOCATION_CODE', r_cur.tgt_bill_to_location_code, l_bt_loc);
                                log_change('TGT_PROFILE_CLASS_NAME', r_cur.tgt_profile_class_name, l_prof_cls);
                                log_change('TGT_COLLECTOR_NAME', r_cur.tgt_collector_name, l_coll);
                                log_change('TGT_PAYMENT_TERM_NAME', r_cur.tgt_payment_term_name, l_pay_term);
                                log_change('TGT_SALESREP_NAME', r_cur.tgt_salesrep_name, l_srep);
                                log_change('TGT_ORDER_TYPE_NAME', r_cur.tgt_order_type_name, l_ord_type);
                                log_change('TGT_PRICE_LIST_NAME', r_cur.tgt_price_list_name, l_plist);
                                log_change('TGT_WAREHOUSE_CODE', r_cur.tgt_warehouse_code, l_whse);
                                log_change('TGT_TAX_CODE', r_cur.tgt_tax_code, l_tax);
                                log_change('TGT_TAX_REFERENCE', r_cur.tgt_tax_reference, l_tax_ref);
                                log_change('TGT_AWP_GENIE_REP', r_cur.tgt_awp_genie_rep, l_genie_rep);
                                log_change('TGT_SHIP_VIA', r_cur.tgt_ship_via, l_ship_via);
                                log_change('TGT_FREIGHT_TERM', r_cur.tgt_freight_term, l_freight_term);
                                log_change('TGT_FOB_POINT', r_cur.tgt_fob_point, l_fob_point);
                                log_change('TGT_CREDIT_CHECKING', r_cur.tgt_credit_checking, l_credit_checking);
                                log_change('TGT_CREDIT_HOLD', r_cur.tgt_credit_hold, l_credit_hold);
                                log_change('TGT_DUNNING_LETTERS', r_cur.tgt_dunning_letters, l_dunning_letters);
                                log_change('TGT_SEND_STATEMENTS', r_cur.tgt_send_statements, l_snd_stmt);
                                log_change('TGT_STATEMENT_CYCLE_NAME', r_cur.tgt_statement_cycle_name, l_stmt_cyc);
                                log_change('TGT_DISCOUNT_TERMS', r_cur.tgt_discount_terms, l_disc_trm);
                                log_change('TGT_AUTOCASH_RULE_NAME', r_cur.tgt_autocash_rule_name, l_acash);
                                log_change('TGT_GROUPING_RULE_NAME', r_cur.tgt_grouping_rule_name, l_grule);
                                log_change('TGT_GL_REC_CONCAT', r_cur.tgt_gl_rec_concat, l_gl_rec);
                                log_change('TGT_GL_REV_CONCAT', r_cur.tgt_gl_rev_concat, l_gl_rev);
                                log_change('TGT_GL_TAX_CONCAT', r_cur.tgt_gl_tax_concat, l_gl_tax);
                                log_change('TGT_GL_FREIGHT_CONCAT', r_cur.tgt_gl_freight_concat, l_gl_frt);
                                log_change('USER_NOTES', r_cur.user_notes, l_notes);

                                update xxcr_stg_site_uses
                                   set include_yn                = l_eff_inc,
                                       excluded_reason           = case
                                                                     when l_eff_inc <> r_cur.include_yn then
                                                                       case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                                     else excluded_reason
                                                                   end,
                                       auto_excluded_by          = case
                                                                     when l_eff_inc <> r_cur.include_yn then null
                                                                     else auto_excluded_by
                                                                   end,
                                       tgt_location_code         = l_loc_cd,
                                       tgt_primary_flag          = l_prim,
                                       tgt_bill_to_location_code = l_bt_loc,
                                       tgt_profile_class_name    = l_prof_cls,
                                       tgt_collector_name        = l_coll,
                                       tgt_payment_term_name     = l_pay_term,
                                       tgt_salesrep_name         = l_srep,
                                       tgt_order_type_name       = l_ord_type,
                                       tgt_price_list_name       = l_plist,
                                       tgt_warehouse_code        = l_whse,
                                       tgt_tax_code              = l_tax,
                                       tgt_tax_reference         = l_tax_ref,
                                       tgt_awp_genie_rep         = l_genie_rep,
                                       tgt_ship_via              = l_ship_via,
                                       tgt_freight_term          = l_freight_term,
                                       tgt_fob_point             = l_fob_point,
                                       tgt_credit_checking       = l_credit_checking,
                                       tgt_credit_hold           = l_credit_hold,
                                       tgt_dunning_letters       = l_dunning_letters,
                                       tgt_send_statements       = l_snd_stmt,
                                       tgt_statement_cycle_name  = l_stmt_cyc,
                                       tgt_discount_terms        = l_disc_trm,
                                       tgt_autocash_rule_name    = l_acash,
                                       tgt_grouping_rule_name    = l_grule,
                                       tgt_gl_rec_concat         = l_gl_rec,
                                       tgt_gl_rev_concat         = l_gl_rev,
                                       tgt_gl_tax_concat         = l_gl_tax,
                                       tgt_gl_freight_concat     = l_gl_frt,
                                       user_notes                = l_notes,
                                       updated_at                = systimestamp
                                 where stg_site_use_id = r_cur.stg_site_use_id;

                                if r_cur.include_yn = 'N' and r_cur.excluded_reason = 'DUPLICATE' and l_eff_inc = 'Y' then
                                  reopen_excluded_duplicate('SITE_USE', r_cur.stg_site_use_id);
                                end if;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'SITE_USE', l_id,
                                    to_char(l_id), 'STG_ROW_ID', null, 'Site Use row not found in active project (update-only upload).', 'ERROR', 'N');
                        end if;
                      end if;
                    end;

                  elsif l_mode = 'CONTACTS' then
                    declare
                      l_id        number        := to_number(get_cell(l_cols, l_map, 'STG_CONTACT_ID') default null on conversion error);
                      l_inc_r     varchar2(4000):= get_cell(l_cols, l_map, 'CONTACT_INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_fname_r   varchar2(4000):= get_cell(l_cols, l_map, 'FIRST_NAME', 'TGT_FIRST_NAME');
                      l_lname_r   varchar2(4000):= get_cell(l_cols, l_map, 'LAST_NAME', 'TGT_LAST_NAME');
                      l_title_r   varchar2(4000):= get_cell(l_cols, l_map, 'JOB_TITLE', 'TGT_JOB_TITLE');
                      l_dept_r    varchar2(4000):= get_cell(l_cols, l_map, 'DEPARTMENT', 'TGT_DEPARTMENT');
                      l_prim_r    varchar2(4000):= get_cell(l_cols, l_map, 'ROLE_PRIMARY', 'TGT_PRIMARY_FLAG');
                      l_email_r   varchar2(4000):= get_cell(l_cols, l_map, 'EMAIL_ADDRESS', 'TGT_EMAIL_ADDRESS');
                      l_ctry_r    varchar2(4000):= get_cell(l_cols, l_map, 'COUNTRY_CODE', 'TGT_PHONE_COUNTRY_CODE');
                      l_area_r    varchar2(4000):= get_cell(l_cols, l_map, 'AREA_CODE', 'TGT_PHONE_AREA_CODE');
                      l_phone_r   varchar2(4000):= get_cell(l_cols, l_map, 'PHONE_NUMBER', 'TGT_PHONE_NUMBER');
                      l_mobile_r  varchar2(4000):= get_cell(l_cols, l_map, 'MOBILE_NUMBER', 'TGT_MOBILE_NUMBER');
                      l_fax_r     varchar2(4000):= get_cell(l_cols, l_map, 'FAX_NUMBER', 'TGT_FAX_NUMBER');
                      l_notes_r   varchar2(4000):= get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_resp_r    varchar2(4000):= get_cell(l_cols, l_map, 'RESPONSIBILITIES', 'TGT_RESPONSIBILITIES');
                      l_resp      xxcr_stg_contacts.tgt_responsibilities%type;
                      l_fname     varchar2(150);
                      l_lname     varchar2(150);
                      l_title     varchar2(100);
                      l_dept      varchar2(60);
                      l_prim      varchar2(1);
                      l_email     varchar2(320);
                      l_ctry_cd   varchar2(10);
                      l_area_cd   varchar2(10);
                      l_phone     varchar2(40);
                      l_mobile    varchar2(60);
                      l_fax       varchar2(60);
                      l_notes     varchar2(1000);
                      l_found     boolean := false;
                      l_cell_err  boolean := false;
                      l_val_err   varchar2(1000);
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Contact ID in Column A on row ' || r_data.line_number || '.', 'ERROR', 'N');
                        continue;
                      else
                        for r_cur in (
                          select * from xxcr_stg_contacts
                           where project_id = p_project_id
                             and stg_contact_id = l_id
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_contact_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT',
                                      r_cur.stg_contact_id, r_cur.contact_ref_code, 'STG_ROW_ID', null,
                                      'Duplicate contact row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_contact_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_contact_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc     varchar2(1);
                            l_row_changed boolean;
                            l_reuse_person boolean := r_cur.src_person_party_id is not null;
                          begin
                            if l_reuse_person and (
                                    is_diff(r_cur.tgt_first_name, resolve_cell(l_fname_r, r_cur.tgt_first_name))
                                 or is_diff(r_cur.tgt_last_name, resolve_cell(l_lname_r, r_cur.tgt_last_name))
                                 or is_diff(r_cur.tgt_job_title, resolve_cell(l_title_r, r_cur.tgt_job_title))
                                 or is_diff(r_cur.tgt_department, resolve_cell(l_dept_r, r_cur.tgt_department))
                                 or is_diff(r_cur.tgt_email_address, resolve_cell(l_email_r, r_cur.tgt_email_address), true)
                                 or is_diff(r_cur.tgt_phone_country_code, resolve_cell(l_ctry_r, r_cur.tgt_phone_country_code))
                                 or is_diff(r_cur.tgt_phone_area_code, resolve_cell(l_area_r, r_cur.tgt_phone_area_code))
                                 or is_diff(r_cur.tgt_phone_number, resolve_cell(l_phone_r, r_cur.tgt_phone_number))
                                 or is_diff(r_cur.tgt_mobile_number, resolve_cell(l_mobile_r, r_cur.tgt_mobile_number))
                                 or is_diff(r_cur.tgt_fax_number, resolve_cell(l_fax_r, r_cur.tgt_fax_number))
                                 or is_diff(r_cur.tgt_phone_extension, resolve_cell(
                                      get_cell(l_cols, l_map, 'PHONE_EXTENSION', 'TGT_PHONE_EXTENSION'), r_cur.tgt_phone_extension))
                               ) then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT',
                                        r_cur.stg_contact_id, r_cur.contact_ref_code, 'SHARED_PERSON', null,
                                        'D-01 REUSE_PERSON does not mutate shared person details. Edit inclusion, primary role, responsibilities or review notes.',
                                        'ERROR', 'N');
                              continue;
                            end if;

                            l_eff_inc := clamp_auto_excluded_child(
                              resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'INCLUDE_YN', l_cell_err),
                              r_cur.include_yn,
                              r_cur.auto_excluded_by,
                              is_cust_excluded(r_cur.stg_cust_id) or is_site_excluded(r_cur.stg_site_id)
                            );
                            l_fname   := resolve_cell(l_fname_r,  r_cur.tgt_first_name);
                            l_lname   := resolve_cell(l_lname_r,  r_cur.tgt_last_name);
                            l_title   := resolve_cell(l_title_r,  r_cur.tgt_job_title);
                            l_dept    := substr(resolve_cell(l_dept_r, r_cur.tgt_department), 1, 60);
                            l_prim    := resolve_yn_strict(l_prim_r, r_cur.tgt_primary_flag, false, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_PRIMARY_FLAG', l_cell_err);
                            l_email   := resolve_cell(l_email_r,  r_cur.tgt_email_address);
                            l_ctry_cd := resolve_cell(l_ctry_r,   r_cur.tgt_phone_country_code);
                            l_area_cd := resolve_cell(l_area_r,   r_cur.tgt_phone_area_code);
                            l_phone   := resolve_cell(l_phone_r,  r_cur.tgt_phone_number);
                            l_mobile  := resolve_cell(l_mobile_r, r_cur.tgt_mobile_number);
                            l_fax     := resolve_cell(l_fax_r,    r_cur.tgt_fax_number);
                            l_notes   := resolve_cell(l_notes_r,  r_cur.user_notes);
                            l_resp    := resolve_cell(l_resp_r,   r_cur.tgt_responsibilities);

                            l_row_changed :=
                                 is_diff(r_cur.include_yn, l_eff_inc)
                              or is_diff(r_cur.tgt_primary_flag, l_prim, true)
                              or is_diff(r_cur.tgt_responsibilities, l_resp)
                              or is_diff(r_cur.user_notes, l_notes)
                              or (not l_reuse_person and (
                                      is_diff(r_cur.tgt_first_name, l_fname)
                                   or is_diff(r_cur.tgt_last_name, l_lname)
                                   or is_diff(r_cur.tgt_job_title, l_title)
                                   or is_diff(r_cur.tgt_department, l_dept)
                                   or is_diff(r_cur.tgt_email_address, l_email, true)
                                   or is_diff(r_cur.tgt_phone_country_code, l_ctry_cd)
                                   or is_diff(r_cur.tgt_phone_area_code, l_area_cd)
                                   or is_diff(r_cur.tgt_phone_number, l_phone)
                                   or is_diff(r_cur.tgt_mobile_number, l_mobile)
                                   or is_diff(r_cur.tgt_fax_number, l_fax)
                                 ));

                            if l_row_changed and not l_cell_err then
                              l_val_err := validate_contact_row(
                                p_include_yn        => l_eff_inc,
                                p_primary_flag      => l_prim,
                                p_first_name        => l_fname,
                                p_last_name         => l_lname,
                                p_email             => l_email,
                                p_validate_email_yn => case when l_reuse_person then 'N' else 'Y' end
                              );
                              if l_val_err is not null then
                                rollback to xxcr_xls_row_sp;
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_PRIMARY_FLAG', r_cur.tgt_primary_flag, l_prim);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_RESPONSIBILITIES', r_cur.tgt_responsibilities, l_resp);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'USER_NOTES', r_cur.user_notes, l_notes);
                                if not l_reuse_person then
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_FIRST_NAME', r_cur.tgt_first_name, l_fname);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_LAST_NAME', r_cur.tgt_last_name, l_lname);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_JOB_TITLE', r_cur.tgt_job_title, l_title);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_DEPARTMENT', r_cur.tgt_department, l_dept);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_EMAIL_ADDRESS', r_cur.tgt_email_address, l_email);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_PHONE_COUNTRY_CODE', r_cur.tgt_phone_country_code, l_ctry_cd);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_PHONE_AREA_CODE', r_cur.tgt_phone_area_code, l_area_cd);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_PHONE_NUMBER', r_cur.tgt_phone_number, l_phone);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_MOBILE_NUMBER', r_cur.tgt_mobile_number, l_mobile);
                                  log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', r_cur.stg_contact_id, r_cur.contact_ref_code, 'TGT_FAX_NUMBER', r_cur.tgt_fax_number, l_fax);
                                end if;

                                update xxcr_stg_contacts
                                   set include_yn             = l_eff_inc,
                                       excluded_reason        = case
                                                                  when l_eff_inc <> r_cur.include_yn then
                                                                    case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                                  else excluded_reason
                                                                end,
                                       auto_excluded_by       = case
                                                                  when l_eff_inc <> r_cur.include_yn then null
                                                                  else auto_excluded_by
                                                                end,
                                       tgt_first_name         = case when src_person_party_id is null then l_fname else tgt_first_name end,
                                       tgt_last_name          = case when src_person_party_id is null then l_lname else tgt_last_name end,
                                       tgt_job_title          = case when src_person_party_id is null then l_title else tgt_job_title end,
                                       tgt_department         = case when src_person_party_id is null then l_dept else tgt_department end,
                                       tgt_primary_flag       = l_prim,
                                       tgt_responsibilities     = l_resp,
                                       tgt_email_address      = case when src_person_party_id is null then l_email else tgt_email_address end,
                                       tgt_phone_country_code = case when src_person_party_id is null then l_ctry_cd else tgt_phone_country_code end,
                                       tgt_phone_area_code    = case when src_person_party_id is null then l_area_cd else tgt_phone_area_code end,
                                       tgt_phone_number       = case when src_person_party_id is null then l_phone else tgt_phone_number end,
                                       tgt_mobile_number      = case when src_person_party_id is null then l_mobile else tgt_mobile_number end,
                                       tgt_fax_number         = case when src_person_party_id is null then l_fax else tgt_fax_number end,
                                       user_notes             = l_notes,
                                       updated_at             = systimestamp
                                 where stg_contact_id = r_cur.stg_contact_id;

                                if r_cur.include_yn = 'N' and r_cur.excluded_reason = 'DUPLICATE' and l_eff_inc = 'Y' then
                                  reopen_excluded_duplicate('CONTACT', r_cur.stg_contact_id);
                                end if;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'CONTACT', l_id,
                                    to_char(l_id), 'STG_ROW_ID', null, 'Contact row not found in active project (update-only upload).', 'ERROR', 'N');
                        end if;
                      end if;
                    end;

                  elsif l_mode = 'MULTI_CURR' then
                    declare
                      l_id        number        := to_number(get_cell(l_cols, l_map, 'STG_PROF_AMT_ID') default null on conversion error);
                      l_inc_r     varchar2(4000):= get_cell(l_cols, l_map, 'INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_acct_c    varchar2(4000):= get_cell(l_cols, l_map, 'TARGET_ACCT', 'TGT_ACCOUNT_NUMBER');
                      l_sref_c    varchar2(4000):= get_cell(l_cols, l_map, 'SITE_REF_CODE');
                      l_btloc_c   varchar2(4000):= get_cell(l_cols, l_map, 'BILL_TO_LOCATION', 'TGT_LOCATION_CODE');
                      l_scurr_c   varchar2(4000):= get_cell(l_cols, l_map, 'SOURCE_CURRENCY', 'SRC_CURRENCY_CODE');
                      l_curr_r    varchar2(4000):= get_cell(l_cols, l_map, 'TARGET_CURRENCY', 'TGT_CURRENCY_CODE');
                      l_ovr_str   varchar2(200) := get_cell(l_cols, l_map, 'TARGET_OVERALL_LIMIT', 'TGT_OVERALL_CREDIT_LIMIT');
                      l_trx_str   varchar2(200) := get_cell(l_cols, l_map, 'TARGET_ORDER_LIMIT', 'TGT_TRX_CREDIT_LIMIT');
                      l_exch_r    varchar2(4000):= get_cell(l_cols, l_map, 'EXCHANGE_RATE_TYPE', 'TGT_EXCHANGE_RATE_TYPE');
                      l_notes_r   varchar2(4000):= get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_curr      varchar2(15);
                      l_ovr       number;
                      l_trx       number;
                      l_notes     varchar2(1000);
                      l_found     boolean := false;
                      l_cell_err  boolean := false;
                      l_val_err   varchar2(1000);
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Prof Amt ID on row ' || r_data.line_number || '.', 'ERROR', 'N');
                      else
                        for r_cur in (
                          select * from xxcr_stg_profile_amts
                           where project_id = p_project_id
                             and stg_prof_amt_id = l_id
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_prof_amt_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR',
                                      r_cur.stg_prof_amt_id, r_cur.tgt_account_number || ':' || r_cur.tgt_currency_code, 'STG_ROW_ID', null,
                                      'Duplicate multi-currency credit row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_prof_amt_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_prof_amt_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc     varchar2(1);
                            l_key         varchar2(120) := r_cur.tgt_account_number || ':' || r_cur.tgt_currency_code;
                            l_row_changed boolean;
                          begin
                            if (l_acct_c is not null and is_diff(r_cur.tgt_account_number, l_acct_c))
                               or (l_sref_c is not null and is_diff(r_cur.site_ref_code, l_sref_c))
                               or (l_btloc_c is not null and is_diff(r_cur.tgt_location_code, l_btloc_c))
                               or (l_scurr_c is not null and is_diff(r_cur.src_currency_code, l_scurr_c, true)) then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key,
                                        'ROW_IDENTITY', r_cur.tgt_account_number || '/' || r_cur.site_ref_code || '/' || r_cur.src_currency_code,
                                        'Row identity mismatch: printed Target Acct #, Site Ref Code, Bill-To Location or Source Currency does not match Stg Prof Amt ID ' || r_cur.stg_prof_amt_id || '.',
                                        'ERROR', 'N');
                              l_cell_err := true;
                            end if;
                            l_eff_inc := clamp_auto_excluded_child(
                              resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'INCLUDE_YN', l_cell_err),
                              r_cur.include_yn,
                              r_cur.auto_excluded_by,
                              is_cust_excluded(r_cur.stg_cust_id) or is_site_use_excluded(r_cur.stg_site_use_id)
                            );
                            l_curr    := resolve_cell(l_curr_r,  r_cur.tgt_currency_code);
                            l_ovr     := resolve_num_cell(l_ovr_str, r_cur.tgt_overall_credit_limit, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'TGT_OVERALL_CREDIT_LIMIT', l_cell_err);
                            l_trx     := resolve_num_cell(l_trx_str, r_cur.tgt_trx_credit_limit,     r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'TGT_TRX_CREDIT_LIMIT', l_cell_err);
                            if l_exch_r is not null and is_diff(r_cur.tgt_exchange_rate_type, resolve_cell(l_exch_r, r_cur.tgt_exchange_rate_type)) then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key,
                                        'TGT_EXCHANGE_RATE_TYPE', r_cur.tgt_exchange_rate_type,
                                        'Exchange Rate Type is read-only on sheet 5_Multi_Curr_Credit.', 'ERROR', 'N');
                              l_cell_err := true;
                            end if;
                            l_notes   := resolve_cell(l_notes_r, r_cur.user_notes);

                            l_row_changed :=
                                 is_diff(r_cur.include_yn, l_eff_inc)
                              or is_diff(r_cur.tgt_currency_code, l_curr, true)
                              or is_num_diff(r_cur.tgt_overall_credit_limit, l_ovr)
                              or is_num_diff(r_cur.tgt_trx_credit_limit, l_trx)
                              or is_diff(r_cur.user_notes, l_notes);

                            if l_row_changed and not l_cell_err then
                              l_val_err := validate_prof_amt_row(
                                p_include_yn    => l_eff_inc,
                                p_currency_code => l_curr,
                                p_overall_limit => to_char(l_ovr),
                                p_trx_limit     => to_char(l_trx),
                                p_project_id    => p_project_id
                              );
                              if l_val_err is not null then
                                rollback to xxcr_xls_row_sp;
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'TGT_CURRENCY_CODE', r_cur.tgt_currency_code, l_curr);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'TGT_OVERALL_CREDIT_LIMIT', to_char(r_cur.tgt_overall_credit_limit), to_char(l_ovr));
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'TGT_TRX_CREDIT_LIMIT', to_char(r_cur.tgt_trx_credit_limit), to_char(l_trx));
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', r_cur.stg_prof_amt_id, l_key, 'USER_NOTES', r_cur.user_notes, l_notes);

                                update xxcr_stg_profile_amts
                                   set include_yn               = l_eff_inc,
                                       excluded_reason          = case
                                                                    when l_eff_inc <> r_cur.include_yn then
                                                                      case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                                    else excluded_reason
                                                                  end,
                                       auto_excluded_by         = case
                                                                    when l_eff_inc <> r_cur.include_yn then null
                                                                    else auto_excluded_by
                                                                  end,
                                       tgt_currency_code        = l_curr,
                                       tgt_overall_credit_limit = l_ovr,
                                       tgt_trx_credit_limit     = l_trx,
                                       user_notes               = l_notes,
                                       updated_at               = systimestamp
                                 where stg_prof_amt_id = r_cur.stg_prof_amt_id;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'MULTI_CURR', l_id,
                                    to_char(l_id), 'STG_ROW_ID', null, 'Multi-Currency Credit row not found in active project.', 'ERROR', 'N');
                        end if;
                      end if;
                    end;

                  elsif l_mode = 'ACCT_RELATES' then
                    declare
                      l_id        number        := to_number(get_cell(l_cols, l_map, 'STG_RELATE_ID') default null on conversion error);
                      l_inc_r     varchar2(4000):= get_cell(l_cols, l_map, 'INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_acct_c    varchar2(4000):= get_cell(l_cols, l_map, 'ACCOUNT', 'TGT_ACCOUNT_NUMBER');
                      l_racct_c   varchar2(4000):= get_cell(l_cols, l_map, 'RELATED_ACCOUNT', 'TGT_RELATED_ACCOUNT_NUM');
                      l_rtype_r   varchar2(4000):= get_cell(l_cols, l_map, 'RELATIONSHIP_TYPE', 'TGT_RELATIONSHIP_TYPE');
                      l_bt_r      varchar2(4000):= get_cell(l_cols, l_map, 'BILL_TO_ALLOWED', 'TGT_BILL_TO_FLAG');
                      l_st_r      varchar2(4000):= get_cell(l_cols, l_map, 'SHIP_TO_ALLOWED', 'TGT_SHIP_TO_FLAG');
                      l_rc_r      varchar2(4000):= get_cell(l_cols, l_map, 'RECIPROCAL_FLAG', 'TGT_RECIPROCAL_FLAG');
                      l_notes_r   varchar2(4000):= get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_bt        varchar2(1);
                      l_st        varchar2(1);
                      l_rc        varchar2(1);
                      l_notes     varchar2(1000);
                      l_found     boolean := false;
                      l_cell_err  boolean := false;
                      l_val_err   varchar2(1000);
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Relate ID on row ' || r_data.line_number || '.', 'ERROR', 'N');
                      else
                        for r_cur in (
                          select * from xxcr_stg_acct_relates
                           where project_id = p_project_id
                             and stg_relate_id = l_id
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_relate_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES',
                                      r_cur.stg_relate_id, r_cur.tgt_account_number || '->' || r_cur.tgt_related_account_num, 'STG_ROW_ID', null,
                                      'Duplicate account relationship row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_relate_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_relate_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc     varchar2(1);
                            l_key         varchar2(120) := r_cur.tgt_account_number || '->' || r_cur.tgt_related_account_num;
                            l_row_changed boolean;
                          begin
                            if (l_acct_c is not null and is_diff(r_cur.tgt_account_number, l_acct_c))
                               or (l_racct_c is not null and is_diff(r_cur.tgt_related_account_num, l_racct_c)) then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key,
                                        'ROW_IDENTITY', l_key,
                                        'Row identity mismatch: printed Account # or Related Account # does not match Stg Relate ID ' || r_cur.stg_relate_id || '.',
                                        'ERROR', 'N');
                              l_cell_err := true;
                            end if;
                            l_eff_inc := clamp_auto_excluded_child(
                              resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'INCLUDE_YN', l_cell_err),
                              r_cur.include_yn,
                              r_cur.auto_excluded_by,
                              is_cust_excluded(r_cur.stg_cust_id) or is_cust_excluded(r_cur.related_stg_cust_id)
                            );
                            l_bt      := resolve_yn_strict(l_bt_r, r_cur.tgt_bill_to_flag, false, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'TGT_BILL_TO_FLAG', l_cell_err);
                            l_st      := resolve_yn_strict(l_st_r, r_cur.tgt_ship_to_flag, false, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'TGT_SHIP_TO_FLAG', l_cell_err);
                            l_rc      := resolve_yn_strict(l_rc_r, r_cur.tgt_reciprocal_flag, false, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'TGT_RECIPROCAL_FLAG', l_cell_err);
                            if l_rtype_r is not null and is_diff(r_cur.tgt_relationship_type, resolve_cell(l_rtype_r, r_cur.tgt_relationship_type)) then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key,
                                        'TGT_RELATIONSHIP_TYPE', r_cur.tgt_relationship_type,
                                        'Relationship Type is read-only on sheet 6_Acct_Relationships.', 'ERROR', 'N');
                              l_cell_err := true;
                            end if;
                            l_notes   := resolve_cell(l_notes_r, r_cur.user_notes);

                            l_row_changed :=
                                 is_diff(r_cur.include_yn, l_eff_inc)
                              or is_diff(r_cur.tgt_bill_to_flag, nvl(l_bt, 'N'), true)
                              or is_diff(r_cur.tgt_ship_to_flag, nvl(l_st, 'N'), true)
                              or is_diff(r_cur.tgt_reciprocal_flag, nvl(l_rc, 'N'), true)
                              or is_diff(r_cur.user_notes, l_notes);

                            if l_row_changed and not l_cell_err then
                              l_val_err := validate_acct_relate_row(
                                p_include_yn      => l_eff_inc,
                                p_bill_to_flag    => l_bt,
                                p_ship_to_flag    => l_st,
                                p_reciprocal_flag => l_rc
                              );
                              if l_val_err is not null then
                                rollback to xxcr_xls_row_sp;
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'TGT_BILL_TO_FLAG', r_cur.tgt_bill_to_flag, l_bt);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'TGT_SHIP_TO_FLAG', r_cur.tgt_ship_to_flag, l_st);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'TGT_RECIPROCAL_FLAG', r_cur.tgt_reciprocal_flag, l_rc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', r_cur.stg_relate_id, l_key, 'USER_NOTES', r_cur.user_notes, l_notes);

                                update xxcr_stg_acct_relates
                                   set include_yn          = l_eff_inc,
                                       excluded_reason     = case
                                                               when l_eff_inc <> r_cur.include_yn then
                                                                 case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                               else excluded_reason
                                                             end,
                                       auto_excluded_by    = case
                                                               when l_eff_inc <> r_cur.include_yn then null
                                                               else auto_excluded_by
                                                             end,
                                       tgt_bill_to_flag    = l_bt,
                                       tgt_ship_to_flag    = l_st,
                                       tgt_reciprocal_flag = l_rc,
                                       user_notes          = l_notes,
                                       updated_at          = systimestamp
                                 where stg_relate_id = r_cur.stg_relate_id;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'ACCT_RELATES', l_id,
                                    to_char(l_id), 'STG_ROW_ID', null, 'Account Relationship row not found in active project.', 'ERROR', 'N');
                        end if;
                      end if;
                    end;

                  elsif l_mode = 'PAYMENT_INSTR' then
                    declare
                      l_id        number        := to_number(get_cell(l_cols, l_map, 'STG_PMT_ID') default null on conversion error);
                      l_inc_r     varchar2(4000):= get_cell(l_cols, l_map, 'INCLUDE_Y_N', 'INCLUDE', 'INCLUDE_YN');
                      l_asrc_c    varchar2(4000):= get_cell(l_cols, l_map, 'ASSIGNMENT_SOURCE');
                      l_acct_c    varchar2(4000):= get_cell(l_cols, l_map, 'TARGET_ACCT', 'TGT_ACCOUNT_NUMBER');
                      l_suloc_c   varchar2(4000):= get_cell(l_cols, l_map, 'SITE_USE_LOCATION', 'TGT_LOCATION_CODE');
                      l_prim_r    varchar2(4000):= get_cell(l_cols, l_map, 'PRIMARY_FLAG', 'TGT_PRIMARY_FLAG');
                      l_pref_str  varchar2(200) := get_cell(l_cols, l_map, 'PREFERENCE_ORDER', 'TGT_ORDER_OF_PREF');
                      l_rmeth_r   varchar2(4000):= get_cell(l_cols, l_map, 'TARGET_RECEIPT_METHOD', 'TGT_RECEIPT_METHOD_NAME');
                      l_notes_r   varchar2(4000):= get_cell(l_cols, l_map, 'USER_NOTES', 'NOTES');
                      l_prim      varchar2(1);
                      l_derived_p varchar2(1);
                      l_pref      number;
                      l_rmeth     varchar2(100);
                      l_notes     varchar2(1000);
                      l_found     boolean := false;
                      l_cell_err  boolean := false;
                      l_val_err   varchar2(1000);
                    begin
                      if l_id is null then
                        log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', null,
                                  'ROW_' || r_data.line_number, 'STG_ROW_ID', null,
                                  'Missing or non-numeric Stg Pmt ID on row ' || r_data.line_number || '.', 'ERROR', 'N');
                      else
                        for r_cur in (
                          select * from xxcr_stg_payment_instr
                           where project_id = p_project_id
                             and stg_pmt_id = l_id
                        ) loop
                          l_found := true;
                          if l_seen_ids.exists(to_char(r_cur.stg_pmt_id)) then
                            log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR',
                                      r_cur.stg_pmt_id, r_cur.tgt_account_number || ':' || r_cur.instrument_type, 'STG_ROW_ID', null,
                                      'Duplicate payment instrument row in uploaded worksheet (first seen on row ' || l_seen_ids(to_char(r_cur.stg_pmt_id)) || '); duplicate ignored.',
                                      'ERROR', 'N');
                            continue;
                          end if;
                          l_seen_ids(to_char(r_cur.stg_pmt_id)) := r_data.line_number;
                          l_rows_parsed := l_rows_parsed + 1;
                          declare
                            l_eff_inc     varchar2(1);
                            l_key         varchar2(120) := r_cur.tgt_account_number || ':' || r_cur.instrument_type;
                            l_row_changed boolean;
                          begin
                            if (l_asrc_c is not null and is_diff(r_cur.assignment_source, l_asrc_c, true))
                               or (l_acct_c is not null and is_diff(r_cur.tgt_account_number, l_acct_c))
                               or (l_suloc_c is not null and is_diff(r_cur.tgt_location_code, l_suloc_c)) then
                              log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key,
                                        'ROW_IDENTITY', r_cur.assignment_source || '/' || r_cur.tgt_account_number || '/' || r_cur.tgt_location_code,
                                        'Row identity mismatch: printed Assignment Source, Target Acct # or Site-Use Location does not match Stg Pmt ID ' || r_cur.stg_pmt_id || '.',
                                        'ERROR', 'N');
                              l_cell_err := true;
                            end if;
                            l_eff_inc := clamp_auto_excluded_child(
                              resolve_yn_strict(l_inc_r, r_cur.include_yn, false, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'INCLUDE_YN', l_cell_err),
                              r_cur.include_yn,
                              r_cur.auto_excluded_by,
                              is_cust_excluded(r_cur.stg_cust_id) or is_site_use_excluded(r_cur.stg_site_use_id)
                            );
                            l_prim    := resolve_yn_strict(l_prim_r, r_cur.tgt_primary_flag, true, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'TGT_PRIMARY_FLAG', l_cell_err);
                            l_pref    := resolve_num_cell(l_pref_str, r_cur.tgt_order_of_pref, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'TGT_ORDER_OF_PREF', l_cell_err);
                            if r_cur.assignment_source = 'IBY_INSTRUMENT' and not l_cell_err then
                              l_derived_p := case when nvl(l_pref, 0) = 1 then 'Y' else 'N' end;
                              if l_prim_r is not null
                                 and is_diff(r_cur.tgt_primary_flag, l_prim, true)
                                 and upper(trim(nvl(l_prim, 'N'))) <> l_derived_p then
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key,
                                          'TGT_PRIMARY_FLAG', r_cur.tgt_primary_flag,
                                          'For IBY_INSTRUMENT rows, Primary Flag is derived from Preference Order = 1; edit Preference Order instead.',
                                          'ERROR', 'N');
                                l_cell_err := true;
                              else
                                l_prim := l_derived_p;
                              end if;
                            end if;
                            l_rmeth   := resolve_cell(l_rmeth_r, r_cur.tgt_receipt_method_name);
                            l_notes   := resolve_cell(l_notes_r, r_cur.user_notes);

                            l_row_changed :=
                                 is_diff(r_cur.include_yn, l_eff_inc)
                              or is_diff(r_cur.tgt_primary_flag, l_prim, true)
                              or is_num_diff(r_cur.tgt_order_of_pref, l_pref)
                              or is_diff(r_cur.tgt_receipt_method_name, l_rmeth)
                              or is_diff(r_cur.user_notes, l_notes);

                            if l_row_changed and not l_cell_err then
                              l_val_err := validate_payment_instr_row(
                                p_include_yn        => l_eff_inc,
                                p_primary_flag      => l_prim,
                                p_order_of_pref     => to_char(l_pref),
                                p_receipt_method    => l_rmeth,
                                p_project_id        => p_project_id,
                                p_assignment_source => r_cur.assignment_source
                              );
                              if l_val_err is not null then
                                rollback to xxcr_xls_row_sp;
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'ROW_VALIDATION', null, l_val_err, 'ERROR', 'N');
                              else
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'INCLUDE_YN', r_cur.include_yn, l_eff_inc);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'TGT_PRIMARY_FLAG', r_cur.tgt_primary_flag, l_prim);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'TGT_ORDER_OF_PREF', to_char(r_cur.tgt_order_of_pref), to_char(l_pref));
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'TGT_RECEIPT_METHOD_NAME', r_cur.tgt_receipt_method_name, l_rmeth);
                                log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', r_cur.stg_pmt_id, l_key, 'USER_NOTES', r_cur.user_notes, l_notes);

                                update xxcr_stg_payment_instr
                                   set include_yn              = l_eff_inc,
                                       excluded_reason         = case
                                                                   when l_eff_inc <> r_cur.include_yn then
                                                                     case when l_eff_inc = 'N' then 'MANUAL' else null end
                                                                   else excluded_reason
                                                                 end,
                                       auto_excluded_by        = case
                                                                   when l_eff_inc <> r_cur.include_yn then null
                                                                   else auto_excluded_by
                                                                 end,
                                       tgt_primary_flag        = l_prim,
                                       tgt_order_of_pref       = l_pref,
                                       tgt_receipt_method_name = l_rmeth,
                                       user_notes              = l_notes,
                                       updated_at              = systimestamp
                                 where stg_pmt_id = r_cur.stg_pmt_id;
                              end if;
                            end if;
                          end;
                        end loop;

                        if not l_found then
                          log_delta(l_import_id, p_project_id, r_sheet.sheet_display_name, 'PAYMENT_INSTR', l_id,
                                    to_char(l_id), 'STG_ROW_ID', null, 'Payment Instrument row not found in active project.', 'ERROR', 'N');
                        end if;
                      end if;
                    end;
                  end if;
                end;
              exception
                when others then
                  rollback to xxcr_xls_row_sp;
                  log_delta(
                    p_import_id    => l_import_id,
                    p_project_id   => p_project_id,
                    p_sheet_name   => r_sheet.sheet_display_name,
                    p_entity_level => nvl(l_mode, 'UNKNOWN'),
                    p_stg_row_id   => null,
                    p_record_key   => 'ROW_' || r_data.line_number,
                    p_col_name     => 'ROW_ERROR',
                    p_old_val      => null,
                    p_new_val      => substr(sqlerrm, 1, 1000),
                    p_change_type  => 'ERROR',
                    p_applied_yn   => 'N'
                  );
              end;
            end loop;
          exception
            when others then
              if sqlcode = -20987 and lower(sqlerrm) like '%no data found in worksheet%' then
                null;
              else
                raise;
              end if;
          end;
        end if;
      end;
    end loop;

    if l_recognized_sheets = 0 then
      raise_application_error(
        -20544,
        'No recognized data worksheets were found in the uploaded file. Please upload a valid Excel workbook downloaded from this app.'
      );
    end if;

    select count(case when applied_yn = 'Y' then 1 end),
           count(case when change_type = 'ERROR' then 1 end)
      into l_cells_mod, l_err_cnt
      from xxcr_xls_deltas
     where import_id = l_import_id;

    if l_cells_mod > 0 then
      if g_active_bg_job_type is not null then
        set_bg_progress(p_project_id, g_active_bg_job_type, 'Cascading exclusions & syncing multi-currency credit limits...');
      end if;
      -- Cascade Account & Site Exclusions across all child worksheets & log cascaded deltas
      cascade_exclusions(p_project_id => p_project_id, p_import_id => l_import_id);

      select count(case when applied_yn = 'Y' then 1 end),
             count(case when change_type = 'ERROR' then 1 end)
        into l_cells_mod, l_err_cnt
        from xxcr_xls_deltas
       where import_id = l_import_id;

      sync_deltas(p_project_id);

      select count(*)
        into l_dup_dirty_cnt
        from xxcr_xls_deltas
       where import_id = l_import_id
         and applied_yn = 'Y'
         and (
           column_name = 'INCLUDE_YN'
           or change_type like 'CASCADE%'
           or (entity_level = 'SITE' and column_name in (
                'TGT_COUNTRY', 'TGT_ADDRESS1', 'TGT_ADDRESS2', 'TGT_CITY', 'TGT_STATE', 'TGT_POSTAL_CODE'
              ))
           or (entity_level = 'CONTACT' and column_name in (
                'TGT_FIRST_NAME', 'TGT_LAST_NAME', 'TGT_EMAIL_ADDRESS', 'TGT_PHONE_COUNTRY_CODE',
                'TGT_PHONE_AREA_CODE', 'TGT_PHONE_NUMBER', 'TGT_MOBILE_NUMBER', 'TGT_FAX_NUMBER', 'TGT_PRIMARY_FLAG',
                'TGT_RESPONSIBILITIES', 'TGT_JOB_TITLE'
              ))
           or (entity_level = 'SITE_USE' and column_name in ('TGT_PRIMARY_FLAG', 'TGT_SITE_USE_CODE'))
           or (entity_level = 'MULTI_CURR' and column_name in ('TGT_OVERALL_CREDIT_LIMIT', 'TGT_CURRENCY_CODE'))
         );

      update xxcr_projects
         set last_xls_import_at = systimestamp,
             last_dup_scan_at   = case when l_dup_was_fresh and l_dup_dirty_cnt = 0 then systimestamp else last_dup_scan_at end,
             cust_xls_dl_by     = null,
             cust_xls_dl_at     = null,
             snapshot_revision  = nvl(snapshot_revision, 0) + 1,
             updated_at         = systimestamp
       where project_id = p_project_id;

      if not (l_dup_was_fresh and l_dup_dirty_cnt = 0) then
        find_duplicates(p_project_id);
      end if;
      validate_project(p_project_id);
    else
      update xxcr_projects
         set last_xls_import_at = systimestamp,
             cust_xls_dl_by     = null,
             cust_xls_dl_at     = null
       where project_id = p_project_id;
    end if;

    update xxcr_xls_imports
       set rows_parsed    = l_rows_parsed,
           cells_modified = l_cells_mod,
           new_rows_added = l_new_rows,
           status         = case when l_err_cnt > 0 then 'APPLIED_WITH_ERRORS' else 'APPLIED' end,
           error_message  = case when l_err_cnt > 0 then l_err_cnt || ' cell/row error(s) logged in XXCR_XLS_DELTAS; valid rows applied.' else null end
     where import_id = l_import_id;

    if l_cells_mod > 0 or l_err_cnt > 0 then
      xxcr_security_pkg.log_security_event(
        p_event_code => 'EXCEL_IMPORT_APPLIED',
        p_project_id => p_project_id,
        p_details    => 'Import=' || l_import_id || '; Parsed=' || l_rows_parsed
                        || '; Applied=' || l_cells_mod || '; Errors=' || l_err_cnt
      );
    end if;
  exception
    when others then
      if l_import_id is not null then
        mark_import_failed(l_import_id, sqlerrm);
      end if;
      raise;
  end exec_excel_upload_core;

  procedure process_excel_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_target_sheet      in  varchar2 default 'AUTO',
    p_import_id         out number,
    p_override_stale_yn in  varchar2 default 'N'
  ) is
  begin
    exec_excel_upload_core(
      p_project_id         => p_project_id,
      p_file_name          => p_file_name,
      p_mime_type          => p_mime_type,
      p_file_blob          => p_file_blob,
      p_target_sheet       => p_target_sheet,
      p_import_id          => p_import_id,
      p_override_stale_yn  => p_override_stale_yn,
      p_existing_import_id => null
    );
  end process_excel_upload;

  procedure run_excel_upload_job(
    p_project_id        in number,
    p_import_id         in number,
    p_target_sheet      in varchar2 default 'AUTO',
    p_override_stale_yn in varchar2 default 'N',
    p_run_as            in varchar2 default null
  ) is
    l_created   boolean := false;
    l_file_name xxcr_xls_imports.file_name%type;
    l_mime_type xxcr_xls_imports.mime_type%type;
    l_file_blob xxcr_xls_imports.file_blob%type;
    l_out_id    number;
    l_rows      number := 0;
    l_cells     number := 0;
    l_errs      number := 0;
    l_status    varchar2(30);
    l_err       varchar2(1000);
  begin
    if sys_context('APEX$SESSION', 'APP_USER') is null then
      if trim(p_run_as) is null then
        raise_application_error(-20520, 'Background Excel upload requires p_run_as (APP_USER) when invoked outside APEX.');
      end if;
      apex_session.create_session(
        p_app_id   => 600,
        p_page_id  => 10,
        p_username => upper(trim(p_run_as))
      );
      l_created := true;
    end if;

    if p_project_id is null or not xxcr_security_pkg.can_edit_data(p_project_id) then
      raise_application_error(-20545, 'Data Steward or Rollout Administrator access is required to run background Excel uploads.');
    end if;

    select file_name, mime_type, file_blob
      into l_file_name, l_mime_type, l_file_blob
      from xxcr_xls_imports
     where import_id = p_import_id
       and project_id = p_project_id;

    g_in_xls_import_job  := true;
    g_active_bg_job_type := 'XLS_IMPORT';
    set_bg_progress(p_project_id, 'XLS_IMPORT', 'Starting Customer Excel import (' || l_file_name || ')...', false);
    dbms_application_info.set_module('XXCR_XLSIMP', 'P' || trunc(p_project_id) || ':IMP' || trunc(p_import_id));

    exec_excel_upload_core(
      p_project_id         => p_project_id,
      p_file_name          => l_file_name,
      p_mime_type          => l_mime_type,
      p_file_blob          => l_file_blob,
      p_target_sheet       => nvl(trim(p_target_sheet), 'AUTO'),
      p_import_id          => l_out_id,
      p_override_stale_yn  => nvl(p_override_stale_yn, 'N'),
      p_existing_import_id => p_import_id
    );

    select nvl(rows_parsed, 0), nvl(cells_modified, 0), nvl(status, 'APPLIED')
      into l_rows, l_cells, l_status
      from xxcr_xls_imports
     where import_id = p_import_id;

    select count(*)
      into l_errs
      from xxcr_xls_deltas
     where import_id = p_import_id
       and change_type = 'ERROR';

    commit;

    g_in_xls_import_job  := false;
    g_active_bg_job_type := null;
    begin
      clear_bg_progress(p_project_id);
    exception
      when others then
        null;
    end;
    begin
      dbms_application_info.set_module(null, null);
    exception
      when others then
        null;
    end;

    begin
      xxcr_security_pkg.log_security_event(
        p_event_code => 'EXCEL_IMPORT_BG_COMPLETED',
        p_project_id => p_project_id,
        p_details    => 'Import=' || p_import_id || '; Status=' || l_status
                        || '; Rows=' || l_rows || '; Applied=' || l_cells || '; Errors=' || l_errs
      );
    exception
      when others then
        null;
    end;

    if l_created then
      begin
        apex_session.delete_session;
      exception
        when others then
          null;
      end;
      l_created := false;
    end if;
  exception
    when others then
      g_in_xls_import_job  := false;
      g_active_bg_job_type := null;
      l_err := substr(sqlerrm || ' | ' || dbms_utility.format_error_backtrace, 1, 1000);
      rollback;
      if p_import_id is not null then
        mark_import_failed(p_import_id, sqlerrm);
      end if;
      clear_bg_progress(p_project_id);
      begin
        xxcr_security_pkg.log_security_event(
          p_event_code => 'EXCEL_IMPORT_BG_FAILED',
          p_project_id => p_project_id,
          p_details    => 'Import=' || p_import_id || '; ' || l_err
        );
      exception
        when others then
          null;
      end;
      dbms_application_info.set_module(null, null);
      if l_created then
        begin
          apex_session.delete_session;
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end run_excel_upload_job;

  procedure start_or_run_excel_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_target_sheet      in  varchar2 default 'AUTO',
    p_override_stale_yn in  varchar2 default 'N',
    p_bg_threshold      in  number   default 1000,
    p_mode              out varchar2,
    p_import_id         out number,
    p_message           out varchar2
  ) is
    l_user        varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_proj        xxcr_projects%rowtype;
    l_threshold   number := greatest(nvl(trunc(p_bg_threshold), 1000), 0);
    l_cust_cnt    number := 0;
    l_rows        number := 0;
    l_cells       number := 0;
    l_errs        number := 0;
    l_status      varchar2(30) := 'APPLIED';
    l_job         varchar2(128);
    l_stale_cnt   pls_integer := 0;
    l_job_created boolean := false;
    l_bg_claimed  boolean := false;
    l_ovr_yn      varchar2(1) := case when upper(trim(nvl(p_override_stale_yn, 'N'))) = 'Y' then 'Y' else 'N' end;
    l_sheet       varchar2(30) := nvl(trim(p_target_sheet), 'AUTO');
  begin
    p_mode      := null;
    p_import_id := null;
    p_message   := null;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_edit_data(p_project_id)) then
      raise_application_error(-20545, 'Data Steward or Rollout Administrator access on an active project is required to upload the Master Data Workbook.');
    end if;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    -- Always run fast (< 0.5s) fail-closed workbook identity & revision validation upfront
    verify_master_xlsx_summary(
      p_proj              => l_proj,
      p_file_name         => p_file_name,
      p_file_blob         => p_file_blob,
      p_override_stale_yn => l_ovr_yn
    );

    select count(*)
      into l_cust_cnt
      from xxcr_stg_customers
     where project_id = p_project_id;

    if l_cust_cnt <= l_threshold then
      p_mode := 'SYNC';
      exec_excel_upload_core(
        p_project_id         => p_project_id,
        p_file_name          => p_file_name,
        p_mime_type          => p_mime_type,
        p_file_blob          => p_file_blob,
        p_target_sheet       => l_sheet,
        p_import_id          => p_import_id,
        p_override_stale_yn  => l_ovr_yn,
        p_existing_import_id => null
      );

      if p_import_id is not null then
        select nvl(rows_parsed, 0), nvl(cells_modified, 0), nvl(status, 'APPLIED')
          into l_rows, l_cells, l_status
          from xxcr_xls_imports
         where import_id = p_import_id;

        select count(*)
          into l_errs
          from xxcr_xls_deltas
         where import_id = p_import_id
           and change_type = 'ERROR';
      end if;

      p_message := 'Excel uploaded (Status: ' || l_status
                   || '): checked ' || l_rows || ' row(s), saved ' || l_cells
                   || ' change(s), found ' || l_errs || ' error(s).';
      return;
    end if;

    -- Large project (> threshold): persist BLOB and launch background scheduler job
    if l_user is null or not regexp_like(l_user, '^[A-Z0-9][A-Z0-9._@-]*$') then
      raise_application_error(-20521, 'Unexpected APEX username for background Excel upload job.');
    end if;

    p_mode := 'BACKGROUND';
    p_import_id := create_import_header(
      p_project_id => p_project_id,
      p_file_name  => p_file_name,
      p_mime_type  => p_mime_type,
      p_file_blob  => p_file_blob
    );

    l_job := xls_import_job_name(p_project_id);
    select count(*)
      into l_stale_cnt
      from user_scheduler_jobs usj
     where usj.job_name = l_job and
           (usj.state not in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED', 'DISABLED') or
            usj.state = 'DISABLED' and not exists (
              select 1
                from user_objects uo
               where uo.object_name = usj.job_name and
                     uo.object_type = 'JOB' and
                     uo.last_ddl_time > sysdate - (5/1440)
            ));
    if l_stale_cnt > 0 then
      begin
        dbms_scheduler.drop_job(job_name => l_job, force => false);
      exception
        when others then
          null;
      end;
    end if;

    l_bg_claimed := true;
    set_bg_progress(
      p_project_id,
      'XLS_IMPORT',
      'Queued Customer Excel "' || substr(p_file_name, 1, 120) || '" (Run #' || p_import_id || ') for background processing...',
      true
    );
    xxcr_security_pkg.log_security_event(
      p_event_code => 'EXCEL_IMPORT_BG_STARTED',
      p_project_id => p_project_id,
      p_details    => 'Job=' || l_job || '; Import=' || p_import_id || '; Customers=' || l_cust_cnt || '; File=' || substr(p_file_name, 1, 200)
    );
    commit;

    dbms_scheduler.create_job(
      job_name            => l_job,
      job_type            => 'STORED_PROCEDURE',
      job_action          => 'XXCR_ROLLOUT_PKG.RUN_EXCEL_UPLOAD_JOB',
      number_of_arguments => 5,
      enabled             => false,
      auto_drop           => true,
      comments            => 'App 600 background Customer Excel upload #' || p_import_id || ' for project ' || p_project_id
    );
    l_job_created := true;
    dbms_scheduler.set_job_argument_value(l_job, 1, to_char(p_project_id));
    dbms_scheduler.set_job_argument_value(l_job, 2, to_char(p_import_id));
    dbms_scheduler.set_job_argument_value(l_job, 3, l_sheet);
    dbms_scheduler.set_job_argument_value(l_job, 4, l_ovr_yn);
    dbms_scheduler.set_job_argument_value(l_job, 5, l_user);
    dbms_scheduler.enable(l_job);
    l_job_created := false;

    p_message := 'Large project (' || to_char(l_cust_cnt, 'FM999G999')
                 || ' customers > ' || to_char(l_threshold, 'FM999G999')
                 || '): Customer Excel upload #' || p_import_id || ' passed version checks and started in the background. Live progress updates automatically above.';
  exception
    when others then
      if l_job_created then
        begin
          dbms_scheduler.drop_job(job_name => l_job, force => false);
        exception
          when others then
            null;
        end;
      end if;
      if p_mode = 'BACKGROUND' and p_import_id is not null then
        mark_import_failed(p_import_id, sqlerrm);
      end if;
      if l_bg_claimed and sqlcode <> -27477 then
        clear_bg_progress(p_project_id);
      end if;
      raise;
  end start_or_run_excel_upload;

  ------------------------------------------------------------------------------
  -- 9. Workbook 1: Unified Duplicate & AI Review Workbook (.xlsx) & Reversible Merge
  ------------------------------------------------------------------------------
  function map_dup_action_to_excel(p_action in varchar2) return varchar2 is
  begin
    return case upper(trim(p_action))
             when 'REUSE_EXISTING'     then 'REUSE_SURVIVOR_ADDRESS'
             when 'KEEP_BOTH_OVERRIDE' then 'KEEP_BOTH'
             else upper(trim(p_action))
           end;
  end map_dup_action_to_excel;

  function create_dup_import_header(
    p_project_id        in number,
    p_file_name         in varchar2,
    p_mime_type         in varchar2,
    p_file_blob         in blob,
    p_snapshot_revision in number
  ) return number is
    pragma autonomous_transaction;
    l_id number;
  begin
    insert into xxcr_dup_imports (
      project_id, file_name, mime_type, file_blob, snapshot_revision, status
    ) values (
      p_project_id, p_file_name, p_mime_type, p_file_blob, p_snapshot_revision, 'PARSED'
    ) returning dup_import_id into l_id;
    commit;
    return l_id;
  end create_dup_import_header;

  procedure mark_dup_import_failed(
    p_dup_import_id in number,
    p_err_msg       in varchar2
  ) is
    pragma autonomous_transaction;
  begin
    update xxcr_dup_imports
       set status        = 'FAILED',
           error_message = substr(p_err_msg, 1, 4000)
     where dup_import_id = p_dup_import_id and
           status = 'PARSED';
    commit;
  exception
    when others then
      rollback;
  end mark_dup_import_failed;

  function generate_dup_review_xlsx(p_project_id in number) return blob is
    l_zip         blob;
    l_clob        clob;
    l_buf         varchar2(32767);
    l_proj        xxcr_projects%rowtype;
    l_cust_cnt    pls_integer := 0;
    l_site_cnt    pls_integer := 0;
    l_ct_cnt      pls_integer := 0;
    l_total_cnt   pls_integer := 0;
    l_row_num     pls_integer;
    l_rn          varchar2(15);
    l_addr_min    pls_integer;
    l_addr_max    pls_integer;
    l_su_min      pls_integer;
    l_su_max      pls_integer;

    procedure buf_init is
    begin
      dbms_lob.createtemporary(l_clob, true);
      l_buf := '';
    end buf_init;

    procedure buf_add(p_str in varchar2) is
    begin
      if p_str is null then
        return;
      end if;
      if lengthb(l_buf) + lengthb(p_str) > 31500 then
        dbms_lob.writeappend(l_clob, length(l_buf), l_buf);
        l_buf := p_str;
      else
        l_buf := l_buf || p_str;
      end if;
    end buf_add;

    procedure buf_push_zip(p_path in varchar2) is
      l_part_blob blob;
    begin
      if length(l_buf) > 0 then
        dbms_lob.writeappend(l_clob, length(l_buf), l_buf);
        l_buf := '';
      end if;
      l_part_blob := clob_to_utf8_blob(l_clob);
      apex_zip.add_file(
        p_zipped_blob => l_zip,
        p_file_name   => p_path,
        p_content     => l_part_blob
      );
      dbms_lob.freetemporary(l_part_blob);
      dbms_lob.freetemporary(l_clob);
    end buf_push_zip;

    procedure add_str(p_ref in varchar2, p_val in varchar2, p_style in pls_integer default 0) is
    begin
      if p_val is null then
        if p_style > 0 then
          buf_add('<c r="' || p_ref || '" s="' || p_style || '"/>');
        end if;
      else
        buf_add(
          '<c r="' || p_ref || '"' ||
          case when p_style > 0 then ' s="' || p_style || '"' end ||
          ' t="inlineStr"><is><t xml:space="preserve">' || xml_esc_text(p_val) || '</t></is></c>'
        );
      end if;
    end add_str;

    function fmt_num(p_val in number) return varchar2 is
      l_s varchar2(100);
    begin
      if p_val is null then
        return null;
      end if;
      l_s := rtrim(to_char(p_val, 'FM9999999999999999999990.9999999999', 'NLS_NUMERIC_CHARACTERS=''.,'''), '.');
      if l_s = '-0' then
        return '0';
      end if;
      return l_s;
    end fmt_num;

    procedure add_num(p_ref in varchar2, p_val in number, p_style in pls_integer default 0) is
    begin
      if p_val is null then
        if p_style > 0 then
          buf_add('<c r="' || p_ref || '" s="' || p_style || '"/>');
        end if;
      else
        buf_add(
          '<c r="' || p_ref || '"' ||
          case when p_style > 0 then ' s="' || p_style || '"' end ||
          ' t="n"><v>' || fmt_num(p_val) || '</v></c>'
        );
      end if;
    end add_num;

    function default_decision(p_res_action in varchar2) return varchar2 is
    begin
      if p_res_action is not null and p_res_action <> 'OPEN' then
        return map_dup_action_to_excel(p_res_action);
      end if;
      return 'OPEN';
    end default_decision;

  begin
    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_view_project(p_project_id)) then
      raise_application_error(-20545, 'Select an authorized active conversion project before downloading the Duplicate Review Workbook.');
    end if;
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    select * into l_proj from xxcr_projects where project_id = p_project_id;

    select count(case when entity_level = 'CUSTOMER' then 1 end),
           count(case when entity_level in ('ADDRESS_SITE', 'SITE_USE') then 1 end),
           count(case when entity_level = 'CONTACT' then 1 end),
           count(*)
      into l_cust_cnt, l_site_cnt, l_ct_cnt, l_total_cnt
      from xxcr_duplicates
     where project_id = p_project_id;

    -- 1. [Content_Types].xml
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">');
    buf_add('<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>');
    buf_add('<Default Extension="xml" ContentType="application/xml"/>');
    buf_add('<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>');
    buf_add('<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet4.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('<Override PartName="/xl/worksheets/sheet5.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>');
    buf_add('</Types>');
    buf_push_zip('[Content_Types].xml');

    -- 2. _rels/.rels
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">');
    buf_add('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>');
    buf_add('</Relationships>');
    buf_push_zip('_rels/.rels');

    -- 3. xl/_rels/workbook.xml.rels
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">');
    buf_add('<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>');
    buf_add('<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>');
    buf_add('<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>');
    buf_add('<Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet4.xml"/>');
    buf_add('<Relationship Id="rId5" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet5.xml"/>');
    buf_add('<Relationship Id="rId6" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>');
    buf_add('</Relationships>');
    buf_push_zip('xl/_rels/workbook.xml.rels');

    -- 4. xl/workbook.xml
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">');
    buf_add('<workbookPr date1904="false"/>');
    buf_add('<bookViews><workbookView xWindow="0" yWindow="0" windowWidth="24000" windowHeight="15000"/></bookViews>');
    buf_add('<sheets>');
    buf_add('<sheet name="0_Dup_Summary" sheetId="1" r:id="rId1"/>');
    buf_add('<sheet name="1_Customer_Duplicates" sheetId="2" r:id="rId2"/>');
    buf_add('<sheet name="2_Address_SiteUse_Duplicates" sheetId="3" r:id="rId3"/>');
    buf_add('<sheet name="3_Contact_Duplicates" sheetId="4" r:id="rId4"/>');
    buf_add('<sheet name="_Dup_LOVs" sheetId="5" state="hidden" r:id="rId5"/>');
    buf_add('</sheets>');
    buf_add('<calcPr calcId="191029" fullCalcOnLoad="1"/>');
    buf_add('</workbook>');
    buf_push_zip('xl/workbook.xml');

    -- 5. xl/styles.xml
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<numFmts count="2">');
    buf_add('<numFmt numFmtId="164" formatCode="#,##0.00"/>');
    buf_add('<numFmt numFmtId="165" formatCode="#,##0"/>');
    buf_add('</numFmts>');
    buf_add('<fonts count="5">');
    buf_add('<font><sz val="10"/><color rgb="FF202124"/><name val="Calibri"/></font>');
    buf_add('<font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>');
    buf_add('<font><b/><sz val="10"/><color rgb="FF1F1F1F"/><name val="Calibri"/></font>');
    buf_add('<font><b/><sz val="10"/><color rgb="FF174EA6"/><name val="Calibri"/></font>');
    buf_add('<font><sz val="10"/><color rgb="FF5F6368"/><name val="Calibri"/></font>');
    buf_add('</fonts>');
    buf_add('<fills count="6">');
    buf_add('<fill><patternFill patternType="none"/></fill>');
    buf_add('<fill><patternFill patternType="gray125"/></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FF1B365D"/></patternFill></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FFFFF8E1"/></patternFill></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FFE8F0FE"/></patternFill></fill>');
    buf_add('<fill><patternFill patternType="solid"><fgColor rgb="FFF1F3F4"/></patternFill></fill>');
    buf_add('</fills>');
    buf_add('<borders count="2">');
    buf_add('<border><left/><right/><top/><bottom/><diagonal/></border>');
    buf_add('<border><left style="thin"><color rgb="FFDADCE0"/></left><right style="thin"><color rgb="FFDADCE0"/></right><top style="thin"><color rgb="FFDADCE0"/></top><bottom style="thin"><color rgb="FFDADCE0"/></bottom><diagonal/></border>');
    buf_add('</borders>');
    buf_add('<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>');
    buf_add('<cellXfs count="7">');
    buf_add('<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>');
    buf_add('<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('<xf numFmtId="0" fontId="2" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('<xf numFmtId="0" fontId="3" fillId="4" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>');
    buf_add('<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>');
    buf_add('<xf numFmtId="0" fontId="4" fillId="5" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>');
    buf_add('</cellXfs>');
    buf_add('<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>');
    buf_add('</styleSheet>');
    buf_push_zip('xl/styles.xml');

    -- =========================================================================
    -- Sheet 1: 0_Dup_Summary (Project Marker B1, Snapshot Revision B2, KPIs)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="32" customWidth="1"/>');
    buf_add('<col min="2" max="2" width="24" customWidth="1"/>');
    buf_add('<col min="3" max="7" width="18" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Duplicate Review Spreadsheet', 1);
    add_str('B1', l_proj.project_code, 1);
    add_str('C1', 'From: ' || l_proj.src_ou_name, 1);
    add_str('D1', 'Moving To: ' || nvl(l_proj.tgt_ou_name, 'Not Set Yet') || ' | Company Code (BSV): ' || nvl(l_proj.tgt_bsv, 'Not Set Yet'), 1);
    add_str('E1', 'Downloaded: ' || to_char(systimestamp, 'YYYY-MM-DD HH24:MI'), 1);
    buf_add('</row>');
    buf_add('<row r="2">');
    add_str('A2', 'File Version (Leave B1 & B2 alone)', 3);
    add_num('B2', nvl(l_proj.snapshot_revision, 1), 3);
    add_str('C2', 'Possible Duplicates Found: ' || l_total_cnt, 3);
    buf_add('</row>');
    buf_add('<row r="4">');
    add_str('A4', 'STEP 1 - REVIEW TABS 1 TO 3:', 2);
    add_str('B4', 'Compare each possible duplicate (left) against the main record we recommend keeping (right). Only edit the yellow "Final_User_Decision" and "Reviewer_Notes" columns.');
    buf_add('</row>');
    buf_add('<row r="5">');
    add_str('A5', 'STEP 2 - PICK A DECISION:', 2);
    add_str('B5', 'Open rows start as OPEN in Final_User_Decision. Suggestions appear only in Recommended_Decision. '
      || 'Use the dropdown to choose EXCLUDE_DUPLICATE, REUSE_SURVIVOR_ADDRESS (Tab 2 addresses only), or KEEP_BOTH.');
    buf_add('</row>');
    buf_add('<row r="6">');
    add_str('A6', 'STEP 3 - SAVE & UPLOAD BACK:', 2);
    add_str('B6', 'Save this Excel file and upload it on "2. Find Duplicates" in the app. '
      || 'For rows that start OPEN, only decisions you change from OPEN are applied. '
      || 'To undo a previously applied choice, set the decision to OPEN and upload again.');
    buf_add('</row>');
    buf_add('<row r="7">');
    add_str('A7', 'ABOUT OPTIONAL AI HELP:', 2);
    add_str('B7', 'If AI Check was run, AI notes appear as advice only (AI never changes your data on its own). Personal contacts and bank/payment info are never sent to AI.');
    buf_add('</row>');

    buf_add('<row r="9">');
    add_str('A9', 'Record Type', 1);
    add_str('B9', 'Total Pairs', 1);
    add_str('C9', 'Found by Rules', 1);
    add_str('D9', 'Rules + AI', 1);
    add_str('E9', 'Found by AI Only', 1);
    add_str('F9', 'Applied', 1);
    add_str('G9', 'Still Open', 1);
    buf_add('</row>');

    l_row_num := 9;
    for r_kpi in (
      select entity_level,
             count(*) as total_cnt,
             count(case when detection_source = 'SQL' then 1 end) as sql_cnt,
             count(case when detection_source = 'SQL+AI' then 1 end) as sql_ai_cnt,
             count(case when detection_source = 'AI_ONLY' then 1 end) as ai_only_cnt,
             count(case when merged_yn = 'Y' then 1 end) as merged_cnt,
             count(case when resolution_action = 'OPEN' then 1 end) as open_cnt
        from xxcr_duplicates
       where project_id = p_project_id
       group by entity_level
       order by decode(entity_level, 'CUSTOMER', 1, 'ADDRESS_SITE', 2, 'SITE_USE', 3, 'CONTACT', 4, 5)
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_str('A' || l_rn, r_kpi.entity_level, 6);
      add_num('B' || l_rn, r_kpi.total_cnt, 5);
      add_num('C' || l_rn, r_kpi.sql_cnt, 5);
      add_num('D' || l_rn, r_kpi.sql_ai_cnt, 5);
      add_num('E' || l_rn, r_kpi.ai_only_cnt, 5);
      add_num('F' || l_rn, r_kpi.merged_cnt, 5);
      add_num('G' || l_rn, r_kpi.open_cnt, 5);
      buf_add('</row>');
    end loop;

    buf_add('</sheetData>');
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet1.xml');

    -- =========================================================================
    -- Sheet 2: 1_Customer_Duplicates
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView tabSelected="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="12" customWidth="1"/>');
    buf_add('<col min="2" max="5" width="16" customWidth="1"/>');
    buf_add('<col min="6" max="20" width="22" customWidth="1"/>');
    buf_add('<col min="21" max="23" width="24" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Dup_ID', 1);
    add_str('B1', 'Entity_Level', 1);
    add_str('C1', 'Detection_Source', 1);
    add_str('D1', 'SQL_Rule', 1);
    add_str('E1', 'SQL_Score_%', 1);
    add_str('F1', 'Cand_Stg_ID', 1);
    add_str('G1', 'Cand_Account_#', 1);
    add_str('H1', 'Cand_Party_Name', 1);
    add_str('I1', 'Cand_Tax_ID', 1);
    add_str('J1', 'Cand_Open_AR', 1);
    add_str('K1', 'Cand_36m_Trx', 1);
    add_str('L1', 'Surv_Stg_ID', 1);
    add_str('M1', 'Surv_Account_#', 1);
    add_str('N1', 'Surv_Party_Name', 1);
    add_str('O1', 'Surv_Tax_ID', 1);
    add_str('P1', 'Surv_Open_AR', 1);
    add_str('Q1', 'Surv_36m_Trx', 1);
    add_str('R1', 'AI_Verdict', 1);
    add_str('S1', 'AI_Confidence_%', 1);
    add_str('T1', 'AI_Reasoning', 1);
    add_str('U1', 'Recommended_Decision', 1);
    add_str('V1', 'Final_User_Decision', 1);
    add_str('W1', 'Reviewer_Notes', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select d.dup_id, d.entity_level, d.detection_source, d.match_rule, d.similarity_score,
             d.stg_row_id, d.matched_stg_id,
             c1.tgt_account_number as cand_acct, c1.tgt_party_name as cand_name, c1.tgt_tax_reference as cand_tax,
             nvl(d.dup_open_ar_amt, 0) as cand_ar, nvl(d.dup_activity_cnt, 0) as cand_trx,
             c2.tgt_account_number as surv_acct, c2.tgt_party_name as surv_name, c2.tgt_tax_reference as surv_tax,
             nvl(d.survivor_open_ar_amt, 0) as surv_ar, nvl(d.survivor_activity_cnt, 0) as surv_trx,
             ai.verdict as ai_verdict, ai.confidence as ai_conf,
             trim(ai.reason || case when ai.guard_note is not null then ' [' || ai.guard_note || ']' end) as ai_reason,
             d.recommended_action, d.resolution_action, d.resolution_note
        from xxcr_duplicates d
        left join xxcr_stg_customers c1 on c1.stg_cust_id = d.stg_row_id
        left join xxcr_stg_customers c2 on c2.stg_cust_id = d.matched_stg_id
        left join xxcr_ai_dup_suggestions ai
          on ai.project_id = d.project_id
         and ai.entity_level = d.entity_level
         and ai.stg_row_id = d.stg_row_id
         and ai.matched_stg_id = d.matched_stg_id
       where d.project_id = p_project_id
         and d.entity_level = 'CUSTOMER'
       order by decode(d.detection_source, 'AI_ONLY', 1, 'SQL+AI', 2, 3), d.similarity_score desc, d.dup_id
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.dup_id, 6);
      add_str('B' || l_rn, r.entity_level);
      add_str('C' || l_rn, r.detection_source, 3);
      add_str('D' || l_rn, r.match_rule);
      add_num('E' || l_rn, r.similarity_score, 5);
      add_num('F' || l_rn, r.stg_row_id, 6);
      add_str('G' || l_rn, r.cand_acct);
      add_str('H' || l_rn, r.cand_name);
      add_str('I' || l_rn, r.cand_tax);
      add_num('J' || l_rn, r.cand_ar, 4);
      add_num('K' || l_rn, r.cand_trx, 5);
      add_num('L' || l_rn, r.matched_stg_id, 6);
      add_str('M' || l_rn, r.surv_acct);
      add_str('N' || l_rn, r.surv_name);
      add_str('O' || l_rn, r.surv_tax);
      add_num('P' || l_rn, r.surv_ar, 4);
      add_num('Q' || l_rn, r.surv_trx, 5);
      add_str('R' || l_rn, r.ai_verdict);
      add_num('S' || l_rn, r.ai_conf, 5);
      add_str('T' || l_rn, r.ai_reason);
      add_str('U' || l_rn, map_dup_action_to_excel(r.recommended_action), 3);
      add_str('V' || l_rn, default_decision(r.resolution_action), 2);
      add_str('W' || l_rn, r.resolution_note, 2);
      buf_add('</row>');
    end loop;

    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:W' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<dataValidations count="1">');
      buf_add('<dataValidation type="list" allowBlank="0" showErrorMessage="1" sqref="V2:V' || l_row_num || '"><formula1>''_Dup_LOVs''!$A$2:$A$4</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet2.xml');

    -- =========================================================================
    -- Sheet 3: 2_Address_SiteUse_Duplicates
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView tabSelected="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="12" customWidth="1"/>');
    buf_add('<col min="2" max="6" width="16" customWidth="1"/>');
    buf_add('<col min="7" max="7" width="32" customWidth="1"/>');
    buf_add('<col min="8" max="20" width="24" customWidth="1"/>');
    buf_add('<col min="21" max="24" width="24" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Dup_ID', 1);
    add_str('B1', 'Entity_Level', 1);
    add_str('C1', 'Detection_Source', 1);
    add_str('D1', 'SQL_Rule', 1);
    add_str('E1', 'SQL_Score_%', 1);
    add_str('F1', 'Account_#', 1);
    add_str('G1', 'Party_Name', 1);
    add_str('H1', 'Cand_Stg_ID', 1);
    add_str('I1', 'Cand_Site_Ref', 1);
    add_str('J1', 'Cand_Detail', 1);
    add_str('K1', 'Cand_Open_AR', 1);
    add_str('L1', 'Cand_36m_Trx_SO', 1);
    add_str('M1', 'Surv_Stg_ID', 1);
    add_str('N1', 'Surv_Site_Ref', 1);
    add_str('O1', 'Surv_Detail', 1);
    add_str('P1', 'Surv_Open_AR', 1);
    add_str('Q1', 'Surv_36m_Trx_SO', 1);
    add_str('R1', 'AI_Verdict', 1);
    add_str('S1', 'AI_Confidence_%', 1);
    add_str('T1', 'AI_Reasoning', 1);
    add_str('U1', 'Recommended_Decision', 1);
    add_str('V1', 'Final_User_Decision', 1);
    add_str('W1', 'Reviewer_Notes', 1);
    add_str('X1', 'Current_Merged_Status', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select d.dup_id, d.entity_level, d.detection_source, d.match_rule, d.similarity_score,
             d.account_number, c.tgt_party_name as party_name,
             d.stg_row_id, d.site_ref_code, d.source_display,
             nvl(d.dup_open_ar_amt, 0) as cand_ar, nvl(d.dup_activity_cnt, 0) as cand_act,
             d.matched_stg_id,
             coalesce(s2.site_ref_code, u2.site_ref_code) as surv_site_ref,
             d.matched_display,
             nvl(d.survivor_open_ar_amt, 0) as surv_ar, nvl(d.survivor_activity_cnt, 0) as surv_act,
             ai.verdict as ai_verdict, ai.confidence as ai_conf,
             trim(ai.reason || case when ai.guard_note is not null then ' [' || ai.guard_note || ']' end) as ai_reason,
             d.recommended_action, d.resolution_action, d.resolution_note, d.merged_yn
        from xxcr_duplicates d
        left join xxcr_stg_sites s1
          on d.entity_level = 'ADDRESS_SITE'
         and s1.stg_site_id = d.stg_row_id
        left join xxcr_stg_site_uses u1
          on d.entity_level = 'SITE_USE'
         and u1.stg_site_use_id = d.stg_row_id
        left join xxcr_stg_customers c
          on c.stg_cust_id = coalesce(s1.stg_cust_id, u1.stg_cust_id)
        left join xxcr_stg_sites s2
          on d.entity_level = 'ADDRESS_SITE'
         and s2.stg_site_id = d.matched_stg_id
        left join xxcr_stg_site_uses u2
          on d.entity_level = 'SITE_USE'
         and u2.stg_site_use_id = d.matched_stg_id
        left join xxcr_ai_dup_suggestions ai
          on ai.project_id = d.project_id
         and ai.entity_level = d.entity_level
         and ai.stg_row_id = d.stg_row_id
         and ai.matched_stg_id = d.matched_stg_id
       where d.project_id = p_project_id
         and d.entity_level in ('ADDRESS_SITE', 'SITE_USE')
       order by decode(d.entity_level, 'ADDRESS_SITE', 1, 2), d.account_number, d.similarity_score desc, d.dup_id
    ) loop
      l_row_num := l_row_num + 1;
      if r.entity_level = 'ADDRESS_SITE' then
        l_addr_min := coalesce(l_addr_min, l_row_num);
        l_addr_max := l_row_num;
      else
        l_su_min := coalesce(l_su_min, l_row_num);
        l_su_max := l_row_num;
      end if;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.dup_id, 6);
      add_str('B' || l_rn, r.entity_level);
      add_str('C' || l_rn, r.detection_source, 3);
      add_str('D' || l_rn, r.match_rule);
      add_num('E' || l_rn, r.similarity_score, 5);
      add_str('F' || l_rn, r.account_number);
      add_str('G' || l_rn, r.party_name);
      add_num('H' || l_rn, r.stg_row_id, 6);
      add_str('I' || l_rn, r.site_ref_code);
      add_str('J' || l_rn, r.source_display);
      add_num('K' || l_rn, r.cand_ar, 4);
      add_num('L' || l_rn, r.cand_act, 5);
      add_num('M' || l_rn, r.matched_stg_id, 6);
      add_str('N' || l_rn, r.surv_site_ref);
      add_str('O' || l_rn, r.matched_display);
      add_num('P' || l_rn, r.surv_ar, 4);
      add_num('Q' || l_rn, r.surv_act, 5);
      add_str('R' || l_rn, r.ai_verdict);
      add_num('S' || l_rn, r.ai_conf, 5);
      add_str('T' || l_rn, r.ai_reason);
      add_str('U' || l_rn, map_dup_action_to_excel(r.recommended_action), 3);
      add_str('V' || l_rn, default_decision(r.resolution_action), 2);
      add_str('W' || l_rn, r.resolution_note, 2);
      add_str('X' || l_rn, case when r.merged_yn = 'Y' then 'MERGED (' || map_dup_action_to_excel(r.resolution_action) || ')' else 'OPEN' end);
      buf_add('</row>');
    end loop;

    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:X' || greatest(l_row_num, 2) || '"/>');
    if l_addr_min is not null or l_su_min is not null then
      buf_add('<dataValidations count="' ||
              (case when l_addr_min is not null then 1 else 0 end +
               case when l_su_min is not null then 1 else 0 end) || '">');
      if l_addr_min is not null then
        buf_add('<dataValidation type="list" allowBlank="0" showErrorMessage="1" sqref="V' ||
                l_addr_min || ':V' || l_addr_max || '"><formula1>''_Dup_LOVs''!$B$2:$B$5</formula1></dataValidation>');
      end if;
      if l_su_min is not null then
        buf_add('<dataValidation type="list" allowBlank="0" showErrorMessage="1" sqref="V' ||
                l_su_min || ':V' || l_su_max || '"><formula1>''_Dup_LOVs''!$A$2:$A$4</formula1></dataValidation>');
      end if;
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet3.xml');

    -- =========================================================================
    -- Sheet 4: 3_Contact_Duplicates
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetViews><sheetView tabSelected="0" workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>');
    buf_add('<cols>');
    buf_add('<col min="1" max="1" width="12" customWidth="1"/>');
    buf_add('<col min="2" max="5" width="16" customWidth="1"/>');
    buf_add('<col min="6" max="6" width="32" customWidth="1"/>');
    buf_add('<col min="7" max="19" width="22" customWidth="1"/>');
    buf_add('<col min="20" max="24" width="24" customWidth="1"/>');
    buf_add('</cols>');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'Dup_ID', 1);
    add_str('B1', 'Entity_Level', 1);
    add_str('C1', 'Detection_Source', 1);
    add_str('D1', 'SQL_Rule', 1);
    add_str('E1', 'Account_#', 1);
    add_str('F1', 'Party_Name', 1);
    add_str('G1', 'Site_Ref', 1);
    add_str('H1', 'Cand_Stg_ID', 1);
    add_str('I1', 'Cand_Contact_Ref', 1);
    add_str('J1', 'Cand_Name', 1);
    add_str('K1', 'Cand_Email', 1);
    add_str('L1', 'Cand_Phone_Mobile', 1);
    add_str('M1', 'Cand_Responsibilities', 1);
    add_str('N1', 'Surv_Stg_ID', 1);
    add_str('O1', 'Surv_Contact_Ref', 1);
    add_str('P1', 'Surv_Name', 1);
    add_str('Q1', 'Surv_Email', 1);
    add_str('R1', 'Surv_Phone_Mobile', 1);
    add_str('S1', 'Surv_Responsibilities', 1);
    add_str('T1', 'Match_Classification', 1);
    add_str('U1', 'Recommended_Decision', 1);
    add_str('V1', 'Final_User_Decision', 1);
    add_str('W1', 'Reviewer_Notes', 1);
    add_str('X1', 'Current_Merged_Status', 1);
    buf_add('</row>');

    l_row_num := 1;
    for r in (
      select d.dup_id, d.entity_level, d.detection_source, d.match_rule,
             d.account_number, c.tgt_party_name as party_name,
             d.site_ref_code, d.stg_row_id, d.matched_stg_id,
             ct1.contact_ref_code as cand_contact_ref,
             trim(ct1.tgt_first_name || ' ' || ct1.tgt_last_name) as cand_name,
             ct1.tgt_email_address as cand_email,
             trim(ct1.tgt_phone_number || case when ct1.tgt_mobile_number is not null then ' / ' || ct1.tgt_mobile_number end) as cand_phone,
             ct1.tgt_responsibilities as cand_resp,
             ct2.contact_ref_code as surv_contact_ref,
             trim(ct2.tgt_first_name || ' ' || ct2.tgt_last_name) as surv_name,
             ct2.tgt_email_address as surv_email,
             trim(ct2.tgt_phone_number || case when ct2.tgt_mobile_number is not null then ' / ' || ct2.tgt_mobile_number end) as surv_phone,
             ct2.tgt_responsibilities as surv_resp,
             d.recommended_action, d.resolution_action, d.resolution_note, d.merged_yn
        from xxcr_duplicates d
        left join xxcr_stg_contacts ct1 on ct1.stg_contact_id = d.stg_row_id
        left join xxcr_stg_customers c on c.stg_cust_id = ct1.stg_cust_id
        left join xxcr_stg_contacts ct2 on ct2.stg_contact_id = d.matched_stg_id
       where d.project_id = p_project_id
         and d.entity_level = 'CONTACT'
       order by decode(d.recommended_action, 'KEEP_BOTH_OVERRIDE', 1, 2), d.account_number, d.dup_id
    ) loop
      l_row_num := l_row_num + 1;
      l_rn := to_char(l_row_num);
      buf_add('<row r="' || l_rn || '">');
      add_num('A' || l_rn, r.dup_id, 6);
      add_str('B' || l_rn, r.entity_level);
      add_str('C' || l_rn, r.detection_source, 3);
      add_str('D' || l_rn, r.match_rule);
      add_str('E' || l_rn, r.account_number);
      add_str('F' || l_rn, r.party_name);
      add_str('G' || l_rn, r.site_ref_code);
      add_num('H' || l_rn, r.stg_row_id, 6);
      add_str('I' || l_rn, r.cand_contact_ref);
      add_str('J' || l_rn, r.cand_name);
      add_str('K' || l_rn, r.cand_email);
      add_str('L' || l_rn, r.cand_phone);
      add_str('M' || l_rn, r.cand_resp);
      add_num('N' || l_rn, r.matched_stg_id, 6);
      add_str('O' || l_rn, r.surv_contact_ref);
      add_str('P' || l_rn, r.surv_name);
      add_str('Q' || l_rn, r.surv_email);
      add_str('R' || l_rn, r.surv_phone);
      add_str('S' || l_rn, r.surv_resp);
      add_str('T' || l_rn, case
        when r.match_rule = 'SHARED_EMAIL_DIFF_PERSON' then 'SHARED_EMAIL_DIFF_PERSON'
        when r.recommended_action = 'EXCLUDE_DUPLICATE' then 'SAME_PERSON_CLONE'
        else 'REVIEW_DIFF_PHONE_OR_RESP'
      end);
      add_str('U' || l_rn, map_dup_action_to_excel(r.recommended_action), 3);
      add_str('V' || l_rn, default_decision(r.resolution_action), 2);
      add_str('W' || l_rn, r.resolution_note, 2);
      add_str('X' || l_rn, case when r.merged_yn = 'Y' then 'MERGED (' || map_dup_action_to_excel(r.resolution_action) || ')' else 'OPEN' end);
      buf_add('</row>');
    end loop;

    buf_add('</sheetData>');
    buf_add('<autoFilter ref="A1:X' || greatest(l_row_num, 2) || '"/>');
    if l_row_num >= 2 then
      buf_add('<dataValidations count="1">');
      buf_add('<dataValidation type="list" allowBlank="0" showErrorMessage="1" sqref="V2:V' || l_row_num || '"><formula1>''_Dup_LOVs''!$A$2:$A$4</formula1></dataValidation>');
      buf_add('</dataValidations>');
    end if;
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet4.xml');

    -- =========================================================================
    -- Sheet 5: _Dup_LOVs (Hidden Excel Dropdown Lists)
    -- =========================================================================
    buf_init;
    buf_add('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    buf_add('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    buf_add('<sheetData>');
    buf_add('<row r="1">');
    add_str('A1', 'STD_DECISIONS', 1);
    add_str('B1', 'SITE_DECISIONS', 1);
    buf_add('</row>');
    buf_add('<row r="2">');
    add_str('A2', 'EXCLUDE_DUPLICATE');
    add_str('B2', 'EXCLUDE_DUPLICATE');
    buf_add('</row>');
    buf_add('<row r="3">');
    add_str('A3', 'KEEP_BOTH');
    add_str('B3', 'REUSE_SURVIVOR_ADDRESS');
    buf_add('</row>');
    buf_add('<row r="4">');
    add_str('A4', 'OPEN');
    add_str('B4', 'KEEP_BOTH');
    buf_add('</row>');
    buf_add('<row r="5">');
    add_str('B5', 'OPEN');
    buf_add('</row>');
    buf_add('</sheetData>');
    buf_add('</worksheet>');
    buf_push_zip('xl/worksheets/sheet5.xml');

    apex_zip.finish(p_zipped_blob => l_zip);

    xxcr_security_pkg.log_security_event(
      p_event_code => 'WORKBOOK_DOWNLOADED',
      p_project_id => p_project_id,
      p_details    => 'Type=DUP_REVIEW; SnapshotRev=' || nvl(l_proj.snapshot_revision, 1)
                      || '; Pairs=' || l_total_cnt
                      || ' (Cust=' || l_cust_cnt || ', Site/SU=' || l_site_cnt || ', Contact=' || l_ct_cnt || ')'
    );

    record_workbook_download(p_project_id, 'DUP');

    return l_zip;
  end generate_dup_review_xlsx;

  procedure verify_dup_xlsx_summary(
    p_proj              in  xxcr_projects%rowtype,
    p_file_name         in  varchar2,
    p_file_blob         in  blob,
    p_override_stale_yn in  varchar2 default 'N',
    p_file_rev          out number
  ) is
    l_sum_found boolean := false;
    l_file_code varchar2(4000);
    l_file_rev  number;
  begin
    p_file_rev := null;

    if p_file_blob is null or dbms_lob.getlength(p_file_blob) = 0 then
      raise_application_error(-20544, 'Uploaded file is empty. Please upload a valid .xlsx Duplicate Review Workbook downloaded from Step 2.');
    end if;

    if lower(trim(nvl(p_file_name, ''))) not like '%.xlsx' then
      raise_application_error(-20544, 'Only Excel (.xlsx) workbooks downloaded from Step 2 are accepted for Duplicate Review upload.');
    end if;

    for r_sum in (
      select sheet_file_name
        from table(apex_data_parser.get_xlsx_worksheets(p_content => p_file_blob))
       where upper(sheet_display_name) like '0%DUP%SUMMARY%'
       fetch first 1 row only
    ) loop
      l_sum_found := true;
      begin
        for r_s in (
          select line_number, col002
            from table(apex_data_parser.parse(
                   p_content         => p_file_blob,
                   p_file_name       => p_file_name,
                   p_xlsx_sheet_name => r_sum.sheet_file_name,
                   p_max_rows        => 2
                 ))
        ) loop
          if r_s.line_number = 1 then
            l_file_code := trim(r_s.col002);
          elsif r_s.line_number = 2 then
            l_file_rev := to_number(trim(r_s.col002) default null on conversion error);
          end if;
        end loop;
      exception
        when others then
          if sqlcode = -20987 and lower(sqlerrm) like '%no data found in worksheet%' then
            null;
          else
            raise;
          end if;
      end;
    end loop;

    if not l_sum_found or l_file_code is null then
      raise_application_error(
        -20544,
        'Invalid Duplicate Review Workbook: Missing 0_Dup_Summary worksheet or blank project marker in cell B1. Download a fresh Workbook 1 from Page 40.'
      );
    end if;

    if upper(l_file_code) <> upper(p_proj.project_code) then
      raise_application_error(
        -20401,
        'Project Mismatch: Uploaded Duplicate Review Workbook belongs to project "' || l_file_code
        || '", whereas your Active Project in APEX is "' || p_proj.project_code || '".'
      );
    end if;

    if (l_file_rev is null or l_file_rev <> nvl(p_proj.snapshot_revision, 1))
       and upper(trim(nvl(p_override_stale_yn, 'N'))) <> 'Y' then
      raise_application_error(
        -20547,
        'Stale Duplicate Review Workbook: Exported at Snapshot Revision ' || nvl(to_char(l_file_rev), 'UNKNOWN')
        || ', but current project Snapshot Revision is ' || nvl(p_proj.snapshot_revision, 1)
        || '. Download a fresh Workbook 1 or tick "Override Stale Snapshot Revision Check" to force merge.'
      );
    end if;

    p_file_rev := l_file_rev;
  end verify_dup_xlsx_summary;

  procedure exec_dup_upload_core(
    p_project_id             in  number,
    p_file_name              in  varchar2,
    p_mime_type              in  varchar2,
    p_file_blob              in  blob,
    p_override_stale_yn      in  varchar2 default 'N',
    p_dup_import_id          out number,
    p_merged_cnt             out number,
    p_reversed_cnt           out number,
    p_error_cnt              out number,
    p_existing_dup_import_id in  number   default null
  ) is
    l_proj              xxcr_projects%rowtype;
    l_dup_imp_id        number;
    l_rows_parsed       number := 0;
    l_recognized_sheets pls_integer := 0;
    l_err_buf           varchar2(4000);
    l_file_rev          number;

    type t_col_arr is varray(30) of varchar2(4000);
    type t_hdr_map is table of pls_integer index by varchar2(100);
    type t_seen_id_map is table of pls_integer index by varchar2(40);
    l_seen_dups t_seen_id_map;
    type r_sheet_rec is record (
      sheet_display_name varchar2(4000),
      sheet_file_name    varchar2(4000),
      sheet_sequence     number
    );
    type t_sheet_tab is table of r_sheet_rec;
    l_sheets t_sheet_tab := t_sheet_tab();

    function norm_hdr(p_hdr in varchar2) return varchar2 is
    begin
      return trim(both '_' from regexp_replace(upper(nvl(p_hdr, '')), '[^A-Z0-9]+', '_'));
    end norm_hdr;

    function get_cell(
      p_cols in t_col_arr,
      p_map  in t_hdr_map,
      p_key1 in varchar2,
      p_key2 in varchar2 default null
    ) return varchar2 is
    begin
      if p_key1 is not null and p_map.exists(p_key1) then
        return trim(p_cols(p_map(p_key1)));
      elsif p_key2 is not null and p_map.exists(p_key2) then
        return trim(p_cols(p_map(p_key2)));
      end if;
      return null;
    end get_cell;
  begin
    p_dup_import_id := null;
    p_merged_cnt    := 0;
    p_reversed_cnt  := 0;
    p_error_cnt     := 0;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_edit_data(p_project_id)) then
      raise_application_error(-20545, 'Data Steward or Rollout Administrator access on an active project is required to upload a Duplicate Review Workbook.');
    end if;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    select * into l_proj from xxcr_projects where project_id = p_project_id for update;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    -- Fail-closed check of 0_Dup_Summary!B1 (PROJECT_CODE) and B2 (SNAPSHOT_REVISION)
    verify_dup_xlsx_summary(
      p_proj              => l_proj,
      p_file_name         => p_file_name,
      p_file_blob         => p_file_blob,
      p_override_stale_yn => p_override_stale_yn,
      p_file_rev          => l_file_rev
    );

    if p_existing_dup_import_id is not null then
      l_dup_imp_id := p_existing_dup_import_id;
    else
      l_dup_imp_id := create_dup_import_header(
        p_project_id        => p_project_id,
        p_file_name         => p_file_name,
        p_mime_type         => p_mime_type,
        p_file_blob         => p_file_blob,
        p_snapshot_revision => l_file_rev
      );
    end if;
    p_dup_import_id := l_dup_imp_id;

    select sheet_display_name, sheet_file_name, sheet_sequence
      bulk collect into l_sheets
      from table(apex_data_parser.get_xlsx_worksheets(p_content => p_file_blob))
     where upper(sheet_display_name) not like '0%SUMMARY%'
       and upper(sheet_display_name) not like '\_%' escape '\'
     order by sheet_sequence;

    for si in 1 .. l_sheets.count loop
      if g_active_bg_job_type is not null then
        set_bg_progress(
          p_project_id,
          g_active_bg_job_type,
          'Parsing worksheet ' || si || ' of ' || l_sheets.count || ' (' || l_sheets(si).sheet_display_name || ')...'
        );
      end if;
      declare
        r_sheet r_sheet_rec := l_sheets(si);
        l_hdrs  t_col_arr;
        l_map   t_hdr_map;
      begin
        begin
          for r_h in (
            select col001, col002, col003, col004, col005, col006, col007, col008, col009, col010,
                   col011, col012, col013, col014, col015, col016, col017, col018, col019, col020,
                   col021, col022, col023, col024, col025, col026, col027, col028, col029, col030
              from table(apex_data_parser.parse(
                     p_content         => p_file_blob,
                     p_file_name       => p_file_name,
                     p_xlsx_sheet_name => r_sheet.sheet_file_name,
                     p_max_rows        => 1
                   ))
          ) loop
            l_hdrs := t_col_arr(
              r_h.col001, r_h.col002, r_h.col003, r_h.col004, r_h.col005, r_h.col006, r_h.col007, r_h.col008, r_h.col009, r_h.col010,
              r_h.col011, r_h.col012, r_h.col013, r_h.col014, r_h.col015, r_h.col016, r_h.col017, r_h.col018, r_h.col019, r_h.col020,
              r_h.col021, r_h.col022, r_h.col023, r_h.col024, r_h.col025, r_h.col026, r_h.col027, r_h.col028, r_h.col029, r_h.col030
            );
            for k in 1 .. 30 loop
              if norm_hdr(l_hdrs(k)) is not null then
                l_map(norm_hdr(l_hdrs(k))) := k;
              end if;
            end loop;
          end loop;
        exception
          when others then
            if sqlcode = -20987 and lower(sqlerrm) like '%no data found in worksheet%' then
              null;
            else
              raise;
            end if;
        end;

        if l_map.exists('DUP_ID') and (l_map.exists('FINAL_USER_DECISION') or l_map.exists('RESOLUTION_ACTION')) then
          l_recognized_sheets := l_recognized_sheets + 1;
          begin
            for r_d in (
              select line_number,
                     col001, col002, col003, col004, col005, col006, col007, col008, col009, col010,
                     col011, col012, col013, col014, col015, col016, col017, col018, col019, col020,
                     col021, col022, col023, col024, col025, col026, col027, col028, col029, col030
                from table(apex_data_parser.parse(
                       p_content         => p_file_blob,
                       p_file_name       => p_file_name,
                       p_xlsx_sheet_name => r_sheet.sheet_file_name,
                       p_skip_rows       => 1
                     ))
            ) loop
              declare
                l_vals     t_col_arr := t_col_arr(
                  r_d.col001, r_d.col002, r_d.col003, r_d.col004, r_d.col005, r_d.col006, r_d.col007, r_d.col008, r_d.col009, r_d.col010,
                  r_d.col011, r_d.col012, r_d.col013, r_d.col014, r_d.col015, r_d.col016, r_d.col017, r_d.col018, r_d.col019, r_d.col020,
                  r_d.col021, r_d.col022, r_d.col023, r_d.col024, r_d.col025, r_d.col026, r_d.col027, r_d.col028, r_d.col029, r_d.col030
                );
                l_dup_id       number;
                l_entity_level varchar2(4000);
                l_cand_stg_id  number;
                l_surv_stg_id  number;
                l_has_pair     boolean;
                l_raw_dec      varchar2(100);
                l_int_dec      varchar2(40);
                l_note         varchar2(500);
                l_found        boolean := false;

                procedure apply_dup_match(
                  p_dup_id       in number,
                  p_entity_level in varchar2,
                  p_cur_action   in varchar2,
                  p_cur_note     in varchar2
                ) is
                begin
                  l_found := true;
                  if l_seen_dups.exists(to_char(p_dup_id)) then
                    raise_application_error(
                      -20541,
                      'Row ' || r_d.line_number || ' (' || r_sheet.sheet_display_name || '): Duplicate Dup_ID ' || p_dup_id
                      || ' in uploaded workbook (already processed on row ' || l_seen_dups(to_char(p_dup_id)) || ').'
                    );
                  end if;
                  l_seen_dups(to_char(p_dup_id)) := r_d.line_number;
                  if l_int_dec = 'REUSE_EXISTING' and p_entity_level <> 'ADDRESS_SITE' then
                    raise_application_error(
                      -20542,
                      'Row ' || r_d.line_number || ' (Dup_ID ' || p_dup_id
                      || '): REUSE_SURVIVOR_ADDRESS is only supported on ADDRESS_SITE rows (not ' || p_entity_level || ').'
                    );
                  end if;

                  if l_int_dec <> p_cur_action
                     or nvl(trim(l_note), '~') <> nvl(trim(p_cur_note), '~') then
                    resolve_duplicate(
                      p_dup_id => p_dup_id,
                      p_action => l_int_dec,
                      p_note   => l_note,
                      p_rescan => false
                    );
                    update xxcr_duplicates
                       set last_dup_import_id = l_dup_imp_id
                     where dup_id = p_dup_id;

                    if p_cur_action in ('EXCLUDE_DUPLICATE', 'REUSE_EXISTING')
                       and l_int_dec in ('OPEN', 'KEEP_BOTH_OVERRIDE') then
                      p_reversed_cnt := p_reversed_cnt + 1;
                    else
                      p_merged_cnt := p_merged_cnt + 1;
                    end if;
                  end if;
                end apply_dup_match;
              begin
                l_dup_id := to_number(get_cell(l_vals, l_map, 'DUP_ID') default null on conversion error);
                l_entity_level := upper(trim(get_cell(l_vals, l_map, 'ENTITY_LEVEL')));
                l_cand_stg_id := to_number(get_cell(l_vals, l_map, 'CAND_STG_ID') default null on conversion error);
                l_surv_stg_id := to_number(get_cell(l_vals, l_map, 'SURV_STG_ID') default null on conversion error);
                l_has_pair := l_entity_level is not null and l_cand_stg_id is not null and l_surv_stg_id is not null;
                if l_dup_id is not null or l_has_pair then
                  l_rows_parsed := l_rows_parsed + 1;
                  l_raw_dec := upper(trim(get_cell(l_vals, l_map, 'FINAL_USER_DECISION', 'RESOLUTION_ACTION')));
                  l_note    := substr(get_cell(l_vals, l_map, 'REVIEWER_NOTES', 'RESOLUTION_NOTE'), 1, 500);

                  if l_raw_dec is not null then
                    if l_raw_dec in ('KEEP_BOTH', 'KEEP_BOTH_OVERRIDE') then
                      l_int_dec := 'KEEP_BOTH_OVERRIDE';
                    elsif l_raw_dec in ('REUSE_SURVIVOR_ADDRESS', 'REUSE_EXISTING') then
                      l_int_dec := 'REUSE_EXISTING';
                    elsif l_raw_dec in ('EXCLUDE_DUPLICATE', 'OPEN') then
                      l_int_dec := l_raw_dec;
                    else
                      raise_application_error(
                        -20541,
                        'Row ' || r_d.line_number || ' (' || r_sheet.sheet_display_name || '): Invalid Final_User_Decision "'
                        || substr(l_raw_dec, 1, 60) || '". Allowed: EXCLUDE_DUPLICATE, REUSE_SURVIVOR_ADDRESS, KEEP_BOTH, OPEN.'
                      );
                    end if;

                    for r_dup in (
                      select dup_id, entity_level, stg_row_id, matched_stg_id, resolution_action, resolution_note
                        from xxcr_duplicates
                       where dup_id = l_dup_id
                         and project_id = p_project_id
                    ) loop
                      if (l_entity_level is not null and upper(r_dup.entity_level) <> l_entity_level)
                         or (l_cand_stg_id is not null and nvl(r_dup.stg_row_id, -1) <> l_cand_stg_id)
                         or (l_surv_stg_id is not null and nvl(r_dup.matched_stg_id, -1) <> l_surv_stg_id) then
                        raise_application_error(
                          -20541,
                          'Row ' || r_d.line_number || ' (' || r_sheet.sheet_display_name || '): Dup_ID ' || l_dup_id
                          || ' contradicts printed Entity_Level / Cand_Stg_ID / Surv_Stg_ID.'
                        );
                      end if;
                      apply_dup_match(r_dup.dup_id, r_dup.entity_level, r_dup.resolution_action, r_dup.resolution_note);
                    end loop;

                    if not l_found and l_has_pair then
                      for r_dup in (
                        select d.dup_id, d.entity_level, d.resolution_action, d.resolution_note
                          from xxcr_duplicates d
                         where d.project_id = p_project_id
                           and d.entity_level = l_entity_level
                           and d.stg_row_id = l_cand_stg_id
                           and d.matched_stg_id = l_surv_stg_id
                         fetch first 1 row only
                      ) loop
                        apply_dup_match(r_dup.dup_id, r_dup.entity_level, r_dup.resolution_action, r_dup.resolution_note);
                      end loop;
                    end if;

                    if not l_found then
                      p_error_cnt := p_error_cnt + 1;
                      l_err_buf := substr(
                        l_err_buf || case when l_err_buf is not null then '; ' end
                        || 'Unknown Dup_ID ' || nvl(to_char(l_dup_id), '(missing or invalid)') || ' on ' || r_sheet.sheet_display_name,
                        1, 4000
                      );
                    end if;
                  end if;
                end if;
              end;
            end loop;
          exception
            when others then
              if sqlcode = -20987 and lower(sqlerrm) like '%no data found in worksheet%' then
                null;
              else
                raise;
              end if;
          end;
        end if;
      end;
    end loop;

    if l_recognized_sheets = 0 then
      raise_application_error(
        -20544,
        'No recognized duplicate review worksheets were found in the uploaded file. Please upload a valid Duplicate Excel workbook downloaded from Step 2.'
      );
    end if;

    if (p_merged_cnt + p_reversed_cnt) > 0 then
      if g_active_bg_job_type is not null then
        set_bg_progress(p_project_id, g_active_bg_job_type, 'Cascading duplicate exclusions & syncing deltas...');
      end if;
      cascade_exclusions(p_project_id => p_project_id, p_import_id => null);
      sync_deltas(p_project_id);
      refresh_site_delivery_emails(p_project_id => p_project_id);

      update xxcr_projects
         set dup_xls_dl_by     = null,
             dup_xls_dl_at     = null,
             snapshot_revision = nvl(snapshot_revision, 0) + 1,
             updated_at        = systimestamp
       where project_id = p_project_id;

      find_duplicates(p_project_id);
      validate_project(p_project_id);

      xxcr_security_pkg.log_security_event(
        p_event_code => 'DUP_REVIEW_MERGED',
        p_project_id => p_project_id,
        p_details    => 'DupImport=' || l_dup_imp_id || '; Parsed=' || l_rows_parsed
                        || '; Merged=' || p_merged_cnt || '; Reversed=' || p_reversed_cnt
                        || '; Errors=' || p_error_cnt
      );
    else
      update xxcr_projects
         set dup_xls_dl_by = null,
             dup_xls_dl_at = null
       where project_id = p_project_id;
    end if;

    update xxcr_dup_imports
       set rows_parsed        = l_rows_parsed,
           decisions_merged   = p_merged_cnt,
           decisions_reversed = p_reversed_cnt,
           error_cnt          = p_error_cnt,
           status             = case when p_error_cnt > 0 then 'MERGED_WITH_ERRORS' else 'MERGED' end,
           error_message      = l_err_buf
     where dup_import_id = l_dup_imp_id;
  exception
    when others then
      if l_dup_imp_id is not null then
        mark_dup_import_failed(l_dup_imp_id, sqlerrm);
      end if;
      raise;
  end exec_dup_upload_core;

  procedure process_dup_review_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_override_stale_yn in  varchar2 default 'N',
    p_dup_import_id     out number,
    p_merged_cnt        out number,
    p_reversed_cnt      out number,
    p_error_cnt         out number
  ) is
  begin
    exec_dup_upload_core(
      p_project_id             => p_project_id,
      p_file_name              => p_file_name,
      p_mime_type              => p_mime_type,
      p_file_blob              => p_file_blob,
      p_override_stale_yn      => p_override_stale_yn,
      p_dup_import_id          => p_dup_import_id,
      p_merged_cnt             => p_merged_cnt,
      p_reversed_cnt           => p_reversed_cnt,
      p_error_cnt              => p_error_cnt,
      p_existing_dup_import_id => null
    );
  end process_dup_review_upload;

  procedure run_dup_upload_job(
    p_project_id        in number,
    p_dup_import_id     in number,
    p_override_stale_yn in varchar2 default 'N',
    p_run_as            in varchar2 default null
  ) is
    l_created   boolean := false;
    l_file_name xxcr_dup_imports.file_name%type;
    l_mime_type xxcr_dup_imports.mime_type%type;
    l_file_blob xxcr_dup_imports.file_blob%type;
    l_out_id    number;
    l_merged    number := 0;
    l_reversed  number := 0;
    l_errors    number := 0;
    l_err       varchar2(1000);
  begin
    if sys_context('APEX$SESSION', 'APP_USER') is null then
      if trim(p_run_as) is null then
        raise_application_error(-20520, 'Background Duplicate Excel upload requires p_run_as (APP_USER) when invoked outside APEX.');
      end if;
      apex_session.create_session(
        p_app_id   => 600,
        p_page_id  => 40,
        p_username => upper(trim(p_run_as))
      );
      l_created := true;
    end if;

    if p_project_id is null or not xxcr_security_pkg.can_edit_data(p_project_id) then
      raise_application_error(-20545, 'Data Steward or Rollout Administrator access is required to run background Duplicate Excel uploads.');
    end if;

    select file_name, mime_type, file_blob
      into l_file_name, l_mime_type, l_file_blob
      from xxcr_dup_imports
     where dup_import_id = p_dup_import_id
       and project_id = p_project_id;

    g_in_xls_import_job  := true;
    g_active_bg_job_type := 'DUP_IMPORT';
    set_bg_progress(p_project_id, 'DUP_IMPORT', 'Starting Duplicate Excel merge (' || l_file_name || ')...', false);
    dbms_application_info.set_module('XXCR_DUPIMP', 'P' || trunc(p_project_id) || ':IMP' || trunc(p_dup_import_id));

    exec_dup_upload_core(
      p_project_id             => p_project_id,
      p_file_name              => l_file_name,
      p_mime_type              => l_mime_type,
      p_file_blob              => l_file_blob,
      p_override_stale_yn      => nvl(p_override_stale_yn, 'N'),
      p_dup_import_id          => l_out_id,
      p_merged_cnt             => l_merged,
      p_reversed_cnt           => l_reversed,
      p_error_cnt              => l_errors,
      p_existing_dup_import_id => p_dup_import_id
    );
    commit;

    g_in_xls_import_job  := false;
    g_active_bg_job_type := null;
    begin
      clear_bg_progress(p_project_id);
    exception
      when others then
        null;
    end;
    begin
      dbms_application_info.set_module(null, null);
    exception
      when others then
        null;
    end;

    begin
      xxcr_security_pkg.log_security_event(
        p_event_code => 'DUP_IMPORT_BG_COMPLETED',
        p_project_id => p_project_id,
        p_details    => 'DupImport=' || p_dup_import_id || '; Merged=' || l_merged
                        || '; Reversed=' || l_reversed || '; Errors=' || l_errors
      );
    exception
      when others then
        null;
    end;

    if l_created then
      begin
        apex_session.delete_session;
      exception
        when others then
          null;
      end;
      l_created := false;
    end if;
  exception
    when others then
      g_in_xls_import_job  := false;
      g_active_bg_job_type := null;
      l_err := substr(sqlerrm || ' | ' || dbms_utility.format_error_backtrace, 1, 1000);
      rollback;
      if p_dup_import_id is not null then
        mark_dup_import_failed(p_dup_import_id, sqlerrm);
      end if;
      clear_bg_progress(p_project_id);
      begin
        xxcr_security_pkg.log_security_event(
          p_event_code => 'DUP_IMPORT_BG_FAILED',
          p_project_id => p_project_id,
          p_details    => 'DupImport=' || p_dup_import_id || '; ' || l_err
        );
      exception
        when others then
          null;
      end;
      dbms_application_info.set_module(null, null);
      if l_created then
        begin
          apex_session.delete_session;
        exception
          when others then
            null;
        end;
      end if;
      raise;
  end run_dup_upload_job;

  procedure start_or_run_dup_upload(
    p_project_id        in  number,
    p_file_name         in  varchar2,
    p_mime_type         in  varchar2,
    p_file_blob         in  blob,
    p_override_stale_yn in  varchar2 default 'N',
    p_bg_threshold      in  number   default 1000,
    p_mode              out varchar2,
    p_dup_import_id     out number,
    p_message           out varchar2
  ) is
    l_user        varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_proj        xxcr_projects%rowtype;
    l_threshold   number := greatest(nvl(trunc(p_bg_threshold), 1000), 0);
    l_cust_cnt    number := 0;
    l_file_rev    number;
    l_merged      number := 0;
    l_reversed    number := 0;
    l_errors      number := 0;
    l_job         varchar2(128);
    l_stale_cnt   pls_integer := 0;
    l_job_created boolean := false;
    l_bg_claimed  boolean := false;
    l_ovr_yn      varchar2(1) := case when upper(trim(nvl(p_override_stale_yn, 'N'))) = 'Y' then 'Y' else 'N' end;
  begin
    p_mode          := null;
    p_dup_import_id := null;
    p_message       := null;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_edit_data(p_project_id)) then
      raise_application_error(-20545, 'Data Steward or Rollout Administrator access on an active project is required to upload a Duplicate Review Workbook.');
    end if;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    begin
      select * into l_proj from xxcr_projects where project_id = p_project_id for update;
    exception
      when no_data_found then
        raise_application_error(-20545, 'Conversion project not found.');
    end;

    assert_no_running_extract_job(p_project_id);
    assert_no_running_ai_jobs(p_project_id);
    assert_no_running_dup_scan_job(p_project_id);
    assert_no_running_xls_import_job(p_project_id);

    -- Fast (< 0.5s) fail-closed workbook identity & revision check upfront
    verify_dup_xlsx_summary(
      p_proj              => l_proj,
      p_file_name         => p_file_name,
      p_file_blob         => p_file_blob,
      p_override_stale_yn => l_ovr_yn,
      p_file_rev          => l_file_rev
    );

    select count(*)
      into l_cust_cnt
      from xxcr_stg_customers
     where project_id = p_project_id;

    if l_cust_cnt <= l_threshold then
      p_mode := 'SYNC';
      exec_dup_upload_core(
        p_project_id             => p_project_id,
        p_file_name              => p_file_name,
        p_mime_type              => p_mime_type,
        p_file_blob              => p_file_blob,
        p_override_stale_yn      => l_ovr_yn,
        p_dup_import_id          => p_dup_import_id,
        p_merged_cnt             => l_merged,
        p_reversed_cnt           => l_reversed,
        p_error_cnt              => l_errors,
        p_existing_dup_import_id => null
      );
      p_message := 'Duplicate choices uploaded! Applied ' || l_merged || ' choice(s), undid '
                   || l_reversed || ' choice(s), and found ' || l_errors || ' issue(s).';
      return;
    end if;

    -- Large project (> threshold): persist BLOB (status='PARSED' per XXCR_DUP_IMP_STAT_CK) and run in background
    if l_user is null or not regexp_like(l_user, '^[A-Z0-9][A-Z0-9._@-]*$') then
      raise_application_error(-20521, 'Unexpected APEX username for background Duplicate Excel upload job.');
    end if;

    p_mode := 'BACKGROUND';
    p_dup_import_id := create_dup_import_header(
      p_project_id        => p_project_id,
      p_file_name         => p_file_name,
      p_mime_type         => p_mime_type,
      p_file_blob         => p_file_blob,
      p_snapshot_revision => l_file_rev
    );

    l_job := dup_import_job_name(p_project_id);
    select count(*)
      into l_stale_cnt
      from user_scheduler_jobs usj
     where usj.job_name = l_job and
           (usj.state not in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED', 'DISABLED') or
            usj.state = 'DISABLED' and not exists (
              select 1
                from user_objects uo
               where uo.object_name = usj.job_name and
                     uo.object_type = 'JOB' and
                     uo.last_ddl_time > sysdate - (5/1440)
            ));
    if l_stale_cnt > 0 then
      begin
        dbms_scheduler.drop_job(job_name => l_job, force => false);
      exception
        when others then
          null;
      end;
    end if;

    l_bg_claimed := true;
    set_bg_progress(
      p_project_id,
      'DUP_IMPORT',
      'Queued Duplicate Excel "' || substr(p_file_name, 1, 120) || '" (Run #' || p_dup_import_id || ') for background merge...',
      true
    );
    xxcr_security_pkg.log_security_event(
      p_event_code => 'DUP_IMPORT_BG_STARTED',
      p_project_id => p_project_id,
      p_details    => 'Job=' || l_job || '; DupImport=' || p_dup_import_id || '; Customers=' || l_cust_cnt || '; File=' || substr(p_file_name, 1, 200)
    );
    commit;

    dbms_scheduler.create_job(
      job_name            => l_job,
      job_type            => 'STORED_PROCEDURE',
      job_action          => 'XXCR_ROLLOUT_PKG.RUN_DUP_UPLOAD_JOB',
      number_of_arguments => 4,
      enabled             => false,
      auto_drop           => true,
      comments            => 'App 600 background Duplicate Excel upload #' || p_dup_import_id || ' for project ' || p_project_id
    );
    l_job_created := true;
    dbms_scheduler.set_job_argument_value(l_job, 1, to_char(p_project_id));
    dbms_scheduler.set_job_argument_value(l_job, 2, to_char(p_dup_import_id));
    dbms_scheduler.set_job_argument_value(l_job, 3, l_ovr_yn);
    dbms_scheduler.set_job_argument_value(l_job, 4, l_user);
    dbms_scheduler.enable(l_job);
    l_job_created := false;

    p_message := 'Large project (' || to_char(l_cust_cnt, 'FM999G999')
                 || ' customers > ' || to_char(l_threshold, 'FM999G999')
                 || '): Duplicate Excel upload #' || p_dup_import_id || ' passed version checks and started in the background. Live progress updates automatically above.';
  exception
    when others then
      if l_job_created then
        begin
          dbms_scheduler.drop_job(job_name => l_job, force => false);
        exception
          when others then
            null;
        end;
      end if;
      if p_mode = 'BACKGROUND' and p_dup_import_id is not null then
        mark_dup_import_failed(p_dup_import_id, sqlerrm);
      end if;
      if l_bg_claimed and sqlcode <> -27477 then
        clear_bg_progress(p_project_id);
      end if;
      raise;
  end start_or_run_dup_upload;

  ------------------------------------------------------------------------------
  -- 10. Soft Excel Checkout Notice Helpers (Option 1: Visible Banner + Warning)
  ------------------------------------------------------------------------------
  function workbook_checkout_status(
    p_project_id in number,
    p_wb_type    in varchar2
  ) return varchar2 is
    l_me      varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_wb      varchar2(10)  := case when upper(trim(p_wb_type)) = 'DUP' then 'DUP' else 'CUST' end;
    l_dl_by   varchar2(100);
    l_dl_at   timestamp with time zone;
    l_base    varchar2(1000);
    l_last    varchar2(1000);
    l_step    varchar2(400);
  begin
    if p_project_id is null then
      return null;
    end if;
    if sys_context('APEX$SESSION', 'APP_USER') is not null
       and not xxcr_security_pkg.can_view_project(p_project_id) then
      raise_application_error(-20545, 'Access denied to project ' || p_project_id || '.');
    end if;

    if is_xls_import_running(p_project_id, l_wb) = 'Y' then
      l_step := get_bg_progress_note(p_project_id);
      return case when l_wb = 'DUP' then 'DUPLICATE EXCEL UPLOAD IS RUNNING IN BACKGROUND'
                  else 'CUSTOMER EXCEL UPLOAD IS RUNNING IN BACKGROUND' end
             || case when l_step is not null then ' — ' || l_step end
             || ' — Updates automatically when finished.';
    end if;

    begin
      if l_wb = 'DUP' then
        select dup_xls_dl_by, dup_xls_dl_at
          into l_dl_by, l_dl_at
          from xxcr_projects
         where project_id = p_project_id;
      else
        select cust_xls_dl_by, cust_xls_dl_at
          into l_dl_by, l_dl_at
          from xxcr_projects
         where project_id = p_project_id;
      end if;
    exception
      when no_data_found then
        return null;
    end;

    if l_dl_by is null then
      l_base := 'Available — Nobody else has downloaded this Excel for editing right now.';
    elsif upper(trim(l_dl_by)) = l_me then
      l_base := 'You downloaded this Excel for editing ' || format_relative_age(l_dl_at)
                || ' (not uploaded yet). Upload your file when ready, or click "Clear Editing Notice" if you are not making changes.';
    else
      l_base := 'HEADS UP: ' || lookup_user_display(l_dl_by)
                || ' downloaded this Excel for editing ' || format_relative_age(l_dl_at)
                || ' (not uploaded yet). Check with them before editing so your changes do not conflict when uploading.';
    end if;

    if l_wb = 'CUST' then
      for r_imp in (
        select import_id, status, nvl(rows_parsed, 0) as rows_parsed, nvl(cells_modified, 0) as cells_modified,
               error_message, uploaded_at
          from xxcr_xls_imports
         where project_id = p_project_id
           and status <> 'SUPERSEDED'
         order by import_id desc
         fetch first 1 row only
      ) loop
        if r_imp.status = 'FAILED' then
          l_last := ' | Latest Upload (Run #' || r_imp.import_id || ', ' || format_relative_age(r_imp.uploaded_at)
                    || '): FAILED — ' || substr(nvl(r_imp.error_message, 'Check Activity Log.'), 1, 220);
        elsif r_imp.status = 'PARSED' then
          l_last := ' | Latest Upload (Run #' || r_imp.import_id || '): STOPPED EARLY — please re-upload your .xlsx file.';
        else
          l_last := ' | Latest Upload (Run #' || r_imp.import_id || ', ' || format_relative_age(r_imp.uploaded_at)
                    || '): ' || r_imp.status || ' (checked ' || r_imp.rows_parsed
                    || ' row(s), saved ' || r_imp.cells_modified || ' change(s)'
                    || case when r_imp.error_message is not null then '; ' || substr(r_imp.error_message, 1, 120) end || ')';
        end if;
      end loop;
    else
      for r_dimp in (
        select dup_import_id, status, nvl(decisions_merged, 0) as decisions_merged,
               nvl(decisions_reversed, 0) as decisions_reversed, nvl(error_cnt, 0) as error_cnt,
               error_message, uploaded_at
          from xxcr_dup_imports
         where project_id = p_project_id
           and status <> 'SUPERSEDED'
         order by dup_import_id desc
         fetch first 1 row only
      ) loop
        if r_dimp.status = 'FAILED' then
          l_last := ' | Latest Upload (Run #' || r_dimp.dup_import_id || ', ' || format_relative_age(r_dimp.uploaded_at)
                    || '): FAILED — ' || substr(nvl(r_dimp.error_message, 'Check Activity Log.'), 1, 220);
        elsif r_dimp.status = 'PARSED' then
          l_last := ' | Latest Upload (Run #' || r_dimp.dup_import_id || '): STOPPED EARLY — please re-upload your .xlsx file.';
        else
          l_last := ' | Latest Upload (Run #' || r_dimp.dup_import_id || ', ' || format_relative_age(r_dimp.uploaded_at)
                    || '): ' || r_dimp.status || ' (applied ' || r_dimp.decisions_merged
                    || ' choice(s), undid ' || r_dimp.decisions_reversed
                    || ', ' || r_dimp.error_cnt || ' issue(s))';
        end if;
      end loop;
    end if;

    return l_base || l_last;
  end workbook_checkout_status;

  function workbook_other_user_warning(
    p_project_id in number,
    p_wb_type    in varchar2
  ) return varchar2 is
    l_me    varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_dl_by varchar2(100);
    l_dl_at timestamp with time zone;
  begin
    if p_project_id is null then
      return null;
    end if;
    if sys_context('APEX$SESSION', 'APP_USER') is not null
       and not xxcr_security_pkg.can_edit_data(p_project_id) then
      return null;
    end if;

    begin
      if upper(trim(p_wb_type)) = 'DUP' then
        select dup_xls_dl_by, dup_xls_dl_at
          into l_dl_by, l_dl_at
          from xxcr_projects
         where project_id = p_project_id;
      else
        select cust_xls_dl_by, cust_xls_dl_at
          into l_dl_by, l_dl_at
          from xxcr_projects
         where project_id = p_project_id;
      end if;
    exception
      when no_data_found then
        return null;
    end;

    if l_dl_by is null or upper(trim(l_dl_by)) = l_me then
      return null;
    end if;

    return 'Heads up: ' || lookup_user_display(l_dl_by)
           || ' already downloaded this Excel for editing ' || format_relative_age(l_dl_at)
           || ' and has not uploaded it yet. If you both edit at the same time, the second person to upload will be blocked until they download the latest file. Download anyway?';
  end workbook_other_user_warning;

  function can_clear_workbook_checkout(
    p_project_id in number,
    p_wb_type    in varchar2
  ) return boolean is
    l_me    varchar2(100) := upper(trim(coalesce(sys_context('APEX$SESSION', 'APP_USER'), user)));
    l_dl_by varchar2(100);
  begin
    if p_project_id is null then
      return false;
    end if;
    begin
      if upper(trim(p_wb_type)) = 'DUP' then
        select dup_xls_dl_by into l_dl_by from xxcr_projects where project_id = p_project_id;
      else
        select cust_xls_dl_by into l_dl_by from xxcr_projects where project_id = p_project_id;
      end if;
    exception
      when no_data_found then
        return false;
    end;

    if l_dl_by is null then
      return false;
    end if;
    if upper(trim(l_dl_by)) = l_me then
      return true;
    end if;
    if sys_context('APEX$SESSION', 'APP_USER') is null then
      return true;
    end if;
    return xxcr_security_pkg.can_admin_project(p_project_id);
  end can_clear_workbook_checkout;

  procedure clear_workbook_checkout(
    p_project_id in number,
    p_wb_type    in varchar2
  ) is
    l_wb varchar2(10) := case when upper(trim(p_wb_type)) = 'DUP' then 'DUP' else 'CUST' end;
  begin
    if not can_clear_workbook_checkout(p_project_id, l_wb) then
      raise_application_error(-20520, 'Only the person who downloaded this Excel or a Project Administrator can clear the editing notice.');
    end if;

    if l_wb = 'DUP' then
      update xxcr_projects
         set dup_xls_dl_by = null,
             dup_xls_dl_at = null
       where project_id = p_project_id;
    else
      update xxcr_projects
         set cust_xls_dl_by = null,
             cust_xls_dl_at = null
       where project_id = p_project_id;
    end if;

    xxcr_security_pkg.log_security_event(
      p_event_code => 'WORKBOOK_NOTICE_CLEARED',
      p_project_id => p_project_id,
      p_details    => 'Workbook=' || l_wb
    );
  end clear_workbook_checkout;

  ------------------------------------------------------------------------------
  -- 11. Live Background Job Status JSON Emitter (AJAX Callback Poller)
  ------------------------------------------------------------------------------
  procedure write_bg_status_json(
    p_project_id in number,
    p_page_id    in number default null
  ) is
    l_running    boolean := false;
    l_job_type   varchar2(40)  := 'NONE';
    l_job_title  varchar2(200) := null;
    l_step_note  varchar2(500) := null;
    l_started_at timestamp with time zone;
    l_elapsed    number := 0;
    l_ai_cnt     pls_integer := 0;
    l_ai_start   timestamp with time zone;
    l_ai_pattern varchar2(200);
    l_proj_stat  varchar2(30);
    l_ai_status  varchar2(1000);
    l_job_name   varchar2(128);
  begin
    owa_util.mime_header('application/json', false);
    htp.p('Cache-Control: no-store');
    owa_util.http_header_close;

    if p_project_id is null
       or (sys_context('APEX$SESSION', 'APP_USER') is not null
           and not xxcr_security_pkg.can_view_project(p_project_id)) then
      apex_json.open_object;
      apex_json.write('running', false);
      apex_json.write('jobType', 'NONE');
      apex_json.close_object;
      return;
    end if;

    begin
      select status into l_proj_stat from xxcr_projects where project_id = p_project_id;
    exception
      when no_data_found then
        apex_json.open_object;
        apex_json.write('running', false);
        apex_json.write('jobType', 'NONE');
        apex_json.close_object;
        return;
    end;

    l_started_at := get_bg_progress_started_at(p_project_id);
    l_step_note  := get_bg_progress_note(p_project_id);

    l_ai_pattern := 'XXCR\_AI\_REV\_' || to_char(trunc(p_project_id)) || '\_%';
    select count(*), min(last_start_date)
      into l_ai_cnt, l_ai_start
      from user_scheduler_jobs
     where job_name like l_ai_pattern escape '\'
       and state in ('RUNNING', 'SCHEDULED', 'RETRY SCHEDULED');

    if is_extract_running(p_project_id) = 'Y' then
      l_running := true;
      if l_proj_stat = 'CATCHING_UP' then
        l_job_type  := 'CATCHUP';
        l_job_title := 'Pulling New Customers from Oracle EBS (Catch-Up)';
      else
        l_job_type  := 'EXTRACT';
        l_job_title := 'Loading Customers from Oracle EBS';
      end if;
      if l_started_at is null then
        l_job_name := extract_job_name(p_project_id);
        select min(last_start_date)
          into l_started_at
          from user_scheduler_jobs
         where job_name = l_job_name;
      end if;
    elsif is_xls_import_running(p_project_id, 'CUST') = 'Y' then
      l_running   := true;
      l_job_type  := 'XLS_IMPORT';
      l_job_title := 'Importing & Validating Customer Excel (.xlsx)';
      if l_started_at is null then
        l_job_name := xls_import_job_name(p_project_id);
        select min(last_start_date)
          into l_started_at
          from user_scheduler_jobs
         where job_name = l_job_name;
      end if;
    elsif is_xls_import_running(p_project_id, 'DUP') = 'Y' then
      l_running   := true;
      l_job_type  := 'DUP_IMPORT';
      l_job_title := 'Applying Reviewed Duplicate Choices (.xlsx)';
      if l_started_at is null then
        l_job_name := dup_import_job_name(p_project_id);
        select min(last_start_date)
          into l_started_at
          from user_scheduler_jobs
         where job_name = l_job_name;
      end if;
    elsif is_dup_scan_running(p_project_id) = 'Y' then
      l_running   := true;
      l_job_type  := 'DUP_SCAN';
      l_job_title := 'Scanning for Duplicates & Validating Rules';
      if l_started_at is null then
        l_job_name := dup_scan_job_name(p_project_id);
        select min(last_start_date)
          into l_started_at
          from user_scheduler_jobs
         where job_name = l_job_name;
      end if;
    elsif l_ai_cnt > 0 then
      l_running    := true;
      l_job_type   := 'AI_REVIEW';
      l_job_title  := 'Running Optional AI Duplicate Check (' || l_ai_cnt || ' worker(s))';
      l_started_at := coalesce(l_ai_start, l_started_at);
      begin
        execute immediate 'begin :1 := xxcr_ai_pkg.review_status(:2); end;'
          using out l_ai_status, in p_project_id;
        l_step_note := substr(l_ai_status, 1, 400);
      exception
        when others then
          l_step_note := 'AI duplicate review workers are actively evaluating open pairs...';
      end;
    end if;

    if l_running and l_started_at is not null then
      l_elapsed := greatest(
        0,
        round((cast(systimestamp at time zone 'UTC' as date) - cast(l_started_at at time zone 'UTC' as date)) * 86400)
      );
    end if;

    apex_json.open_object;
    apex_json.write('running', l_running);
    apex_json.write('jobType', l_job_type);
    apex_json.write('jobTitle', nvl(l_job_title, ''));
    apex_json.write('stepNote', nvl(l_step_note, ''));
    apex_json.write('elapsedSec', nvl(l_elapsed, 0));
    apex_json.write('reloadUrl',
      case when p_page_id is not null and sys_context('APEX$SESSION', 'APP_ID') is not null
           then apex_page.get_url(p_page => p_page_id)
           else ''
      end);

    if p_page_id = 1 then
      apex_json.write('p1ExtractStatus', extract_status(p_project_id));
    elsif p_page_id = 10 then
      apex_json.write('p10CustNotice', workbook_checkout_status(p_project_id, 'CUST'));
    elsif p_page_id = 40 then
      begin
        execute immediate 'begin :1 := xxcr_ai_pkg.review_status(:2); end;'
          using out l_ai_status, in p_project_id;
      exception
        when others then
          l_ai_status := null;
      end;
      apex_json.write(
        'p40AiStatus',
        dup_scan_status(p_project_id) || case when l_ai_status is not null then ' | ' || l_ai_status end
      );
      apex_json.write('p40DupNotice', workbook_checkout_status(p_project_id, 'DUP'));
    end if;

    apex_json.close_object;
  end write_bg_status_json;

end xxcr_rollout_pkg;
/

declare
  l_error       varchar2(1000);
  l_invalid_obj varchar2(1000);
begin
  -- Recompile dependent packages when already installed in this schema.
  for r_dep in (
    select uo.object_name, uo.object_type
      from user_objects uo
     where uo.object_name in ('XXCR_SECURITY_PKG', 'XXCR_AI_PKG', 'XXCR_CUTOVER_PKG')
       and uo.object_type in ('PACKAGE', 'PACKAGE BODY')
     order by decode(uo.object_name, 'XXCR_SECURITY_PKG', 1, 'XXCR_AI_PKG', 2, 3),
              decode(uo.object_type, 'PACKAGE', 1, 2)
  ) loop
    execute immediate 'alter package ' || r_dep.object_name ||
      case when r_dep.object_type = 'PACKAGE BODY' then ' compile body' else ' compile' end;
  end loop;

  select min(e.name || ' ' || e.type || ' line ' || e.line || ': ' || substr(e.text, 1, 700))
           keep (dense_rank first order by e.name, e.type, e.sequence)
    into l_error
    from user_errors e
   where e.name in ('XXCR_SECURITY_PKG', 'XXCR_ROLLOUT_PKG', 'XXCR_AI_PKG', 'XXCR_CUTOVER_PKG')
     and e.type in ('PACKAGE', 'PACKAGE BODY')
     and e.attribute = 'ERROR';
  if l_error is not null then
    raise_application_error(-20999, 'XXCR package compilation failed. ' || l_error);
  end if;

  select min(uo.object_name || ' ' || uo.object_type || ' (' || uo.status || ')')
    into l_invalid_obj
    from user_objects uo
   where uo.object_name in ('XXCR_SECURITY_PKG', 'XXCR_ROLLOUT_PKG', 'XXCR_AI_PKG', 'XXCR_CUTOVER_PKG')
     and uo.object_type in ('PACKAGE', 'PACKAGE BODY')
     and uo.status <> 'VALID';
  if l_invalid_obj is not null then
    raise_application_error(-20999, 'XXCR package is not VALID: ' || l_invalid_obj);
  end if;
end;
/

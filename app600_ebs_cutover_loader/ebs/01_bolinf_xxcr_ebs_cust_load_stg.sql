-- =============================================================================
-- 01_bolinf_xxcr_ebs_cust_load_stg.sql
-- Oracle EBS R12.2 (19c) Customer OU Rollout Staging Table
-- Target Owner : BOLINF (with APPS synonym & read-only ADG grants)
-- Intake Format: Single 120-column UTF-8 Tab-Delimited (X'09') .dat file
--                loaded via $XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl
-- Re-runnable  : Yes (idempotent guards on table, indexes, synonym, grants)
-- Run as BOLINF with CREATE ANY SYNONYM and SELECT on DBA_ROLES,
-- or use an authorized DBA session with the required deployment privileges.
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited
whenever sqlerror exit failure rollback

declare
l_cnt pls_integer;
begin
  select count(*)
  into l_cnt
  from all_tables atbl
  where atbl.owner='BOLINF' and
        atbl.table_name='XXCR_EBS_CUST_LOAD_STG';

  if l_cnt=0 then
    execute immediate q'[
      create table bolinf.xxcr_ebs_cust_load_stg (
        -- 1..10: Batch & Rollout Scope Metadata
        batch_id                number(15)    not null,
        seq_no                  number(15)    not null,
        record_type             varchar2(30 byte)  not null,
        project_id              number(15),
        project_code            varchar2(50 byte),
        snapshot_revision       number(15),
        export_mode             varchar2(20 byte),
        src_org_id              number(15),
        target_org_id           number(15),
        target_bsv              varchar2(30 byte),
        -- 11..20: Staging Lineage & Action Keys
        stg_row_id              number(15),
        parent_stg_cust_id      number(15),
        parent_stg_site_id      number(15),
        parent_stg_site_use_id  number(15),
        action_mode             varchar2(30 byte),
        record_ref_code         varchar2(60 byte),
        src_ebs_id_1            number(15),
        src_ebs_id_2            number(15),
        src_ebs_id_3            number(15),
        src_ebs_id_4            number(15),
        -- 21..29: Customer Account & Party
        account_number          varchar2(30 byte),
        party_number            varchar2(30 byte),
        party_name              varchar2(360 byte),
        party_type              varchar2(30 byte),
        account_name            varchar2(240 byte),
        customer_type           varchar2(30 byte),
        customer_class_code     varchar2(30 byte),
        sales_channel_code      varchar2(30 byte),
        tax_reference           varchar2(60 byte),
        -- 30..52: Address, Party Site & Account Site (+ RA_ADDRESSES_HZ DFFs)
        party_site_number       varchar2(30 byte),
        party_site_name         varchar2(240 byte),
        country                 varchar2(60 byte),
        address1                varchar2(240 byte),
        address2                varchar2(240 byte),
        address3                varchar2(240 byte),
        address4                varchar2(240 byte),
        city                    varchar2(60 byte),
        state                   varchar2(60 byte),
        province                varchar2(60 byte),
        county                  varchar2(60 byte),
        postal_code             varchar2(60 byte),
        ece_tp_location_code    varchar2(60 byte),
        customer_category_code  varchar2(30 byte),
        dff_context             varchar2(30 byte),
        site_sales_currency     varchar2(15 byte),
        site_rps_hold_flag      varchar2(30 byte),
        site_third_party_name   varchar2(150 byte),
        site_pricing_cust_cat   varchar2(150 byte),
        site_vertex_geocode     varchar2(150 byte),
        site_ups_acct_num       varchar2(150 byte),
        site_fedex_acct_num     varchar2(150 byte),
        site_frt_pay_term       varchar2(150 byte),
        -- 53..77: Site Use, Commercials, Tax, DFFs (RA_SITE_USES_HZ) & GL Accounts
        site_use_code           varchar2(30 byte),
        location_code           varchar2(40 byte),
        primary_flag            varchar2(1 byte),
        bill_to_location_code   varchar2(40 byte),
        payment_term_name       varchar2(60 byte),
        salesrep_name           varchar2(240 byte),
        order_type_name         varchar2(100 byte),
        price_list_name         varchar2(240 byte),
        warehouse_code          varchar2(10 byte),
        fob_point               varchar2(30 byte),
        freight_term            varchar2(30 byte),
        ship_via                varchar2(30 byte),
        gsa_indicator           varchar2(1 byte),
        tax_code                varchar2(50 byte),
        tax_rounding_rule       varchar2(30 byte),
        tax_header_level_flag   varchar2(1 byte),
        su_awp_genie_rep        varchar2(150 byte),
        su_awp_util_rep         varchar2(150 byte),
        su_eu_vat_val           varchar2(150 byte),
        su_legacy_cust_num      varchar2(150 byte),
        su_repository_id        varchar2(150 byte),
        gl_rec_concat           varchar2(240 byte),
        gl_rev_concat           varchar2(240 byte),
        gl_tax_concat           varchar2(240 byte),
        gl_freight_concat       varchar2(240 byte),
        -- 78..98: Credit Profile & Multi-Currency Credit Limits
        profile_class_name      varchar2(60 byte),
        collector_name          varchar2(100 byte),
        credit_checking         varchar2(1 byte),
        credit_hold             varchar2(1 byte),
        currency_code           varchar2(15 byte),
        overall_credit_limit    number,
        trx_credit_limit        number,
        exchange_rate_type      varchar2(30 byte),
        min_stmt_amt            number,
        min_dunning_amt         number,
        send_statements         varchar2(1 byte),
        statement_cycle_name    varchar2(60 byte),
        discount_terms          varchar2(1 byte),
        override_terms          varchar2(1 byte),
        dunning_letters         varchar2(1 byte),
        dunning_letter_set      varchar2(60 byte),
        autocash_rule_name      varchar2(60 byte),
        grouping_rule_name      varchar2(60 byte),
        credit_rating           varchar2(30 byte),
        risk_code               varchar2(30 byte),
        tolerance               number,
        -- 99..120: Contacts, Account Relationships & Payment Instruments
        first_name              varchar2(150 byte),
        last_name               varchar2(150 byte),
        job_title               varchar2(100 byte),
        department              varchar2(60 byte),
        responsibilities        varchar2(240 byte),
        email_address           varchar2(320 byte),
        phone_country_code      varchar2(10 byte),
        phone_area_code         varchar2(10 byte),
        phone_number            varchar2(40 byte),
        phone_extension         varchar2(20 byte),
        mobile_number           varchar2(60 byte),
        fax_number              varchar2(60 byte),
        related_account_num     varchar2(30 byte),
        relationship_type       varchar2(30 byte),
        rel_bill_to_flag        varchar2(1 byte),
        rel_ship_to_flag        varchar2(1 byte),
        rel_reciprocal_flag     varchar2(1 byte),
        rel_comments            varchar2(240 byte),
        assignment_source       varchar2(30 byte),
        instrument_type         varchar2(30 byte),
        order_of_pref           number,
        receipt_method_name     varchar2(100 byte),
        -- 121..127: EBS Server-Side Processing Status & Audit
        load_status             varchar2(20 byte)  default 'NEW' not null,
        ebs_primary_id          number(15),
        ebs_secondary_id        number(15),
        conc_request_id         number(15),
        error_message           varchar2(4000 byte),
        loaded_at               date          default sysdate not null,
        processed_at            date,
        constraint xxcr_ebs_cust_stg_pk primary key (batch_id, seq_no),
        constraint xxcr_ebs_cust_stg_ck1 check (
          load_status in ('NEW','VALIDATING','VALIDATED','LOADED','SKIPPED_EXISTS','ERROR')
        ),
        constraint xxcr_ebs_cust_stg_ck2 check (
          record_type in ('HEADER','CUSTOMER','SITE','SITE_USE','PROF_AMT','CONTACT','ACCT_RELATE','PAYMENT_INSTR')
        )
      )
    ]';
    dbms_output.put_line('Created table BOLINF.XXCR_EBS_CUST_LOAD_STG');
  else
    dbms_output.put_line('Table BOLINF.XXCR_EBS_CUST_LOAD_STG already exists');
    select count(*)
    into l_cnt
    from all_constraints ac
    where ac.owner='BOLINF' and
          ac.table_name='XXCR_EBS_CUST_LOAD_STG' and
          ac.constraint_name='XXCR_EBS_CUST_STG_CK1' and
          ac.status='ENABLED' and
          instr(upper(nvl(ac.search_condition_vc,'?')),'''VALIDATING''')>0;

    if l_cnt=0 then
      select count(*)
      into l_cnt
      from all_constraints ac
      where ac.owner='BOLINF' and
            ac.table_name='XXCR_EBS_CUST_LOAD_STG' and
            ac.constraint_name='XXCR_EBS_CUST_STG_CK1';
      if l_cnt>0 then
        execute immediate 'alter table bolinf.xxcr_ebs_cust_load_stg drop constraint xxcr_ebs_cust_stg_ck1';
      end if;
      execute immediate q'[
        alter table bolinf.xxcr_ebs_cust_load_stg
          add constraint xxcr_ebs_cust_stg_ck1 check (
            load_status in ('NEW','VALIDATING','VALIDATED','LOADED','SKIPPED_EXISTS','ERROR')
          )
      ]';
      dbms_output.put_line('Updated constraint BOLINF.XXCR_EBS_CUST_STG_CK1 with VALIDATING');
    end if;
  end if;

  select count(*)
  into l_cnt
  from all_indexes ai
  where ai.owner='BOLINF' and
        ai.index_name='XXCR_EBS_CUST_STG_UK1';

  if l_cnt=0 then
    execute immediate 'create unique index bolinf.xxcr_ebs_cust_stg_uk1 on bolinf.xxcr_ebs_cust_load_stg(batch_id,record_type,stg_row_id)';
    dbms_output.put_line('Created index BOLINF.XXCR_EBS_CUST_STG_UK1');
  end if;

  select count(*)
  into l_cnt
  from all_indexes ai
  where ai.owner='BOLINF' and
        ai.index_name='XXCR_EBS_CUST_STG_N1';

  if l_cnt=0 then
    execute immediate 'create index bolinf.xxcr_ebs_cust_stg_n1 on bolinf.xxcr_ebs_cust_load_stg(batch_id,load_status,record_type)';
    dbms_output.put_line('Created index BOLINF.XXCR_EBS_CUST_STG_N1');
  end if;

end;
/

declare
  procedure run_bolinf_grant(p_sql in varchar2) is
  begin
    if user='BOLINF' then
      execute immediate p_sql;
    else
      bolinf.apps_ddl.apps_ddl(ddl_text=>p_sql);
    end if;
  end run_bolinf_grant;
begin
  run_bolinf_grant('grant select,insert,update,delete on bolinf.xxcr_ebs_cust_load_stg to apps');
  for r in (
    select dr.role as grantee
    from dba_roles dr
    where dr.role in ('APPS_READ_ROLE','TMS_ADG_ROLE')
    union all
    select au.username as grantee
    from all_users au
    where au.username in ('APPSREAD')
  ) loop
    run_bolinf_grant('grant select on bolinf.xxcr_ebs_cust_load_stg to '||r.grantee);
  end loop;
end;
/

create or replace synonym apps.xxcr_ebs_cust_load_stg for bolinf.xxcr_ebs_cust_load_stg;

declare
l_count pls_integer;
begin
  select count(*)
  into l_count
  from all_tab_columns atc
  where atc.owner='BOLINF' and
  atc.table_name='XXCR_EBS_CUST_LOAD_STG';

  if l_count<>127 then
    raise_application_error(-20901,'BOLINF.XXCR_EBS_CUST_LOAD_STG must have 127 columns. Found '||l_count||'.');
  end if;

  select count(*)
  into l_count
  from all_indexes ai
  where ai.owner='BOLINF' and
  ai.table_owner='BOLINF' and
  ai.table_name='XXCR_EBS_CUST_LOAD_STG' and
  ai.index_name in ('XXCR_EBS_CUST_STG_PK','XXCR_EBS_CUST_STG_UK1','XXCR_EBS_CUST_STG_N1');

  if l_count<>3 then
    raise_application_error(-20901,'One or more required XXCR staging indexes are missing. Found '||l_count||' of 3.');
  end if;

  select count(*)
  into l_count
  from all_synonyms als
  where als.owner='APPS' and
  als.synonym_name='XXCR_EBS_CUST_LOAD_STG' and
  als.table_owner='BOLINF' and
  als.table_name='XXCR_EBS_CUST_LOAD_STG' and
  als.db_link is null;

  if l_count<>1 then
    raise_application_error(-20901,'APPS.XXCR_EBS_CUST_LOAD_STG must point to the local BOLINF staging table.');
  end if;

  select count(*)
  into l_count
  from all_constraints ac
  where ac.owner='BOLINF' and
  ac.table_name='XXCR_EBS_CUST_LOAD_STG' and
  ac.constraint_name='XXCR_EBS_CUST_STG_CK1' and
  ac.status='ENABLED' and
  instr(upper(nvl(ac.search_condition_vc,'?')),'''VALIDATING''')>0;

  if l_count<>1 then
    raise_application_error(-20901,'BOLINF.XXCR_EBS_CUST_STG_CK1 must be ENABLED and allow VALIDATING.');
  end if;
end;
/

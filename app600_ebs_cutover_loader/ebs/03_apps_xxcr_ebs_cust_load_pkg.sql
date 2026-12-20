set define off
set sqlblanklines on
whenever sqlerror exit failure rollback

-- Compile as APPS on the EBS R12.2 patch edition.
create or replace package xxcr_ebs_cust_load_pkg authid definer as
  procedure main(
    errbuf            out nocopy varchar2,
    retcode           out nocopy varchar2,
    p_batch_id        in  number,
    p_target_org_id   in  number,
    p_run_mode        in  varchar2 default 'VALIDATE',
    p_retry_errors_yn in  varchar2 default 'N'
  );
end xxcr_ebs_cust_load_pkg;
/
show errors package xxcr_ebs_cust_load_pkg

create or replace package body xxcr_ebs_cust_load_pkg as
  subtype t_stg is xxcr_ebs_cust_load_stg%rowtype;

  type t_context is record (
    org_id number,
    coa_id number,
    req_id number,
    run_mode varchar2(32767),
    retry_status xxcr_ebs_cust_load_stg.load_status%type,
    new_status xxcr_ebs_cust_load_stg.load_status%type,
    header_status xxcr_ebs_cust_load_stg.load_status%type
  );

  type t_result is record (
    status xxcr_ebs_cust_load_stg.load_status%type,
    primary_id number,
    secondary_id number
  );

  type t_api_msg is record (
    status varchar2(1),
    msg_count number,
    msg_data varchar2(4000)
  );

  g_created_by_mod constant varchar2(30):='XXCR_ROLLOUT';
  g_appl_id constant number:=222;


  procedure fail(p_message in varchar2) is
  begin
    raise_application_error(-20001,substrb(p_message,1,1900));
  end fail;


  function same_text(p_left in varchar2, p_right in varchar2) return boolean is
  begin
    if p_left is null and p_right is null then
      return true;
    elsif p_left is null or p_right is null then
      return false;
    end if;
    return p_left=p_right;
  end same_text;


  function same_num(p_left in number, p_right in number) return boolean is
  begin
    if p_left is null and p_right is null then
      return true;
    elsif p_left is null or p_right is null then
      return false;
    end if;
    return p_left=p_right;
  end same_num;


  procedure require_match(p_value in varchar2, p_id in number, p_field in varchar2) is
  begin
    if p_value is not null and p_id is null then
      fail(p_field||' does not resolve in the target setup: '||p_value);
    end if;
  end require_match;


  procedure api_ok(p_api in varchar2, p_msg in t_api_msg) is
  l_text varchar2(32767);
  begin
    if nvl(p_msg.status,'?')<>fnd_api.g_ret_sts_success then
      l_text:=p_api||' returned status '||nvl(p_msg.status,'<null>')||'. '||p_msg.msg_data;
      if p_msg.msg_count>1 then
        for i in 1..p_msg.msg_count loop
          exit when lengthb(l_text)>=1900;
          l_text:=l_text||chr(10)||fnd_msg_pub.get(p_msg_index=>i,p_encoded=>fnd_api.g_false);
        end loop;
      end if;
      fail(l_text);
    end if;
  end api_ok;


  function parent_row(p_ctx in t_context, p_batch in number, p_type in varchar2, p_key in number) return t_stg is
  l_parent t_stg;
  l_active number;
  begin
    select s.*
    into l_parent
    from xxcr_ebs_cust_load_stg s
    where s.batch_id=p_batch and
    s.record_type=p_type and
    s.stg_row_id=p_key;

    if l_parent.load_status in ('LOADED','SKIPPED_EXISTS') and l_parent.ebs_primary_id is not null then
      if p_ctx.run_mode='IMPORT' then
        case p_type
          when 'CUSTOMER' then
            select count(*)
            into l_active
            from hz_cust_accounts hca,
                 hz_parties hp
            where hca.cust_account_id=l_parent.ebs_primary_id and
            hca.status='A' and
            hp.party_id=hca.party_id and
            hp.status='A' and
            (l_parent.ebs_secondary_id is null or hp.party_id=l_parent.ebs_secondary_id);
          when 'SITE' then
            select count(*)
            into l_active
            from hz_cust_acct_sites_all hcasa,
                 hz_party_sites hps
            where hcasa.cust_acct_site_id=l_parent.ebs_primary_id and
            hcasa.org_id=p_ctx.org_id and
            hcasa.status='A' and
            hps.party_site_id=hcasa.party_site_id and
            hps.status='A';
          when 'SITE_USE' then
            select count(*)
            into l_active
            from hz_cust_site_uses_all hcsua,
                 hz_cust_acct_sites_all hcasa
            where hcsua.site_use_id=l_parent.ebs_primary_id and
            hcsua.org_id=p_ctx.org_id and
            hcsua.status='A' and
            hcsua.site_use_code=l_parent.site_use_code and
            hcasa.cust_acct_site_id=hcsua.cust_acct_site_id and
            hcasa.org_id=p_ctx.org_id and
            hcasa.status='A';
          else
            l_active:=1;
        end case;
        if l_active=0 then
          fail(p_type||' parent '||p_key||' is no longer active in target EBS.');
        end if;
      end if;
      return l_parent;
    elsif p_ctx.run_mode='VALIDATE' and l_parent.load_status='VALIDATED' then
      return l_parent;
    end if;
    fail(p_type||' parent '||p_key||' is not ready ('||l_parent.load_status||').');
  exception
    when no_data_found then
      fail(p_type||' parent '||nvl(to_char(p_key),'<null>')||' is missing from this batch.');
  end parent_row;


  function customer_parent(p_ctx in t_context, r in t_stg, p_site in t_stg) return t_stg is
  l_customer_key number;
  begin
    l_customer_key:=nvl(r.parent_stg_cust_id,p_site.parent_stg_cust_id);
    if p_site.stg_row_id is not null and l_customer_key<>p_site.parent_stg_cust_id then
      fail('The customer and site parents refer to different accounts.');
    end if;
    return parent_row(p_ctx,r.batch_id,'CUSTOMER',l_customer_key);
  end customer_parent;


  function term_id(p_name in varchar2) return number is
  l_id number;
  begin
    if p_name is not null then
      select rtv.term_id
      into l_id
      from ra_terms_vl rtv
      where rtv.name=p_name and
      trunc(sysdate) between nvl(rtv.start_date_active,trunc(sysdate)) and nvl(rtv.end_date_active,trunc(sysdate));
    end if;
    return l_id;
  exception
    when no_data_found then
      fail('Payment term is missing or inactive: '||p_name);
    when too_many_rows then
      fail('Payment term is ambiguous: '||p_name);
  end term_id;


  function ccid(p_coa_id in number, p_concat in varchar2, p_target_bsv in varchar2) return number is
  l_id number;
  l_bal_segment fnd_segment_attribute_values.application_column_name%type;
  begin
    if p_concat is null then
      return null;
    end if;

    begin
      select fsav.application_column_name
      into l_bal_segment
      from fnd_segment_attribute_values fsav
      where fsav.application_id=101 and
      fsav.id_flex_code='GL#' and
      fsav.id_flex_num=p_coa_id and
      fsav.segment_attribute_type='GL_BALANCING' and
      fsav.attribute_value='Y';
    exception
      when no_data_found or too_many_rows then
        fail('Expected one GL_BALANCING segment for COA '||p_coa_id||'.');
    end;

    select gcc.code_combination_id
    into l_id
    from gl_code_combinations gcc,
    gl_code_combinations_kfv gcck
    where gcc.code_combination_id=gcck.code_combination_id and
    gcc.chart_of_accounts_id=p_coa_id and
    gcck.concatenated_segments=p_concat and
    gcc.detail_posting_allowed_flag='Y' and
    nvl(gcc.summary_flag,'N')='N' and
    gcc.enabled_flag='Y' and
    trunc(sysdate) between nvl(gcc.start_date_active,trunc(sysdate)) and nvl(gcc.end_date_active,trunc(sysdate)) and
    case l_bal_segment
      when 'SEGMENT1' then gcc.segment1
      when 'SEGMENT2' then gcc.segment2
      when 'SEGMENT3' then gcc.segment3
      when 'SEGMENT4' then gcc.segment4
      when 'SEGMENT5' then gcc.segment5
      when 'SEGMENT6' then gcc.segment6
      when 'SEGMENT7' then gcc.segment7
      when 'SEGMENT8' then gcc.segment8
      when 'SEGMENT9' then gcc.segment9
      when 'SEGMENT10' then gcc.segment10
      when 'SEGMENT11' then gcc.segment11
      when 'SEGMENT12' then gcc.segment12
      when 'SEGMENT13' then gcc.segment13
      when 'SEGMENT14' then gcc.segment14
      when 'SEGMENT15' then gcc.segment15
      when 'SEGMENT16' then gcc.segment16
      when 'SEGMENT17' then gcc.segment17
      when 'SEGMENT18' then gcc.segment18
      when 'SEGMENT19' then gcc.segment19
      when 'SEGMENT20' then gcc.segment20
      when 'SEGMENT21' then gcc.segment21
      when 'SEGMENT22' then gcc.segment22
      when 'SEGMENT23' then gcc.segment23
      when 'SEGMENT24' then gcc.segment24
      when 'SEGMENT25' then gcc.segment25
      when 'SEGMENT26' then gcc.segment26
      when 'SEGMENT27' then gcc.segment27
      when 'SEGMENT28' then gcc.segment28
      when 'SEGMENT29' then gcc.segment29
      when 'SEGMENT30' then gcc.segment30
    end=trim(p_target_bsv);

    return l_id;
  exception
    when no_data_found then
      fail('GL account '||p_concat||' is not an active detail posting combination for COA '||p_coa_id||
           ' and balancing segment '||p_target_bsv||'.');
    when too_many_rows then
      fail('GL account '||p_concat||' is ambiguous in COA '||p_coa_id||'.');
  end ccid;


  function has_profile_fields(r in t_stg) return boolean is
  begin
    return r.profile_class_name is not null or r.collector_name is not null or
           r.credit_checking is not null or r.credit_hold is not null or r.payment_term_name is not null or
           r.send_statements is not null or r.statement_cycle_name is not null or
           r.discount_terms is not null or r.override_terms is not null or r.dunning_letters is not null or
           r.dunning_letter_set is not null or r.autocash_rule_name is not null or r.grouping_rule_name is not null or
           r.credit_rating is not null or r.risk_code is not null or r.tolerance is not null;
  end has_profile_fields;


  procedure profile_record(
  r in t_stg,
  p_term_id in number,
  p_profile out nocopy hz_customer_profile_v2pub.customer_profile_rec_type
  ) is
  begin
    select
    (select hcpc.profile_class_id from hz_cust_profile_classes hcpc where hcpc.name=r.profile_class_name),
    (select ac.collector_id from ar_collectors ac where ac.name=r.collector_name and ac.status='A' and nvl(ac.inactive_date,trunc(sysdate))>=trunc(sysdate)),
    (select asc1.statement_cycle_id from ar_statement_cycles asc1 where asc1.name=r.statement_cycle_name and asc1.status='A'),
    (select adls.dunning_letter_set_id from ar_dunning_letter_sets adls where adls.name=r.dunning_letter_set and adls.status='A'),
    (select aah.autocash_hierarchy_id from ar_autocash_hierarchies aah where aah.hierarchy_name=r.autocash_rule_name and aah.status='A'),
    (select rgr.grouping_rule_id from ra_grouping_rules rgr where rgr.name=r.grouping_rule_name)
    into p_profile.profile_class_id,p_profile.collector_id,p_profile.statement_cycle_id,
    p_profile.dunning_letter_set_id,p_profile.autocash_hierarchy_id,p_profile.grouping_rule_id
    from dual;

    require_match(r.profile_class_name,p_profile.profile_class_id,'Profile class');
    require_match(r.collector_name,p_profile.collector_id,'Collector');
    require_match(r.statement_cycle_name,p_profile.statement_cycle_id,'Statement cycle');
    require_match(r.dunning_letter_set,p_profile.dunning_letter_set_id,'Dunning letter set');
    require_match(r.autocash_rule_name,p_profile.autocash_hierarchy_id,'AutoCash rule');
    require_match(r.grouping_rule_name,p_profile.grouping_rule_id,'Grouping rule');

    p_profile.status:='A';
    p_profile.standard_terms:=p_term_id;
    p_profile.credit_checking:=r.credit_checking;
    p_profile.credit_hold:=r.credit_hold;
    p_profile.send_statements:=r.send_statements;
    p_profile.discount_terms:=r.discount_terms;
    p_profile.override_terms:=r.override_terms;
    p_profile.dunning_letters:=r.dunning_letters;
    p_profile.credit_rating:=r.credit_rating;
    p_profile.risk_code:=r.risk_code;
    p_profile.tolerance:=r.tolerance;
    p_profile.created_by_module:=g_created_by_mod;
    p_profile.application_id:=g_appl_id;
  end profile_record;


  function profile_id(p_account in number, p_site_use in number) return number is
  l_id number;
  l_inactive_cnt number;
  begin
    select hcp.cust_account_profile_id
    into l_id
    from hz_customer_profiles hcp
    where hcp.cust_account_id=p_account and
    hcp.site_use_id=p_site_use and
    hcp.status='A';
    return l_id;
  exception
    when no_data_found then
      select count(*)
      into l_inactive_cnt
      from hz_customer_profiles hcp
      where hcp.cust_account_id=p_account and
      hcp.site_use_id=p_site_use;
      if l_inactive_cnt>0 then
        fail('An inactive HZ_CUSTOMER_PROFILES row exists without an active profile for the target BILL_TO site use.');
      end if;
      return null;
    when too_many_rows then
      fail('Multiple active HZ_CUSTOMER_PROFILES rows exist for the target BILL_TO site use.');
  end profile_id;


  procedure init_and_check_header(
  p_batch in number,
  p_org in number,
  p_mode in varchar2,
  p_retry in varchar2,
  p_ctx out nocopy t_context
  ) is
  l_hdr t_stg;
  l_ou_name hr_operating_units.name%type;
  l_ledger_id gl_ledgers.ledger_id%type;
  l_global_name global_name.global_name%type;
  l_db_env varchar2(128);
  l_expected_cnt number;
  l_actual_cnt number;
  l_min_seq number;
  l_max_seq number;
  l_mismatch_cnt number;
  l_new_cnt number;
  l_validated_cnt number;
  l_error_cnt number;
  l_conflict_cnt number;
  l_lookup_cnt number;
  l_retry varchar2(32767):=upper(trim(nvl(p_retry,'N')));
  begin
    p_ctx.run_mode:=upper(trim(p_mode));
    if p_batch is null or p_org is null then
      fail('Batch ID and Target Operating Unit ID are required.');
    end if;
    if p_ctx.run_mode is null or p_ctx.run_mode not in ('VALIDATE','IMPORT') then
      fail('Run Mode must be VALIDATE or IMPORT.');
    end if;
    case l_retry
      when 'YES' then l_retry:='Y';
      when 'NO' then l_retry:='N';
      else null;
    end case;
    if l_retry is null or l_retry not in ('Y','N') then
      fail('Retry Errors Only must be Y or N.');
    end if;
    p_ctx.req_id:=nvl(fnd_global.conc_request_id,-1);
    p_ctx.org_id:=p_org;
    p_ctx.retry_status:=case when l_retry='Y' then 'ERROR' else 'VALIDATED' end;
    p_ctx.new_status:=case when p_ctx.run_mode='VALIDATE' then 'NEW' when l_retry='Y' then 'VALIDATED' end;

    select count(*)
    into l_lookup_cnt
    from ar_lookups al
    where al.lookup_type='HZ_CREATED_BY_MODULES' and
    al.lookup_code=g_created_by_mod and
    al.enabled_flag='Y' and
    trunc(sysdate) between nvl(al.start_date_active,trunc(sysdate)) and nvl(al.end_date_active,trunc(sysdate));

    if l_lookup_cnt=0 then
      fail('Active AR lookup HZ_CREATED_BY_MODULES / '||g_created_by_mod||' is required.');
    end if;

    begin
      select s.*
      into l_hdr
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no=0 and
      s.record_type='HEADER';
    exception
      when no_data_found then
        fail('Batch '||p_batch||' is missing its sequence-zero HEADER.');
    end;

    begin
      select gn.global_name
      into l_global_name
      from global_name gn;
    exception
      when no_data_found then
        l_global_name:=null;
    end;
    l_db_env:=nvl(upper(regexp_substr(l_global_name,'^[^.]+')),upper(sys_context('USERENV','DB_NAME')));
    if l_db_env is null or l_db_env not in ('PTRXI','TTRXI','DTRXI4') or
       trim(l_hdr.action_mode) is null or upper(trim(l_hdr.action_mode))<>l_db_env then
      fail('HEADER target environment '||nvl(l_hdr.action_mode,'<null>')||
           ' does not match an allowed EBS instance ('||nvl(l_db_env,'<unknown>')||').');
    end if;
    if trim(l_hdr.record_ref_code) is null or not regexp_like(trim(l_hdr.record_ref_code),'^[0-9A-Fa-f]{32}$') then
      fail('HEADER batch UUID (record_ref_code) is missing or malformed.');
    end if;
    if l_hdr.export_mode is null or l_hdr.export_mode not in ('DRY_RUN','CUTOVER','DELTA_RETRY') then
      fail('HEADER export_mode must be DRY_RUN, CUTOVER or DELTA_RETRY.');
    end if;
    if l_hdr.export_mode='CUTOVER' and l_db_env<>'PTRXI' then
      fail('CUTOVER batches may only run on PTRXI. Use DRY_RUN or DELTA_RETRY on clone instances.');
    end if;
    if l_db_env='PTRXI' and l_hdr.export_mode='DRY_RUN' and p_ctx.run_mode='IMPORT' then
      fail('DRY_RUN batches cannot be imported on PTRXI.');
    end if;
    p_ctx.header_status:=l_hdr.load_status;

    if l_hdr.src_org_id is null or l_hdr.target_org_id is null or
       l_hdr.src_org_id=l_hdr.target_org_id or trim(l_hdr.target_bsv) is null then
      fail('The HEADER must identify different source and target OUs and a target balancing segment.');
    end if;
    if l_hdr.target_org_id<>p_org then
      fail('The HEADER target OU must match the requested target OU.');
    end if;

    l_expected_cnt:=l_hdr.src_ebs_id_1;
    select
    count(*),
    min(s.seq_no),
    max(s.seq_no),
    count(case when s.record_type='HEADER' or
      decode(s.project_id,l_hdr.project_id,1,0)=0 or
      decode(s.snapshot_revision,l_hdr.snapshot_revision,1,0)=0 or
      decode(s.export_mode,l_hdr.export_mode,1,0)=0 or
      decode(s.src_org_id,l_hdr.src_org_id,1,0)=0 or
      decode(s.target_org_id,l_hdr.target_org_id,1,0)=0 or
      decode(s.target_bsv,l_hdr.target_bsv,1,0)=0 then 1 end),
    count(case when s.load_status='NEW' then 1 end),
    count(case when s.load_status='VALIDATED' then 1 end),
    count(case when s.load_status='ERROR' then 1 end)
    into l_actual_cnt,l_min_seq,l_max_seq,l_mismatch_cnt,l_new_cnt,l_validated_cnt,l_error_cnt
    from xxcr_ebs_cust_load_stg s
    where s.batch_id=p_batch and
    s.seq_no<>0;

    if l_expected_cnt is null or l_expected_cnt<=0 or l_actual_cnt<>l_expected_cnt or
       l_min_seq<>1 or l_max_seq<>l_expected_cnt then
      fail('HEADER expects '||nvl(to_char(l_expected_cnt),'<null>')||
           ' detail rows at sequences 1 through that count. Found '||l_actual_cnt||' rows with range '||
           nvl(to_char(l_min_seq),'<null>')||' through '||nvl(to_char(l_max_seq),'<null>')||'.');
    end if;
    if l_mismatch_cnt>0 then
      fail(l_mismatch_cnt||' detail row(s) have another HEADER or differ from its rollout metadata.');
    end if;

    if p_ctx.run_mode='VALIDATE' and l_retry='Y' and l_new_cnt+l_error_cnt=0 then
      fail('Retry VALIDATE requires at least one NEW or ERROR detail row.');
    end if;
    if p_ctx.run_mode='IMPORT' then
      if l_retry='N' and (l_hdr.load_status<>'VALIDATED' or l_new_cnt>0 or l_error_cnt>0) then
        fail('Run a clean VALIDATE before normal IMPORT. HEADER must be VALIDATED with no NEW or ERROR detail rows.');
      end if;
      if l_retry='Y' and (l_hdr.load_status<>'VALIDATED' or l_new_cnt>0 or l_error_cnt+l_validated_cnt=0) then
        fail('Retry IMPORT requires a VALIDATED HEADER, no NEW detail rows and at least one ERROR or unprocessed VALIDATED detail row.');
      end if;
    end if;

    select count(*)
    into l_conflict_cnt
    from (
      select s.parent_stg_cust_id,s.target_org_id,s.site_use_code
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no>0 and
      s.record_type='SITE_USE' and
      s.primary_flag='Y'
      group by s.parent_stg_cust_id,s.target_org_id,s.site_use_code
      having count(*)>1
    );

    if l_conflict_cnt>0 then
      fail('The batch requests more than one primary SITE_USE for the same customer, target OU and site-use code.');
    end if;

    select count(*)
    into l_conflict_cnt
    from (
      select s.parent_stg_cust_id,s.parent_stg_site_id
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no>0 and
      s.record_type='CONTACT' and
      s.primary_flag='Y'
      group by s.parent_stg_cust_id,s.parent_stg_site_id
      having count(*)>1
    );

    if l_conflict_cnt>0 then
      fail('The batch requests more than one primary CONTACT for the same customer and site.');
    end if;

    select count(*)
    into l_conflict_cnt
    from xxcr_ebs_cust_load_stg s
    where s.batch_id=p_batch and
    s.seq_no>0 and
    s.record_type='PAYMENT_INSTR' and
    s.assignment_source='AR_RECEIPT_METHOD' and
    (s.primary_flag is not null and s.primary_flag not in ('Y','N') or
     s.primary_flag='Y' and s.order_of_pref is not null and s.order_of_pref<>1 or
     s.primary_flag='N' and s.order_of_pref=1);

    if l_conflict_cnt>0 then
      fail('AR_RECEIPT_METHOD rows contain an invalid or contradictory primary_flag and order_of_pref combination.');
    end if;

    select count(*)
    into l_conflict_cnt
    from (
      select s.parent_stg_cust_id,s.parent_stg_site_use_id
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no>0 and
      s.record_type='PAYMENT_INSTR' and
      s.assignment_source='AR_RECEIPT_METHOD' and
      nvl(s.primary_flag,case when s.order_of_pref=1 then 'Y' end)='Y'
      group by s.parent_stg_cust_id,s.parent_stg_site_use_id
      having count(*)>1
    );

    if l_conflict_cnt>0 then
      fail('The batch requests more than one primary receipt method for the same customer and BILL_TO site use.');
    end if;

    select count(*)
    into l_conflict_cnt
    from (
      select s.parent_stg_site_use_id,upper(trim(s.currency_code))
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no>0 and
      s.record_type='PROF_AMT'
      group by s.parent_stg_site_use_id,upper(trim(s.currency_code))
      having count(*)>1
    );

    if l_conflict_cnt>0 then
      fail('The batch contains duplicate PROF_AMT currencies for the same BILL_TO site use.');
    end if;

    select count(*)
    into l_conflict_cnt
    from xxcr_ebs_cust_load_stg s
    where s.batch_id=p_batch and
    s.seq_no>0 and
    s.record_type='PAYMENT_INSTR' and
    s.assignment_source='IBY_INSTRUMENT' and
    s.order_of_pref is not null and
    (s.order_of_pref<=0 or s.order_of_pref<>trunc(s.order_of_pref));

    if l_conflict_cnt>0 then
      fail('IBY_INSTRUMENT order_of_pref must be a positive whole number.');
    end if;

    select count(*)
    into l_conflict_cnt
    from (
      select s.parent_stg_cust_id,s.parent_stg_site_use_id,s.instrument_type,s.order_of_pref
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no>0 and
      s.record_type='PAYMENT_INSTR' and
      s.assignment_source='IBY_INSTRUMENT' and
      s.order_of_pref is not null
      group by s.parent_stg_cust_id,s.parent_stg_site_use_id,s.instrument_type,s.order_of_pref
      having count(*)>1
    );

    if l_conflict_cnt>0 then
      fail('The batch contains duplicate IBY_INSTRUMENT order_of_pref values for the same customer, site use and instrument type.');
    end if;

    mo_global.init('AR');
    begin
      select hou.name,hou.set_of_books_id,gl.chart_of_accounts_id
      into l_ou_name,l_ledger_id,p_ctx.coa_id
      from hr_operating_units hou,
      gl_ledgers gl
      where hou.organization_id=p_org and
      hou.set_of_books_id=gl.ledger_id;
    exception
      when no_data_found then
        fail('Target OU or its ledger does not exist: '||p_org);
    end;
    if nvl(mo_global.check_access(p_org),'N')<>'Y' then
      fail('The current responsibility has no Receivables access to target OU '||p_org||'.');
    end if;
    mo_global.set_policy_context('S',p_org);

    fnd_file.put_line(fnd_file.log,'Batch '||p_batch||', '||p_ctx.run_mode||', instance '||l_db_env||
                     ', target OU '||p_org||' ('||l_ou_name||'), ledger '||l_ledger_id||', COA '||p_ctx.coa_id||
                     ', data rows '||l_actual_cnt||'.');
  end init_and_check_header;


  procedure customer_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  begin
    if nvl(r.action_mode,'?')<>'EXTEND_OU' then
      fail('CUSTOMER action must be EXTEND_OU.');
    end if;
    if r.src_ebs_id_1 is null or r.src_ebs_id_2 is null or r.account_number is null then
      fail('CUSTOMER requires src_ebs_id_1 (cust_account_id), src_ebs_id_2 (party_id) and account_number.');
    end if;

    select hca.cust_account_id,hp.party_id
    into p_result.primary_id,p_result.secondary_id
    from hz_cust_accounts hca,
    hz_parties hp
    where hca.cust_account_id=r.src_ebs_id_1 and
    hca.party_id=r.src_ebs_id_2 and
    hca.account_number=r.account_number and
    hca.status='A' and
    hp.party_id=hca.party_id and
    hp.status='A' and
    (r.party_type is null or upper(trim(hp.party_type))=upper(trim(r.party_type)));

    if p_ctx.run_mode='IMPORT' then
      p_result.status:='SKIPPED_EXISTS';
    end if;
  exception
    when no_data_found then
      fail('src_ebs_id_1 (cust_account_id)/src_ebs_id_2 (party_id) must match an active HZ_CUST_ACCOUNTS / HZ_PARTIES pair with the staged account_number and party_type.');
  end customer_row;


  procedure validate_party_site_emails(p_party_id in number,p_src_party_site_id in number) is
  function active_lookup(p_type in varchar2,p_code in varchar2) return boolean is
  l_count number;
  begin
    select count(*)
    into l_count
    from ar_lookups al
    where al.lookup_type=p_type and
    al.lookup_code=p_code and
    al.enabled_flag='Y' and
    trunc(sysdate) between nvl(al.start_date_active,trunc(sysdate)) and nvl(al.end_date_active,trunc(sysdate));

    return l_count>0;
  end active_lookup;
  begin
    if p_party_id is null or p_src_party_site_id is null then
      return;
    end if;

    for c in (
      select distinct upper(trim(hcp.contact_point_purpose)) purpose_code,
      upper(trim(hcp.email_format)) email_format_code
      from hz_party_sites hps,
      hz_contact_points hcp
      where hps.party_site_id=p_src_party_site_id and
      hps.party_id=p_party_id and
      hps.status='A' and
      hcp.owner_table_name='HZ_PARTY_SITES' and
      hcp.owner_table_id=hps.party_site_id and
      hcp.contact_point_type='EMAIL' and
      hcp.status='A' and
      upper(trim(hcp.contact_point_purpose)) in ('TX-CUS-INV','TX-CUS-STM','TX-EXL-STMT') and
      trim(hcp.email_address) is not null
    ) loop
      if not active_lookup('CONTACT_POINT_PURPOSE',c.purpose_code) then
        fail('Inactive or unknown contact point purpose on source party site: '||c.purpose_code);
      end if;
      if c.email_format_code is not null and not active_lookup('EMAIL_FORMAT',c.email_format_code) then
        fail('Inactive or unknown email format on source party site: '||c.email_format_code);
      end if;
    end loop;
  end validate_party_site_emails;


  procedure copy_party_site_emails(p_party_id in number,p_src_party_site_id in number,p_new_party_site_id in number) is
  l_empty_point hz_contact_point_v2pub.contact_point_rec_type;
  l_empty_email hz_contact_point_v2pub.email_rec_type;
  l_point hz_contact_point_v2pub.contact_point_rec_type;
  l_email hz_contact_point_v2pub.email_rec_type;
  l_point_id number;
  l_msg t_api_msg;
  begin
    if p_party_id is null or p_src_party_site_id is null or p_new_party_site_id is null or p_src_party_site_id=p_new_party_site_id then
      return;
    end if;

    for c in (
      select x.contact_point_purpose,x.email_format,x.email_address,x.primary_flag
      from
      (
        select hcp.contact_point_purpose,hcp.email_format,hcp.email_address,hcp.primary_flag,hcp.contact_point_id,
        row_number() over (
          partition by upper(trim(hcp.contact_point_purpose)),lower(trim(hcp.email_address))
          order by decode(nvl(hcp.primary_flag,'N'),'Y',1,2),hcp.contact_point_id
        ) rn
        from hz_party_sites hps,
        hz_contact_points hcp
        where hps.party_site_id=p_src_party_site_id and
        hps.party_id=p_party_id and
        hps.status='A' and
        hcp.owner_table_name='HZ_PARTY_SITES' and
        hcp.owner_table_id=hps.party_site_id and
        hcp.contact_point_type='EMAIL' and
        hcp.status='A' and
        upper(trim(hcp.contact_point_purpose)) in ('TX-CUS-INV','TX-CUS-STM','TX-EXL-STMT') and
        trim(hcp.email_address) is not null
      ) x
      where x.rn=1 and
      not exists (
        select null
        from hz_contact_points hcp2
        where hcp2.owner_table_name='HZ_PARTY_SITES' and
        hcp2.owner_table_id=p_new_party_site_id and
        hcp2.contact_point_type='EMAIL' and
        hcp2.status='A' and
        upper(trim(hcp2.contact_point_purpose))=upper(trim(x.contact_point_purpose)) and
        lower(trim(hcp2.email_address))=lower(trim(x.email_address))
      )
      order by decode(nvl(x.primary_flag,'N'),'Y',1,2),x.contact_point_id
    ) loop
      l_point:=l_empty_point;
      l_email:=l_empty_email;
      l_point.contact_point_type:='EMAIL';
      l_point.status:='A';
      l_point.owner_table_name:='HZ_PARTY_SITES';
      l_point.owner_table_id:=p_new_party_site_id;
      l_point.contact_point_purpose:=c.contact_point_purpose;
      l_point.primary_flag:=c.primary_flag;
      l_point.created_by_module:=g_created_by_mod;
      l_point.application_id:=g_appl_id;
      l_email.email_format:=c.email_format;
      l_email.email_address:=c.email_address;
      hz_contact_point_v2pub.create_email_contact_point(
      p_init_msg_list=>fnd_api.g_true,
      p_contact_point_rec=>l_point,
      p_email_rec=>l_email,
      x_contact_point_id=>l_point_id,
      x_return_status=>l_msg.status,
      x_msg_count=>l_msg.msg_count,
      x_msg_data=>l_msg.msg_data
      );
      api_ok('Copy party site delivery email',l_msg);
    end loop;
  end copy_party_site_emails;


  procedure site_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  -- Pass 2: resolve a party site and extend it into the target OU.
  l_parent t_stg;
  l_party_id hz_parties.party_id%type;
  l_location hz_location_v2pub.location_rec_type;
  l_party_site hz_party_site_v2pub.party_site_rec_type;
  l_site hz_cust_account_site_v2pub.cust_acct_site_rec_type;
  l_msg t_api_msg;
  l_location_id number;
  l_site_number hz_party_sites.party_site_number%type;
  l_territory number;
  l_active_sites number;
  l_existing_site hz_cust_acct_sites_all%rowtype;
  begin
    l_parent:=parent_row(p_ctx,r.batch_id,'CUSTOMER',r.parent_stg_cust_id);
    l_party_id:=l_parent.ebs_secondary_id;
    if r.action_mode is null or r.action_mode not in ('REUSE_PARTY_SITE','NEW_ADDRESS') then
      fail('SITE action must be REUSE_PARTY_SITE or NEW_ADDRESS.');
    end if;
    if lengthb(r.ece_tp_location_code)>40 then
      fail('ECE TP location code exceeds 40 bytes.');
    end if;

    if r.action_mode='REUSE_PARTY_SITE' then
      begin
        select hps.party_site_id
        into p_result.secondary_id
        from hz_party_sites hps
        where hps.party_site_id=r.src_ebs_id_2 and
        hps.party_id=l_party_id and
        hps.status='A' and
        (r.src_ebs_id_3 is null or hps.location_id=r.src_ebs_id_3);
      exception
        when no_data_found then
          fail('The source party site is missing, inactive, belongs to another party or has a different location ID.');
      end;
    else
      if trim(r.country) is null or trim(r.address1) is null then
        fail('Country and address1 are required for a new address.');
      end if;
      begin
        select 1
        into l_territory
        from fnd_territories ft
        where ft.territory_code=upper(trim(r.country));
      exception
        when no_data_found then
          fail('Country does not resolve to an EBS territory: '||r.country);
      end;

      begin
        select hps.party_site_id
        into p_result.secondary_id
        from hz_party_sites hps,
             hz_locations hl
        where hps.party_id=l_party_id and
        hps.location_id=hl.location_id and
        hps.status='A' and
        trunc(sysdate) between nvl(trunc(hl.address_effective_date),trunc(sysdate)) and
        nvl(trunc(hl.address_expiration_date),trunc(sysdate)) and
        decode(upper(trim(hl.country)),upper(trim(r.country)),1,0)=1 and
        decode(upper(trim(hl.address1)),upper(trim(r.address1)),1,0)=1 and
        decode(upper(trim(hl.address2)),upper(trim(r.address2)),1,0)=1 and
        decode(upper(trim(hl.address3)),upper(trim(r.address3)),1,0)=1 and
        decode(upper(trim(hl.address4)),upper(trim(r.address4)),1,0)=1 and
        decode(upper(trim(hl.city)),upper(trim(r.city)),1,0)=1 and
        decode(upper(trim(hl.state)),upper(trim(r.state)),1,0)=1 and
        decode(upper(trim(hl.province)),upper(trim(r.province)),1,0)=1 and
        decode(upper(trim(hl.county)),upper(trim(r.county)),1,0)=1 and
        decode(upper(trim(hl.postal_code)),upper(trim(r.postal_code)),1,0)=1;
      exception
        when no_data_found then
          p_result.secondary_id:=null;
        when too_many_rows then
          fail('Multiple active party sites match the address. Specify REUSE_PARTY_SITE and the correct ID.');
      end;
    end if;

    if p_result.secondary_id is not null then
      begin
        select hcasa.*
        into l_existing_site
        from hz_cust_acct_sites_all hcasa
        where hcasa.cust_account_id=l_parent.ebs_primary_id and
        hcasa.party_site_id=p_result.secondary_id and
        hcasa.org_id=p_ctx.org_id;

        p_result.primary_id:=l_existing_site.cust_acct_site_id;
        if nvl(l_existing_site.status,'?')<>'A' then
          fail('The matching target account site is inactive.');
        end if;
        if not same_text(l_existing_site.attribute11,r.site_rps_hold_flag) then
          fail('The matching target account site has a different RPS hold flag (attribute11).');
        end if;
        if r.ece_tp_location_code is not null and not same_text(l_existing_site.ece_tp_location_code,r.ece_tp_location_code) then
          fail('The matching target account site has a different ECE TP location code.');
        end if;
        if r.customer_category_code is not null and not same_text(l_existing_site.customer_category_code,r.customer_category_code) then
          fail('The matching target account site has a different customer category code.');
        end if;
        if r.dff_context is not null and not same_text(l_existing_site.attribute_category,r.dff_context) then
          fail('The matching target account site has a different DFF context (attribute_category).');
        end if;
        if r.site_pricing_cust_cat is not null and not same_text(l_existing_site.attribute1,r.site_pricing_cust_cat) or
           r.site_vertex_geocode is not null and not same_text(l_existing_site.attribute7,r.site_vertex_geocode) or
           r.site_ups_acct_num is not null and not same_text(l_existing_site.attribute8,r.site_ups_acct_num) or
           r.site_fedex_acct_num is not null and not same_text(l_existing_site.attribute9,r.site_fedex_acct_num) or
           r.site_frt_pay_term is not null and not same_text(l_existing_site.attribute10,r.site_frt_pay_term) or
           r.site_third_party_name is not null and not same_text(l_existing_site.attribute12,r.site_third_party_name) or
           r.site_sales_currency is not null and not same_text(l_existing_site.attribute20,r.site_sales_currency) then
          fail('The matching target account site has different managed site DFF attributes.');
        end if;
        if p_ctx.run_mode='IMPORT' then
          p_result.status:='SKIPPED_EXISTS';
        end if;
        return;
      exception
        when no_data_found then
          p_result.primary_id:=null;
      end;
    end if;

    if p_result.secondary_id is null then
      select count(*)
      into l_active_sites
      from hz_party_sites hps
      where hps.party_id=l_party_id and
      hps.status='A';

      -- TCA makes a party's first active address identifying.
      if l_active_sites=0 then
        fail('Creating the first active address would change the existing party identifying address.');
      end if;
      validate_party_site_emails(l_party_id,r.src_ebs_id_2);
    end if;

    if p_ctx.run_mode='VALIDATE' then
      return;
    end if;
    if p_result.secondary_id is null then
      l_location.country:=upper(trim(r.country));
      l_location.address1:=r.address1;
      l_location.address2:=r.address2;
      l_location.address3:=r.address3;
      l_location.address4:=r.address4;
      l_location.city:=r.city;
      l_location.state:=r.state;
      l_location.province:=r.province;
      l_location.county:=r.county;
      l_location.postal_code:=r.postal_code;
      l_location.created_by_module:=g_created_by_mod;
      l_location.application_id:=g_appl_id;
      hz_location_v2pub.create_location(
      p_init_msg_list=>fnd_api.g_true,
      p_location_rec=>l_location,
      x_location_id=>l_location_id,
      x_return_status=>l_msg.status,
      x_msg_count=>l_msg.msg_count,
      x_msg_data=>l_msg.msg_data
      );
      api_ok('Create location',l_msg);

      l_party_site.party_id:=l_party_id;
      l_party_site.location_id:=l_location_id;
      l_party_site.party_site_name:=r.party_site_name;
      l_party_site.identifying_address_flag:='N';
      l_party_site.status:='A';
      l_party_site.created_by_module:=g_created_by_mod;
      l_party_site.application_id:=g_appl_id;
      hz_party_site_v2pub.create_party_site(
      p_init_msg_list=>fnd_api.g_true,
      p_party_site_rec=>l_party_site,
      x_party_site_id=>p_result.secondary_id,
      x_party_site_number=>l_site_number,
      x_return_status=>l_msg.status,
      x_msg_count=>l_msg.msg_count,
      x_msg_data=>l_msg.msg_data
      );
      api_ok('Create party site',l_msg);
      copy_party_site_emails(l_party_id,r.src_ebs_id_2,p_result.secondary_id);
    end if;

    l_site.cust_account_id:=l_parent.ebs_primary_id;
    l_site.party_site_id:=p_result.secondary_id;
    l_site.org_id:=p_ctx.org_id;
    l_site.status:='A';
    l_site.customer_category_code:=r.customer_category_code;
    l_site.ece_tp_location_code:=r.ece_tp_location_code;
    l_site.attribute_category:=r.dff_context;
    l_site.attribute1:=r.site_pricing_cust_cat;
    l_site.attribute7:=r.site_vertex_geocode;
    l_site.attribute8:=r.site_ups_acct_num;
    l_site.attribute9:=r.site_fedex_acct_num;
    l_site.attribute10:=r.site_frt_pay_term;
    l_site.attribute11:=r.site_rps_hold_flag;
    l_site.attribute12:=r.site_third_party_name;
    l_site.attribute20:=r.site_sales_currency;
    l_site.created_by_module:=g_created_by_mod;
    l_site.application_id:=g_appl_id;
    hz_cust_account_site_v2pub.create_cust_acct_site(
    p_init_msg_list=>fnd_api.g_true,
    p_cust_acct_site_rec=>l_site,
    x_cust_acct_site_id=>p_result.primary_id,
    x_return_status=>l_msg.status,
    x_msg_count=>l_msg.msg_count,
    x_msg_data=>l_msg.msg_data
    );
    api_ok('Create customer account site',l_msg);
  end site_row;


  procedure check_site_use_primary(p_ctx in t_context, r in t_stg, p_account_id in number, p_site_use_id in number) is
  l_conflicts number;
  l_batch_primary number;
  begin
    if r.primary_flag='Y' then
      select count(*)
      into l_conflicts
      from hz_cust_acct_sites_all hcasa,
           hz_cust_site_uses_all hcsua
      where hcasa.cust_account_id=p_account_id and
      hcasa.org_id=p_ctx.org_id and
      hcasa.status='A' and
      hcsua.cust_acct_site_id=hcasa.cust_acct_site_id and
      hcsua.org_id=p_ctx.org_id and
      hcsua.site_use_code=r.site_use_code and
      hcsua.status='A' and
      hcsua.primary_flag='Y' and
      (p_site_use_id is null or hcsua.site_use_id<>p_site_use_id);

      if l_conflicts>0 then
        fail('A different primary site use already exists in the target OU at sequence '||r.seq_no||'.');
      end if;
    elsif p_site_use_id is null then
      select count(*)
      into l_conflicts
      from hz_cust_acct_sites_all hcasa,
           hz_cust_site_uses_all hcsua
      where hcasa.cust_account_id=p_account_id and
      hcasa.org_id=p_ctx.org_id and
      hcasa.status='A' and
      hcsua.cust_acct_site_id=hcasa.cust_acct_site_id and
      hcsua.org_id=p_ctx.org_id and
      hcsua.site_use_code=r.site_use_code and
      hcsua.status='A' and
      hcsua.primary_flag='Y';

      if l_conflicts=0 then
        if p_ctx.run_mode='IMPORT' then
          fail('Cannot create secondary SITE_USE when no active primary SITE_USE exists in the target OU; TCA would auto-promote this row to primary.');
        end if;

        select count(*)
        into l_batch_primary
        from xxcr_ebs_cust_load_stg s
        where s.batch_id=r.batch_id and
        s.seq_no>0 and
        s.seq_no<>r.seq_no and
        s.record_type='SITE_USE' and
        s.parent_stg_cust_id=r.parent_stg_cust_id and
        s.target_org_id=r.target_org_id and
        s.site_use_code=r.site_use_code and
        s.primary_flag='Y' and
        s.load_status<>'ERROR';

        if l_batch_primary=0 then
          fail('No active primary SITE_USE exists in the target OU or is planned in this batch for '||r.site_use_code||'; TCA would auto-promote a secondary site use to primary.');
        end if;
      end if;
    end if;
  end check_site_use_primary;


  procedure site_use_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  -- Pass 3: resolve target setup, create the site use, then create its BILL_TO profile.
  l_customer t_stg;
  l_site t_stg;
  l_site_use hz_cust_account_site_v2pub.cust_site_use_rec_type;
  l_profile hz_customer_profile_v2pub.customer_profile_rec_type;
  l_no_profile hz_customer_profile_v2pub.customer_profile_rec_type;
  l_msg t_api_msg;
  l_existing_su hz_cust_site_uses_all%rowtype;
  l_existing_prof hz_customer_profiles%rowtype;
  l_actual_primary hz_cust_site_uses_all.primary_flag%type;
  l_rec_ccid hz_cust_site_uses_all.gl_id_rec%type;
  l_wants_profile boolean:=false;
  l_match_count number;
  l_bill_to_count number;
  begin
    l_site:=parent_row(p_ctx,r.batch_id,'SITE',r.parent_stg_site_id);
    l_customer:=customer_parent(p_ctx,r,l_site);
    if trim(r.site_use_code) is null or trim(r.location_code) is null then
      fail('Site use code and location code are required.');
    end if;

    if lengthb(r.tax_reference)>50 then
      fail('Tax reference exceeds 50 bytes.');
    end if;

    l_site_use.payment_term_id:=term_id(r.payment_term_name);
    if r.salesrep_name is not null then
      select count(*),min(jrs.salesrep_id)
      into l_match_count,l_site_use.primary_salesrep_id
      from jtf_rs_salesreps jrs,
      jtf_rs_resource_extns_vl jre
      where jrs.resource_id=jre.resource_id and
      jrs.org_id=r.target_org_id and
      upper(trim(nvl(jrs.name,jre.resource_name)))=upper(trim(r.salesrep_name)) and
      jrs.status='A' and
      trunc(sysdate) between nvl(jrs.start_date_active,trunc(sysdate)) and nvl(jrs.end_date_active,trunc(sysdate));

      require_match(r.salesrep_name,l_site_use.primary_salesrep_id,'Salesrep');
      if l_match_count>1 then
        fail('Salesrep is ambiguous in the target OU: '||r.salesrep_name);
      end if;
    end if;

    if r.order_type_name is not null then
      select count(*),min(ottv.transaction_type_id)
      into l_match_count,l_site_use.order_type_id
      from oe_transaction_types_vl ottv,
      oe_transaction_types_all otta
      where ottv.transaction_type_id=otta.transaction_type_id and
      ottv.name=r.order_type_name and
      otta.org_id=p_ctx.org_id and
      otta.transaction_type_code='ORDER' and
      trunc(sysdate) between nvl(otta.start_date_active,trunc(sysdate)) and nvl(otta.end_date_active,trunc(sysdate));

      require_match(r.order_type_name,l_site_use.order_type_id,'Order type');
      if l_match_count>1 then
        fail('Order type is ambiguous in the target OU: '||r.order_type_name);
      end if;
    end if;

    if r.price_list_name is not null then
      select count(*),min(qlhv.list_header_id)
      into l_match_count,l_site_use.price_list_id
      from qp_list_headers_vl qlhv
      where qlhv.name=r.price_list_name and
      qlhv.list_type_code='PRL' and
      qlhv.active_flag='Y' and
      (qlhv.global_flag='Y' or qlhv.orig_org_id=p_ctx.org_id) and
      trunc(sysdate) between nvl(qlhv.start_date_active,trunc(sysdate)) and nvl(qlhv.end_date_active,trunc(sysdate));

      require_match(r.price_list_name,l_site_use.price_list_id,'Price list');
      if l_match_count>1 then
        fail('Price list is ambiguous in the target OU: '||r.price_list_name);
      end if;
    end if;

    if r.warehouse_code is not null then
      select count(*),min(ood.organization_id)
      into l_match_count,l_site_use.warehouse_id
      from org_organization_definitions ood
      where ood.organization_code=r.warehouse_code and
      nvl(ood.disable_date,trunc(sysdate)+1)>trunc(sysdate);

      require_match(r.warehouse_code,l_site_use.warehouse_id,'Warehouse');
      if l_match_count>1 then
        fail('Warehouse is ambiguous: '||r.warehouse_code);
      end if;
    end if;

    l_rec_ccid:=ccid(p_ctx.coa_id,r.gl_rec_concat,r.target_bsv);
    if r.site_use_code='BILL_TO' and l_rec_ccid is null then
      fail('A Receivables GL account is required for BILL_TO.');
    end if;
    l_site_use.gl_id_rec:=l_rec_ccid;
    l_site_use.gl_id_rev:=ccid(p_ctx.coa_id,r.gl_rev_concat,r.target_bsv);
    l_site_use.gl_id_tax:=ccid(p_ctx.coa_id,r.gl_tax_concat,r.target_bsv);
    l_site_use.gl_id_freight:=ccid(p_ctx.coa_id,r.gl_freight_concat,r.target_bsv);

    select count(*)
    into l_match_count
    from fnd_descr_flex_contexts fdfc
    where fdfc.application_id=222 and
    fdfc.descriptive_flexfield_name='RA_SITE_USES_HZ' and
    fdfc.descriptive_flex_context_code=to_char(r.target_org_id) and
    fdfc.enabled_flag='Y';

    if l_match_count>0 then
      l_site_use.attribute_category:=to_char(r.target_org_id);
      l_site_use.attribute19:=r.su_legacy_cust_num;
    else
      l_site_use.attribute_category:=null;
      if r.su_legacy_cust_num is not null then
        fail('Site-use legacy customer number requires an enabled RA_SITE_USES_HZ context for the target OU.');
      end if;
    end if;

    if r.site_use_code<>'BILL_TO' and r.bill_to_location_code is not null then
      begin
        select hcsua.site_use_id
        into l_site_use.bill_to_site_use_id
        from hz_cust_acct_sites_all hcasa,
             hz_cust_site_uses_all hcsua
        where hcasa.cust_account_id=l_customer.ebs_primary_id and
        hcasa.org_id=p_ctx.org_id and
        hcasa.status='A' and
        hcasa.cust_acct_site_id=hcsua.cust_acct_site_id and
        hcsua.org_id=p_ctx.org_id and
        hcsua.site_use_code='BILL_TO' and
        hcsua.location=r.bill_to_location_code and
        hcsua.status='A';
      exception
        when no_data_found then
          l_site_use.bill_to_site_use_id:=null;
          if p_ctx.run_mode='VALIDATE' then
            select count(*)
            into l_bill_to_count
            from xxcr_ebs_cust_load_stg s_bill,
                 xxcr_ebs_cust_load_stg s_site
            where s_bill.batch_id=r.batch_id and
            s_bill.record_type='SITE_USE' and
            s_bill.site_use_code='BILL_TO' and
            s_bill.location_code=r.bill_to_location_code and
            s_bill.load_status='VALIDATED' and
            s_bill.batch_id=s_site.batch_id and
            s_bill.parent_stg_site_id=s_site.stg_row_id and
            s_site.record_type='SITE' and
            s_site.parent_stg_cust_id=l_customer.stg_row_id;
          end if;
          if nvl(l_bill_to_count,0)<>1 then
            fail('Expected one active or validated target BILL_TO at location '||r.bill_to_location_code||'.');
          end if;
      end;
    end if;

    if r.site_use_code='BILL_TO' then
      l_wants_profile:=has_profile_fields(r);
      if not l_wants_profile then
        select count(*)
        into l_match_count
        from xxcr_ebs_cust_load_stg s
        where s.batch_id=r.batch_id and
        s.record_type='PROF_AMT' and
        s.parent_stg_site_use_id=r.stg_row_id;

        l_wants_profile:=l_match_count>0;
      end if;
      if l_wants_profile then
        profile_record(r,l_site_use.payment_term_id,l_profile);
      end if;
    end if;

    if l_site.ebs_primary_id is not null then
      begin
        select hcsua.*
        into l_existing_su
        from hz_cust_site_uses_all hcsua
        where hcsua.cust_acct_site_id=l_site.ebs_primary_id and
        hcsua.site_use_code=r.site_use_code and
        hcsua.org_id=p_ctx.org_id and
        hcsua.location=r.location_code;

        p_result.primary_id:=l_existing_su.site_use_id;
        if nvl(l_existing_su.status,'?')<>'A' then
          fail('The matching target site use is inactive.');
        end if;
        if nvl(l_existing_su.primary_flag,'N')<>nvl(r.primary_flag,'N') then
          fail('The matching target site use has a different primary_flag.');
        end if;
        if l_rec_ccid is not null and not same_num(l_existing_su.gl_id_rec,l_rec_ccid) then
          fail('The matching target site use has a different Receivables GL account.');
        end if;
        if l_site_use.gl_id_rev is not null and not same_num(l_existing_su.gl_id_rev,l_site_use.gl_id_rev) then
          fail('The matching target site use has a different Revenue GL account.');
        end if;
        if l_site_use.gl_id_tax is not null and not same_num(l_existing_su.gl_id_tax,l_site_use.gl_id_tax) then
          fail('The matching target site use has a different Tax GL account.');
        end if;
        if l_site_use.gl_id_freight is not null and not same_num(l_existing_su.gl_id_freight,l_site_use.gl_id_freight) then
          fail('The matching target site use has a different Freight GL account.');
        end if;
        if l_site_use.payment_term_id is not null and not same_num(l_existing_su.payment_term_id,l_site_use.payment_term_id) then
          fail('The matching target site use has a different payment term.');
        end if;
        if r.site_use_code<>'BILL_TO' and r.bill_to_location_code is not null and
           (l_site_use.bill_to_site_use_id is null or not same_num(l_existing_su.bill_to_site_use_id,l_site_use.bill_to_site_use_id)) then
          fail('The matching target site use points to a different or missing BILL_TO site use.');
        end if;
        if l_site_use.primary_salesrep_id is not null and not same_num(l_existing_su.primary_salesrep_id,l_site_use.primary_salesrep_id) or
           l_site_use.order_type_id is not null and not same_num(l_existing_su.order_type_id,l_site_use.order_type_id) or
           l_site_use.price_list_id is not null and not same_num(l_existing_su.price_list_id,l_site_use.price_list_id) or
           l_site_use.warehouse_id is not null and not same_num(l_existing_su.warehouse_id,l_site_use.warehouse_id) then
          fail('The matching target site use has different OM/salesrep setup attributes.');
        end if;
        if r.fob_point is not null and not same_text(l_existing_su.fob_point,r.fob_point) or
           r.freight_term is not null and not same_text(l_existing_su.freight_term,r.freight_term) or
           r.ship_via is not null and not same_text(l_existing_su.ship_via,r.ship_via) or
           r.gsa_indicator is not null and not same_text(l_existing_su.gsa_indicator,r.gsa_indicator) or
           r.tax_code is not null and not same_text(l_existing_su.tax_code,r.tax_code) or
           r.tax_reference is not null and not same_text(l_existing_su.tax_reference,r.tax_reference) or
           r.tax_rounding_rule is not null and not same_text(l_existing_su.tax_rounding_rule,r.tax_rounding_rule) or
           r.tax_header_level_flag is not null and not same_text(l_existing_su.tax_header_level_flag,r.tax_header_level_flag) then
          fail('The matching target site use has different shipping or tax attributes.');
        end if;
        if r.su_legacy_cust_num is not null and (not same_text(l_existing_su.attribute_category,l_site_use.attribute_category) or
           not same_text(l_existing_su.attribute19,r.su_legacy_cust_num)) or
           r.su_eu_vat_val is not null and not same_text(l_existing_su.attribute2,r.su_eu_vat_val) or
           r.su_awp_genie_rep is not null and not same_text(l_existing_su.attribute10,r.su_awp_genie_rep) or
           r.su_awp_util_rep is not null and not same_text(l_existing_su.attribute11,r.su_awp_util_rep) or
           r.su_repository_id is not null and not same_text(l_existing_su.attribute20,r.su_repository_id) then
          fail('The matching target site use has different managed site-use DFF attributes.');
        end if;
        if r.site_use_code='BILL_TO' then
          p_result.secondary_id:=profile_id(l_customer.ebs_primary_id,p_result.primary_id);
          if p_result.secondary_id is not null and l_wants_profile then
            select hcp.*
            into l_existing_prof
            from hz_customer_profiles hcp
            where hcp.cust_account_profile_id=p_result.secondary_id;

            if l_profile.profile_class_id is not null and not same_num(l_existing_prof.profile_class_id,l_profile.profile_class_id) or
               l_profile.collector_id is not null and not same_num(l_existing_prof.collector_id,l_profile.collector_id) or
               l_profile.standard_terms is not null and not same_num(l_existing_prof.standard_terms,l_profile.standard_terms) or
               l_profile.credit_checking is not null and not same_text(l_existing_prof.credit_checking,l_profile.credit_checking) or
               l_profile.credit_hold is not null and nvl(l_existing_prof.credit_hold,'N')<>l_profile.credit_hold or
               l_profile.send_statements is not null and not same_text(l_existing_prof.send_statements,l_profile.send_statements) or
               l_profile.statement_cycle_id is not null and not same_num(l_existing_prof.statement_cycle_id,l_profile.statement_cycle_id) or
               l_profile.discount_terms is not null and not same_text(l_existing_prof.discount_terms,l_profile.discount_terms) or
               l_profile.override_terms is not null and not same_text(l_existing_prof.override_terms,l_profile.override_terms) or
               l_profile.dunning_letters is not null and not same_text(l_existing_prof.dunning_letters,l_profile.dunning_letters) or
               l_profile.dunning_letter_set_id is not null and not same_num(l_existing_prof.dunning_letter_set_id,l_profile.dunning_letter_set_id) or
               l_profile.autocash_hierarchy_id is not null and not same_num(l_existing_prof.autocash_hierarchy_id,l_profile.autocash_hierarchy_id) or
               l_profile.grouping_rule_id is not null and not same_num(l_existing_prof.grouping_rule_id,l_profile.grouping_rule_id) or
               l_profile.credit_rating is not null and not same_text(l_existing_prof.credit_rating,l_profile.credit_rating) or
               l_profile.risk_code is not null and not same_text(l_existing_prof.risk_code,l_profile.risk_code) or
               l_profile.tolerance is not null and not same_num(l_existing_prof.tolerance,l_profile.tolerance) then
              fail('The matching BILL_TO customer profile differs from the staged profile attributes.');
            end if;
          end if;
        end if;
        if p_ctx.run_mode='IMPORT' then
          p_result.status:='SKIPPED_EXISTS';
        end if;
      exception
        when no_data_found then
          p_result.primary_id:=null;
      end;

      if p_result.primary_id is null then
        select count(*)
        into l_match_count
        from hz_cust_site_uses_all hcsua
        where hcsua.cust_acct_site_id=l_site.ebs_primary_id and
        hcsua.site_use_code=r.site_use_code and
        hcsua.org_id=p_ctx.org_id;

        if l_match_count>0 then
          fail('The target account site already has a '||r.site_use_code||' site use under a different location code.');
        end if;
      end if;
    end if;

    check_site_use_primary(p_ctx,r,l_customer.ebs_primary_id,p_result.primary_id);

    if p_ctx.run_mode='VALIDATE' then
      return;
    end if;
    if p_result.primary_id is null then
      l_site_use.cust_acct_site_id:=l_site.ebs_primary_id;
      l_site_use.org_id:=p_ctx.org_id;
      l_site_use.site_use_code:=r.site_use_code;
      l_site_use.location:=r.location_code;
      l_site_use.primary_flag:=nvl(r.primary_flag,'N');
      l_site_use.status:='A';
      l_site_use.fob_point:=r.fob_point;
      l_site_use.freight_term:=r.freight_term;
      l_site_use.ship_via:=r.ship_via;
      l_site_use.gsa_indicator:=r.gsa_indicator;
      l_site_use.tax_code:=r.tax_code;
      l_site_use.tax_reference:=r.tax_reference;
      l_site_use.tax_rounding_rule:=r.tax_rounding_rule;
      l_site_use.tax_header_level_flag:=r.tax_header_level_flag;
      l_site_use.attribute2:=r.su_eu_vat_val;
      l_site_use.attribute10:=r.su_awp_genie_rep;
      l_site_use.attribute11:=r.su_awp_util_rep;
      l_site_use.attribute20:=r.su_repository_id;
      l_site_use.created_by_module:=g_created_by_mod;
      l_site_use.application_id:=g_appl_id;

      hz_cust_account_site_v2pub.create_cust_site_use(
      p_init_msg_list=>fnd_api.g_true,
      p_cust_site_use_rec=>l_site_use,
      p_customer_profile_rec=>l_no_profile,
      p_create_profile=>fnd_api.g_false,
      p_create_profile_amt=>fnd_api.g_false,
      x_site_use_id=>p_result.primary_id,
      x_return_status=>l_msg.status,
      x_msg_count=>l_msg.msg_count,
      x_msg_data=>l_msg.msg_data
      );
      api_ok('Create customer site use',l_msg);
      select hcsua.primary_flag
      into l_actual_primary
      from hz_cust_site_uses_all hcsua
      where hcsua.site_use_id=p_result.primary_id;

      if nvl(l_actual_primary,'N')<>nvl(r.primary_flag,'N') then
        fail('Created SITE_USE primary_flag ('||nvl(l_actual_primary,'<null>')||') differs from staged value ('||nvl(r.primary_flag,'N')||').');
      end if;
    end if;

    if l_wants_profile and p_result.secondary_id is null then
      l_profile.cust_account_id:=l_customer.ebs_primary_id;
      l_profile.site_use_id:=p_result.primary_id;
      hz_customer_profile_v2pub.create_customer_profile(
      p_init_msg_list=>fnd_api.g_true,
      p_customer_profile_rec=>l_profile,
      p_create_profile_amt=>fnd_api.g_false,
      x_cust_account_profile_id=>p_result.secondary_id,
      x_return_status=>l_msg.status,
      x_msg_count=>l_msg.msg_count,
      x_msg_data=>l_msg.msg_data
      );
      api_ok('Create BILL_TO customer profile',l_msg);
      p_result.status:='LOADED';
    end if;
  end site_use_row;


  procedure level_parents(
  p_ctx in t_context,
  r in t_stg,
  p_customer out nocopy t_stg,
  p_site_use out nocopy t_stg
  ) is
  l_site t_stg;
  begin
    if r.parent_stg_site_use_id is null then
      fail(r.record_type||' requires a target OU site-use parent.');
    end if;
    p_site_use:=parent_row(p_ctx,r.batch_id,'SITE_USE',r.parent_stg_site_use_id);
    if (r.record_type='PROF_AMT' or r.record_type='PAYMENT_INSTR' and r.assignment_source='AR_RECEIPT_METHOD') and
       nvl(p_site_use.site_use_code,'?')<>'BILL_TO' then
      fail(r.record_type||' requires a BILL_TO site-use parent.');
    end if;
    if r.parent_stg_site_id is not null and r.parent_stg_site_id<>p_site_use.parent_stg_site_id then
      fail('The site and site-use parents refer to different account sites.');
    end if;
    l_site:=parent_row(p_ctx,r.batch_id,'SITE',p_site_use.parent_stg_site_id);
    p_customer:=customer_parent(p_ctx,r,l_site);
    if p_site_use.parent_stg_cust_id is not null and p_site_use.parent_stg_cust_id<>p_customer.stg_row_id then
      fail('The customer and site-use parents refer to different accounts.');
    end if;
  end level_parents;


  procedure profile_amt_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  -- Pass 4: add missing profile currencies at the target BILL_TO site use.
  l_customer t_stg;
  l_site_use t_stg;
  l_amount hz_customer_profile_v2pub.cust_profile_amt_rec_type;
  l_msg t_api_msg;
  l_currency fnd_currencies.currency_code%type;
  l_profile_id number;
  l_existing_overall hz_cust_profile_amts.overall_credit_limit%type;
  l_existing_trx hz_cust_profile_amts.trx_credit_limit%type;
  l_existing_rate_type hz_cust_profile_amts.exchange_rate_type%type;
  l_existing_min_stmt hz_cust_profile_amts.min_statement_amount%type;
  l_existing_min_dun hz_cust_profile_amts.min_dunning_amount%type;
  begin
    level_parents(p_ctx,r,l_customer,l_site_use);

    begin
      select fc.currency_code
      into l_currency
      from fnd_currencies fc
      where fc.currency_code=r.currency_code and
      fc.enabled_flag='Y';
    exception
      when no_data_found then
        fail('Currency is required and must be enabled: '||nvl(r.currency_code,'<null>'));
    end;

    if l_site_use.ebs_primary_id is not null then
      l_profile_id:=profile_id(l_customer.ebs_primary_id,l_site_use.ebs_primary_id);
    end if;
    if l_profile_id is null then
      if p_ctx.run_mode='VALIDATE' and l_site_use.load_status='VALIDATED' then
        return;
      end if;
      fail('No customer profile exists or is planned for the requested BILL_TO site use.');
    end if;

    begin
      select hcpa.cust_acct_profile_amt_id,hcpa.overall_credit_limit,hcpa.trx_credit_limit,
      hcpa.exchange_rate_type,hcpa.min_statement_amount,hcpa.min_dunning_amount
      into p_result.primary_id,l_existing_overall,l_existing_trx,
      l_existing_rate_type,l_existing_min_stmt,l_existing_min_dun
      from hz_cust_profile_amts hcpa
      where hcpa.cust_account_profile_id=l_profile_id and
      hcpa.currency_code=l_currency;
      if not same_num(l_existing_overall,r.overall_credit_limit) or
         not same_num(l_existing_trx,r.trx_credit_limit) or
         not same_text(l_existing_rate_type,r.exchange_rate_type) or
         not same_num(l_existing_min_stmt,r.min_stmt_amt) or
         not same_num(l_existing_min_dun,r.min_dunning_amt) then
        fail('Existing BILL_TO profile amount differs from staged credit limit or profile amount settings for '||l_currency||'.');
      end if;
      if p_ctx.run_mode='IMPORT' then
        p_result.status:='SKIPPED_EXISTS';
      end if;
      return;
    exception
      when no_data_found then
        p_result.primary_id:=null;
    end;

    if p_ctx.run_mode='VALIDATE' then
      return;
    end if;
    l_amount.cust_account_profile_id:=l_profile_id;
    l_amount.cust_account_id:=l_customer.ebs_primary_id;
    l_amount.site_use_id:=l_site_use.ebs_primary_id;
    l_amount.currency_code:=l_currency;
    l_amount.overall_credit_limit:=r.overall_credit_limit;
    l_amount.trx_credit_limit:=r.trx_credit_limit;
    l_amount.min_statement_amount:=r.min_stmt_amt;
    l_amount.min_dunning_amount:=r.min_dunning_amt;
    l_amount.exchange_rate_type:=r.exchange_rate_type;
    l_amount.created_by_module:=g_created_by_mod;
    l_amount.application_id:=g_appl_id;

    hz_customer_profile_v2pub.create_cust_profile_amt(
    p_init_msg_list=>fnd_api.g_true,
    p_cust_profile_amt_rec=>l_amount,
    x_cust_acct_profile_amt_id=>p_result.primary_id,
    x_return_status=>l_msg.status,
    x_msg_count=>l_msg.msg_count,
    x_msg_data=>l_msg.msg_data
    );
    api_ok('Create profile amount',l_msg);
  end profile_amt_row;


  procedure contact_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  -- Pass 5: create the role at its permitted level and assign missing responsibilities.
  l_customer t_stg;
  l_site t_stg;
  l_person hz_party_v2pub.person_rec_type;
  l_contact hz_party_contact_v2pub.org_contact_rec_type;
  l_role hz_cust_account_role_v2pub.cust_account_role_rec_type;
  l_resp hz_cust_account_role_v2pub.role_responsibility_rec_type;
  l_msg t_api_msg;
  l_party_id hz_parties.party_id%type;
  l_cust_acct_id hz_cust_accounts.cust_account_id%type;
  l_acct_site_id hz_cust_acct_sites_all.cust_acct_site_id%type;
  l_existing_primary hz_cust_account_roles.primary_flag%type;
  l_primary_count number;
  l_person_party_id number;
  l_person_profile_id number;
  l_contact_id number;
  l_relationship_id number;
  l_resp_id number;
  l_resp_count number;
  l_party_number hz_parties.party_number%type;
  l_resp_code varchar2(240);
  l_resp_index pls_integer:=1;
  l_lookup_code ar_lookups.lookup_code%type;

  procedure create_point(p_line_type in varchar2, p_value in varchar2) is
  l_point hz_contact_point_v2pub.contact_point_rec_type;
  l_phone hz_contact_point_v2pub.phone_rec_type;
  l_email hz_contact_point_v2pub.email_rec_type;
  l_point_id number;
  begin
    if p_value is null then
      return;
    end if;
    l_point.owner_table_name:='HZ_PARTIES';
    l_point.owner_table_id:=p_result.secondary_id;
    l_point.status:='A';
    l_point.created_by_module:=g_created_by_mod;
    l_point.application_id:=g_appl_id;
    if p_line_type is null then
      l_point.contact_point_type:='EMAIL';
      l_email.email_address:=p_value;
    else
      l_point.contact_point_type:='PHONE';
      l_phone.phone_line_type:=p_line_type;
      if lengthb(p_value)<=40 then
        l_phone.phone_number:=p_value;
      else
        l_phone.raw_phone_number:=p_value;
      end if;
      if p_line_type='GEN' then
        l_phone.phone_country_code:=r.phone_country_code;
        l_phone.phone_area_code:=r.phone_area_code;
        l_phone.phone_extension:=r.phone_extension;
      end if;
    end if;

    hz_contact_point_v2pub.create_contact_point(
    p_init_msg_list=>fnd_api.g_true,
    p_contact_point_rec=>l_point,
    p_phone_rec=>l_phone,
    p_email_rec=>l_email,
    x_contact_point_id=>l_point_id,
    x_return_status=>l_msg.status,
    x_msg_count=>l_msg.msg_count,
    x_msg_data=>l_msg.msg_data
    );
    api_ok('Create contact point',l_msg);
  end create_point;
  begin
    if r.parent_stg_site_id is null then
      fail('CONTACT requires a target OU site parent.');
    end if;
    l_site:=parent_row(p_ctx,r.batch_id,'SITE',r.parent_stg_site_id);
    l_customer:=customer_parent(p_ctx,r,l_site);
    l_cust_acct_id:=l_customer.ebs_primary_id;
    l_acct_site_id:=l_site.ebs_primary_id;
    l_party_id:=l_customer.ebs_secondary_id;

    if r.action_mode='REUSE_PERSON' then
      begin
        select hr.party_id
        into p_result.secondary_id
        from hz_relationships hr,
             hz_parties hp
        where hr.party_id=r.src_ebs_id_2 and
        hr.object_id=l_party_id and
        hr.subject_type='PERSON' and
        hr.relationship_type='CONTACT' and
        hr.directional_flag='F' and
        hr.status='A' and
        trunc(sysdate) between trunc(hr.start_date) and trunc(nvl(hr.end_date,sysdate)) and
        hr.subject_id=hp.party_id and
        hp.status='A' and
        (r.src_ebs_id_3 is null or hr.subject_id=r.src_ebs_id_3);
      exception
        when no_data_found then
          fail('The source CONTACT relationship is missing, inactive or belongs to another party.');
        when too_many_rows then
          fail('The source CONTACT relationship is ambiguous.');
      end;

      if l_acct_site_id is not null then
        begin
          select hcar.cust_account_role_id,hcar.primary_flag
          into p_result.primary_id,l_existing_primary
          from hz_cust_account_roles hcar
          where hcar.party_id=p_result.secondary_id and
          hcar.cust_account_id=l_cust_acct_id and
          hcar.cust_acct_site_id=l_acct_site_id and
          hcar.role_type='CONTACT' and
          hcar.status='A';
        exception
          when no_data_found then
            p_result.primary_id:=null;
          when too_many_rows then
            fail('Multiple active CONTACT roles match the reused person at the target account site.');
        end;
      end if;
    elsif r.action_mode='NEW_PERSON' then
      if trim(r.first_name) is null and trim(r.last_name) is null then
        fail('A first or last name is required for a new contact.');
      end if;
      if l_acct_site_id is not null then
        begin
          select hcar.cust_account_role_id,hcar.party_id,hcar.primary_flag
          into p_result.primary_id,p_result.secondary_id,l_existing_primary
          from hz_cust_account_roles hcar,
          hz_relationships hr,
          hz_org_contacts hoc,
          hz_parties hp
          where hcar.cust_account_id=l_cust_acct_id and
          hcar.cust_acct_site_id=l_acct_site_id and
          hcar.role_type='CONTACT' and
          hcar.status='A' and
          hcar.party_id=hr.party_id and
          hr.object_id=l_party_id and
          hr.subject_type='PERSON' and
          hr.relationship_type='CONTACT' and
          hr.directional_flag='F' and
          hr.status='A' and
          trunc(sysdate) between trunc(hr.start_date) and trunc(nvl(hr.end_date,sysdate)) and
          hr.relationship_id=hoc.party_relationship_id(+) and
          hr.subject_id=hp.party_id and
          hp.status='A' and
          decode(upper(trim(hp.person_first_name)),upper(trim(r.first_name)),1,0)=1 and
          decode(upper(trim(hp.person_last_name)),upper(trim(r.last_name)),1,0)=1 and
          decode(upper(trim(hoc.job_title)),upper(trim(r.job_title)),1,0)=1 and
          decode(upper(trim(hoc.department)),upper(trim(r.department)),1,0)=1 and
          (
            (trim(r.email_address) is null and
             hp.created_by_module=g_created_by_mod and
             not exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='EMAIL' and
               hcp.status='A' and
               trim(hcp.email_address) is not null
             ) and
             (trim(r.phone_number) is null and not exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='PHONE' and
               hcp.phone_line_type='GEN' and
               hcp.status='A'
             ) or trim(r.phone_number) is not null and exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='PHONE' and
               hcp.phone_line_type='GEN' and
               hcp.status='A' and
               (upper(trim(hcp.phone_number))=upper(trim(r.phone_number)) or upper(trim(hcp.raw_phone_number))=upper(trim(r.phone_number))) and
               decode(upper(trim(hcp.phone_country_code)),upper(trim(r.phone_country_code)),1,0)=1 and
               decode(upper(trim(hcp.phone_area_code)),upper(trim(r.phone_area_code)),1,0)=1 and
               decode(upper(trim(hcp.phone_extension)),upper(trim(r.phone_extension)),1,0)=1
             )) and
             (trim(r.mobile_number) is null and not exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='PHONE' and
               hcp.phone_line_type='MOBILE' and
               hcp.status='A'
             ) or trim(r.mobile_number) is not null and exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='PHONE' and
               hcp.phone_line_type='MOBILE' and
               hcp.status='A' and
               (upper(trim(hcp.phone_number))=upper(trim(r.mobile_number)) or upper(trim(hcp.raw_phone_number))=upper(trim(r.mobile_number)))
             )) and
             (trim(r.fax_number) is null and not exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='PHONE' and
               hcp.phone_line_type='FAX' and
               hcp.status='A'
             ) or trim(r.fax_number) is not null and exists (
               select null
               from hz_contact_points hcp
               where hcp.owner_table_name='HZ_PARTIES' and
               hcp.owner_table_id in (hp.party_id,hr.party_id) and
               hcp.contact_point_type='PHONE' and
               hcp.phone_line_type='FAX' and
               hcp.status='A' and
               (upper(trim(hcp.phone_number))=upper(trim(r.fax_number)) or upper(trim(hcp.raw_phone_number))=upper(trim(r.fax_number)))
             )))
            or
            (trim(r.email_address) is not null and exists (
              select null
              from hz_contact_points hcp
              where hcp.owner_table_name='HZ_PARTIES' and
              hcp.owner_table_id in (hp.party_id,hr.party_id) and
              hcp.contact_point_type='EMAIL' and
              hcp.status='A' and
              upper(trim(hcp.email_address))=upper(trim(r.email_address))
            ))
          );
        exception
          when no_data_found then
            p_result.primary_id:=null;
            p_result.secondary_id:=null;
          when too_many_rows then
            fail('Multiple active CONTACT roles match the new person at the target account site.');
        end;
      end if;
    else
      fail('CONTACT action must be REUSE_PERSON or NEW_PERSON.');
    end if;

    if p_result.primary_id is not null and nvl(l_existing_primary,'N')<>nvl(r.primary_flag,'N') then
      fail('The matching CONTACT role has a different primary_flag.');
    end if;

    if r.primary_flag='Y' and l_acct_site_id is not null then
      -- The account-role API checks primaries even on inactive roles.
      select count(*)
      into l_primary_count
      from hz_cust_account_roles hcar
      where hcar.cust_account_id=l_cust_acct_id and
      hcar.cust_acct_site_id=l_acct_site_id and
      hcar.primary_flag='Y' and
      (p_result.primary_id is null or hcar.cust_account_role_id<>p_result.primary_id);

      if l_primary_count>0 then
        fail('A primary customer account role already exists at the target account site.');
      end if;
    end if;

    if p_ctx.run_mode='IMPORT' then
      if p_result.primary_id is not null then
        p_result.status:='SKIPPED_EXISTS';
      else
        if r.action_mode='NEW_PERSON' then
          l_person.person_first_name:=r.first_name;
          l_person.person_last_name:=r.last_name;
          l_person.created_by_module:=g_created_by_mod;
          l_person.application_id:=g_appl_id;

          hz_party_v2pub.create_person(
          p_init_msg_list=>fnd_api.g_true,
          p_person_rec=>l_person,
          x_party_id=>l_person_party_id,
          x_party_number=>l_party_number,
          x_profile_id=>l_person_profile_id,
          x_return_status=>l_msg.status,
          x_msg_count=>l_msg.msg_count,
          x_msg_data=>l_msg.msg_data
          );
          api_ok('Create contact person',l_msg);

          l_contact.job_title:=r.job_title;
          l_contact.department:=r.department;
          l_contact.created_by_module:=g_created_by_mod;
          l_contact.application_id:=g_appl_id;
          l_contact.party_rel_rec.subject_id:=l_person_party_id;
          l_contact.party_rel_rec.subject_type:='PERSON';
          l_contact.party_rel_rec.subject_table_name:='HZ_PARTIES';
          l_contact.party_rel_rec.object_id:=l_party_id;
          select hp.party_type
          into l_contact.party_rel_rec.object_type
          from hz_parties hp
          where hp.party_id=l_party_id;
          l_contact.party_rel_rec.object_table_name:='HZ_PARTIES';
          l_contact.party_rel_rec.relationship_type:='CONTACT';
          l_contact.party_rel_rec.relationship_code:='CONTACT_OF';
          l_contact.party_rel_rec.start_date:=trunc(sysdate);
          l_contact.party_rel_rec.created_by_module:=g_created_by_mod;
          l_contact.party_rel_rec.application_id:=g_appl_id;

          hz_party_contact_v2pub.create_org_contact(
          p_init_msg_list=>fnd_api.g_true,
          p_org_contact_rec=>l_contact,
          x_org_contact_id=>l_contact_id,
          x_party_rel_id=>l_relationship_id,
          x_party_id=>p_result.secondary_id,
          x_party_number=>l_party_number,
          x_return_status=>l_msg.status,
          x_msg_count=>l_msg.msg_count,
          x_msg_data=>l_msg.msg_data
          );
          api_ok('Create organization contact',l_msg);

          create_point(null,r.email_address);
          create_point('GEN',r.phone_number);
          create_point('MOBILE',r.mobile_number);
          create_point('FAX',r.fax_number);
        end if;

        l_role.party_id:=p_result.secondary_id;
        l_role.cust_account_id:=l_cust_acct_id;
        l_role.cust_acct_site_id:=l_acct_site_id;
        l_role.primary_flag:=nvl(r.primary_flag,'N');
        l_role.role_type:='CONTACT';
        l_role.status:='A';
        l_role.created_by_module:=g_created_by_mod;
        l_role.application_id:=g_appl_id;
        hz_cust_account_role_v2pub.create_cust_account_role(
        p_init_msg_list=>fnd_api.g_true,
        p_cust_account_role_rec=>l_role,
        x_cust_account_role_id=>p_result.primary_id,
        x_return_status=>l_msg.status,
        x_msg_count=>l_msg.msg_count,
        x_msg_data=>l_msg.msg_data
        );
        api_ok('Create customer account contact role',l_msg);
      end if;
    end if;

    loop
      l_resp_code:=regexp_substr(r.responsibilities,'[^,;]+',1,l_resp_index);
      exit when l_resp_code is null;
      l_resp_code:=upper(trim(l_resp_code));
      l_resp_index:=l_resp_index+1;
      continue when l_resp_code is null;

      begin
        select al.lookup_code
        into l_lookup_code
        from ar_lookups al
        where al.lookup_type='SITE_USE_CODE' and
        al.lookup_code=l_resp_code and
        al.enabled_flag='Y' and
        trunc(sysdate) between nvl(al.start_date_active,trunc(sysdate)) and nvl(al.end_date_active,trunc(sysdate));
      exception
        when no_data_found then
          fail('Unknown or inactive contact responsibility: '||l_resp_code);
      end;

      if p_ctx.run_mode='IMPORT' then
        select count(*)
        into l_resp_count
        from hz_role_responsibility hrr
        where hrr.cust_account_role_id=p_result.primary_id and
        hrr.responsibility_type=l_lookup_code;

        if l_resp_count=0 then
          l_resp.cust_account_role_id:=p_result.primary_id;
          l_resp.responsibility_type:=l_lookup_code;
          l_resp.primary_flag:='N';
          l_resp.created_by_module:=g_created_by_mod;
          l_resp.application_id:=g_appl_id;
          hz_cust_account_role_v2pub.create_role_responsibility(
          p_init_msg_list=>fnd_api.g_true,
          p_role_responsibility_rec=>l_resp,
          x_responsibility_id=>l_resp_id,
          x_return_status=>l_msg.status,
          x_msg_count=>l_msg.msg_count,
          x_msg_data=>l_msg.msg_data
          );
          api_ok('Create contact responsibility',l_msg);
          p_result.status:='LOADED';
        end if;
      end if;
    end loop;
  end contact_row;


  procedure relationship_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  -- Pass 6: relate the customer and its counterpart within the target OU.
  l_parent t_stg;
  l_relate hz_cust_account_v2pub.cust_acct_relate_rec_type;
  l_msg t_api_msg;
  l_cust_acct_id number;
  l_rel_acct_id number;
  l_relate_id number;
  l_count number;
  l_conflict_count number;
  l_account_num hz_cust_accounts.account_number%type;

  function account_id(p_number in varchar2, p_expected_id in number default null) return number is
  l_id number;
  begin
    select hca.cust_account_id
    into l_id
    from hz_cust_accounts hca,
    hz_parties hp
    where hca.account_number=p_number and
    hca.status='A' and
    hp.party_id=hca.party_id and
    hp.status='A';
    if p_expected_id is not null and l_id<>p_expected_id then
      fail('Customer account '||p_number||' resolves to ID '||l_id||' instead of expected source ID '||p_expected_id||'.');
    end if;
    return l_id;
  exception
    when no_data_found then
      fail('Active customer account and party do not exist for number '||nvl(p_number,'<null>')||'.');
  end account_id;
  begin
    if r.parent_stg_cust_id is not null then
      l_parent:=parent_row(p_ctx,r.batch_id,'CUSTOMER',r.parent_stg_cust_id);
      l_cust_acct_id:=l_parent.ebs_primary_id;
      l_account_num:=l_parent.account_number;
      if r.account_number is not null and l_account_num is not null and r.account_number<>l_account_num then
        fail('The relationship account number differs from its CUSTOMER parent.');
      end if;
    else
      l_account_num:=r.account_number;
      l_cust_acct_id:=account_id(l_account_num,r.src_ebs_id_1);
    end if;
    l_rel_acct_id:=account_id(r.related_account_num,r.src_ebs_id_2);
    if l_cust_acct_id=l_rel_acct_id or l_account_num=r.related_account_num then
      fail('The relationship requires two different customer accounts.');
    end if;

    select
    count(*),
    min(hcara.cust_acct_relate_id),
    count(case when nvl(hcara.bill_to_flag,'N')<>nvl(r.rel_bill_to_flag,'N') or
                    nvl(hcara.ship_to_flag,'N')<>nvl(r.rel_ship_to_flag,'N') or
                    nvl(hcara.customer_reciprocal_flag,'N')<>nvl(r.rel_reciprocal_flag,'N') or
                    nvl(hcara.relationship_type,'ALL')<>nvl(r.relationship_type,'ALL') then 1 end)
    into l_count,l_relate_id,l_conflict_count
    from hz_cust_acct_relate_all hcara
    where hcara.cust_account_id=l_cust_acct_id and
    hcara.related_cust_account_id=l_rel_acct_id and
    hcara.org_id=p_ctx.org_id and
    hcara.status='A';

    if l_count>1 then
      fail('Multiple active customer account relationships exist in the target OU.');
    end if;
    if l_count=1 then
      if l_conflict_count>0 then
        fail('The existing customer account relationship differs in bill-to, ship-to, reciprocal flag or relationship type.');
      end if;
      p_result.primary_id:=l_relate_id;
      p_result.secondary_id:=l_rel_acct_id;
      if p_ctx.run_mode='IMPORT' then
        p_result.status:='SKIPPED_EXISTS';
      end if;
      return;
    end if;
    if p_ctx.run_mode='VALIDATE' then
      p_result.secondary_id:=l_rel_acct_id;
      return;
    end if;
    l_relate.cust_account_id:=l_cust_acct_id;
    l_relate.related_cust_account_id:=l_rel_acct_id;
    l_relate.org_id:=p_ctx.org_id;
    l_relate.relationship_type:=nvl(r.relationship_type,'ALL');
    l_relate.customer_reciprocal_flag:=nvl(r.rel_reciprocal_flag,'N');
    l_relate.bill_to_flag:=nvl(r.rel_bill_to_flag,'N');
    l_relate.ship_to_flag:=nvl(r.rel_ship_to_flag,'N');
    l_relate.comments:=r.rel_comments;
    l_relate.status:='A';
    l_relate.created_by_module:=g_created_by_mod;
    l_relate.application_id:=g_appl_id;

    hz_cust_account_v2pub.create_cust_acct_relate(
    p_init_msg_list=>fnd_api.g_true,
    p_cust_acct_relate_rec=>l_relate,
    x_cust_acct_relate_id=>l_relate_id,
    x_return_status=>l_msg.status,
    x_msg_count=>l_msg.msg_count,
    x_msg_data=>l_msg.msg_data
    );
    api_ok('Create customer account relationship',l_msg);
    p_result.primary_id:=l_relate_id;
    p_result.secondary_id:=l_rel_acct_id;
  end relationship_row;


  procedure payment_row(p_ctx in t_context, r in t_stg, p_result in out nocopy t_result) is
  -- Pass 7: assign existing instruments or an OU-enabled receipt method.
  l_customer t_stg;
  l_site_use t_stg;
  l_receipt hz_payment_method_pub.payment_method_rec_type;
  l_payer iby_fndcpt_common_pub.payercontext_rec_type;
  l_assignment iby_fndcpt_setup_pub.pmtinstrassignment_rec_type;
  l_response iby_fndcpt_common_pub.result_rec_type;
  l_msg t_api_msg;
  l_count number;
  l_nonprimary_count number;
  l_priority number;
  l_max_priority number;
  l_asg_active number;
  l_active_pref number;
  l_earlier_pending number;
  l_today date:=trunc(sysdate);
  l_method_name xxcr_ebs_cust_load_stg.receipt_method_name%type:=rtrim(r.receipt_method_name,chr(13));
  begin
    level_parents(p_ctx,r,l_customer,l_site_use);

    case r.assignment_source
      when 'AR_RECEIPT_METHOD' then
        begin
          select arm.receipt_method_id
          into l_receipt.receipt_method_id
          from ar_receipt_methods arm
          where arm.name=l_method_name and
          l_today between arm.start_date and nvl(arm.end_date,l_today) and
          arm.receipt_method_id in
          (
            select armaa.receipt_method_id
            from ar_receipt_method_accounts_all armaa
            where armaa.org_id=p_ctx.org_id and
            l_today between armaa.start_date and nvl(armaa.end_date,l_today)
          );
        exception
          when no_data_found then
            fail('Receipt method is missing or inactive in the target OU: '||nvl(l_method_name,'<null>'));
          when too_many_rows then
            fail('Receipt method is ambiguous in the target OU: '||l_method_name);
        end;
        if r.primary_flag is not null and r.primary_flag not in ('Y','N') or
           r.primary_flag='Y' and r.order_of_pref is not null and r.order_of_pref<>1 or
           r.primary_flag='N' and r.order_of_pref=1 then
          fail('AR_RECEIPT_METHOD has an invalid or contradictory primary_flag and order_of_pref.');
        end if;
        l_receipt.primary_flag:=nvl(r.primary_flag,case when r.order_of_pref=1 then 'Y' else 'N' end);
        if l_site_use.ebs_primary_id is not null then
          select
          min(case when rcrm.receipt_method_id=l_receipt.receipt_method_id then rcrm.cust_receipt_method_id end),
          count(case when rcrm.primary_flag='Y' and rcrm.receipt_method_id<>l_receipt.receipt_method_id then 1 end),
          count(case when rcrm.receipt_method_id=l_receipt.receipt_method_id and
                          nvl(rcrm.primary_flag,'N')<>l_receipt.primary_flag then 1 end)
          into p_result.primary_id,l_count,l_nonprimary_count
          from ra_cust_receipt_methods rcrm
          where rcrm.customer_id=l_customer.ebs_primary_id and
          rcrm.site_use_id=l_site_use.ebs_primary_id and
          l_today between rcrm.start_date and nvl(rcrm.end_date,l_today);
          if l_receipt.primary_flag='Y' and l_count>0 then
            fail('A different primary receipt method already exists at the requested BILL_TO site use.');
          end if;
          if p_result.primary_id is not null then
            if l_nonprimary_count>0 then
              fail('The matching receipt method primary_flag differs from the staged value at the requested BILL_TO site use.');
            end if;
            if p_ctx.run_mode='IMPORT' then
              p_result.status:='SKIPPED_EXISTS';
            end if;
            return;
          end if;
        end if;

        if p_ctx.run_mode='VALIDATE' then
          return;
        end if;
        l_receipt.cust_account_id:=l_customer.ebs_primary_id;
        l_receipt.site_use_id:=l_site_use.ebs_primary_id;
        l_receipt.start_date:=l_today;

        hz_payment_method_pub.create_payment_method(
        fnd_api.g_true,
        l_receipt,
        p_result.primary_id,
        l_msg.status,
        l_msg.msg_count,
        l_msg.msg_data
        );
        api_ok('Create receipt method assignment',l_msg);

      when 'IBY_INSTRUMENT' then
        if r.src_ebs_id_3 is null then
          fail('An existing IBY instrument ID is required.');
        end if;
        case r.instrument_type
          when 'BANKACCOUNT' then
            select count(*)
            into l_count
            from iby_ext_bank_accounts ieba,
                 iby_account_owners iao
            where ieba.ext_bank_account_id=r.src_ebs_id_3 and
            l_today between nvl(ieba.start_date,l_today) and nvl(ieba.end_date,l_today) and
            ieba.ext_bank_account_id=iao.ext_bank_account_id and
            iao.account_owner_party_id=l_customer.ebs_secondary_id and
            nvl(iao.end_date,l_today)>=l_today;
          when 'CREDITCARD' then
            select count(*)
            into l_count
            from iby_creditcard ic
            where ic.instrid=r.src_ebs_id_3 and
            ic.card_owner_id=l_customer.ebs_secondary_id and
            ic.active_flag='Y';
          else
            fail('IBY instrument type must be BANKACCOUNT or CREDITCARD.');
        end case;
        if l_count=0 then
          fail('The existing IBY instrument is missing, inactive or unavailable to the customer party.');
        end if;

        select count(*)
        into l_earlier_pending
        from xxcr_ebs_cust_load_stg s
        where s.batch_id=r.batch_id and
        s.seq_no>0 and
        s.seq_no<>r.seq_no and
        s.record_type='PAYMENT_INSTR' and
        s.assignment_source='IBY_INSTRUMENT' and
        s.parent_stg_cust_id=r.parent_stg_cust_id and
        s.parent_stg_site_use_id=r.parent_stg_site_use_id and
        s.instrument_type=r.instrument_type and
        (nvl(s.order_of_pref,999999999)<nvl(r.order_of_pref,999999999) or
         nvl(s.order_of_pref,999999999)=nvl(r.order_of_pref,999999999) and s.seq_no<r.seq_no) and
        (s.load_status in ('ERROR','NEW') or p_ctx.run_mode='IMPORT' and s.load_status='VALIDATED');

        if l_earlier_pending>0 then
          fail('An earlier IBY_INSTRUMENT preference row for this customer, site use and instrument type is not loaded; stopping later preference assignment to preserve rank order.');
        end if;

        if l_site_use.ebs_primary_id is not null then
          select
          min(case when ipiua.instrument_id=r.src_ebs_id_3 then ipiua.instrument_payment_use_id end),
          min(case when ipiua.instrument_id=r.src_ebs_id_3 and
                        l_today between ipiua.start_date and nvl(ipiua.end_date,l_today)
                   then ipiua.instrument_payment_use_id end),
          min(case when ipiua.instrument_id=r.src_ebs_id_3 and
                        l_today between ipiua.start_date and nvl(ipiua.end_date,l_today)
                   then ipiua.order_of_preference end),
          max(ipiua.order_of_preference)
          into p_result.primary_id,l_asg_active,l_active_pref,l_max_priority
          from iby_external_payers_all iepa,
               iby_pmt_instr_uses_all ipiua
          where iepa.org_id=p_ctx.org_id and
          iepa.org_type='OPERATING_UNIT' and
          iepa.party_id=l_customer.ebs_secondary_id and
          iepa.cust_account_id=l_customer.ebs_primary_id and
          iepa.acct_site_use_id=l_site_use.ebs_primary_id and
          iepa.payment_function='CUSTOMER_PAYMENT' and
          iepa.ext_payer_id=ipiua.ext_pmt_party_id and
          ipiua.payment_flow='FUNDS_CAPTURE' and
          ipiua.instrument_type=r.instrument_type;

          if l_asg_active is not null then
            if r.order_of_pref is not null and not same_num(l_active_pref,r.order_of_pref) then
              fail('The active IBY assignment has order_of_preference '||nvl(to_char(l_active_pref),'<null>')||' instead of staged '||r.order_of_pref||'.');
            end if;
            p_result.primary_id:=l_asg_active;
            if p_ctx.run_mode='IMPORT' then
              p_result.status:='SKIPPED_EXISTS';
            end if;
            return;
          end if;
          if p_result.primary_id is not null then
            fail('A matching inactive or future IBY assignment already exists.');
          end if;
        end if;
        if r.order_of_pref is not null and
          (r.order_of_pref<>trunc(r.order_of_pref) or r.order_of_pref<=nvl(l_max_priority,0)) then
          fail('IBY priority must be a whole number above the current maximum for this payer and instrument type.');
        end if;
        l_priority:=nvl(r.order_of_pref,nvl(l_max_priority,0)+1);

        if p_ctx.run_mode='VALIDATE' then
          return;
        end if;
        l_payer.payment_function:='CUSTOMER_PAYMENT';
        l_payer.party_id:=l_customer.ebs_secondary_id;
        l_payer.org_type:='OPERATING_UNIT';
        l_payer.org_id:=p_ctx.org_id;
        l_payer.cust_account_id:=l_customer.ebs_primary_id;
        l_payer.account_site_id:=l_site_use.ebs_primary_id;
        l_assignment.instrument.instrument_type:=r.instrument_type;
        l_assignment.instrument.instrument_id:=r.src_ebs_id_3;
        l_assignment.priority:=l_priority;
        l_assignment.start_date:=l_today;

        iby_fndcpt_setup_pub.set_payer_instr_assignment(
        p_api_version=>1.0,
        p_init_msg_list=>fnd_api.g_true,
        p_commit=>fnd_api.g_false,
        x_return_status=>l_msg.status,
        x_msg_count=>l_msg.msg_count,
        x_msg_data=>l_msg.msg_data,
        p_payer=>l_payer,
        p_assignment_attribs=>l_assignment,
        x_assign_id=>p_result.primary_id,
        x_response=>l_response
        );
        api_ok('Assign IBY instrument ('||l_response.result_code||')',l_msg);
        if nvl(l_response.result_code,'?')<>iby_fndcpt_common_pub.g_rc_success or p_result.primary_id is null then
          fail('IBY did not return a successful assignment: '||l_response.result_code);
        end if;
      else
        fail('Assignment source must be AR_RECEIPT_METHOD or IBY_INSTRUMENT.');
    end case;
  end payment_row;


  procedure process_one_row(p_ctx in t_context, p_batch in number, p_seq in number) is
  r t_stg;
  l_result t_result;
  l_error xxcr_ebs_cust_load_stg.error_message%type;
  e_row_locked exception;
  pragma exception_init(e_row_locked,-54);
  begin
    begin
      select s.*
      into r
      from xxcr_ebs_cust_load_stg s
      where s.batch_id=p_batch and
      s.seq_no=p_seq
      for update nowait;
    exception
      when e_row_locked then
        fail('Batch '||p_batch||' sequence '||p_seq||' is locked by another session.');
      when no_data_found then
        fail('Batch '||p_batch||' sequence '||p_seq||' disappeared during processing.');
    end;

    if r.load_status<>p_ctx.retry_status and nvl(p_ctx.new_status,'?')<>r.load_status then
      rollback;
      return;
    end if;

    savepoint sp_row;
    l_result.status:=case when p_ctx.run_mode='VALIDATE' then 'VALIDATED' else 'LOADED' end;
    begin
      if r.target_org_id is null or r.target_org_id<>p_ctx.org_id then
        fail('The data row is for another target OU.');
      end if;
      if r.stg_row_id is null or r.seq_no<=0 then
        fail('A data row requires a staging row ID and a positive sequence.');
      end if;
      case r.record_type
        when 'CUSTOMER' then customer_row(p_ctx,r,l_result);
        when 'SITE' then site_row(p_ctx,r,l_result);
        when 'SITE_USE' then site_use_row(p_ctx,r,l_result);
        when 'PROF_AMT' then profile_amt_row(p_ctx,r,l_result);
        when 'CONTACT' then contact_row(p_ctx,r,l_result);
        when 'ACCT_RELATE' then relationship_row(p_ctx,r,l_result);
        when 'PAYMENT_INSTR' then payment_row(p_ctx,r,l_result);
      end case;
      if l_result.status='LOADED' and l_result.primary_id is null then
        fail('The create API returned without a target ID.');
      end if;
    exception
      when others then
        l_error:=substrb(dbms_utility.format_error_stack||dbms_utility.format_error_backtrace,1,4000);
        rollback to sp_row;
        l_result.status:='ERROR';
        l_result.primary_id:=null;
        l_result.secondary_id:=null;
    end;

    update xxcr_ebs_cust_load_stg s
    set s.load_status=l_result.status,
        s.ebs_primary_id=l_result.primary_id,
        s.ebs_secondary_id=l_result.secondary_id,
        s.error_message=l_error,
        s.conc_request_id=p_ctx.req_id,
        s.processed_at=sysdate
    where s.batch_id=p_batch and
    s.seq_no=p_seq;
    commit;

    if l_error is not null then
      fnd_file.put_line(fnd_file.log,r.record_type||' seq '||p_seq||': '||l_error);
    end if;
  end process_one_row;


  procedure run_pass(p_ctx in t_context, p_batch in number, p_type in varchar2) is
  begin
    for c in (
    select
    s.seq_no
    from
    xxcr_ebs_cust_load_stg s
    where
    s.batch_id=p_batch and
    s.record_type=p_type and
    s.load_status in (p_ctx.retry_status,p_ctx.new_status)
    order by
    case when p_type='SITE_USE' and s.site_use_code='BILL_TO' then 1 else 2 end,
    case when p_type='SITE_USE' and s.primary_flag='Y' then 1 else 2 end,
    case when p_type='PAYMENT_INSTR' then s.parent_stg_cust_id end nulls first,
    case when p_type='PAYMENT_INSTR' then s.parent_stg_site_use_id end nulls first,
    case when p_type='PAYMENT_INSTR' then s.assignment_source end,
    case when p_type='PAYMENT_INSTR' then s.instrument_type end,
    case when p_type='PAYMENT_INSTR' then s.order_of_pref end nulls last,
    s.seq_no
    ) loop
      process_one_row(p_ctx,p_batch,c.seq_no);
    end loop;
  end run_pass;


  procedure summarize(p_batch in number, p_errors out nocopy number) is
  -- Pass 8: show current batch status, including errors left from prior requests.
  begin
    p_errors:=0;
    fnd_file.put_line(fnd_file.output,'Batch '||p_batch||' status');
    fnd_file.put_line(fnd_file.output,rpad('Record type',20)||rpad('Status',20)||'Rows');
    for c in (
    select
    s.record_type,
    s.load_status,
    count(*) row_count
    from
    xxcr_ebs_cust_load_stg s
    where
    s.batch_id=p_batch and
    s.record_type<>'HEADER'
    group by
    s.record_type,
    s.load_status
    order by
    s.record_type,
    s.load_status
    ) loop
      fnd_file.put_line(fnd_file.output,rpad(c.record_type,20)||rpad(c.load_status,20)||c.row_count);
      if c.load_status='ERROR' then
        p_errors:=p_errors+c.row_count;
      end if;
    end loop;

    if p_errors>0 then
      fnd_file.put_line(fnd_file.output,'First 50 error rows by sequence');
      for c in (
      select
      s.seq_no,
      s.record_type,
      s.stg_row_id,
      s.error_message
      from
      xxcr_ebs_cust_load_stg s
      where
      s.batch_id=p_batch and
      s.load_status='ERROR' and
      s.record_type<>'HEADER'
      order by
      s.seq_no
      fetch first 50 rows only
      ) loop
        fnd_file.put_line(fnd_file.output,c.record_type||' seq '||c.seq_no||', staging ID '||
                          c.stg_row_id||': '||c.error_message);
      end loop;
    end if;
  end summarize;


  procedure main(
  errbuf out nocopy varchar2,
  retcode out nocopy varchar2,
  p_batch_id in number,
  p_target_org_id in number,
  p_run_mode in varchar2 default 'VALIDATE',
  p_retry_errors_yn in varchar2 default 'N'
  ) is
  l_ctx t_context;
  l_errors number;
  l_pending number;
  l_header_status xxcr_ebs_cust_load_stg.load_status%type;
  l_error varchar2(32767);
  l_lock_id constant pls_integer:=dbms_utility.get_hash_value('XXCR_EBS_CUST_LOAD_PKG',0,1073741824);
  l_lock_status pls_integer;
  l_locked boolean:=false;
  begin
    errbuf:=null;
    retcode:='2';

    -- Pass 0: a session lock survives the per-row commits. Accounts are shared across OUs.
    l_lock_status:=dbms_lock.request(id=>l_lock_id,lockmode=>dbms_lock.x_mode,timeout=>0,release_on_commit=>false);
    if l_lock_status<>0 then
      fail('Cannot acquire the rollout processor lock. DBMS_LOCK status '||l_lock_status||'.');
    end if;
    l_locked:=true;
    init_and_check_header(p_batch_id,p_target_org_id,p_run_mode,p_retry_errors_yn,l_ctx);

    if l_ctx.run_mode='VALIDATE' and nvl(l_ctx.header_status,'?')<>'LOADED' then
      update xxcr_ebs_cust_load_stg s
      set s.load_status='VALIDATING',
          s.conc_request_id=l_ctx.req_id,
          s.processed_at=sysdate
      where s.batch_id=p_batch_id and
      s.seq_no=0 and
      s.record_type='HEADER';
      commit;
    end if;

    run_pass(l_ctx,p_batch_id,'CUSTOMER');
    run_pass(l_ctx,p_batch_id,'SITE');
    run_pass(l_ctx,p_batch_id,'SITE_USE');
    run_pass(l_ctx,p_batch_id,'PROF_AMT');
    run_pass(l_ctx,p_batch_id,'CONTACT');
    run_pass(l_ctx,p_batch_id,'ACCT_RELATE');
    run_pass(l_ctx,p_batch_id,'PAYMENT_INSTR');

    select count(*)
    into l_pending
    from xxcr_ebs_cust_load_stg s
    where s.batch_id=p_batch_id and
    s.seq_no>0 and
    (s.load_status in ('NEW','ERROR') or l_ctx.run_mode='IMPORT' and s.load_status='VALIDATED');

    l_header_status:=case
      when l_ctx.run_mode='VALIDATE' and l_pending>0 then 'ERROR'
      when l_ctx.run_mode='VALIDATE' and l_ctx.header_status='LOADED' then 'LOADED'
      when l_ctx.run_mode='VALIDATE' then 'VALIDATED'
      when l_pending>0 then 'VALIDATED'
      else 'LOADED'
    end;
    update xxcr_ebs_cust_load_stg s
    set s.load_status=l_header_status,
        s.conc_request_id=l_ctx.req_id,
        s.processed_at=sysdate
    where s.batch_id=p_batch_id and
    s.seq_no=0 and
    s.record_type='HEADER';
    if sql%rowcount<>1 then
      fail('Cannot update the batch HEADER after processing.');
    end if;
    commit;

    summarize(p_batch_id,l_errors);
    retcode:=case when l_pending>0 then '1' else '0' end;
    if l_pending>0 then
      errbuf:=l_pending||' detail row(s) incomplete for '||l_ctx.run_mode||
              ', including '||l_errors||' in ERROR. See request output.';
    end if;
    l_lock_status:=dbms_lock.release(id=>l_lock_id);
    l_locked:=false;
    if l_lock_status<>0 then
      fail('Could not release the rollout processor lock. DBMS_LOCK status '||l_lock_status||'.');
    end if;
  exception
    when others then
      retcode:='2';
      l_error:=dbms_utility.format_error_stack||dbms_utility.format_error_backtrace;
      rollback;
      if l_locked and l_ctx.run_mode='VALIDATE' then
        update xxcr_ebs_cust_load_stg s
        set s.load_status='ERROR',
            s.conc_request_id=l_ctx.req_id,
            s.processed_at=sysdate,
            s.error_message=substrb(l_error,1,2000)
        where s.batch_id=p_batch_id and
        s.seq_no=0 and
        s.record_type='HEADER' and
        s.load_status='VALIDATING';
        commit;
      end if;
      if l_locked then
        l_lock_status:=dbms_lock.release(id=>l_lock_id);
      end if;
      errbuf:=substrb(l_error,1,240);
      fnd_file.put_line(fnd_file.log,l_error);
  end main;


end xxcr_ebs_cust_load_pkg;
/
show errors package body xxcr_ebs_cust_load_pkg

declare
l_error_count pls_integer;
l_valid_count pls_integer;
begin
  select count(*)
  into l_error_count
  from user_errors ue
  where ue.name='XXCR_EBS_CUST_LOAD_PKG' and
  ue.type in ('PACKAGE','PACKAGE BODY') and
  ue.attribute='ERROR';

  select count(*)
  into l_valid_count
  from user_objects uo
  where uo.object_name='XXCR_EBS_CUST_LOAD_PKG' and
  uo.object_type in ('PACKAGE','PACKAGE BODY') and
  uo.status='VALID';

  if l_error_count>0 or l_valid_count<>2 then
    raise_application_error(-20999,'XXCR_EBS_CUST_LOAD_PKG is invalid ('||l_error_count||' compile error(s), '||l_valid_count||'/2 valid objects). See SHOW ERRORS.');
  end if;
end;
/

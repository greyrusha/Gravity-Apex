-- =============================================================================
-- 04_xbol_fnd_conc_prog_reg.sql
-- Idempotent FND_PROGRAM Registration under Custom Application XBOL
--   1. XXCR_EBS_CUST_LOAD_LDR    (SQL*Loader -> $XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl)
--   2. XXCR_EBS_CUST_ROLLOUT_IMP (PL/SQL     -> APPS.XXCR_EBS_CUST_LOAD_PKG.MAIN)
-- Run As : APPS on target EBS R12.2 instance (DEV / TEST / PROD)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited
whenever sqlerror exit failure rollback

declare
  c_appl_short constant varchar2(30):='XBOL';
  c_loader constant varchar2(30):='XXCR_EBS_CUST_LOAD_LDR';
  c_importer constant varchar2(30):='XXCR_EBS_CUST_ROLLOUT_IMP';
  c_retry_param constant varchar2(30):='P_RETRY_ERRORS_YN';
  c_retry_description constant varchar2(240):='Validate: Yes processes NEW and ERROR rows. No processes NEW and VALIDATED rows. Import: Yes processes ERROR and unprocessed VALIDATED rows. No processes VALIDATED rows.';
  l_appl_id fnd_application.application_id%type;
  l_retry_changes pls_integer;
  type t_req_groups is table of varchar2(100);
  -- Target Receivables request groups for both concurrent programs (AR).
  l_req_groups constant t_req_groups:=t_req_groups(
    'Receivables All',
    'AR Customer Master Group'
  );
  l_req_appl constant varchar2(30):='AR';

  procedure add_to_req_group(p_prog_short in varchar2, p_req_group in varchar2) is
  begin
    if not fnd_program.program_in_group(p_prog_short,c_appl_short,p_req_group,l_req_appl) then
      fnd_program.add_to_group(p_prog_short,c_appl_short,p_req_group,l_req_appl);
    end if;
  end add_to_req_group;

  procedure ensure_incompatibility(p_program in varchar2, p_incompatible in varchar2) is
  l_existing pls_integer;
  l_global pls_integer;
  l_expected pls_integer:=case when p_program=p_incompatible then 1 else 2 end;
  begin
    select count(*),count(case when fcps.incompatibility_type='G' then 1 end)
    into l_existing,l_global
    from fnd_concurrent_program_serial fcps,
         fnd_concurrent_programs fcp_running,
         fnd_concurrent_programs fcp_to_run
    where fcps.running_application_id=l_appl_id and
    fcps.to_run_application_id=l_appl_id and
    fcp_running.application_id=fcps.running_application_id and
    fcp_running.concurrent_program_id=fcps.running_concurrent_program_id and
    fcp_to_run.application_id=fcps.to_run_application_id and
    fcp_to_run.concurrent_program_id=fcps.to_run_concurrent_program_id and
    (fcp_running.concurrent_program_name=p_program and fcp_to_run.concurrent_program_name=p_incompatible or
     fcp_running.concurrent_program_name=p_incompatible and fcp_to_run.concurrent_program_name=p_program);

    if l_existing<>l_expected or l_global<>l_expected then
      -- Oracle registers both directions in one call. Repair an incomplete pair as a unit.
      if l_existing>0 then
        fnd_program.delete_incompatibility(p_program,c_appl_short,p_incompatible,c_appl_short);
      end if;
      fnd_program.incompatibility(
        program_short_name   => p_program,
        application          => c_appl_short,
        inc_prog_short_name  => p_incompatible,
        inc_prog_application => c_appl_short,
        inc_type             => 'G'
      );
    end if;
  end ensure_incompatibility;
begin
  select fa.application_id
  into l_appl_id
  from fnd_application fa
  where fa.application_short_name=c_appl_short;

  -- ---------------------------------------------------------------------------
  -- 1. SQL*Loader Executable & Program: XXCR_EBS_CUST_LOAD_LDR
  -- ---------------------------------------------------------------------------
  if not fnd_program.executable_exists(
    executable_short_name => 'XXCR_EBS_CUST_LOAD',
    application           => c_appl_short
  ) then
    fnd_program.executable(
      executable          => 'XXCR_EBS_CUST_LOAD',
      application         => c_appl_short,
      short_name          => 'XXCR_EBS_CUST_LOAD',
      description         => 'SQL*Loader control file $XBOL_TOP/bin/XXCR_EBS_CUST_LOAD.ctl for App 600 Customer OU Rollout',
      execution_method    => 'SQL*Loader',
      execution_file_name => 'XXCR_EBS_CUST_LOAD'
    );
    dbms_output.put_line('Registered executable XXCR_EBS_CUST_LOAD');
  else
    dbms_output.put_line('Executable XXCR_EBS_CUST_LOAD already exists');
  end if;

  if not fnd_program.program_exists(
    program     => 'XXCR_EBS_CUST_LOAD_LDR',
    application => c_appl_short
  ) then
    fnd_program.register(
      program                => 'XXCR EBS Customer Rollout Staging Loader',
      application            => c_appl_short,
      enabled                => 'Y',
      short_name             => 'XXCR_EBS_CUST_LOAD_LDR',
      description            => 'Loads App 600 120-column UTF-8 tab-delimited .dat file into BOLINF.XXCR_EBS_CUST_LOAD_STG',
      executable_short_name  => 'XXCR_EBS_CUST_LOAD',
      executable_application => c_appl_short,
      use_in_srs             => 'Y',
      allow_disabled_values  => 'N',
      run_alone              => 'N',
      restart                => 'N',
      output_type            => 'TEXT',
      save_output            => 'Y',
      print                  => 'N'
    );
    dbms_output.put_line('Registered concurrent program XXCR_EBS_CUST_LOAD_LDR');
  else
    dbms_output.put_line('Concurrent program XXCR_EBS_CUST_LOAD_LDR already exists');
  end if;

  if not fnd_program.parameter_exists(
    program_short_name => 'XXCR_EBS_CUST_LOAD_LDR',
    application        => c_appl_short,
    parameter          => 'P_DATA_FILE'
  ) then
    fnd_program.parameter(
      program_short_name => 'XXCR_EBS_CUST_LOAD_LDR',
      application        => c_appl_short,
      sequence           => 10,
      parameter          => 'P_DATA_FILE',
      description        => 'Absolute OS path to App 600 UTF-8 tab-delimited .dat file',
      enabled            => 'Y',
      value_set          => '240 Characters',
      display_size       => 50,
      description_size   => 50,
      concatenated_description_size => 25,
      prompt             => 'Data File Path',
      required           => 'Y',
      enable_security    => 'N',
      display            => 'Y'
    );
    dbms_output.put_line('Registered parameter P_DATA_FILE on XXCR_EBS_CUST_LOAD_LDR');
  end if;

  -- ---------------------------------------------------------------------------
  -- 2. PL/SQL Executable & Program: XXCR_EBS_CUST_ROLLOUT_IMP
  -- ---------------------------------------------------------------------------
  if not fnd_program.executable_exists(
    executable_short_name => 'XXCR_EBS_CUST_LOAD_PKG',
    application           => c_appl_short
  ) then
    fnd_program.executable(
      executable          => 'XXCR_EBS_CUST_LOAD_PKG',
      application         => c_appl_short,
      short_name          => 'XXCR_EBS_CUST_LOAD_PKG',
      description         => 'PL/SQL create-only OU rollout importer APPS.XXCR_EBS_CUST_LOAD_PKG.MAIN',
      execution_method    => 'PL/SQL Stored Procedure',
      execution_file_name => 'XXCR_EBS_CUST_LOAD_PKG.MAIN'
    );
    dbms_output.put_line('Registered executable XXCR_EBS_CUST_LOAD_PKG');
  else
    dbms_output.put_line('Executable XXCR_EBS_CUST_LOAD_PKG already exists');
  end if;

  if not fnd_program.program_exists(
    program     => 'XXCR_EBS_CUST_ROLLOUT_IMP',
    application => c_appl_short
  ) then
    fnd_program.register(
      program                => 'XXCR EBS Customer OU Rollout Import',
      application            => c_appl_short,
      enabled                => 'Y',
      short_name             => 'XXCR_EBS_CUST_ROLLOUT_IMP',
      description            => 'Validates and imports App 600 Customer OU Rollout batch via TCA/IBY public APIs (create-only, idempotent)',
      executable_short_name  => 'XXCR_EBS_CUST_LOAD_PKG',
      executable_application => c_appl_short,
      use_in_srs             => 'Y',
      allow_disabled_values  => 'N',
      run_alone              => 'N',
      restart                => 'N',
      output_type            => 'TEXT',
      save_output            => 'Y',
      print                  => 'N'
    );
    dbms_output.put_line('Registered concurrent program XXCR_EBS_CUST_ROLLOUT_IMP');
  else
    dbms_output.put_line('Concurrent program XXCR_EBS_CUST_ROLLOUT_IMP already exists');
  end if;

  if not fnd_program.parameter_exists('XXCR_EBS_CUST_ROLLOUT_IMP',c_appl_short,'P_BATCH_ID') then
    fnd_program.parameter(
      program_short_name => 'XXCR_EBS_CUST_ROLLOUT_IMP',
      application        => c_appl_short,
      sequence           => 10,
      parameter          => 'P_BATCH_ID',
      description        => 'App 600 Export Batch ID loaded into BOLINF.XXCR_EBS_CUST_LOAD_STG',
      enabled            => 'Y',
      value_set          => '15 Number',
      display_size       => 15,
      description_size   => 50,
      concatenated_description_size => 25,
      prompt             => 'Batch ID',
      required           => 'Y',
      enable_security    => 'N',
      display            => 'Y'
    );
  end if;

  if not fnd_program.parameter_exists('XXCR_EBS_CUST_ROLLOUT_IMP',c_appl_short,'P_TARGET_ORG_ID') then
    fnd_program.parameter(
      program_short_name => 'XXCR_EBS_CUST_ROLLOUT_IMP',
      application        => c_appl_short,
      sequence           => 20,
      parameter          => 'P_TARGET_ORG_ID',
      description        => 'Target Operating Unit ORG_ID (must match batch HEADER target_org_id)',
      enabled            => 'Y',
      value_set          => '15 Number',
      display_size       => 15,
      description_size   => 50,
      concatenated_description_size => 25,
      prompt             => 'Target Operating Unit ID',
      required           => 'Y',
      enable_security    => 'N',
      display            => 'Y'
    );
  end if;

  if not fnd_program.parameter_exists('XXCR_EBS_CUST_ROLLOUT_IMP',c_appl_short,'P_RUN_MODE') then
    fnd_program.parameter(
      program_short_name => 'XXCR_EBS_CUST_ROLLOUT_IMP',
      application        => c_appl_short,
      sequence           => 30,
      parameter          => 'P_RUN_MODE',
      description        => 'VALIDATE (dry-run lookups and checks, zero API writes) or IMPORT (create Target OU records)',
      enabled            => 'Y',
      value_set          => '30 Characters',
      default_type       => 'Constant',
      default_value      => 'VALIDATE',
      display_size       => 20,
      description_size   => 50,
      concatenated_description_size => 25,
      prompt             => 'Run Mode (VALIDATE or IMPORT)',
      required           => 'Y',
      enable_security    => 'N',
      display            => 'Y'
    );
  end if;

  if not fnd_program.parameter_exists(c_importer,c_appl_short,c_retry_param) then
    fnd_program.parameter(
      program_short_name => c_importer,
      application        => c_appl_short,
      sequence           => 40,
      parameter          => c_retry_param,
      description        => c_retry_description,
      enabled            => 'Y',
      value_set          => 'Yes_No',
      default_type       => 'Constant',
      default_value      => 'No',
      display_size       => 5,
      description_size   => 50,
      concatenated_description_size => 25,
      prompt             => 'Retry Errors Only (Y/N)',
      required           => 'Y',
      enable_security    => 'N',
      display            => 'Y'
    );
  else
    select count(*)
    into l_retry_changes
    from fnd_descr_flex_col_usage_vl fcu
    where fcu.application_id=l_appl_id and
    fcu.descriptive_flexfield_name='$SRS$.'||c_importer and
    fcu.descriptive_flex_context_code='Global Data Elements' and
    fcu.end_user_column_name=c_retry_param and
    (nvl(fcu.default_type,'?')<>'C' or nvl(fcu.default_value,'?')<>'No' or
     nvl(fcu.description,'?')<>c_retry_description);

    if l_retry_changes>0 then
      fnd_flex_dsc_api.set_session_mode('customer_data');
      fnd_flex_dsc_api.modify_segment(
        p_appl_short_name => c_appl_short,
        p_flexfield_name  => '$SRS$.'||c_importer,
        p_context_code    => 'Global Data Elements',
        p_segment_name    => c_retry_param,
        p_description     => c_retry_description,
        p_default_type    => 'C',
        p_default_value   => 'No'
      );
    end if;
  end if;

  ensure_incompatibility(c_loader,c_loader);
  ensure_incompatibility(c_importer,c_importer);
  ensure_incompatibility(c_loader,c_importer);

  for i in 1..l_req_groups.count loop
    if not fnd_program.request_group_exists(l_req_groups(i),l_req_appl) then
      raise_application_error(-20001,'Request group '||l_req_groups(i)||' does not exist in '||l_req_appl||'.');
    end if;
    add_to_req_group('XXCR_EBS_CUST_LOAD_LDR',l_req_groups(i));
    add_to_req_group('XXCR_EBS_CUST_ROLLOUT_IMP',l_req_groups(i));
    dbms_output.put_line('Attached concurrent programs to request group '||l_req_groups(i)||' ('||l_req_appl||').');
  end loop;

  commit;
  dbms_output.put_line('FND_PROGRAM registration completed successfully.');
exception
  when others then
    dbms_output.put_line(fnd_program.message);
    dbms_output.put_line(dbms_utility.format_error_stack||dbms_utility.format_error_backtrace);
    raise;
end;
/

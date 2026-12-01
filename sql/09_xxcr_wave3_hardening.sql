-- =============================================================================
-- 09_xxcr_wave3_hardening.sql
-- Wave 3 Hardening (H4 OU-Aware LOV Index & M3 Set-Based Target COA/CVR Work Table):
--   1. Index xxcr_ebs_ref_lovs_ix2 on (domain_code, org_id, upper(return_value))
--   2. Local work table xxcr_gl_val_work + index xxcr_gl_val_work_ix1 for
--      set-based Target COA CCID / segment / Cross-Validation Rule checks
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- =============================================================================

declare
  l_cnt pls_integer;
begin
  select count(*)
    into l_cnt
    from user_indexes
   where index_name = 'XXCR_EBS_REF_LOVS_IX2';
  if l_cnt = 0 then
    execute immediate 'create index xxcr_ebs_ref_lovs_ix2 on xxcr_ebs_ref_lovs(domain_code, org_id, upper(return_value))';
  end if;

  select count(*)
    into l_cnt
    from user_tables
   where table_name = 'XXCR_GL_VAL_WORK';
  if l_cnt = 0 then
    execute immediate q'[
      create table xxcr_gl_val_work (
        project_id      number        not null,
        gl_concat       varchar2(240) not null,
        seg1            varchar2(60),
        seg2            varchar2(60),
        seg3            varchar2(60),
        seg4            varchar2(60),
        seg5            varchar2(60),
        seg6            varchar2(60),
        seg7            varchar2(60),
        seg8            varchar2(60),
        seg9            varchar2(60),
        ccid_exists_yn  varchar2(1)   default 'N' not null,
        val_severity    varchar2(10),
        val_message     varchar2(500)
      )
    ]';
  end if;

  select count(*)
    into l_cnt
    from user_indexes
   where index_name = 'XXCR_GL_VAL_WORK_IX1';
  if l_cnt = 0 then
    execute immediate 'create index xxcr_gl_val_work_ix1 on xxcr_gl_val_work(project_id, gl_concat)';
  end if;
end;
/

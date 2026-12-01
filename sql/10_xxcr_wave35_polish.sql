-- =============================================================================
-- 10_xxcr_wave35_polish.sql
-- Wave 3.5 Polish (R8): Convert xxcr_gl_val_work from permanent heap table to
-- an ON COMMIT DELETE ROWS global temporary table so concurrent validations
-- cannot collide on project_id.
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- =============================================================================

declare
  l_cnt  pls_integer;
  l_temp varchar2(1);
begin
  select count(*), max(temporary)
    into l_cnt, l_temp
    from user_tables
   where table_name = 'XXCR_GL_VAL_WORK';

  if l_cnt > 0 and nvl(l_temp, 'N') = 'N' then
    execute immediate 'drop table xxcr_gl_val_work purge';
    l_cnt := 0;
  end if;

  if l_cnt = 0 then
    execute immediate q'[
      create global temporary table xxcr_gl_val_work (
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
      ) on commit delete rows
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

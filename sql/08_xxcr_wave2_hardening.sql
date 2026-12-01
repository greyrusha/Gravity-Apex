-- =============================================================================
-- 08_xxcr_wave2_hardening.sql
-- Wave 2 Hardening (M5 Non-Destructive REUSE_EXISTING Lineage):
--   Add tgt_reuse_party_site_id and tgt_reuse_location_id to xxcr_stg_sites
--   so src_party_site_id and src_location_id remain immutable source snapshots.
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- =============================================================================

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
  add_col('xxcr_stg_sites', 'tgt_reuse_party_site_id', 'number');
  add_col('xxcr_stg_sites', 'tgt_reuse_location_id',   'number');
end;
/

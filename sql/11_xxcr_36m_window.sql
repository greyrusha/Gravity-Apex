-- =============================================================================
-- 11_xxcr_36m_window.sql
-- Expand customer activity history lookback window from 2 years (24 months)
-- to 3 years (36 months).
-- Target Schema: GL_ACCOUNTS on APEXQ_AWS (Oracle AI Database 26ai)
-- =============================================================================

alter table xxcr_projects modify (filter_active_months default 36);

update xxcr_projects
   set filter_active_months = 36,
       updated_at           = systimestamp
 where nvl(filter_active_months, 24) = 24;

commit;

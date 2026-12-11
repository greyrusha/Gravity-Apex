-- =============================================================================
-- App 600 (CUST-ROLLOUT) — Migration 22: Plain-English Excel & Status UX
-- Updates Workbook 1 & Workbook 2 summary sheet instructions into plain English
-- (preserving B1/B2 project & snapshot markers and all parser headers/formulas)
-- and simplifies live extract_status & review_status banner text.
-- Idempotent re-runnable migration script for APEXQ_AWS (GL_ACCOUNTS)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited

prompt === [22] Deploying plain-English Excel & status updates (sql/02) ===
@@02_xxcr_packages.sql

prompt === [22] Deploying plain-English AI status updates (sql/15) ===
@@15_xxcr_ai_dup_review.sql

prompt === [22] Checking compile errors and invalid XXCR objects ===
show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg
show errors package xxcr_ai_pkg
show errors package body xxcr_ai_pkg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID'
 order by object_type, object_name;

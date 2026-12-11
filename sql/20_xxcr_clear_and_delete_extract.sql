-- =============================================================================
-- App 600 (CUST-ROLLOUT) — Migration 20: Clear Project Extract & Delete Project
-- Adds XXCR_ROLLOUT_PKG.CLEAR_PROJECT_EXTRACT and DELETE_PROJECT with
-- ROLLOUT_ADMIN checks, running-AI-job guard (-20609), work-loss guard (-20530),
-- last-project guard (-20550), and XXCR_ACCESS_AUDIT logging.
-- Idempotent re-runnable migration script for APEXQ_AWS (GL_ACCOUNTS)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited

prompt === [20] Deploying updated XXCR_ROLLOUT_PKG spec & body (sql/02) ===
@@02_xxcr_packages.sql

prompt === [20] Recompiling dependent XXCR_AI_PKG body ===
alter package xxcr_ai_pkg compile body;

prompt === [20] Checking compile errors and invalid XXCR objects ===
show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg
show errors package body xxcr_ai_pkg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID'
 order by object_type, object_name;

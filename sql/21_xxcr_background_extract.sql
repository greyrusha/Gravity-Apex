-- =============================================================================
-- App 600 (CUST-ROLLOUT) — Migration 21: Background @ADG Extract Engine
-- Adds XXCR_ROLLOUT_PKG.IS_EXTRACT_RUNNING, EXTRACT_STATUS, START_EXTRACT_JOB,
-- and RUN_EXTRACT_JOB (DBMS_SCHEDULER), plus running-extract guards (-20555)
-- across CLEAR_PROJECT_EXTRACT, DELETE_PROJECT, and XXCR_AI_PKG.START_REVIEW_JOBS.
-- Idempotent re-runnable migration script for APEXQ_AWS (GL_ACCOUNTS)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited

prompt === [21] Deploying updated XXCR_ROLLOUT_PKG spec & body (sql/02) ===
@@02_xxcr_packages.sql

prompt === [21] Deploying updated XXCR_AI_PKG with running-extract guard (sql/15) ===
@@15_xxcr_ai_dup_review.sql

prompt === [21] Checking compile errors and invalid XXCR objects ===
show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg
show errors package xxcr_ai_pkg
show errors package body xxcr_ai_pkg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID'
 order by object_type, object_name;

-- =============================================================================
-- App 600 (CUST-ROLLOUT) — Wave 4 (Migration 19): UX Guards, Username Format
-- Alignment, No-Op Ack Suppression, Case-Insensitive Mapping, Operational Audit
-- Events, and Complete XXCR_* Schema Documentation Comments
-- Idempotent re-runnable migration script for APEXQ_AWS (GL_ACCOUNTS)
-- =============================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited

prompt === [Wave 4 / 19] Deploying updated XXCR_SECURITY_PKG (sql/04) ===
@@04_xxcr_multi_project_and_security.sql

prompt === [Wave 4 / 19] Deploying updated XXCR_ROLLOUT_PKG (sql/02) ===
@@02_xxcr_packages.sql

prompt === [Wave 4 / 19] Recompiling dependent XXCR_AI_PKG body ===
alter package xxcr_ai_pkg compile body;

prompt === [Wave 4 / 19] Adding COMMENT ON TABLE metadata across all 26 XXCR_* tables ===
comment on table xxcr_projects                   is 'App 600: Conversion rollout projects (Source OU, optional Target OU/BSV, Segment 7 scope filter, and SNAPSHOT_REVISION).';
comment on table xxcr_ebs_ou_cache               is 'App 600: Cached Oracle EBS Operating Units, Legal Entities, Ledgers, and COAs refreshed from HR_OPERATING_UNITS@ADG.';
comment on table xxcr_ebs_ref_lovs               is 'App 600: Cached OU-aware and global Oracle EBS reference LOV values across 17 domains from @ADG.';
comment on table xxcr_map_rules                  is 'App 600: Case-insensitive Source-to-Target cross-OU attribute mapping rules per conversion project.';
comment on table xxcr_gl_val_work                is 'App 600: Session-private ON COMMIT DELETE ROWS GTT for set-based Target COA/CVR GL validation (VAL-306).';
comment on table xxcr_stg_customers              is 'App 600 Tab 1: Staged EBS Customer Accounts, rolled-up OU credit profiles, exclusion reasons, and dup roles.';
comment on table xxcr_stg_sites                  is 'App 600 Tab 2: Staged EBS Locations, Party Sites, OU Account Sites, RA_ADDRESSES_HZ DFFs, and SHA-256 address hashes.';
comment on table xxcr_stg_site_uses              is 'App 600 Tab 3: Staged EBS Site Uses (BILL_TO/SHIP_TO/etc.), 4 GL concat accounts, Tax/DFFs, and Bill-To AR profile controls.';
comment on table xxcr_stg_contacts               is 'App 600 Tab 4: Staged EBS Customer and Site Contact Roles with Email, Phone, Mobile, and Fax points.';
comment on table xxcr_stg_profile_amts           is 'App 600 Tab 5: Staged Multi-Currency Credit Limits (HZ_CUST_PROFILE_AMTS) across Account and Site-Use profiles.';
comment on table xxcr_stg_acct_relates           is 'App 600 Tab 6: Staged OU-striped Cross-Account Relationships (HZ_CUST_ACCT_RELATE_ALL).';
comment on table xxcr_stg_payment_instr          is 'App 600 Tab 7: Staged OU Masked Payment Instruments (IBY) and AR Receipt Method assignments (zero raw bank/card PII).';
comment on table xxcr_stg_edit_log               is 'App 600: Append-only user edit history across all 7 staging entities used for Maker-Checker SoD enforcement.';
comment on table xxcr_duplicates                 is 'App 600 Page 40: Unified SQL, SQL+AI, and AI_ONLY duplicate candidate queue with reversible merge state and Workbook 1 lineage.';
comment on table xxcr_dup_imports                is 'App 600 Page 40: Workbook 1 (Duplicate Review .xlsx) upload sessions, file BLOBs, and merge/reverse/error counts.';
comment on table xxcr_ai_dup_suggestions         is 'App 600 Page 40: Latest optional AWS Bedrock (Claude Opus 5.5) advisory duplicate review verdicts per pair.';
comment on table xxcr_ai_dup_history             is 'App 600 Page 40: Append-only archive of optional AI duplicate scan prompts, responses, and verdicts across runs.';
comment on table xxcr_val_errors                 is 'App 600 Page 50: 4-Stage pre-API validation errors, warnings, info findings, and Finance Checker ACK_YN sign-offs.';
comment on table xxcr_xls_imports                is 'App 600 Page 10: Workbook 2 (Master Data .xlsx) upload sessions, file BLOBs, and applied/error summary counts.';
comment on table xxcr_xls_deltas                 is 'App 600 Page 10: Cell-by-cell Workbook 2 modification, cascade exclusion, and row/cell validation error audit trail.';
comment on table xxcr_app_users                  is 'App 600 Page 80: Local 4-role SoD assignments (ROLLOUT_ADMIN, FINANCE_APPROVER, DATA_STEWARD, VIEWER); admission governed in App 400 TMS.';
comment on table xxcr_project_access             is 'App 600 Page 80: Per-project SoD role overrides capped by 4-role SoD lattice meet against global XXCR_APP_USERS role.';
comment on table xxcr_access_audit               is 'App 600 Page 80: Security, workbook download/upload, extract, scope/remap, warning sign-off, and SoD provisioning audit log.';
comment on table xxcr_sec_config                 is 'App 600 [LEGACY RETAINED]: Pre-TMS-unification EBS origin config; authentication is now governed centrally in App 400 (XX_TMS_SECURITY_PKG).';
comment on table xxcr_project_access_bk_20261129 is 'App 600 [BACKUP RETAINED]: Pre-Wave-1 point-in-time backup of XXCR_PROJECT_ACCESS (2026-11-29); retain pending explicit archive sign-off.';
comment on table xxcr_val_errors_bk_20261129     is 'App 600 [BACKUP RETAINED]: Pre-Wave-1 point-in-time backup of XXCR_VAL_ERRORS (2026-11-29); retain pending explicit archive sign-off.';

prompt === [Wave 4 / 19] Checking compile errors, invalid objects, and table comments ===
show errors package xxcr_security_pkg
show errors package body xxcr_security_pkg
show errors package xxcr_rollout_pkg
show errors package body xxcr_rollout_pkg
show errors package body xxcr_ai_pkg

select object_name, object_type, status
  from user_objects
 where object_name like 'XXCR%'
   and status <> 'VALID'
 order by object_type, object_name;

select count(*) as total_xxcr_tables,
       count(comments) as commented_xxcr_tables
  from user_tab_comments
 where table_name like 'XXCR%';

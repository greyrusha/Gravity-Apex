-- =============================================================================
-- Script:  06_verify_readonly_and_rollback_v2.sql
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, App 128)
-- Purpose: Pre-checks, post-deploy checks and rollback for XXME_AP_CASH_REQ_PKG v2
--          (one row per invoice). Section B is read-only.
-- Expected values are from the live SQL test of 2026-12-08 (will drift).
-- =============================================================================

SET PAGESIZE 200 LINESIZE 240 TIMING ON;

-- -----------------------------------------------------------------------------
-- SECTION A: PRE-DEPLOY (run before 01/02/03 _v2)
-- -----------------------------------------------------------------------------
PROMPT === A1. Existing XXME_AP_CASH_REQ* objects (expect 0 rows on first deploy) ===
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name LIKE 'XXME_AP_CASH_REQ%'
 ORDER BY object_type, object_name;

PROMPT === A2. XXME_DB_SOURCE_PKG must be VALID ===
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name = 'XXME_DB_SOURCE_PKG';

-- Deploy order: @01_types_xxme_ap_cash_req_v2.sql
--               @02_xxme_ap_cash_req_pkg_v2.pks
--               @03_xxme_ap_cash_req_pkg_v2.pkb

-- -----------------------------------------------------------------------------
-- SECTION B: POST-DEPLOY (read-only)
-- -----------------------------------------------------------------------------
PROMPT === B1. Objects valid, no errors ===
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name IN ('XXME_AP_CASH_REQ_ROW_OT', 'XXME_AP_CASH_REQ_ROW_NT', 'XXME_AP_CASH_REQ_PKG')
 ORDER BY object_type, object_name;

SELECT name, type, line, position, text
  FROM user_errors
 WHERE name IN ('XXME_AP_CASH_REQ_ROW_OT', 'XXME_AP_CASH_REQ_ROW_NT', 'XXME_AP_CASH_REQ_PKG')
 ORDER BY name, sequence;

PROMPT === B2. Ledger 10001, pay-through today+30, no due-from ===
PROMPT     (2026-12-08: 6,373 invoices, 1,224 overdue, validated Yes 6,320,
PROMPT      gross functional 13,504,648 EUR, cash required 14,450,611 EUR)
SELECT COUNT(*)                                     AS invoices,
       COUNT(CASE WHEN days_to_due < 0 THEN 1 END)  AS overdue,
       COUNT(CASE WHEN validated = 'Yes' THEN 1 END) AS validated_yes,
       ROUND(SUM(functional_amount))                AS gross_func,
       ROUND(SUM(cash_required_func))               AS cash_func,
       COUNT(CASE WHEN missing_rate_flag = 'Y' THEN 1 END) AS no_rate
  FROM TABLE(xxme_ap_cash_req_pkg.get_cash_requirements(
               p_ledger_id        => 10001,
               p_pay_through_date => TRUNC(SYSDATE) + 30));

PROMPT === B3. Filter flags, ledger 10001 (each count <= B2) ===
SELECT 'INCLUDE_UNVALIDATED=N' mode_label, COUNT(*) invoices
  FROM TABLE(xxme_ap_cash_req_pkg.get_cash_requirements(
               p_ledger_id => 10001, p_pay_through_date => TRUNC(SYSDATE) + 30,
               p_include_unvalidated => 'N'))
UNION ALL
SELECT 'INCLUDE_UNAPPROVED=N', COUNT(*)
  FROM TABLE(xxme_ap_cash_req_pkg.get_cash_requirements(
               p_ledger_id => 10001, p_pay_through_date => TRUNC(SYSDATE) + 30,
               p_include_unapproved => 'N'))
UNION ALL
SELECT 'EXCLUDE_SELECTED=Y', COUNT(*)
  FROM TABLE(xxme_ap_cash_req_pkg.get_cash_requirements(
               p_ledger_id => 10001, p_pay_through_date => TRUNC(SYSDATE) + 30,
               p_exclude_selected => 'Y'));

PROMPT === B4. All 3 GBS ledgers, pay-through today+30, due-from -12 months ===
SELECT ledger_id, ledger, functional_currency,
       COUNT(*) invoices, ROUND(SUM(cash_required_func)) cash_func
  FROM TABLE(xxme_ap_cash_req_pkg.get_cash_requirements(
               p_pay_through_date => TRUNC(SYSDATE) + 30,
               p_due_date_from    => ADD_MONTHS(TRUNC(SYSDATE), -12)))
 GROUP BY ledger_id, ledger, functional_currency
 ORDER BY ledger_id;

-- -----------------------------------------------------------------------------
-- SECTION C: ROLLBACK (only if rolling back)
-- -----------------------------------------------------------------------------
/*
DROP PACKAGE xxme_ap_cash_req_pkg;
DROP TYPE xxme_ap_cash_req_row_nt;
DROP TYPE xxme_ap_cash_req_row_ot;
*/

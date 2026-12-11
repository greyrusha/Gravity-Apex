-- =============================================================================
-- Script:  06_verify_readonly_and_rollback.sql
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Pre-deploy checks, post-deploy read-only verification tests across
--          GBS ledgers (1003, 5001, 10001), and rollback commands.
-- =============================================================================

SET PAGESIZE 200;
SET LINESIZE 240;
SET TIMING ON;

-- -----------------------------------------------------------------------------
-- SECTION A: PRE-DEPLOY CHECKS (run BEFORE 01_types_xxme_ap_cash_req.sql)
-- -----------------------------------------------------------------------------
PROMPT === A1. Check for existing XXME_AP_CASH_REQ* objects (expect 0 rows) ===
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name LIKE 'XXME_AP_CASH_REQ%'
 ORDER BY object_type, object_name;

PROMPT === A2. Verify XXME_DB_SOURCE_PKG is VALID ===
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name = 'XXME_DB_SOURCE_PKG'
 ORDER BY object_type;

PROMPT === A3. Verify CREATE TYPE and CREATE PROCEDURE privileges ===
SELECT privilege
  FROM session_privs
 WHERE privilege IN ('CREATE TYPE', 'CREATE PROCEDURE')
 ORDER BY privilege;


-- -----------------------------------------------------------------------------
-- SECTION B: POST-DEPLOY VERIFICATION (run AFTER 01, 02, 03)
-- -----------------------------------------------------------------------------
PROMPT === B1. Verify types and package compiled cleanly ===
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name IN (
         'XXME_AP_CASH_REQ_ROW_OT',
         'XXME_AP_CASH_REQ_ROW_NT',
         'XXME_AP_CASH_REQ_PKG'
       )
 ORDER BY object_type, object_name;

SELECT name, type, line, position, text
  FROM user_errors
 WHERE name IN (
         'XXME_AP_CASH_REQ_ROW_OT',
         'XXME_AP_CASH_REQ_ROW_NT',
         'XXME_AP_CASH_REQ_PKG'
       )
 ORDER BY name, sequence;

PROMPT === B2. 3-Ledger Summary (next 30 days due window, default payment date = today) ===
SELECT ledger_id,
       ledger,
       operating_unit,
       base_currency_code,
       COUNT(*)                    AS row_cnt,
       COUNT(DISTINCT invoice_id)  AS inv_cnt,
       SUM(base_currency_amount)   AS total_base_amt,
       SUM(discount_taken_est)     AS total_est_disc_pmt_curr,
       MAX(refresh_timestamp)      AS refresh_ts
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_due_date_from => TRUNC(SYSDATE),
           p_due_date_to   => TRUNC(SYSDATE) + 30,
           p_payment_date  => TRUNC(SYSDATE),
           p_db_link       => 'ADG'
         )
       )
 GROUP BY ledger_id, ledger, operating_unit, base_currency_code
 ORDER BY ledger_id, operating_unit;

PROMPT === B3. Discount Calculation Check (pay_only_when_due = N vs Y) ===
SELECT 'PAY_ONLY_WHEN_DUE=N' AS mode_label,
       COUNT(*)              AS row_cnt,
       SUM(CASE WHEN discount_taken_est > 0 THEN 1 ELSE 0 END) AS rows_with_disc,
       SUM(amount)           AS sum_amount,
       SUM(discount_taken_est) AS sum_disc
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id         => 10001,
           p_due_date_from     => TRUNC(SYSDATE),
           p_due_date_to       => TRUNC(SYSDATE) + 30,
           p_payment_date      => TRUNC(SYSDATE),
           p_pay_only_when_due => 'N',
           p_db_link           => 'ADG'
         )
       )
UNION ALL
SELECT 'PAY_ONLY_WHEN_DUE=Y' AS mode_label,
       COUNT(*)              AS row_cnt,
       SUM(CASE WHEN discount_taken_est > 0 THEN 1 ELSE 0 END) AS rows_with_disc,
       SUM(amount)           AS sum_amount,
       SUM(discount_taken_est) AS sum_disc
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id         => 10001,
           p_due_date_from     => TRUNC(SYSDATE),
           p_due_date_to       => TRUNC(SYSDATE) + 30,
           p_payment_date      => TRUNC(SYSDATE),
           p_pay_only_when_due => 'Y',
           p_db_link           => 'ADG'
         )
       );

PROMPT === B4. Filter Flags Check (Baseline vs Validated / Approved / Exclude Selected) ===
SELECT 'ALL' AS filter_mode, COUNT(*) AS row_cnt
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id     => 10001,
           p_due_date_from => TRUNC(SYSDATE),
           p_due_date_to   => TRUNC(SYSDATE) + 30,
           p_db_link       => 'ADG'
         )
       )
UNION ALL
SELECT 'INCLUDE_UNVALIDATED=N' AS filter_mode, COUNT(*) AS row_cnt
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id           => 10001,
           p_due_date_from       => TRUNC(SYSDATE),
           p_due_date_to         => TRUNC(SYSDATE) + 30,
           p_include_unvalidated => 'N',
           p_db_link             => 'ADG'
         )
       )
UNION ALL
SELECT 'INCLUDE_UNAPPROVED=N' AS filter_mode, COUNT(*) AS row_cnt
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id          => 10001,
           p_due_date_from      => TRUNC(SYSDATE),
           p_due_date_to        => TRUNC(SYSDATE) + 30,
           p_include_unapproved => 'N',
           p_db_link            => 'ADG'
         )
       )
UNION ALL
SELECT 'EXCLUDE_SELECTED=Y' AS filter_mode, COUNT(*) AS row_cnt
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id        => 10001,
           p_due_date_from    => TRUNC(SYSDATE),
           p_due_date_to      => TRUNC(SYSDATE) + 30,
           p_exclude_selected => 'Y',
           p_db_link          => 'ADG'
         )
       );

PROMPT === B5. Sample 20 Rows ===
SELECT ledger,
       operating_unit,
       due_date,
       trading_partner,
       invoice_num,
       payment_currency,
       amount,
       base_currency_code,
       base_currency_amount,
       payment_method_lookup_code,
       invoice_status,
       approved,
       payment_status,
       holds_count,
       days_to_due
  FROM TABLE(
         xxme_ap_cash_req_pkg.get_cash_requirements(
           p_ledger_id     => 10001,
           p_due_date_from => TRUNC(SYSDATE),
           p_due_date_to   => TRUNC(SYSDATE) + 30,
           p_db_link       => 'ADG'
         )
       )
 WHERE ROWNUM <= 20;


-- -----------------------------------------------------------------------------
-- SECTION C: ROLLBACK (uncomment and run only if rolling back deployment)
-- -----------------------------------------------------------------------------
/*
DROP PACKAGE xxme_ap_cash_req_pkg;
DROP TYPE xxme_ap_cash_req_row_nt;
DROP TYPE xxme_ap_cash_req_row_ot;

SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name LIKE 'XXME_AP_CASH_REQ%';
*/

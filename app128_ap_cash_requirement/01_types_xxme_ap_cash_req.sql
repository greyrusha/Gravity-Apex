-- =============================================================================
-- Script:  01_types_xxme_ap_cash_req.sql
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Create object type and nested table type for XXME_AP_CASH_REQ_PKG
--          (AP Cash Requirement adapted from Blitz Report #96).
--
-- Pre-check (run before deploying):
--   SELECT object_type, object_name, status
--     FROM user_objects
--    WHERE object_name LIKE 'XXME_AP_CASH_REQ%';
--
-- Rollback:
--   DROP PACKAGE xxme_ap_cash_req_pkg;
--   DROP TYPE xxme_ap_cash_req_row_nt;
--   DROP TYPE xxme_ap_cash_req_row_ot;
-- =============================================================================

SET DEFINE OFF;

CREATE OR REPLACE TYPE xxme_ap_cash_req_row_ot FORCE AS OBJECT (
    -- Original 37 Blitz Report #96 (AP Cash Requirement) columns
    due_date                     DATE,
    trading_partner              VARCHAR2(360),
    invoice_num                  VARCHAR2(50),
    invoice_date                 DATE,
    amount                       NUMBER,
    payment_currency             VARCHAR2(15),
    pay_group                    VARCHAR2(25),
    invoice_status               VARCHAR2(80),
    approved                     VARCHAR2(10),
    payment_status               VARCHAR2(80),
    description                  VARCHAR2(240),
    holds_count                  NUMBER,
    days_to_due                  NUMBER,
    future_pay_due_date          DATE,
    gross_amount                 NUMBER,
    hold_flag                    VARCHAR2(1),
    payment_method_lookup_code   VARCHAR2(100),
    payment_priority             NUMBER,
    discount_date                DATE,
    second_discount_date         DATE,
    third_discount_date          DATE,
    discount_amount_available    NUMBER,
    second_disc_amt_available    NUMBER,
    third_disc_amt_available     NUMBER,
    discount_amount_remaining    NUMBER,
    inv_curr_gross_amount        NUMBER,
    exchange_rate                NUMBER,
    payment_cross_rate           NUMBER,
    base_currency_amount         NUMBER,
    base_currency_code           VARCHAR2(15),
    base_min_unit                NUMBER,
    base_precision               NUMBER,
    num_invoices_no_rate         NUMBER,
    invoice_currency_code        VARCHAR2(15),
    ledger                       VARCHAR2(240),
    operating_unit               VARCHAR2(240),
    invoice_id                   NUMBER,
    -- APEX App 128 helper columns (IDs, composite key, discount KPI, freshness)
    ledger_id                    NUMBER,
    org_id                       NUMBER,
    payment_num                  NUMBER,
    supplier_number              VARCHAR2(30),
    supplier_name                VARCHAR2(240),
    supplier_site                VARCHAR2(30),
    payment_method_code          VARCHAR2(30),
    amount_remaining             NUMBER,
    discount_taken_est           NUMBER,
    checkrun_id                  NUMBER,
    raw_invoice_status           VARCHAR2(30),
    refresh_timestamp            DATE
);
/

SHOW ERRORS TYPE xxme_ap_cash_req_row_ot;

CREATE OR REPLACE TYPE xxme_ap_cash_req_row_nt AS TABLE OF xxme_ap_cash_req_row_ot;
/

SHOW ERRORS TYPE xxme_ap_cash_req_row_nt;

-- Post-check
SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name IN ('XXME_AP_CASH_REQ_ROW_OT', 'XXME_AP_CASH_REQ_ROW_NT')
 ORDER BY object_name;

SELECT name, type, line, position, text
  FROM user_errors
 WHERE name IN ('XXME_AP_CASH_REQ_ROW_OT', 'XXME_AP_CASH_REQ_ROW_NT')
 ORDER BY name, sequence;

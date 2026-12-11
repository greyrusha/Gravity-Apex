-- =============================================================================
-- Script:  01_types_xxme_ap_cash_req_v2.sql
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Object + nested table type for XXME_AP_CASH_REQ_PKG v2.
--          v2 = ONE ROW PER INVOICE (Terex "Cash Requirement Reports all
--          Entities" grain), scoped to GBS ledgers / OUs.
--          Replaces 01_types_xxme_ap_cash_req.sql (v1 was never deployed).
--
-- Amount columns and their currency:
--   invoice_amount           invoice currency, gross (Terex "Amount")
--   functional_amount        ledger currency, gross (Terex "Functional Amount":
--                            invoice_amount, or base_amount when foreign)
--   amount_remaining_due     payment currency, open installments due through
--                            the pay-through date (before discount)
--   discount_est             payment currency, estimated early-pay discount
--   cash_required            payment currency = amount_remaining_due - discount_est
--   cash_required_func       ledger currency, cash_required converted at the
--                            invoice rate (Blitz #96 base_currency_amount logic)
--   amount_remaining_total   payment currency, ALL open installments of the
--                            invoice (incl. those due after the pay-through date)
--
-- Rollback:
--   DROP PACKAGE xxme_ap_cash_req_pkg;
--   DROP TYPE xxme_ap_cash_req_row_nt;
--   DROP TYPE xxme_ap_cash_req_row_ot;
-- =============================================================================

SET DEFINE OFF;

CREATE OR REPLACE TYPE xxme_ap_cash_req_row_ot FORCE AS OBJECT (
    -- Scope
    ledger_id                NUMBER,
    ledger                   VARCHAR2(30),
    org_id                   NUMBER,
    operating_unit           VARCHAR2(240),
    -- Terex "Cash Requirement Reports all Entities" columns
    location                 VARCHAR2(150),
    supplier_number          VARCHAR2(30),
    supplier_name            VARCHAR2(240),
    voucher_num              VARCHAR2(50),
    doc_sequence_value       NUMBER,
    invoice_type             VARCHAR2(25),
    invoice_num              VARCHAR2(50),
    invoice_date             DATE,
    due_date                 DATE,
    invoice_currency_code    VARCHAR2(15),
    functional_currency      VARCHAR2(15),
    invoice_amount           NUMBER,
    functional_amount        NUMBER,
    description              VARCHAR2(240),
    pay_group                VARCHAR2(25),
    payment_method           VARCHAR2(100),
    payment_term             VARCHAR2(50),
    validated                VARCHAR2(3),
    -- Cash requirement (Blitz #96 logic, aggregated per invoice)
    last_due_date            DATE,
    installments_due         NUMBER,
    days_to_due              NUMBER,
    payment_currency         VARCHAR2(15),
    amount_remaining_due     NUMBER,
    discount_est             NUMBER,
    cash_required            NUMBER,
    cash_required_func       NUMBER,
    amount_remaining_total   NUMBER,
    exchange_rate            NUMBER,
    payment_cross_rate       NUMBER,
    missing_rate_flag        VARCHAR2(1),
    -- Status
    invoice_status           VARCHAR2(80),
    raw_invoice_status       VARCHAR2(30),
    approved                 VARCHAR2(3),
    payment_status           VARCHAR2(30),
    holds_count              NUMBER,
    selected_for_payment     VARCHAR2(1),
    payment_priority         NUMBER,
    -- Keys / helpers
    trading_partner          VARCHAR2(360),
    supplier_site            VARCHAR2(30),
    payment_method_code      VARCHAR2(30),
    invoice_id               NUMBER,
    refresh_timestamp        DATE
);
/

SHOW ERRORS TYPE xxme_ap_cash_req_row_ot;

CREATE OR REPLACE TYPE xxme_ap_cash_req_row_nt AS TABLE OF xxme_ap_cash_req_row_ot;
/

SHOW ERRORS TYPE xxme_ap_cash_req_row_nt;

SELECT object_type, object_name, status
  FROM user_objects
 WHERE object_name IN ('XXME_AP_CASH_REQ_ROW_OT', 'XXME_AP_CASH_REQ_ROW_NT')
 ORDER BY object_name;

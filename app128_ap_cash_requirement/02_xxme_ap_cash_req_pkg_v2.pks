-- =============================================================================
-- Script:  02_xxme_ap_cash_req_pkg_v2.pks
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Package spec for XXME_AP_CASH_REQ_PKG v2: AP cash requirement,
--          ONE ROW PER INVOICE, over EBS Active Data Guard (@ADG).
--          Replaces 02_xxme_ap_cash_req_pkg.pks (v1 was never deployed).
--
-- Parameters:
--   p_ledger_id           NULL = GBS ledgers 1003, 5001, 10001
--   p_org_id              NULL = all OUs of those ledgers
--   p_pay_through_date    open installments due on or before this date
--                         (Terex :PayThroughDate). NULL = no upper bound.
--                         No lower bound by default, so overdue items show.
--   p_due_date_from       optional cap on how old an overdue installment can
--                         be (open schedules go back to 2001). NULL = no cap.
--   p_payment_date        date used for discount tiers. NULL = today.
--   p_pay_only_when_due   'Y' = no discount unless site always takes discount.
--   p_include_unvalidated 'N' = only invoices with status Validated.
--   p_include_unapproved  'N' = only workflow-approved / not-required invoices.
--   p_exclude_selected    'Y' = drop invoices already in a payment batch.
--   p_priority_from/to    filter on installment payment priority (1 = highest).
-- =============================================================================

SET DEFINE OFF;

CREATE OR REPLACE PACKAGE xxme_ap_cash_req_pkg AUTHID DEFINER AS

    FUNCTION get_cash_requirements (
        p_ledger_id           IN NUMBER   DEFAULT NULL,
        p_org_id              IN NUMBER   DEFAULT NULL,
        p_pay_through_date    IN DATE     DEFAULT NULL,
        p_due_date_from       IN DATE     DEFAULT NULL,
        p_payment_date        IN DATE     DEFAULT NULL,
        p_pay_only_when_due   IN VARCHAR2 DEFAULT 'N',
        p_supplier_name       IN VARCHAR2 DEFAULT NULL,
        p_supplier_number     IN VARCHAR2 DEFAULT NULL,
        p_pay_group           IN VARCHAR2 DEFAULT NULL,
        p_payment_currency    IN VARCHAR2 DEFAULT NULL,
        p_priority_from       IN NUMBER   DEFAULT NULL,
        p_priority_to         IN NUMBER   DEFAULT NULL,
        p_include_unvalidated IN VARCHAR2 DEFAULT 'Y',
        p_include_unapproved  IN VARCHAR2 DEFAULT 'Y',
        p_exclude_selected    IN VARCHAR2 DEFAULT 'N',
        p_db_link             IN VARCHAR2 DEFAULT NULL
    ) RETURN xxme_ap_cash_req_row_nt PIPELINED;

END xxme_ap_cash_req_pkg;
/

SHOW ERRORS PACKAGE xxme_ap_cash_req_pkg;

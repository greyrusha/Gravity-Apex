-- =============================================================================
-- Script:  02_xxme_ap_cash_req_pkg.pks
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Package specification for XXME_AP_CASH_REQ_PKG — pipelined AP Cash
--          Requirement report over EBS Active Data Guard (@ADG).
--
-- Notes on EBS R12 vs 11i parameter semantics:
--   - p_include_unvalidated: controls invoice VALIDATION status (derived from
--     distributions/holds matching AP_INVOICES_UTILITY_PKG.GET_APPROVAL_STATUS).
--     When 'N', excludes NEVER APPROVED / NEEDS REAPPROVAL / UNAPPROVED.
--   - p_include_unapproved: controls WORKFLOW approval status
--     (aia.wfapproval_status). When 'N', restricts to NOT REQUIRED /
--     WFAPPROVED / MANUALLY APPROVED.
--   - p_exclude_selected: when 'Y', excludes payment schedules already locked
--     by a payment batch (apsa.checkrun_id IS NULL).
--   - p_priority_from / p_priority_to: 1 = highest priority, 99 = lowest.
-- =============================================================================

SET DEFINE OFF;

CREATE OR REPLACE PACKAGE xxme_ap_cash_req_pkg AUTHID DEFINER AS

    c_ledger_us CONSTANT NUMBER := 1003;
    c_ledger_uk CONSTANT NUMBER := 5001;
    c_ledger_ch CONSTANT NUMBER := 10001;

    FUNCTION get_cash_requirements (
        p_ledger_id           IN NUMBER   DEFAULT NULL,
        p_org_id              IN NUMBER   DEFAULT NULL,
        p_due_date_from       IN DATE     DEFAULT NULL,
        p_due_date_to         IN DATE     DEFAULT NULL,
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

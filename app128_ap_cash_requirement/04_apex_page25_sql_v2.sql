-- =============================================================================
-- Script:  04_apex_page25_sql_v2.sql
-- Target:  APEX App 128 ("TMS GBS Control Tower"), Page 25 ("AP Cash Requirement")
-- Source:  XXME_AP_CASH_REQ_PKG v2 .get_cash_requirements (one row per invoice)
--
-- Paste each region query WITHOUT the separator comments. Region SQL below has
-- no trailing semicolons (APEX rule).
--
-- PERFORMANCE (tested live 2026-12-08, all 3 GBS ledgers):
--   pay-through +30 and due-from today ... 25 s
--   pay-through +30 and due-from -12 mo .. 52 s
--   pay-through +30, no due-from ......... 85 s
--   ADG timings vary by 3-4x with load. Every Interactive Report sort, filter
--   or page change re-runs the function, and the KPI region runs it again.
--   Open decision: snapshot table refreshed by a job, or APEX collection
--   loaded once per "Run" click. Until then, set the IR to lazy loading and
--   require a "Run" button.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- SECTION 1: Page items
-- -----------------------------------------------------------------------------
-- Item                    | Type         | Default
-- ------------------------+--------------+-------------------------------------------
-- P25_DB_LINK             | Hidden       | ADG
-- P25_LEDGER_ID           | Select List  | NULL  ("- All GBS Ledgers -")
-- P25_ORG_ID              | Select List  | NULL  (cascading, parent P25_LEDGER_ID)
-- P25_PAY_THROUGH_DATE    | Date Picker  | TO_CHAR(TRUNC(SYSDATE) + 30, 'YYYY-MM-DD')  format YYYY-MM-DD
-- P25_DUE_DATE_FROM       | Date Picker  | TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE), -12), 'YYYY-MM-DD')
--                         |              |   help: "Oldest overdue item to include. Clear for all."
--                         |              |   (older open items are mostly credits: -47.9M in 10001)
-- P25_PAYMENT_DATE        | Date Picker  | TO_CHAR(TRUNC(SYSDATE), 'YYYY-MM-DD')  (discount tier date)
-- P25_PAY_ONLY_WHEN_DUE   | Switch       | N
-- P25_SUPPLIER_NAME       | Text Field   | NULL  (contains, any case)
-- P25_SUPPLIER_NUMBER     | Text Field   | NULL  (exact)
-- P25_PAY_GROUP           | Select List  | NULL
-- P25_PAYMENT_CURRENCY    | Select List  | NULL
-- P25_INCLUDE_UNVALIDATED | Switch       | Y
-- P25_INCLUDE_UNAPPROVED  | Switch       | Y
-- P25_EXCLUDE_SELECTED    | Switch       | N
--
-- Page Items to Submit (both regions):
--   P25_DB_LINK,P25_LEDGER_ID,P25_ORG_ID,P25_PAY_THROUGH_DATE,P25_DUE_DATE_FROM,
--   P25_PAYMENT_DATE,P25_PAY_ONLY_WHEN_DUE,P25_SUPPLIER_NAME,P25_SUPPLIER_NUMBER,
--   P25_PAY_GROUP,P25_PAYMENT_CURRENCY,P25_INCLUDE_UNVALIDATED,
--   P25_INCLUDE_UNAPPROVED,P25_EXCLUDE_SELECTED
--
-- LOVs: unchanged from 04_apex_page25_sql.sql Section 2 (ledger, cascading OU,
-- pay group, currency).


-- -----------------------------------------------------------------------------
-- SECTION 2: Interactive Report region "AP Cash Requirement"
--   Default IR column order follows the Terex report; hide the helper
--   columns (after INVOICE_ID) by default. Highlight DAYS_TO_DUE < 0.
-- -----------------------------------------------------------------------------
select
    r.operating_unit,
    r.location,
    r.supplier_number,
    r.supplier_name,
    r.voucher_num,
    r.doc_sequence_value,
    r.invoice_type,
    r.invoice_num,
    r.invoice_date,
    r.due_date,
    r.days_to_due,
    r.invoice_currency_code,
    r.functional_currency,
    r.invoice_amount,
    r.functional_amount,
    r.amount_remaining_due,
    r.discount_est,
    r.cash_required,
    r.cash_required_func,
    r.description,
    r.pay_group,
    r.payment_method,
    r.payment_term,
    r.validated,
    r.approved,
    r.invoice_status,
    r.payment_status,
    r.holds_count,
    r.selected_for_payment,
    r.invoice_id,
    -- helpers
    r.ledger,
    r.ledger_id,
    r.org_id,
    r.last_due_date,
    r.installments_due,
    r.payment_currency,
    r.amount_remaining_total,
    r.exchange_rate,
    r.payment_cross_rate,
    r.missing_rate_flag,
    r.raw_invoice_status,
    r.payment_priority,
    r.trading_partner,
    r.supplier_site,
    r.payment_method_code,
    r.refresh_timestamp
from table(
    xxme_ap_cash_req_pkg.get_cash_requirements(
        p_ledger_id           => to_number(:P25_LEDGER_ID),
        p_org_id              => to_number(:P25_ORG_ID),
        p_pay_through_date    => to_date(:P25_PAY_THROUGH_DATE, 'YYYY-MM-DD'),
        p_due_date_from       => to_date(:P25_DUE_DATE_FROM,    'YYYY-MM-DD'),
        p_payment_date        => to_date(:P25_PAYMENT_DATE,     'YYYY-MM-DD'),
        p_pay_only_when_due   => nvl(:P25_PAY_ONLY_WHEN_DUE,   'N'),
        p_supplier_name       => :P25_SUPPLIER_NAME,
        p_supplier_number     => :P25_SUPPLIER_NUMBER,
        p_pay_group           => :P25_PAY_GROUP,
        p_payment_currency    => :P25_PAYMENT_CURRENCY,
        p_include_unvalidated => nvl(:P25_INCLUDE_UNVALIDATED, 'Y'),
        p_include_unapproved  => nvl(:P25_INCLUDE_UNAPPROVED,  'Y'),
        p_exclude_selected    => nvl(:P25_EXCLUDE_SELECTED,    'N'),
        p_db_link             => :P25_DB_LINK
    )
) r


-- -----------------------------------------------------------------------------
-- SECTION 3: KPI cards region (per ledger). Runs the function a second time;
-- drop it, or point it at the snapshot/collection once that is decided.
-- -----------------------------------------------------------------------------
select
    r.ledger_id,
    r.ledger,
    r.functional_currency,
    count(*)                                                      as invoices,
    sum(r.cash_required_func)                                     as cash_required_func,
    sum(r.functional_amount)                                      as gross_functional_amount,
    sum(case when r.days_to_due < 0 then r.cash_required_func end) as overdue_cash_func,
    count(case when r.days_to_due < 0 then 1 end)                 as overdue_invoices,
    count(case when r.validated = 'No' then 1 end)                as not_validated,
    count(case when r.holds_count > 0 then 1 end)                 as invoices_with_holds,
    count(case when r.missing_rate_flag = 'Y' then 1 end)         as invoices_missing_rate,
    max(r.refresh_timestamp)                                      as refresh_timestamp
from table(
    xxme_ap_cash_req_pkg.get_cash_requirements(
        p_ledger_id           => to_number(:P25_LEDGER_ID),
        p_org_id              => to_number(:P25_ORG_ID),
        p_pay_through_date    => to_date(:P25_PAY_THROUGH_DATE, 'YYYY-MM-DD'),
        p_due_date_from       => to_date(:P25_DUE_DATE_FROM,    'YYYY-MM-DD'),
        p_payment_date        => to_date(:P25_PAYMENT_DATE,     'YYYY-MM-DD'),
        p_pay_only_when_due   => nvl(:P25_PAY_ONLY_WHEN_DUE,   'N'),
        p_supplier_name       => :P25_SUPPLIER_NAME,
        p_supplier_number     => :P25_SUPPLIER_NUMBER,
        p_pay_group           => :P25_PAY_GROUP,
        p_payment_currency    => :P25_PAYMENT_CURRENCY,
        p_include_unvalidated => nvl(:P25_INCLUDE_UNVALIDATED, 'Y'),
        p_include_unapproved  => nvl(:P25_INCLUDE_UNAPPROVED,  'Y'),
        p_exclude_selected    => nvl(:P25_EXCLUDE_SELECTED,    'N'),
        p_db_link             => :P25_DB_LINK
    )
) r
group by r.ledger_id, r.ledger, r.functional_currency
order by r.ledger

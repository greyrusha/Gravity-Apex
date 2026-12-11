-- =============================================================================
-- Script:  04_apex_page25_sql.sql
-- Target:  APEX App 128 ("TMS GBS Control Tower"), Page 25 ("AP Cash Requirement")
-- Schema:  GL_ACCOUNTS on APEXQ_AWS (Oracle APEX 26.2 / Oracle AI DB 26ai)
-- Source:  XXME_AP_CASH_REQ_PKG.get_cash_requirements (over @ADG)
--
-- Purpose: Reference SQL bundle for Page 25:
--   Section 1: Recommended Page Items, defaults, format masks, and help text
--   Section 2: @ADG-safe LOV queries (Ledger, Cascading OU, Pay Group, Currency)
--   Section 3: Main Interactive Report region SQL
--   Section 4: KPI Summary Cards region SQL (grouped by Ledger / Base Currency)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- SECTION 1: Recommended Page 25 Items (Filter Bar / Search Region)
-- -----------------------------------------------------------------------------
-- Item Name              | Type         | Format Mask | Default Value
-- -----------------------+--------------+-------------+-----------------------------------
-- P25_DB_LINK            | Hidden       | -           | ADG
-- P25_LEDGER_ID          | Select List  | -           | NULL (All 3 GBS Ledgers: 1003,5001,10001)
-- P25_ORG_ID             | Select List  | -           | NULL (Parent Item: P25_LEDGER_ID)
-- P25_DUE_DATE_FROM      | Date Picker  | YYYY-MM-DD  | TO_CHAR(TRUNC(SYSDATE), 'YYYY-MM-DD')
-- P25_DUE_DATE_TO        | Date Picker  | YYYY-MM-DD  | TO_CHAR(TRUNC(SYSDATE) + 30, 'YYYY-MM-DD')
-- P25_PAYMENT_DATE       | Date Picker  | YYYY-MM-DD  | TO_CHAR(TRUNC(SYSDATE), 'YYYY-MM-DD')
-- P25_PAY_ONLY_WHEN_DUE  | Switch (Y/N) | -           | N
-- P25_SUPPLIER_NAME      | Text Field   | -           | NULL (contains match on Party / Vendor Name)
-- P25_SUPPLIER_NUMBER    | Text Field   | -           | NULL (exact match on Vendor Number)
-- P25_PAY_GROUP          | Select List  | -           | NULL (All Pay Groups)
-- P25_PAYMENT_CURRENCY   | Select List  | -           | NULL (All Payment Currencies)
-- P25_PRIORITY_FROM      | Number Field | -           | NULL (1 = Highest Priority)
-- P25_PRIORITY_TO        | Number Field | -           | NULL (99 = Lowest Priority)
-- P25_INCLUDE_UNVALIDATED| Switch (Y/N) | -           | Y  (N = Validated/Approved-to-pay only)
-- P25_INCLUDE_UNAPPROVED | Switch (Y/N) | -           | Y  (N = Workflow-approved/Not Required only)
-- P25_EXCLUDE_SELECTED   | Switch (Y/N) | -           | N  (Y = Exclude invoices in active payment batch)
--
-- IMPORTANT PERFORMANCE NOTE:
--   Unfiltered GBS open payment schedules exceed ~390k rows across ledgers
--   1003/5001/10001. Always keep P25_DUE_DATE_FROM / P25_DUE_DATE_TO defaulted
--   (e.g. today through +30 days) so @ADG uses index AP_PAYMENT_SCHEDULES_N7.
--
-- Page Items to Submit (on both Interactive Report & KPI Summary regions):
--   P25_DB_LINK,P25_LEDGER_ID,P25_ORG_ID,P25_DUE_DATE_FROM,P25_DUE_DATE_TO,
--   P25_PAYMENT_DATE,P25_PAY_ONLY_WHEN_DUE,P25_SUPPLIER_NAME,P25_SUPPLIER_NUMBER,
--   P25_PAY_GROUP,P25_PAYMENT_CURRENCY,P25_PRIORITY_FROM,P25_PRIORITY_TO,
--   P25_INCLUDE_UNVALIDATED,P25_INCLUDE_UNAPPROVED,P25_EXCLUDE_SELECTED


-- -----------------------------------------------------------------------------
-- SECTION 2: Page Item LOV Queries (@ADG-safe, DRIVING_SITE tuned)
-- -----------------------------------------------------------------------------

-- 2A. P25_LEDGER_ID (Null Display Value: "- All GBS Ledgers -")
select /*+ DRIVING_SITE(gl) */
       gl.name      as d,
       gl.ledger_id as r
from apps.gl_ledgers@ADG gl
where gl.ledger_id in (1003, 5001, 10001)
order by gl.name;

-- 2B. P25_ORG_ID (Cascading LOV Parent Item: P25_LEDGER_ID; Null Display Value: "- All Operating Units -")
select /*+ DRIVING_SITE(hou) */
       trim(hou.name)      as d,
       hou.organization_id as r
from apps.hr_operating_units@ADG hou,
     apps.ap_system_parameters_all@ADG aspa
where hou.organization_id = aspa.org_id
  and hou.set_of_books_id = aspa.set_of_books_id
  and (
        (:P25_LEDGER_ID is null and hou.set_of_books_id in (1003, 5001, 10001))
        or hou.set_of_books_id = to_number(:P25_LEDGER_ID)
      )
order by trim(hou.name);

-- 2C. P25_PAY_GROUP (Null Display Value: "- All Pay Groups -")
select /*+ DRIVING_SITE(flv) */
       flv.meaning     as d,
       flv.lookup_code as r
from apps.fnd_lookup_values@ADG flv
where flv.lookup_type = 'PAY GROUP'
  and flv.view_application_id = 201
  and flv.language = 'US'
  and flv.security_group_id = 0
  and flv.enabled_flag = 'Y'
  and trunc(sysdate) between nvl(flv.start_date_active, trunc(sysdate))
                         and nvl(flv.end_date_active,   trunc(sysdate))
order by flv.meaning;

-- 2D. P25_PAYMENT_CURRENCY (Null Display Value: "- All Currencies -")
select /*+ DRIVING_SITE(fc) */
       fc.currency_code as d,
       fc.currency_code as r
from apps.fnd_currencies@ADG fc
where fc.enabled_flag = 'Y'
  and fc.currency_flag = 'Y'
order by fc.currency_code;


-- -----------------------------------------------------------------------------
-- SECTION 3: Main Interactive Report Region SQL ("AP Cash Requirement")
--   Primary Key Columns (if needed for links): INVOICE_ID, PAYMENT_NUM
-- -----------------------------------------------------------------------------
select
    r.due_date,
    r.trading_partner,
    r.invoice_num,
    r.invoice_date,
    r.amount,
    r.payment_currency,
    r.pay_group,
    r.invoice_status,
    r.approved,
    r.payment_status,
    r.description,
    r.holds_count,
    r.days_to_due,
    r.future_pay_due_date,
    r.gross_amount,
    r.hold_flag,
    r.payment_method_lookup_code,
    r.payment_priority,
    r.discount_date,
    r.second_discount_date,
    r.third_discount_date,
    r.discount_amount_available,
    r.second_disc_amt_available,
    r.third_disc_amt_available,
    r.discount_amount_remaining,
    r.inv_curr_gross_amount,
    r.exchange_rate,
    r.payment_cross_rate,
    r.base_currency_amount,
    r.base_currency_code,
    r.base_min_unit,
    r.base_precision,
    r.num_invoices_no_rate,
    r.invoice_currency_code,
    r.ledger,
    r.operating_unit,
    r.invoice_id,
    -- Helper columns (hide by default in IR or use for drill-downs / badges)
    r.ledger_id,
    r.org_id,
    r.payment_num,
    r.supplier_number,
    r.supplier_name,
    r.supplier_site,
    r.payment_method_code,
    r.amount_remaining,
    r.discount_taken_est,
    r.checkrun_id,
    r.raw_invoice_status,
    r.refresh_timestamp
from table(
    xxme_ap_cash_req_pkg.get_cash_requirements(
        p_ledger_id           => to_number(:P25_LEDGER_ID),
        p_org_id              => to_number(:P25_ORG_ID),
        p_due_date_from       => to_date(:P25_DUE_DATE_FROM, 'YYYY-MM-DD'),
        p_due_date_to         => to_date(:P25_DUE_DATE_TO,   'YYYY-MM-DD'),
        p_payment_date        => to_date(:P25_PAYMENT_DATE,  'YYYY-MM-DD'),
        p_pay_only_when_due   => nvl(:P25_PAY_ONLY_WHEN_DUE,   'N'),
        p_supplier_name       => :P25_SUPPLIER_NAME,
        p_supplier_number     => :P25_SUPPLIER_NUMBER,
        p_pay_group           => :P25_PAY_GROUP,
        p_payment_currency    => :P25_PAYMENT_CURRENCY,
        p_priority_from       => to_number(:P25_PRIORITY_FROM),
        p_priority_to         => to_number(:P25_PRIORITY_TO),
        p_include_unvalidated => nvl(:P25_INCLUDE_UNVALIDATED, 'Y'),
        p_include_unapproved  => nvl(:P25_INCLUDE_UNAPPROVED,  'Y'),
        p_exclude_selected    => nvl(:P25_EXCLUDE_SELECTED,    'N'),
        p_db_link             => :P25_DB_LINK
    )
) r;


-- -----------------------------------------------------------------------------
-- SECTION 4: KPI Summary Cards Region SQL (Grouped by Ledger / Base Currency)
-- -----------------------------------------------------------------------------
select
    r.ledger_id,
    r.ledger,
    r.base_currency_code,
    count(*)                                                                     as open_installments,
    count(distinct r.invoice_id)                                                 as distinct_invoices,
    sum(r.base_currency_amount)                                                  as total_cash_req_base,
    sum(
        case
          when r.base_min_unit is null then
            round(
              (r.discount_taken_est
                * nvl(r.exchange_rate, 1)
                / nvl(nullif(r.payment_cross_rate, 0), 1)),
              nvl(r.base_precision, 2)
            )
          else
            round(
              (r.discount_taken_est
                * nvl(r.exchange_rate, 1)
                / nvl(nullif(r.payment_cross_rate, 0), 1))
              / r.base_min_unit
            ) * r.base_min_unit
        end
    )                                                                            as est_discounts_base,
    sum(case when r.days_to_due < 0 then r.base_currency_amount else 0 end)      as overdue_cash_base,
    sum(case when r.days_to_due < 0 then 1 else 0 end)                           as overdue_installments,
    sum(case when r.holds_count > 0 then 1 else 0 end)                           as installments_with_holds,
    count(distinct case
                     when r.invoice_currency_code <> r.base_currency_code
                      and r.exchange_rate is null
                      and r.num_invoices_no_rate > 0
                     then r.invoice_id
                   end)                                                          as invoices_missing_rate,
    max(r.refresh_timestamp)                                                     as refresh_timestamp
from table(
    xxme_ap_cash_req_pkg.get_cash_requirements(
        p_ledger_id           => to_number(:P25_LEDGER_ID),
        p_org_id              => to_number(:P25_ORG_ID),
        p_due_date_from       => to_date(:P25_DUE_DATE_FROM, 'YYYY-MM-DD'),
        p_due_date_to         => to_date(:P25_DUE_DATE_TO,   'YYYY-MM-DD'),
        p_payment_date        => to_date(:P25_PAYMENT_DATE,  'YYYY-MM-DD'),
        p_pay_only_when_due   => nvl(:P25_PAY_ONLY_WHEN_DUE,   'N'),
        p_supplier_name       => :P25_SUPPLIER_NAME,
        p_supplier_number     => :P25_SUPPLIER_NUMBER,
        p_pay_group           => :P25_PAY_GROUP,
        p_payment_currency    => :P25_PAYMENT_CURRENCY,
        p_priority_from       => to_number(:P25_PRIORITY_FROM),
        p_priority_to         => to_number(:P25_PRIORITY_TO),
        p_include_unvalidated => nvl(:P25_INCLUDE_UNVALIDATED, 'Y'),
        p_include_unapproved  => nvl(:P25_INCLUDE_UNAPPROVED,  'Y'),
        p_exclude_selected    => nvl(:P25_EXCLUDE_SELECTED,    'N'),
        p_db_link             => :P25_DB_LINK
    )
) r
group by
    r.ledger_id,
    r.ledger,
    r.base_currency_code
order by
    r.ledger;

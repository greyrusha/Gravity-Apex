-- =============================================================================
-- Script:  03_xxme_ap_cash_req_pkg.pkb
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Package body for XXME_AP_CASH_REQ_PKG.
--
-- Architecture & @ADG Performance Rules:
--   - 100% pure SQL over apps.<table>@ADG (zero remote PL/SQL calls;
--     AP_APXCRRCR_XMLP_PKG is not granted to APPSREAD@ADG and
--     AP_INVOICES_UTILITY_PKG / XXEN_UTIL.AP_INVOICE_STATUS raise ORA-00942
--     over @ADG).
--   - Uses Oracle comma-join syntax, /*+ QB_NAME(src) DRIVING_SITE(apsa) */
--     and /*+ NO_MERGE */ on the remote inline view; no LATERAL and no
--     WITH+MATERIALIZE.
--   - Dynamically appends only active WHERE predicates and binds every value
--     via DBMS_SQL.BIND_VARIABLE + DBMS_SQL.TO_REFCURSOR so EBS indexes
--     (AP_PAYMENT_SCHEDULES_N7 on DUE_DATE, AP_PAYMENT_SCHEDULES_N2 on
--     PAYMENT_STATUS_FLAG/CHECKRUN_ID/ORG_ID) remain usable.
--   - Fixes R12.2 payment method display by reading IBY_PAYMENT_METHODS_TL
--     on apsa.payment_method_code with fallback to FND_LOOKUP_VALUES.
--   - Joins FND_CURRENCIES twice: fc_inv on invoice_currency_code (for
--     EURO/EMU derive_type) and fc_base on base_currency_code (for base
--     currency rounding precision and minimum accountable unit).
-- =============================================================================

SET DEFINE OFF;

CREATE OR REPLACE PACKAGE BODY xxme_ap_cash_req_pkg AS

    FUNCTION normalize_yn (
        p_value   IN VARCHAR2,
        p_default IN VARCHAR2,
        p_label   IN VARCHAR2
    ) RETURN VARCHAR2 IS
        l_val VARCHAR2(10) := UPPER(NVL(TRIM(p_value), p_default));
    BEGIN
        IF l_val NOT IN ('Y', 'N') THEN
            RAISE_APPLICATION_ERROR(
                -20010,
                p_label || ' must be ''Y'' or ''N''.'
            );
        END IF;
        RETURN l_val;
    END normalize_yn;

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
    ) RETURN xxme_ap_cash_req_row_nt PIPELINED IS
        l_db_link             VARCHAR2(30)  := xxme_db_source_pkg.normalize_db_link(p_db_link);
        l_payment_date        DATE          := TRUNC(NVL(p_payment_date, SYSDATE));
        l_pay_only_when_due   VARCHAR2(1)   := normalize_yn(p_pay_only_when_due,   'N', 'p_pay_only_when_due');
        l_include_unvalidated VARCHAR2(1)   := normalize_yn(p_include_unvalidated, 'Y', 'p_include_unvalidated');
        l_include_unapproved  VARCHAR2(1)   := normalize_yn(p_include_unapproved,  'Y', 'p_include_unapproved');
        l_exclude_selected    VARCHAR2(1)   := normalize_yn(p_exclude_selected,    'N', 'p_exclude_selected');

        l_supplier_name       VARCHAR2(360) := TRIM(p_supplier_name);
        l_supplier_number     VARCHAR2(60)  := TRIM(p_supplier_number);
        l_pay_group           VARCHAR2(60)  := TRIM(p_pay_group);
        l_payment_currency    VARCHAR2(15)  := UPPER(TRIM(p_payment_currency));

        l_where               VARCHAR2(4000) := '';
        l_status_where        VARCHAR2(500)  := '';
        l_sql                 CLOB;

        l_cur                 INTEGER;
        l_dummy               INTEGER;
        l_rc                  SYS_REFCURSOR;
        l_open                BOOLEAN := FALSE;

        c_fetch_limit         CONSTANT PLS_INTEGER := 500;

        TYPE t_row_tab IS TABLE OF xxme_ap_cash_req_row_ot INDEX BY PLS_INTEGER;
        l_rows                t_row_tab;
    BEGIN
        -- Friendly empty result if user enters an inverted range in APEX filters
        IF p_due_date_from IS NOT NULL
           AND p_due_date_to IS NOT NULL
           AND TRUNC(p_due_date_from) > TRUNC(p_due_date_to)
        THEN
            RETURN;
        END IF;

        IF p_priority_from IS NOT NULL
           AND p_priority_to IS NOT NULL
           AND p_priority_from > p_priority_to
        THEN
            RETURN;
        END IF;

        -- Build selective WHERE predicates dynamically (bind variables only)
        IF p_ledger_id IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and gl.ledger_id = :b_ledger_id';
        ELSE
            l_where := l_where || CHR(10) || '      and gl.ledger_id in (1003, 5001, 10001)';
        END IF;

        IF p_org_id IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and hou.organization_id = :b_org_id';
            l_where := l_where || CHR(10) || '      and apsa.org_id = :b_org_id';
        END IF;

        IF p_due_date_from IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and apsa.due_date >= :b_due_date_from';
        END IF;

        IF p_due_date_to IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and apsa.due_date < :b_due_date_to';
        END IF;

        IF l_supplier_name IS NOT NULL THEN
            l_where := l_where || CHR(10)
                    || '      and (upper(hp.party_name) like :b_supplier_name'
                    || ' or upper(aps.vendor_name) like :b_supplier_name)';
        END IF;

        IF l_supplier_number IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and aps.segment1 = :b_supplier_number';
        END IF;

        IF l_pay_group IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and aia.pay_group_lookup_code = :b_pay_group';
        END IF;

        IF l_payment_currency IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and aia.payment_currency_code = :b_payment_currency';
        END IF;

        IF p_priority_from IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and nvl(apsa.payment_priority, 99) >= :b_priority_from';
        END IF;

        IF p_priority_to IS NOT NULL THEN
            l_where := l_where || CHR(10) || '      and nvl(apsa.payment_priority, 99) <= :b_priority_to';
        END IF;

        IF l_include_unapproved = 'N' THEN
            l_where := l_where || CHR(10)
                    || '      and aia.wfapproval_status in (''NOT REQUIRED'', ''WFAPPROVED'', ''MANUALLY APPROVED'')';
        END IF;

        IF l_exclude_selected = 'Y' THEN
            l_where := l_where || CHR(10) || '      and apsa.checkrun_id is null';
        END IF;

        IF l_include_unvalidated = 'N' THEN
            l_status_where := CHR(10)
                    || '      and b.raw_invoice_status not in (''NEVER APPROVED'', ''NEEDS REAPPROVAL'', ''UNAPPROVED'')';
        END IF;

        l_sql := q'~
select xxme_ap_cash_req_row_ot(
         q.due_date,
         q.trading_partner,
         q.invoice_num,
         q.invoice_date,
         q.amount,
         q.payment_currency,
         q.pay_group,
         q.invoice_status,
         q.approved,
         q.payment_status,
         q.description,
         q.holds_count,
         q.days_to_due,
         q.future_pay_due_date,
         q.gross_amount,
         q.hold_flag,
         q.payment_method_lookup_code,
         q.payment_priority,
         q.discount_date,
         q.second_discount_date,
         q.third_discount_date,
         q.discount_amount_available,
         q.second_disc_amt_available,
         q.third_disc_amt_available,
         q.discount_amount_remaining,
         q.inv_curr_gross_amount,
         q.exchange_rate,
         q.payment_cross_rate,
         q.base_currency_amount,
         q.base_currency_code,
         q.base_min_unit,
         q.base_precision,
         q.num_invoices_no_rate,
         q.invoice_currency_code,
         q.ledger,
         q.operating_unit,
         q.invoice_id,
         q.ledger_id,
         q.org_id,
         q.payment_num,
         q.supplier_number,
         q.supplier_name,
         q.supplier_site,
         q.payment_method_code,
         q.amount_remaining,
         q.discount_taken_est,
         q.checkrun_id,
         q.raw_invoice_status,
         q.refresh_timestamp
       )
from (
  select /*+ NO_MERGE */
    b.due_date,
    b.trading_partner,
    b.invoice_num,
    b.invoice_date,
    b.amount,
    b.payment_currency,
    b.pay_group,
    case
      when b.validation_request_id is not null then
        case
          when exists (
            select null
            from apps.fnd_concurrent_requests@ADG fcr,
                 apps.fnd_concurrent_programs@ADG fcp
            where fcr.request_id = b.validation_request_id
              and fcr.concurrent_program_id = fcp.concurrent_program_id
              and fcp.application_id = 200
              and fcp.concurrent_program_name = 'APXIAWRE'
          ) then 'Selected for Approval Initiation'
          else 'Selected for Validation'
        end
      else
        case
          when b.raw_invoice_status in ('APPROVED', 'UNPAID') and b.has_checkrun = 'Y' then 'Selected for Payment'
          when b.raw_invoice_status = 'APPROVED'         then 'Validated'
          when b.raw_invoice_status = 'NEEDS REAPPROVAL' then 'Needs Revalidation'
          when b.raw_invoice_status = 'NEVER APPROVED'   then 'Never Validated'
          when b.raw_invoice_status = 'UNAPPROVED'       then 'Unvalidated'
          when b.raw_invoice_status = 'UNPAID'           then 'Unpaid'
          else b.raw_invoice_status
        end
    end invoice_status,
    case
      when b.wfapproval_status in ('MANUALLY APPROVED', 'NOT REQUIRED', 'WFAPPROVED') then 'Yes'
      else 'No'
    end approved,
    case b.ps_code
      when 'Y' then 'Fully Paid'
      when 'P' then 'Partially Paid'
      else 'Not Paid'
    end payment_status,
    b.description,
    nullif(b.holds_cnt, 0) holds_count,
    trunc(b.due_date) - trunc(sysdate) days_to_due,
    b.future_pay_due_date,
    b.gross_amount,
    b.hold_flag,
    b.payment_method_lookup_code,
    b.payment_priority,
    b.discount_date,
    b.second_discount_date,
    b.third_discount_date,
    b.discount_amount_available,
    b.second_disc_amt_available,
    b.third_disc_amt_available,
    b.discount_amount_remaining,
    b.inv_curr_gross_amount,
    b.exchange_rate,
    b.payment_cross_rate,
    b.base_currency_amount,
    b.base_currency_code,
    b.base_min_unit,
    b.base_precision,
    sum(
      case
        when b.invoice_currency_code = b.base_currency_code
          or b.inv_derive_type in ('EURO', 'EMU')
          or b.exchange_rate is not null
        then 0
        else 1
      end
    ) over (partition by b.invoice_currency_code) num_invoices_no_rate,
    b.invoice_currency_code,
    b.ledger,
    b.operating_unit,
    b.invoice_id,
    b.ledger_id,
    b.org_id,
    b.payment_num,
    b.supplier_number,
    b.supplier_name,
    b.supplier_site,
    b.payment_method_code,
    b.amount_remaining,
    b.discount_taken_est,
    b.checkrun_id,
    b.raw_invoice_status,
    sysdate refresh_timestamp
  from (
    select
      a.*,
      case
        when a.invoice_type_lookup_code = 'PREPAYMENT' then
          case
            when a.base_st = 'APPROVED'       then 'UNPAID'
            when a.base_st = 'NEVER APPROVED' then 'UNAPPROVED'
            else a.base_st
          end
        else a.base_st
      end raw_invoice_status,
      nvl(a.amount_remaining, 0) - a.discount_taken_est amount,
      case
        when a.base_min_unit is null then
          round(
            ((nvl(a.amount_remaining, 0) - a.discount_taken_est)
              * nvl(a.exchange_rate, 1)
              / nvl(nullif(a.payment_cross_rate, 0), 1)),
            nvl(a.base_precision, 2)
          )
        else
          round(
            ((nvl(a.amount_remaining, 0) - a.discount_taken_est)
              * nvl(a.exchange_rate, 1)
              / nvl(nullif(a.payment_cross_rate, 0), 1))
            / a.base_min_unit
          ) * a.base_min_unit
      end base_currency_amount
    from (
      select
        s.*,
        to_number(substr(s.holds_packed, 1, instr(s.holds_packed, ':') - 1)) holds_cnt,
        substr(s.ps_packed, 1, 1) ps_code,
        substr(s.ps_packed, 3, 1) has_checkrun,
        case
          when to_number(substr(s.holds_packed, instr(s.holds_packed, ':') + 1)) > 0 then 'NEEDS REAPPROVAL'
          when s.dist_flag = 'X' then 'NEVER APPROVED'
          when nvl(s.force_revalidation_flag, 'N') = 'Y' and s.dist_flag in ('N', 'T', 'A') then 'NEEDS REAPPROVAL'
          when s.dist_flag = 'N' then 'NEEDS REAPPROVAL'
          when s.dist_flag = 'Z' then 'NEVER APPROVED'
          when s.encumbrance_flag = 'Y' then
            case
              when s.dist_flag = 'T' then 'NEEDS REAPPROVAL'
              when s.dist_flag = 'A' and to_number(substr(s.holds_packed, 1, instr(s.holds_packed, ':') - 1)) = 0 then 'APPROVED'
              when s.dist_flag = 'A' then 'NEEDS REAPPROVAL'
              else 'NEVER APPROVED'
            end
          else
            case
              when s.dist_flag in ('A', 'T') and to_number(substr(s.holds_packed, 1, instr(s.holds_packed, ':') - 1)) = 0 then 'APPROVED'
              when s.dist_flag in ('A', 'T') then 'NEEDS REAPPROVAL'
              else 'NEVER APPROVED'
            end
        end base_st,
        case
          when :b_pay_only_when_due = 'Y' and nvl(s.always_take_disc_flag, 'N') = 'N' then 0
          when nvl(s.gross_amount, 0) = 0 then 0
          else
            (case
               when s.always_take_disc_flag = 'Y' then nvl(s.discount_amount_available, 0)
               when :b_payment_date <= nvl(s.discount_date,        date '1900-01-01') then nvl(s.discount_amount_available, 0)
               when :b_payment_date <= nvl(s.second_discount_date, date '1900-01-01') then nvl(s.second_disc_amt_available, 0)
               when :b_payment_date <= nvl(s.third_discount_date,  date '1900-01-01') then nvl(s.third_disc_amt_available,  0)
               else 0
             end) * (s.amount_remaining / s.gross_amount)
        end discount_taken_est
      from (
        select /*+ QB_NAME(src) DRIVING_SITE(apsa) */
          apsa.due_date,
          hp.party_name trading_partner,
          aia.invoice_num,
          aia.invoice_date,
          aia.payment_currency_code payment_currency,
          aia.pay_group_lookup_code pay_group,
          aia.wfapproval_status,
          aia.invoice_type_lookup_code,
          aia.validation_request_id,
          aia.force_revalidation_flag,
          aia.description,
          apsa.future_pay_due_date,
          apsa.gross_amount,
          apsa.amount_remaining,
          apsa.hold_flag,
          coalesce(ipmt.payment_method_name, flv_pm.meaning, apsa.payment_method_code) payment_method_lookup_code,
          apsa.payment_method_code,
          apsa.payment_priority,
          apsa.payment_num,
          apsa.checkrun_id,
          apsa.discount_date,
          apsa.second_discount_date,
          apsa.third_discount_date,
          apsa.discount_amount_available,
          apsa.second_disc_amt_available,
          apsa.third_disc_amt_available,
          apsa.discount_amount_remaining,
          apsa.inv_curr_gross_amount,
          aia.exchange_rate,
          aia.payment_cross_rate,
          aspa.base_currency_code,
          fc_base.minimum_accountable_unit base_min_unit,
          fc_base.precision base_precision,
          fc_inv.derive_type inv_derive_type,
          aia.invoice_currency_code,
          gl.ledger_id,
          gl.name ledger,
          hou.organization_id org_id,
          trim(hou.name) operating_unit,
          aia.invoice_id,
          aps.segment1 supplier_number,
          aps.vendor_name supplier_name,
          assa.vendor_site_code supplier_site,
          assa.always_take_disc_flag,
          nvl(fsp.purch_encumbrance_flag, 'N') encumbrance_flag,
          (
            select to_char(count(*)) || ':' ||
                   to_char(count(case when aha.hold_lookup_code in ('DIST VARIANCE', 'LINE VARIANCE') then 1 end))
            from apps.ap_holds_all@ADG aha
            where aha.invoice_id = aia.invoice_id
              and aha.release_lookup_code is null
          ) holds_packed,
          (
            select
              case
                when count(*) = 0 then 'X'
                when count(case when aid.match_status_flag = 'N' then 1 end) > 0 then 'N'
                when count(case when aid.match_status_flag is null then 1 end) > 0
                 and count(case when aid.match_status_flag in ('A', 'T') then 1 end) > 0 then 'N'
                when count(case when aid.match_status_flag is null then 1 end) > 0 then 'Z'
                when count(case when aid.match_status_flag = 'T' then 1 end) > 0 then 'T'
                when count(case when aid.match_status_flag = 'A' then 1 end) > 0 then 'A'
                else 'X'
              end
            from apps.ap_invoice_distributions_all@ADG aid
            where aid.invoice_id = aia.invoice_id
          ) dist_flag,
          (
            select nvl(
                     case
                       when min(ps.payment_status_flag) = max(ps.payment_status_flag)
                       then min(ps.payment_status_flag)
                       else 'P'
                     end,
                     'N'
                   ) || '|' ||
                   case when count(ps.checkrun_id) > 0 then 'Y' else 'N' end
            from apps.ap_payment_schedules_all@ADG ps
            where ps.invoice_id = aia.invoice_id
          ) ps_packed
        from apps.gl_ledgers@ADG gl,
             apps.hr_operating_units@ADG hou,
             apps.ap_system_parameters_all@ADG aspa,
             apps.financials_system_params_all@ADG fsp,
             apps.ap_payment_schedules_all@ADG apsa,
             apps.ap_invoices_all@ADG aia,
             apps.fnd_currencies@ADG fc_inv,
             apps.fnd_currencies@ADG fc_base,
             apps.hz_parties@ADG hp,
             apps.ap_suppliers@ADG aps,
             apps.ap_supplier_sites_all@ADG assa,
             apps.iby_payment_methods_tl@ADG ipmt,
             apps.fnd_lookup_values@ADG flv_pm
        where apsa.payment_status_flag in ('N', 'P')
          and aia.payment_status_flag in ('N', 'P')
          and aia.cancelled_date is null
          and nvl(apsa.hold_flag, 'N') = 'N'
          and nvl(assa.hold_all_payments_flag, 'N') = 'N'
          and gl.ledger_id = hou.set_of_books_id
          and hou.set_of_books_id = aspa.set_of_books_id
          and hou.organization_id = aspa.org_id
          and hou.set_of_books_id = fsp.set_of_books_id(+)
          and hou.organization_id = fsp.org_id(+)
          and hou.organization_id = apsa.org_id
          and apsa.invoice_id = aia.invoice_id
          and apsa.org_id = aia.org_id
          and aia.invoice_currency_code = fc_inv.currency_code
          and aspa.base_currency_code = fc_base.currency_code
          and aia.party_id = hp.party_id
          and aia.vendor_id = aps.vendor_id(+)
          and aia.vendor_id = assa.vendor_id(+)
          and aia.vendor_site_id = assa.vendor_site_id(+)
          and apsa.payment_method_code = ipmt.payment_method_code(+)
          and ipmt.language(+) = 'US'
          and flv_pm.lookup_type(+) = 'PAYMENT METHOD'
          and flv_pm.lookup_code(+) = apsa.payment_method_lookup_code
          and flv_pm.view_application_id(+) = 200
          and flv_pm.language(+) = 'US'
          and flv_pm.security_group_id(+) = 0
          --DYNAMIC_WHERE--
      ) s
    ) a
  ) b
  where 1 = 1
  --DYNAMIC_STATUS_WHERE--
  order by
    b.operating_unit,
    b.invoice_currency_code,
    b.due_date,
    b.trading_partner,
    b.invoice_num
) q~';

        l_sql := REPLACE(l_sql, '--DYNAMIC_WHERE--', l_where);
        l_sql := REPLACE(l_sql, '--DYNAMIC_STATUS_WHERE--', l_status_where);
        l_sql := REPLACE(l_sql, '@ADG', '@' || l_db_link);

        l_cur := DBMS_SQL.OPEN_CURSOR;
        DBMS_SQL.PARSE(l_cur, l_sql, DBMS_SQL.NATIVE);

        -- Always-bound parameters
        DBMS_SQL.BIND_VARIABLE(l_cur, ':b_payment_date',      l_payment_date);
        DBMS_SQL.BIND_VARIABLE(l_cur, ':b_pay_only_when_due', l_pay_only_when_due);

        -- Conditionally bound filter parameters
        IF p_ledger_id IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_ledger_id', p_ledger_id);
        END IF;

        IF p_org_id IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_org_id', p_org_id);
        END IF;

        IF p_due_date_from IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_due_date_from', TRUNC(p_due_date_from));
        END IF;

        IF p_due_date_to IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_due_date_to', TRUNC(p_due_date_to) + 1);
        END IF;

        IF l_supplier_name IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_supplier_name', '%' || UPPER(l_supplier_name) || '%');
        END IF;

        IF l_supplier_number IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_supplier_number', l_supplier_number);
        END IF;

        IF l_pay_group IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_pay_group', l_pay_group);
        END IF;

        IF l_payment_currency IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_payment_currency', l_payment_currency);
        END IF;

        IF p_priority_from IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_priority_from', p_priority_from);
        END IF;

        IF p_priority_to IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_priority_to', p_priority_to);
        END IF;

        l_dummy := DBMS_SQL.EXECUTE(l_cur);
        l_rc    := DBMS_SQL.TO_REFCURSOR(l_cur);
        l_cur   := NULL;
        l_open  := TRUE;

        LOOP
            FETCH l_rc BULK COLLECT INTO l_rows LIMIT c_fetch_limit;
            EXIT WHEN l_rows.COUNT = 0;

            FOR i IN 1 .. l_rows.COUNT LOOP
                PIPE ROW(l_rows(i));
            END LOOP;
        END LOOP;

        CLOSE l_rc;
        l_open := FALSE;
        RETURN;
    EXCEPTION
        WHEN NO_DATA_NEEDED THEN
            IF l_open THEN
                CLOSE l_rc;
            ELSIF l_cur IS NOT NULL AND DBMS_SQL.IS_OPEN(l_cur) THEN
                DBMS_SQL.CLOSE_CURSOR(l_cur);
            END IF;
            RETURN;
        WHEN OTHERS THEN
            IF l_open THEN
                CLOSE l_rc;
            ELSIF l_cur IS NOT NULL AND DBMS_SQL.IS_OPEN(l_cur) THEN
                DBMS_SQL.CLOSE_CURSOR(l_cur);
            END IF;
            RAISE;
    END get_cash_requirements;

END xxme_ap_cash_req_pkg;
/

SHOW ERRORS PACKAGE BODY xxme_ap_cash_req_pkg;

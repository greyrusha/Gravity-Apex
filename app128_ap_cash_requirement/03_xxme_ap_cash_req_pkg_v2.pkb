-- =============================================================================
-- Script:  03_xxme_ap_cash_req_pkg_v2.pkb
-- Target:  APEXQ_AWS (schema GL_ACCOUNTS, Oracle AI Database 26ai, App 128)
-- Purpose: Package body for XXME_AP_CASH_REQ_PKG v2 (one row per invoice).
--          Replaces 03_xxme_ap_cash_req_pkg.pkb (v1 was never deployed).
--
-- What changed vs v1 (review of 2026-12-08):
--   - Grain: one row per invoice (Terex "Cash Requirement Reports all
--     Entities"). Installments are aggregated inside the remote block, so an
--     invoice shows if ANY open installment is due through the pay-through
--     date (Terex used MAX(due_date) and dropped such invoices).
--   - Pay-through date with no lower bound by default, so overdue items show.
--   - Terex columns added: location (ATTRIBUTE7, global DFF segment), voucher
--     number (VOUCHER_NUM and DOC_SEQUENCE_VALUE), invoice type, gross invoice
--     amount, functional amount, payment term, Validated Yes/No.
--   - NO_MERGE on the remote block. Without it the outer CASE expressions
--     re-ran the correlated subqueries per reference: 30 s -> 10 s on
--     ledger 10001 in v1 testing.
--   - Validation-request lookup moved inside the remote block.
--   - Dropped: per-row payment-schedule status subquery (AIA.PAYMENT_STATUS_FLAG
--     already has it), dead FND_LOOKUP_VALUES join on the always-NULL
--     PAYMENT_METHOD_LOOKUP_CODE, AP_SYSTEM_PARAMETERS_ALL join, inner ORDER BY.
--   - Payment method read from AIA.PAYMENT_METHOD_CODE (filled on all R12
--     invoices; AIA.PAYMENT_METHOD_LOOKUP_CODE used by Terex is mostly NULL).
--
-- Rules: apps.<obj>@ADG on every remote object, comma joins with (+),
--        DRIVING_SITE(apsa) on the remote block, no WITH/MATERIALIZE,
--        only active predicates appended, every value bound via DBMS_SQL.
-- =============================================================================

SET DEFINE OFF;

CREATE OR REPLACE PACKAGE BODY xxme_ap_cash_req_pkg AS

    FUNCTION normalize_yn (
        p_value   IN VARCHAR2,
        p_default IN VARCHAR2,
        p_label   IN VARCHAR2
    ) RETURN VARCHAR2 IS
        l_val VARCHAR2(10) := UPPER(NVL(TRIM(REPLACE(p_value, '''')), p_default));
    BEGIN
        IF l_val NOT IN ('Y', 'N') THEN
            RAISE_APPLICATION_ERROR(-20010, p_label || ' must be ''Y'' or ''N''.');
        END IF;
        RETURN l_val;
    END normalize_yn;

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
    ) RETURN xxme_ap_cash_req_row_nt PIPELINED IS
        l_db_link             VARCHAR2(30)  := xxme_db_source_pkg.normalize_db_link(p_db_link);
        l_payment_date        DATE          := TRUNC(NVL(p_payment_date, SYSDATE));
        l_pay_only_when_due   VARCHAR2(1)   := normalize_yn(p_pay_only_when_due,   'N', 'p_pay_only_when_due');
        l_include_unvalidated VARCHAR2(1)   := normalize_yn(p_include_unvalidated, 'Y', 'p_include_unvalidated');
        l_include_unapproved  VARCHAR2(1)   := normalize_yn(p_include_unapproved,  'Y', 'p_include_unapproved');
        l_exclude_selected    VARCHAR2(1)   := normalize_yn(p_exclude_selected,    'N', 'p_exclude_selected');

        l_supplier_name       VARCHAR2(360) := UPPER(TRIM(REPLACE(p_supplier_name, '''')));
        l_supplier_number     VARCHAR2(60)  := TRIM(REPLACE(p_supplier_number, ''''));
        l_pay_group           VARCHAR2(60)  := TRIM(REPLACE(p_pay_group, ''''));
        l_payment_currency    VARCHAR2(15)  := UPPER(TRIM(REPLACE(p_payment_currency, '''')));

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
        IF p_due_date_from IS NOT NULL
           AND p_pay_through_date IS NOT NULL
           AND TRUNC(p_due_date_from) > TRUNC(p_pay_through_date)
        THEN
            RETURN;
        END IF;

        IF p_priority_from IS NOT NULL
           AND p_priority_to IS NOT NULL
           AND p_priority_from > p_priority_to
        THEN
            RETURN;
        END IF;

        -- Only active predicates are appended; every value is a bind.
        IF p_ledger_id IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and gl.ledger_id = :b_ledger_id';
        ELSE
            l_where := l_where || CHR(10) || '          and gl.ledger_id in (1003, 5001, 10001)';
        END IF;

        IF p_org_id IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and hou.organization_id = :b_org_id'
                               || CHR(10) || '          and apsa.org_id = :b_org_id';
        END IF;

        IF p_pay_through_date IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and apsa.due_date < :b_pay_through';
        END IF;

        IF p_due_date_from IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and apsa.due_date >= :b_due_date_from';
        END IF;

        IF l_supplier_name IS NOT NULL THEN
            l_where := l_where || CHR(10)
                    || '          and (upper(aps.vendor_name) like :b_supplier_name'
                    || ' or upper(hp.party_name) like :b_supplier_name)';
        END IF;

        IF l_supplier_number IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and aps.segment1 = :b_supplier_number';
        END IF;

        IF l_pay_group IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and aia.pay_group_lookup_code = :b_pay_group';
        END IF;

        IF l_payment_currency IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and aia.payment_currency_code = :b_payment_currency';
        END IF;

        IF p_priority_from IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and nvl(apsa.payment_priority, 99) >= :b_priority_from';
        END IF;

        IF p_priority_to IS NOT NULL THEN
            l_where := l_where || CHR(10) || '          and nvl(apsa.payment_priority, 99) <= :b_priority_to';
        END IF;

        IF l_include_unapproved = 'N' THEN
            l_where := l_where || CHR(10)
                    || '          and aia.wfapproval_status in (''NOT REQUIRED'', ''WFAPPROVED'', ''MANUALLY APPROVED'')';
        END IF;

        IF l_exclude_selected = 'Y' THEN
            l_where := l_where || CHR(10) || '          and apsa.checkrun_id is null';
        END IF;

        IF l_include_unvalidated = 'N' THEN
            l_status_where := CHR(10) || '  and a.raw_invoice_status = ''APPROVED''';
        END IF;

        l_sql := q'~
select xxme_ap_cash_req_row_ot(
         q.ledger_id, q.ledger, q.org_id, q.operating_unit,
         q.location, q.supplier_number, q.supplier_name, q.voucher_num, q.doc_sequence_value,
         q.invoice_type, q.invoice_num, q.invoice_date, q.due_date,
         q.invoice_currency_code, q.functional_currency, q.invoice_amount, q.functional_amount,
         q.description, q.pay_group, q.payment_method, q.payment_term, q.validated,
         q.last_due_date, q.installments_due, q.days_to_due, q.payment_currency,
         q.amount_remaining_due, q.discount_est, q.cash_required, q.cash_required_func,
         q.amount_remaining_total, q.exchange_rate, q.payment_cross_rate, q.missing_rate_flag,
         q.invoice_status, q.raw_invoice_status, q.approved, q.payment_status, q.holds_count,
         q.selected_for_payment, q.payment_priority,
         q.trading_partner, q.supplier_site, q.payment_method_code, q.invoice_id, q.refresh_timestamp
       )
from (
  select /*+ NO_MERGE */
    a.ledger_id,
    a.ledger,
    a.org_id,
    a.operating_unit,
    a.location,
    a.supplier_number,
    a.supplier_name,
    a.voucher_num,
    a.doc_sequence_value,
    a.invoice_type,
    a.invoice_num,
    a.invoice_date,
    a.due_date,
    a.invoice_currency_code,
    a.functional_currency,
    a.invoice_amount,
    case when a.invoice_currency_code = a.functional_currency then a.invoice_amount else a.base_amount end functional_amount,
    a.description,
    a.pay_group,
    coalesce(a.payment_method_name, a.payment_method_code) payment_method,
    a.payment_term,
    -- Terex "Validated": no unreleased holds, distributions exist and are all
    -- validated (A/T; only A when purchasing encumbrance is on).
    case
      when a.holds_cnt = 0
       and (a.dist_flag = 'A' or (a.dist_flag = 'T' and a.encumbrance_flag = 'N'))
      then 'Yes' else 'No'
    end validated,
    a.last_due_date,
    a.installments_due,
    trunc(a.due_date) - trunc(sysdate) days_to_due,
    a.payment_currency,
    a.amount_remaining_due,
    round(a.discount_est, nvl(a.base_precision, 2)) discount_est,
    a.amount_remaining_due - a.discount_est cash_required,
    case
      when a.base_min_unit is null then
        round((a.amount_remaining_due - a.discount_est)
              * nvl(a.exchange_rate, 1) / nvl(nullif(a.payment_cross_rate, 0), 1),
              nvl(a.base_precision, 2))
      else
        round((a.amount_remaining_due - a.discount_est)
              * nvl(a.exchange_rate, 1) / nvl(nullif(a.payment_cross_rate, 0), 1)
              / a.base_min_unit) * a.base_min_unit
    end cash_required_func,
    a.amount_remaining_total,
    a.exchange_rate,
    a.payment_cross_rate,
    case
      when a.invoice_currency_code <> a.functional_currency
       and nvl(a.inv_derive_type, 'X') not in ('EURO', 'EMU')
       and a.exchange_rate is null
      then 'Y' else 'N'
    end missing_rate_flag,
    case
      when a.vreq_type = 'I' then 'Selected for Approval Initiation'
      when a.vreq_type = 'V' then 'Selected for Validation'
      when a.raw_invoice_status in ('APPROVED', 'UNPAID') and a.checkrun_cnt > 0 then 'Selected for Payment'
      when a.raw_invoice_status = 'APPROVED'         then 'Validated'
      when a.raw_invoice_status = 'NEEDS REAPPROVAL' then 'Needs Revalidation'
      when a.raw_invoice_status = 'NEVER APPROVED'   then 'Never Validated'
      when a.raw_invoice_status = 'UNAPPROVED'       then 'Unvalidated'
      when a.raw_invoice_status = 'UNPAID'           then 'Unpaid'
      else a.raw_invoice_status
    end invoice_status,
    a.raw_invoice_status,
    case
      when a.wfapproval_status in ('MANUALLY APPROVED', 'NOT REQUIRED', 'WFAPPROVED') then 'Yes'
      else 'No'
    end approved,
    case a.payment_status_flag when 'P' then 'Partially Paid' else 'Not Paid' end payment_status,
    nullif(a.holds_cnt, 0) holds_count,
    case when a.checkrun_cnt > 0 then 'Y' else 'N' end selected_for_payment,
    a.payment_priority,
    a.trading_partner,
    a.supplier_site,
    a.payment_method_code,
    a.invoice_id,
    sysdate refresh_timestamp
  from (
    select
      s.*,
      case
        when s.invoice_type = 'PREPAYMENT' and s.base_st = 'APPROVED'       then 'UNPAID'
        when s.invoice_type = 'PREPAYMENT' and s.base_st = 'NEVER APPROVED' then 'UNAPPROVED'
        else s.base_st
      end raw_invoice_status
    from (
      select
        r.*,
        case
          when r.dist_var_cnt > 0 then 'NEEDS REAPPROVAL'
          when r.dist_flag = 'X' then 'NEVER APPROVED'
          when nvl(r.force_revalidation_flag, 'N') = 'Y' and r.dist_flag in ('N', 'T', 'A') then 'NEEDS REAPPROVAL'
          when r.dist_flag = 'N' then 'NEEDS REAPPROVAL'
          when r.dist_flag = 'Z' then 'NEVER APPROVED'
          when r.encumbrance_flag = 'Y' then
            case
              when r.dist_flag = 'T' then 'NEEDS REAPPROVAL'
              when r.dist_flag = 'A' and r.holds_cnt = 0 then 'APPROVED'
              when r.dist_flag = 'A' then 'NEEDS REAPPROVAL'
              else 'NEVER APPROVED'
            end
          else
            case
              when r.dist_flag in ('A', 'T') and r.holds_cnt = 0 then 'APPROVED'
              when r.dist_flag in ('A', 'T') then 'NEEDS REAPPROVAL'
              else 'NEVER APPROVED'
            end
        end base_st
      from (
        select
          src.*,
          to_number(substr(src.holds_packed, 1, instr(src.holds_packed, ':') - 1)) holds_cnt,
          to_number(substr(src.holds_packed, instr(src.holds_packed, ':') + 1))    dist_var_cnt
        from (
          select /*+ QB_NAME(src) NO_MERGE DRIVING_SITE(apsa) */
            gl.ledger_id,
            gl.name ledger,
            gl.currency_code functional_currency,
            hou.organization_id org_id,
            trim(hou.name) operating_unit,
            aia.attribute7 location,
            aps.segment1 supplier_number,
            aps.vendor_name supplier_name,
            aia.voucher_num,
            aia.doc_sequence_value,
            aia.invoice_type_lookup_code invoice_type,
            aia.invoice_num,
            aia.invoice_date,
            aia.invoice_currency_code,
            aia.invoice_amount,
            aia.base_amount,
            aia.description,
            aia.pay_group_lookup_code pay_group,
            ipmt.payment_method_name,
            aia.payment_method_code,
            apt.name payment_term,
            aia.payment_currency_code payment_currency,
            aia.exchange_rate,
            aia.payment_cross_rate,
            aia.wfapproval_status,
            aia.payment_status_flag,
            aia.force_revalidation_flag,
            fc_inv.derive_type inv_derive_type,
            fc_base.minimum_accountable_unit base_min_unit,
            fc_base.precision base_precision,
            hp.party_name trading_partner,
            assa.vendor_site_code supplier_site,
            aia.invoice_id,
            nvl(fsp.purch_encumbrance_flag, 'N') encumbrance_flag,
            min(apsa.due_date) due_date,
            max(apsa.due_date) last_due_date,
            count(*) installments_due,
            sum(apsa.amount_remaining) amount_remaining_due,
            sum(
              case
                when :b_pay_only_when_due = 'Y' and nvl(assa.always_take_disc_flag, 'N') = 'N' then 0
                when nvl(apsa.gross_amount, 0) = 0 then 0
                else
                  (case
                     when assa.always_take_disc_flag = 'Y' then nvl(apsa.discount_amount_available, 0)
                     when :b_payment_date <= nvl(apsa.discount_date,        date '1900-01-01') then nvl(apsa.discount_amount_available, 0)
                     when :b_payment_date <= nvl(apsa.second_discount_date, date '1900-01-01') then nvl(apsa.second_disc_amt_available, 0)
                     when :b_payment_date <= nvl(apsa.third_discount_date,  date '1900-01-01') then nvl(apsa.third_disc_amt_available,  0)
                     else 0
                   end) * apsa.amount_remaining / apsa.gross_amount
              end
            ) discount_est,
            count(apsa.checkrun_id) checkrun_cnt,
            min(apsa.payment_priority) payment_priority,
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
              select sum(ps2.amount_remaining)
              from apps.ap_payment_schedules_all@ADG ps2
              where ps2.invoice_id = aia.invoice_id
                and ps2.payment_status_flag in ('N', 'P')
            ) amount_remaining_total,
            case
              -- Purged request: still 'Selected for Validation' (same as v1)
              when aia.validation_request_id is not null then nvl((
                select max(case when fcp.concurrent_program_name = 'APXIAWRE' then 'I' else 'V' end)
                from apps.fnd_concurrent_requests@ADG fcr,
                     apps.fnd_concurrent_programs@ADG fcp
                where fcr.request_id = aia.validation_request_id
                  and fcr.program_application_id = fcp.application_id(+)
                  and fcr.concurrent_program_id = fcp.concurrent_program_id(+)
              ), 'V')
            end vreq_type
          from apps.gl_ledgers@ADG gl,
               apps.hr_operating_units@ADG hou,
               apps.financials_system_params_all@ADG fsp,
               apps.ap_payment_schedules_all@ADG apsa,
               apps.ap_invoices_all@ADG aia,
               apps.fnd_currencies@ADG fc_inv,
               apps.fnd_currencies@ADG fc_base,
               apps.hz_parties@ADG hp,
               apps.ap_suppliers@ADG aps,
               apps.ap_supplier_sites_all@ADG assa,
               apps.ap_terms_tl@ADG apt,
               apps.iby_payment_methods_tl@ADG ipmt
          where apsa.payment_status_flag in ('N', 'P')
            and nvl(apsa.hold_flag, 'N') = 'N'
            and apsa.amount_remaining <> 0
            and aia.payment_status_flag in ('N', 'P')
            and aia.cancelled_date is null
            and aia.invoice_amount <> 0
            and nvl(assa.hold_all_payments_flag, 'N') = 'N'
            and gl.ledger_id = hou.set_of_books_id
            and hou.organization_id = fsp.org_id(+)
            and hou.organization_id = apsa.org_id
            and apsa.invoice_id = aia.invoice_id
            and aia.invoice_currency_code = fc_inv.currency_code
            and gl.currency_code = fc_base.currency_code
            and aia.party_id = hp.party_id
            and aia.vendor_id = aps.vendor_id(+)
            and aia.vendor_site_id = assa.vendor_site_id(+)
            and aia.terms_id = apt.term_id(+)
            and apt.language(+) = 'US'
            and aia.payment_method_code = ipmt.payment_method_code(+)
            and ipmt.language(+) = 'US'
            --DYNAMIC_WHERE--
          group by
            gl.ledger_id, gl.name, gl.currency_code, hou.organization_id, hou.name,
            aia.attribute7, aps.segment1, aps.vendor_name, aia.voucher_num, aia.doc_sequence_value,
            aia.invoice_type_lookup_code, aia.invoice_num, aia.invoice_date, aia.invoice_currency_code,
            aia.invoice_amount, aia.base_amount, aia.description, aia.pay_group_lookup_code,
            ipmt.payment_method_name, aia.payment_method_code, apt.name, aia.payment_currency_code,
            aia.exchange_rate, aia.payment_cross_rate, aia.wfapproval_status, aia.payment_status_flag,
            aia.force_revalidation_flag, aia.validation_request_id, fc_inv.derive_type,
            fc_base.minimum_accountable_unit, fc_base.precision, hp.party_name, assa.vendor_site_code,
            aia.invoice_id, fsp.purch_encumbrance_flag
        ) src
      ) r
    ) s
  ) a
  where 1 = 1
  --DYNAMIC_STATUS_WHERE--
) q~';

        l_sql := REPLACE(l_sql, '--DYNAMIC_WHERE--', l_where);
        l_sql := REPLACE(l_sql, '--DYNAMIC_STATUS_WHERE--', l_status_where);
        l_sql := REPLACE(l_sql, '@ADG', '@' || l_db_link);

        l_cur := DBMS_SQL.OPEN_CURSOR;
        DBMS_SQL.PARSE(l_cur, l_sql, DBMS_SQL.NATIVE);

        DBMS_SQL.BIND_VARIABLE(l_cur, ':b_payment_date',      l_payment_date);
        DBMS_SQL.BIND_VARIABLE(l_cur, ':b_pay_only_when_due', l_pay_only_when_due);

        IF p_ledger_id IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_ledger_id', p_ledger_id);
        END IF;
        IF p_org_id IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_org_id', p_org_id);
        END IF;
        IF p_pay_through_date IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_pay_through', TRUNC(p_pay_through_date) + 1);
        END IF;
        IF p_due_date_from IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_due_date_from', TRUNC(p_due_date_from));
        END IF;
        IF l_supplier_name IS NOT NULL THEN
            DBMS_SQL.BIND_VARIABLE(l_cur, ':b_supplier_name', '%' || l_supplier_name || '%');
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

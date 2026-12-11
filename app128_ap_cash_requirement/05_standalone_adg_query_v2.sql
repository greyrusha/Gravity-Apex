-- =============================================================================
-- Script:  05_standalone_adg_query_v2.sql
-- Target:  APEXQ_AWS (GL_ACCOUNTS) - Toad / SQL Developer, no package needed.
-- Purpose: AP cash requirement, ONE ROW PER INVOICE, GBS ledgers, over @ADG.
--          Same SQL as XXME_AP_CASH_REQ_PKG v2 (generated from
--          03_xxme_ap_cash_req_pkg_v2.pkb); discount uses payment date = today
--          and pay-only-when-due = N.
--
-- Binds (Toad F9). Leave NULL for the default:
--   :p_ledger_ids        any separator, e.g. 10001  or  1003,5001   (NULL = 1003,5001,10001)
--   :p_pay_through_date  YYYY-MM-DD, e.g. 2027-01-07  (Terex :PayThroughDate; NULL = no limit)
--   :p_due_date_from     YYYY-MM-DD, e.g. 2025-12-01  (oldest overdue to include; NULL = all)
--   :p_supplier_name     part of the supplier name, any case, e.g. hydraulic (NULL = all)
--
-- Tested live 2026-12-08: ledger 10001, pay-through today+30 -> 6,373 invoices,
-- same as the package SQL. Expect 25-90 s for all 3 ledgers depending on
-- ADG load; give a pay-through date and a due-date-from to keep it fast.
-- =============================================================================
select q.*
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
                when 'N' = 'Y' and nvl(assa.always_take_disc_flag, 'N') = 'N' then 0
                when nvl(apsa.gross_amount, 0) = 0 then 0
                else
                  (case
                     when assa.always_take_disc_flag = 'Y' then nvl(apsa.discount_amount_available, 0)
                     when trunc(sysdate) <= nvl(apsa.discount_date,        date '1900-01-01') then nvl(apsa.discount_amount_available, 0)
                     when trunc(sysdate) <= nvl(apsa.second_discount_date, date '1900-01-01') then nvl(apsa.second_disc_amt_available, 0)
                     when trunc(sysdate) <= nvl(apsa.third_discount_date,  date '1900-01-01') then nvl(apsa.third_disc_amt_available,  0)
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
            -- Binds (Toad F9). NULL = default.
            and gl.ledger_id in (
                  select to_number(regexp_substr(nvl(:p_ledger_ids, '1003,5001,10001'), '[0-9]+', 1, level))
                  from dual@ADG
                  connect by regexp_substr(nvl(:p_ledger_ids, '1003,5001,10001'), '[0-9]+', 1, level) is not null)
            and apsa.due_date <  nvl(to_date(trim(replace(:p_pay_through_date, '''')), 'YYYY-MM-DD'), date '9999-12-30') + 1
            and apsa.due_date >= nvl(to_date(trim(replace(:p_due_date_from,   '''')), 'YYYY-MM-DD'), date '1900-01-01')
            and upper(nvl(aps.vendor_name, ' ')) like '%' || upper(trim(replace(:p_supplier_name, ''''))) || '%'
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
) q
order by q.operating_unit, q.due_date, q.supplier_name, q.invoice_num

-- Report: Terex Customer Credit Status
-- DTRXI4 report_id: 605
-- Requested by Excel skills as: AR Customer Credit Snapshot
-- Match status: Possible equivalent - review

 select /*+ use_nl (hcsu hcas hca hp) */
account_number
/*  this uses sub processes from oe_credit_pub to get exposure components*/
, party_name
, party_number
 ,account_name 		      -- customer
, hcsu.location bill_to_site_location    -- replaces hcsu.site_use_id
, primary_flag		      -- site use
,ac.name collector
, hcpa.currency_code
,trx_credit_limit
,overall_credit_limit   -- profile amounts
,credit_checking Cr_Check_required
, credit_hold  						   -- profile for crdit checking
,(SELECT decode(COUNT (*),0,'','Cr Hold Exists')
           FROM oe_order_holds_all h, oe_hold_sources_all s, oe_order_headers_all ooh
          WHERE h.header_id = ooh.header_id
            AND h.hold_release_id IS NULL
            AND h.hold_source_id = s.hold_source_id
            AND s.hold_id = 1
            AND s.hold_entity_code = 'O'
            AND s.hold_entity_id = ooh.header_id                           -- JM
            AND s.released_flag = 'N'
            and invoice_to_org_id = hcsu.site_use_id) CrHoldsExists
,(SELECT ceil(max(sysdate-due_date)) days_overdue
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
		     AND amount_due_remaining > 0
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code
			 having max(sysdate-due_date) >0 ) max_ar_days
,(SELECT nvl(sum(amount_due_remaining),0)
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code) AR_Outstanding
,(SELECT nvl(sum(amount_due_remaining),0)
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
		     AND amount_due_remaining < 0
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code) credits_or_on_account
,(SELECT nvl(sum(amount_due_remaining),0)
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
		     AND amount_due_remaining > 0
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code) Invoices_or_Debits
,(SELECT SUM((NVL(ordered_quantity,0)
         		      *NVL(unit_selling_price,0)) + decode('Y','Y',NVL(tax_value,0), 0))
			FROM OE_ORDER_LINES_ALL L, OE_ORDER_HEADERS_all H
		   WHERE H.OPEN_FLAG = 'Y'
		     AND H.HEADER_ID = L.HEADER_ID
                   --AND      NVL(L.SCHEDULE_SHIP_DATE,NVL(L.REQUEST_DATE,H.REQUEST_DATE))
--		               <= l_shipping_horizon
			 AND NVL(L.INVOICED_QUANTITY,0) = 0
			 AND L.OPEN_FLAG ='Y'
			 AND L.LINE_CATEGORY_CODE ='ORDER'
			 AND H.BOOKED_FLAG = 'Y'
			 AND H.INVOICE_TO_ORG_ID = hcsu.site_use_id
			 AND H.TRANSACTIONAL_CURR_CODE = hcpa.currency_code) uninvoiced_orders
,(SELECT SUM((NVL(ordered_quantity,0)
         		      *NVL(unit_selling_price,0)) + decode('Y','Y',NVL(tax_value,0), 0))
			FROM OE_ORDER_LINES_ALL L, OE_ORDER_HEADERS_all H
		   WHERE H.OPEN_FLAG = 'Y'
		     AND H.HEADER_ID = L.HEADER_ID
--AND      NVL(L.SCHEDULE_SHIP_DATE,NVL(L.REQUEST_DATE,H.REQUEST_DATE))
--		               <= l_shipping_horizon
			 AND NVL(L.INVOICED_QUANTITY,0) = 0
			 AND L.OPEN_FLAG ='Y'
			 AND L.LINE_CATEGORY_CODE ='RETURN'
			 AND H.BOOKED_FLAG = 'Y'
			 AND H.INVOICE_TO_ORG_ID = hcsu.site_use_id
			 AND H.TRANSACTIONAL_CURR_CODE = hcpa.currency_code) Open_RMAs
-- Oldest Unbilled shipdate
   		  ,(select trunc(sysdate)-trunc(min(schedule_ship_date))
		      from oe_order_lines_all l, oe_order_headers_all h
             where l.header_id = h.header_id
			   and nvl(invoiced_quantity,0) = 0
--			   and h.open_flag = 'Y'
			   AND L.LINE_CATEGORY_CODE ='ORDER'
			   and l.open_flag ='Y'
			   and h.booked_flag = 'Y'
			   AND H.INVOICE_TO_ORG_ID = hcsu.site_use_id
			   AND H.TRANSACTIONAL_CURR_CODE = hcpa.currency_code) SO_oldest_shipdate_unbilled
--
,(SELECT nvl(sum(amount_due_remaining),0)
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
		     AND amount_due_remaining > 0
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code
			 AND floor(sysdate-due_date) < 60
			)  AR_less_than_60
,(SELECT nvl(sum(amount_due_remaining),0)
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
		     AND amount_due_remaining > 0
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code
			 AND floor(sysdate-due_date) between 60 and 89
			)  AR_between_60_89
,(SELECT nvl(sum(amount_due_remaining),0)
		    FROM ar_payment_schedules_all
		   WHERE NVL (receipt_confirmed_flag, 'Y') = 'Y'
		     AND amount_due_remaining > 0
			 AND customer_site_use_id = hcsu.site_use_id
			 AND invoice_currency_code = hcpa.currency_code
			 AND floor(sysdate-due_date) > 89
			)  AR_over_90
-- Added At-risk receipts per INC0201227
 ,  (     SELECT NVL(SUM(CRH.AMOUNT),0)
         FROM   AR_CASH_RECEIPT_HISTORY CRH
                        ,      AR_CASH_RECEIPTS CR
         WHERE  CRH.CASH_RECEIPT_ID = CR.CASH_RECEIPT_ID
         AND    NVL(CR.CONFIRMED_FLAG,'Y') = 'Y'
         AND    CRH.CURRENT_RECORD_FLAG = 'Y'
         AND    CRH.STATUS <>
                           DECODE(CRH.FACTOR_FLAG,'Y',
                                  'RISK_ELIMINATED','CLEARED')
         AND    CRH.STATUS <> 'REVERSED'
         AND    CR.CURRENCY_CODE        = hcpa.currency_code
         AND    CR.CUSTOMER_SITE_USE_ID = hcsu.site_use_id
    )  uncleared_cash  -- at risk
, hcsu.status site_use_status
from     hz_parties hp
,hz_cust_acct_sites hcas
 ,hz_cust_accounts hca
 ,hz_cust_profile_amts hcpa
 ,hz_cust_site_uses hcsu
 ,hz_customer_profiles hcp
 ,ar_collectors ac
where 1=1
and hcsu.site_use_code = 'BILL_TO'
and hcsu.cust_acct_site_id = hcas.cust_acct_site_id
and   hcas.cust_account_id = hca.cust_account_id
and   hca.party_id = hp.party_id
and hcsu.site_use_id = hcpa.site_use_id (+)
and   hcsu.site_use_id = hcp.site_use_id (+)
and   hcp.collector_id = ac.collector_id (+)

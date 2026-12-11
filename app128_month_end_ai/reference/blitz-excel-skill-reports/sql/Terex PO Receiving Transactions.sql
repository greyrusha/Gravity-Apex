-- Report: Terex PO Receiving Transactions
-- DTRXI4 report_id: 466
-- Requested by Excel skills as: PO Receiving Transactions
-- Match status: Likely equivalent

select
tprt.purchase_order_type,
tprt.purchase_order_number,
tprt.purchase_order_release_number,
tprt.purchase_order_line_number,
tprt.purchase_order_shipment_number,
tprt.item_number,
tprt.item_description,
tprt.destination_type,
tprt.transaction_type,
tprt.transaction_date,
tprt.transaction_quantity,
tprt.transaction_unit_of_measure,
tprt.actual_price,
tprt.functional_amount,
tprt.transactional_amount,
tprt.currency,
tprt.Functional_Currency, --Added for V1.1
tprt.currency_conversion_rate,
tprt.supplier_name,
tprt.receiver_name,
tprt.operating_unit_name,
tprt.destination_organization_code,
tprt.destination_subinventory
from
(/*
--------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Modification Log
-- Developer         Date              Version          Description
  ------------------------------------------------------------------------------------------------------------------------------------------------------------
   Francis Joice    14/11/2017           1.0               Modified-R12UPG-Discoverer Reports  Replaced to po_vendors to ap_suppliers
   Sunil Sahoo      03/12/2026           1.1               Removal Of OU and Currency Code HardCodings
---------------------------------------------------------------------------------------------------------------------------------------------------------------
*/
select /*+ use_nl (ph sh sl) index (PO_HEADERS_U1) */
                  --DISTINCT
                  DECODE (ph.type_lookup_code,
                  'BLANKET', 'Blanket',
                  'BUYER AUCTION', 'Buyer Auction',
                  'CONTRACT', 'Contract',
                  'OFFER TO BUY', 'Offer to Buy',
                  'PLANNED', 'Planned',
                  'REQUISITION', 'Requisition',
                  'SCHEDULED', 'Scheduled',
                  'SOURCING RFI', 'Sourcing RFI',
                  'SOURCING RFQ', 'Sourcing RFQ',
                  'STANDARD', 'Standard',
                  NULL
                 ) Purchase_Order_Type
      ,ph.segment1 Purchase_Order_Number
      ,pr.release_num Purchase_Order_Release_Number
      ,pl.line_num Purchase_Order_Line_Number
      ,ps.shipment_num Purchase_Order_Shipment_Number
      ,(select segment1 from mtl_system_items msi where pl.item_id = msi.inventory_item_id and msi.organization_id = 129) Item_Number
      ,pl.item_description Item_Description
      ,DECODE (rt.destination_type_code,
                           'EXPENSE', 'Expense',
                           'INVENTORY', 'Inventory',
                           'MULTIPLE', 'Multiple',
                           'RECEIVING', 'Receiving',
                           'SHOP FLOOR', 'Shop Floor',
                           NULL
                          ) Destination_Type
      ,DECODE (rt.transaction_type,
                           'ACCEPT', 'Accept',
                           'CANCEL', 'Cancel',
                           'CORRECT', 'Correct',
                           'DELIVER', 'Deliver',
                           'MATCH', 'Match',
                           'RECEIVE', 'Receive',
                           'REJECT', 'Reject',
                           'RETURN TO CUSTOMER', 'Return to Customer',
                           'RETURN TO RECEIVING', 'Return to Receiving',
                           'RETURN TO VENDOR', 'Return to Supplier',
                           'SHIP', 'Ship',
                           'TRANSFER', 'Transfer',
                           'UNORDERED', 'Unordered receipt',
                           NULL
                          ) Transaction_Type
      ,trunc(rt.transaction_date) Transaction_Date
      ,rt.quantity Transaction_Quantity
      ,pu.description Transaction_Unit_Of_Measure
      ,ps.price_override Actual_Price
	  --,decode(rt.currency_code,'EUR', ps.price_override*rt.quantity,round((ps.price_override*rt.currency_conversion_rate)*rt.quantity,2)) Functional_Amount --V1.1 Commented
	  ,decode(rt.currency_code,gl.currency_code, ps.price_override*rt.quantity,round((ps.price_override*rt.currency_conversion_rate)*rt.quantity,2)) Functional_Amount --V1.1 added
      --,decode(rt.currency_code,'EUR', null, ps.price_override*rt.quantity) Transactional_Amount --V1.1 Commented
	  ,ps.price_override*rt.quantity Transactional_Amount --V1.1 added
      ,rt.currency_code Currency
	  ,gl.currency_code Functional_Currency --V1.1 Added
      ,rt.currency_conversion_rate Currency_Conversion_Rate
      ,ve.vendor_name Supplier_Name
      ,dpr.full_name Receiver_Name
      ,op.NAME Operating_Unit_Name
      ,tc.organization_code Destination_Organization_Code
      ,sl.to_subinventory Destination_Subinventory
FROM   rcv_shipment_lines sl,
       rcv_shipment_headers sh,
      ----- po_vendors ve,                             ----Commented by Francis  for R12UPG-Discoverer Reports
	   ap_suppliers ve,      ---Added by Francis for R12UPG-Discoverer Reports
       mtl_categories ct,
       mtl_system_items si,
       mtl_item_revisions ir,
      -- hr_all_organization_units op,
	   hr_operating_units op, --V1.1 Modified
       po_headers_all ph,
       po_releases_all pr,
       po_lines_all pl,
       po_line_locations_all ps,
       po_distributions_all pd,
       po_requisition_headers_all rh,
       po_requisition_lines_all rl,
       po_req_distributions_all rd,
       rcv_routing_headers rr,
       mtl_parameters fc,
       hr_all_organization_units fn,
       mtl_parameters tc,
       hr_all_organization_units tn,
       mtl_secondary_inventories su,
       hr_locations DO,
       per_people_f dp,
       hr_locations so,
       gl_code_combinations cc,
       gl_code_combinations rc,
       mtl_units_of_measure um,
       mtl_units_of_measure pu,
       mtl_transaction_reasons re,
       rcv_transactions rt,
       per_people_f dpr,
	   gl_ledgers gl  --V1.1 Added
WHERE  sl.shipment_header_id = sh.shipment_header_id(+)
AND    sh.vendor_id = ve.vendor_id(+)
AND    sl.category_id = ct.category_id(+)
      AND sl.item_id = si.inventory_item_id(+)
      AND sl.from_organization_id = si.organization_id(+)
      AND sl.item_revision = ir.revision(+)
      AND sl.item_id = ir.inventory_item_id(+)
      AND sl.from_organization_id = ir.organization_id(+)
      AND sl.po_header_id = ph.po_header_id(+)
      AND ph.org_id = op.organization_id(+)
	  and op.set_of_books_id = gl.ledger_id(+)  --V1.1 Added
      AND sl.po_release_id = pr.po_release_id(+)
      AND sl.po_line_id = pl.po_line_id(+)
      AND sl.po_line_location_id = ps.line_location_id(+)
      AND sl.po_distribution_id = pd.po_distribution_id(+)
      AND sl.requisition_line_id = rl.requisition_line_id(+)
      AND rl.requisition_header_id = rh.requisition_header_id(+)
      AND sl.req_distribution_id = rd.distribution_id(+)
      AND sl.routing_header_id = rr.routing_header_id(+)
      AND sl.from_organization_id = fc.organization_id(+)
      AND sl.from_organization_id = fn.organization_id(+)
      AND sl.to_organization_id = tc.organization_id(+)
      AND sl.to_organization_id = tn.organization_id(+)
      AND sl.to_subinventory = su.secondary_inventory_name(+)
      AND sl.to_organization_id = su.organization_id(+)
      AND sl.deliver_to_location_id = DO.location_id(+)
      AND sl.deliver_to_person_id = dp.person_id(+)
      AND sl.ship_to_location_id = so.location_id(+)
      AND dp.effective_start_date(+) <= TRUNC (SYSDATE)
      AND dp.effective_end_date(+) >= TRUNC (SYSDATE)
      AND sl.charge_account_id = cc.code_combination_id(+)
      AND sl.transportation_account_id = rc.code_combination_id(+)
      AND sl.unit_of_measure = um.unit_of_measure(+)
      AND sl.primary_unit_of_measure = pu.unit_of_measure(+)
      AND sl.reason_id = re.reason_id(+)
      AND sl.shipment_header_id = rt.shipment_header_id
      AND sl.shipment_line_id = rt.shipment_line_id
      AND rt.employee_id = dpr.person_id(+)
      and rt.transaction_type <> 'DELIVER'
      AND dpr.effective_start_date(+) <= TRUNC (SYSDATE)
      AND dpr.effective_end_date(+) >= TRUNC (SYSDATE)
      --AND  ph.org_id =11023 --Commented for INC1123108
      --AND  ph.org_id in (11023,29830) --Added for INC1123108
	  AND  ph.org_id =fnd_profile.value('ORG_ID') --V1.1 Modified
) tprt
where
2=2

-- Report: Terex Inventory Aging Analysis Report
-- DTRXI4 report_id: 554
-- Requested by Excel skills as: INV Physical inventory accuracy analysis
-- Match status: Possible equivalent - review

select
tir.organization,
tir.category_concat_segs category,
tir.item,
tir.description,
tir.model,
tir.item_type,
tir.item_status,
tir.uom,
tir.buyer,
tir.sub_inventory,
tir.locator,
tir.onhand_qty,
tir.item_cost,
tir.ext_cost,
tir.commodity_code,
tir.commodity_description,
tir.material_code,
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 0 AND 30
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 0-30 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 0 AND 30
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 0-30 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 31 AND 90
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME ) "Average For On Hand 31-90 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 31 AND 90
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 31-90 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 91 AND 180
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 91-180 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 91 AND 180
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 91-180 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 181 AND 360
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 181-360 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 181 AND 360
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 181-360 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 361 AND 540
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 361-540 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 361 AND 540
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 361-540 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 541 AND 720
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 541-720 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 541 AND 720
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 541-720 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 721 AND 900
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 721-900 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 721 AND 900
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 721-900 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 901 AND 1080
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand 901-1080 Days",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) BETWEEN 901 AND 1080
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The_On Hand Item Cost For 901-1080 Days",
(SELECT SUM (NVL(a.ONHAND_QUANTITY,0)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) >1080
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory group by a.SUBINVENTORY_NAME )"Average For On Hand >1080 Day",
(SELECT ((SUM(NVL(a.ONHAND_QUANTITY,0)))*(tir.item_cost)) from invfg_onhand_balances a
WHERE 1=1
AND NVL(a.locator,'X')=nvl(tir.locator,'X')
AND a.inventory_item_id=tir.inventory_item_id
AND (TRUNC((SYSDATE)-(a.DATE_RECEIVED))) >1080
AND a.ORGANIZATION_ID=tir.organization_id
and a.SUBINVENTORY_NAME=tir.sub_inventory
group by a.SUBINVENTORY_NAME) "Average Of The On Hand Item Cost For >1080 Days"
from
(-- Modification Log
-- Developer          Date               Version       Description
--------------------------------------------------------------------------------------------------------------------------------------------------------
--   Collins Samuel     07-SEP-2021        1.1           Added new column 'Model'
--------------------------------------------------------------------------------------------------------------------------------------------------------
SELECT  /*+ use_nl (ohb cic)*/
         odd.organization_name organization,
         odd.organization_id organization_id,
    --    odd.organization_name organization1,
        msi.inventory_item_id,
        mic.category_concat_segs,
        msi.segment1 item,
        msi.description,
        TREX_SKU_COMMON_OBJECTS_PK.get_sku_item_model(msi.inventory_item_id) model,    --- Added Model Column by Collins on 07-Sep-2021
        fcl.meaning item_type,
        msi.primary_unit_of_measure uom,
        pep.full_name buyer,
        cic.item_cost item_cost,
        ohb.subinventory_name sub_inventory,
       -- ohb.subinventory_name sub_inventory1,
        ohb.locator locator,
        sum(ohb.onhand_quantity) onhand_qty,
        sum(cic.item_cost * ohb.onhand_quantity) ext_cost,
        mic1.category_concat_segs commodity_code,
        gcc.segment1||'.'||gcc.segment2||'.'||gcc.segment3||'.'||gcc.segment4||'.'||gcc.segment5||'.'||gcc.segment6||'.'||gcc.segment7||'.'||gcc.segment8||'.'||gcc.segment9 Material_code,
   --     gcc.segment1||'.'||gcc.segment2||'.'||gcc.segment3||'.'||gcc.segment4||'.'||gcc.segment5||'.'||gcc.segment6||'.'||gcc.segment7||'.'||gcc.segment8||'.'||gcc.segment9 Material_code1,
        mcv.description commodity_description --Added Commodity Description for IM46512 by Gopichand T
        ,msi.inventory_item_status_code  Item_Status         --Added Inventory Item Status column for IM147890 by Narendar Jaligama
FROM    mtl_system_items_b msi
        ,org_organization_definitions odd
        ,fnd_common_lookups fcl
        ,per_people_x pep
        ,cst_cost_types cct
        ,cst_item_costs cic
        ,mtl_item_categories_v mic
        ,mtl_item_categories_v mic1
        ,mtl_categories_vl mcv
        ,invfg_onhand_balances ohb
        ,mtl_secondary_inventories msinv
        ,gl_code_combinations gcc
WHERE   1=1
AND     msi.organization_id = odd.organization_id
AND     fcl.lookup_code(+) = msi.item_type
AND     fcl.lookup_type(+) = 'ITEM_TYPE'
AND     pep.person_id(+) = msi.buyer_id
AND     cic.inventory_item_id = msi.inventory_item_id
AND     cic.organization_id = msi.organization_id
AND     cct.cost_type_id = cic.cost_type_id
AND     cct.cost_type = 'Frozen'
AND     mic.organization_id = msi.organization_id
AND     mic.inventory_item_id = msi.inventory_item_id
AND     mic.category_set_name = 'TEREX Product'
AND     mic1.organization_id = msi.organization_id
AND     mic1.inventory_item_id = msi.inventory_item_id
AND     mic1.category_set_name = 'TEREX PARTS'
AND     mic1.category_id = mcv.category_id
AND     ohb.organization_id = msi.organization_id
AND     ohb.inventory_item_id = msi.inventory_item_id
AND     ohb.subinventory_name = msinv.secondary_inventory_name
AND     ohb.organization_id = msinv.organization_id
AND     msinv.MATERIAL_ACCOUNT = gcc.code_combination_id
--AND    ohb.INVENTORY_ITEM_ID=415855 AND ohb.ORGANIZATION_ID=33310
--AND odd.organization_name='431-CN-MF-CHANGZHOU-PH1' and msi.segment1='823368GT'and msi.organization_id=35952 and ohb.locator='1-GS-02-02-02'
--and rownum=1
GROUP BY msi.segment1,
        odd.organization_id,
        msi.inventory_item_id,
        msi.description,
        fcl.meaning,
        pep.full_name,
        msi.primary_unit_of_measure,
        cic.item_cost,
        mic.category_concat_segs,
        mic1.category_concat_segs,
        ohb.subinventory_name,
        ohb.locator,
        odd.organization_name,
        gcc.segment1||'.'||gcc.segment2||'.'||gcc.segment3||'.'||gcc.segment4||'.'||gcc.segment5||'.'||gcc.segment6||'.'||gcc.segment7||'.'||gcc.segment8||'.'||gcc.segment9,
        mcv.description,
        msi.inventory_item_status_code,
        TREX_SKU_COMMON_OBJECTS_PK.get_sku_item_model(msi.inventory_item_id)
) tir
where
2=2

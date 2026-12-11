-- =============================================================================
-- Wave 5 perf, target inv_pending: READ-ONLY bench, baseline vs candidate.
-- Pages 61 (Inventory Pending Transactions) and 62 (Pending Transaction Details),
-- apps 115 / 128, schema GL_ACCOUNTS on APEXQ_AWS, EBS over @ADG.
--
-- Runs only SELECTs and one anonymous block that reads (no DML, no DDL, no
-- commit, no APEX collection calls). The candidate package is NOT needed:
-- section B3 embeds the body of XXME_INV_PENDING_DTL_V3_PKG_V2 as local
-- functions (generated from 04_inv_pending_xxme_inv_pending_dtl_v3_pkg_v2.sql,
-- between the BEGIN SHARED / END SHARED and BEGIN/END GET_DETAILS markers;
-- PIPE ROW is replaced by a nested-table append). After the package is
-- compiled you can also compare against it directly, for example:
--   select count(*) from table(xxme_inv_pending_dtl_v3_pkg_v2.get_details('NOV-2026',10923,'__TOTAL_ALL__','ADG'));
--
-- Run (Git Bash):
--   cd <dir> && export MSYS_NO_PATHCONV=1 && \
--   /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @04_inv_pending_bench.sql 2>&1 | grep -v '^WARNING'
-- Defines (edit below):
--   PERIOD   period for B1 and B3a, MON-YYYY            e.g. NOV-2026
--   LEDGERS  ledgers for B3a, any separator             e.g. 1003,5001,10001
--   ORDER    BC = baseline then candidate per case, CB = candidate first
--   SPOT     Y = also run the B3b spot cases
-- Run it twice (ORDER=BC, then ORDER=CB) to get a first and a warm figure for
-- both sides. Each case prints base_ms / cand_ms, rows, a 12-column ORA_HASH
-- checksum and an order checksum, then MATCH or MISMATCH.
-- Total run time on 2026-12-05: about 3 minutes for all three ledgers plus spot.
-- =============================================================================
set lines 250
set pages 100
set timing on
set feedback off
set verify off
set serveroutput on size unlimited
set sqlblanklines on
define PERIOD = NOV-2026
define LEDGERS = 1003,5001,10001
define ORDER = BC
define SPOT = Y

prompt == B0 open the DB link (logon is not counted in later timings)
select 'link warm-up' from dual@ADG;

prompt == B1 reference, NOT changed: Page 61 summary (XXME_INV_PENDING_PERIOD_PKG.get_summary), twice per resolution
select 'REQUIRED' res, count(*) n, sum(total_count) tot,
       sum(ora_hash(organization_id||'|'||unprocessed_material_count||'|'||uncosted_material_wsm_count||'|'||pending_wip_costing_count||'|'||pending_wsm_interface_count||'|'||pending_lcm_interface_count||'|'||unprocessed_shipping_count||'|'||pending_receiving_count||'|'||pending_material_count||'|'||pending_shop_floor_move_count||'|'||incomplete_work_orders_count||'|'||total_count)) h
  from table(xxme_inv_pending_period_pkg.get_summary('&PERIOD','ADG','REQUIRED'));
select 'REQUIRED' res, count(*) n, sum(total_count) tot,
       sum(ora_hash(organization_id||'|'||unprocessed_material_count||'|'||uncosted_material_wsm_count||'|'||pending_wip_costing_count||'|'||pending_wsm_interface_count||'|'||pending_lcm_interface_count||'|'||unprocessed_shipping_count||'|'||pending_receiving_count||'|'||pending_material_count||'|'||pending_shop_floor_move_count||'|'||incomplete_work_orders_count||'|'||total_count)) h
  from table(xxme_inv_pending_period_pkg.get_summary('&PERIOD','ADG','REQUIRED'));
select 'RECOMMENDED' res, count(*) n, sum(total_count) tot,
       sum(ora_hash(organization_id||'|'||unprocessed_material_count||'|'||uncosted_material_wsm_count||'|'||pending_wip_costing_count||'|'||pending_wsm_interface_count||'|'||pending_lcm_interface_count||'|'||unprocessed_shipping_count||'|'||pending_receiving_count||'|'||pending_material_count||'|'||pending_shop_floor_move_count||'|'||incomplete_work_orders_count||'|'||total_count)) h
  from table(xxme_inv_pending_period_pkg.get_summary('&PERIOD','ADG','RECOMMENDED'));
select 'RECOMMENDED' res, count(*) n, sum(total_count) tot,
       sum(ora_hash(organization_id||'|'||unprocessed_material_count||'|'||uncosted_material_wsm_count||'|'||pending_wip_costing_count||'|'||pending_wsm_interface_count||'|'||pending_lcm_interface_count||'|'||unprocessed_shipping_count||'|'||pending_receiving_count||'|'||pending_material_count||'|'||pending_shop_floor_move_count||'|'||incomplete_work_orders_count||'|'||total_count)) h
  from table(xxme_inv_pending_period_pkg.get_summary('&PERIOD','ADG','RECOMMENDED'));
select 'ALL' res, count(*) n, sum(total_count) tot,
       sum(ora_hash(organization_id||'|'||unprocessed_material_count||'|'||uncosted_material_wsm_count||'|'||pending_wip_costing_count||'|'||pending_wsm_interface_count||'|'||pending_lcm_interface_count||'|'||unprocessed_shipping_count||'|'||pending_receiving_count||'|'||pending_material_count||'|'||pending_shop_floor_move_count||'|'||incomplete_work_orders_count||'|'||total_count)) h
  from table(xxme_inv_pending_period_pkg.get_summary('&PERIOD','ADG','ALL'));
prompt -- per ledger (the summary has no ledger parameter; it returns every inventory org)
select o.set_of_books_id ledger_id, count(*) n, sum(s.total_count) tot,
       sum(ora_hash(s.organization_id||'|'||s.unprocessed_material_count||'|'||s.uncosted_material_wsm_count||'|'||s.pending_wip_costing_count||'|'||s.pending_wsm_interface_count||'|'||s.pending_lcm_interface_count||'|'||s.unprocessed_shipping_count||'|'||s.pending_receiving_count||'|'||s.pending_material_count||'|'||s.pending_shop_floor_move_count||'|'||s.incomplete_work_orders_count||'|'||s.total_count)) h
  from table(xxme_inv_pending_period_pkg.get_summary('&PERIOD','ADG','ALL')) s,
       (select /*+ NO_MERGE */ x.organization_id, x.set_of_books_id from apps.org_organization_definitions@ADG x) o
 where o.organization_id(+) = s.organization_id
 group by o.set_of_books_id
 order by 1;

prompt == B2 reference, NOT changed: Page 62 capture (org/ledger check + XXINV128_PERIOD_PENDING_PKG.get_required_details)
prompt -- the org/ledger ownership check capture_p62_snapshot runs (org 42521, ledger 1003)
SELECT /*+ DRIVING_SITE(hoi_acct) */ COUNT(*)  FROM apps.mtl_parameters@ADG mp   JOIN apps.hr_all_organization_units@ADG haou     ON haou.organization_id = mp.organization_id   JOIN apps.hr_organization_information@ADG hoi_inv     ON hoi_inv.organization_id = mp.organization_id    AND hoi_inv.org_information_context = 'CLASS'    AND hoi_inv.org_information1 = 'INV'    AND hoi_inv.org_information2 = 'Y'   JOIN apps.hr_organization_information@ADG hoi_acct     ON hoi_acct.organization_id = mp.organization_id    AND hoi_acct.org_information_context = 'Accounting Information'  WHERE mp.organization_id = 42521   AND hoi_acct.org_information1 = TO_CHAR(1003)   AND NVL(haou.date_to, SYSDATE) >= SYSDATE;
prompt -- get_required_details accepts only periods within 3 months of SYSDATE
select 'DEC-2026/42521' k, count(*) n, sum(ora_hash(organization_id||'|'||period_name||'|'||organization_name||'|'||transaction_type||'|'||to_char(transaction_date,'YYYYMMDDHH24MISS')||'|'||transaction_ref_id||'|'||transaction_type_name||'|'||item)) h
  from table(xxinv128_period_pending_pkg.get_required_details('DEC-2026',42521));
select 'DEC-2026/42521' k, count(*) n, sum(ora_hash(organization_id||'|'||period_name||'|'||organization_name||'|'||transaction_type||'|'||to_char(transaction_date,'YYYYMMDDHH24MISS')||'|'||transaction_ref_id||'|'||transaction_type_name||'|'||item)) h
  from table(xxinv128_period_pending_pkg.get_required_details('DEC-2026',42521));
select '&PERIOD/10923' k, count(*) n, sum(ora_hash(organization_id||'|'||period_name||'|'||organization_name||'|'||transaction_type||'|'||to_char(transaction_date,'YYYYMMDDHH24MISS')||'|'||transaction_ref_id||'|'||transaction_type_name||'|'||item)) h
  from table(xxinv128_period_pending_pkg.get_required_details('&PERIOD',10923));

prompt == B3 Page 61 Transaction Details: baseline XXME_INV_PENDING_DTL_V3_PKG vs candidate XXME_INV_PENDING_DTL_V3_PKG_V2
DECLARE
    g_b_ms  NUMBER := 0;  g_c_ms  NUMBER := 0;
    g_b_n   NUMBER := 0;  g_c_n   NUMBER := 0;
    g_b_h   NUMBER := 0;  g_c_h   NUMBER := 0;
    g_cases PLS_INTEGER := 0; g_bad PLS_INTEGER := 0;
    g_ledger NUMBER;
    -- ===== candidate code: generated verbatim from the V2 package file =====
    c_fetch_limit CONSTANT PLS_INTEGER := 500;

    FUNCTION approved_transaction_type (p_value IN VARCHAR2) RETURN VARCHAR2 IS
        l_value VARCHAR2(80) := TRIM(p_value);
    BEGIN
        IF l_value IN (
            'Unprocessed Material',
            'Uncosted Material/WSM',
            'Pending WIP Costing',
            'Pending WSM Interface',
            'Pending LCM Interface',
            'Unprocessed Shipping Transactions',
            'Pending Receiving',
            'Pending Material',
            'Pending Shop Floor Move',
            'Incomplete Work Orders',
            '__TOTAL_REQUIRED__',
            '__TOTAL_RECOMMENDED__',
            '__TOTAL_ALL__'
        ) THEN
            RETURN l_value;
        END IF;
        RAISE_APPLICATION_ERROR(-20161, 'Unsupported inventory transaction type.');
    END approved_transaction_type;

    FUNCTION category_list (p_type IN VARCHAR2) RETURN SYS.ODCIVARCHAR2LIST IS
    BEGIN
        IF p_type = '__TOTAL_REQUIRED__' THEN
            RETURN SYS.ODCIVARCHAR2LIST('Unprocessed Material','Uncosted Material/WSM','Pending WIP Costing',
                                        'Pending WSM Interface','Pending LCM Interface','Unprocessed Shipping Transactions');
        ELSIF p_type = '__TOTAL_RECOMMENDED__' THEN
            RETURN SYS.ODCIVARCHAR2LIST('Pending Receiving','Pending Material','Pending Shop Floor Move','Incomplete Work Orders');
        ELSIF p_type = '__TOTAL_ALL__' THEN
            RETURN SYS.ODCIVARCHAR2LIST('Unprocessed Material','Uncosted Material/WSM','Pending WIP Costing',
                                        'Pending WSM Interface','Pending LCM Interface','Unprocessed Shipping Transactions',
                                        'Pending Receiving','Pending Material','Pending Shop Floor Move','Incomplete Work Orders');
        END IF;
        RETURN SYS.ODCIVARCHAR2LIST(p_type);
    END category_list;

    -- One SELECT per category. Every column is aliased because the first
    -- UNION ALL member names the columns and any category can come first.
    -- Placeholders: __START_DATE__ / __END_DATE_EXCL__ (GL window literals),
    -- the organization bind, @ADG (replaced by the normalised link).
    -- organization_name is not selected: get_details adds it from one lookup.
    FUNCTION branch_sql (p_type IN VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        CASE p_type
        WHEN 'Unprocessed Material' THEN RETURN q'~
        /* 1. Unprocessed Material (MMTT)  Resolution: Required */
        SELECT /*+ DRIVING_SITE(mmtt) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Unprocessed Material'               transaction_type,
            mmtt.transaction_date                transaction_date,
            'Required'                           resolution,
            'TRANSACTION_TEMP_ID'                transaction_ref,
            TO_CHAR(mmtt.transaction_temp_id)    transaction_ref_id,
            1                                    display_seq,
            (SELECT mtt.transaction_type_name
               FROM apps.mtl_transaction_types@ADG mtt
              WHERE mtt.transaction_type_id = mmtt.transaction_type_id) transaction_type_name,
            (SELECT msi.segment1
               FROM apps.mtl_system_items_b@ADG msi
              WHERE msi.inventory_item_id = mmtt.inventory_item_id
                AND msi.organization_id = mmtt.organization_id)       item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.mtl_material_transactions_temp@ADG  mmtt
        WHERE
            mmtt.organization_id = :b_org
            AND oap.organization_id = mmtt.organization_id
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND mmtt.transaction_date >= TRUNC(oap.period_start_date)
            AND mmtt.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND mmtt.transaction_date >= __START_DATE__
            AND mmtt.transaction_date < __END_DATE_EXCL__
            AND NVL(mmtt.transaction_status, 0) <> 2~';
        WHEN 'Uncosted Material/WSM' THEN RETURN q'~
        /* 2. Uncosted Material/WSM (MMT)  Resolution: Required.
              N10 = (COSTED_FLAG, TRANSACTION_GROUP_ID), standard index; same
              hint the old uncosted_mmt CTE and XXINV128_PERIOD_PENDING_PKG use. */
        SELECT /*+ DRIVING_SITE(mmt) INDEX(mmt MTL_MATERIAL_TRANSACTIONS_N10) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Uncosted Material/WSM'              transaction_type,
            mmt.transaction_date                 transaction_date,
            'Required'                           resolution,
            'TRANSACTION_ID'                     transaction_ref,
            TO_CHAR(mmt.transaction_id)          transaction_ref_id,
            2                                    display_seq,
            (SELECT mtt.transaction_type_name
               FROM apps.mtl_transaction_types@ADG mtt
              WHERE mtt.transaction_type_id = mmt.transaction_type_id) transaction_type_name,
            (SELECT msi.segment1
               FROM apps.mtl_system_items_b@ADG msi
              WHERE msi.inventory_item_id = mmt.inventory_item_id
                AND msi.organization_id = mmt.organization_id)       item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.mtl_material_transactions@ADG       mmt
        WHERE
            mmt.organization_id = :b_org
            AND oap.organization_id = mmt.organization_id
            AND mmt.costed_flag IN ( 'N', 'E' )
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND mmt.transaction_date >= TRUNC(oap.period_start_date)
            AND mmt.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND mmt.transaction_date >= __START_DATE__
            AND mmt.transaction_date < __END_DATE_EXCL__~';
        WHEN 'Pending WIP Costing' THEN RETURN q'~
        /* 3. Pending WIP Costing (WCTI)  Resolution: Required */
        SELECT /*+ DRIVING_SITE(wcti) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Pending WIP Costing'                transaction_type,
            wcti.transaction_date                transaction_date,
            'Required'                           resolution,
            'TRANSACTION_ID'                     transaction_ref,
            TO_CHAR(wcti.transaction_id)         transaction_ref_id,
            3                                    display_seq,
            (SELECT flv.meaning
               FROM apps.fnd_lookup_values_vl@ADG flv
              WHERE flv.lookup_type = 'WIP_TRANSACTION_TYPE'
                AND flv.lookup_code = TO_CHAR(wcti.transaction_type))  transaction_type_name,
            (SELECT msi.segment1
               FROM apps.mtl_system_items_b@ADG msi
              WHERE msi.inventory_item_id = wcti.primary_item_id
                AND msi.organization_id = wcti.organization_id)      item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.wip_cost_txn_interface@ADG          wcti
        WHERE
            wcti.organization_id = :b_org
            AND oap.organization_id = wcti.organization_id
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND wcti.transaction_date >= TRUNC(oap.period_start_date)
            AND wcti.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND wcti.transaction_date >= __START_DATE__
            AND wcti.transaction_date < __END_DATE_EXCL__~';
        WHEN 'Pending WSM Interface' THEN RETURN q'~
        /* 4. Pending WSM Interface  Resolution: Required */
        SELECT
            wsm.period_name                      period_name,
            wsm.period_start_date                period_start_date,
            wsm.schedule_close_date              schedule_close_date,
            'Pending WSM Interface'              transaction_type,
            wsm.transaction_date                 transaction_date,
            'Required'                           resolution,
            wsm.transaction_ref                  transaction_ref,
            TO_CHAR(wsm.transaction_id)          transaction_ref_id,
            4                                    display_seq,
            wsm.transaction_type_name            transaction_type_name,
            CAST(NULL AS VARCHAR2(240))          item
        FROM
            (
                SELECT /*+ DRIVING_SITE(wsmti) */
                    oap.period_name,
                    oap.period_start_date,
                    oap.schedule_close_date,
                    wsmti.transaction_date               transaction_date,
                    'TRANSACTION_ID'                     transaction_ref,
                    wsmti.transaction_id                 transaction_id,
                    (SELECT flv.meaning
                       FROM apps.fnd_lookup_values_vl@ADG flv
                      WHERE flv.lookup_type = 'WSM_INV_LOT_TXN_TYPE'
                        AND flv.lookup_code = TO_CHAR(wsmti.transaction_type_id)) transaction_type_name
                FROM
                    apps.org_acct_periods@ADG                 oap,
                    apps.wsm_split_merge_txn_interface@ADG    wsmti
                WHERE
                    wsmti.organization_id = :b_org
                    AND oap.organization_id = wsmti.organization_id
                    AND oap.period_start_date < __END_DATE_EXCL__
                    AND oap.schedule_close_date >= __START_DATE__
                    AND wsmti.transaction_date >= TRUNC(oap.period_start_date)
                    AND wsmti.transaction_date < TRUNC(oap.schedule_close_date) + 1
                    AND wsmti.transaction_date >= __START_DATE__
                    AND wsmti.transaction_date < __END_DATE_EXCL__
                    AND wsmti.process_status <> 4
                UNION ALL
                SELECT /*+ DRIVING_SITE(wlmti) */
                    oap.period_name,
                    oap.period_start_date,
                    oap.schedule_close_date,
                    wlmti.transaction_date,
                    'TRANSACTION_ID',
                    wlmti.transaction_id,
                    (SELECT flv.meaning
                       FROM apps.fnd_lookup_values_vl@ADG flv
                      WHERE flv.lookup_type = 'WSM_INV_LOT_TXN_TYPE'
                        AND flv.lookup_code = TO_CHAR(wlmti.transaction_type))
                FROM
                    apps.org_acct_periods@ADG                oap,
                    apps.wsm_lot_move_txn_interface@ADG      wlmti
                WHERE
                    wlmti.organization_id = :b_org
                    AND oap.organization_id = wlmti.organization_id
                    AND oap.period_start_date < __END_DATE_EXCL__
                    AND oap.schedule_close_date >= __START_DATE__
                    AND wlmti.transaction_date >= TRUNC(oap.period_start_date)
                    AND wlmti.transaction_date < TRUNC(oap.schedule_close_date) + 1
                    AND wlmti.transaction_date >= __START_DATE__
                    AND wlmti.transaction_date < __END_DATE_EXCL__
                    AND wlmti.status <> 4
                UNION ALL
                SELECT /*+ DRIVING_SITE(wlsmi) */
                    oap.period_name,
                    oap.period_start_date,
                    oap.schedule_close_date,
                    wlsmi.transaction_date,
                    'TRANSACTION_ID',
                    wlsmi.transaction_id,
                    (SELECT flv.meaning
                       FROM apps.fnd_lookup_values_vl@ADG flv
                      WHERE flv.lookup_type = 'WSM_INV_LOT_TXN_TYPE'
                        AND flv.lookup_code = TO_CHAR(wlsmi.transaction_type_id))
                FROM
                    apps.org_acct_periods@ADG                  oap,
                    apps.wsm_lot_split_merges_interface@ADG    wlsmi
                WHERE
                    wlsmi.organization_id = :b_org
                    AND oap.organization_id = wlsmi.organization_id
                    AND oap.period_start_date < __END_DATE_EXCL__
                    AND oap.schedule_close_date >= __START_DATE__
                    AND wlsmi.transaction_date >= TRUNC(oap.period_start_date)
                    AND wlsmi.transaction_date < TRUNC(oap.schedule_close_date) + 1
                    AND wlsmi.transaction_date >= __START_DATE__
                    AND wlsmi.transaction_date < __END_DATE_EXCL__
                    AND wlsmi.process_status <> 4
            ) wsm~';
        WHEN 'Pending LCM Interface' THEN RETURN q'~
        /* 5. Pending LCM Interface  Resolution: Required */
        SELECT /*+ DRIVING_SITE(clai) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Pending LCM Interface'              transaction_type,
            clai.transaction_date                transaction_date,
            'Required'                           resolution,
            'TRANSACTION_ID'                     transaction_ref,
            TO_CHAR(clai.transaction_id)         transaction_ref_id,
            5                                    display_seq,
            CAST(NULL AS VARCHAR2(240))          transaction_type_name,
            CAST(NULL AS VARCHAR2(240))          item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.mtl_parameters@ADG                  mp,
            apps.cst_lc_adj_interface@ADG            clai
        WHERE
            clai.organization_id = :b_org
            AND oap.organization_id = clai.organization_id
            AND mp.organization_id = clai.organization_id
            AND mp.lcm_enabled_flag = 'Y'
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND clai.transaction_date >= TRUNC(oap.period_start_date)
            AND clai.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND clai.transaction_date >= __START_DATE__
            AND clai.transaction_date < __END_DATE_EXCL__~';
        WHEN 'Unprocessed Shipping Transactions' THEN RETURN q'~
        /* 6. Unprocessed Shipping Transactions  Resolution: Required.
              DISTINCT restores one row per delivery / date / period. */
        SELECT
            sh.period_name                       period_name,
            sh.period_start_date                 period_start_date,
            sh.schedule_close_date               schedule_close_date,
            'Unprocessed Shipping Transactions'  transaction_type,
            sh.transaction_date                  transaction_date,
            'Required'                           resolution,
            sh.transaction_ref                   transaction_ref,
            TO_CHAR(sh.delivery_id)              transaction_ref_id,
            6                                    display_seq,
            CAST(NULL AS VARCHAR2(240))          transaction_type_name,
            CAST(NULL AS VARCHAR2(240))          item
        FROM
            (
                SELECT DISTINCT
                    period_name,
                    period_start_date,
                    schedule_close_date,
                    transaction_date,
                    transaction_ref,
                    delivery_id
                FROM
                    (
                        SELECT /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
                            oap.period_name,
                            oap.period_start_date,
                            oap.schedule_close_date,
                            wts.actual_departure_date            transaction_date,
                            'DELIVERY_ID'                        transaction_ref,
                            wnd.delivery_id
                        FROM
                            apps.wsh_trip_stops@ADG                  wts,
                            apps.wsh_delivery_legs@ADG               wdl,
                            apps.wsh_new_deliveries@ADG              wnd,
                            apps.wsh_delivery_assignments_v@ADG      wda,
                            apps.wsh_delivery_details@ADG            wdd,
                            apps.org_acct_periods@ADG                oap
                        WHERE
                            wdd.organization_id = :b_org
                            AND wts.pending_interface_flag IN ( 'Y', 'P' )
                            AND wdl.pick_up_stop_id = wts.stop_id
                            AND wnd.delivery_id = wdl.delivery_id
                            AND wnd.status_code IN ( 'CL', 'IT' )
                            AND wda.delivery_id = wnd.delivery_id
                            AND wdd.delivery_detail_id = wda.delivery_detail_id
                            AND wdd.source_code = 'OE'
                            AND wdd.released_status = 'C'
                            AND wdd.inv_interfaced_flag IN ( 'N', 'P' )
                            AND oap.organization_id = wdd.organization_id
                            AND oap.period_start_date < __END_DATE_EXCL__
                            AND oap.schedule_close_date >= __START_DATE__
                            AND wts.actual_departure_date >= TRUNC(oap.period_start_date)
                            AND wts.actual_departure_date < TRUNC(oap.schedule_close_date) + 1
                            AND wts.actual_departure_date >= __START_DATE__
                            AND wts.actual_departure_date < __END_DATE_EXCL__
                        UNION ALL
                        SELECT /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
                            oap.period_name,
                            oap.period_start_date,
                            oap.schedule_close_date,
                            wts.actual_departure_date,
                            'DELIVERY_ID',
                            wnd.delivery_id
                        FROM
                            apps.wsh_trip_stops@ADG                  wts,
                            apps.wsh_delivery_legs@ADG               wdl,
                            apps.wsh_new_deliveries@ADG              wnd,
                            apps.wsh_delivery_assignments@ADG        wda,
                            apps.wsh_delivery_details@ADG            wdd,
                            apps.oe_order_lines_all@ADG              oel,
                            apps.po_requisition_lines_all@ADG        pl,
                            apps.org_acct_periods@ADG                oap
                        WHERE
                            pl.destination_organization_id = :b_org
                            AND wts.pending_interface_flag IN ( 'Y', 'P' )
                            AND wdl.pick_up_stop_id = wts.stop_id
                            AND wts.stop_location_id = wnd.initial_pickup_location_id
                            AND wnd.delivery_id = wdl.delivery_id
                            AND wnd.status_code IN ( 'CL', 'IT' )
                            AND wda.delivery_id = wnd.delivery_id
                            AND wdd.delivery_detail_id = wda.delivery_detail_id
                            AND wdd.source_code = 'OE'
                            AND wdd.released_status = 'C'
                            AND wdd.inv_interfaced_flag IN ( 'N', 'P' )
                            AND wdd.source_line_id = oel.line_id
                            AND wdd.source_document_type_id = 10
                            AND oel.source_document_line_id = pl.requisition_line_id
                            AND pl.destination_organization_id <> pl.source_organization_id
                            AND pl.destination_type_code = 'EXPENSE'
                            AND oap.organization_id = pl.destination_organization_id
                            AND oap.period_start_date < __END_DATE_EXCL__
                            AND oap.schedule_close_date >= __START_DATE__
                            AND wts.actual_departure_date >= TRUNC(oap.period_start_date)
                            AND wts.actual_departure_date < TRUNC(oap.schedule_close_date) + 1
                            AND wts.actual_departure_date >= __START_DATE__
                            AND wts.actual_departure_date < __END_DATE_EXCL__
                        UNION ALL
                        SELECT /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
                            oap.period_name,
                            oap.period_start_date,
                            oap.schedule_close_date,
                            wts.actual_departure_date,
                            'DELIVERY_ID',
                            wnd.delivery_id
                        FROM
                            apps.wsh_trip_stops@ADG                  wts,
                            apps.wsh_delivery_legs@ADG               wdl,
                            apps.wsh_new_deliveries@ADG              wnd,
                            apps.wsh_delivery_assignments@ADG        wda,
                            apps.wsh_delivery_details@ADG            wdd,
                            apps.oe_order_lines_all@ADG              oel,
                            apps.po_requisition_lines_all@ADG        pl,
                            apps.mtl_interorg_parameters@ADG         mip,
                            apps.org_acct_periods@ADG                oap
                        WHERE
                            pl.destination_organization_id = :b_org
                            AND wts.pending_interface_flag IN ( 'Y', 'P' )
                            AND wdl.pick_up_stop_id = wts.stop_id
                            AND wts.stop_location_id = wnd.initial_pickup_location_id
                            AND wnd.delivery_id = wdl.delivery_id
                            AND wnd.status_code IN ( 'CL', 'IT' )
                            AND wda.delivery_id = wnd.delivery_id
                            AND wdd.delivery_detail_id = wda.delivery_detail_id
                            AND wdd.source_code = 'OE'
                            AND wdd.released_status = 'C'
                            AND wdd.inv_interfaced_flag IN ( 'N', 'P' )
                            AND wdd.source_line_id = oel.line_id
                            AND wdd.source_document_type_id = 10
                            AND oel.source_document_line_id = pl.requisition_line_id
                            AND pl.destination_organization_id <> pl.source_organization_id
                            AND pl.destination_organization_id = mip.to_organization_id
                            AND pl.source_organization_id = mip.from_organization_id
                            AND mip.intransit_type = 1
                            AND pl.destination_type_code <> 'EXPENSE'
                            AND oap.organization_id = pl.destination_organization_id
                            AND oap.period_start_date < __END_DATE_EXCL__
                            AND oap.schedule_close_date >= __START_DATE__
                            AND wts.actual_departure_date >= TRUNC(oap.period_start_date)
                            AND wts.actual_departure_date < TRUNC(oap.schedule_close_date) + 1
                            AND wts.actual_departure_date >= __START_DATE__
                            AND wts.actual_departure_date < __END_DATE_EXCL__
                    )
            ) sh~';
        WHEN 'Pending Receiving' THEN RETURN q'~
        /* 7. Pending Receiving (RTI)  Resolution: Recommended */
        SELECT /*+ DRIVING_SITE(rti) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Pending Receiving'                  transaction_type,
            rti.transaction_date                 transaction_date,
            'Recommended'                        resolution,
            'INTERFACE_TRANSACTION_ID'           transaction_ref,
            TO_CHAR(rti.interface_transaction_id) transaction_ref_id,
            7                                    display_seq,
            rti.transaction_type                 transaction_type_name,
            (SELECT msi.segment1
               FROM apps.mtl_system_items_b@ADG msi
              WHERE msi.inventory_item_id = rti.item_id
                AND msi.organization_id = rti.to_organization_id)    item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.rcv_transactions_interface@ADG      rti
        WHERE
            rti.to_organization_id = :b_org
            AND oap.organization_id = rti.to_organization_id
            AND rti.destination_type_code IN ( 'INVENTORY', 'SHOP FLOOR' )
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND rti.transaction_date >= TRUNC(oap.period_start_date)
            AND rti.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND rti.transaction_date >= __START_DATE__
            AND rti.transaction_date < __END_DATE_EXCL__~';
        WHEN 'Pending Material' THEN RETURN q'~
        /* 8. Pending Material (MTI)  Resolution: Recommended */
        SELECT /*+ DRIVING_SITE(mti) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Pending Material'                   transaction_type,
            mti.transaction_date                 transaction_date,
            'Recommended'                        resolution,
            'TRANSACTION_INTERFACE_ID'           transaction_ref,
            TO_CHAR(mti.transaction_interface_id) transaction_ref_id,
            8                                    display_seq,
            (SELECT mtt.transaction_type_name
               FROM apps.mtl_transaction_types@ADG mtt
              WHERE mtt.transaction_type_id = mti.transaction_type_id) transaction_type_name,
            (SELECT msi.segment1
               FROM apps.mtl_system_items_b@ADG msi
              WHERE msi.inventory_item_id = mti.inventory_item_id
                AND msi.organization_id = mti.organization_id)       item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.mtl_transactions_interface@ADG      mti
        WHERE
            mti.organization_id = :b_org
            AND oap.organization_id = mti.organization_id
            AND mti.process_flag <> 9
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND mti.transaction_date >= TRUNC(oap.period_start_date)
            AND mti.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND mti.transaction_date >= __START_DATE__
            AND mti.transaction_date < __END_DATE_EXCL__~';
        WHEN 'Pending Shop Floor Move' THEN RETURN q'~
        /* 9. Pending Shop Floor Move (WMTI)  Resolution: Recommended */
        SELECT /*+ DRIVING_SITE(wmti) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Pending Shop Floor Move'            transaction_type,
            wmti.transaction_date                transaction_date,
            'Recommended'                        resolution,
            'TRANSACTION_ID'                     transaction_ref,
            TO_CHAR(wmti.transaction_id)         transaction_ref_id,
            9                                    display_seq,
            (SELECT flv.meaning
               FROM apps.fnd_lookup_values_vl@ADG flv
              WHERE flv.lookup_type = 'WIP_MOVE_TRANSACTION_TYPE'
                AND flv.lookup_code = TO_CHAR(wmti.transaction_type)) transaction_type_name,
            CAST(NULL AS VARCHAR2(240))          item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.wip_move_txn_interface@ADG          wmti
        WHERE
            wmti.organization_id = :b_org
            AND oap.organization_id = wmti.organization_id
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND wmti.transaction_date >= TRUNC(oap.period_start_date)
            AND wmti.transaction_date < TRUNC(oap.schedule_close_date) + 1
            AND wmti.transaction_date >= __START_DATE__
            AND wmti.transaction_date < __END_DATE_EXCL__~';
        WHEN 'Incomplete Work Orders' THEN RETURN q'~
        /* 10. Incomplete Work Orders (EAM)  Resolution: Recommended */
        SELECT /*+ DRIVING_SITE(wdj) */
            oap.period_name                      period_name,
            oap.period_start_date                period_start_date,
            oap.schedule_close_date              schedule_close_date,
            'Incomplete Work Orders'             transaction_type,
            wdj.scheduled_completion_date        transaction_date,
            'Recommended'                        resolution,
            'WIP_JOB'                            transaction_ref,
            we.wip_entity_name                   transaction_ref_id,
            10                                   display_seq,
            'ASSEMBLY ITEM'                      transaction_type_name,
            (SELECT msi.segment1
               FROM apps.mtl_system_items_b@ADG msi
              WHERE msi.inventory_item_id = we.primary_item_id
                AND msi.organization_id = we.organization_id)        item
        FROM
            apps.org_acct_periods@ADG                oap,
            apps.mtl_parameters@ADG                  mp,
            apps.wip_discrete_jobs@ADG               wdj,
            apps.wip_entities@ADG                    we
        WHERE
            wdj.organization_id = :b_org
            AND oap.organization_id = wdj.organization_id
            AND mp.organization_id = wdj.organization_id
            AND mp.eam_enabled_flag = 'Y'
            AND wdj.wip_entity_id = we.wip_entity_id
            AND wdj.organization_id = we.organization_id
            AND wdj.status_type = 3
            AND we.entity_type = 6
            AND oap.period_start_date < __END_DATE_EXCL__
            AND oap.schedule_close_date >= __START_DATE__
            AND wdj.scheduled_completion_date >= TRUNC(oap.period_start_date)
            AND wdj.scheduled_completion_date < TRUNC(oap.schedule_close_date) + 1
            AND wdj.scheduled_completion_date >= __START_DATE__
            AND wdj.scheduled_completion_date < __END_DATE_EXCL__~';
        ELSE
            RAISE_APPLICATION_ERROR(-20161, 'Unsupported inventory transaction type.');
        END CASE;
    END branch_sql;

    -- Builds the single statement for a category list. Dates come from
    -- gl_periods (DATE values, formatted here), the link from
    -- xxme_db_source_pkg.normalize_db_link; no caller text is concatenated.
    FUNCTION build_details_sql (
        p_categories IN SYS.ODCIVARCHAR2LIST,
        p_start      IN DATE,
        p_end_excl   IN DATE,
        p_db_link    IN VARCHAR2
    ) RETURN CLOB IS
        l_sql CLOB;
    BEGIN
        l_sql := TO_CLOB(q'~SELECT u.period_name,
       u.period_start_date,
       u.schedule_close_date,
       u.transaction_type,
       u.transaction_date,
       u.resolution,
       u.transaction_ref,
       u.transaction_ref_id,
       u.transaction_type_name,
       u.item
  FROM (~');
        FOR j IN 1 .. p_categories.COUNT LOOP
            IF j > 1 THEN
                l_sql := l_sql || TO_CLOB(CHR(10) || '        UNION ALL');
            END IF;
            l_sql := l_sql || TO_CLOB(branch_sql(p_categories(j)));
        END LOOP;
        l_sql := l_sql || TO_CLOB(q'~
       ) u
 ORDER BY u.display_seq,
          u.period_name,
          u.transaction_date~');
        l_sql := REPLACE(l_sql, '__END_DATE_EXCL__',
                         'TO_DATE(''' || TO_CHAR(p_end_excl, 'YYYY-MM-DD') || ''',''YYYY-MM-DD'')');
        l_sql := REPLACE(l_sql, '__START_DATE__',
                         'TO_DATE(''' || TO_CHAR(p_start, 'YYYY-MM-DD') || ''',''YYYY-MM-DD'')');
        l_sql := REPLACE(l_sql, '@ADG', '@' || p_db_link);
        RETURN l_sql;
    END build_details_sql;

    -- Native dynamic SQL binds by position, so the organization is passed
    -- once per :b_org occurrence (1 for a simple category, 3 for WSM and
    -- shipping, 14 for __TOTAL_ALL__). Native OPEN FOR keeps the cursor in the
    -- session cursor cache; DBMS_SQL bind-by-name re-parsed the distributed
    -- statement on every call (about +150 ms per category in testing).
    FUNCTION open_details_cursor (
        p_sql IN CLOB,
        p_org IN NUMBER
    ) RETURN SYS_REFCURSOR IS
        l_rc SYS_REFCURSOR;
        l_n  PLS_INTEGER := (LENGTH(p_sql) - NVL(LENGTH(REPLACE(p_sql, ':b_org')), 0)) / LENGTH(':b_org');
        o    NUMBER := p_org;
    BEGIN
        CASE l_n
        WHEN 1  THEN OPEN l_rc FOR p_sql USING o;
        WHEN 2  THEN OPEN l_rc FOR p_sql USING o,o;
        WHEN 3  THEN OPEN l_rc FOR p_sql USING o,o,o;
        WHEN 4  THEN OPEN l_rc FOR p_sql USING o,o,o,o;
        WHEN 5  THEN OPEN l_rc FOR p_sql USING o,o,o,o,o;
        WHEN 6  THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o;
        WHEN 7  THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o;
        WHEN 8  THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o;
        WHEN 9  THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o,o;
        WHEN 10 THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o,o,o;
        WHEN 11 THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o,o,o,o;
        WHEN 12 THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o,o,o,o,o;
        WHEN 13 THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o,o,o,o,o,o;
        WHEN 14 THEN OPEN l_rc FOR p_sql USING o,o,o,o,o,o,o,o,o,o,o,o,o,o;
        ELSE
            RAISE_APPLICATION_ERROR(-20169, 'Unexpected number of organization binds: ' || l_n);
        END CASE;
        RETURN l_rc;
    END open_details_cursor;

    FUNCTION cand_get_details (
        p_period_name      IN VARCHAR2,
        p_organization_id IN NUMBER,
        p_transaction_type IN VARCHAR2,
        p_db_link          IN VARCHAR2
    ) RETURN xxme_inv_pending_dtl_row_nt
    IS
        l_db_link   VARCHAR2(30) := xxme_db_source_pkg.normalize_db_link(p_db_link);
        l_type      VARCHAR2(80) := approved_transaction_type(p_transaction_type);
        l_org_id    NUMBER := TRUNC(p_organization_id);
        l_start     DATE;
        l_end_excl  DATE;
        l_sql       CLOB;
        l_rc        SYS_REFCURSOR;
        l_open      BOOLEAN := FALSE;
        TYPE t_date_tab IS TABLE OF DATE INDEX BY PLS_INTEGER;
        TYPE t_varchar15_tab IS TABLE OF VARCHAR2(15) INDEX BY PLS_INTEGER;
        TYPE t_varchar20_tab IS TABLE OF VARCHAR2(20) INDEX BY PLS_INTEGER;
        TYPE t_varchar40_tab IS TABLE OF VARCHAR2(40) INDEX BY PLS_INTEGER;
        TYPE t_varchar80_tab IS TABLE OF VARCHAR2(80) INDEX BY PLS_INTEGER;
        TYPE t_varchar240_tab IS TABLE OF VARCHAR2(240) INDEX BY PLS_INTEGER;
        l_org_names     t_varchar240_tab;
        l_periods       t_varchar15_tab;
        l_period_starts t_date_tab;
        l_close_dates   t_date_tab;
        l_types         t_varchar80_tab;
        l_txn_dates     t_date_tab;
        l_resolutions   t_varchar20_tab;
        l_refs          t_varchar40_tab;
        l_ref_ids       t_varchar240_tab;
        l_type_names    t_varchar240_tab;
        l_items         t_varchar240_tab;
        l_out           xxme_inv_pending_dtl_row_nt := xxme_inv_pending_dtl_row_nt();
    BEGIN
        IF TRIM(p_period_name) IS NULL THEN
            RAISE_APPLICATION_ERROR(-20196,'An explicit accounting period is required.');
        END IF;
        IF l_org_id IS NULL OR l_org_id <= 0 THEN
            RAISE_APPLICATION_ERROR(-20162, 'A valid inventory organization is required.');
        END IF;
        -- Resolve the GL period window once (small lookup, plain equality,
        -- same filters and same raw comparison as the old "cal" CTE).
        -- gl_periods is unique on (period_name, period_set_name), so 0 or 1 row.
        BEGIN
            EXECUTE IMMEDIATE
                'SELECT TRUNC(cp.start_date), TRUNC(cp.end_date) + 1 ' ||
                '  FROM apps.gl_periods@' || l_db_link || ' cp ' ||
                ' WHERE cp.period_type = ''21'' ' ||
                '   AND cp.period_set_name = ''CORP CALENDAR'' ' ||
                '   AND cp.adjustment_period_flag = ''N'' ' ||
                '   AND cp.period_name = :p_period_name'
                INTO l_start, l_end_excl
                USING p_period_name;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RETURN l_out;   -- old code: empty "cal" CTE, so no rows
            WHEN TOO_MANY_ROWS THEN
                RAISE_APPLICATION_ERROR(-20191,'Multiple GL periods matched; expected exactly one.');
        END;
        -- Organization name, read once. The old branches inner-joined
        -- org_organization_definitions, so no row here means no rows at all;
        -- more than one row (not seen: 0 duplicate org ids on 2026-12-05)
        -- repeats every row once per name, as the old join did.
        EXECUTE IMMEDIATE
            'SELECT ood.organization_name ' ||
            '  FROM apps.org_organization_definitions@' || l_db_link || ' ood ' ||
            ' WHERE ood.organization_id = :b_org'
            BULK COLLECT INTO l_org_names
            USING l_org_id;
        IF l_org_names.COUNT = 0 THEN
            RETURN l_out;
        END IF;
        l_sql := build_details_sql(category_list(l_type), l_start, l_end_excl, l_db_link);
        -- One statement for the whole category list; the organization is a
        -- bind, so the cursor is shared across organizations.
        l_rc := open_details_cursor(l_sql, l_org_id);
        l_open := TRUE;
        LOOP
            FETCH l_rc BULK COLLECT INTO
                l_periods, l_period_starts, l_close_dates,
                l_types, l_txn_dates, l_resolutions,
                l_refs, l_ref_ids, l_type_names, l_items
            LIMIT c_fetch_limit;
            EXIT WHEN l_periods.COUNT = 0;
            FOR i IN 1 .. l_periods.COUNT LOOP
                FOR k IN 1 .. l_org_names.COUNT LOOP
                    l_out.EXTEND; l_out(l_out.COUNT) := xxme_inv_pending_dtl_row_ot(
                        l_org_id, l_periods(i), l_period_starts(i), l_close_dates(i),
                        l_org_names(k), l_types(i), l_txn_dates(i), l_resolutions(i),
                        l_refs(i), l_ref_ids(i), l_type_names(i), l_items(i)
                    );
                END LOOP;
            END LOOP;
        END LOOP;
        CLOSE l_rc;
        l_open := FALSE;
        RETURN l_out;
    EXCEPTION
        WHEN NO_DATA_NEEDED THEN
            IF l_open THEN CLOSE l_rc; END IF;
            RETURN l_out;
        WHEN OTHERS THEN
            IF l_open THEN CLOSE l_rc; END IF;
            RAISE;
    END cand_get_details;
    -- ===== end of candidate code =====
    FUNCTION ms (p_from IN NUMBER) RETURN NUMBER IS
    BEGIN
        RETURN (DBMS_UTILITY.GET_TIME - p_from) * 10;   -- centiseconds to ms
    END ms;

    PROCEDURE reset_totals IS
    BEGIN
        g_b_ms := 0; g_c_ms := 0; g_b_n := 0; g_c_n := 0; g_b_h := 0; g_c_h := 0; g_cases := 0; g_bad := 0;
    END reset_totals;

    PROCEDURE print_totals (p_label IN VARCHAR2) IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE('TOTAL '||RPAD(p_label,22)||' cases='||g_cases||' base_ms='||g_b_ms||' cand_ms='||g_c_ms||
            ' rows='||g_b_n||'/'||g_c_n||' hash='||g_b_h||'/'||g_c_h||' mismatches='||g_bad);
        DBMS_OUTPUT.PUT_LINE('-----');
    END print_totals;

    -- Baseline: live XXME_INV_PENDING_DTL_V3_PKG.get_details (Page 61 today).
    -- Candidate: cand_get_details above = XXME_INV_PENDING_DTL_V3_PKG_V2.get_details
    --            body, collected into a nested table instead of PIPE ROW.
    -- Parity: row count, SUM(ORA_HASH(all 12 columns)) and an order checksum
    --         SUM(ORA_HASH(sort key) * ROWNUM) (sort key = type, period, date;
    --         ties on transaction_date have no defined order in either version).
    PROCEDURE run_case (p_period IN VARCHAR2, p_org IN NUMBER, p_type IN VARCHAR2, p_order IN VARCHAR2) IS
        l_t0 NUMBER;
        l_nt xxme_inv_pending_dtl_row_nt;
        b_ms NUMBER; c_ms NUMBER;
        b_n NUMBER; b_h NUMBER; b_o NUMBER;
        c_n NUMBER; c_h NUMBER; c_o NUMBER;
        PROCEDURE do_base IS
        BEGIN
            l_t0 := DBMS_UTILITY.GET_TIME;
            SELECT COUNT(*), NVL(SUM(h), 0), NVL(SUM(k * rn), 0) INTO b_n, b_h, b_o
              FROM (SELECT ORA_HASH(d.organization_id||'|'||d.period_name||'|'||TO_CHAR(d.period_start_date,'YYYYMMDDHH24MISS')||'|'||
                                    TO_CHAR(d.schedule_close_date,'YYYYMMDDHH24MISS')||'|'||d.organization_name||'|'||d.transaction_type||'|'||
                                    TO_CHAR(d.transaction_date,'YYYYMMDDHH24MISS')||'|'||d.resolution||'|'||d.transaction_ref||'|'||
                                    d.transaction_ref_id||'|'||d.transaction_type_name||'|'||d.item) h,
                           ORA_HASH(d.transaction_type||'|'||d.period_name||'|'||TO_CHAR(d.transaction_date,'YYYYMMDDHH24MISS')) k,
                           ROWNUM rn
                      FROM TABLE(xxme_inv_pending_dtl_v3_pkg.get_details(p_period, p_org, p_type, 'ADG')) d);
            b_ms := ms(l_t0);
        END do_base;
        PROCEDURE do_cand IS
        BEGIN
            l_t0 := DBMS_UTILITY.GET_TIME;
            l_nt := cand_get_details(p_period, p_org, p_type, 'ADG');
            SELECT COUNT(*), NVL(SUM(h), 0), NVL(SUM(k * rn), 0) INTO c_n, c_h, c_o
              FROM (SELECT ORA_HASH(d.organization_id||'|'||d.period_name||'|'||TO_CHAR(d.period_start_date,'YYYYMMDDHH24MISS')||'|'||
                                    TO_CHAR(d.schedule_close_date,'YYYYMMDDHH24MISS')||'|'||d.organization_name||'|'||d.transaction_type||'|'||
                                    TO_CHAR(d.transaction_date,'YYYYMMDDHH24MISS')||'|'||d.resolution||'|'||d.transaction_ref||'|'||
                                    d.transaction_ref_id||'|'||d.transaction_type_name||'|'||d.item) h,
                           ORA_HASH(d.transaction_type||'|'||d.period_name||'|'||TO_CHAR(d.transaction_date,'YYYYMMDDHH24MISS')) k,
                           ROWNUM rn
                      FROM TABLE(l_nt) d);
            c_ms := ms(l_t0);
        END do_cand;
    BEGIN
        IF p_order = 'CB' THEN do_cand; do_base; ELSE do_base; do_cand; END IF;
        g_cases := g_cases + 1;
        g_b_ms := g_b_ms + b_ms; g_c_ms := g_c_ms + c_ms;
        g_b_n := g_b_n + b_n;    g_c_n := g_c_n + c_n;
        g_b_h := g_b_h + b_h;    g_c_h := g_c_h + c_h;
        IF b_n <> c_n OR b_h <> c_h OR b_o <> c_o THEN g_bad := g_bad + 1; END IF;
        DBMS_OUTPUT.PUT_LINE(RPAD(p_period,9)||RPAD(TO_CHAR(p_org),10)||RPAD(p_type,34)||
            ' base_ms='||LPAD(b_ms,6)||' cand_ms='||LPAD(c_ms,6)||
            ' rows='||b_n||'/'||c_n||' hash='||b_h||'/'||c_h||' order='||
            CASE WHEN b_o = c_o THEN 'same' ELSE 'DIFF' END||' '||
            CASE WHEN b_n = c_n AND b_h = c_h AND b_o = c_o THEN 'MATCH' ELSE 'MISMATCH' END);
    END run_case;
BEGIN
    DBMS_OUTPUT.PUT_LINE('run '||TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS')||' ledgers=&LEDGERS period=&PERIOD order=&ORDER spot=&SPOT');
    -- B3a. Per ledger: every organization of the ledger with pending rows in
    -- the period (the counts a user can click on Page 61), drilled with the
    -- "Total" button under resolution ALL (the largest detail query).
    FOR i IN 1 .. 20 LOOP
        g_ledger := TO_NUMBER(REGEXP_SUBSTR('&LEDGERS', '[0-9]+', 1, i));
        EXIT WHEN g_ledger IS NULL;
        reset_totals;
        FOR o IN (SELECT s.organization_id
                    FROM TABLE(xxme_inv_pending_period_pkg.get_summary('&PERIOD', 'ADG', 'ALL')) s,
                         (SELECT /*+ NO_MERGE */ x.organization_id, x.set_of_books_id
                            FROM apps.org_organization_definitions@ADG x) ood
                   WHERE ood.organization_id = s.organization_id
                     AND ood.set_of_books_id = g_ledger
                   ORDER BY s.total_count DESC, s.organization_id) LOOP
            run_case('&PERIOD', o.organization_id, '__TOTAL_ALL__', '&ORDER');
        END LOOP;
        print_totals('ledger '||g_ledger||' &PERIOD');
    END LOOP;
    -- B3b. Spot cases: single categories with volume, the other Total buttons,
    -- DEC-2026 (open month, has Required rows incl. MMT and shipping) and the
    -- empty paths (unknown organization, unknown period).
    IF '&SPOT' = 'Y' THEN
        reset_totals;
        run_case('NOV-2026', 10923, 'Pending Receiving',                 '&ORDER');
        run_case('NOV-2026', 37224, 'Pending Shop Floor Move',           '&ORDER');
        run_case('NOV-2026', 17370, 'Pending Material',                  '&ORDER');
        run_case('NOV-2026', 21417, '__TOTAL_RECOMMENDED__',             '&ORDER');
        run_case('NOV-2026', 7562,  '__TOTAL_RECOMMENDED__',             '&ORDER');
        run_case('NOV-2026', 10922, '__TOTAL_REQUIRED__',                '&ORDER');
        run_case('NOV-2026', 37224, 'Uncosted Material/WSM',             '&ORDER');
        run_case('NOV-2026', 37224, 'Unprocessed Shipping Transactions', '&ORDER');
        run_case('DEC-2026', 42521, '__TOTAL_REQUIRED__',                '&ORDER');
        run_case('DEC-2026', 42399, '__TOTAL_REQUIRED__',                '&ORDER');
        run_case('DEC-2026', 45204, '__TOTAL_REQUIRED__',                '&ORDER');
        run_case('DEC-2026', 42521, '__TOTAL_ALL__',                     '&ORDER');
        run_case('DEC-2026', 10923, '__TOTAL_ALL__',                     '&ORDER');
        run_case('OCT-2026', 37224, '__TOTAL_ALL__',                     '&ORDER');
        run_case('NOV-2026', 999999999, '__TOTAL_ALL__',                 '&ORDER');  -- unknown org: 0 rows in both
        run_case('NOV-2099', 37224, '__TOTAL_ALL__',                     '&ORDER');  -- unknown period: 0 rows in both
        print_totals('spot');
    END IF;
END;
/
exit

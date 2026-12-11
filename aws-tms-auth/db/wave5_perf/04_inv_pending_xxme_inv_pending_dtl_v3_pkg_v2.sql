-- =============================================================================
-- Wave 5 perf, target inv_pending (Page 61 "Transaction Details" pane)
-- New object: XXME_INV_PENDING_DTL_V3_PKG_V2  (128-only; 115 keeps XXME_INV_PENDING_DTL_V3_PKG)
--
-- Same public signature and same SQL types as XXME_INV_PENDING_DTL_V3_PKG:
--   get_details(p_period_name, p_organization_id, p_transaction_type, p_db_link)
--     RETURN xxme_inv_pending_dtl_row_nt PIPELINED
--
-- What changed versus XXME_INV_PENDING_DTL_V3_PKG (see 04_inv_pending_FINDINGS.md):
--   1. The GL period window is resolved ONCE in PL/SQL (plain equality on
--      gl_periods, no ":p IS NULL OR ..." predicate) and inlined as validated
--      TO_DATE literals. The old "cal" and "uncosted_mmt" CTEs carried
--      MATERIALIZE hints. They were materialised as LOCAL temp tables, which
--      made every category statement a distributed join that ran on the APEX
--      side and sent the mtl_transaction_types / mtl_system_items_b /
--      fnd_lookup_values_vl scalar subqueries over the link row by row.
--      Every object in the new statement is @ADG, so the whole statement,
--      scalar subqueries included, runs on the standby.
--   2. The organization is a bind variable (:b_org, native dynamic SQL, one
--      USING argument per occurrence) instead of a literal, so the cursor is
--      shared across organizations. The old code hard parsed 1 to 10
--      distributed statements per new organization (5 to 30 s on a first
--      click). It is a plain equality bind with no OR, so pushdown still works.
--   3. The organization name is read ONCE from org_organization_definitions
--      (a heavy multi-table view) instead of joining that view inside every
--      branch. With a bind organization, the view inside the RTI branch gave
--      a 5 to 9 s plan for Moses Lake (20,273 RTI rows); without it, 0.6 to 1 s.
--      Each branch still joins org_acct_periods, so period columns, the
--      period date window and the multi-period behaviour are unchanged.
--      No ood row means no rows, exactly as the old inner join did.
--   4. A "Total" drill (__TOTAL_REQUIRED__ / __TOTAL_RECOMMENDED__ /
--      __TOTAL_ALL__) runs ONE statement (UNION ALL of the categories)
--      instead of one statement per category (up to 10 round trips).
--      ORDER BY display_seq, period_name, transaction_date returns the rows in
--      the same order as the old per-category loop.
--   5. Every branch keeps the old filters (status, costed_flag, destination
--      type, LCM / EAM flags on mtl_parameters, shipping joins and DISTINCT).
--
-- Compile on APEXQ_AWS as GL_ACCOUNTS. Not compiled by the author (read-only rule).
-- =============================================================================
set define off

CREATE OR REPLACE PACKAGE xxme_inv_pending_dtl_v3_pkg_v2 AUTHID DEFINER AS
    FUNCTION get_details(p_period_name IN VARCHAR2,p_organization_id IN NUMBER,p_transaction_type IN VARCHAR2,p_db_link IN VARCHAR2 DEFAULT NULL)
      RETURN xxme_inv_pending_dtl_row_nt PIPELINED;
END xxme_inv_pending_dtl_v3_pkg_v2;
/

CREATE OR REPLACE PACKAGE BODY xxme_inv_pending_dtl_v3_pkg_v2 AS
-- BEGIN SHARED (the bench 04_inv_pending_bench.sql embeds this block verbatim)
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
-- END SHARED

    FUNCTION get_details (
        p_period_name      IN VARCHAR2,
        p_organization_id IN NUMBER,
        p_transaction_type IN VARCHAR2,
        p_db_link          IN VARCHAR2
    ) RETURN xxme_inv_pending_dtl_row_nt PIPELINED
    IS
-- BEGIN GET_DETAILS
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
                RETURN;   -- old code: empty "cal" CTE, so no rows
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
            RETURN;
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
                    PIPE ROW(xxme_inv_pending_dtl_row_ot(
                        l_org_id, l_periods(i), l_period_starts(i), l_close_dates(i),
                        l_org_names(k), l_types(i), l_txn_dates(i), l_resolutions(i),
                        l_refs(i), l_ref_ids(i), l_type_names(i), l_items(i)
                    ));
                END LOOP;
            END LOOP;
        END LOOP;
        CLOSE l_rc;
        l_open := FALSE;
        RETURN;
    EXCEPTION
        WHEN NO_DATA_NEEDED THEN
            IF l_open THEN CLOSE l_rc; END IF;
            RETURN;
        WHEN OTHERS THEN
            IF l_open THEN CLOSE l_rc; END IF;
            RAISE;
-- END GET_DETAILS
    END get_details;
END xxme_inv_pending_dtl_v3_pkg_v2;
/
show errors package xxme_inv_pending_dtl_v3_pkg_v2
show errors package body xxme_inv_pending_dtl_v3_pkg_v2

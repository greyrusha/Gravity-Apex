-- =============================================================================
-- Wave 5 perf, target inv_pending (Pages 61 and 62)
-- New object: XXME_INV_PENDING_UI_PKG_V2  (128-only; 115 keeps XXME_INV_PENDING_UI_PKG)
--
-- Byte-for-byte copy of the live XXME_INV_PENDING_UI_PKG (body last compiled
-- 2026-11-20 17:16) with exactly two kinds of change:
--   * the package name (spec, body, END labels);
--   * details_sql now returns a query over
--     xxme_inv_pending_dtl_v3_pkg_v2.get_details instead of
--     xxme_inv_pending_dtl_v3_pkg.get_details.
-- Same public signatures. summary_sql, export_accepted_summary_xlsx and
-- capture_p62_snapshot still call XXME_INV_PENDING_PERIOD_PKG.get_summary and
-- XXINV128_PERIOD_PENDING_PKG.get_required_details unchanged: both were
-- measured fast (see 04_inv_pending_FINDINGS.md).
-- All validation (run-id format, approved source ADG, period regex,
-- resolution list, category list, org/ledger ownership check for Page 62,
-- ledger scope 1003/5001/10001) is unchanged.
--
-- Compile order: 04_inv_pending_xxme_inv_pending_dtl_v3_pkg_v2.sql first
-- (details_sql only names it inside a string, so this compiles either way,
-- but the region fails at run time until DTL_V3_PKG_V2 exists).
-- Not compiled by the author (read-only rule).
-- =============================================================================
set define off

CREATE OR REPLACE PACKAGE xxme_inv_pending_ui_pkg_v2 AUTHID DEFINER AS
  PROCEDURE initialize_panes;
  PROCEDURE set_context;
  FUNCTION summary_sql RETURN VARCHAR2;
  FUNCTION details_sql RETURN VARCHAR2;
  PROCEDURE export_accepted_summary_xlsx;
  PROCEDURE capture_p62_snapshot (
    p_db_link IN VARCHAR2 DEFAULT 'ADG'
  );
END xxme_inv_pending_ui_pkg_v2;
/

CREATE OR REPLACE PACKAGE BODY xxme_inv_pending_ui_pkg_v2 AS
  PROCEDURE validate_run_header (
    p_run_id     IN  VARCHAR2,
    p_period     OUT VARCHAR2,
    p_source     OUT VARCHAR2,
    p_resolution OUT VARCHAR2
  ) IS
  BEGIN
    IF p_run_id IS NULL OR NOT REGEXP_LIKE(p_run_id, '^[0-9A-F]{32}$', 'c') THEN
      RAISE_APPLICATION_ERROR(-20163, 'Invalid run context. Run Analysis again.');
    END IF;
    BEGIN
      SELECT c001, c002, c003
        INTO p_period, p_source, p_resolution
        FROM apex_collections
       WHERE collection_name = 'P61RUN_' || p_run_id
         AND seq_id = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20163, 'This run has expired. Run Analysis again.');
    END;
    IF p_source IS NULL
       OR p_source NOT IN ('ADG')
       OR p_period IS NULL
       OR NOT REGEXP_LIKE(p_period, '^(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)-[0-9]{4}$', 'c')
       OR p_resolution IS NULL
       OR p_resolution NOT IN ('REQUIRED', 'RECOMMENDED', 'ALL')
    THEN
      RAISE_APPLICATION_ERROR(-20163, 'Invalid accepted run. Run Analysis again.');
    END IF;
  END validate_run_header;
  PROCEDURE initialize_panes IS
    PROCEDURE put (
      p_name  IN VARCHAR2,
      p_value IN VARCHAR2
    ) IS
    BEGIN
      apex_util.set_session_state(p_name => p_name, p_value => p_value, p_commit => FALSE);
    END put;
  BEGIN
    put('P61_RUN_ID',         NULL);
    put('P61_READY',          'N');
    put('P61_ORG_ID',         NULL);
    put('P61_TXN_TYPE',       NULL);
    put('P61_RUN_PERIOD',     NULL);
    put('P61_RUN_SOURCE',     NULL);
    put('P61_RUN_RESOLUTION', NULL);
  END initialize_panes;
  PROCEDURE set_context IS
    l_action         VARCHAR2(20)  := apex_application.g_x01;
    l_period         VARCHAR2(15)  := UPPER(TRIM(apex_application.g_x02));
    l_source         VARCHAR2(30)  := UPPER(TRIM(apex_application.g_x03));
    l_org_text       VARCHAR2(30)  := apex_application.g_x04;
    l_type           VARCHAR2(80)  := apex_application.g_x05;
    l_resolution     VARCHAR2(20)  := UPPER(TRIM(apex_application.g_x06));
    l_previous_id    VARCHAR2(32)  := UPPER(apex_application.g_x07);
    l_run_id         VARCHAR2(32);
    l_collection     VARCHAR2(255);
    l_org            NUMBER;
    l_saved_period   VARCHAR2(15);
    l_saved_source   VARCHAR2(30);
    l_saved_res      VARCHAR2(20);
    l_created        BOOLEAN       := FALSE;
    l_requested_type VARCHAR2(80);
  BEGIN
    IF l_action IS NULL OR l_action NOT IN ('RUN', 'DETAIL') THEN
      RAISE_APPLICATION_ERROR(-20166, 'Unsupported report request.');
    END IF;
    IF l_source IS NULL OR l_source NOT IN ('ADG') THEN
      RAISE_APPLICATION_ERROR(-20161, 'Select an approved database source.');
    END IF;
    IF l_period IS NULL
       OR NOT REGEXP_LIKE(l_period, '^(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)-[0-9]{4}$', 'c')
    THEN
      RAISE_APPLICATION_ERROR(-20162, 'Select an accounting period.');
    END IF;
    IF l_resolution IS NULL OR l_resolution NOT IN ('REQUIRED', 'RECOMMENDED', 'ALL') THEN
      RAISE_APPLICATION_ERROR(-20167, 'Select Required, Recommended or All.');
    END IF;
    IF l_action = 'RUN' THEN
      l_run_id := RAWTOHEX(SYS_GUID());
      l_collection := 'P61RUN_' || l_run_id;
      apex_collection.create_collection(p_collection_name => l_collection);
      l_created := TRUE;
      apex_collection.add_member(
        p_collection_name => l_collection,
        p_c001            => l_period,
        p_c002            => l_source,
        p_c003            => l_resolution,
        p_d001            => SYSDATE
      );
      apex_collection.add_member(
        p_collection_name => l_collection,
        p_c050            => 'DETAIL_SELECTION'
      );
      l_org  := NULL;
      l_type := NULL;
    ELSE
      IF l_previous_id IS NULL OR NOT REGEXP_LIKE(l_previous_id, '^[0-9A-F]{32}$', 'c') THEN
        RAISE_APPLICATION_ERROR(-20163, 'Run Analysis before selecting a count.');
      END IF;
      l_run_id := l_previous_id;
      l_collection := 'P61RUN_' || l_run_id;
      BEGIN
        SELECT c001, c002, c003
          INTO l_saved_period, l_saved_source, l_saved_res
          FROM apex_collections
         WHERE collection_name = l_collection
           AND seq_id = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          RAISE_APPLICATION_ERROR(-20163, 'This run has expired. Run Analysis again.');
      END;
      IF l_period <> l_saved_period
         OR l_source <> l_saved_source
         OR l_resolution <> l_saved_res
      THEN
        RAISE_APPLICATION_ERROR(-20163, 'The selected count does not belong to this run. Run Analysis again.');
      END IF;
      IF l_org_text IS NULL OR NOT REGEXP_LIKE(l_org_text, '^[0-9]{1,18}$', 'c') THEN
        RAISE_APPLICATION_ERROR(-20164, 'Invalid inventory organization.');
      END IF;
      l_org := TO_NUMBER(l_org_text);
      l_requested_type := l_type;
      IF l_requested_type = 'Total' THEN
        l_type := CASE l_resolution
                    WHEN 'REQUIRED'    THEN '__TOTAL_REQUIRED__'
                    WHEN 'RECOMMENDED' THEN '__TOTAL_RECOMMENDED__'
                    ELSE '__TOTAL_ALL__'
                  END;
      ELSIF l_requested_type IN (
        'Unprocessed Material', 'Uncosted Material/WSM', 'Pending WIP Costing',
        'Pending WSM Interface', 'Pending LCM Interface', 'Unprocessed Shipping Transactions',
        'Pending Receiving', 'Pending Material', 'Pending Shop Floor Move', 'Incomplete Work Orders'
      ) THEN
        l_type := l_requested_type;
      ELSE
        RAISE_APPLICATION_ERROR(-20165, 'Invalid transaction category.');
      END IF;
      IF l_org <= 0 THEN
        RAISE_APPLICATION_ERROR(-20164, 'Invalid inventory organization.');
      END IF;
      IF (l_resolution = 'REQUIRED' AND l_type IN (
            'Pending Receiving', 'Pending Material', 'Pending Shop Floor Move', 'Incomplete Work Orders'))
         OR (l_resolution = 'RECOMMENDED' AND l_type IN (
            'Unprocessed Material', 'Uncosted Material/WSM', 'Pending WIP Costing',
            'Pending WSM Interface', 'Pending LCM Interface', 'Unprocessed Shipping Transactions'))
      THEN
        RAISE_APPLICATION_ERROR(-20168, 'Transaction type is outside the selected resolution.');
      END IF;
      apex_ir.reset_report(p_page_id => 61, p_region_static_id => 'pending-details');
      apex_collection.update_member(
        p_collection_name => l_collection,
        p_seq             => 2,
        p_c001            => l_type,
        p_n001            => l_org,
        p_c050            => 'DETAIL_SELECTION'
      );
    END IF;
    IF l_action = 'RUN'
       AND REGEXP_LIKE(l_previous_id, '^[0-9A-F]{32}$', 'c')
       AND l_previous_id <> l_run_id
    THEN
      IF apex_collection.collection_exists(p_collection_name => 'P61RUN_' || l_previous_id) THEN
        apex_collection.delete_collection(p_collection_name => 'P61RUN_' || l_previous_id);
      END IF;
    END IF;
    apex_json.open_object;
    apex_json.write('ok',         TRUE);
    apex_json.write('version',    'P61_SERVER_CONTEXT_V1');
    apex_json.write('action',     l_action);
    apex_json.write('run_id',     l_run_id);
    apex_json.write('ready',      'Y');
    apex_json.write('period',     l_period);
    apex_json.write('source',     l_source);
    apex_json.write('resolution', l_resolution);
    apex_json.write('org',        TO_CHAR(l_org, 'FM99999999999999999990'));
    apex_json.write('type',       l_requested_type);
    apex_json.close_object;
  EXCEPTION
    WHEN OTHERS THEN
      IF l_created AND apex_collection.collection_exists(p_collection_name => l_collection) THEN
        apex_collection.delete_collection(p_collection_name => l_collection);
      END IF;
      apex_json.open_object;
      apex_json.write('ok', FALSE);
      apex_json.write(
        'message',
        CASE
          WHEN SQLCODE BETWEEN -20999 AND -20000 THEN SUBSTR(SQLERRM, 12)
          ELSE 'Unable to prepare the report. Check the APEX debug log.'
        END
      );
      apex_json.close_object;
  END set_context;
  FUNCTION summary_sql RETURN VARCHAR2 IS
    l_run_id     VARCHAR2(32) := UPPER(apex_util.get_session_state('P61_RUN_ID'));
    l_period     VARCHAR2(15);
    l_source     VARCHAR2(30);
    l_resolution VARCHAR2(20);
  BEGIN
    IF l_run_id IS NULL THEN
      RETURN q'~select cast(null as varchar2(30)) organization_code,
       cast(null as varchar2(240)) organization_name,
       cast(null as varchar2(4000)) unprocessed_material_count,
       cast(null as varchar2(4000)) uncosted_material_wsm_count,
       cast(null as varchar2(4000)) pending_wip_costing_count,
       cast(null as varchar2(4000)) pending_wsm_interface_count,
       cast(null as varchar2(4000)) pending_lcm_interface_count,
       cast(null as varchar2(4000)) unprocessed_shipping_count,
       cast(null as varchar2(4000)) pending_receiving_count,
       cast(null as varchar2(4000)) pending_material_count,
       cast(null as varchar2(4000)) pending_shop_floor_move_count,
       cast(null as varchar2(4000)) incomplete_work_orders_count,
       cast(null as varchar2(4000)) total_count from dual where 1=0~';
    END IF;
    validate_run_header(
      p_run_id     => l_run_id,
      p_period     => l_period,
      p_source     => l_source,
      p_resolution => l_resolution
    );
    RETURN q'~select s.organization_code, s.organization_name,
       case when ctx.resolution = 'RECOMMENDED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.unprocessed_material_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Unprocessed Material') ||
         '" aria-label="' || apex_escape.html_attribute('Unprocessed Material for ' || s.organization_name) || '">' ||
         to_char(s.unprocessed_material_count,'FM999G999G999G999G990') || '</button>'
       else '0' end unprocessed_material_count,
       case when ctx.resolution = 'RECOMMENDED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.uncosted_material_wsm_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Uncosted Material/WSM') ||
         '" aria-label="' || apex_escape.html_attribute('Uncosted Material/WSM for ' || s.organization_name) || '">' ||
         to_char(s.uncosted_material_wsm_count,'FM999G999G999G999G990') || '</button>'
       else '0' end uncosted_material_wsm_count,
       case when ctx.resolution = 'RECOMMENDED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.pending_wip_costing_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Pending WIP Costing') ||
         '" aria-label="' || apex_escape.html_attribute('Pending WIP Costing for ' || s.organization_name) || '">' ||
         to_char(s.pending_wip_costing_count,'FM999G999G999G999G990') || '</button>'
       else '0' end pending_wip_costing_count,
       case when ctx.resolution = 'RECOMMENDED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.pending_wsm_interface_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Pending WSM Interface') ||
         '" aria-label="' || apex_escape.html_attribute('Pending WSM Interface for ' || s.organization_name) || '">' ||
         to_char(s.pending_wsm_interface_count,'FM999G999G999G999G990') || '</button>'
       else '0' end pending_wsm_interface_count,
       case when ctx.resolution = 'RECOMMENDED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.pending_lcm_interface_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Pending LCM Interface') ||
         '" aria-label="' || apex_escape.html_attribute('Pending LCM Interface for ' || s.organization_name) || '">' ||
         to_char(s.pending_lcm_interface_count,'FM999G999G999G999G990') || '</button>'
       else '0' end pending_lcm_interface_count,
       case when ctx.resolution = 'RECOMMENDED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.unprocessed_shipping_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Unprocessed Shipping Transactions') ||
         '" aria-label="' || apex_escape.html_attribute('Unprocessed Shipping Transactions for ' || s.organization_name) || '">' ||
         to_char(s.unprocessed_shipping_count,'FM999G999G999G999G990') || '</button>'
       else '0' end unprocessed_shipping_count,
       case when ctx.resolution = 'REQUIRED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.pending_receiving_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Pending Receiving') ||
         '" aria-label="' || apex_escape.html_attribute('Pending Receiving for ' || s.organization_name) || '">' ||
         to_char(s.pending_receiving_count,'FM999G999G999G999G990') || '</button>'
       else '0' end pending_receiving_count,
       case when ctx.resolution = 'REQUIRED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.pending_material_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Pending Material') ||
         '" aria-label="' || apex_escape.html_attribute('Pending Material for ' || s.organization_name) || '">' ||
         to_char(s.pending_material_count,'FM999G999G999G999G990') || '</button>'
       else '0' end pending_material_count,
       case when ctx.resolution = 'REQUIRED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.pending_shop_floor_move_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Pending Shop Floor Move') ||
         '" aria-label="' || apex_escape.html_attribute('Pending Shop Floor Move for ' || s.organization_name) || '">' ||
         to_char(s.pending_shop_floor_move_count,'FM999G999G999G999G990') || '</button>'
       else '0' end pending_shop_floor_move_count,
       case when ctx.resolution = 'REQUIRED' then '<span title="Not included by Resolution filter">&mdash;</span>'
       when s.incomplete_work_orders_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="' || apex_escape.html_attribute('Incomplete Work Orders') ||
         '" aria-label="' || apex_escape.html_attribute('Incomplete Work Orders for ' || s.organization_name) || '">' ||
         to_char(s.incomplete_work_orders_count,'FM999G999G999G999G990') || '</button>'
       else '0' end incomplete_work_orders_count,
       case when s.total_count > 0 then
         '<button type="button" class="p61-count" data-org-id="' ||
         to_char(s.organization_id,'FM99999999999999999990') ||
         '" data-org-name="' || apex_escape.html_attribute(s.organization_name) ||
         '" data-type="Total" aria-label="' ||
         apex_escape.html_attribute('Total for ' || s.organization_name) || '">' ||
         to_char(s.total_count,'FM999G999G999G999G990') || '</button>'
       else '0' end total_count
  from (select /*+ NO_MERGE */ c001 as period_name, c002 as db_link, c003 as resolution
          from apex_collections
         where collection_name = 'P61RUN_' || upper(:P61_RUN_ID)
           and seq_id = 1) ctx,
       table(xxme_inv_pending_period_pkg.get_summary(ctx.period_name, ctx.db_link, ctx.resolution)) s
 where s.total_count > 0
 order by s.organization_name, s.organization_code~';
  END summary_sql;
  FUNCTION details_sql RETURN VARCHAR2 IS
    l_run_id     VARCHAR2(32) := UPPER(apex_util.get_session_state('P61_RUN_ID'));
    l_period     VARCHAR2(15);
    l_source     VARCHAR2(30);
    l_resolution VARCHAR2(20);
    l_org        NUMBER;
    l_type       VARCHAR2(80);
  BEGIN
    IF l_run_id IS NULL THEN
      RETURN q'~select cast(null as number) organization_id,
       cast(null as varchar2(15)) period_name,
       cast(null as date) period_start_date,
       cast(null as date) schedule_close_date,
       cast(null as varchar2(240)) organization_name,
       cast(null as varchar2(80)) transaction_type,
       cast(null as date) transaction_date,
       cast(null as varchar2(20)) resolution,
       cast(null as varchar2(40)) transaction_ref,
       cast(null as varchar2(240)) transaction_ref_id,
       cast(null as varchar2(240)) transaction_type_name,
       cast(null as varchar2(240)) item from dual where 1=0~';
    END IF;
    validate_run_header(
      p_run_id     => l_run_id,
      p_period     => l_period,
      p_source     => l_source,
      p_resolution => l_resolution
    );
    SELECT n001, c001
      INTO l_org, l_type
      FROM apex_collections
     WHERE collection_name = 'P61RUN_' || l_run_id
       AND seq_id = 2;
    IF l_org IS NULL AND l_type IS NULL THEN
      RETURN q'~select cast(null as number) organization_id,
       cast(null as varchar2(15)) period_name,
       cast(null as date) period_start_date,
       cast(null as date) schedule_close_date,
       cast(null as varchar2(240)) organization_name,
       cast(null as varchar2(80)) transaction_type,
       cast(null as date) transaction_date,
       cast(null as varchar2(20)) resolution,
       cast(null as varchar2(40)) transaction_ref,
       cast(null as varchar2(240)) transaction_ref_id,
       cast(null as varchar2(240)) transaction_type_name,
       cast(null as varchar2(240)) item from dual where 1=0~';
    END IF;
    IF l_org IS NULL
       OR l_org <= 0
       OR l_org <> TRUNC(l_org)
       OR l_type IS NULL
       OR l_type NOT IN (
         'Unprocessed Material', 'Uncosted Material/WSM', 'Pending WIP Costing',
         'Pending WSM Interface', 'Pending LCM Interface', 'Unprocessed Shipping Transactions',
         'Pending Receiving', 'Pending Material', 'Pending Shop Floor Move', 'Incomplete Work Orders',
         '__TOTAL_REQUIRED__', '__TOTAL_RECOMMENDED__', '__TOTAL_ALL__'
       )
    THEN
      RAISE_APPLICATION_ERROR(-20164, 'Select a valid exception count again.');
    END IF;
    IF (l_resolution = 'REQUIRED' AND (
          l_type IN ('Pending Receiving', 'Pending Material', 'Pending Shop Floor Move', 'Incomplete Work Orders')
          OR l_type IN ('__TOTAL_RECOMMENDED__', '__TOTAL_ALL__')))
       OR (l_resolution = 'RECOMMENDED' AND (
          l_type IN ('Unprocessed Material', 'Uncosted Material/WSM', 'Pending WIP Costing',
                     'Pending WSM Interface', 'Pending LCM Interface', 'Unprocessed Shipping Transactions')
          OR l_type IN ('__TOTAL_REQUIRED__', '__TOTAL_ALL__')))
       OR (l_resolution = 'ALL' AND l_type IN ('__TOTAL_REQUIRED__', '__TOTAL_RECOMMENDED__'))
    THEN
      RAISE_APPLICATION_ERROR(-20168, 'Selected category does not belong to the accepted Resolution.');
    END IF;
    RETURN q'~select d.organization_id, d.period_name, d.period_start_date, d.schedule_close_date,
       d.organization_name, d.transaction_type, d.transaction_date, d.resolution,
       d.transaction_ref, d.transaction_ref_id, d.transaction_type_name, d.item
  from (select /*+ NO_MERGE */ c001 as period_name, c002 as db_link
          from apex_collections
         where collection_name = 'P61RUN_' || upper(:P61_RUN_ID)
           and seq_id = 1) ctx1,
       (select /*+ NO_MERGE */ n001 as org_id, c001 as txn_type
          from apex_collections
         where collection_name = 'P61RUN_' || upper(:P61_RUN_ID)
           and seq_id = 2) ctx2,
       table(xxme_inv_pending_dtl_v3_pkg_v2.get_details(
         ctx1.period_name, ctx2.org_id, ctx2.txn_type, ctx1.db_link)) d~';
  END details_sql;
  PROCEDURE export_accepted_summary_xlsx IS
    l_run_id     VARCHAR2(32) := UPPER(apex_util.get_session_state('P61_RUN_ID'));
    l_period     VARCHAR2(15);
    l_source     VARCHAR2(30);
    l_resolution VARCHAR2(20);
    l_sql        VARCHAR2(32767);
    l_params     apex_exec.t_parameters;
    l_context    apex_exec.t_context;
    l_export     apex_data_export.t_export;
    l_open       BOOLEAN := FALSE;
    l_filename   VARCHAR2(255);
  BEGIN
    IF l_run_id IS NULL OR NOT REGEXP_LIKE(l_run_id, '^[0-9A-F]{32}$', 'c') THEN
      RAISE_APPLICATION_ERROR(-20163, 'Run Analysis before exporting the summary.');
    END IF;
    validate_run_header(
      p_run_id     => l_run_id,
      p_period     => l_period,
      p_source     => l_source,
      p_resolution => l_resolution
    );
    l_sql := q'~select s.organization_code "Org Code", s.organization_name "Inventory Organization",
       case when :R in ('REQUIRED','ALL') then s.unprocessed_material_count end "Unprocessed Material",
       case when :R in ('REQUIRED','ALL') then s.uncosted_material_wsm_count end "Uncosted Material/WSM",
       case when :R in ('REQUIRED','ALL') then s.pending_wip_costing_count end "Pending WIP Costing",
       case when :R in ('REQUIRED','ALL') then s.pending_wsm_interface_count end "Pending WSM Interface",
       case when :R in ('REQUIRED','ALL') then s.pending_lcm_interface_count end "Pending LCM Interface",
       case when :R in ('REQUIRED','ALL') then s.unprocessed_shipping_count end "Unprocessed Shipping Transactions",
       case when :R in ('RECOMMENDED','ALL') then s.pending_receiving_count end "Pending Receiving",
       case when :R in ('RECOMMENDED','ALL') then s.pending_material_count end "Pending Material",
       case when :R in ('RECOMMENDED','ALL') then s.pending_shop_floor_move_count end "Pending Shop Floor Move",
       case when :R in ('RECOMMENDED','ALL') then s.incomplete_work_orders_count end "Incomplete Work Orders",
       s.total_count "Total"
  from table(xxme_inv_pending_period_pkg.get_summary(:P,:L,:R)) s
 where s.total_count>0 order by s.organization_name,s.organization_code~';
    apex_exec.add_parameter(l_params, 'P', l_period);
    apex_exec.add_parameter(l_params, 'L', l_source);
    apex_exec.add_parameter(l_params, 'R', l_resolution);
    l_context := apex_exec.open_query_context(
      p_location        => apex_exec.c_location_local_db,
      p_sql_query       => l_sql,
      p_sql_parameters  => l_params,
      p_auto_bind_items => FALSE
    );
    l_open := TRUE;
    l_filename := 'Inventory_Pending_' || l_period || '_' || l_source || '_' || l_resolution;
    l_export := apex_data_export.export(
      p_context   => l_context,
      p_format    => apex_data_export.c_format_xlsx,
      p_file_name => l_filename
    );
    apex_exec.close(l_context);
    l_open := FALSE;
    apex_data_export.download(p_export => l_export);
  EXCEPTION
    WHEN apex_application.e_stop_apex_engine THEN
      RAISE;
    WHEN OTHERS THEN
      IF l_open THEN
        apex_exec.close(l_context);
      END IF;
      RAISE;
  END export_accepted_summary_xlsx;
  PROCEDURE capture_p62_snapshot (
    p_db_link IN VARCHAR2 DEFAULT 'ADG'
  ) IS
    l_db_link         VARCHAR2(30) := xxme_db_source_pkg.normalize_db_link(p_db_link);
    l_period          VARCHAR2(15) := UPPER(TRIM(apex_util.get_session_state('P62_PERIOD_NAME')));
    l_org_text        VARCHAR2(30) := TRIM(apex_util.get_session_state('P62_ORG_ID'));
    l_offset_text     VARCHAR2(10) := TRIM(apex_util.get_session_state('P62_MONTH_OFFSET'));
    l_ledger_text     VARCHAR2(30) := TRIM(apex_util.get_session_state('P62_LEDGER_ID'));
    l_org             NUMBER;
    l_offset          NUMBER;
    l_ledger          NUMBER;
    l_cnt             NUMBER := 0;
    l_snapshot_id     VARCHAR2(32);
    l_collection_name VARCHAR2(255);
  BEGIN
    IF l_period IS NULL OR NOT REGEXP_LIKE(l_period, '^(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)-[0-9]{4}$', 'c') THEN
      RAISE_APPLICATION_ERROR(-20182, 'Select a valid inventory period from Period Status.');
    END IF;
    IF l_org_text IS NULL OR NOT REGEXP_LIKE(l_org_text, '^[0-9]{1,18}$', 'c') THEN
      RAISE_APPLICATION_ERROR(-20183, 'Select a valid inventory organization from Period Status.');
    END IF;
    IF l_offset_text IS NULL OR NOT REGEXP_LIKE(l_offset_text, '^-?[0-9]+$', 'c') THEN
      RAISE_APPLICATION_ERROR(-20184, 'The selected month is invalid.');
    END IF;
    IF l_ledger_text IS NULL OR NOT REGEXP_LIKE(l_ledger_text, '^[0-9]{1,18}$', 'c') THEN
      RAISE_APPLICATION_ERROR(-20185, 'The selected ledger is invalid.');
    END IF;
    l_org    := TO_NUMBER(l_org_text);
    l_offset := TO_NUMBER(l_offset_text);
    l_ledger := TO_NUMBER(l_ledger_text);
    IF l_ledger NOT IN (1003, 5001, 10001) THEN
      RAISE_APPLICATION_ERROR(-20185, 'The selected ledger is outside the Page 60 scope.');
    END IF;
    IF l_offset NOT IN (-3, -2, -1, 0, 1, 2, 3)
       OR l_period <> UPPER(TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), l_offset), 'MON-YYYY', 'NLS_DATE_LANGUAGE=English'))
    THEN
      RAISE_APPLICATION_ERROR(-20184, 'The selected month does not match Period Status.');
    END IF;
    EXECUTE IMMEDIATE
      'SELECT /*+ DRIVING_SITE(hoi_acct) */ COUNT(*) ' ||
      '  FROM apps.mtl_parameters@' || l_db_link || ' mp ' ||
      '  JOIN apps.hr_all_organization_units@' || l_db_link || ' haou ' ||
      '    ON haou.organization_id = mp.organization_id ' ||
      '  JOIN apps.hr_organization_information@' || l_db_link || ' hoi_inv ' ||
      '    ON hoi_inv.organization_id = mp.organization_id ' ||
      '   AND hoi_inv.org_information_context = ''CLASS'' ' ||
      '   AND hoi_inv.org_information1 = ''INV'' ' ||
      '   AND hoi_inv.org_information2 = ''Y'' ' ||
      '  JOIN apps.hr_organization_information@' || l_db_link || ' hoi_acct ' ||
      '    ON hoi_acct.organization_id = mp.organization_id ' ||
      '   AND hoi_acct.org_information_context = ''Accounting Information'' ' ||
      ' WHERE mp.organization_id = :b_org ' ||
      '   AND hoi_acct.org_information1 = TO_CHAR(:b_ledger) ' ||
      '   AND NVL(haou.date_to, SYSDATE) >= SYSDATE'
      INTO l_cnt
      USING l_org, l_ledger;
    IF l_cnt <> 1 THEN
      RAISE_APPLICATION_ERROR(-20185, 'The selected organization does not belong to the selected ledger.');
    END IF;
    l_snapshot_id     := RAWTOHEX(SYS_GUID());
    l_collection_name := 'P62DTL_' || l_snapshot_id;
    apex_collection.create_collection(p_collection_name => l_collection_name);
    FOR r IN (
      SELECT period_name, schedule_close_date, organization_name,
             transaction_type, transaction_date, resolution, transaction_ref,
             transaction_ref_id, transaction_type_name, item
        FROM TABLE(xxinv128_period_pending_pkg.get_required_details(l_period, l_org))
    ) LOOP
      apex_collection.add_member(
        p_collection_name => l_collection_name,
        p_c001            => r.period_name,
        p_d001            => r.schedule_close_date,
        p_c002            => r.organization_name,
        p_c003            => r.transaction_type,
        p_d002            => r.transaction_date,
        p_c004            => r.resolution,
        p_c005            => r.transaction_ref,
        p_c006            => r.transaction_ref_id,
        p_c007            => r.transaction_type_name,
        p_c008            => r.item
      );
    END LOOP;
    apex_util.set_session_state(
      p_name   => 'P62_SNAPSHOT_ID',
      p_value  => l_snapshot_id,
      p_commit => FALSE
    );
  EXCEPTION
    WHEN OTHERS THEN
      IF l_collection_name IS NOT NULL AND apex_collection.collection_exists(l_collection_name) THEN
        apex_collection.delete_collection(l_collection_name);
      END IF;
      apex_util.set_session_state(p_name => 'P62_SNAPSHOT_ID', p_value => NULL, p_commit => FALSE);
      RAISE;
  END capture_p62_snapshot;
END xxme_inv_pending_ui_pkg_v2;
/
show errors package xxme_inv_pending_ui_pkg_v2
show errors package body xxme_inv_pending_ui_pkg_v2

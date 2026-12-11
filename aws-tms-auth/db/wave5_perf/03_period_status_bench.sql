-- =====================================================================================
-- 03_period_status_bench.sql
-- Wave 5 perf, target "period_status": APEX apps 115/128, Page 60 (Period Status)
--   region "Period Status Matrix"            -> XXME_PERIOD_STATUS_PKG.get_period_matrix
--   region "Inventory Organization Details"  -> XXME_PERIOD_STATUS_PKG.get_inv_org_details
--
-- READ-ONLY harness. It runs only SELECTs (local and @ADG), SELECTs from the pipelined
-- functions, and anonymous PL/SQL blocks that read and print with dbms_output.
-- No DML, no DDL, no COMMIT, no procedure that writes.
--
-- Run (Git Bash), schema GL_ACCOUNTS on APEXQ_AWS:
--   cd <scratch dir> && export MSYS_NO_PATHCONV=1 && \
--   timeout 300 /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @03_period_status_bench.sql 2>&1 | grep -v '^WARNING'
--
-- Result on 2026-12-05 (see 03_period_status_FINDINGS.md): no candidate was needed, so
-- B1 compares the live package functions with the exact literal SQL text the package builds
-- (same parity checksum), and B2 to B6 time the pieces and the conditions used to try to
-- reproduce the reported slowness.
--
-- Sections
--   B0  context: clocks, object DDL times
--   B1  function vs literal-SQL baseline, NOV-2026 and DEC-2026, ledgers 1003/5001/10001,
--       2 runs each, rows + pending sum + checksum, PARITY flag
--   B2  component timings: each pending-event UNION branch, all events grouped (p),
--       org list + OAP without the pending join
--   B3  period sweep: offsets -24..+3, all 3 ledgers, hide flag alternating Y/N
--   B4  edge parameters: ledger 1001 / NULL ledger / NULL offset+link
--   B5  evidence: APEX activity log for p60, scheduler and EBS requests at the outliers
--   B6  historical reference: pre-wave-3 inline region SQL (binds, org_organization_definitions)
--       from aws-tms-auth/backups/wave3_pre_patch_apex/f115.sql, same NOV-2026 inputs
-- =====================================================================================
set define off
set sqlblanklines on
set serveroutput on size unlimited
set pagesize 300 linesize 250 feedback off timing on
alter session set nls_date_format='YYYY-MM-DD HH24:MI:SS';

prompt ===== B0 context
select to_char(systimestamp,'YYYY-MM-DD HH24:MI:SS TZR') apex_now from dual;
select to_char(sysdate,'YYYY-MM-DD HH24:MI:SS') ebs_now from dual@ADG;
col object_name format a28
select object_name, object_type, status, last_ddl_time
  from user_objects
 where object_name in ('XXME_PERIOD_STATUS_PKG','XXME_P60_INV_ORG_ROW_OT','XXME_P60_INV_ORG_ROW_NT',
                       'XXME_P60_MATRIX_ROW_OT','XXME_P60_MATRIX_ROW_NT','XXME_DB_SOURCE_PKG')
 order by 1,2;

prompt ===== B1 function vs literal SQL (the exact text the package builds), parity
prompt   cols: label | secs | rows | pending | checksum
declare
  -- verbatim copy of the dynamic SQL in XXME_PERIOD_STATUS_PKG.get_inv_org_details (live body, 2026-11-20 17:16)
  c_inv_tpl constant varchar2(32767) := q'~
SELECT /*+ DRIVING_SITE(mp) */
       gl.ledger_id,
       gp.period_name,
       mp.organization_id,
       mp.organization_code,
       haoutl.name AS organization_name,
       hou_tl.name AS operating_unit,
       oap.acct_period_id,
       NVL2(oap.acct_period_id,
            NVL2(oap.period_close_date,
                 DECODE(oap.open_flag, 'P', 'Pending Close', 'N', DECODE(oap.summarized_flag, 'N', 'Closed not Summarized', 'Closed'), 'Error'),
                 'Open'),
            'No Period') AS status,
       NVL2(oap.acct_period_id,
            NVL2(oap.period_close_date,
                 DECODE(oap.open_flag, 'P', 'FUTURE', 'N', 'CLOSED', 'UNKNOWN'),
                 'OPEN'),
            'NEVER') AS css,
       NVL(SUM(CASE
                 WHEN p.d >= TRUNC(oap.period_start_date)
                  AND p.d <  TRUNC(oap.schedule_close_date) + 1
                  AND oap.period_start_date < TRUNC(gp.end_date) + 1
                  AND oap.schedule_close_date >= TRUNC(gp.start_date)
                  AND p.d >= TRUNC(gp.start_date)
                  AND p.d <  TRUNC(gp.end_date) + 1
                 THEN p.n
               END), 0) AS pending,
       oap.schedule_close_date,
       oap.period_close_date
  FROM apps.gl_ledgers@ADG gl
  JOIN apps.gl_periods@ADG gp
    ON gp.period_set_name = gl.period_set_name
   AND gp.period_type = gl.accounted_period_type
   AND gp.adjustment_period_flag = 'N'
   AND __MONTH_START__ BETWEEN gp.start_date AND gp.end_date
  JOIN apps.hr_organization_information@ADG hoi_acct
    ON hoi_acct.org_information_context = 'Accounting Information'
   AND hoi_acct.org_information1 = TO_CHAR(gl.ledger_id)
  JOIN apps.mtl_parameters@ADG mp
    ON mp.organization_id = hoi_acct.organization_id
  JOIN apps.hr_all_organization_units@ADG haou
    ON haou.organization_id = mp.organization_id
   AND NVL(haou.date_to, __NOW__) >= __NOW__
  JOIN apps.hr_all_organization_units_tl@ADG haoutl
    ON haoutl.organization_id = mp.organization_id
   AND haoutl.language = 'US'
  JOIN apps.hr_organization_information@ADG hoi_inv
    ON hoi_inv.organization_id = mp.organization_id
   AND hoi_inv.org_information_context = 'CLASS'
   AND hoi_inv.org_information1 = 'INV'
   AND hoi_inv.org_information2 = 'Y'
  LEFT JOIN apps.hr_all_organization_units_tl@ADG hou_tl
    ON hou_tl.organization_id = CASE WHEN REGEXP_LIKE(hoi_acct.org_information3, '^[0-9]+$') THEN TO_NUMBER(hoi_acct.org_information3) END
   AND hou_tl.language = 'US'
  LEFT JOIN apps.org_acct_periods@ADG oap
    ON oap.organization_id = mp.organization_id
   AND oap.period_name = gp.period_name
  LEFT JOIN (
    SELECT e.organization_id, TRUNC(e.transaction_date) AS d, COUNT(*) AS n
      FROM (
        SELECT t.organization_id, t.transaction_date, 'MMTT' AS source_tag, TO_CHAR(t.transaction_temp_id) AS source_id
          FROM apps.mtl_material_transactions_temp@ADG t
         WHERE NVL(t.transaction_status, 0) <> 2
           AND t.organization_id IS NOT NULL
           AND t.transaction_date >= __MONTH_START__
           AND t.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT /*+ INDEX(m MTL_MATERIAL_TRANSACTIONS_N10) */
               m.organization_id, m.transaction_date, 'MMT', TO_CHAR(m.transaction_id)
          FROM apps.mtl_material_transactions@ADG m
         WHERE m.costed_flag IN ('N', 'E')
           AND m.organization_id IS NOT NULL
           AND m.transaction_date >= __MONTH_START__
           AND m.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT w.organization_id, w.transaction_date, 'WCTI', TO_CHAR(w.transaction_id)
          FROM apps.wip_cost_txn_interface@ADG w
         WHERE w.organization_id IS NOT NULL
           AND w.transaction_date >= __MONTH_START__
           AND w.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT s.organization_id, s.transaction_date, 'WSMSM', TO_CHAR(s.transaction_id)
          FROM apps.wsm_split_merge_txn_interface@ADG s
         WHERE s.process_status <> 4
           AND s.organization_id IS NOT NULL
           AND s.transaction_date >= __MONTH_START__
           AND s.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT s.organization_id, s.transaction_date, 'WSMLM', TO_CHAR(s.transaction_id)
          FROM apps.wsm_lot_move_txn_interface@ADG s
         WHERE s.status <> 4
           AND s.organization_id IS NOT NULL
           AND s.transaction_date >= __MONTH_START__
           AND s.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT s.organization_id, s.transaction_date, 'WSMLS', TO_CHAR(s.transaction_id)
          FROM apps.wsm_lot_split_merges_interface@ADG s
         WHERE s.process_status <> 4
           AND s.organization_id IS NOT NULL
           AND s.transaction_date >= __MONTH_START__
           AND s.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT c.organization_id, c.transaction_date, 'LCM', TO_CHAR(c.transaction_id)
          FROM apps.cst_lc_adj_interface@ADG c
          JOIN apps.mtl_parameters@ADG mp2
            ON mp2.organization_id = c.organization_id
         WHERE mp2.lcm_enabled_flag = 'Y'
           AND c.organization_id IS NOT NULL
           AND c.transaction_date >= __MONTH_START__
           AND c.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT sh.organization_id, MIN(sh.transaction_date) AS transaction_date, 'SHIP', TO_CHAR(sh.delivery_id)
          FROM (
            SELECT /*+ LEADING(wts) USE_NL(wdl wnd wda wdd) */
                   wdd.organization_id AS organization_id, wts.actual_departure_date AS transaction_date, wnd.delivery_id
              FROM apps.wsh_trip_stops@ADG wts
              JOIN apps.wsh_delivery_legs@ADG wdl ON wdl.pick_up_stop_id = wts.stop_id
              JOIN apps.wsh_new_deliveries@ADG wnd ON wnd.delivery_id = wdl.delivery_id AND wnd.status_code IN ('CL', 'IT')
              JOIN apps.wsh_delivery_assignments@ADG wda ON wda.delivery_id = wnd.delivery_id AND (wda.type IN ('S', 'O') OR wda.type IS NULL)
              JOIN apps.wsh_delivery_details@ADG wdd ON wdd.delivery_detail_id = wda.delivery_detail_id AND wdd.source_code = 'OE' AND wdd.released_status = 'C' AND wdd.inv_interfaced_flag IN ('N', 'P')
              JOIN apps.org_acct_periods@ADG ship_oap ON ship_oap.organization_id = wdd.organization_id AND ship_oap.period_name = __PERIOD_LITERAL__
             WHERE wts.pending_interface_flag IN ('Y', 'P')
               AND wdd.organization_id IS NOT NULL
               AND ship_oap.period_start_date < __MONTH_END__
               AND ship_oap.schedule_close_date >= __MONTH_START__
               AND wts.actual_departure_date >= TRUNC(ship_oap.period_start_date)
               AND wts.actual_departure_date <  TRUNC(ship_oap.schedule_close_date) + 1
               AND wts.actual_departure_date >= __MONTH_START__
               AND wts.actual_departure_date <  __MONTH_END__
            UNION ALL
            SELECT /*+ LEADING(wts) USE_NL(wdl wnd wda wdd) */
                   pl.destination_organization_id AS organization_id, wts.actual_departure_date AS transaction_date, wnd.delivery_id
              FROM apps.wsh_trip_stops@ADG wts
              JOIN apps.wsh_delivery_legs@ADG wdl ON wdl.pick_up_stop_id = wts.stop_id
              JOIN apps.wsh_new_deliveries@ADG wnd ON wnd.delivery_id = wdl.delivery_id AND wnd.status_code IN ('CL', 'IT') AND wts.stop_location_id = wnd.initial_pickup_location_id
              JOIN apps.wsh_delivery_assignments@ADG wda ON wda.delivery_id = wnd.delivery_id
              JOIN apps.wsh_delivery_details@ADG wdd ON wdd.delivery_detail_id = wda.delivery_detail_id AND wdd.source_code = 'OE' AND wdd.released_status = 'C' AND wdd.inv_interfaced_flag IN ('N', 'P') AND wdd.source_document_type_id = 10
              JOIN apps.oe_order_lines_all@ADG oel ON oel.line_id = wdd.source_line_id
              JOIN apps.po_requisition_lines_all@ADG pl ON pl.requisition_line_id = oel.source_document_line_id AND pl.destination_organization_id <> pl.source_organization_id AND pl.destination_type_code = 'EXPENSE'
              JOIN apps.org_acct_periods@ADG ship_oap ON ship_oap.organization_id = pl.destination_organization_id AND ship_oap.period_name = __PERIOD_LITERAL__
             WHERE wts.pending_interface_flag IN ('Y', 'P')
               AND pl.destination_organization_id IS NOT NULL
               AND ship_oap.period_start_date < __MONTH_END__
               AND ship_oap.schedule_close_date >= __MONTH_START__
               AND wts.actual_departure_date >= TRUNC(ship_oap.period_start_date)
               AND wts.actual_departure_date <  TRUNC(ship_oap.schedule_close_date) + 1
               AND wts.actual_departure_date >= __MONTH_START__
               AND wts.actual_departure_date <  __MONTH_END__
            UNION ALL
            SELECT /*+ LEADING(wts) USE_NL(wdl wnd wda wdd) */
                   pl.destination_organization_id AS organization_id, wts.actual_departure_date AS transaction_date, wnd.delivery_id
              FROM apps.wsh_trip_stops@ADG wts
              JOIN apps.wsh_delivery_legs@ADG wdl ON wdl.pick_up_stop_id = wts.stop_id
              JOIN apps.wsh_new_deliveries@ADG wnd ON wnd.delivery_id = wdl.delivery_id AND wnd.status_code IN ('CL', 'IT') AND wts.stop_location_id = wnd.initial_pickup_location_id
              JOIN apps.wsh_delivery_assignments@ADG wda ON wda.delivery_id = wnd.delivery_id
              JOIN apps.wsh_delivery_details@ADG wdd ON wdd.delivery_detail_id = wda.delivery_detail_id AND wdd.source_code = 'OE' AND wdd.released_status = 'C' AND wdd.inv_interfaced_flag IN ('N', 'P') AND wdd.source_document_type_id = 10
              JOIN apps.oe_order_lines_all@ADG oel ON oel.line_id = wdd.source_line_id
              JOIN apps.po_requisition_lines_all@ADG pl ON pl.requisition_line_id = oel.source_document_line_id AND pl.destination_organization_id <> pl.source_organization_id AND pl.destination_type_code <> 'EXPENSE'
              JOIN apps.mtl_interorg_parameters@ADG mip ON mip.to_organization_id = pl.destination_organization_id AND mip.from_organization_id = pl.source_organization_id AND mip.intransit_type = 1
              JOIN apps.org_acct_periods@ADG ship_oap ON ship_oap.organization_id = pl.destination_organization_id AND ship_oap.period_name = __PERIOD_LITERAL__
             WHERE wts.pending_interface_flag IN ('Y', 'P')
               AND pl.destination_organization_id IS NOT NULL
               AND ship_oap.period_start_date < __MONTH_END__
               AND ship_oap.schedule_close_date >= __MONTH_START__
               AND wts.actual_departure_date >= TRUNC(ship_oap.period_start_date)
               AND wts.actual_departure_date <  TRUNC(ship_oap.schedule_close_date) + 1
               AND wts.actual_departure_date >= __MONTH_START__
               AND wts.actual_departure_date <  __MONTH_END__
          ) sh
         GROUP BY sh.organization_id, sh.delivery_id
      ) e
     GROUP BY e.organization_id, TRUNC(e.transaction_date)
  ) p
    ON p.organization_id = mp.organization_id
 WHERE gl.ledger_id = __LEDGER_ID__
   AND (__HIDE_FLAG__ <> 'Y' OR oap.acct_period_id IS NOT NULL)
 GROUP BY gl.ledger_id, gp.period_name, gp.start_date, gp.end_date,
          mp.organization_id, mp.organization_code, haoutl.name, hou_tl.name,
          oap.acct_period_id, oap.period_start_date, oap.open_flag, oap.summarized_flag,
          oap.schedule_close_date, oap.period_close_date
 ORDER BY mp.organization_code~';
  -- verbatim copy of the dynamic SQL in XXME_PERIOD_STATUS_PKG.get_period_matrix
  c_mat_tpl constant varchar2(32767) := q'~
SELECT y.seq,
       y.subledger,
       NVL(MAX(DECODE(y.ledger_id, 1003,  y.html)), '<span class="xxme-period-status xxme-period-status-UNKNOWN">Not Configured</span>') AS terex_us,
       NVL(MAX(DECODE(y.ledger_id, 5001,  y.html)), '<span class="xxme-period-status xxme-period-status-UNKNOWN">Not Configured</span>') AS terex_uk_120,
       NVL(MAX(DECODE(y.ledger_id, 10001, y.html)), '<span class="xxme-period-status xxme-period-status-UNKNOWN">Not Configured</span>') AS terex_ch
  FROM (
    SELECT x.seq,
           x.subledger,
           x.ledger_id,
           CASE
             WHEN x.seq = 5 THEN
               '<button type="button" class="xxme-inventory-drill" data-ledger-id="' || x.ledger_id ||
               '" data-ledger-name="' || apex_escape.html_attribute(x.ledger_name) ||
               '" aria-label="Show inventory organizations for ' || apex_escape.html_attribute(x.ledger_name) || '">'
           END ||
           '<span class="xxme-period-status xxme-period-status-' || x.css || '">' || apex_escape.html(x.label) || '</span>' ||
           CASE WHEN x.seq = 5 THEN '</button>' END AS html
      FROM (
        SELECT /*+ DRIVING_SITE(gl) */
               DECODE(fa.application_id, 101, 1, 200, 2, 222, 3, 201, 4) AS seq,
               DECODE(fa.application_id, 101, 'General Ledger', 200, 'Payables', 222, 'Receivables', 201, 'Purchasing') AS subledger,
               gl.ledger_id,
               gl.name AS ledger_name,
               NVL((
                 SELECT flv.meaning
                   FROM apps.fnd_lookup_values@ADG flv
                  WHERE flv.lookup_type = DECODE(fa.application_id, 200, 'CLOSING STATUS', 'CLOSING_STATUS')
                    AND flv.view_application_id = DECODE(fa.application_id, 200, 200, 222, 222, 101)
                    AND flv.lookup_code = gps.closing_status
                    AND flv.language = 'US'
                    AND flv.security_group_id = 0
               ), NVL(gps.closing_status, 'Not Configured')) AS label,
               DECODE(gps.closing_status, 'O', 'OPEN', 'C', 'CLOSED', 'P', 'PERMANENT', 'F', 'FUTURE', 'N', 'NEVER', 'W', 'FUTURE', 'UNKNOWN') AS css
          FROM apps.gl_ledgers@ADG gl
          CROSS JOIN apps.fnd_application@ADG fa
          LEFT JOIN (
            SELECT s.application_id, s.ledger_id, s.closing_status
              FROM apps.gl_period_statuses@ADG s
             WHERE s.application_id IN (101, 200, 222, 201)
               AND s.ledger_id IN (1003, 5001, 10001)
               AND NVL(s.adjustment_period_flag, 'N') = 'N'
               AND __MONTH_START__ BETWEEN s.start_date AND s.end_date
          ) gps
            ON gps.application_id = fa.application_id
           AND gps.ledger_id = gl.ledger_id
         WHERE gl.ledger_id IN (1003, 5001, 10001)
           AND fa.application_id IN (101, 200, 222, 201)
        UNION ALL
        SELECT 5,
               'Inventory Organizations',
               i.ledger_id,
               i.ledger_name,
               NVL(LISTAGG(CASE WHEN i.status IS NOT NULL THEN i.cnt || ' ' || i.status END, ' / ')
                     WITHIN GROUP (ORDER BY DECODE(i.status, 'Open', 1, 'Pending Close', 2, 'Closed not Summarized', 3, 'Closed', 4, 5)),
                   '0 Open') AS label,
               CASE
                 WHEN COUNT(i.status) = 0 THEN 'NEVER'
                 WHEN COUNT(i.status) = 1 THEN MAX(i.css)
                 ELSE 'MIXED'
               END AS css
          FROM (
            SELECT /*+ DRIVING_SITE(mp) */
                   gl.ledger_id,
                   gl.name AS ledger_name,
                   NVL2(oap.acct_period_id,
                        NVL2(oap.period_close_date,
                             DECODE(oap.open_flag, 'P', 'Pending Close', 'N', DECODE(oap.summarized_flag, 'N', 'Closed not Summarized', 'Closed'), 'Error'),
                             'Open'),
                        NULL) AS status,
                   NVL2(oap.acct_period_id,
                        NVL2(oap.period_close_date,
                             DECODE(oap.open_flag, 'P', 'FUTURE', 'N', 'CLOSED', 'UNKNOWN'),
                             'OPEN'),
                        NULL) AS css,
                   COUNT(*) AS cnt
              FROM apps.gl_ledgers@ADG gl
              JOIN apps.gl_periods@ADG gp
                ON gp.period_set_name = gl.period_set_name
               AND gp.period_type = gl.accounted_period_type
               AND gp.adjustment_period_flag = 'N'
               AND __MONTH_START__ BETWEEN gp.start_date AND gp.end_date
              JOIN apps.hr_organization_information@ADG hoi_acct
                ON hoi_acct.org_information_context = 'Accounting Information'
               AND hoi_acct.org_information1 = TO_CHAR(gl.ledger_id)
              JOIN apps.mtl_parameters@ADG mp
                ON mp.organization_id = hoi_acct.organization_id
              JOIN apps.hr_all_organization_units@ADG haou
                ON haou.organization_id = mp.organization_id
               AND NVL(haou.date_to, __NOW__) >= __NOW__
              JOIN apps.hr_organization_information@ADG hoi_inv
                ON hoi_inv.organization_id = mp.organization_id
               AND hoi_inv.org_information_context = 'CLASS'
               AND hoi_inv.org_information1 = 'INV'
               AND hoi_inv.org_information2 = 'Y'
              LEFT JOIN apps.org_acct_periods@ADG oap
                ON oap.organization_id = mp.organization_id
               AND oap.period_name = gp.period_name
             WHERE gl.ledger_id IN (1003, 5001, 10001)
             GROUP BY gl.ledger_id, gl.name,
                      NVL2(oap.acct_period_id,
                           NVL2(oap.period_close_date,
                                DECODE(oap.open_flag, 'P', 'Pending Close', 'N', DECODE(oap.summarized_flag, 'N', 'Closed not Summarized', 'Closed'), 'Error'),
                                'Open'),
                           NULL),
                      NVL2(oap.acct_period_id,
                           NVL2(oap.period_close_date,
                                DECODE(oap.open_flag, 'P', 'FUTURE', 'N', 'CLOSED', 'UNKNOWN'),
                                'OPEN'),
                           NULL)
          ) i
         GROUP BY i.ledger_id, i.ledger_name
      ) x
  ) y
 GROUP BY y.seq, y.subledger
 ORDER BY y.seq~';
  type t_num is table of number;
  l_ledgers t_num := t_num(1003, 5001, 10001);
  l_months  t_num := t_num(0, 1);   -- 0 = NOV-2026, 1 = DEC-2026
  l_ms      date;
  l_off     number;
  t0        pls_integer;
  n number; p number; c number; fn_c number; fn_n number; fn_p number;
  procedure pr(s varchar2) is begin dbms_output.put_line(s); end;
  function secs(t pls_integer) return varchar2 is
  begin return to_char((dbms_utility.get_time - t)/100, '990.00'); end;
  function build_inv(p_ledger number, p_ms date, p_hide varchar2) return varchar2 is
    l varchar2(32767) := c_inv_tpl;
  begin
    l := replace(l, '__MONTH_START__',    'DATE ' || dbms_assert.enquote_literal(to_char(p_ms, 'YYYY-MM-DD')));
    l := replace(l, '__MONTH_END__',      'DATE ' || dbms_assert.enquote_literal(to_char(add_months(p_ms,1), 'YYYY-MM-DD')));
    l := replace(l, '__NOW__',            'TO_DATE(' || dbms_assert.enquote_literal(to_char(sysdate, 'YYYY-MM-DD HH24:MI:SS')) || ',''YYYY-MM-DD HH24:MI:SS'')');
    l := replace(l, '__PERIOD_LITERAL__', dbms_assert.enquote_literal(upper(to_char(p_ms, 'MON-YYYY', 'NLS_DATE_LANGUAGE=English'))));
    l := replace(l, '__LEDGER_ID__',      to_char(p_ledger, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''));
    l := replace(l, '__HIDE_FLAG__',      dbms_assert.enquote_literal(p_hide));
    return l;
  end;
  function build_mat(p_ms date) return varchar2 is
    l varchar2(32767) := c_mat_tpl;
  begin
    l := replace(l, '__MONTH_START__', 'DATE ' || dbms_assert.enquote_literal(to_char(p_ms, 'YYYY-MM-DD')));
    l := replace(l, '__NOW__',         'TO_DATE(' || dbms_assert.enquote_literal(to_char(sysdate, 'YYYY-MM-DD HH24:MI:SS')) || ',''YYYY-MM-DD HH24:MI:SS'')');
    return l;
  end;
begin
  for m in 1 .. l_months.count loop
    l_ms  := add_months(date '2026-11-01', l_months(m));
    l_off := months_between(l_ms, trunc(sysdate, 'MM'));
    pr('--- ' || to_char(l_ms, 'MON-YYYY', 'NLS_DATE_LANGUAGE=English') || ' (offset ' || l_off || ')');
    -- matrix
    for r in 1 .. 2 loop
      t0 := dbms_utility.get_time;
      select count(*), nvl(sum(ora_hash(seq||'|'||subledger||'|'||terex_us||'|'||terex_uk_120||'|'||terex_ch)),0) into fn_n, fn_c
        from table(xxme_period_status_pkg.get_period_matrix(l_off, 'ADG'));
      pr(rpad('matrix   fn  run' || r, 22) || ' | ' || secs(t0) || ' | ' || fn_n || ' |   | ' || fn_c);
      t0 := dbms_utility.get_time;
      execute immediate 'select count(*), nvl(sum(ora_hash(seq||''|''||subledger||''|''||terex_us||''|''||terex_uk_120||''|''||terex_ch)),0) from (' || build_mat(l_ms) || ')' into n, c;
      pr(rpad('matrix   sql run' || r, 22) || ' | ' || secs(t0) || ' | ' || n || ' |   | ' || c ||
         ' | PARITY ' || case when n = fn_n and c = fn_c then 'OK' else 'MISMATCH' end);
    end loop;
    -- inventory organization details
    for i in 1 .. l_ledgers.count loop
      for r in 1 .. 2 loop
        t0 := dbms_utility.get_time;
        select count(*), nvl(sum(pending),0), nvl(sum(ora_hash(organization_id||'|'||organization_code||'|'||organization_name||'|'||operating_unit||'|'||acct_period_id||'|'||status||'|'||css||'|'||pending||'|'||to_char(schedule_close_date,'YYYYMMDDHH24MISS')||'|'||to_char(period_close_date,'YYYYMMDDHH24MISS')||'|'||period_name||'|'||ledger_id)),0) into fn_n, fn_p, fn_c
          from table(xxme_period_status_pkg.get_inv_org_details(l_ledgers(i), l_off, 'N', 'ADG'));
        pr(rpad('inv ' || l_ledgers(i) || ' fn  run' || r, 22) || ' | ' || secs(t0) || ' | ' || fn_n || ' | ' || fn_p || ' | ' || fn_c);
        t0 := dbms_utility.get_time;
        execute immediate 'select count(*), nvl(sum(pending),0), nvl(sum(ora_hash(organization_id||''|''||organization_code||''|''||organization_name||''|''||operating_unit||''|''||acct_period_id||''|''||status||''|''||css||''|''||pending||''|''||to_char(schedule_close_date,''YYYYMMDDHH24MISS'')||''|''||to_char(period_close_date,''YYYYMMDDHH24MISS'')||''|''||period_name||''|''||ledger_id)),0) from (' || build_inv(l_ledgers(i), l_ms, 'N') || ')' into n, p, c;
        pr(rpad('inv ' || l_ledgers(i) || ' sql run' || r, 22) || ' | ' || secs(t0) || ' | ' || n || ' | ' || p || ' | ' || c ||
           ' | PARITY ' || case when n = fn_n and p = fn_p and c = fn_c then 'OK' else 'MISMATCH (DEC is live data: re-run)' end);
      end loop;
    end loop;
  end loop;
end;
/

prompt ===== B2 component timings (pieces of get_inv_org_details, literal SQL)
declare
  c_inv_tpl constant varchar2(32767) := q'~
SELECT /*+ DRIVING_SITE(mp) */
       gl.ledger_id,
       gp.period_name,
       mp.organization_id,
       mp.organization_code,
       haoutl.name AS organization_name,
       hou_tl.name AS operating_unit,
       oap.acct_period_id,
       NVL2(oap.acct_period_id,
            NVL2(oap.period_close_date,
                 DECODE(oap.open_flag, 'P', 'Pending Close', 'N', DECODE(oap.summarized_flag, 'N', 'Closed not Summarized', 'Closed'), 'Error'),
                 'Open'),
            'No Period') AS status,
       NVL2(oap.acct_period_id,
            NVL2(oap.period_close_date,
                 DECODE(oap.open_flag, 'P', 'FUTURE', 'N', 'CLOSED', 'UNKNOWN'),
                 'OPEN'),
            'NEVER') AS css,
       NVL(SUM(CASE
                 WHEN p.d >= TRUNC(oap.period_start_date)
                  AND p.d <  TRUNC(oap.schedule_close_date) + 1
                  AND oap.period_start_date < TRUNC(gp.end_date) + 1
                  AND oap.schedule_close_date >= TRUNC(gp.start_date)
                  AND p.d >= TRUNC(gp.start_date)
                  AND p.d <  TRUNC(gp.end_date) + 1
                 THEN p.n
               END), 0) AS pending,
       oap.schedule_close_date,
       oap.period_close_date
  FROM apps.gl_ledgers@ADG gl
  JOIN apps.gl_periods@ADG gp
    ON gp.period_set_name = gl.period_set_name
   AND gp.period_type = gl.accounted_period_type
   AND gp.adjustment_period_flag = 'N'
   AND __MONTH_START__ BETWEEN gp.start_date AND gp.end_date
  JOIN apps.hr_organization_information@ADG hoi_acct
    ON hoi_acct.org_information_context = 'Accounting Information'
   AND hoi_acct.org_information1 = TO_CHAR(gl.ledger_id)
  JOIN apps.mtl_parameters@ADG mp
    ON mp.organization_id = hoi_acct.organization_id
  JOIN apps.hr_all_organization_units@ADG haou
    ON haou.organization_id = mp.organization_id
   AND NVL(haou.date_to, __NOW__) >= __NOW__
  JOIN apps.hr_all_organization_units_tl@ADG haoutl
    ON haoutl.organization_id = mp.organization_id
   AND haoutl.language = 'US'
  JOIN apps.hr_organization_information@ADG hoi_inv
    ON hoi_inv.organization_id = mp.organization_id
   AND hoi_inv.org_information_context = 'CLASS'
   AND hoi_inv.org_information1 = 'INV'
   AND hoi_inv.org_information2 = 'Y'
  LEFT JOIN apps.hr_all_organization_units_tl@ADG hou_tl
    ON hou_tl.organization_id = CASE WHEN REGEXP_LIKE(hoi_acct.org_information3, '^[0-9]+$') THEN TO_NUMBER(hoi_acct.org_information3) END
   AND hou_tl.language = 'US'
  LEFT JOIN apps.org_acct_periods@ADG oap
    ON oap.organization_id = mp.organization_id
   AND oap.period_name = gp.period_name
  LEFT JOIN (
    SELECT e.organization_id, TRUNC(e.transaction_date) AS d, COUNT(*) AS n
      FROM (
        SELECT t.organization_id, t.transaction_date, 'MMTT' AS source_tag, TO_CHAR(t.transaction_temp_id) AS source_id
          FROM apps.mtl_material_transactions_temp@ADG t
         WHERE NVL(t.transaction_status, 0) <> 2
           AND t.organization_id IS NOT NULL
           AND t.transaction_date >= __MONTH_START__
           AND t.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT /*+ INDEX(m MTL_MATERIAL_TRANSACTIONS_N10) */
               m.organization_id, m.transaction_date, 'MMT', TO_CHAR(m.transaction_id)
          FROM apps.mtl_material_transactions@ADG m
         WHERE m.costed_flag IN ('N', 'E')
           AND m.organization_id IS NOT NULL
           AND m.transaction_date >= __MONTH_START__
           AND m.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT w.organization_id, w.transaction_date, 'WCTI', TO_CHAR(w.transaction_id)
          FROM apps.wip_cost_txn_interface@ADG w
         WHERE w.organization_id IS NOT NULL
           AND w.transaction_date >= __MONTH_START__
           AND w.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT s.organization_id, s.transaction_date, 'WSMSM', TO_CHAR(s.transaction_id)
          FROM apps.wsm_split_merge_txn_interface@ADG s
         WHERE s.process_status <> 4
           AND s.organization_id IS NOT NULL
           AND s.transaction_date >= __MONTH_START__
           AND s.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT s.organization_id, s.transaction_date, 'WSMLM', TO_CHAR(s.transaction_id)
          FROM apps.wsm_lot_move_txn_interface@ADG s
         WHERE s.status <> 4
           AND s.organization_id IS NOT NULL
           AND s.transaction_date >= __MONTH_START__
           AND s.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT s.organization_id, s.transaction_date, 'WSMLS', TO_CHAR(s.transaction_id)
          FROM apps.wsm_lot_split_merges_interface@ADG s
         WHERE s.process_status <> 4
           AND s.organization_id IS NOT NULL
           AND s.transaction_date >= __MONTH_START__
           AND s.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT c.organization_id, c.transaction_date, 'LCM', TO_CHAR(c.transaction_id)
          FROM apps.cst_lc_adj_interface@ADG c
          JOIN apps.mtl_parameters@ADG mp2
            ON mp2.organization_id = c.organization_id
         WHERE mp2.lcm_enabled_flag = 'Y'
           AND c.organization_id IS NOT NULL
           AND c.transaction_date >= __MONTH_START__
           AND c.transaction_date <  __MONTH_END__
        UNION ALL
        SELECT sh.organization_id, MIN(sh.transaction_date) AS transaction_date, 'SHIP', TO_CHAR(sh.delivery_id)
          FROM (
            SELECT /*+ LEADING(wts) USE_NL(wdl wnd wda wdd) */
                   wdd.organization_id AS organization_id, wts.actual_departure_date AS transaction_date, wnd.delivery_id
              FROM apps.wsh_trip_stops@ADG wts
              JOIN apps.wsh_delivery_legs@ADG wdl ON wdl.pick_up_stop_id = wts.stop_id
              JOIN apps.wsh_new_deliveries@ADG wnd ON wnd.delivery_id = wdl.delivery_id AND wnd.status_code IN ('CL', 'IT')
              JOIN apps.wsh_delivery_assignments@ADG wda ON wda.delivery_id = wnd.delivery_id AND (wda.type IN ('S', 'O') OR wda.type IS NULL)
              JOIN apps.wsh_delivery_details@ADG wdd ON wdd.delivery_detail_id = wda.delivery_detail_id AND wdd.source_code = 'OE' AND wdd.released_status = 'C' AND wdd.inv_interfaced_flag IN ('N', 'P')
              JOIN apps.org_acct_periods@ADG ship_oap ON ship_oap.organization_id = wdd.organization_id AND ship_oap.period_name = __PERIOD_LITERAL__
             WHERE wts.pending_interface_flag IN ('Y', 'P')
               AND wdd.organization_id IS NOT NULL
               AND ship_oap.period_start_date < __MONTH_END__
               AND ship_oap.schedule_close_date >= __MONTH_START__
               AND wts.actual_departure_date >= TRUNC(ship_oap.period_start_date)
               AND wts.actual_departure_date <  TRUNC(ship_oap.schedule_close_date) + 1
               AND wts.actual_departure_date >= __MONTH_START__
               AND wts.actual_departure_date <  __MONTH_END__
            UNION ALL
            SELECT /*+ LEADING(wts) USE_NL(wdl wnd wda wdd) */
                   pl.destination_organization_id AS organization_id, wts.actual_departure_date AS transaction_date, wnd.delivery_id
              FROM apps.wsh_trip_stops@ADG wts
              JOIN apps.wsh_delivery_legs@ADG wdl ON wdl.pick_up_stop_id = wts.stop_id
              JOIN apps.wsh_new_deliveries@ADG wnd ON wnd.delivery_id = wdl.delivery_id AND wnd.status_code IN ('CL', 'IT') AND wts.stop_location_id = wnd.initial_pickup_location_id
              JOIN apps.wsh_delivery_assignments@ADG wda ON wda.delivery_id = wnd.delivery_id
              JOIN apps.wsh_delivery_details@ADG wdd ON wdd.delivery_detail_id = wda.delivery_detail_id AND wdd.source_code = 'OE' AND wdd.released_status = 'C' AND wdd.inv_interfaced_flag IN ('N', 'P') AND wdd.source_document_type_id = 10
              JOIN apps.oe_order_lines_all@ADG oel ON oel.line_id = wdd.source_line_id
              JOIN apps.po_requisition_lines_all@ADG pl ON pl.requisition_line_id = oel.source_document_line_id AND pl.destination_organization_id <> pl.source_organization_id AND pl.destination_type_code = 'EXPENSE'
              JOIN apps.org_acct_periods@ADG ship_oap ON ship_oap.organization_id = pl.destination_organization_id AND ship_oap.period_name = __PERIOD_LITERAL__
             WHERE wts.pending_interface_flag IN ('Y', 'P')
               AND pl.destination_organization_id IS NOT NULL
               AND ship_oap.period_start_date < __MONTH_END__
               AND ship_oap.schedule_close_date >= __MONTH_START__
               AND wts.actual_departure_date >= TRUNC(ship_oap.period_start_date)
               AND wts.actual_departure_date <  TRUNC(ship_oap.schedule_close_date) + 1
               AND wts.actual_departure_date >= __MONTH_START__
               AND wts.actual_departure_date <  __MONTH_END__
            UNION ALL
            SELECT /*+ LEADING(wts) USE_NL(wdl wnd wda wdd) */
                   pl.destination_organization_id AS organization_id, wts.actual_departure_date AS transaction_date, wnd.delivery_id
              FROM apps.wsh_trip_stops@ADG wts
              JOIN apps.wsh_delivery_legs@ADG wdl ON wdl.pick_up_stop_id = wts.stop_id
              JOIN apps.wsh_new_deliveries@ADG wnd ON wnd.delivery_id = wdl.delivery_id AND wnd.status_code IN ('CL', 'IT') AND wts.stop_location_id = wnd.initial_pickup_location_id
              JOIN apps.wsh_delivery_assignments@ADG wda ON wda.delivery_id = wnd.delivery_id
              JOIN apps.wsh_delivery_details@ADG wdd ON wdd.delivery_detail_id = wda.delivery_detail_id AND wdd.source_code = 'OE' AND wdd.released_status = 'C' AND wdd.inv_interfaced_flag IN ('N', 'P') AND wdd.source_document_type_id = 10
              JOIN apps.oe_order_lines_all@ADG oel ON oel.line_id = wdd.source_line_id
              JOIN apps.po_requisition_lines_all@ADG pl ON pl.requisition_line_id = oel.source_document_line_id AND pl.destination_organization_id <> pl.source_organization_id AND pl.destination_type_code <> 'EXPENSE'
              JOIN apps.mtl_interorg_parameters@ADG mip ON mip.to_organization_id = pl.destination_organization_id AND mip.from_organization_id = pl.source_organization_id AND mip.intransit_type = 1
              JOIN apps.org_acct_periods@ADG ship_oap ON ship_oap.organization_id = pl.destination_organization_id AND ship_oap.period_name = __PERIOD_LITERAL__
             WHERE wts.pending_interface_flag IN ('Y', 'P')
               AND pl.destination_organization_id IS NOT NULL
               AND ship_oap.period_start_date < __MONTH_END__
               AND ship_oap.schedule_close_date >= __MONTH_START__
               AND wts.actual_departure_date >= TRUNC(ship_oap.period_start_date)
               AND wts.actual_departure_date <  TRUNC(ship_oap.schedule_close_date) + 1
               AND wts.actual_departure_date >= __MONTH_START__
               AND wts.actual_departure_date <  __MONTH_END__
          ) sh
         GROUP BY sh.organization_id, sh.delivery_id
      ) e
     GROUP BY e.organization_id, TRUNC(e.transaction_date)
  ) p
    ON p.organization_id = mp.organization_id
 WHERE gl.ledger_id = __LEDGER_ID__
   AND (__HIDE_FLAG__ <> 'Y' OR oap.acct_period_id IS NOT NULL)
 GROUP BY gl.ledger_id, gp.period_name, gp.start_date, gp.end_date,
          mp.organization_id, mp.organization_code, haoutl.name, hou_tl.name,
          oap.acct_period_id, oap.period_start_date, oap.open_flag, oap.summarized_flag,
          oap.schedule_close_date, oap.period_close_date
 ORDER BY mp.organization_code~';
  l_sql   varchar2(32767);
  l_ev    varchar2(32767);
  l_br    varchar2(32767);
  l_org   varchar2(32767);
  l_rest  varchar2(32767);
  l_ms    date;
  i1 pls_integer; i2 pls_integer; k pls_integer;
  t0 pls_integer; n number; p number; c number;
  type t_num is table of number;
  l_ledgers t_num := t_num(1003, 5001, 10001);
  c_sep constant varchar2(30) := chr(10) || '        UNION ALL' || chr(10);
  procedure pr(s varchar2) is begin dbms_output.put_line(s); end;
  function secs(t pls_integer) return varchar2 is
  begin return to_char((dbms_utility.get_time - t)/100, '990.00'); end;
  function lit(p_tpl varchar2, p_ledger number, p_ms date) return varchar2 is
    l varchar2(32767) := p_tpl;
  begin
    l := replace(l, '__MONTH_START__',    'DATE ' || dbms_assert.enquote_literal(to_char(p_ms, 'YYYY-MM-DD')));
    l := replace(l, '__MONTH_END__',      'DATE ' || dbms_assert.enquote_literal(to_char(add_months(p_ms,1), 'YYYY-MM-DD')));
    l := replace(l, '__NOW__',            'TO_DATE(' || dbms_assert.enquote_literal(to_char(sysdate, 'YYYY-MM-DD HH24:MI:SS')) || ',''YYYY-MM-DD HH24:MI:SS'')');
    l := replace(l, '__PERIOD_LITERAL__', dbms_assert.enquote_literal(upper(to_char(p_ms, 'MON-YYYY', 'NLS_DATE_LANGUAGE=English'))));
    l := replace(l, '__LEDGER_ID__',      to_char(p_ledger));
    l := replace(l, '__HIDE_FLAG__',      '''N''');
    return l;
  end;
begin
  for m in 0 .. 1 loop
    l_ms := add_months(date '2026-11-01', m);
    pr('--- ' || to_char(l_ms, 'MON-YYYY', 'NLS_DATE_LANGUAGE=English'));
    -- events subquery "p" (all orgs, not ledger-restricted)
    i1   := instr(c_inv_tpl, '  LEFT JOIN (' || chr(10));
    i2   := instr(c_inv_tpl, chr(10) || '  ) p' || chr(10));
    l_ev := substr(c_inv_tpl, i1 + length('  LEFT JOIN (') + 1, i2 - i1 - length('  LEFT JOIN (') - 1);
    -- the UNION ALL branches inside "e"
    l_br := substr(l_ev, instr(l_ev, '      FROM (' || chr(10)) + length('      FROM (') + 1);
    l_br := substr(l_br, 1, instr(l_br, chr(10) || '      ) e') - 1);
    k := 0;
    loop
      k := k + 1;
      i2 := instr(l_br, c_sep);
      l_rest := case when i2 > 0 then substr(l_br, 1, i2 - 1) else l_br end;
      t0 := dbms_utility.get_time;
      execute immediate 'select count(*), count(distinct organization_id) from (' || lit(l_rest, 0, l_ms) || ')' into n, p;
      pr(rpad('branch ' || k || ' ' || regexp_substr(l_rest, '''(MMTT|MMT|WCTI|WSMSM|WSMLM|WSMLS|LCM|SHIP)''', 1, 1, null, 1), 22) ||
         ' | ' || secs(t0) || ' | rows ' || n || ' | orgs ' || p);
      exit when i2 = 0;
      l_br := substr(l_br, i2 + length(c_sep));
    end loop;
    t0 := dbms_utility.get_time;
    execute immediate 'select count(*), nvl(sum(n),0) from (' || lit(l_ev, 0, l_ms) || ')' into n, p;
    pr(rpad('events grouped (p)', 22) || ' | ' || secs(t0) || ' | org-days ' || n || ' | events ' || p);
    -- org list + OAP only (pending join removed)
    l_org := substr(c_inv_tpl, 1, i1 - 1) ||
             substr(c_inv_tpl, instr(c_inv_tpl, 'ON p.organization_id = mp.organization_id') + length('ON p.organization_id = mp.organization_id'));
    l_org := regexp_replace(l_org, 'NVL\(SUM\(CASE.*?END\), 0\) AS pending,', '0 AS pending,', 1, 1, 'n');
    for i in 1 .. l_ledgers.count loop
      t0 := dbms_utility.get_time;
      execute immediate 'select count(*), 0, 0 from (' || lit(l_org, l_ledgers(i), l_ms) || ')' into n, p, c;
      pr(rpad('orgs+oap ' || l_ledgers(i), 22) || ' | ' || secs(t0) || ' | rows ' || n);
    end loop;
  end loop;
end;
/

prompt ===== B3 period sweep (offset -24..+3, hide flag Y on even offsets)
declare
  t0 number; n number; p number;
  procedure pr(s varchar2) is begin dbms_output.put_line(s); end;
begin
  for o in -24 .. 3 loop
    t0 := dbms_utility.get_time;
    select count(*) into n from table(xxme_period_status_pkg.get_period_matrix(o, 'ADG'));
    pr('matrix off=' || o || ' rows=' || n || ' secs=' || to_char((dbms_utility.get_time - t0)/100, '990.00'));
    for l in (select column_value lid from table(sys.odcinumberlist(1003, 5001, 10001))) loop
      t0 := dbms_utility.get_time;
      select count(*), nvl(sum(pending),0) into n, p
        from table(xxme_period_status_pkg.get_inv_org_details(l.lid, o, case when mod(o,2) = 0 then 'Y' else 'N' end, 'ADG'));
      pr('  inv ' || l.lid || ' off=' || o || ' hide=' || case when mod(o,2) = 0 then 'Y' else 'N' end ||
         ' rows=' || n || ' pend=' || p || ' secs=' || to_char((dbms_utility.get_time - t0)/100, '990.00'));
    end loop;
  end loop;
end;
/

prompt ===== B4 edge parameters
prompt -- ledger 1001 (outside scope) and NULL ledger: expect 0 rows immediately
select count(*) cnt from table(xxme_period_status_pkg.get_inv_org_details(1001, -1, 'N', 'ADG'));
select count(*) cnt from table(xxme_period_status_pkg.get_inv_org_details(null, 0, 'N', 'ADG'));
prompt -- NULL offset and NULL db link (defaults to current month / G_DB_LINK or ADG)
select count(*) cnt from table(xxme_period_status_pkg.get_period_matrix(null, null));

prompt ===== B5 evidence: APEX activity log, scheduler, EBS requests
prompt -- weekly p60 stats (all reset_R_ rows are the two region refreshes)
select application_id app, trunc(view_date,'IW') wk, count(*) n, round(avg(elapsed_time),2) avg_s,
       round(percentile_cont(0.9) within group (order by elapsed_time),2) p90, round(max(elapsed_time),2) max_s
  from apex_workspace_activity_log
 where application_id in (115,128) and page_id = 60 and view_date > sysdate - 45
 group by application_id, trunc(view_date,'IW') order by 1,2;
prompt -- p60 region refreshes vs deploy time of the current package (2026-11-20 17:16:17)
col rv format a32
select l.application_id app, l.view_date, round(l.elapsed_time,2) secs, substr(l.request_value,1,32) rv, l.rows_queried rq,
       case when l.view_date < o.last_ddl_time then 'BEFORE current pkg' else 'after' end code_version
  from apex_workspace_activity_log l, user_objects o
 where l.application_id in (115,128) and l.page_id = 60 and l.request_value like 'reset_R_%'
   and o.object_name = 'XXME_PERIOD_STATUS_PKG' and o.object_type = 'PACKAGE BODY'
   and l.view_date > sysdate - 30
 order by l.view_date;
prompt -- other requests of the same APEX session that overlapped the slow p60 refreshes
select a.application_id app, a.page_id pg, a.view_date, round(a.elapsed_time,2) secs, substr(a.request_value,1,24) rv,
       b.view_date p60_start, round(b.elapsed_time,2) p60_secs
  from apex_workspace_activity_log a, apex_workspace_activity_log b
 where b.application_id in (115,128) and b.page_id = 60 and b.elapsed_time > 5 and b.view_date > sysdate - 30
   and a.apex_session_id = b.apex_session_id and a.page_id <> 60
   and a.view_date <= b.view_date + b.elapsed_time/86400
   and a.view_date + a.elapsed_time/86400 >= b.view_date
   and a.elapsed_time > 1
 order by b.view_date, a.view_date;
prompt -- APEX DB scheduler jobs running at the p60 outliers
col job_name format a32
select j.job_name, j.actual_start_date, j.run_duration, j.status
  from all_scheduler_job_run_details j
 where j.actual_start_date between timestamp '2026-11-19 22:00:00 +00:00' and timestamp '2026-11-25 00:00:00 +00:00'
   and exists (select 1 from apex_workspace_activity_log b
                where b.application_id in (115,128) and b.page_id = 60 and b.elapsed_time > 2.5
                  and cast(j.actual_start_date at time zone 'UTC' as date) <= b.view_date + b.elapsed_time/86400
                  and cast((j.actual_start_date + j.run_duration) at time zone 'UTC' as date) >= b.view_date)
 order by j.actual_start_date;
prompt -- EBS: ADOP and statistics gathering around the 11-20 outliers (EBS clock = GMT, same as APEX DB)
col prog format a45
select /*+ DRIVING_SITE(r) */ p.user_concurrent_program_name prog, count(*) requests,
       min(r.actual_start_date) first_start, max(r.actual_completion_date) last_end
  from apps.fnd_concurrent_requests@ADG r, apps.fnd_concurrent_programs_tl@ADG p
 where p.concurrent_program_id = r.concurrent_program_id and p.application_id = r.program_application_id and p.language = 'US'
   and r.actual_start_date between to_date('2026-11-19 00:00','YYYY-MM-DD HH24:MI') and to_date('2026-11-20 16:00','YYYY-MM-DD HH24:MI')
   and nvl(r.actual_completion_date, sysdate) >= to_date('2026-11-20 02:00','YYYY-MM-DD HH24:MI')
   and (p.user_concurrent_program_name like 'Gather Schema Statistics%' or p.user_concurrent_program_name like 'Online Patching%')
 group by p.user_concurrent_program_name, trunc(r.actual_start_date, 'HH')
 order by 3;

prompt ===== B6 historical reference: pre-wave-3 inline region SQL, NOV-2026 (offset -1)
prompt   (source: aws-tms-auth/backups/wave3_pre_patch_apex/f115.sql, page 60; this is what ran before 2026-11-20 17:16)
variable P60_MONTH_OFFSET varchar2(10)
variable P60_INV_LEDGER_ID varchar2(10)
variable P60_HIDE_NO_PERIOD varchar2(1)
exec :P60_MONTH_OFFSET := to_char(months_between(date '2026-11-01', trunc(sysdate,'MM'))); :P60_HIDE_NO_PERIOD := 'N';
prompt -- old matrix run1 / run2
select count(*) cnt from (
select y.subledger,
nvl(max(decode(y.ledger_id,1003,y.html)),'<span class="xxme-period-status xxme-period-status-UNKNOWN">Not Configured</span>') terex_us,
nvl(max(decode(y.ledger_id,5001,y.html)),'<span class="xxme-period-status xxme-period-status-UNKNOWN">Not Configured</span>') terex_uk_120,
nvl(max(decode(y.ledger_id,10001,y.html)),'<span class="xxme-period-status xxme-period-status-UNKNOWN">Not Configured</span>') terex_ch
from (
select x.seq,x.subledger,x.ledger_id,
case when x.seq=5 then '<button type="button" class="xxme-inventory-drill" data-ledger-id="'||x.ledger_id||
'" data-ledger-name="'||apex_escape.html_attribute(x.ledger_name)||
'" aria-label="Show inventory organizations for '||apex_escape.html_attribute(x.ledger_name)||'">' end||
'<span class="xxme-period-status xxme-period-status-'||x.css||'">'||apex_escape.html(x.label)||'</span>'||
case when x.seq=5 then '</button>' end html
from (
select /*+ DRIVING_SITE(gl) */
decode(fa.application_id,101,1,200,2,222,3,201,4) seq,
decode(fa.application_id,101,'General Ledger',200,'Payables',222,'Receivables',201,'Purchasing') subledger,
gl.ledger_id,gl.name ledger_name,
nvl((select flv.meaning from apps.fnd_lookup_values@ADG flv
 where flv.lookup_type=decode(fa.application_id,200,'CLOSING STATUS','CLOSING_STATUS')
 and flv.view_application_id=decode(fa.application_id,200,200,222,222,101)
 and flv.lookup_code=gps.closing_status and flv.language='US' and flv.security_group_id=0),nvl(gps.closing_status,'Not Configured')) label,
decode(gps.closing_status,'O','OPEN','C','CLOSED','P','PERMANENT','F','FUTURE','N','NEVER','W','FUTURE','UNKNOWN') css
from apps.gl_ledgers@ADG gl,apps.fnd_application@ADG fa,
(select s.application_id,s.ledger_id,s.closing_status from apps.gl_period_statuses@ADG s
 where s.application_id in (101,200,222,201) and s.ledger_id in (1003,5001,10001)
 and nvl(s.adjustment_period_flag,'N')='N'
 and add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) between s.start_date and s.end_date) gps
where gl.ledger_id in (1003,5001,10001) and fa.application_id in (101,200,222,201)
and gps.application_id(+)=fa.application_id and gps.ledger_id(+)=gl.ledger_id
union all
select 5,'Inventory Organizations',i.ledger_id,i.ledger_name,
nvl(listagg(case when i.status is not null then i.cnt||' '||i.status end,' / ')
 within group(order by decode(i.status,'Open',1,'Pending Close',2,'Closed not Summarized',3,'Closed',4,5)),'0 Open'),
case when count(i.status)=0 then 'NEVER' when count(i.status)=1 then max(i.css) else 'MIXED' end
from (
select /*+ DRIVING_SITE(ood) */ gl.ledger_id,gl.name ledger_name,
nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','Pending Close','N',decode(oap.summarized_flag,'N','Closed not Summarized','Closed'),'Error'),'Open'),null) status,
nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','FUTURE','N','CLOSED','UNKNOWN'),'OPEN'),null) css,
count(*) cnt
from apps.gl_ledgers@ADG gl,apps.gl_periods@ADG gp,apps.org_organization_definitions@ADG ood,apps.org_acct_periods@ADG oap
where gl.ledger_id in (1003,5001,10001)
and gp.period_set_name=gl.period_set_name and gp.period_type=gl.accounted_period_type and gp.adjustment_period_flag='N'
and add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) between gp.start_date and gp.end_date
and ood.set_of_books_id=gl.ledger_id and nvl(ood.disable_date,sysdate)>=sysdate
and oap.organization_id(+)=ood.organization_id and oap.period_name(+)=gp.period_name
group by gl.ledger_id,gl.name,
nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','Pending Close','N',decode(oap.summarized_flag,'N','Closed not Summarized','Closed'),'Error'),'Open'),null),
nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','FUTURE','N','CLOSED','UNKNOWN'),'OPEN'),null)
) i group by i.ledger_id,i.ledger_name
) x
) y group by y.seq,y.subledger order by y.seq
);
/
prompt -- old inventory details 1003 run1 / run2
exec :P60_INV_LEDGER_ID := '1003';
select count(*) cnt from (
select d.organization_code, d.organization_name, d.operating_unit,
  '<span class="xxme-period-status xxme-period-status-'||d.css||'">'||apex_escape.html(d.status)||'</span>' period_status,
  case when d.acct_period_id is null then '&mdash;'
    when d.pending>0 then '<a class="p60-pending-count" href="'||
      apex_escape.html_attribute(apex_page.get_url(
        p_page=>62,p_clear_cache=>'62',
        p_items=>'P62_PERIOD_NAME,P62_ORG_ID,P62_ORG_NAME,P62_MONTH_OFFSET,P62_LEDGER_ID',
        p_values=>d.period_name||','||d.organization_id||',\'||d.organization_name||'\,'||nvl(:P60_MONTH_OFFSET,'0')||','||d.ledger_id))||
      '" aria-label="Show '||d.pending||' pending transactions for '||apex_escape.html_attribute(d.organization_name)||' on Page 62">'||d.pending||'</a>'
    else to_char(d.pending) end required_pending_count,
  d.schedule_close_date,d.period_close_date
from (
  select /*+ DRIVING_SITE(ood) */ gl.ledger_id,gp.period_name,
    ood.organization_id,ood.organization_code,ood.organization_name,hou.name operating_unit,
    oap.acct_period_id,nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','Pending Close','N',decode(oap.summarized_flag,'N','Closed not Summarized','Closed'),'Error'),'Open'),'No Period') status,nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','FUTURE','N','CLOSED','UNKNOWN'),'OPEN'),'NEVER') css,
    nvl(sum(case when p.d>=trunc(oap.period_start_date)
      and p.d<trunc(oap.schedule_close_date)+1
      and oap.period_start_date<trunc(gp.end_date)+1
      and oap.schedule_close_date>=trunc(gp.start_date)
      and p.d>=trunc(gp.start_date) and p.d<trunc(gp.end_date)+1
      then p.n end),0) pending,
    oap.schedule_close_date,oap.period_close_date
  from apps.gl_ledgers@ADG gl,apps.gl_periods@ADG gp,
    apps.org_organization_definitions@ADG ood,apps.hr_operating_units@ADG hou,
    apps.org_acct_periods@ADG oap,
    (select e.organization_id,trunc(e.transaction_date) d,count(*) n
     from (
select /*+ DRIVING_SITE(t) */
  t.organization_id, t.transaction_date, 'MMTT' source_tag,
  to_char(t.transaction_temp_id) source_id, t.transaction_type_id transaction_type_id,
  t.inventory_item_id inventory_item_id
from apps.mtl_material_transactions_temp@ADG t
where nvl(t.transaction_status,0)<>2 and t.organization_id is not null and t.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and t.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(m) INDEX(m MTL_MATERIAL_TRANSACTIONS_N10) */
  m.organization_id, m.transaction_date, 'MMT' source_tag,
  to_char(m.transaction_id) source_id, m.transaction_type_id transaction_type_id,
  m.inventory_item_id inventory_item_id
from apps.mtl_material_transactions@ADG m
where m.costed_flag in ('N','E') and m.organization_id is not null and m.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and m.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(w) */
  w.organization_id, w.transaction_date, 'WCTI' source_tag,
  to_char(w.transaction_id) source_id, w.transaction_type transaction_type_id,
  w.primary_item_id inventory_item_id
from apps.wip_cost_txn_interface@ADG w
where 1=1 and w.organization_id is not null and w.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and w.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMSM' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type_id transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_split_merge_txn_interface@ADG s
where s.process_status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMLM' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_lot_move_txn_interface@ADG s
where s.status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMLS' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type_id transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_lot_split_merges_interface@ADG s
where s.process_status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(c) */
  c.organization_id, c.transaction_date, 'LCM', to_char(c.transaction_id),
  cast(null as number), cast(null as number)
from apps.cst_lc_adj_interface@ADG c, apps.mtl_parameters@ADG mp
where mp.organization_id=c.organization_id and mp.lcm_enabled_flag='Y'
  and c.organization_id is not null and c.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and c.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select sh.organization_id, min(sh.transaction_date) transaction_date, 'SHIP', to_char(sh.delivery_id),
  cast(null as number), cast(null as number)
from (
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  wdd.organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id and (wda.type in ('S','O') or wda.type is null)
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and ship_oap.organization_id=wdd.organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and wdd.organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  pl.destination_organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd,
  apps.oe_order_lines_all@ADG oel, apps.po_requisition_lines_all@ADG pl, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and wts.stop_location_id=wnd.initial_pickup_location_id
  and wdd.source_line_id=oel.line_id and wdd.source_document_type_id=10
  and oel.source_document_line_id=pl.requisition_line_id
  and pl.destination_organization_id<>pl.source_organization_id
  and pl.destination_type_code='EXPENSE'
  and ship_oap.organization_id=pl.destination_organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and pl.destination_organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  pl.destination_organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd,
  apps.oe_order_lines_all@ADG oel, apps.po_requisition_lines_all@ADG pl, apps.mtl_interorg_parameters@ADG mip, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and wts.stop_location_id=wnd.initial_pickup_location_id
  and wdd.source_line_id=oel.line_id and wdd.source_document_type_id=10
  and oel.source_document_line_id=pl.requisition_line_id
  and pl.destination_organization_id<>pl.source_organization_id
  and pl.destination_organization_id=mip.to_organization_id
  and pl.source_organization_id=mip.from_organization_id
  and mip.intransit_type=1 and pl.destination_type_code<>'EXPENSE'
  and ship_oap.organization_id=pl.destination_organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and pl.destination_organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
) sh
group by sh.organization_id,sh.delivery_id
     ) e group by e.organization_id,trunc(e.transaction_date)) p
  where gl.ledger_id=to_number(:P60_INV_LEDGER_ID) and gl.ledger_id in (1003,5001,10001)
    and gp.period_set_name=gl.period_set_name and gp.period_type=gl.accounted_period_type
    and gp.adjustment_period_flag='N'
    and add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) between gp.start_date and gp.end_date
    and ood.set_of_books_id=gl.ledger_id and nvl(ood.disable_date,sysdate)>=sysdate
    and hou.organization_id(+)=ood.operating_unit
    and oap.organization_id(+)=ood.organization_id and oap.period_name(+)=gp.period_name
    and p.organization_id(+)=ood.organization_id
  group by gl.ledger_id,gp.period_name,gp.start_date,gp.end_date,
    ood.organization_id,ood.organization_code,ood.organization_name,hou.name,
    oap.acct_period_id,oap.period_start_date,oap.open_flag,oap.summarized_flag,
    oap.schedule_close_date,oap.period_close_date
) d
where nvl(:P60_HIDE_NO_PERIOD,'N')<>'Y' or d.acct_period_id is not null
order by d.organization_code
);
/
prompt -- old inventory details 5001 run1 / run2
exec :P60_INV_LEDGER_ID := '5001';
select count(*) cnt from (
select d.organization_code, d.organization_name, d.operating_unit,
  '<span class="xxme-period-status xxme-period-status-'||d.css||'">'||apex_escape.html(d.status)||'</span>' period_status,
  case when d.acct_period_id is null then '&mdash;'
    when d.pending>0 then '<a class="p60-pending-count" href="'||
      apex_escape.html_attribute(apex_page.get_url(
        p_page=>62,p_clear_cache=>'62',
        p_items=>'P62_PERIOD_NAME,P62_ORG_ID,P62_ORG_NAME,P62_MONTH_OFFSET,P62_LEDGER_ID',
        p_values=>d.period_name||','||d.organization_id||',\'||d.organization_name||'\,'||nvl(:P60_MONTH_OFFSET,'0')||','||d.ledger_id))||
      '" aria-label="Show '||d.pending||' pending transactions for '||apex_escape.html_attribute(d.organization_name)||' on Page 62">'||d.pending||'</a>'
    else to_char(d.pending) end required_pending_count,
  d.schedule_close_date,d.period_close_date
from (
  select /*+ DRIVING_SITE(ood) */ gl.ledger_id,gp.period_name,
    ood.organization_id,ood.organization_code,ood.organization_name,hou.name operating_unit,
    oap.acct_period_id,nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','Pending Close','N',decode(oap.summarized_flag,'N','Closed not Summarized','Closed'),'Error'),'Open'),'No Period') status,nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','FUTURE','N','CLOSED','UNKNOWN'),'OPEN'),'NEVER') css,
    nvl(sum(case when p.d>=trunc(oap.period_start_date)
      and p.d<trunc(oap.schedule_close_date)+1
      and oap.period_start_date<trunc(gp.end_date)+1
      and oap.schedule_close_date>=trunc(gp.start_date)
      and p.d>=trunc(gp.start_date) and p.d<trunc(gp.end_date)+1
      then p.n end),0) pending,
    oap.schedule_close_date,oap.period_close_date
  from apps.gl_ledgers@ADG gl,apps.gl_periods@ADG gp,
    apps.org_organization_definitions@ADG ood,apps.hr_operating_units@ADG hou,
    apps.org_acct_periods@ADG oap,
    (select e.organization_id,trunc(e.transaction_date) d,count(*) n
     from (
select /*+ DRIVING_SITE(t) */
  t.organization_id, t.transaction_date, 'MMTT' source_tag,
  to_char(t.transaction_temp_id) source_id, t.transaction_type_id transaction_type_id,
  t.inventory_item_id inventory_item_id
from apps.mtl_material_transactions_temp@ADG t
where nvl(t.transaction_status,0)<>2 and t.organization_id is not null and t.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and t.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(m) INDEX(m MTL_MATERIAL_TRANSACTIONS_N10) */
  m.organization_id, m.transaction_date, 'MMT' source_tag,
  to_char(m.transaction_id) source_id, m.transaction_type_id transaction_type_id,
  m.inventory_item_id inventory_item_id
from apps.mtl_material_transactions@ADG m
where m.costed_flag in ('N','E') and m.organization_id is not null and m.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and m.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(w) */
  w.organization_id, w.transaction_date, 'WCTI' source_tag,
  to_char(w.transaction_id) source_id, w.transaction_type transaction_type_id,
  w.primary_item_id inventory_item_id
from apps.wip_cost_txn_interface@ADG w
where 1=1 and w.organization_id is not null and w.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and w.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMSM' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type_id transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_split_merge_txn_interface@ADG s
where s.process_status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMLM' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_lot_move_txn_interface@ADG s
where s.status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMLS' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type_id transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_lot_split_merges_interface@ADG s
where s.process_status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(c) */
  c.organization_id, c.transaction_date, 'LCM', to_char(c.transaction_id),
  cast(null as number), cast(null as number)
from apps.cst_lc_adj_interface@ADG c, apps.mtl_parameters@ADG mp
where mp.organization_id=c.organization_id and mp.lcm_enabled_flag='Y'
  and c.organization_id is not null and c.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and c.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select sh.organization_id, min(sh.transaction_date) transaction_date, 'SHIP', to_char(sh.delivery_id),
  cast(null as number), cast(null as number)
from (
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  wdd.organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id and (wda.type in ('S','O') or wda.type is null)
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and ship_oap.organization_id=wdd.organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and wdd.organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  pl.destination_organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd,
  apps.oe_order_lines_all@ADG oel, apps.po_requisition_lines_all@ADG pl, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and wts.stop_location_id=wnd.initial_pickup_location_id
  and wdd.source_line_id=oel.line_id and wdd.source_document_type_id=10
  and oel.source_document_line_id=pl.requisition_line_id
  and pl.destination_organization_id<>pl.source_organization_id
  and pl.destination_type_code='EXPENSE'
  and ship_oap.organization_id=pl.destination_organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and pl.destination_organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  pl.destination_organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd,
  apps.oe_order_lines_all@ADG oel, apps.po_requisition_lines_all@ADG pl, apps.mtl_interorg_parameters@ADG mip, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and wts.stop_location_id=wnd.initial_pickup_location_id
  and wdd.source_line_id=oel.line_id and wdd.source_document_type_id=10
  and oel.source_document_line_id=pl.requisition_line_id
  and pl.destination_organization_id<>pl.source_organization_id
  and pl.destination_organization_id=mip.to_organization_id
  and pl.source_organization_id=mip.from_organization_id
  and mip.intransit_type=1 and pl.destination_type_code<>'EXPENSE'
  and ship_oap.organization_id=pl.destination_organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and pl.destination_organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
) sh
group by sh.organization_id,sh.delivery_id
     ) e group by e.organization_id,trunc(e.transaction_date)) p
  where gl.ledger_id=to_number(:P60_INV_LEDGER_ID) and gl.ledger_id in (1003,5001,10001)
    and gp.period_set_name=gl.period_set_name and gp.period_type=gl.accounted_period_type
    and gp.adjustment_period_flag='N'
    and add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) between gp.start_date and gp.end_date
    and ood.set_of_books_id=gl.ledger_id and nvl(ood.disable_date,sysdate)>=sysdate
    and hou.organization_id(+)=ood.operating_unit
    and oap.organization_id(+)=ood.organization_id and oap.period_name(+)=gp.period_name
    and p.organization_id(+)=ood.organization_id
  group by gl.ledger_id,gp.period_name,gp.start_date,gp.end_date,
    ood.organization_id,ood.organization_code,ood.organization_name,hou.name,
    oap.acct_period_id,oap.period_start_date,oap.open_flag,oap.summarized_flag,
    oap.schedule_close_date,oap.period_close_date
) d
where nvl(:P60_HIDE_NO_PERIOD,'N')<>'Y' or d.acct_period_id is not null
order by d.organization_code
);
/
prompt -- old inventory details 10001 run1 / run2
exec :P60_INV_LEDGER_ID := '10001';
select count(*) cnt from (
select d.organization_code, d.organization_name, d.operating_unit,
  '<span class="xxme-period-status xxme-period-status-'||d.css||'">'||apex_escape.html(d.status)||'</span>' period_status,
  case when d.acct_period_id is null then '&mdash;'
    when d.pending>0 then '<a class="p60-pending-count" href="'||
      apex_escape.html_attribute(apex_page.get_url(
        p_page=>62,p_clear_cache=>'62',
        p_items=>'P62_PERIOD_NAME,P62_ORG_ID,P62_ORG_NAME,P62_MONTH_OFFSET,P62_LEDGER_ID',
        p_values=>d.period_name||','||d.organization_id||',\'||d.organization_name||'\,'||nvl(:P60_MONTH_OFFSET,'0')||','||d.ledger_id))||
      '" aria-label="Show '||d.pending||' pending transactions for '||apex_escape.html_attribute(d.organization_name)||' on Page 62">'||d.pending||'</a>'
    else to_char(d.pending) end required_pending_count,
  d.schedule_close_date,d.period_close_date
from (
  select /*+ DRIVING_SITE(ood) */ gl.ledger_id,gp.period_name,
    ood.organization_id,ood.organization_code,ood.organization_name,hou.name operating_unit,
    oap.acct_period_id,nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','Pending Close','N',decode(oap.summarized_flag,'N','Closed not Summarized','Closed'),'Error'),'Open'),'No Period') status,nvl2(oap.acct_period_id,nvl2(oap.period_close_date,decode(oap.open_flag,'P','FUTURE','N','CLOSED','UNKNOWN'),'OPEN'),'NEVER') css,
    nvl(sum(case when p.d>=trunc(oap.period_start_date)
      and p.d<trunc(oap.schedule_close_date)+1
      and oap.period_start_date<trunc(gp.end_date)+1
      and oap.schedule_close_date>=trunc(gp.start_date)
      and p.d>=trunc(gp.start_date) and p.d<trunc(gp.end_date)+1
      then p.n end),0) pending,
    oap.schedule_close_date,oap.period_close_date
  from apps.gl_ledgers@ADG gl,apps.gl_periods@ADG gp,
    apps.org_organization_definitions@ADG ood,apps.hr_operating_units@ADG hou,
    apps.org_acct_periods@ADG oap,
    (select e.organization_id,trunc(e.transaction_date) d,count(*) n
     from (
select /*+ DRIVING_SITE(t) */
  t.organization_id, t.transaction_date, 'MMTT' source_tag,
  to_char(t.transaction_temp_id) source_id, t.transaction_type_id transaction_type_id,
  t.inventory_item_id inventory_item_id
from apps.mtl_material_transactions_temp@ADG t
where nvl(t.transaction_status,0)<>2 and t.organization_id is not null and t.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and t.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(m) INDEX(m MTL_MATERIAL_TRANSACTIONS_N10) */
  m.organization_id, m.transaction_date, 'MMT' source_tag,
  to_char(m.transaction_id) source_id, m.transaction_type_id transaction_type_id,
  m.inventory_item_id inventory_item_id
from apps.mtl_material_transactions@ADG m
where m.costed_flag in ('N','E') and m.organization_id is not null and m.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and m.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(w) */
  w.organization_id, w.transaction_date, 'WCTI' source_tag,
  to_char(w.transaction_id) source_id, w.transaction_type transaction_type_id,
  w.primary_item_id inventory_item_id
from apps.wip_cost_txn_interface@ADG w
where 1=1 and w.organization_id is not null and w.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and w.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMSM' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type_id transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_split_merge_txn_interface@ADG s
where s.process_status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMLM' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_lot_move_txn_interface@ADG s
where s.status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(s) */
  s.organization_id, s.transaction_date, 'WSMLS' source_tag,
  to_char(s.transaction_id) source_id, s.transaction_type_id transaction_type_id,
  cast(null as number) inventory_item_id
from apps.wsm_lot_split_merges_interface@ADG s
where s.process_status<>4 and s.organization_id is not null and s.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and s.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(c) */
  c.organization_id, c.transaction_date, 'LCM', to_char(c.transaction_id),
  cast(null as number), cast(null as number)
from apps.cst_lc_adj_interface@ADG c, apps.mtl_parameters@ADG mp
where mp.organization_id=c.organization_id and mp.lcm_enabled_flag='Y'
  and c.organization_id is not null and c.transaction_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and c.transaction_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select sh.organization_id, min(sh.transaction_date) transaction_date, 'SHIP', to_char(sh.delivery_id),
  cast(null as number), cast(null as number)
from (
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  wdd.organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id and (wda.type in ('S','O') or wda.type is null)
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and ship_oap.organization_id=wdd.organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and wdd.organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  pl.destination_organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd,
  apps.oe_order_lines_all@ADG oel, apps.po_requisition_lines_all@ADG pl, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and wts.stop_location_id=wnd.initial_pickup_location_id
  and wdd.source_line_id=oel.line_id and wdd.source_document_type_id=10
  and oel.source_document_line_id=pl.requisition_line_id
  and pl.destination_organization_id<>pl.source_organization_id
  and pl.destination_type_code='EXPENSE'
  and ship_oap.organization_id=pl.destination_organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and pl.destination_organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
union all
select /*+ DRIVING_SITE(wts) LEADING(wts) USE_NL(wdl wnd wda wdd) */
  pl.destination_organization_id organization_id, wts.actual_departure_date transaction_date, wnd.delivery_id
from apps.wsh_trip_stops@ADG wts, apps.wsh_delivery_legs@ADG wdl,
  apps.wsh_new_deliveries@ADG wnd, apps.wsh_delivery_assignments@ADG wda,
  apps.wsh_delivery_details@ADG wdd,
  apps.oe_order_lines_all@ADG oel, apps.po_requisition_lines_all@ADG pl, apps.mtl_interorg_parameters@ADG mip, apps.org_acct_periods@ADG ship_oap
where wts.pending_interface_flag in ('Y','P') and wdl.pick_up_stop_id=wts.stop_id
  and wnd.delivery_id=wdl.delivery_id and wnd.status_code in ('CL','IT')
  and wda.delivery_id=wnd.delivery_id and wdd.delivery_detail_id=wda.delivery_detail_id
  and wdd.source_code='OE' and wdd.released_status='C'
  and wdd.inv_interfaced_flag in ('N','P')
  and wts.stop_location_id=wnd.initial_pickup_location_id
  and wdd.source_line_id=oel.line_id and wdd.source_document_type_id=10
  and oel.source_document_line_id=pl.requisition_line_id
  and pl.destination_organization_id<>pl.source_organization_id
  and pl.destination_organization_id=mip.to_organization_id
  and pl.source_organization_id=mip.from_organization_id
  and mip.intransit_type=1 and pl.destination_type_code<>'EXPENSE'
  and ship_oap.organization_id=pl.destination_organization_id and ship_oap.period_name=to_char(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),'MON-YYYY','NLS_DATE_LANGUAGE=English')
  and ship_oap.period_start_date<add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1) and ship_oap.schedule_close_date>=add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0')))
  and wts.actual_departure_date>=trunc(ship_oap.period_start_date)
  and wts.actual_departure_date<trunc(ship_oap.schedule_close_date)+1
  and pl.destination_organization_id is not null and wts.actual_departure_date >= add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) and wts.actual_departure_date < add_months(add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))),1)
) sh
group by sh.organization_id,sh.delivery_id
     ) e group by e.organization_id,trunc(e.transaction_date)) p
  where gl.ledger_id=to_number(:P60_INV_LEDGER_ID) and gl.ledger_id in (1003,5001,10001)
    and gp.period_set_name=gl.period_set_name and gp.period_type=gl.accounted_period_type
    and gp.adjustment_period_flag='N'
    and add_months(trunc(sysdate,'MM'),to_number(nvl(:P60_MONTH_OFFSET,'0'))) between gp.start_date and gp.end_date
    and ood.set_of_books_id=gl.ledger_id and nvl(ood.disable_date,sysdate)>=sysdate
    and hou.organization_id(+)=ood.operating_unit
    and oap.organization_id(+)=ood.organization_id and oap.period_name(+)=gp.period_name
    and p.organization_id(+)=ood.organization_id
  group by gl.ledger_id,gp.period_name,gp.start_date,gp.end_date,
    ood.organization_id,ood.organization_code,ood.organization_name,hou.name,
    oap.acct_period_id,oap.period_start_date,oap.open_flag,oap.summarized_flag,
    oap.schedule_close_date,oap.period_close_date
) d
where nvl(:P60_HIDE_NO_PERIOD,'N')<>'Y' or d.acct_period_id is not null
order by d.organization_code
);
/
exit

--------------------------------------------------------------------------------
-- 02_ap_sla_xxme_sla_summary_pkg_v2.sql
-- Wave 5 perf (target ap_sla) - App 128 only.
--
-- New package XXME_SLA_SUMMARY_PKG_V2: copy of XXME_SLA_SUMMARY_PKG
-- (deployed body 2026-11-20 17:17) with a leaner remote cursor for Page 41
-- "Enable SLA Report" (RUN_SLA, through XXME_EXC_CACHE_PKG_V2.refresh_cm_sla_summary).
-- App 115 keeps calling the original XXME_SLA_SUMMARY_PKG.
--
-- Same public signature, same SQL object types (XXME_SLA_SUMMARY_ROW_OT/_NT).
--
-- Changes against the original remote cursor:
--   1. Root cause: candidate_events kept only EVENT_ID, so every candidate event
--      (all unprocessed Cost Management events of ALL ledgers, ~157K on 2026-12-05,
--      far more at month end) was read twice from XLA_EVENTS: once through
--      XLA_EVENTS_N3 + table access, then again through XLA_EVENTS_U1 + table access
--      in event_evaluation. Fix: the event branch carries the event columns it
--      already read (ENTITY_ID, dates, statuses); only the small header branch
--      (final, not transferred) looks the event up by XLA_EVENTS_U1.
--      UNION (distinct) of the two branches replaces DISTINCT event_id; all carried
--      columns depend on EVENT_ID, so there is still exactly one row per event.
--   2. Classic comma joins with (+), inline views instead of WITH (standing rules
--      for remote SQL), literal application_id 707 on every XLA table.
--   Period validation, future-period short-circuit, classification, severity,
--   ordering and NO_DATA_NEEDED handling are unchanged.
--
-- DO NOT RUN without approval. Compile spec before body; check show errors.
--------------------------------------------------------------------------------
set define off

CREATE OR REPLACE PACKAGE xxme_sla_summary_pkg_v2
AUTHID DEFINER
AS
    FUNCTION get_summary (
        p_period_name IN VARCHAR2,
        p_db_link     IN VARCHAR2 DEFAULT NULL
    ) RETURN xxme_sla_summary_row_nt PIPELINED;
END xxme_sla_summary_pkg_v2;
/
show errors package xxme_sla_summary_pkg_v2

CREATE OR REPLACE PACKAGE BODY xxme_sla_summary_pkg_v2
AS
    FUNCTION get_summary (
        p_period_name IN VARCHAR2,
        p_db_link     IN VARCHAR2
    ) RETURN xxme_sla_summary_row_nt PIPELINED
    IS
        l_db_link                    VARCHAR2(30) := xxme_db_source_pkg.normalize_db_link(p_db_link);
        l_period_name                VARCHAR2(15);
        l_period_count               PLS_INTEGER;
        l_start_date                 DATE;
        l_end_date                   DATE;
        l_today                      DATE := TRUNC(SYSDATE);
        l_refresh_ts                 DATE := SYSDATE;
        l_end_excl                   DATE;
        l_start_literal              VARCHAR2(30);
        l_end_excl_literal           VARCHAR2(30);
        l_today_literal              VARCHAR2(30);
        l_sql                        CLOB;
        l_rc                         SYS_REFCURSOR;
        l_cursor_open                BOOLEAN := FALSE;
        c_fetch_limit                CONSTANT PLS_INTEGER := 500;
        TYPE t_number_tab IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
        TYPE t_date_tab IS TABLE OF DATE INDEX BY PLS_INTEGER;
        TYPE t_varchar20_tab IS TABLE OF VARCHAR2(20) INDEX BY PLS_INTEGER;
        TYPE t_varchar30_tab IS TABLE OF VARCHAR2(30) INDEX BY PLS_INTEGER;
        TYPE t_varchar50_tab IS TABLE OF VARCHAR2(50) INDEX BY PLS_INTEGER;
        TYPE t_varchar240_tab IS TABLE OF VARCHAR2(240) INDEX BY PLS_INTEGER;
        l_ledger_ids                 t_number_tab;
        l_ledger_names               t_varchar240_tab;
        l_org_ids                    t_number_tab;
        l_operating_units            t_varchar240_tab;
        l_application_ids            t_number_tab;
        l_sla_sources                t_varchar30_tab;
        l_entity_codes               t_varchar30_tab;
        l_exception_types            t_varchar50_tab;
        l_event_counts               t_number_tab;
        l_transaction_counts         t_number_tab;
        l_earliest_exception_dates   t_date_tab;
        l_latest_exception_dates     t_date_tab;
        l_oldest_exception_age_days  t_number_tab;
        l_severities                 t_varchar20_tab;
    BEGIN
        l_period_name := UPPER(TRIM(p_period_name));
        IF l_period_name IS NULL
           OR NOT REGEXP_LIKE(l_period_name, '^[A-Z]{3}-[0-9]{4}$')
        THEN
            RAISE_APPLICATION_ERROR(
                -20011,
                'Invalid accounting period format. Expected MON-YYYY.'
            );
        END IF;
        l_period_count := xxme_db_source_pkg.period_count(
            p_db_link     => l_db_link,
            p_period_name => l_period_name
        );
        IF l_period_count = 0 THEN
            RAISE_APPLICATION_ERROR(
                -20012,
                'Accounting period is not available in the approved ledger scope.'
            );
        END IF;
        EXECUTE IMMEDIATE
            'SELECT MIN(gps.start_date), MAX(gps.end_date) ' ||
            'FROM   apps.gl_period_statuses@' || l_db_link || ' gps ' ||
            'WHERE  gps.application_id = 101 ' ||
            'AND    gps.ledger_id IN (1003, 5001, 10001) ' ||
            'AND    gps.period_name = :1'
        INTO l_start_date, l_end_date
        USING l_period_name;
        IF l_start_date IS NULL OR l_end_date IS NULL THEN
            RETURN;
        END IF;
        l_end_excl := LEAST(TRUNC(l_end_date), l_today) + 1;
        IF l_end_excl <= TRUNC(l_start_date) THEN
            RETURN;
        END IF;
        l_start_literal    := 'DATE ' || DBMS_ASSERT.ENQUOTE_LITERAL(TO_CHAR(TRUNC(l_start_date), 'YYYY-MM-DD'));
        l_end_excl_literal := 'DATE ' || DBMS_ASSERT.ENQUOTE_LITERAL(TO_CHAR(l_end_excl, 'YYYY-MM-DD'));
        l_today_literal    := 'DATE ' || DBMS_ASSERT.ENQUOTE_LITERAL(TO_CHAR(l_today, 'YYYY-MM-DD'));
        l_sql := REPLACE(
            REPLACE(
                REPLACE(
                    q'~SELECT /*+ DRIVING_SITE(gl) */
       s.ledger_id,
       gl.name AS ledger_name,
       s.org_id,
       TRIM(haou.name) AS operating_unit,
       s.application_id,
       'COST MANAGEMENT' AS sla_source,
       s.entity_code,
       s.exception_type,
       s.event_count,
       s.transaction_count,
       s.earliest_exception_date,
       s.latest_exception_date,
       s.oldest_exception_age_days,
       CASE
           WHEN s.exception_type IN
                ('PROCESSING/ACCOUNTING ERROR', 'NOT TRANSFERRED TO GL')
           THEN 'RED'
           WHEN s.oldest_exception_age_days >= 5
           THEN 'RED'
           WHEN s.exception_type = 'ACCOUNTING NOT FINAL'
             OR s.oldest_exception_age_days >= 2
           THEN 'AMBER'
           ELSE 'INFORMATIONAL'
       END AS severity
FROM   (
        SELECT c.application_id,
               c.ledger_id,
               c.org_id,
               c.entity_code,
               c.exception_type,
               COUNT(DISTINCT c.event_id) AS event_count,
               COUNT(DISTINCT c.transaction_id) AS transaction_count,
               MIN(c.exception_date) AS earliest_exception_date,
               MAX(c.exception_date) AS latest_exception_date,
               __TODAY__ - TRUNC(MIN(c.exception_date))
                 AS oldest_exception_age_days
        FROM   (
                SELECT e.application_id,
                       e.ledger_id,
                       e.org_id,
                       e.entity_code,
                       e.transaction_id,
                       e.event_id,
                       CASE
                           WHEN e.successful_header_count > 0
                           THEN NULL
                           WHEN e.error_header_count > 0
                             OR e.process_status_code IN ('I', 'R')
                           THEN 'PROCESSING/ACCOUNTING ERROR'
                           WHEN e.draft_header_count > 0
                             OR e.other_nonfinal_header_count > 0
                           THEN 'ACCOUNTING NOT FINAL'
                           WHEN e.final_untransferred_count > 0
                           THEN 'NOT TRANSFERRED TO GL'
                           WHEN e.event_status_code <> 'P'
                             OR e.process_status_code <> 'P'
                           THEN 'UNPROCESSED EVENT'
                       END AS exception_type,
                       CASE
                           WHEN e.error_header_count > 0
                             OR e.draft_header_count > 0
                             OR e.other_nonfinal_header_count > 0
                             OR e.final_untransferred_count > 0
                           THEN e.accounting_date
                           ELSE e.event_date
                       END AS exception_date
                FROM   (
                        SELECT /*+ LEADING(ce xte xah)
                                   USE_NL(xte xah)
                                   INDEX(xte XLA_TRANSACTION_ENTITIES_U1)
                                   INDEX(xah XLA_AE_HEADERS_N2) */
                               707 AS application_id,
                               xte.ledger_id,
                               xte.security_id_int_1 AS org_id,
                               xte.entity_code,
                               xte.source_id_int_1 AS transaction_id,
                               ce.event_id,
                               ce.event_date,
                               ce.transaction_date,
                               ce.event_status_code,
                               ce.process_status_code,
                               COUNT(xah.ae_header_id) AS header_count,
                               MAX(xah.accounting_date) AS accounting_date,
                               SUM(CASE
                                       WHEN xah.accounting_entry_status_code IN
                                            ('I', 'RELATED_EVENT_ERROR')
                                       THEN 1 ELSE 0
                                   END) AS error_header_count,
                               SUM(CASE
                                       WHEN xah.ae_header_id IS NOT NULL
                                        AND NVL(xah.accounting_entry_status_code, '?')
                                            NOT IN ('F', 'D', 'I', 'RELATED_EVENT_ERROR')
                                       THEN 1 ELSE 0
                                   END) AS other_nonfinal_header_count,
                               SUM(CASE
                                       WHEN xah.accounting_entry_status_code = 'D'
                                       THEN 1 ELSE 0
                                   END) AS draft_header_count,
                               SUM(CASE
                                       WHEN xah.accounting_entry_status_code = 'F'
                                        AND NVL(xah.gl_transfer_status_code, '?') <> 'Y'
                                       THEN 1 ELSE 0
                                   END) AS final_untransferred_count,
                               SUM(CASE
                                       WHEN xah.accounting_entry_status_code = 'F'
                                        AND xah.gl_transfer_status_code = 'Y'
                                       THEN 1 ELSE 0
                                   END) AS successful_header_count
                        FROM   (
                                -- Unprocessed / error / draft Cost Management events:
                                -- carry the columns already read, no second XLA_EVENTS visit.
                                SELECT /*+ INDEX(xe XLA_EVENTS_N3) */
                                       xe.event_id,
                                       xe.entity_id,
                                       xe.event_date,
                                       xe.transaction_date,
                                       xe.event_status_code,
                                       xe.process_status_code
                                FROM   apps.xla_events@ADG xe
                                WHERE  xe.application_id = 707
                                AND    xe.event_date >= __START_DATE__
                                AND    xe.event_date <  __END_EXCL__
                                AND    xe.event_status_code <> 'N'
                                AND    xe.process_status_code IN ('U', 'I', 'R', 'D')
                                UNION
                                -- Final accounting not transferred to GL (small set).
                                SELECT /*+ LEADING(xah2 xe2)
                                           USE_NL(xe2)
                                           INDEX(xah2 XLA_AE_HEADERS_N5)
                                           INDEX(xe2 XLA_EVENTS_U1) */
                                       xe2.event_id,
                                       xe2.entity_id,
                                       xe2.event_date,
                                       xe2.transaction_date,
                                       xe2.event_status_code,
                                       xe2.process_status_code
                                FROM   apps.xla_ae_headers@ADG xah2,
                                       apps.xla_events@ADG xe2
                                WHERE  xah2.application_id = 707
                                AND    xah2.ledger_id IN (1003, 5001, 10001)
                                AND    xah2.accounting_date >= __START_DATE__
                                AND    xah2.accounting_date <  __END_EXCL__
                                AND    xah2.accounting_entry_status_code = 'F'
                                AND    xah2.gl_transfer_status_code = 'N'
                                AND    xah2.event_id IS NOT NULL
                                AND    xe2.application_id = 707
                                AND    xe2.event_id = xah2.event_id
                               ) ce,
                               xla.xla_transaction_entities@ADG xte,
                               apps.xla_ae_headers@ADG xah
                        WHERE  xte.application_id = 707
                        AND    xte.entity_id = ce.entity_id
                        AND    xte.ledger_id IN (1003, 5001, 10001)
                        AND    xah.application_id(+) = 707
                        AND    xah.event_id(+) = ce.event_id
                        AND    xah.ledger_id(+) = xte.ledger_id
                        GROUP BY xte.ledger_id,
                                 xte.security_id_int_1,
                                 xte.entity_code,
                                 xte.source_id_int_1,
                                 ce.event_id,
                                 ce.event_date,
                                 ce.transaction_date,
                                 ce.event_status_code,
                                 ce.process_status_code
                       ) e
               ) c
        WHERE  c.exception_type IS NOT NULL
        GROUP BY c.application_id,
                 c.ledger_id,
                 c.org_id,
                 c.entity_code,
                 c.exception_type
       ) s,
       apps.gl_ledgers@ADG gl,
       apps.hr_all_organization_units_tl@ADG haou
WHERE  gl.ledger_id = s.ledger_id
AND    haou.organization_id(+) = s.org_id
AND    haou.language(+) = 'US'
ORDER BY s.ledger_id,
         s.application_id,
         s.org_id,
         s.entity_code,
         s.exception_type~',
                    '__START_DATE__',
                    l_start_literal
                ),
                '__END_EXCL__',
                l_end_excl_literal
            ),
            '__TODAY__',
            l_today_literal
        );
        l_sql := REPLACE(l_sql, '@ADG', '@' || l_db_link);
        OPEN l_rc FOR l_sql;
        l_cursor_open := TRUE;
        LOOP
            FETCH l_rc BULK COLLECT INTO
                l_ledger_ids,
                l_ledger_names,
                l_org_ids,
                l_operating_units,
                l_application_ids,
                l_sla_sources,
                l_entity_codes,
                l_exception_types,
                l_event_counts,
                l_transaction_counts,
                l_earliest_exception_dates,
                l_latest_exception_dates,
                l_oldest_exception_age_days,
                l_severities
            LIMIT c_fetch_limit;
            EXIT WHEN l_ledger_ids.COUNT = 0;
            FOR i IN 1 .. l_ledger_ids.COUNT LOOP
                PIPE ROW (
                    xxme_sla_summary_row_ot(
                        l_ledger_ids(i),
                        l_ledger_names(i),
                        l_org_ids(i),
                        l_operating_units(i),
                        l_application_ids(i),
                        l_sla_sources(i),
                        l_entity_codes(i),
                        l_exception_types(i),
                        l_event_counts(i),
                        l_transaction_counts(i),
                        l_earliest_exception_dates(i),
                        l_latest_exception_dates(i),
                        l_oldest_exception_age_days(i),
                        l_severities(i),
                        l_refresh_ts
                    )
                );
            END LOOP;
        END LOOP;
        CLOSE l_rc;
        l_cursor_open := FALSE;
        RETURN;
    EXCEPTION
        WHEN NO_DATA_NEEDED THEN
            IF l_cursor_open THEN
                CLOSE l_rc;
            END IF;
            RETURN;
        WHEN OTHERS THEN
            IF l_cursor_open THEN
                CLOSE l_rc;
            END IF;
            RAISE;
    END get_summary;
END xxme_sla_summary_pkg_v2;
/
show errors package body xxme_sla_summary_pkg_v2

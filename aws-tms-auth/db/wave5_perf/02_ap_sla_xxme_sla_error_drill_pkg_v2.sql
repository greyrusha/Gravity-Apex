--------------------------------------------------------------------------------
-- 02_ap_sla_xxme_sla_error_drill_pkg_v2.sql
-- Wave 5 perf (target ap_sla) - App 128 only.
--
-- New package XXME_SLA_ERROR_DRILL_PKG_V2: copy of XXME_SLA_ERROR_DRILL_PKG
-- (deployed body 2026-11-20 17:17) with a faster remote cursor for Page 42
-- "Load SLA Accounting Errors Cache" (through XXME_EXC_CACHE_PKG_V2.load_sla_errors).
-- App 115 keeps calling the original XXME_SLA_ERROR_DRILL_PKG.
--
-- Same public signature, same SQL object types (XXME_SLA_ACCT_ERROR_OT/_NT).
--
-- Changes against the original remote cursor:
--   1. Root cause: the cursor drives XLA_AE_HEADERS by XLA_AE_HEADERS_N5
--      (ACCOUNTING_DATE, LEDGER_ID, GL_TRANSFER_STATUS_CODE) over a whole month and
--      then visits the table row of EVERY header of the ledger to test
--      ACCOUNTING_ENTRY_STATUS_CODE (not in any usable index). For Cost Management
--      that is 2.7-3.0 million table visits per month for ledger 1003.
--      Fix: add  NVL(xah.gl_transfer_status_code,'N') <> 'Y'  which N5 evaluates
--      in the index, so only untransferred headers are visited (2-12 per month).
--      Safe because SLA only transfers FINAL headers to GL: a header in status
--      I / RELATED_EVENT_ERROR is never GL_TRANSFER_STATUS_CODE = 'Y'. Verified on
--      live data (see 02_ap_sla_FINDINGS.md, parity section).
--   2. Classic comma joins with (+) instead of ANSI joins (standing rule for
--      remote SQL), literal application_id on every XLA table (partition pruning),
--      explicit INDEX(xah XLA_AE_HEADERS_N5) (standard Oracle index).
--   Output columns, ordering, validation and NO_DATA_NEEDED handling unchanged.
--
-- DO NOT RUN without approval. Compile spec before body; check show errors.
--------------------------------------------------------------------------------
set define off

CREATE OR REPLACE PACKAGE xxme_sla_error_drill_pkg_v2 AS
    FUNCTION get_errors
    (
        p_period_name     IN VARCHAR2,
        p_application_id  IN NUMBER,
        p_ledger_id       IN NUMBER,
        p_organization_id IN NUMBER,
        p_entity_code     IN VARCHAR2,
        p_db_link         IN VARCHAR2 DEFAULT NULL
    )
    RETURN xxme_sla_acct_error_nt PIPELINED;
END xxme_sla_error_drill_pkg_v2;
/
show errors package xxme_sla_error_drill_pkg_v2

CREATE OR REPLACE PACKAGE BODY xxme_sla_error_drill_pkg_v2 AS
    FUNCTION number_literal(p_value IN NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN TO_CHAR(
            TRUNC(p_value),
            'FM99999999999999999999999999999999999990',
            'NLS_NUMERIC_CHARACTERS=''.,'''
        );
    END number_literal;
    FUNCTION date_literal(p_value IN DATE) RETURN VARCHAR2 IS
    BEGIN
        RETURN
            'TO_DATE(''' || TO_CHAR(p_value, 'YYYYMMDDHH24MISS') ||
            ''',''YYYYMMDDHH24MISS'')';
    END date_literal;
    FUNCTION get_errors
    (
        p_period_name     IN VARCHAR2,
        p_application_id  IN NUMBER,
        p_ledger_id       IN NUMBER,
        p_organization_id IN NUMBER,
        p_entity_code     IN VARCHAR2,
        p_db_link         IN VARCHAR2
    )
    RETURN xxme_sla_acct_error_nt PIPELINED
    IS
        l_db_link         VARCHAR2(30) := xxme_db_source_pkg.normalize_db_link(p_db_link);
        l_period_name     VARCHAR2(30) := UPPER(TRIM(p_period_name));
        l_application_id  NUMBER       := TRUNC(p_application_id);
        l_ledger_id       NUMBER       := TRUNC(p_ledger_id);
        l_organization_id NUMBER       := TRUNC(p_organization_id);
        l_entity_code     VARCHAR2(30) := UPPER(TRIM(p_entity_code));
        l_period_sql      VARCHAR2(2000);
        l_sql             VARCHAR2(32767);
        l_org_predicate   VARCHAR2(200);
        l_start_date      DATE;
        l_end_date        DATE;
        l_rc              SYS_REFCURSOR;
        l_open            BOOLEAN := FALSE;
        c_fetch_limit     CONSTANT PLS_INTEGER := 500;
        TYPE t_number_tab IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
        TYPE t_date_tab IS TABLE OF DATE INDEX BY PLS_INTEGER;
        TYPE t_varchar20_tab IS TABLE OF VARCHAR2(20) INDEX BY PLS_INTEGER;
        TYPE t_varchar30_tab IS TABLE OF VARCHAR2(30) INDEX BY PLS_INTEGER;
        TYPE t_varchar40_tab IS TABLE OF VARCHAR2(40) INDEX BY PLS_INTEGER;
        TYPE t_varchar100_tab IS TABLE OF VARCHAR2(100) INDEX BY PLS_INTEGER;
        TYPE t_varchar240_tab IS TABLE OF VARCHAR2(240) INDEX BY PLS_INTEGER;
        TYPE t_varchar4000_tab IS TABLE OF VARCHAR2(4000) INDEX BY PLS_INTEGER;
        l_accounting_error_ids          t_number_tab;
        l_result_application_ids        t_number_tab;
        l_sla_sources                   t_varchar30_tab;
        l_result_ledger_ids             t_number_tab;
        l_ledger_names                  t_varchar240_tab;
        l_result_organization_ids       t_number_tab;
        l_result_entity_codes           t_varchar30_tab;
        l_source_transaction_ids        t_number_tab;
        l_transaction_numbers           t_varchar240_tab;
        l_event_ids                     t_number_tab;
        l_event_type_codes              t_varchar30_tab;
        l_event_status_codes            t_varchar30_tab;
        l_process_status_codes          t_varchar30_tab;
        l_transaction_dates             t_date_tab;
        l_ae_header_ids                 t_number_tab;
        l_ae_line_nums                  t_number_tab;
        l_accounting_dates              t_date_tab;
        l_accounting_entry_status_codes t_varchar30_tab;
        l_gl_transfer_status_codes      t_varchar30_tab;
        l_message_numbers               t_varchar100_tab;
        l_error_source_codes            t_varchar30_tab;
        l_error_messages                t_varchar4000_tab;
        l_error_creation_dates          t_date_tab;
        l_error_age_days_tab            t_number_tab;
        l_exception_types               t_varchar40_tab;
        l_severities                    t_varchar20_tab;
        l_refresh_timestamps            t_date_tab;
    BEGIN
        IF l_period_name IS NULL THEN
            RAISE_APPLICATION_ERROR(-20001, 'Accounting period is required.');
        END IF;
        IF l_application_id IS NULL
           OR l_application_id NOT IN (200, 222, 707)
        THEN
            RAISE_APPLICATION_ERROR(
                -20003,
                'Application ID is outside the approved SLA scope.'
            );
        END IF;
        IF l_ledger_id IS NULL
           OR l_ledger_id NOT IN (1003, 5001, 10001)
        THEN
            RAISE_APPLICATION_ERROR(
                -20004,
                'Ledger ID is outside the approved ledger scope.'
            );
        END IF;
        IF l_entity_code IS NULL THEN
            RAISE_APPLICATION_ERROR(-20005, 'Entity code is required.');
        END IF;
        IF p_application_id <> l_application_id
           OR p_ledger_id <> l_ledger_id
           OR (
               p_organization_id IS NOT NULL
               AND p_organization_id <> l_organization_id
           )
        THEN
            RAISE_APPLICATION_ERROR(-20006, 'Identifier values must be integers.');
        END IF;
        l_period_sql :=
            'SELECT MIN(gps.start_date), MAX(gps.end_date) ' ||
            'FROM apps.gl_period_statuses@ADG gps ' ||
            'WHERE gps.application_id = 101 ' ||
            'AND gps.ledger_id = ' || number_literal(l_ledger_id) || ' ' ||
            'AND UPPER(gps.period_name) = ' ||
            DBMS_ASSERT.ENQUOTE_LITERAL(l_period_name);
        l_period_sql := REPLACE(l_period_sql, '@ADG', '@' || l_db_link);
        EXECUTE IMMEDIATE l_period_sql INTO l_start_date, l_end_date;
        IF l_start_date IS NULL OR l_end_date IS NULL THEN
            RAISE_APPLICATION_ERROR(
                -20002,
                'Accounting period was not found for the selected ledger.'
            );
        END IF;
        IF l_organization_id IS NULL THEN
            l_org_predicate := NULL;
        ELSE
            l_org_predicate :=
                ' AND xte.security_id_int_1 = ' ||
                number_literal(l_organization_id);
        END IF;
        l_sql := q'~
SELECT /*+ DRIVING_SITE(xah) LEADING(xah xe xte) INDEX(xah XLA_AE_HEADERS_N5) USE_NL(xe xte ae gl) */
       NVL(ae.accounting_error_id, -xah.ae_header_id)
           AS accounting_error_id,
       xah.application_id,
       CASE xah.application_id
           WHEN 200 THEN 'PAYABLES'
           WHEN 222 THEN 'RECEIVABLES'
           WHEN 707 THEN 'COST MANAGEMENT'
       END AS sla_source,
       xah.ledger_id,
       gl.name AS ledger_name,
       xte.security_id_int_1 AS organization_id,
       xte.entity_code,
       xte.source_id_int_1 AS source_transaction_id,
       xte.transaction_number,
       xe.event_id,
       xe.event_type_code,
       xe.event_status_code,
       xe.process_status_code,
       xe.transaction_date,
       xah.ae_header_id,
       ae.ae_line_num,
       xah.accounting_date,
       xah.accounting_entry_status_code,
       xah.gl_transfer_status_code,
       TO_CHAR(ae.message_number) AS message_number,
       NVL(ae.error_source_code, 'XLA_AE_HEADERS') AS error_source_code,
       CASE
           WHEN ae.accounting_error_id IS NOT NULL
           THEN SUBSTR(ae.encoded_msg, 1, 4000)
           ELSE 'Accounting header is in error status, but no detailed XLA error message is available.'
       END AS error_message,
       NVL(ae.creation_date, xah.creation_date) AS error_creation_date,
       TRUNC(SYSDATE) -
           TRUNC(NVL(xah.accounting_date, xe.transaction_date))
           AS error_age_days,
       'PROCESSING/ACCOUNTING ERROR' AS exception_type,
       'RED' AS severity,
       SYSDATE AS refresh_timestamp
  FROM apps.xla_ae_headers@ADG xah,
       apps.xla_events@ADG xe,
       xla.xla_transaction_entities@ADG xte,
       apps.xla_accounting_errors@ADG ae,
       apps.gl_ledgers@ADG gl
 WHERE xah.application_id = __APPLICATION_ID__
   AND xah.ledger_id = __LEDGER_ID__
   AND xah.accounting_date >= __START_DATE__
   AND xah.accounting_date < __END_DATE__ + 1
   AND xah.accounting_entry_status_code
       IN ('I', 'RELATED_EVENT_ERROR')
   AND NVL(xah.gl_transfer_status_code, 'N') <> 'Y'
   AND xe.application_id = __APPLICATION_ID__
   AND xe.event_id = xah.event_id
   AND xte.application_id = __APPLICATION_ID__
   AND xte.entity_id = xe.entity_id
   AND UPPER(xte.entity_code) = __ENTITY_CODE__
   __ORG_PREDICATE__
   AND ae.application_id(+) = __APPLICATION_ID__
   AND ae.ae_header_id(+) = xah.ae_header_id
   AND ae.event_id(+) = xah.event_id
   AND gl.ledger_id(+) = xah.ledger_id
   AND NOT EXISTS
       (
           SELECT /*+ INDEX(successful_xah) */ 1
             FROM apps.xla_ae_headers@ADG successful_xah
            WHERE successful_xah.application_id = __APPLICATION_ID__
              AND successful_xah.event_id = xah.event_id
              AND successful_xah.ledger_id = xah.ledger_id
              AND successful_xah.accounting_entry_status_code = 'F'
              AND successful_xah.gl_transfer_status_code = 'Y'
       )
 ORDER BY xe.transaction_date,
          xe.event_id,
          xah.ae_header_id,
          ae.accounting_error_id
~';
        l_sql := REPLACE(
            l_sql,
            '__APPLICATION_ID__',
            number_literal(l_application_id)
        );
        l_sql := REPLACE(
            l_sql,
            '__LEDGER_ID__',
            number_literal(l_ledger_id)
        );
        l_sql := REPLACE(l_sql, '__START_DATE__', date_literal(l_start_date));
        l_sql := REPLACE(l_sql, '__END_DATE__', date_literal(l_end_date));
        l_sql := REPLACE(
            l_sql,
            '__ENTITY_CODE__',
            DBMS_ASSERT.ENQUOTE_LITERAL(l_entity_code)
        );
        l_sql := REPLACE(l_sql, '__ORG_PREDICATE__', l_org_predicate);
        l_sql := REPLACE(l_sql, '@ADG', '@' || l_db_link);
        OPEN l_rc FOR l_sql;
        l_open := TRUE;
        LOOP
            FETCH l_rc BULK COLLECT INTO
                l_accounting_error_ids,
                l_result_application_ids,
                l_sla_sources,
                l_result_ledger_ids,
                l_ledger_names,
                l_result_organization_ids,
                l_result_entity_codes,
                l_source_transaction_ids,
                l_transaction_numbers,
                l_event_ids,
                l_event_type_codes,
                l_event_status_codes,
                l_process_status_codes,
                l_transaction_dates,
                l_ae_header_ids,
                l_ae_line_nums,
                l_accounting_dates,
                l_accounting_entry_status_codes,
                l_gl_transfer_status_codes,
                l_message_numbers,
                l_error_source_codes,
                l_error_messages,
                l_error_creation_dates,
                l_error_age_days_tab,
                l_exception_types,
                l_severities,
                l_refresh_timestamps
            LIMIT c_fetch_limit;
            EXIT WHEN l_accounting_error_ids.COUNT = 0;
            FOR i IN 1 .. l_accounting_error_ids.COUNT LOOP
                PIPE ROW
                (
                    xxme_sla_acct_error_ot
                    (
                        l_accounting_error_ids(i),
                        l_result_application_ids(i),
                        l_sla_sources(i),
                        l_result_ledger_ids(i),
                        l_ledger_names(i),
                        l_result_organization_ids(i),
                        l_result_entity_codes(i),
                        l_source_transaction_ids(i),
                        l_transaction_numbers(i),
                        l_event_ids(i),
                        l_event_type_codes(i),
                        l_event_status_codes(i),
                        l_process_status_codes(i),
                        l_transaction_dates(i),
                        l_ae_header_ids(i),
                        l_ae_line_nums(i),
                        l_accounting_dates(i),
                        l_accounting_entry_status_codes(i),
                        l_gl_transfer_status_codes(i),
                        l_message_numbers(i),
                        l_error_source_codes(i),
                        l_error_messages(i),
                        l_error_creation_dates(i),
                        l_error_age_days_tab(i),
                        l_exception_types(i),
                        l_severities(i),
                        l_refresh_timestamps(i)
                    )
                );
            END LOOP;
        END LOOP;
        CLOSE l_rc;
        l_open := FALSE;
        RETURN;
    EXCEPTION
        WHEN NO_DATA_NEEDED THEN
            IF l_open THEN
                CLOSE l_rc;
            END IF;
            RETURN;
        WHEN OTHERS THEN
            IF l_open THEN
                CLOSE l_rc;
            END IF;
            RAISE;
    END get_errors;
END xxme_sla_error_drill_pkg_v2;
/
show errors package body xxme_sla_error_drill_pkg_v2

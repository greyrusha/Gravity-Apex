--------------------------------------------------------------------------------
-- 02_ap_sla_bench.sql  (READ-ONLY benchmark, target ap_sla)
--
-- Runs the remote cursors of Page 20 / 41 / 42 exactly the way the packages run
-- them (dynamic SQL text, OPEN FOR, fetch all rows), baseline text next to the
-- candidate text, and prints for each run: rows, sum(EVENT_COUNT), a row checksum
-- and the elapsed seconds, per ledger.
--   * Baseline SQL texts are copied byte-for-byte from the deployed bodies of
--     XXME_SLA_SUMMARY_PKG, XXME_SLA_ERROR_DRILL_PKG and XXME_AP_AR_DETAIL_PKG.
--   * Candidate SQL texts are copied byte-for-byte from
--     02_ap_sla_xxme_sla_summary_pkg_v2.sql and 02_ap_sla_xxme_sla_error_drill_pkg_v2.sql.
--   * Checksum = sum(dbms_utility.get_hash_value(all columns except
--     REFRESH_TIMESTAMP joined with '|')), NLS date format fixed below.
--   * Nothing is written: no DML, no DDL, no APEX collections.
--
-- Run (Git Bash):
--   export MSYS_NO_PATHCONV=1 && timeout 900 /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @02_ap_sla_bench.sql
-- Parameters: edit the period list in the main block (default NOV-2026 and DEC-2026).
--------------------------------------------------------------------------------
set serveroutput on size unlimited
set define off
set feedback off
alter session set nls_date_format = 'YYYY-MM-DD HH24:MI:SS';
alter session set nls_numeric_characters = '.,';

declare
  c_cm_base  constant varchar2(32767) := q'~WITH
candidate_events_raw AS
(
    -- Cost Management: use the process-status index and validate the SLA event date.
    SELECT /*+ LEADING(xe)
               INDEX(xe XLA_EVENTS_N3) */
           xe.application_id,
           xe.event_id
    FROM   apps.xla_events@ADG xe
    WHERE  xe.application_id = 707
    AND    xe.event_date >= __START_DATE__
    AND    xe.event_date <  __END_EXCL__
    AND    xe.event_status_code <> 'N'
    AND    xe.process_status_code IN ('U', 'I', 'R', 'D')
    UNION ALL
    -- Cost Management: only final accounting not transferred to GL.
    -- Draft/error headers are reached through the event branch above.
    SELECT /*+ INDEX(xah XLA_AE_HEADERS_N5) */
           xah.application_id,
           xah.event_id
    FROM   apps.xla_ae_headers@ADG xah
    WHERE  xah.application_id = 707
    AND    xah.ledger_id IN (1003, 5001, 10001)
    AND    xah.accounting_date >= __START_DATE__
    AND    xah.accounting_date <  __END_EXCL__
    AND    xah.accounting_entry_status_code = 'F'
    AND    xah.gl_transfer_status_code = 'N'
    AND    xah.event_id IS NOT NULL
),
candidate_events AS
(
    SELECT DISTINCT application_id, event_id
    FROM candidate_events_raw
),
event_evaluation AS
(
    SELECT /*+ LEADING(ce xe xte xah)
               USE_NL(xe xte xah)
               INDEX(xe XLA_EVENTS_U1)
               INDEX(xte XLA_TRANSACTION_ENTITIES_U1) */
           xe.application_id,
           xte.ledger_id,
           xte.security_id_int_1 AS org_id,
           xte.entity_code,
           xte.source_id_int_1 AS transaction_id,
           xe.event_id,
           xe.event_date,
           xe.transaction_date,
           xe.event_status_code,
           xe.process_status_code,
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
    FROM   candidate_events ce
           JOIN apps.xla_events@ADG xe
             ON xe.application_id = ce.application_id
            AND xe.event_id = ce.event_id
           JOIN xla.xla_transaction_entities@ADG xte
             ON xte.application_id = xe.application_id
            AND xte.entity_id = xe.entity_id
           LEFT JOIN apps.xla_ae_headers@ADG xah
             ON xah.application_id = xe.application_id
            AND xah.event_id = xe.event_id
            AND xah.ledger_id = xte.ledger_id
    WHERE  xte.ledger_id IN (1003, 5001, 10001)
    GROUP BY xe.application_id,
             xte.ledger_id,
             xte.security_id_int_1,
             xte.entity_code,
             xte.source_id_int_1,
             xe.event_id,
             xe.event_date,
             xe.transaction_date,
             xe.event_status_code,
             xe.process_status_code
),
classified AS
(
    SELECT e.*,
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
    FROM event_evaluation e
),
summary AS
(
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
    FROM   classified c
    WHERE  c.exception_type IS NOT NULL
    GROUP BY c.application_id,
             c.ledger_id,
             c.org_id,
             c.entity_code,
             c.exception_type
)
SELECT /*+ DRIVING_SITE(gl) */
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
FROM   summary s
       JOIN apps.gl_ledgers@ADG gl
         ON gl.ledger_id = s.ledger_id
       LEFT JOIN apps.hr_all_organization_units_tl@ADG haou
         ON haou.organization_id = s.org_id
        AND haou.language = 'US'
ORDER BY s.ledger_id,
         s.application_id,
         s.org_id,
         s.entity_code,
         s.exception_type~';
  c_cm_cand  constant varchar2(32767) := q'~SELECT /*+ DRIVING_SITE(gl) */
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
         s.exception_type~';
  c_p42_base constant varchar2(32767) := q'~
SELECT /*+ DRIVING_SITE(xah) LEADING(xah xe xte) USE_NL(xe xte ae gl) */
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
  FROM apps.xla_ae_headers@ADG xah
  JOIN apps.xla_events@ADG xe
    ON xe.application_id = xah.application_id
   AND xe.event_id = xah.event_id
  JOIN xla.xla_transaction_entities@ADG xte
    ON xte.application_id = xe.application_id
   AND xte.entity_id = xe.entity_id
  LEFT JOIN apps.xla_accounting_errors@ADG ae
    ON ae.application_id = xah.application_id
   AND ae.ae_header_id = xah.ae_header_id
   AND ae.event_id = xah.event_id
  LEFT JOIN apps.gl_ledgers@ADG gl
    ON gl.ledger_id = xah.ledger_id
 WHERE xah.application_id = __APPLICATION_ID__
   AND xah.ledger_id = __LEDGER_ID__
   AND xah.accounting_date >= __START_DATE__
   AND xah.accounting_date < __END_DATE__ + 1
   AND xah.accounting_entry_status_code
       IN ('I', 'RELATED_EVENT_ERROR')
   AND UPPER(xte.entity_code) = __ENTITY_CODE__
   __ORG_PREDICATE__
   AND NOT EXISTS
       (
           SELECT /*+ INDEX(successful_xah) */ 1
             FROM apps.xla_ae_headers@ADG successful_xah
            WHERE successful_xah.application_id = xah.application_id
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
  c_p42_cand constant varchar2(32767) := q'~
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
  c_ap_base  constant varchar2(32767) := q'~WITH
candidate_events_raw AS
(
    SELECT /*+ INDEX(xe XLA_EVENTS_N3) */
           xe.event_id
    FROM   apps.xla_events@ADG xe
    WHERE  xe.application_id = __APP_ID__
    AND    xe.event_date >= __START_DATE__
    AND    xe.event_date <  __END_EXCL__
    AND   (__APP_ID__ <> 200 OR xe.event_status_code <> 'N')
    AND    xe.process_status_code IN ('U', 'I', 'R', 'D', 'E', 'Z')
    UNION ALL
    SELECT /*+ INDEX(xah XLA_AE_HEADERS_N5) */
           xah.event_id
    FROM   apps.xla_ae_headers@ADG xah
    WHERE  xah.application_id = __APP_ID__
    AND    xah.ledger_id IN (1003, 5001, 10001)
    AND    xah.accounting_date >= __START_DATE__
    AND    xah.accounting_date <  __END_EXCL__
    AND   (NVL(xah.accounting_entry_status_code, '?') <> 'F'
           OR NVL(xah.gl_transfer_status_code, '?') <> 'Y')
    AND    xah.event_id IS NOT NULL
),
candidate_events AS
(
    SELECT DISTINCT event_id FROM candidate_events_raw
),
event_evaluation AS
(
    SELECT /*+ LEADING(ce xe xte xah)
               USE_NL(xe xte xah)
               INDEX(xe XLA_EVENTS_U1)
               INDEX(xte XLA_TRANSACTION_ENTITIES_U1) */
           xte.ledger_id,
           xte.security_id_int_1 org_id,
           xte.entity_code,
           xte.source_id_int_1 transaction_id,
           xe.event_id,
           xe.event_date,
           xe.event_status_code,
           xe.process_status_code,
           MAX(xah.accounting_date) accounting_date,
           SUM(CASE WHEN xah.accounting_entry_status_code IN
                    ('I', 'RELATED_EVENT_ERROR') THEN 1 ELSE 0 END)
               error_header_count,
           SUM(CASE WHEN xah.ae_header_id IS NOT NULL
                     AND NVL(xah.accounting_entry_status_code, '?') NOT IN
                         ('F', 'D', 'I', 'RELATED_EVENT_ERROR')
                    THEN 1 ELSE 0 END) other_nonfinal_header_count,
           SUM(CASE WHEN xah.accounting_entry_status_code = 'D'
                    THEN 1 ELSE 0 END) draft_header_count,
           SUM(CASE WHEN xah.accounting_entry_status_code = 'F'
                     AND NVL(xah.gl_transfer_status_code, '?') <> 'Y'
                    THEN 1 ELSE 0 END) final_untransferred_count,
           SUM(CASE WHEN xah.accounting_entry_status_code = 'F'
                     AND xah.gl_transfer_status_code = 'Y'
                    THEN 1 ELSE 0 END) successful_header_count
    FROM   candidate_events ce
           JOIN apps.xla_events@ADG xe
             ON xe.application_id = __APP_ID__
            AND xe.event_id = ce.event_id
           JOIN xla.xla_transaction_entities@ADG xte
             ON xte.application_id = xe.application_id
            AND xte.entity_id = xe.entity_id
           LEFT JOIN apps.xla_ae_headers@ADG xah
             ON xah.application_id = xe.application_id
            AND xah.event_id = xe.event_id
            AND xah.ledger_id = xte.ledger_id
    WHERE  xte.ledger_id IN (1003, 5001, 10001)
    GROUP BY xte.ledger_id, xte.security_id_int_1, xte.entity_code,
             xte.source_id_int_1, xe.event_id, xe.event_date,
             xe.event_status_code, xe.process_status_code
),
classified AS
(
    SELECT e.*,
           CASE
             WHEN successful_header_count > 0 THEN NULL
             WHEN error_header_count > 0 OR process_status_code IN ('I','R')
               THEN 'PROCESSING/ACCOUNTING ERROR'
             WHEN draft_header_count > 0 OR other_nonfinal_header_count > 0
               THEN 'ACCOUNTING NOT FINAL'
             WHEN final_untransferred_count > 0 THEN 'NOT TRANSFERRED TO GL'
             WHEN process_status_code <> 'P'
               THEN 'UNPROCESSED EVENT'
           END exception_type,
           CASE
             WHEN error_header_count > 0 OR draft_header_count > 0
               OR other_nonfinal_header_count > 0
               OR final_untransferred_count > 0
             THEN accounting_date ELSE event_date
           END exception_date
    FROM event_evaluation e
),
summary AS
(
    SELECT c.ledger_id, c.org_id, c.entity_code, c.exception_type,
           COUNT(DISTINCT c.event_id) event_count,
           COUNT(DISTINCT c.transaction_id) transaction_count,
           MIN(c.exception_date) earliest_exception_date,
           MAX(c.exception_date) latest_exception_date
    FROM classified c
    WHERE c.exception_type IS NOT NULL
    GROUP BY c.ledger_id, c.org_id, c.entity_code, c.exception_type
)
SELECT /*+ DRIVING_SITE(gl) */
       s.ledger_id,
       gl.name,
       s.org_id,
       TRIM(haou.name) AS operating_unit,
       s.entity_code,
       s.exception_type,
       s.event_count,
       s.transaction_count,
       s.earliest_exception_date,
       s.latest_exception_date,
       __TODAY__ - TRUNC(s.earliest_exception_date) age_days,
       CASE
         WHEN s.exception_type IN
              ('PROCESSING/ACCOUNTING ERROR','NOT TRANSFERRED TO GL') THEN 'RED'
         WHEN __TODAY__ - TRUNC(s.earliest_exception_date) >= 5 THEN 'RED'
         WHEN s.exception_type = 'ACCOUNTING NOT FINAL'
           OR __TODAY__ - TRUNC(s.earliest_exception_date) >= 2 THEN 'AMBER'
         ELSE 'INFORMATIONAL'
       END severity
FROM summary s
     JOIN apps.gl_ledgers@ADG gl
       ON gl.ledger_id = s.ledger_id
     LEFT JOIN apps.hr_all_organization_units_tl@ADG haou
       ON haou.organization_id = s.org_id
      AND haou.language = 'US'
ORDER BY s.ledger_id, s.org_id, s.entity_code, s.exception_type~';

  type t_num_tab is table of number index by pls_integer;

  function number_literal(p_value in number) return varchar2 is
  begin
    return to_char(trunc(p_value),'FM99999999999999999999999999999999999990','NLS_NUMERIC_CHARACTERS=''.,''');
  end number_literal;

  function date_literal(p_value in date) return varchar2 is
  begin
    return 'TO_DATE('''||to_char(p_value,'YYYYMMDDHH24MISS')||''',''YYYYMMDDHH24MISS'')';
  end date_literal;

  -- same date handling as XXME_SLA_SUMMARY_PKG / XXME_AP_AR_DETAIL_PKG.get_summary
  procedure summary_dates(p_app in number, p_period in varchar2,
                          p_start out varchar2, p_end_excl out varchar2, p_today out varchar2,
                          p_skip out boolean) is
    l_start date; l_end date; l_end_excl date; l_today date := trunc(sysdate);
  begin
    execute immediate
      'select min(gps.start_date), max(gps.end_date) from apps.gl_period_statuses@ADG gps '||
      'where gps.application_id = :1 and gps.ledger_id in (1003, 5001, 10001) and gps.period_name = :2'
      into l_start, l_end using p_app, p_period;
    p_skip := l_start is null or l_end is null;
    if p_skip then return; end if;
    l_end_excl := least(trunc(l_end), l_today) + 1;
    p_skip := l_end_excl <= trunc(l_start);
    p_start    := 'DATE '||dbms_assert.enquote_literal(to_char(trunc(l_start),'YYYY-MM-DD'));
    p_end_excl := 'DATE '||dbms_assert.enquote_literal(to_char(l_end_excl,'YYYY-MM-DD'));
    p_today    := 'DATE '||dbms_assert.enquote_literal(to_char(l_today,'YYYY-MM-DD'));
  end summary_dates;

  function cm_sql(p_tmpl in varchar2, p_period in varchar2) return varchar2 is
    s varchar2(30); e varchar2(30); t varchar2(30); k boolean;
  begin
    summary_dates(101, p_period, s, e, t, k);
    if k then return null; end if;
    return replace(replace(replace(p_tmpl,'__START_DATE__',s),'__END_EXCL__',e),'__TODAY__',t);
  end cm_sql;

  function ap_sql(p_tmpl in varchar2, p_app in number, p_period in varchar2) return varchar2 is
    s varchar2(30); e varchar2(30); t varchar2(30); k boolean; l varchar2(32767);
  begin
    summary_dates(p_app, p_period, s, e, t, k);
    if k then return null; end if;
    l := replace(p_tmpl,'__APP_ID__',to_char(p_app));
    l := replace(l,'__START_DATE__',s);
    l := replace(l,'__END_EXCL__',e);
    l := replace(l,'__TODAY__',t);
    return l;
  end ap_sql;

  -- same literal building as XXME_SLA_ERROR_DRILL_PKG.get_errors
  function p42_sql(p_tmpl in varchar2, p_period in varchar2, p_app in number, p_ledger in number,
                   p_org in number, p_entity in varchar2) return varchar2 is
    l_start date; l_end date; l varchar2(32767);
  begin
    execute immediate
      'SELECT MIN(gps.start_date), MAX(gps.end_date) FROM apps.gl_period_statuses@ADG gps '||
      'WHERE gps.application_id = 101 AND gps.ledger_id = '||number_literal(p_ledger)||
      ' AND UPPER(gps.period_name) = '||dbms_assert.enquote_literal(upper(trim(p_period)))
      into l_start, l_end;
    l := replace(p_tmpl,'__APPLICATION_ID__',number_literal(p_app));
    l := replace(l,'__LEDGER_ID__',number_literal(p_ledger));
    l := replace(l,'__START_DATE__',date_literal(l_start));
    l := replace(l,'__END_DATE__',date_literal(l_end));
    l := replace(l,'__ENTITY_CODE__',dbms_assert.enquote_literal(upper(trim(p_entity))));
    l := replace(l,'__ORG_PREDICATE__',
                 case when p_org is null then null
                      else ' AND xte.security_id_int_1 = '||number_literal(p_org) end);
    return l;
  end p42_sql;

  procedure bench(p_label in varchar2, p_sql in varchar2) is
    l_rc     sys_refcursor;
    l_c      integer;
    l_desc   dbms_sql.desc_tab2;
    l_cols   integer;
    l_val    varchar2(4000);
    l_row    varchar2(32767);
    l_led    pls_integer;
    l_ledcol pls_integer := 0;
    l_evcol  pls_integer := 0;
    l_t0     number;
    l_secs   number;
    l_cnt    t_num_tab;
    l_ev     t_num_tab;
    l_chk    t_num_tab;
    l_tot_n  number := 0;
    l_tot_e  number := 0;
    l_tot_c  number := 0;
    l_h      number;
    l_evval  number;
    l_i      pls_integer;
  begin
    if p_sql is null then
      dbms_output.put_line(rpad(p_label,40)||' skipped (future period or no period)');
      return;
    end if;
    l_t0 := dbms_utility.get_time;
    open l_rc for p_sql;
    l_c := dbms_sql.to_cursor_number(l_rc);
    dbms_sql.describe_columns2(l_c, l_cols, l_desc);
    for i in 1 .. l_cols loop
      dbms_sql.define_column(l_c, i, l_val, 4000);
      if l_desc(i).col_name = 'LEDGER_ID'   then l_ledcol := i; end if;
      if l_desc(i).col_name = 'EVENT_COUNT' then l_evcol  := i; end if;
    end loop;
    while dbms_sql.fetch_rows(l_c) > 0 loop
      l_row := null;
      l_led := 0;
      l_evval := 0;
      for i in 1 .. l_cols loop
        dbms_sql.column_value(l_c, i, l_val);
        if i = l_ledcol then l_led := to_number(l_val); end if;
        if l_desc(i).col_name <> 'REFRESH_TIMESTAMP' then
          l_row := l_row||'|'||l_val;
        end if;
        if i = l_evcol then
          l_evval := nvl(to_number(l_val), 0);
        end if;
      end loop;
      if not l_cnt.exists(l_led) then l_cnt(l_led) := 0; l_chk(l_led) := 0; l_ev(l_led) := 0; end if;
      l_ev(l_led) := l_ev(l_led) + l_evval;
      l_h := dbms_utility.get_hash_value(substr(l_row,1,32000), 0, 1073741824);
      l_cnt(l_led) := l_cnt(l_led) + 1;
      l_chk(l_led) := l_chk(l_led) + l_h;
    end loop;
    dbms_sql.close_cursor(l_c);
    l_secs := (dbms_utility.get_time - l_t0) / 100;
    l_i := l_cnt.first;
    while l_i is not null loop
      dbms_output.put_line(rpad(p_label,40)||' ledger='||rpad(l_i,6)||' rows='||rpad(l_cnt(l_i),5)||
                           ' events='||rpad(l_ev(l_i),7)||' chk='||l_chk(l_i));
      l_tot_n := l_tot_n + l_cnt(l_i); l_tot_e := l_tot_e + l_ev(l_i); l_tot_c := l_tot_c + l_chk(l_i);
      l_i := l_cnt.next(l_i);
    end loop;
    dbms_output.put_line(rpad(p_label,40)||' ALL    rows='||rpad(l_tot_n,5)||' events='||rpad(l_tot_e,7)||
                         ' chk='||l_tot_c||'  secs='||to_char(l_secs,'990.00'));
  exception
    when others then
      if dbms_sql.is_open(l_c) then dbms_sql.close_cursor(l_c); end if;
      dbms_output.put_line(rpad(p_label,40)||' ERROR '||sqlerrm);
  end bench;

  -- Synthetic scale test only (not a page parameter set): drive the event branch by
  -- XLA_EVENTS_N1 (transaction_date) over a day window for ALL process statuses incl. 'P', so
  -- the same join/aggregation work runs for a month-end sized candidate set.
  function cm_sql_scale(p_tmpl in varchar2, p_from in date, p_to_excl in date) return varchar2 is
    l varchar2(32767) := p_tmpl;
  begin
    l := replace(l, 'INDEX(xe XLA_EVENTS_N3)', 'INDEX(xe XLA_EVENTS_N1)');
    l := replace(l, 'xe.event_date >= __START_DATE__', 'xe.transaction_date >= __START_DATE__');
    l := replace(l, 'xe.event_date <  __END_EXCL__', 'xe.transaction_date <  __END_EXCL__');
    l := replace(l, q'[xe.process_status_code IN ('U', 'I', 'R', 'D')]', q'[xe.process_status_code IN ('U', 'I', 'R', 'D', 'P')]');
    l := replace(l, '__START_DATE__', 'DATE '||dbms_assert.enquote_literal(to_char(p_from,'YYYY-MM-DD')));
    l := replace(l, '__END_EXCL__', 'DATE '||dbms_assert.enquote_literal(to_char(p_to_excl,'YYYY-MM-DD')));
    l := replace(l, '__TODAY__', 'DATE '||dbms_assert.enquote_literal(to_char(trunc(sysdate),'YYYY-MM-DD')));
    return l;
  end cm_sql_scale;

begin
  dbms_output.put_line('02_ap_sla_bench  run at '||to_char(sysdate,'YYYY-MM-DD HH24:MI:SS')||'  (rows / sum(event_count) / checksum must match base vs cand per ledger)');
  ------------------------------------------------------------------ Page 41 (Cost Management SLA, RUN_SLA)
  for r in 1 .. 2 loop
    bench('P41 CM NOV-2026 cand r'||r, cm_sql(c_cm_cand, 'NOV-2026'));
    bench('P41 CM NOV-2026 base r'||r, cm_sql(c_cm_base, 'NOV-2026'));
    bench('P41 CM DEC-2026 base r'||r, cm_sql(c_cm_base, 'DEC-2026'));
    bench('P41 CM DEC-2026 cand r'||r, cm_sql(c_cm_cand, 'DEC-2026'));
  end loop;
  ------------------------------------------------------------------ Page 41 synthetic month-end scale (same cursor shape, all event statuses of 1 day)
  for r in 1 .. 2 loop
    bench('SCALE CM 11-30 base r'||r, cm_sql_scale(c_cm_base, date '2026-11-30', date '2026-12-01'));
    bench('SCALE CM 11-30 cand r'||r, cm_sql_scale(c_cm_cand, date '2026-11-30', date '2026-12-01'));
  end loop;
  ------------------------------------------------------------------ Page 42 (SLA Accounting Errors drill)
  for r in 1 .. 2 loop
    for l in (select column_value ledger_id from table(sys.odcinumberlist(1003, 5001, 10001))) loop
      bench('P42 707 NOV '||l.ledger_id||' MTL cand r'||r, p42_sql(c_p42_cand,'NOV-2026',707,l.ledger_id,null,'MTL_ACCOUNTING_EVENTS'));
      bench('P42 707 NOV '||l.ledger_id||' MTL base r'||r, p42_sql(c_p42_base,'NOV-2026',707,l.ledger_id,null,'MTL_ACCOUNTING_EVENTS'));
      bench('P42 707 DEC '||l.ledger_id||' MTL base r'||r, p42_sql(c_p42_base,'DEC-2026',707,l.ledger_id,null,'MTL_ACCOUNTING_EVENTS'));
      bench('P42 707 DEC '||l.ledger_id||' MTL cand r'||r, p42_sql(c_p42_cand,'DEC-2026',707,l.ledger_id,null,'MTL_ACCOUNTING_EVENTS'));
      bench('P42 200 NOV '||l.ledger_id||' AP_INV cand r'||r, p42_sql(c_p42_cand,'NOV-2026',200,l.ledger_id,null,'AP_INVOICES'));
      bench('P42 200 NOV '||l.ledger_id||' AP_INV base r'||r, p42_sql(c_p42_base,'NOV-2026',200,l.ledger_id,null,'AP_INVOICES'));
    end loop;
    bench('P42 707 NOV 5001 org45204 MTL cand r'||r, p42_sql(c_p42_cand,'NOV-2026',707,5001,45204,'MTL_ACCOUNTING_EVENTS'));
    bench('P42 707 NOV 5001 org45204 MTL base r'||r, p42_sql(c_p42_base,'NOV-2026',707,5001,45204,'MTL_ACCOUNTING_EVENTS'));
  end loop;
  ------------------------------------------------------------------ Page 20 (Payables, Refresh DA) - baseline only, no change proposed
  for r in 1 .. 2 loop
    bench('P20 AP NOV-2026 base r'||r, ap_sql(c_ap_base, 200, 'NOV-2026'));
    bench('P20 AP DEC-2026 base r'||r, ap_sql(c_ap_base, 200, 'DEC-2026'));
  end loop;
end;
/

prompt
prompt === Parity of the P42 driving set over all entities and orgs:
prompt === error headers (I / RELATED_EVENT_ERROR) the baseline finds vs the candidate keeps (NVL(gts,'N') <> 'Y')
prompt === err_with_gts_y must be 0 (SLA never transfers non-final headers to GL)
set timing on
select /*+ DRIVING_SITE(xah) INDEX(xah XLA_AE_HEADERS_N5) */
       xah.application_id, to_char(trunc(xah.accounting_date,'MM'),'YYYY-MM') mon, xah.ledger_id,
       count(*) err_headers,
       sum(case when nvl(xah.gl_transfer_status_code,'N') <> 'Y' then 1 else 0 end) err_kept_by_candidate,
       sum(case when xah.gl_transfer_status_code = 'Y' then 1 else 0 end) err_with_gts_y
from   apps.xla_ae_headers@ADG xah
where  xah.application_id in (200, 222, 707)
and    xah.ledger_id in (1003, 5001, 10001)
and    xah.accounting_date >= date '2026-09-01'
and    xah.accounting_date <  trunc(sysdate) + 1
and    xah.accounting_entry_status_code in ('I', 'RELATED_EVENT_ERROR')
group by xah.application_id, trunc(xah.accounting_date,'MM'), xah.ledger_id
order by 1, 2, 3;
exit

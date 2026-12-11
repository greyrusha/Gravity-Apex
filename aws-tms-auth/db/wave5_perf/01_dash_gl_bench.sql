-- =============================================================================
-- 01_dash_gl_bench.sql  (wave 5 perf, target dash_gl)
-- READ-ONLY benchmark for App 115/128 Page 1 (MONTH_END_OVERVIEW ->
-- XXME_DASHBOARD_PKG.get_overview_cards) and Page 10 (GL Readiness ->
-- XXME_GL_SUMMARY_PKG.get_summary).
--
-- Contains only SELECTs and anonymous PL/SQL blocks that read (no DML, DDL,
-- COMMIT, or calls to procedures that write). Safe to run on APEXQ_AWS.
--
-- Run from Git Bash:
--   export MSYS_NO_PATHCONV=1
--   timeout 300 /c/sqlcl/sqlcl/bin/sql -S -name APEXQ_AWS @01_dash_gl_bench.sql
--
-- Outcome of the 2026-12-05 run: no package change needed (see
-- 01_dash_gl_FINDINGS.md). There is no candidate package, so this script
-- records the baseline and the per-ledger checksums. Re-run it in the middle
-- of a busy month to check again.
--
-- Sections
--   B1  Function level: get_overview_cards / get_summary, 2 runs each,
--       per-ledger value + ora_hash checksum (parity reference).
--   B2  Component level: each remote statement the packages build, run per
--       ledger (1003, 5001, 10001) and for the 3-ledger set, 2 runs each,
--       with row count + checksum.
--   B3  Mid-month replay: re-creates the step-3 candidate volume of
--       2026-11-20 18:19 and 2026-11-24 17:38 (events dated Nov 1-20 / Nov
--       1-24 that were only accounted later) and times the step-3 evaluation.
--   B4  Period sweep: both functions over 2020-2027 periods.
-- =============================================================================
set serveroutput on size unlimited
set feedback off
set timing off
set define off
set lines 250 pages 0 trimspool on

prompt
prompt ===== B1: function level (period NOV-2026, then DEC-2026) =====
declare
  -- Elapsed time uses dbms_utility.get_time (1/100 s): SYSTIMESTAMP minus a
  -- plain TIMESTAMP mixes time zones in this session (DB GMT, session New York).
  procedure bench_cards(p_period in varchar2, p_run in pls_integer) is
    l_t0   pls_integer := dbms_utility.get_time;
    l_rows pls_integer := 0;
    l_us   number := 0; l_uk number := 0; l_ch number := 0;
    l_hus  number := 0; l_huk number := 0; l_hch number := 0; l_hall number := 0;
    l_secs number;
  begin
    -- ORA_HASH exists only in SQL, so the hashes are computed in the cursor.
    -- One call of the pipelined function per run.
    for r in (select c.us_count, c.uk_count, c.ch_count,
                     ora_hash(c.display_sequence || '|1003|' || c.us_count) h_us,
                     ora_hash(c.display_sequence || '|5001|' || c.uk_count) h_uk,
                     ora_hash(c.display_sequence || '|10001|' || c.ch_count) h_ch,
                     ora_hash(c.display_sequence || '|' || c.card_title || '|' || c.card_text || '|' ||
                              c.card_color_class || '|' || c.open_count || '|' || c.is_clickable) h_all
                from table(xxme_dashboard_pkg.get_overview_cards(p_period, 'ADG', 115)) c) loop
      l_rows := l_rows + 1;
      l_us := l_us + nvl(r.us_count, 0);
      l_uk := l_uk + nvl(r.uk_count, 0);
      l_ch := l_ch + nvl(r.ch_count, 0);
      l_hus := l_hus + r.h_us;
      l_huk := l_huk + r.h_uk;
      l_hch := l_hch + r.h_ch;
      l_hall := l_hall + r.h_all;
    end loop;
    l_secs := (dbms_utility.get_time - l_t0) / 100;
    dbms_output.put_line(rpad('get_overview_cards ' || p_period || ' run ' || p_run, 36) ||
      ' secs=' || to_char(l_secs, 'fm990.00') || ' rows=' || l_rows ||
      ' | 1003 sum=' || l_us || ' chk=' || l_hus ||
      ' | 5001 sum=' || l_uk || ' chk=' || l_huk ||
      ' | 10001 sum=' || l_ch || ' chk=' || l_hch || ' | cards chk=' || l_hall);
  end bench_cards;

  procedure bench_glsum(p_period in varchar2, p_run in pls_integer) is
    l_t0   pls_integer := dbms_utility.get_time;
    l_rows pls_integer := 0;
    l_line varchar2(4000);
    l_secs number;
  begin
    for r in (select s.ledger_id,
                     nvl(s.unposted_due_headers, 0) + nvl(s.error_status_headers, 0) +
                     nvl(s.unbalanced_due_batches, 0) + nvl(s.interface_row_count, 0) as open_sum,
                     ora_hash(s.ledger_id || '|' || s.ledger_name || '|' || s.period_name || '|' ||
                              s.closing_status || '|' || s.period_status_description || '|' ||
                              s.unposted_due_headers || '|' || s.future_unposted_headers || '|' ||
                              s.error_status_headers || '|' || s.unverified_due_batches || '|' ||
                              s.unbalanced_due_batches || '|' || s.interface_row_count || '|' ||
                              s.interface_group_count || '|' ||
                              to_char(s.earliest_unposted_due_date, 'YYYYMMDD') || '|' ||
                              to_char(s.latest_unposted_due_date, 'YYYYMMDD') || '|' ||
                              s.readiness_status || '|' ||
                              to_char(s.period_last_update_date, 'YYYYMMDDHH24MISS')) as chk
                from table(xxme_gl_summary_pkg.get_summary(p_period, 'ADG')) s
               order by s.ledger_id) loop
      l_rows := l_rows + 1;
      l_line := l_line || ' | ' || r.ledger_id || ' open=' || r.open_sum || ' chk=' || r.chk;
    end loop;
    l_secs := (dbms_utility.get_time - l_t0) / 100;
    dbms_output.put_line(rpad('get_summary ' || p_period || ' run ' || p_run, 36) ||
      ' secs=' || to_char(l_secs, 'fm990.00') || ' rows=' || l_rows || l_line);
  end bench_glsum;
begin
  for p in (select column_value period_name from table(sys.odcivarchar2list('NOV-2026', 'DEC-2026'))) loop
    for i in 1 .. 2 loop
      bench_cards(p.period_name, i);
    end loop;
    for i in 1 .. 2 loop
      bench_glsum(p.period_name, i);
    end loop;
  end loop;
end;
/

prompt
prompt ===== B2: component level, NOV-2026, per ledger and 3-ledger set =====
declare
  c_period   constant varchar2(15) := 'NOV-2026';
  c_today    constant date := trunc(sysdate);
  l_lit      varchar2(40) := dbms_assert.enquote_literal(c_period);
  l_ap_start date; l_ap_end date; l_ar_start date; l_ar_end date;
  l_app number; l_s date; l_e date;
  type t_vc is table of varchar2(40);
  l_sets t_vc := t_vc('1003', '5001', '10001', '1003, 5001, 10001');

  function secs_since(p_t0 pls_integer) return number is
  begin
    return (dbms_utility.get_time - p_t0) / 100;
  end;

  -- Runs SELECT COUNT(*), SUM(ORA_HASH(<hash_expr>)) FROM (<stmt>) and prints timing.
  -- The hash expression lists every output column, so no join can be eliminated.
  procedure run_piece(p_label in varchar2, p_ledgers in varchar2, p_run in pls_integer,
                      p_stmt in clob, p_hash_expr in varchar2) is
    l_sql  clob;
    l_rows number; l_chk number;
    l_t0   pls_integer := dbms_utility.get_time;
  begin
    l_sql := 'SELECT COUNT(*), NVL(SUM(ORA_HASH(' || p_hash_expr || ')), 0) FROM (' || chr(10) ||
             p_stmt || chr(10) || ')';
    execute immediate l_sql into l_rows, l_chk;
    dbms_output.put_line(rpad(p_label, 22) || rpad(' ledgers=' || p_ledgers, 28) || ' run ' || p_run ||
      ' secs=' || to_char(secs_since(l_t0), 'fm990.00') || ' rows=' || l_rows || ' chk=' || l_chk);
  exception
    when others then
      dbms_output.put_line(rpad(p_label, 22) || ' ledgers=' || p_ledgers || ' run ' || p_run || ' ERROR ' || sqlerrm);
  end run_piece;

  function d(p_date date) return varchar2 is
  begin
    return 'DATE ' || dbms_assert.enquote_literal(to_char(p_date, 'YYYY-MM-DD'));
  end;

  -- Same text as XXME_DASHBOARD_PKG step 1, ledger list substituted.
  function s1(p_ledgers varchar2) return clob is
  begin
    return replace(q'~SELECT /*+ DRIVING_SITE(gps) */
       gps.application_id,
       MIN(gps.start_date) AS start_date,
       MAX(gps.end_date)   AS end_date
  FROM apps.gl_period_statuses@ADG gps
 WHERE gps.application_id IN (101, 200, 222)
   AND gps.ledger_id IN (__L__)
   AND gps.period_name = __P__
 GROUP BY gps.application_id~', '__L__', p_ledgers);
  end;

  -- Same text as XXME_DASHBOARD_PKG step 2 (GL card aggregate).
  function s2(p_ledgers varchar2) return clob is
  begin
    return replace(q'~SELECT /*+ DRIVING_SITE(gps) */
       NVL(SUM(NVL(js.unposted_due_headers, 0) + NVL(js.error_status_headers, 0) +
               NVL(js.unbalanced_due_batches, 0) + NVL(isum.interface_row_count, 0)), 0) AS open_count,
       NVL(SUM(CASE WHEN gps.ledger_id = 1003 THEN
               NVL(js.unposted_due_headers, 0) + NVL(js.error_status_headers, 0) +
               NVL(js.unbalanced_due_batches, 0) + NVL(isum.interface_row_count, 0) ELSE 0 END), 0) AS us_count,
       NVL(SUM(CASE WHEN gps.ledger_id = 5001 THEN
               NVL(js.unposted_due_headers, 0) + NVL(js.error_status_headers, 0) +
               NVL(js.unbalanced_due_batches, 0) + NVL(isum.interface_row_count, 0) ELSE 0 END), 0) AS uk_count,
       NVL(SUM(CASE WHEN gps.ledger_id = 10001 THEN
               NVL(js.unposted_due_headers, 0) + NVL(js.error_status_headers, 0) +
               NVL(js.unbalanced_due_batches, 0) + NVL(isum.interface_row_count, 0) ELSE 0 END), 0) AS ch_count,
       NVL(SUM(NVL(js.error_status_headers, 0) + NVL(js.unbalanced_due_batches, 0)), 0) AS bad_count
  FROM apps.gl_period_statuses@ADG gps
  LEFT JOIN (
    SELECT gjh.ledger_id,
           COUNT(DISTINCT CASE WHEN gjh.status = 'U' THEN gjh.je_header_id END) AS unposted_due_headers,
           COUNT(DISTINCT CASE WHEN gjh.status NOT IN ('P', 'U') THEN gjh.je_header_id END) AS error_status_headers,
           COUNT(DISTINCT CASE WHEN ABS(NVL(gjb.running_total_accounted_dr, 0)
                                      - NVL(gjb.running_total_accounted_cr, 0)) > 0.01
                               THEN gjh.je_batch_id END) AS unbalanced_due_batches
      FROM apps.gl_je_headers@ADG gjh
      JOIN apps.gl_je_batches@ADG gjb
        ON gjb.je_batch_id = gjh.je_batch_id
     WHERE gjh.ledger_id IN (__L__)
       AND gjh.period_name = __P__
     GROUP BY gjh.ledger_id
  ) js
    ON js.ledger_id = gps.ledger_id
  LEFT JOIN (
    SELECT gps2.ledger_id,
           COUNT(gi.status) AS interface_row_count
      FROM apps.gl_period_statuses@ADG gps2
      JOIN apps.gl_interface@ADG gi
        ON NVL(gi.ledger_id, gi.set_of_books_id) = gps2.ledger_id
       AND gi.accounting_date >= gps2.start_date
       AND gi.accounting_date <  gps2.end_date + 1
     WHERE gps2.application_id = 101
       AND gps2.ledger_id IN (__L__)
       AND gps2.period_name = __P__
     GROUP BY gps2.ledger_id
  ) isum
    ON isum.ledger_id = gps.ledger_id
 WHERE gps.application_id = 101
   AND gps.ledger_id IN (__L__)
   AND gps.period_name = __P__~', '__L__', p_ledgers);
  end;

  -- Same text as XXME_DASHBOARD_PKG step 3 (AP + AR XLA exception pass).
  function s3(p_ledgers varchar2, p_ap_s date, p_ap_e date, p_ar_s date, p_ar_e date, p_today date) return clob is
    l clob;
  begin
    l := q'~WITH
candidate_events_raw AS
(
    SELECT /*+ INDEX(xe XLA_EVENTS_N3) */
           xe.application_id,
           xe.event_id
      FROM apps.xla_events@ADG xe
     WHERE xe.application_id = 200
       AND xe.event_date >= __AP_START__
       AND xe.event_date <  __AP_END__
       AND xe.event_status_code <> 'N'
       AND xe.process_status_code IN ('U', 'I', 'R', 'D', 'E', 'Z')
    UNION ALL
    SELECT /*+ INDEX(xah XLA_AE_HEADERS_N5) */
           xah.application_id,
           xah.event_id
      FROM apps.xla_ae_headers@ADG xah
     WHERE xah.application_id = 200
       AND xah.ledger_id IN (__L__)
       AND xah.accounting_date >= __AP_START__
       AND xah.accounting_date <  __AP_END__
       AND (NVL(xah.accounting_entry_status_code, '?') <> 'F'
            OR NVL(xah.gl_transfer_status_code, '?') <> 'Y')
       AND xah.event_id IS NOT NULL
    UNION ALL
    SELECT /*+ INDEX(xe XLA_EVENTS_N3) */
           xe.application_id,
           xe.event_id
      FROM apps.xla_events@ADG xe
     WHERE xe.application_id = 222
       AND xe.event_date >= __AR_START__
       AND xe.event_date <  __AR_END__
       AND xe.process_status_code IN ('U', 'I', 'R', 'D', 'E', 'Z')
    UNION ALL
    SELECT /*+ INDEX(xah XLA_AE_HEADERS_N5) */
           xah.application_id,
           xah.event_id
      FROM apps.xla_ae_headers@ADG xah
     WHERE xah.application_id = 222
       AND xah.ledger_id IN (__L__)
       AND xah.accounting_date >= __AR_START__
       AND xah.accounting_date <  __AR_END__
       AND (NVL(xah.accounting_entry_status_code, '?') <> 'F'
            OR NVL(xah.gl_transfer_status_code, '?') <> 'Y')
       AND xah.event_id IS NOT NULL
__EXTRA__),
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
           xe.event_id,
           xe.event_date,
           xe.process_status_code,
           MAX(xah.accounting_date) AS accounting_date,
           SUM(CASE WHEN xah.accounting_entry_status_code IN ('I', 'RELATED_EVENT_ERROR') THEN 1 ELSE 0 END) AS error_header_count,
           SUM(CASE WHEN xah.ae_header_id IS NOT NULL
                     AND NVL(xah.accounting_entry_status_code, '?') NOT IN ('F', 'D', 'I', 'RELATED_EVENT_ERROR')
                    THEN 1 ELSE 0 END) AS other_nonfinal_header_count,
           SUM(CASE WHEN xah.accounting_entry_status_code = 'D' THEN 1 ELSE 0 END) AS draft_header_count,
           SUM(CASE WHEN xah.accounting_entry_status_code = 'F'
                     AND NVL(xah.gl_transfer_status_code, '?') <> 'Y'
                    THEN 1 ELSE 0 END) AS final_untransferred_count,
           SUM(CASE WHEN xah.accounting_entry_status_code = 'F'
                     AND xah.gl_transfer_status_code = 'Y'
                    THEN 1 ELSE 0 END) AS successful_header_count
      FROM candidate_events ce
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
     WHERE xte.ledger_id IN (__L__)
     GROUP BY xe.application_id,
              xte.ledger_id,
              xte.security_id_int_1,
              xte.entity_code,
              xe.event_id,
              xe.event_date,
              xe.process_status_code
),
classified AS
(
    SELECT e.application_id,
           e.ledger_id,
           e.org_id,
           e.entity_code,
           e.event_id,
           CASE
             WHEN e.successful_header_count > 0 THEN NULL
             WHEN e.error_header_count > 0 OR e.process_status_code IN ('I', 'R')
               THEN 'PROCESSING/ACCOUNTING ERROR'
             WHEN e.draft_header_count > 0 OR e.other_nonfinal_header_count > 0
               THEN 'ACCOUNTING NOT FINAL'
             WHEN e.final_untransferred_count > 0
               THEN 'NOT TRANSFERRED TO GL'
             WHEN e.process_status_code <> 'P'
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
           CASE
             WHEN c.exception_type IN ('PROCESSING/ACCOUNTING ERROR', 'NOT TRANSFERRED TO GL') THEN 'RED'
             WHEN __TODAY__ - TRUNC(MIN(c.exception_date)) >= 5 THEN 'RED'
             WHEN c.exception_type = 'ACCOUNTING NOT FINAL'
               OR __TODAY__ - TRUNC(MIN(c.exception_date)) >= 2 THEN 'AMBER'
             ELSE 'INFORMATIONAL'
           END AS severity
      FROM classified c
     WHERE c.exception_type IS NOT NULL
     GROUP BY c.application_id,
              c.ledger_id,
              c.org_id,
              c.entity_code,
              c.exception_type
)
SELECT /*+ DRIVING_SITE(gl) */
       s.application_id,
       NVL(SUM(s.event_count), 0) AS open_count,
       NVL(SUM(CASE WHEN s.ledger_id = 1003  THEN s.event_count ELSE 0 END), 0) AS us_count,
       NVL(SUM(CASE WHEN s.ledger_id = 5001  THEN s.event_count ELSE 0 END), 0) AS uk_count,
       NVL(SUM(CASE WHEN s.ledger_id = 10001 THEN s.event_count ELSE 0 END), 0) AS ch_count,
       NVL(SUM(CASE WHEN s.severity = 'RED'  THEN s.event_count ELSE 0 END), 0) AS red_count
  FROM summary s
  JOIN apps.gl_ledgers@ADG gl
    ON gl.ledger_id = s.ledger_id
 GROUP BY s.application_id~';
    l := replace(l, '__L__', p_ledgers);
    l := replace(l, '__AP_START__', d(p_ap_s));
    l := replace(l, '__AP_END__', d(p_ap_e));
    l := replace(l, '__AR_START__', d(p_ar_s));
    l := replace(l, '__AR_END__', d(p_ar_e));
    l := replace(l, '__TODAY__', d(p_today));
    return l;
  end;

  -- Same text as XXME_GL_SUMMARY_PKG.get_summary main cursor.
  function p10(p_ledgers varchar2) return clob is
  begin
    return replace(q'~SELECT /*+ DRIVING_SITE(gps) */
       gps.ledger_id,
       gl.name AS ledger_name,
       gps.period_name,
       gps.closing_status,
       CASE gps.closing_status
           WHEN 'O' THEN 'OPEN'
           WHEN 'C' THEN 'CLOSED'
           WHEN 'F' THEN 'FUTURE-ENTRY'
           WHEN 'N' THEN 'NEVER OPENED'
           WHEN 'P' THEN 'PERMANENTLY CLOSED'
           ELSE 'UNKNOWN (' || gps.closing_status || ')'
       END AS period_status_description,
       NVL(js.unposted_due_headers, 0) AS unposted_due_headers,
       0 AS future_unposted_headers,
       NVL(js.error_status_headers, 0) AS error_status_headers,
       0 AS unverified_due_batches,
       NVL(js.unbalanced_due_batches, 0) AS unbalanced_due_batches,
       NVL(isum.interface_row_count, 0) AS interface_row_count,
       0 AS interface_group_count,
       js.earliest_unposted_due_date,
       js.latest_unposted_due_date,
       CASE
           WHEN NVL(js.error_status_headers, 0) > 0
             OR NVL(js.unbalanced_due_batches, 0) > 0
           THEN 'RED'
           WHEN NVL(js.unposted_due_headers, 0) > 0
             OR NVL(isum.interface_row_count, 0) > 0
           THEN 'AMBER'
           ELSE 'GREEN'
       END AS readiness_status,
       gps.last_update_date AS period_last_update_date
FROM   apps.gl_period_statuses@ADG gps
       JOIN apps.gl_ledgers@ADG gl
         ON gl.ledger_id = gps.ledger_id
       LEFT JOIN (
           SELECT gjh.ledger_id,
                  COUNT(DISTINCT CASE
                      WHEN gjh.status = 'U'
                      THEN gjh.je_header_id END) AS unposted_due_headers,
                  COUNT(DISTINCT CASE
                      WHEN gjh.status NOT IN ('P', 'U')
                      THEN gjh.je_header_id END) AS error_status_headers,
                  COUNT(DISTINCT CASE
                      WHEN ABS(NVL(gjb.running_total_accounted_dr, 0)
                             - NVL(gjb.running_total_accounted_cr, 0)) > 0.01
                      THEN gjh.je_batch_id END) AS unbalanced_due_batches,
                  MIN(CASE
                      WHEN gjh.status = 'U'
                      THEN gjh.default_effective_date END)
                    AS earliest_unposted_due_date,
                  MAX(CASE
                      WHEN gjh.status = 'U'
                      THEN gjh.default_effective_date END)
                    AS latest_unposted_due_date
           FROM   apps.gl_je_headers@ADG gjh
                  JOIN apps.gl_je_batches@ADG gjb
                    ON gjb.je_batch_id = gjh.je_batch_id
           WHERE  gjh.ledger_id IN (__L__)
           AND    gjh.period_name = __P__
           GROUP BY gjh.ledger_id
       ) js
         ON js.ledger_id = gps.ledger_id
       LEFT JOIN (
           SELECT gps2.ledger_id,
                  COUNT(gi.status) AS interface_row_count
           FROM   apps.gl_period_statuses@ADG gps2
                  JOIN apps.gl_interface@ADG gi
                    ON NVL(gi.ledger_id, gi.set_of_books_id) = gps2.ledger_id
                   AND gi.accounting_date >= gps2.start_date
                   AND gi.accounting_date < gps2.end_date + 1
           WHERE  gps2.application_id = 101
           AND    gps2.ledger_id IN (__L__)
           AND    gps2.period_name = __P__
           GROUP BY gps2.ledger_id
       ) isum
         ON isum.ledger_id = gps.ledger_id
WHERE  gps.application_id = 101
AND    gps.ledger_id IN (__L__)
AND    gps.period_name = __P__
ORDER BY gps.ledger_id~', '__L__', p_ledgers);
  end;

  function pc(p_ledgers varchar2) return clob is
  begin
    return 'SELECT COUNT(*) cnt FROM apps.gl_period_statuses@ADG gps WHERE gps.application_id = 101 ' ||
           'AND gps.ledger_id IN (' || p_ledgers || ') AND gps.period_name = __P__';
  end;
begin
  -- Resolve the AP/AR windows once, the same way the package does (3-ledger scope).
  declare
    l_rc sys_refcursor;
  begin
    open l_rc for replace(s1('1003, 5001, 10001'), '__P__', l_lit);
    loop
      fetch l_rc into l_app, l_s, l_e;
      exit when l_rc%notfound;
      if l_app = 200 then l_ap_start := trunc(l_s); l_ap_end := least(trunc(l_e), c_today) + 1; end if;
      if l_app = 222 then l_ar_start := trunc(l_s); l_ar_end := least(trunc(l_e), c_today) + 1; end if;
    end loop;
    close l_rc;
  end;
  dbms_output.put_line('AP window ' || to_char(l_ap_start, 'YYYY-MM-DD') || ' .. <' || to_char(l_ap_end, 'YYYY-MM-DD') ||
                       ', AR window ' || to_char(l_ar_start, 'YYYY-MM-DD') || ' .. <' || to_char(l_ar_end, 'YYYY-MM-DD'));
  for k in 1 .. l_sets.count loop
    for i in 1 .. 2 loop
      run_piece('P10 period_count', l_sets(k), i, replace(pc(l_sets(k)), '__P__', l_lit), 'cnt');
      run_piece('P10 get_summary SQL', l_sets(k), i, replace(p10(l_sets(k)), '__P__', l_lit),
        q'~ledger_id||'|'||ledger_name||'|'||period_name||'|'||closing_status||'|'||unposted_due_headers||'|'||error_status_headers||'|'||unbalanced_due_batches||'|'||interface_row_count||'|'||to_char(earliest_unposted_due_date,'YYYYMMDD')||'|'||to_char(latest_unposted_due_date,'YYYYMMDD')||'|'||readiness_status||'|'||to_char(period_last_update_date,'YYYYMMDDHH24MISS')~');
      run_piece('P1 S1 bounds', l_sets(k), i, replace(s1(l_sets(k)), '__P__', l_lit),
        q'~application_id||'|'||to_char(start_date,'YYYYMMDD')||'|'||to_char(end_date,'YYYYMMDD')~');
      run_piece('P1 S2 GL card', l_sets(k), i, replace(s2(l_sets(k)), '__P__', l_lit),
        q'~open_count||'|'||us_count||'|'||uk_count||'|'||ch_count||'|'||bad_count~');
      run_piece('P1 S3 AP+AR XLA', l_sets(k), i,
        replace(s3(l_sets(k), l_ap_start, l_ap_end, l_ar_start, l_ar_end, c_today), '__EXTRA__', ''),
        q'~application_id||'|'||open_count||'|'||us_count||'|'||uk_count||'|'||ch_count||'|'||red_count~');
    end loop;
  end loop;

  ---------------------------------------------------------------------------
  -- B3: mid-month replay. Adds back, as extra candidates, every AP/AR event
  -- dated in the window whose SLA header was created after the timestamp,
  -- i.e. events that were still unprocessed when the slow page load ran.
  -- This reproduces the step-3 evaluation volume of that moment. The output
  -- values differ from what the page showed then, because those events are
  -- accounted now; only the timing is comparable.
  ---------------------------------------------------------------------------
  dbms_output.put_line(chr(10) || '===== B3: mid-month replay of the step-3 candidate volume =====');
  declare
    type t_case is record (end_excl date, ts varchar2(30), today date);
    type t_cases is table of t_case;
    l_cases t_cases := t_cases();
    l_extra varchar2(4000);
    l_cand  number;
  begin
    l_cases.extend(2);
    l_cases(1).end_excl := date '2026-11-21'; l_cases(1).ts := '2026-11-20 18:19:00'; l_cases(1).today := date '2026-11-20';
    l_cases(2).end_excl := date '2026-11-25'; l_cases(2).ts := '2026-11-24 17:38:00'; l_cases(2).today := date '2026-11-24';
    for c in 1 .. l_cases.count loop
      l_extra := '    UNION ALL' || chr(10) ||
        '    SELECT /*+ INDEX(xah XLA_AE_HEADERS_N5) */ xah.application_id, xah.event_id' || chr(10) ||
        '      FROM apps.xla_ae_headers@ADG xah' || chr(10) ||
        '     WHERE xah.application_id IN (200, 222)' || chr(10) ||
        '       AND xah.accounting_date >= DATE ''2026-11-01''' || chr(10) ||
        '       AND xah.accounting_date < ' || d(l_cases(c).end_excl) || chr(10) ||
        '       AND xah.creation_date > TIMESTAMP ''' || l_cases(c).ts || '''' || chr(10);
      execute immediate
        'SELECT /*+ DRIVING_SITE(xah) */ COUNT(DISTINCT xah.application_id || ''-'' || xah.event_id)' ||
        '  FROM apps.xla_ae_headers@ADG xah' ||
        ' WHERE xah.application_id IN (200, 222)' ||
        '   AND xah.accounting_date >= DATE ''2026-11-01''' ||
        '   AND xah.accounting_date < ' || d(l_cases(c).end_excl) ||
        '   AND xah.creation_date > TIMESTAMP ''' || l_cases(c).ts || ''''
        into l_cand;
      dbms_output.put_line('replay as of ' || l_cases(c).ts || ': events still unprocessed then (all ledgers) = ' || l_cand);
      for i in 1 .. 2 loop
        run_piece('P1 S3 replay ' || to_char(l_cases(c).today, 'MM-DD'), '1003, 5001, 10001', i,
          replace(s3('1003, 5001, 10001', date '2026-11-01', l_cases(c).end_excl, date '2026-11-01',
                     l_cases(c).end_excl, l_cases(c).today), '__EXTRA__', l_extra),
          q'~application_id||'|'||open_count||'|'||us_count||'|'||uk_count||'|'||ch_count||'|'||red_count~');
      end loop;
    end loop;
  end;
end;
/

prompt
prompt ===== B4: period sweep (first call per period, then a second call) =====
declare
  l_t0 pls_integer;
  l_n  number;
  function secs_since(p_t0 pls_integer) return number is
  begin
    return (dbms_utility.get_time - p_t0) / 100;
  end;
begin
  for p in (select column_value period_name
              from table(sys.odcivarchar2list('DEC-2026', 'NOV-2026', 'OCT-2026', 'SEP-2026', 'JUN-2026',
                                              'JAN-2026', 'JUN-2025', 'JAN-2024', 'JAN-2020', 'JAN-2027'))) loop
    for i in 1 .. 2 loop
      l_t0 := dbms_utility.get_time;
      select count(*) into l_n from table(xxme_dashboard_pkg.get_overview_cards(p.period_name, 'ADG', 115));
      dbms_output.put_line(rpad('cards ' || p.period_name || ' run ' || i, 24) || ' secs=' || to_char(secs_since(l_t0), 'fm990.00') || ' rows=' || l_n);
      l_t0 := dbms_utility.get_time;
      select count(*) into l_n from table(xxme_gl_summary_pkg.get_summary(p.period_name, 'ADG'));
      dbms_output.put_line(rpad('glsum ' || p.period_name || ' run ' || i, 24) || ' secs=' || to_char(secs_since(l_t0), 'fm990.00') || ' rows=' || l_n);
    end loop;
  end loop;
end;
/
exit

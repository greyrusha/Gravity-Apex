-- Persistent AI Token Usage Tracking & Archival (GL_ACCOUNTS / APEXQ_AWS)
-- Captures calls from APEX_WEBSERVICE_LOG + APEX_WORKSPACE_ACTIVITY_LOG
-- plus direct custom APEX_AI calls via XXME_AI_USAGE_PKG.LOG_CUSTOM_CALL.

declare
  l_cnt number;
begin
  select count(*)
    into l_cnt
    from user_tables
   where table_name = 'XXME_AI_USAGE_LOG';

  if l_cnt = 0 then
    execute immediate q'[
      create table xxme_ai_usage_log (
        usage_log_id          number generated always as identity primary key,
        webservice_log_id     number,
        source_type           varchar2(30) default 'APEX_WEBSERVICE_LOG' not null,
        workspace_id          number,
        workspace_name        varchar2(255),
        request_date          date not null,
        request_timestamp     timestamp(6) with time zone,
        apex_user             varchar2(255),
        application_id        number,
        application_name      varchar2(255),
        page_id               number,
        page_name             varchar2(255),
        interactive_report_id number,
        ir_region_name        varchar2(255),
        ir_search             varchar2(4000),
        request_value         varchar2(255),
        page_view_type        varchar2(100),
        ai_remote_server_id   number,
        ai_service_name       varchar2(255),
        ai_model_name         varchar2(255),
        endpoint_url          varchar2(1000),
        http_method           varchar2(20),
        status_code           number,
        elapsed_sec           number,
        content_length        number,
        resp_content_length   number,
        input_tokens          number,
        output_tokens         number,
        total_tokens          number,
        activity_log_id       number,
        apex_session_id       number,
        ecid                  varchar2(255),
        captured_on           timestamp(6) with time zone default systimestamp not null,
        constraint xxme_ai_usage_log_u1 unique (webservice_log_id)
      )
    ]';
  end if;
end;
/

declare
  l_cnt number;
begin
  select count(*) into l_cnt from user_indexes where index_name = 'XXME_AI_USAGE_LOG_N1';
  if l_cnt = 0 then
    execute immediate 'create index xxme_ai_usage_log_n1 on xxme_ai_usage_log (request_date desc, application_id, page_id)';
  end if;

  select count(*) into l_cnt from user_indexes where index_name = 'XXME_AI_USAGE_LOG_N2';
  if l_cnt = 0 then
    execute immediate 'create index xxme_ai_usage_log_n2 on xxme_ai_usage_log (apex_user, request_date desc)';
  end if;

  select count(*) into l_cnt from user_indexes where index_name = 'XXME_AI_USAGE_LOG_N3';
  if l_cnt = 0 then
    execute immediate 'create index xxme_ai_usage_log_n3 on xxme_ai_usage_log (ai_remote_server_id, request_date desc)';
  end if;
end;
/

create or replace view xxme_ai_usage_daily_v as
select trunc(request_date) as usage_day,
       application_id,
       page_id,
       page_name,
       ir_region_name,
       apex_user,
       ai_service_name,
       ai_model_name,
       status_code,
       count(*) as call_count,
       sum(case when status_code between 200 and 299 then 1 else 0 end) as success_count,
       sum(case when status_code is null or status_code < 200 or status_code >= 300 then 1 else 0 end) as error_count,
       sum(nvl(total_tokens, 0)) as total_tokens,
       round(avg(case when status_code between 200 and 299 then total_tokens end), 1) as avg_tokens_per_call,
       round(avg(elapsed_sec), 2) as avg_elapsed_sec,
       round(max(elapsed_sec), 2) as max_elapsed_sec
  from xxme_ai_usage_log
 group by trunc(request_date),
          application_id,
          page_id,
          page_name,
          ir_region_name,
          apex_user,
          ai_service_name,
          ai_model_name,
          status_code
/

create or replace package xxme_ai_usage_pkg as
  procedure sync_logs (
    p_rows_merged out number
  );

  procedure sync_logs_job;

  procedure log_custom_call (
    p_apex_user        in varchar2 default null,
    p_application_id   in number   default null,
    p_page_id          in number   default null,
    p_ai_service_name  in varchar2 default null,
    p_ai_model_name    in varchar2 default null,
    p_endpoint_url     in varchar2 default null,
    p_status_code      in number   default 200,
    p_elapsed_sec      in number   default null,
    p_input_tokens     in number   default null,
    p_output_tokens    in number   default null,
    p_total_tokens     in number   default null,
    p_request_value    in varchar2 default null
  );

  function render_kpi_html (
    p_days   in number default 30,
    p_app_id in number default null
  ) return clob;
end xxme_ai_usage_pkg;
/

create or replace package body xxme_ai_usage_pkg as

  procedure ensure_workspace_context is
  begin
    if v('WORKSPACE_ID') is null then
      begin
        apex_util.set_workspace(p_workspace => 'GL_ACCOUNTS');
      exception
        when others then
          null;
      end;
    end if;
  end ensure_workspace_context;

  procedure sync_logs (
    p_rows_merged out number
  ) is
  begin
    ensure_workspace_context;

    merge into xxme_ai_usage_log t
    using (
      select w.id as webservice_log_id,
             'APEX_WEBSERVICE_LOG' as source_type,
             w.workspace_id,
             w.workspace_name,
             w.request_date,
             a.view_timestamp as request_timestamp,
             coalesce(a.apex_user, w.apex_or_db_user) as apex_user,
             a.application_id,
             a.application_name,
             a.page_id,
             a.page_name,
             a.interactive_report_id,
             ir_map.ir_region_name,
             a.ir_search,
             a.request_value,
             a.page_view_type,
             w.ai_remote_server_id,
             s.remote_server_name as ai_service_name,
             s.model_name as ai_model_name,
             substr(w.url, 1, 1000) as endpoint_url,
             w.http_method,
             w.status_code,
             w.elapsed_sec,
             w.content_length,
             w.resp_content_length,
             w.ai_tokens_consumed as total_tokens,
             w.activity_log_id,
             a.apex_session_id,
             w.ecid
        from apex_webservice_log w
        left join (
          select remote_server_id,
                 max(remote_server_name) as remote_server_name,
                 max(model_name) as model_name
            from apex_workspace_ai_services
           group by remote_server_id
        ) s
          on s.remote_server_id = w.ai_remote_server_id
        left join apex_workspace_activity_log a
          on a.id = w.activity_log_id
        left join (
          select ir.application_id,
                 ir.interactive_report_id,
                 max(r.region_name) as ir_region_name
            from apex_application_page_ir ir
            join apex_application_page_regions r
              on r.region_id = ir.region_id
             and r.application_id = ir.application_id
           group by ir.application_id,
                    ir.interactive_report_id
        ) ir_map
          on ir_map.application_id = a.application_id
         and ir_map.interactive_report_id = a.interactive_report_id
       where w.ai_remote_server_id is not null
          or lower(w.url) like '%bedrock%'
          or lower(w.url) like '%openai%'
    ) src
       on (t.webservice_log_id = src.webservice_log_id)
     when matched then
       update set
         t.request_timestamp     = coalesce(t.request_timestamp, src.request_timestamp),
         t.apex_user             = coalesce(t.apex_user, src.apex_user),
         t.application_id        = coalesce(t.application_id, src.application_id),
         t.application_name      = coalesce(t.application_name, src.application_name),
         t.page_id               = coalesce(t.page_id, src.page_id),
         t.page_name             = coalesce(t.page_name, src.page_name),
         t.interactive_report_id = coalesce(t.interactive_report_id, src.interactive_report_id),
         t.ir_region_name        = coalesce(t.ir_region_name, src.ir_region_name),
         t.ir_search             = coalesce(t.ir_search, src.ir_search),
         t.request_value         = coalesce(t.request_value, src.request_value),
         t.page_view_type        = coalesce(t.page_view_type, src.page_view_type),
         t.ai_service_name       = coalesce(t.ai_service_name, src.ai_service_name),
         t.ai_model_name         = coalesce(t.ai_model_name, src.ai_model_name),
         t.total_tokens          = coalesce(t.total_tokens, src.total_tokens),
         t.apex_session_id       = coalesce(t.apex_session_id, src.apex_session_id)
        where (t.application_id is null and src.application_id is not null)
           or (t.application_name is null and src.application_name is not null)
           or (t.page_id is null and src.page_id is not null)
           or (t.page_name is null and src.page_name is not null)
           or (t.interactive_report_id is null and src.interactive_report_id is not null)
           or (t.ir_region_name is null and src.ir_region_name is not null)
           or (t.ir_search is null and src.ir_search is not null)
           or (t.ai_service_name is null and src.ai_service_name is not null)
           or (t.ai_model_name is null and src.ai_model_name is not null)
           or (t.total_tokens is null and src.total_tokens is not null)
           or (t.request_timestamp is null and src.request_timestamp is not null)
     when not matched then
       insert (
         webservice_log_id,
         source_type,
         workspace_id,
         workspace_name,
         request_date,
         request_timestamp,
         apex_user,
         application_id,
         application_name,
         page_id,
         page_name,
         interactive_report_id,
         ir_region_name,
         ir_search,
         request_value,
         page_view_type,
         ai_remote_server_id,
         ai_service_name,
         ai_model_name,
         endpoint_url,
         http_method,
         status_code,
         elapsed_sec,
         content_length,
         resp_content_length,
         total_tokens,
         activity_log_id,
         apex_session_id,
         ecid
       )
       values (
         src.webservice_log_id,
         src.source_type,
         src.workspace_id,
         src.workspace_name,
         src.request_date,
         src.request_timestamp,
         src.apex_user,
         src.application_id,
         src.application_name,
         src.page_id,
         src.page_name,
         src.interactive_report_id,
         src.ir_region_name,
         src.ir_search,
         src.request_value,
         src.page_view_type,
         src.ai_remote_server_id,
         src.ai_service_name,
         src.ai_model_name,
         src.endpoint_url,
         src.http_method,
         src.status_code,
         src.elapsed_sec,
         src.content_length,
         src.resp_content_length,
         src.total_tokens,
         src.activity_log_id,
         src.apex_session_id,
         src.ecid
       );

    p_rows_merged := sql%rowcount;
  end sync_logs;

  procedure sync_logs_job is
    l_cnt number := 0;
  begin
    sync_logs(p_rows_merged => l_cnt);
    commit;
  end sync_logs_job;

  procedure log_custom_call (
    p_apex_user        in varchar2 default null,
    p_application_id   in number   default null,
    p_page_id          in number   default null,
    p_ai_service_name  in varchar2 default null,
    p_ai_model_name    in varchar2 default null,
    p_endpoint_url     in varchar2 default null,
    p_status_code      in number   default 200,
    p_elapsed_sec      in number   default null,
    p_input_tokens     in number   default null,
    p_output_tokens    in number   default null,
    p_total_tokens     in number   default null,
    p_request_value    in varchar2 default null
  ) is
    pragma autonomous_transaction;
    l_total_tokens number;
  begin
    l_total_tokens := coalesce(
      p_total_tokens,
      case
        when p_input_tokens is not null or p_output_tokens is not null then
          nvl(p_input_tokens, 0) + nvl(p_output_tokens, 0)
        else
          null
      end
    );

    insert into xxme_ai_usage_log (
      source_type,
      workspace_id,
      workspace_name,
      request_date,
      request_timestamp,
      apex_user,
      application_id,
      page_id,
      request_value,
      ai_service_name,
      ai_model_name,
      endpoint_url,
      status_code,
      elapsed_sec,
      input_tokens,
      output_tokens,
      total_tokens,
      apex_session_id
    )
    values (
      'CUSTOM_AI_CALL',
      to_number(v('WORKSPACE_ID') default null on conversion error),
      nvl(v('WORKSPACE_NAME'), 'GL_ACCOUNTS'),
      sysdate,
      systimestamp,
      coalesce(p_apex_user, v('APP_USER'), user),
      coalesce(p_application_id, to_number(v('APP_ID') default null on conversion error)),
      coalesce(p_page_id, to_number(v('APP_PAGE_ID') default null on conversion error)),
      p_request_value,
      p_ai_service_name,
      p_ai_model_name,
      substr(p_endpoint_url, 1, 1000),
      p_status_code,
      p_elapsed_sec,
      p_input_tokens,
      p_output_tokens,
      l_total_tokens,
      to_number(v('APP_SESSION') default null on conversion error)
    );

    commit;
  exception
    when others then
      rollback;
      raise;
  end log_custom_call;

  function render_kpi_html (
    p_days   in number default 30,
    p_app_id in number default null
  ) return clob is
    l_total_tokens     number := 0;
    l_today_tokens     number := 0;
    l_total_calls      number := 0;
    l_success_calls    number := 0;
    l_error_calls      number := 0;
    l_avg_tokens       number := 0;
    l_max_tokens       number := 0;
    l_distinct_users   number := 0;
    l_distinct_pages   number := 0;
    l_avg_elapsed      number := 0;
    l_last_captured    timestamp(6) with time zone;
    l_success_pct      number := 0;
    l_last_sync_str    varchar2(40);
    l_html             clob;
  begin
    select nvl(sum(total_tokens), 0),
           nvl(sum(case when request_date >= trunc(sysdate) then nvl(total_tokens, 0) else 0 end), 0),
           count(*),
           nvl(sum(case when status_code between 200 and 299 then 1 else 0 end), 0),
           nvl(sum(case when status_code is null or status_code < 200 or status_code >= 300 then 1 else 0 end), 0),
           nvl(round(avg(case when status_code between 200 and 299 then total_tokens end), 1), 0),
           nvl(max(total_tokens), 0),
           count(distinct apex_user),
           count(distinct case when page_id is not null then to_char(application_id) || ':' || to_char(page_id) end),
           nvl(round(avg(elapsed_sec), 2), 0),
           max(captured_on)
      into l_total_tokens,
           l_today_tokens,
           l_total_calls,
           l_success_calls,
           l_error_calls,
           l_avg_tokens,
           l_max_tokens,
           l_distinct_users,
           l_distinct_pages,
           l_avg_elapsed,
           l_last_captured
      from xxme_ai_usage_log
     where (nvl(p_days, 0) <= 0 or request_date >= trunc(sysdate) - p_days + 1)
       and (p_app_id is null or application_id = p_app_id);

    if l_total_calls > 0 then
      l_success_pct := round((l_success_calls * 100) / l_total_calls, 1);
    end if;

    if l_last_captured is not null then
      l_last_sync_str := to_char(l_last_captured, 'DD-MON HH24:MI');
    else
      l_last_sync_str := 'Never';
    end if;

    l_html := '<div class="ai75-kpis">'
      || '<div class="ai75-kpi">'
      ||   '<div class="ai75-kpi-label">Total Tokens</div>'
      ||   '<div class="ai75-kpi-value">' || apex_escape.html(trim(to_char(l_total_tokens, 'FM999,999,999,990'))) || '</div>'
      ||   '<div class="ai75-kpi-sub">Today: ' || apex_escape.html(trim(to_char(l_today_tokens, 'FM999,999,999,990'))) || ' tokens</div>'
      || '</div>'
      || '<div class="ai75-kpi">'
      ||   '<div class="ai75-kpi-label">AI Calls</div>'
      ||   '<div class="ai75-kpi-value">' || apex_escape.html(trim(to_char(l_total_calls, 'FM999,999,999,990'))) || '</div>'
      ||   '<div class="ai75-kpi-sub">' || apex_escape.html(trim(to_char(l_success_pct, 'FM990.0'))) || '% HTTP 200 ('
      ||     apex_escape.html(trim(to_char(l_error_calls, 'FM999,999,990'))) || ' errors)</div>'
      || '</div>'
      || '<div class="ai75-kpi">'
      ||   '<div class="ai75-kpi-label">Avg Tokens / Call</div>'
      ||   '<div class="ai75-kpi-value">' || apex_escape.html(trim(to_char(l_avg_tokens, 'FM999,999,990.0'))) || '</div>'
      ||   '<div class="ai75-kpi-sub">Max: ' || apex_escape.html(trim(to_char(l_max_tokens, 'FM999,999,999,990'))) || ' tokens</div>'
      || '</div>'
      || '<div class="ai75-kpi">'
      ||   '<div class="ai75-kpi-label">Active Users &amp; Pages</div>'
      ||   '<div class="ai75-kpi-value">' || apex_escape.html(trim(to_char(l_distinct_users, 'FM999,999,990'))) || '</div>'
      ||   '<div class="ai75-kpi-sub">Across ' || apex_escape.html(trim(to_char(l_distinct_pages, 'FM999,999,990'))) || ' pages</div>'
      || '</div>'
      || '<div class="ai75-kpi">'
      ||   '<div class="ai75-kpi-label">Avg Latency</div>'
      ||   '<div class="ai75-kpi-value">' || apex_escape.html(trim(to_char(l_avg_elapsed, 'FM990.00'))) || 's</div>'
      ||   '<div class="ai75-kpi-sub">Last synced: ' || apex_escape.html(l_last_sync_str) || '</div>'
      || '</div>'
      || '</div>';

    return l_html;
  end render_kpi_html;

end xxme_ai_usage_pkg;
/

declare
  l_cnt number;
begin
  select count(*)
    into l_cnt
    from user_scheduler_jobs
   where job_name = 'XXME_AI_USAGE_SYNC_JOB';

  if l_cnt > 0 then
    dbms_scheduler.drop_job(
      job_name => 'XXME_AI_USAGE_SYNC_JOB',
      force    => true
    );
  end if;

  dbms_scheduler.create_job(
    job_name        => 'XXME_AI_USAGE_SYNC_JOB',
    job_type        => 'STORED_PROCEDURE',
    job_action      => 'XXME_AI_USAGE_PKG.SYNC_LOGS_JOB',
    start_date      => systimestamp,
    repeat_interval => 'FREQ=MINUTELY;INTERVAL=15',
    enabled         => true,
    auto_drop       => false,
    comments        => 'Incremental 15-minute archive of AI token usage from APEX_WEBSERVICE_LOG into XXME_AI_USAGE_LOG.'
  );
end;
/

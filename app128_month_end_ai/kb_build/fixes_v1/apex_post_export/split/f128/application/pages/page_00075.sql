prompt --application/pages/page_00075
begin
--   Manifest
--     PAGE: 00075
--   Manifest End
wwv_flow_imp.component_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
wwv_flow_imp_page.create_page(
 p_id=>75
,p_name=>'AI Token Usage Monitor'
,p_alias=>'AI-TOKEN-USAGE-MONITOR'
,p_step_title=>'AI Token Usage Monitor'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.ai75-intro h1{margin:0 0 6px}',
'.ai75-intro p{margin:0;color:var(--ut-body-text-color,#333)}',
'.ai75-note{font-size:12px;opacity:.8;margin-top:4px!important}',
'.ai75-kpis{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:12px;margin:0 0 16px}',
'.ai75-kpi{border:1px solid var(--ut-component-border-color,#d9dce1);border-radius:6px;padding:12px 14px;background:var(--ut-component-background-color,#fff)}',
'.ai75-kpi-label{font-size:11px;text-transform:uppercase;letter-spacing:.04em;opacity:.75}',
'.ai75-kpi-value{font-size:22px;font-weight:700;font-variant-numeric:tabular-nums;margin-top:4px}',
'.ai75-kpi-sub{font-size:12px;opacity:.75;margin-top:4px}',
'@media(max-width:1024px){.ai75-kpis{grid-template-columns:repeat(3,minmax(0,1fr))}}',
'@media(max-width:640px){.ai75-kpis{grid-template-columns:1fr}}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
,p_page_component_map=>'25'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(13930316559013194)
,p_plug_name=>'AI Call History'
,p_static_id=>'ai75-detail-ir'
,p_region_name=>'ai75-detail-ir'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--noBorders'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>50
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select usage_log_id,',
'       request_date,',
'       apex_user,',
'       application_id,',
'       page_id,',
'       page_name,',
'       ir_region_name,',
'       ir_search,',
'       ai_service_name,',
'       ai_model_name,',
'       status_code,',
'       total_tokens,',
'       input_tokens,',
'       output_tokens,',
'       elapsed_sec,',
'       request_value,',
'       source_type,',
'       endpoint_url',
'  from xxme_ai_usage_log',
' where (nvl(to_number(:P75_DAYS default 30 on conversion error), 0) <= 0',
'        or request_date >= trunc(sysdate) - to_number(:P75_DAYS default 30 on conversion error) + 1)',
'   and (:P75_APP_ID is null',
'        or application_id = to_number(:P75_APP_ID default null on conversion error))'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P75_DAYS,P75_APP_ID'
,p_prn_content_disposition=>'ATTACHMENT'
,p_prn_units=>'INCHES'
,p_prn_paper_size=>'LETTER'
,p_prn_width=>11
,p_prn_height=>8.5
,p_prn_orientation=>'HORIZONTAL'
,p_prn_page_header_font_color=>'#000000'
,p_prn_page_header_font_family=>'Helvetica'
,p_prn_page_header_font_weight=>'normal'
,p_prn_page_header_font_size=>'12'
,p_prn_page_footer_font_color=>'#000000'
,p_prn_page_footer_font_family=>'Helvetica'
,p_prn_page_footer_font_weight=>'normal'
,p_prn_page_footer_font_size=>'12'
,p_prn_header_bg_color=>'#EEEEEE'
,p_prn_header_font_color=>'#000000'
,p_prn_header_font_family=>'Helvetica'
,p_prn_header_font_weight=>'bold'
,p_prn_header_font_size=>'10'
,p_prn_body_bg_color=>'#FFFFFF'
,p_prn_body_font_color=>'#000000'
,p_prn_body_font_family=>'Helvetica'
,p_prn_body_font_weight=>'normal'
,p_prn_body_font_size=>'10'
,p_prn_border_width=>.5
,p_prn_page_header_alignment=>'CENTER'
,p_prn_page_footer_alignment=>'CENTER'
,p_prn_border_color=>'#666666'
,p_ai_enabled=>true
);
wwv_flow_imp_page.create_worksheet(
 p_id=>wwv_flow_imp.id(13930455573013194)
,p_no_data_found_message=>'No individual AI call records match the selected filters.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'N'
,p_internal_uid=>7526110000000202
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Detailed log of individual AI web service calls and custom APEX_AI calls in XXME_AI_USAGE_LOG, including REQUEST_DATE, APEX_USER, APPLICATION_ID, PAGE_ID, PAGE_NAME, IR_REGION_NAME, IR_SEARCH, AI_SERVICE_NAME, AI_MODEL_NAME, STATUS_CODE, TOTAL_TOKENS'
||', INPUT_TOKENS, OUTPUT_TOKENS, ELAPSED_SEC, REQUEST_VALUE, SOURCE_TYPE, and ENDPOINT_URL.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930565244013194)
,p_db_column_name=>'AI_MODEL_NAME'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Model'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930660396013194)
,p_db_column_name=>'AI_SERVICE_NAME'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'AI Service'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930746083013194)
,p_db_column_name=>'APEX_USER'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'User'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930816197013194)
,p_db_column_name=>'APPLICATION_ID'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'App ID'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930973477013194)
,p_db_column_name=>'ELAPSED_SEC'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Latency (s)'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931098576013194)
,p_db_column_name=>'ENDPOINT_URL'
,p_display_order=>180
,p_column_identifier=>'R'
,p_column_label=>'Endpoint URL'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931158107013194)
,p_db_column_name=>'INPUT_TOKENS'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'Input Tokens'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931259918013194)
,p_db_column_name=>'IR_REGION_NAME'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'IR Region'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931395003013194)
,p_db_column_name=>'IR_SEARCH'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'IR Search Text'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931422613013194)
,p_db_column_name=>'OUTPUT_TOKENS'
,p_display_order=>140
,p_column_identifier=>'N'
,p_column_label=>'Output Tokens'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931507512013194)
,p_db_column_name=>'PAGE_ID'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Page ID'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931692023013194)
,p_db_column_name=>'PAGE_NAME'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Page Name'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931775362013194)
,p_db_column_name=>'REQUEST_DATE'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Request Date'
,p_column_type=>'DATE'
,p_column_alignment=>'CENTER'
,p_format_mask=>'DD-MON-YY HH24:MI:SS'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931814035013194)
,p_db_column_name=>'REQUEST_VALUE'
,p_display_order=>160
,p_column_identifier=>'P'
,p_column_label=>'Request'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13931969774013194)
,p_db_column_name=>'SOURCE_TYPE'
,p_display_order=>170
,p_column_identifier=>'Q'
,p_column_label=>'Source'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13932060318013194)
,p_db_column_name=>'STATUS_CODE'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'HTTP Status'
,p_column_type=>'NUMBER'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13932106477013194)
,p_db_column_name=>'TOTAL_TOKENS'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'Total Tokens'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13932253919013194)
,p_db_column_name=>'USAGE_LOG_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Usage Log ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(13932331698013194)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'PRIMARY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'REQUEST_DATE:APEX_USER:APPLICATION_ID:PAGE_ID:PAGE_NAME:IR_REGION_NAME:AI_SERVICE_NAME:STATUS_CODE:TOTAL_TOKENS:ELAPSED_SEC:REQUEST_VALUE:ENDPOINT_URL'
,p_sort_column_1=>'REQUEST_DATE'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(13928369587013192)
,p_plug_name=>'Filters'
,p_static_id=>'ai75-filters'
,p_title=>'Filters'
,p_region_name=>'ai75-filters'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(13928249716013188)
,p_plug_name=>'Overview'
,p_static_id=>'ai75-intro'
,p_region_name=>'ai75-intro'
,p_region_template_options=>'#DEFAULT#:t-Region--noBorder:t-Region--removeHeader js-removeLandmark'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="ai75-intro">',
'  <h1>AI Token Usage Monitor</h1>',
'  <p>Tracks AWS Bedrock / Generative AI calls archived incrementally every 15 minutes (and on demand) from <code>APEX_WEBSERVICE_LOG</code> and <code>APEX_WORKSPACE_ACTIVITY_LOG</code> into <code>XXME_AI_USAGE_LOG</code>.</p>',
'  <p class="ai75-note">Interactive Report AI calls natively record total tokens (<code>AI_TOKENS_CONSUMED</code>). Input and output token breakdowns populate for custom PL/SQL <code>APEX_AI</code> / AI Agent calls logged via <code>XXME_AI_USAGE_PKG.L'
||'OG_CUSTOM_CALL</code>.</p>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(13928409648013192)
,p_plug_name=>'AI Token KPIs'
,p_static_id=>'ai75-kpis'
,p_region_name=>'ai75-kpis'
,p_region_template_options=>'#DEFAULT#'
,p_plug_template=>4504868307683981366
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>'return xxme_ai_usage_pkg.render_kpi_html(to_number(:P75_DAYS default 30 on conversion error), to_number(:P75_APP_ID default null on conversion error));'
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
,p_ajax_items_to_submit=>'P75_DAYS,P75_APP_ID'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(13928537669013192)
,p_plug_name=>'Usage by Page & User'
,p_static_id=>'ai75-summary-ir'
,p_region_name=>'ai75-summary-ir'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--noBorders'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>40
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select application_id,',
'       max(application_name) as application_name,',
'       page_id,',
'       max(page_name) as page_name,',
'       ir_region_name,',
'       apex_user,',
'       ai_service_name,',
'       ai_model_name,',
'       count(*) as call_count,',
'       sum(case when status_code between 200 and 299 then 1 else 0 end) as success_calls,',
'       sum(case when status_code is null or status_code < 200 or status_code >= 300 then 1 else 0 end) as error_calls,',
'       sum(nvl(total_tokens, 0)) as total_tokens,',
'       round(avg(case when status_code between 200 and 299 then total_tokens end), 1) as avg_tokens_per_call,',
'       round(avg(elapsed_sec), 2) as avg_elapsed_sec,',
'       max(request_date) as last_call_date',
'  from xxme_ai_usage_log',
' where (nvl(to_number(:P75_DAYS default 30 on conversion error), 0) <= 0',
'        or request_date >= trunc(sysdate) - to_number(:P75_DAYS default 30 on conversion error) + 1)',
'   and (:P75_APP_ID is null',
'        or application_id = to_number(:P75_APP_ID default null on conversion error))',
' group by application_id,',
'          page_id,',
'          ir_region_name,',
'          apex_user,',
'          ai_service_name,',
'          ai_model_name'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P75_DAYS,P75_APP_ID'
,p_prn_content_disposition=>'ATTACHMENT'
,p_prn_units=>'INCHES'
,p_prn_paper_size=>'LETTER'
,p_prn_width=>11
,p_prn_height=>8.5
,p_prn_orientation=>'HORIZONTAL'
,p_prn_page_header_font_color=>'#000000'
,p_prn_page_header_font_family=>'Helvetica'
,p_prn_page_header_font_weight=>'normal'
,p_prn_page_header_font_size=>'12'
,p_prn_page_footer_font_color=>'#000000'
,p_prn_page_footer_font_family=>'Helvetica'
,p_prn_page_footer_font_weight=>'normal'
,p_prn_page_footer_font_size=>'12'
,p_prn_header_bg_color=>'#EEEEEE'
,p_prn_header_font_color=>'#000000'
,p_prn_header_font_family=>'Helvetica'
,p_prn_header_font_weight=>'bold'
,p_prn_header_font_size=>'10'
,p_prn_body_bg_color=>'#FFFFFF'
,p_prn_body_font_color=>'#000000'
,p_prn_body_font_family=>'Helvetica'
,p_prn_body_font_weight=>'normal'
,p_prn_body_font_size=>'10'
,p_prn_border_width=>.5
,p_prn_page_header_alignment=>'CENTER'
,p_prn_page_footer_alignment=>'CENTER'
,p_prn_border_color=>'#666666'
,p_ai_enabled=>true
);
wwv_flow_imp_page.create_worksheet(
 p_id=>wwv_flow_imp.id(13928694234013193)
,p_no_data_found_message=>'No AI usage records found for the selected time window and application filter.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'N'
,p_internal_uid=>7526110000000201
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Aggregated AI token usage and API call counts per APEX application, page, Interactive Report region (IR_REGION_NAME), user (APEX_USER), AI service (AI_SERVICE_NAME), and model (AI_MODEL_NAME). Metrics include CALL_COUNT, SUCCESS_CALLS, ERROR_CALLS, T'
||'OTAL_TOKENS, AVG_TOKENS_PER_CALL, AVG_ELAPSED_SEC, and LAST_CALL_DATE.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13928768562013193)
,p_db_column_name=>'AI_MODEL_NAME'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Model'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13928895706013193)
,p_db_column_name=>'AI_SERVICE_NAME'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'AI Service'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13928961832013193)
,p_db_column_name=>'APEX_USER'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'User'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929070021013193)
,p_db_column_name=>'APPLICATION_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'App ID'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929178427013193)
,p_db_column_name=>'APPLICATION_NAME'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Application'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929201690013193)
,p_db_column_name=>'AVG_ELAPSED_SEC'
,p_display_order=>140
,p_column_identifier=>'N'
,p_column_label=>'Avg Latency (s)'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929369884013193)
,p_db_column_name=>'AVG_TOKENS_PER_CALL'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'Avg Tokens / Call'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990D0'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929444778013193)
,p_db_column_name=>'CALL_COUNT'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Calls'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929509678013193)
,p_db_column_name=>'ERROR_CALLS'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'Errors'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929661410013193)
,p_db_column_name=>'IR_REGION_NAME'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'IR Region'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929734247013193)
,p_db_column_name=>'LAST_CALL_DATE'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Last Call'
,p_column_type=>'DATE'
,p_column_alignment=>'CENTER'
,p_format_mask=>'DD-MON-YY HH24:MI'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929835942013193)
,p_db_column_name=>'PAGE_ID'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Page ID'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13929954775013193)
,p_db_column_name=>'PAGE_NAME'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Page Name'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930039774013193)
,p_db_column_name=>'SUCCESS_CALLS'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'HTTP 200'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(13930141190013193)
,p_db_column_name=>'TOTAL_TOKENS'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'Total Tokens'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(13930261576013193)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'PRIMARY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'APPLICATION_ID:PAGE_ID:PAGE_NAME:IR_REGION_NAME:APEX_USER:AI_SERVICE_NAME:CALL_COUNT:SUCCESS_CALLS:ERROR_CALLS:TOTAL_TOKENS:AVG_TOKENS_PER_CALL:AVG_ELAPSED_SEC:LAST_CALL_DATE'
,p_sort_column_1=>'LAST_CALL_DATE'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(13932701529013195)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(13928369587013192)
,p_button_name=>'SYNC_NOW'
,p_static_id=>'ai75-sync-now'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--iconLeft'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Sync Latest Logs'
,p_button_position=>'EDIT'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-refresh'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(13932547949013195)
,p_name=>'P75_APP_ID'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(13928369587013192)
,p_prompt=>'Application'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'select ''App '' || application_id || case when max(application_name) is not null then '' - '' || max(application_name) end as d, to_char(application_id) as r from xxme_ai_usage_log where application_id is not null group by application_id order by applica'
||'tion_id'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'All Applications'
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(13932449364013195)
,p_name=>'P75_DAYS'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(13928369587013192)
,p_item_default=>'30'
,p_prompt=>'Time Window'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Last 7 Days;7,Last 30 Days;30,Last 90 Days;90,Last 365 Days;365,All Time;0'
,p_colspan=>4
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'YES'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(13932671499013195)
,p_name=>'P75_LAST_SYNC_CNT'
,p_item_sequence=>100
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(13932878023013195)
,p_name=>'DA_REFRESH_AI75'
,p_static_id=>'da-refresh-ai75'
,p_event_sequence=>10
,p_triggering_element_type=>'ITEM'
,p_triggering_element=>'P75_DAYS,P75_APP_ID'
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'change'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(13933150194013195)
,p_event_id=>wwv_flow_imp.id(13932878023013195)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-detail'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(13930316559013194)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(13932953492013195)
,p_event_id=>wwv_flow_imp.id(13932878023013195)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-kpis'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(13928409648013192)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(13933061674013195)
,p_event_id=>wwv_flow_imp.id(13932878023013195)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-summary'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(13928537669013192)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(13933227924013195)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Sync AI Logs On Load'
,p_static_id=>'sync-ai-logs-on-load'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_cnt number;',
'begin',
'  xxme_ai_usage_pkg.sync_logs(l_cnt);',
'  :P75_LAST_SYNC_CNT := l_cnt;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>7526110000001001
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(13933315859013196)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Sync AI Logs On Submit'
,p_static_id=>'sync-ai-logs-on-submit'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_cnt number;',
'begin',
'  xxme_ai_usage_pkg.sync_logs(l_cnt);',
'  :P75_LAST_SYNC_CNT := l_cnt;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(13932701529013195)
,p_process_success_message=>'AI usage logs synced (&P75_LAST_SYNC_CNT. rows merged).'
,p_internal_uid=>7526110000001002
);
wwv_flow_imp.component_end;
end;
/

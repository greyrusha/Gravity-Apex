rem 30_app128_wave5_pages_patch.sql - Wave 5: repoint app 128 pages 41, 42, 61, 62 to the _V2 packages.
rem Generated from an APEX component export of app 128 (05:24 UTC 2026-12-06); only package names changed:
rem   xxme_exc_cache_pkg.      -> xxme_exc_cache_pkg_v2.       (P41 Enable SLA Report; P42 process + DA)
rem   xxme_inv_pending_ui_pkg. -> xxme_inv_pending_ui_pkg_v2.  (P61 regions/processes; P62 snapshot)
rem App 115 is not touched. Rollback: run app128_patch/f128_pages_41_42_61_62_pre.sql (same pages, original names).
rem Run as GL_ACCOUNTS:  sql -name APEXQ_AWS @30_app128_wave5_pages_patch.sql
prompt --application/set_environment
set define off verify off feedback off
whenever sqlerror exit sql.sqlcode rollback
begin
  if user <> 'GL_ACCOUNTS' then raise_application_error(-20997, 'ABORT: run as GL_ACCOUNTS, got '||user); end if;
end;
/
--------------------------------------------------------------------------------
--
-- Oracle APEX export file
--
-- You should run this script using a SQL client connected to the database as
-- the owner (parsing schema) of the application or as a database user with the
-- APEX_ADMINISTRATOR_ROLE role.
--
-- This export file has been automatically generated. Modifying this file is not
-- supported by Oracle and can lead to unexpected application and/or instance
-- behavior now or in the future.
--
-- NOTE: Calls to apex_application_install override the defaults below.
--
--------------------------------------------------------------------------------
begin
wwv_flow_imp.import_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
end;
/
 
prompt APPLICATION 128 - TMS GBS Control Tower (Working Copy: TMS GBS Control Tower Enhancements)
--
-- Application Export:
--   Application:     128
--   Name:            TMS GBS Control Tower (Working Copy: TMS GBS Control Tower Enhancements)
--   Date and Time:   05:24 Sunday December 6, 2026
--   Exported By:     GL_ACCOUNTS
--   Flashback:       0
--   Export Type:     Component Export
--   Manifest
--     PAGE: 41
--     PAGE: 42
--     PAGE: 61
--     PAGE: 62
--   Manifest End
--   Version:         26.2.0
--   Instance ID:     649767868204930
--

begin
  -- replace components
  if wwv_flow.g_flow_id <> 128 then raise_application_error(-20999, 'Unexpected g_flow_id='||nvl(to_char(wwv_flow.g_flow_id),'NULL')); end if;
  wwv_flow_imp.g_mode := 'REPLACE';
end;
/
prompt --application/pages/delete_00041
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>41);
end;
/
prompt --application/pages/page_00041
begin
wwv_flow_imp_page.create_page(
 p_id=>41
,p_name=>'Cost Management SLA'
,p_alias=>'SUBLEDGER-ACCOUNTING-ON-DEMAND'
,p_step_title=>'Cost Management SLA'
,p_autocomplete_on_off=>'OFF'
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'body.sla-processing::before {',
'    content: "";',
'    position: fixed;',
'    inset: 0;',
'    background: rgba(255, 255, 255, 0.78);',
'    z-index: 9998;',
'}',
'',
'body.sla-processing .u-Processing {',
'    z-index: 10000 !important;',
'}',
'',
'#sla-processing-message {',
'    position: fixed;',
'    top: calc(50% + 45px);',
'    left: 50%;',
'    transform: translateX(-50%);',
'    z-index: 10001;',
'    min-width: 360px;',
'    max-width: 520px;',
'    padding: 18px 24px;',
'    border-radius: 8px;',
'    background: #ffffff;',
'    box-shadow: 0 4px 18px rgba(0, 0, 0, 0.22);',
'    text-align: center;',
'    color: #202020;',
'}',
'',
'#sla-processing-message strong {',
'    display: block;',
'    margin-bottom: 8px;',
'    font-size: 1.15rem;',
'}',
'',
'#sla-processing-message div {',
'    margin-top: 4px;',
'}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(202835569652561852)
,p_plug_name=>'Breadcrumb'
,p_static_id=>'breadcrumb'
,p_title=>'Cost Management SLA'
,p_region_template_options=>'#DEFAULT#:t-BreadcrumbRegion--useBreadcrumbTitle'
,p_component_template_options=>'#DEFAULT#'
,p_plug_template=>2534890969069732905
,p_plug_display_sequence=>10
,p_plug_display_point=>'REGION_POSITION_01'
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_menu_id=>wwv_flow_imp.id(199435849224420349)
,p_plug_source_type=>'NATIVE_BREADCRUMB'
,p_menu_template_id=>4075790987805660140
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(202268749735862289)
,p_plug_name=>'Filters'
,p_static_id=>'filters'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(327394276929141661)
,p_plug_name=>'Interactive Report AI Notice'
,p_static_id=>'interactive-report-ai-notice'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>5
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal" role="note">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon fa fa-info-circle" aria-hidden="true"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      AI Assistant available: Use it to filter, sort, summarize, and create informational charts from this report. It cannot update data, and AI-generated charts are not drillable. Verify important conclusions against the report rows.',
'    </div>',
'  </div>',
'</div>'))
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(202269185812862293)
,p_plug_name=>'Warning'
,p_static_id=>'sla-instructions'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--horizontal t-Alert--defaultIcons t-Alert--info">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      <div class="t-Alert-header">',
'        <h2 class="t-Alert-title">Cost Management SLA Analysis runs on demand</h2>',
'      </div>',
'      <div class="t-Alert-body">',
'        Select an accounting period and click',
'        <strong>Run Analysis</strong>.',
unistr('        The analysis may take approximately 30\201360 seconds.'),
'      </div>',
'    </div>',
'  </div>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(202837970812603344)
,p_plug_name=>'Subledger Accounting'
,p_static_id=>'subledger-accounting'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'SELECT CASE',
'           WHEN c.c004 = ''PROCESSING/ACCOUNTING ERROR''',
'           THEN ''View Details''',
'       END AS detail_action,',
'       c.n001 AS ledger_id,',
'       c.c001 AS ledger_name,',
'       c.n002 AS org_id,',
'       c.c002 AS operating_unit,',
'       TO_NUMBER(c.c007) AS application_id,',
'       c.c006 AS sla_source,',
'       c.c003 AS entity_code,',
'       c.c004 AS exception_type,',
'       c.n003 AS event_count,',
'       c.n004 AS transaction_count,',
'       c.d001 AS earliest_exception_date,',
'       c.d002 AS latest_exception_date,',
'       c.n005 AS oldest_exception_age_days,',
'       c.d003 AS refresh_timestamp',
'FROM apex_collections c',
'WHERE c.collection_name = ''P41_CM_SLA''',
'ORDER BY c.n001,',
'         TO_NUMBER(c.c007),',
'         c.n002,',
'         c.c003,',
'         c.c004'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P41_RUN_SLA'
,p_plug_display_condition_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_plug_display_when_condition=>'P41_RUN_SLA'
,p_plug_display_when_cond2=>'Y'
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
 p_id=>wwv_flow_imp.id(202838059119603345)
,p_no_data_found_message=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--success t-Alert--horizontal">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon fa fa-check-circle" aria-hidden="true"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      <div class="t-Alert-header">',
'        <h2 class="t-Alert-title">No Cost Management SLA exceptions found</h2>',
'      </div>',
'      <div class="t-Alert-body">',
'        No Cost Management Subledger Accounting exceptions were found for',
'        the selected period and ledger scope.',
'      </div>',
'    </div>',
'  </div>',
'</div>'))
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>false
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'Y'
,p_internal_uid=>16462837348610502
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Cost Management / Subledger Accounting (SLA) exception summary by ledger, operating unit, SLA_SOURCE, ENTITY_CODE, and EXCEPTION_TYPE with EVENT_COUNT, TRANSACTION_COUNT, and exception date/age metrics. Note: Cost Management periods are maintained by'
||' inventory organization.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838559706603350)
,p_db_column_name=>'APPLICATION_ID'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Application Id'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1017699062229078156)
,p_db_column_name=>'DETAIL_ACTION'
,p_display_order=>15
,p_column_identifier=>'N'
,p_column_label=>'Details'
,p_column_link=>'f?p=&APP_ID.:42:&SESSION.::&DEBUG.:42:P42_PERIOD_NAME,P42_APPLICATION_ID,P42_LEDGER_ID,P42_ORG_ID,P42_ENTITY_CODE,P42_EXCEPTION_TYPE,P42_RUN_SLA,P42_RUN_PERIOD,P42_SOURCE_PAGE,P42_DB_LINK:&P41_RUN_PERIOD.,#APPLICATION_ID#,#LEDGER_ID#,#ORG_ID#,#ENTITY'
||'_CODE#,#EXCEPTION_TYPE#,Y,&P41_RUN_PERIOD.,41,&P41_DB_LINK.'
,p_column_linktext=>'#DETAIL_ACTION#'
,p_column_link_attr=>'class="t-Button t-Button--small t-Button--noUI" aria-label="View accounting error details"'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202839133780603356)
,p_db_column_name=>'EARLIEST_EXCEPTION_DATE'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'Earliest Exception Date'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838798941603352)
,p_db_column_name=>'ENTITY_CODE'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Entity Code'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838977165603354)
,p_db_column_name=>'EVENT_COUNT'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Event Count'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838863341603353)
,p_db_column_name=>'EXCEPTION_TYPE'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Exception Type'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202839267857603357)
,p_db_column_name=>'LATEST_EXCEPTION_DATE'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'Latest Exception Date'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838188849603346)
,p_db_column_name=>'LEDGER_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Ledger Id'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838284984603347)
,p_db_column_name=>'LEDGER_NAME'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Ledger Name'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202839382960603358)
,p_db_column_name=>'OLDEST_EXCEPTION_AGE_DAYS'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'Oldest Exception Age Days'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838492010603349)
,p_db_column_name=>'OPERATING_UNIT'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Inventory Organization'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838370805603348)
,p_db_column_name=>'ORG_ID'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Inv Org ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202839567962603360)
,p_db_column_name=>'REFRESH_TIMESTAMP'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Refresh Timestamp'
,p_column_type=>'DATE'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202838622788603351)
,p_db_column_name=>'SLA_SOURCE'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Sla Source'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(202839057228603355)
,p_db_column_name=>'TRANSACTION_COUNT'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Transaction Count'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(202849836376774497)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>1000
,p_report_columns=>'DETAIL_ACTION:LEDGER_ID:LEDGER_NAME:ORG_ID:OPERATING_UNIT:APPLICATION_ID:SLA_SOURCE:ENTITY_CODE:EXCEPTION_TYPE:EVENT_COUNT:TRANSACTION_COUNT:EARLIEST_EXCEPTION_DATE:LATEST_EXCEPTION_DATE:OLDEST_EXCEPTION_AGE_DAYS:REFRESH_TIMESTAMP'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(202269114649862292)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(202268749735862289)
,p_button_name=>'BACK_TO_DASHBOARD'
,p_static_id=>'back-to-dashboard'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Close'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(202269013134862291)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(202268749735862289)
,p_button_name=>'RUN_SLA'
,p_static_id=>'run-sla'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Run Analysis'
,p_button_position=>'CREATE'
,p_button_execute_validations=>'N'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(255684415641505859)
,p_name=>'P41_DB_LINK'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(202268749735862289)
,p_item_default=>'ADG'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(202268902999862290)
,p_name=>'P41_PERIOD_NAME'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(202268749735862289)
,p_item_default=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select upper(to_char(trunc(sysdate - 7, ''MM''), ''MON-YYYY'', ''NLS_DATE_LANGUAGE=English''))',
'from dual'))
,p_item_default_type=>'SQL_QUERY'
,p_prompt=>'Period Name'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_named_lov=>'TMS_CLOSE_PERIODS'
,p_cHeight=>1
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12271109758632209)
,p_name=>'P41_RUN_PERIOD'
,p_item_sequence=>45
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(202839645016603361)
,p_name=>'P41_RUN_SLA'
,p_item_sequence=>40
,p_item_default=>'N'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(202853960808954557)
,p_name=>'Close'
,p_static_id=>'close'
,p_event_sequence=>10
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(202269114649862292)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(202854063935954558)
,p_event_id=>wwv_flow_imp.id(202853960808954557)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-javascript-code'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', 'window.close();')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(202839811993603362)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Enable SLA Report'
,p_static_id=>'enable-sla-report'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'xxme_exc_cache_pkg_v2.refresh_cm_sla_summary(',
'    p_period_name => :P41_PERIOD_NAME,',
'    p_db_link     => :P41_DB_LINK,',
'    p_run_period  => :P41_RUN_PERIOD,',
'    p_run_sla     => :P41_RUN_SLA',
');'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(202269013134862291)
,p_internal_uid=>16464590222610519
);
end;
/
prompt --application/pages/delete_00042
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>42);
end;
/
prompt --application/pages/page_00042
begin
wwv_flow_imp_page.create_page(
 p_id=>42
,p_name=>'SLA Accounting Errors'
,p_alias=>'SLA-ACCOUNTING-ERRORS'
,p_step_title=>'SLA Accounting Errors'
,p_autocomplete_on_off=>'OFF'
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(186777686982726219)
,p_plug_name=>'Breadcrumb'
,p_static_id=>'breadcrumb'
,p_title=>'SLA Accounting Errors'
,p_region_template_options=>'#DEFAULT#:t-BreadcrumbRegion--useBreadcrumbTitle'
,p_component_template_options=>'#DEFAULT#'
,p_plug_template=>2534890969069732905
,p_plug_display_sequence=>10
,p_plug_display_point=>'REGION_POSITION_01'
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_menu_id=>wwv_flow_imp.id(199435849224420349)
,p_plug_source_type=>'NATIVE_BREADCRUMB'
,p_menu_template_id=>4075790987805660140
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(186777779849726219)
,p_plug_name=>'Filters'
,p_static_id=>'filters'
,p_title=>'Filters'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(186777830720726219)
,p_plug_name=>'Instructions'
,p_static_id=>'instructions'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--horizontal t-Alert--defaultIcons t-Alert--info">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      <div class="t-Alert-header">',
'        <h2 class="t-Alert-title">Select an exception before opening this page</h2>',
'      </div>',
'      <div class="t-Alert-body">',
'        Open Page 42 from an exception row on Payables, Receivables, or Cost',
'        Management. The selected period, database source, ledger, organization,',
'        entity, and exception type will be applied automatically.',
'      </div>',
'    </div>',
'  </div>',
'</div>'))
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>wwv_flow_string.join(wwv_flow_t_varchar2(
'NVL(:P42_RUN_SLA, ''N'') <> ''Y''',
'OR NVL(:P42_RUN_PERIOD, ''#'') <> NVL(:P42_PERIOD_NAME, ''#'')'))
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(327394276929142661)
,p_plug_name=>'Interactive Report AI Notice'
,p_static_id=>'interactive-report-ai-notice'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>5
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal" role="note">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon fa fa-info-circle" aria-hidden="true"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      AI Assistant available: Use it to filter, sort, summarize, and create informational charts from this report. It cannot update data, and AI-generated charts are not drillable. Verify important conclusions against the report rows.',
'    </div>',
'  </div>',
'</div>'))
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(257073918116477510)
,p_plug_name=>'Selected Exception Context'
,p_static_id=>'selected-exception-context'
,p_title=>'Selected Exception'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>25
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--horizontal t-Alert--defaultIcons t-Alert--info" role="status">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon"><span class="t-Icon fa fa-search" aria-hidden="true"></span></div>',
'    <div class="t-Alert-content">',
'      <div class="t-Alert-header">',
'        <h2 class="t-Alert-title">Accounting error details</h2>',
'      </div>',
'      <div class="t-Alert-body">',
'        Period <strong>&P42_PERIOD_NAME!HTML.</strong> &middot;',
'        Ledger <strong>&P42_LEDGER_ID!HTML.</strong> &middot;',
'        Organization <strong>&P42_ORG_NAME!HTML. (&P42_ORG_ID!HTML.)</strong> &middot;',
'        Entity <strong>&P42_ENTITY_CODE!HTML.</strong> &middot;',
'        Source <strong>&P42_DB_LINK!HTML.</strong> &middot;',
'        Exception <strong>&P42_EXCEPTION_TYPE!HTML.</strong>',
'      </div>',
'    </div>',
'  </div>',
'</div>'))
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>':P42_SOURCE_PAGE IS NOT NULL'
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(186777994642726219)
,p_plug_name=>'SLA Accounting Errors'
,p_static_id=>'sla-accounting-errors'
,p_title=>'SLA Accounting Errors'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'SELECT c.n001 AS accounting_error_id,',
'       c.n002 AS application_id,',
'       c.c001 AS sla_source,',
'       c.n003 AS ledger_id,',
'       c.c002 AS ledger_name,',
'       c.n004 AS organization_id,',
'       c.c003 AS entity_code,',
'       TO_NUMBER(c.c015) AS source_transaction_id,',
'       c.c004 AS transaction_number,',
'       TO_NUMBER(c.c016) AS event_id,',
'       c.c005 AS event_type_code,',
'       c.c006 AS event_status_code,',
'       c.c007 AS process_status_code,',
'       c.d001 AS transaction_date,',
'       TO_NUMBER(c.c017) AS ae_header_id,',
'       TO_NUMBER(c.c018) AS ae_line_num,',
'       c.d002 AS accounting_date,',
'       c.c008 AS accounting_entry_status_code,',
'       c.c009 AS gl_transfer_status_code,',
'       c.c010 AS message_number,',
'       c.c011 AS error_source_code,',
'       c.c012 AS error_message,',
'       c.d003 AS error_creation_date,',
'       c.n005 AS error_age_days,',
'       c.c013 AS exception_type,',
'       c.c014 AS severity,',
'       c.d004 AS refresh_timestamp',
'FROM apex_collections c',
'WHERE c.collection_name = ''P42_SLA_ERR''',
'ORDER BY c.c001,',
'         c.n003,',
'         c.d001,',
'         TO_NUMBER(c.c016),',
'         c.n001'))
,p_plug_source_type=>'NATIVE_IR'
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>wwv_flow_string.join(wwv_flow_t_varchar2(
':P42_RUN_SLA = ''Y''',
'AND :P42_RUN_PERIOD = :P42_PERIOD_NAME'))
,p_plug_display_when_cond2=>'PLSQL'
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
 p_id=>wwv_flow_imp.id(186778059615726219)
,p_no_data_found_message=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--success t-Alert--horizontal">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon fa fa-check-circle" aria-hidden="true"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      <div class="t-Alert-header">',
'        <h2 class="t-Alert-title">No active SLA accounting errors found</h2>',
'      </div>',
'      <div class="t-Alert-body">',
'        No active processing/accounting errors were found for Payables,',
'        Receivables, or Cost Management for the selected period and approved',
'        ledger scope.',
'      </div>',
'    </div>',
'  </div>',
'</div>'))
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>false
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'Y'
,p_internal_uid=>20646141499248710
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Detailed XLA accounting error lines (XLA_ACCOUNTING_ERRORS) showing SLA_SOURCE, LEDGER_NAME, ENTITY_CODE, TRANSACTION_NUMBER, event/accounting/GL transfer statuses, MESSAGE_NUMBER, ERROR_MESSAGE, ERROR_AGE_DAYS, and SEVERITY.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779751238726227)
,p_db_column_name=>'ACCOUNTING_DATE'
,p_display_order=>170
,p_column_identifier=>'R'
,p_column_label=>'Accounting Date'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779885553726227)
,p_db_column_name=>'ACCOUNTING_ENTRY_STATUS_CODE'
,p_display_order=>180
,p_column_identifier=>'S'
,p_column_label=>'Accounting Entry Status'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778145225726219)
,p_db_column_name=>'ACCOUNTING_ERROR_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Accounting Error ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779545079726227)
,p_db_column_name=>'AE_HEADER_ID'
,p_display_order=>150
,p_column_identifier=>'P'
,p_column_label=>'Accounting Header ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779698854726227)
,p_db_column_name=>'AE_LINE_NUM'
,p_display_order=>160
,p_column_identifier=>'Q'
,p_column_label=>'Accounting Line Number'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778237615726226)
,p_db_column_name=>'APPLICATION_ID'
,p_display_order=>20
,p_column_identifier=>'C'
,p_column_label=>'Application ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778807661726227)
,p_db_column_name=>'ENTITY_CODE'
,p_display_order=>70
,p_column_identifier=>'H'
,p_column_label=>'Entity'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780451882726227)
,p_db_column_name=>'ERROR_AGE_DAYS'
,p_display_order=>240
,p_column_identifier=>'Y'
,p_column_label=>'Error Age Days'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780342471726227)
,p_db_column_name=>'ERROR_CREATION_DATE'
,p_display_order=>230
,p_column_identifier=>'X'
,p_column_label=>'Error Created'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780271248726227)
,p_db_column_name=>'ERROR_MESSAGE'
,p_display_order=>220
,p_column_identifier=>'W'
,p_column_label=>'Error Message'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780165140726227)
,p_db_column_name=>'ERROR_SOURCE_CODE'
,p_display_order=>210
,p_column_identifier=>'V'
,p_column_label=>'Error Source'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779117961726227)
,p_db_column_name=>'EVENT_ID'
,p_display_order=>100
,p_column_identifier=>'K'
,p_column_label=>'Event ID'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779233968726227)
,p_db_column_name=>'EVENT_STATUS_CODE'
,p_display_order=>120
,p_column_identifier=>'M'
,p_column_label=>'Event Status'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779208670726227)
,p_db_column_name=>'EVENT_TYPE_CODE'
,p_display_order=>110
,p_column_identifier=>'L'
,p_column_label=>'Event Type'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780599670726227)
,p_db_column_name=>'EXCEPTION_TYPE'
,p_display_order=>250
,p_column_identifier=>'Z'
,p_column_label=>'Exception Type'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779952637726227)
,p_db_column_name=>'GL_TRANSFER_STATUS_CODE'
,p_display_order=>190
,p_column_identifier=>'T'
,p_column_label=>'GL Transfer Status'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778419829726226)
,p_db_column_name=>'LEDGER_ID'
,p_display_order=>40
,p_column_identifier=>'E'
,p_column_label=>'Ledger ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778615263726226)
,p_db_column_name=>'LEDGER_NAME'
,p_display_order=>50
,p_column_identifier=>'F'
,p_column_label=>'Ledger'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780110465726227)
,p_db_column_name=>'MESSAGE_NUMBER'
,p_display_order=>200
,p_column_identifier=>'U'
,p_column_label=>'Message Number'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778670823726226)
,p_db_column_name=>'ORGANIZATION_ID'
,p_display_order=>60
,p_column_identifier=>'G'
,p_column_label=>'Organization ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779382435726227)
,p_db_column_name=>'PROCESS_STATUS_CODE'
,p_display_order=>130
,p_column_identifier=>'N'
,p_column_label=>'Process Status'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780770670726227)
,p_db_column_name=>'REFRESH_TIMESTAMP'
,p_display_order=>270
,p_column_identifier=>'AB'
,p_column_label=>'Refresh Timestamp'
,p_column_type=>'DATE'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186780657635726227)
,p_db_column_name=>'SEVERITY'
,p_display_order=>260
,p_column_identifier=>'AA'
,p_column_label=>'Severity'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778344092726226)
,p_db_column_name=>'SLA_SOURCE'
,p_display_order=>30
,p_column_identifier=>'D'
,p_column_label=>'SLA Source'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186778918072726227)
,p_db_column_name=>'SOURCE_TRANSACTION_ID'
,p_display_order=>80
,p_column_identifier=>'I'
,p_column_label=>'Source Transaction ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779447054726227)
,p_db_column_name=>'TRANSACTION_DATE'
,p_display_order=>140
,p_column_identifier=>'O'
,p_column_label=>'Transaction Date'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(186779007902726227)
,p_db_column_name=>'TRANSACTION_NUMBER'
,p_display_order=>90
,p_column_identifier=>'J'
,p_column_label=>'Transaction Number'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(186782125957737873)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_report_columns=>'ACCOUNTING_ERROR_ID:APPLICATION_ID:SLA_SOURCE:LEDGER_ID:LEDGER_NAME:ORGANIZATION_ID:ENTITY_CODE:SOURCE_TRANSACTION_ID:TRANSACTION_NUMBER:EVENT_ID:EVENT_TYPE_CODE:EVENT_STATUS_CODE:PROCESS_STATUS_CODE:TRANSACTION_DATE:AE_HEADER_ID:AE_LINE_NUM:ACCOUNTI'
||'NG_DATE:ACCOUNTING_ENTRY_STATUS_CODE:GL_TRANSFER_STATUS_CODE:MESSAGE_NUMBER:ERROR_SOURCE_CODE:ERROR_MESSAGE:ERROR_CREATION_DATE:ERROR_AGE_DAYS:EXCEPTION_TYPE:SEVERITY:REFRESH_TIMESTAMP'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(186781308059726229)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(186777779849726219)
,p_button_name=>'CLOSE_PAGE'
,p_static_id=>'close-page'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Back to Exceptions'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-arrow-left'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(12271430677632229)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(186777779849726219)
,p_button_name=>'REFRESH_ERRORS'
,p_static_id=>'refresh-sla-errors'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Refresh'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(257073918116477520)
,p_name=>'P42_APPLICATION_ID'
,p_item_sequence=>80
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12271304447632229)
,p_name=>'P42_CACHE_KEY'
,p_item_sequence=>135
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(255684415641506859)
,p_name=>'P42_DB_LINK'
,p_item_sequence=>120
,p_item_default=>'ADG'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(257073918116477523)
,p_name=>'P42_ENTITY_CODE'
,p_item_sequence=>110
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(257073918116477524)
,p_name=>'P42_EXCEPTION_TYPE'
,p_item_sequence=>120
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(257073918116477521)
,p_name=>'P42_LEDGER_ID'
,p_item_sequence=>90
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(257073918116477522)
,p_name=>'P42_ORG_ID'
,p_item_sequence=>100
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(264726415640464850)
,p_name=>'P42_ORG_NAME'
,p_item_sequence=>105
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(186780844222726227)
,p_name=>'P42_PERIOD_NAME'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(186777779849726219)
,p_item_default=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select upper(to_char(trunc(sysdate, ''MM''), ''MON-YYYY'', ''NLS_DATE_LANGUAGE=English''))',
'from dual'))
,p_item_default_type=>'SQL_QUERY'
,p_prompt=>'Accounting Period'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'Y',
  'show_line_breaks', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(264726415640464851)
,p_name=>'P42_RETURN_URL'
,p_item_sequence=>125
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(186780938248726229)
,p_name=>'P42_RUN_PERIOD'
,p_item_sequence=>40
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(186781073824726229)
,p_name=>'P42_RUN_SLA'
,p_item_sequence=>50
,p_item_default=>'N'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(257073918116477525)
,p_name=>'P42_SOURCE_PAGE'
,p_item_sequence=>130
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(186781405967726229)
,p_name=>'Close Page'
,p_static_id=>'close-page'
,p_event_sequence=>10
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(186781308059726229)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(186781434027726229)
,p_event_id=>wwv_flow_imp.id(186781405967726229)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_name=>'Return to Source Page'
,p_static_id=>'close-window'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', wwv_flow_string.join(wwv_flow_t_varchar2(
    'const returnUrl = apex.item("P42_RETURN_URL").getValue();',
    'if (returnUrl) {',
    '    apex.navigation.redirect(returnUrl);',
    '} else {',
    '    window.close();',
    '}')))).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(264726415640464852)
,p_event_id=>wwv_flow_imp.id(186781405967726229)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_name=>'Generate Return URL'
,p_static_id=>'generate-return-url'
,p_action=>'NATIVE_EXECUTE_PLSQL_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'items_to_return', 'P42_RETURN_URL',
  'items_to_submit', 'P42_SOURCE_PAGE',
  'language', 'PLSQL',
  'plsql_code', wwv_flow_string.join(wwv_flow_t_varchar2(
    ':P42_RETURN_URL :=',
    '    case :P42_SOURCE_PAGE',
    '        when ''41'' then apex_page.get_url(p_page => 41)',
    '        when ''20'' then apex_page.get_url(p_page => 20)',
    '        when ''30'' then apex_page.get_url(p_page => 30)',
    '        else null',
    '    end;')),
  'show_processing', 'N',
  'suppress_change_event', 'N')).to_clob
,p_wait_for_result=>'Y'
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(12271544412632229)
,p_name=>'Refresh SLA Errors'
,p_static_id=>'refresh-sla-errors'
,p_event_sequence=>20
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(12271430677632229)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(12271613725632229)
,p_event_id=>wwv_flow_imp.id(12271544412632229)
,p_event_result=>'TRUE'
,p_action_sequence=>5
,p_execute_on_page_init=>'N'
,p_name=>'Force Refresh SLA Errors Cache'
,p_static_id=>'load-sla-errors-force'
,p_action=>'NATIVE_EXECUTE_PLSQL_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'items_to_submit', 'P42_RUN_PERIOD,P42_APPLICATION_ID,P42_LEDGER_ID,P42_ORG_ID,P42_ENTITY_CODE,P42_EXCEPTION_TYPE,P42_DB_LINK',
  'language', 'PLSQL',
  'plsql_code', wwv_flow_string.join(wwv_flow_t_varchar2(
    'xxme_exc_cache_pkg_v2.load_sla_errors(',
    '    p_period_name    => :P42_RUN_PERIOD,',
    '    p_application_id => TO_NUMBER(:P42_APPLICATION_ID default null on conversion error),',
    '    p_ledger_id      => TO_NUMBER(:P42_LEDGER_ID default null on conversion error),',
    '    p_org_id         => TO_NUMBER(:P42_ORG_ID default null on conversion error),',
    '    p_entity_code    => :P42_ENTITY_CODE,',
    '    p_exception_type => :P42_EXCEPTION_TYPE,',
    '    p_db_link        => :P42_DB_LINK,',
    '    p_force_refresh  => ''Y''',
    ');')),
  'show_processing', 'Y')).to_clob
,p_wait_for_result=>'Y'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(12271769652632230)
,p_event_id=>wwv_flow_imp.id(12271544412632229)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_name=>'Refresh SLA Errors Report'
,p_static_id=>'refresh-sla-errors-ir'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(186777994642726219)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(12271822905632230)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Load SLA Accounting Errors Cache'
,p_static_id=>'load-sla-errors-cache'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'xxme_exc_cache_pkg_v2.load_sla_errors(',
'    p_period_name    => :P42_RUN_PERIOD,',
'    p_application_id => TO_NUMBER(:P42_APPLICATION_ID default null on conversion error),',
'    p_ledger_id      => TO_NUMBER(:P42_LEDGER_ID default null on conversion error),',
'    p_org_id         => TO_NUMBER(:P42_ORG_ID default null on conversion error),',
'    p_entity_code    => :P42_ENTITY_CODE,',
'    p_exception_type => :P42_EXCEPTION_TYPE,',
'    p_db_link        => :P42_DB_LINK,',
'    p_force_refresh  => ''N''',
');'))
,p_process_clob_language=>'PLSQL'
,p_process_when=>wwv_flow_string.join(wwv_flow_t_varchar2(
':P42_RUN_SLA = ''Y''',
'AND :P42_RUN_PERIOD = :P42_PERIOD_NAME'))
,p_process_when_type=>'EXPRESSION'
,p_process_when2=>'PLSQL'
,p_internal_uid=>12271822905632230
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(264726415640464859)
,p_process_sequence=>5
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Resolve Organization Name'
,p_static_id=>'resolve-organization-name'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
':P42_ORG_NAME := xxme_db_source_pkg.resolve_org_name(',
'    p_org_id         => to_number(:P42_ORG_ID default null on conversion error),',
'    p_application_id => to_number(:P42_APPLICATION_ID default null on conversion error),',
'    p_db_link        => :P42_DB_LINK',
');'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>120042000000000010
);
end;
/
prompt --application/pages/delete_00061
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>61);
end;
/
prompt --application/pages/page_00061
begin
wwv_flow_imp_page.create_page(
 p_id=>61
,p_name=>'Inventory Pending Transactions'
,p_alias=>'INVENTORY-PENDING-TRANSACTIONS'
,p_step_title=>'Inventory Pending Transactions'
,p_reload_on_submit=>'A'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_javascript_code_onload=>wwv_flow_string.join(wwv_flow_t_varchar2(
'/* Page 61 only. Native APEX reports retain pagination, filtering and exports. */',
'(function ($) {',
'  ''use strict'';',
'  var active = null, snapshot = null;',
'  var summary$ = $(''#pending-summary''), details$ = $(''#pending-details'');',
'  var run$ = $(''#run-pending-analysis''), export$ = $(''#export-pending-summary'');',
'  var filters$ = $(''#P61_PERIOD_NAME,#P61_DB_LINK,#P61_RESOLUTION'');',
'  function pane(region$, kind, title) {',
'    region$.wrap(''<section class="p61-pane" id="p61-'' + kind + ''-pane" aria-label="'' + title + ''"></section>'');',
'    var pane$ = region$.parent();',
'    pane$.prepend(''<div class="p61-pane-status" role="status" aria-live="polite"></div><div class="p61-pane-context"></div>'');',
'    // BEGIN P61 TIMER ADDITION',
'    pane$.prepend(''<div class="p61-pane-timing" aria-live="off" style="font-variant-numeric:tabular-nums;margin-bottom:.35rem;font-weight:600"></div>'');',
'    // END P61 TIMER ADDITION',
'    return pane$;',
'  }',
'  var summaryPane$ = pane(summary$, ''summary'', ''Pending transaction summary'');',
'  var detailPane$ = pane(details$, ''detail'', ''Selected transaction details'');',
'  summaryPane$.hide(); detailPane$.hide(); export$.prop(''disabled'',true);',
'  // BEGIN P61 TIMER ADDITION',
'  // Browser elapsed time, not database-only execution time. No server calls here.',
'  function seconds(ms) {return (Math.max(0,ms)/1000).toFixed(1) + '' s'';}',
'  function renderTiming(job) {',
'    var timing = job.timing;',
'    var now = timing.endedAt === null ? performance.now() : timing.endedAt;',
'    var text = (timing.endedAt === null ? ''Elapsed: '' : timing.failed ? ''Stopped after: '' : ''Total: '') + seconds(now-timing.startedAt);',
'    if (timing.refreshAt === null) {',
'      text += '' | Setup: '' + seconds(now-timing.startedAt);',
'      text += timing.endedAt === null ? '' (preparing) | Report: not started'' : '' | Report: not started'';',
'    } else {',
'      text += '' | Setup: '' + (timing.reportOnly ? ''not requested'' : seconds(timing.refreshAt-timing.startedAt));',
'      text += '' | Report: '' + seconds(now-timing.refreshAt);',
'      if (timing.endedAt === null) text += '' (loading)'';',
'    }',
'    job.pane.find(''.p61-pane-timing'').text(text);',
'  }',
'  function startTiming(job) {',
'    job.timing = {startedAt:performance.now(), refreshAt:null, endedAt:null, failed:false, reportOnly:false, interval:null};',
'    renderTiming(job);',
'    job.timing.interval = setInterval(function () {if(active === job) renderTiming(job);},250);',
'  }',
'  function reportTiming(job, reportOnly) {',
'    if (job.timing.refreshAt !== null) return;',
'    job.timing.reportOnly = !!reportOnly;',
'    job.timing.refreshAt = reportOnly ? job.timing.startedAt : performance.now();',
'    renderTiming(job);',
'  }',
'  function stopTiming(job, error) {',
'    job.timing.endedAt = performance.now();',
'    job.timing.failed = !!error;',
'    clearInterval(job.timing.interval);',
'    job.timing.interval = null;',
'    renderTiming(job);',
'  }',
'  // END P61 TIMER ADDITION',
'  function lock(on) {',
'    run$.prop(''disabled'', on);',
'    filters$.prop(''disabled'', on);',
'    summary$.prop(''inert'', on);',
'  }',
'  function begin(kind, context) {',
'    if (active) return false;',
'    var pane$ = kind === ''summary'' ? summaryPane$ : detailPane$;',
'    var region$ = kind === ''summary'' ? summary$ : details$;',
'    pane$.show().attr(''aria-busy'', ''true'');',
'    pane$.find(''.p61-pane-context'').text(context || '''');',
unistr('    pane$.find(''.p61-pane-status'').text(kind === ''summary'' ? ''Loading summary\2026'' : ''Loading details\2026'');'),
'    // Keep the widget measurable while preventing stale data from being used.',
'    region$.removeClass(''p61-failed-content'').addClass(''p61-loading-content'');',
'    active = {kind:kind, pane:pane$, region:region$, phase:''context'', spinner:apex.util.showSpinner(pane$)};',
'    // BEGIN P61 TIMER ADDITION',
'    startTiming(active);',
'    // END P61 TIMER ADDITION',
'    lock(true);',
'    return true;',
'  }',
'  function finish(error) {',
'    if (!active) return;',
'    var job = active;',
'    // BEGIN P61 TIMER ADDITION',
'    stopTiming(job,error);',
'    // END P61 TIMER ADDITION',
'    active = null;',
'    job.spinner.remove();',
'    job.pane.attr(''aria-busy'', ''false'');',
'    job.region.removeClass(''p61-loading-content'');',
'    lock(false);',
'    if (error) {',
'      // Do not show old rows under a new selection after a failed request.',
'      job.region.addClass(''p61-failed-content'');',
'      job.pane.find(''.p61-pane-status'').text(error);',
'      if (job.kind === ''summary'') snapshot = null;',
'    } else {',
'      job.region.removeClass(''p61-failed-content'');',
'      var okMsg = job.kind === ''summary''',
'        ? ''Summary loaded. Select a nonzero count below.''',
'        : (directOrgLabel',
'            ? ''Showing pending transactions for '' + directOrgLabel + '' only. Click Run Analysis above to view all organizations.''',
'            : ''Details loaded.'');',
'      job.pane.find(''.p61-pane-status'').text(okMsg);',
'      if(job.kind === ''summary'') export$.prop(''disabled'',false);',
'    }',
'  }',
'  function message(error, fallback) {',
'    return error && typeof error.message === ''string'' ? error.message : fallback;',
'  }',
'  function refresh(kind) {',
'    if (!active || active.kind !== kind) return;',
'    var job = active;',
'    active.phase = ''refresh'';',
'    // BEGIN P61 TIMER ADDITION',
'    reportTiming(job,false);',
'    // END P61 TIMER ADDITION',
'    try {',
'      var result = apex.region(kind === ''summary'' ? ''pending-summary'' : ''pending-details'').refresh();',
'      // Classic Report refresh may return undefined; apexafterrefresh covers it.',
'      if (result && typeof result.then === ''function'') {',
'        result.then(function () { if (active === job) finish(); },',
'          function (error) { if (active === job) finish(message(error,''Unable to load results. Please retry.'')); });',
'      }',
'    } catch (error) { finish(message(error,''Unable to refresh this report.'')); }',
'  }',
'  // P61_SERVER_CONTEXT_V1: request inputs and accepted state are separate.',
'  var ownedRunId = null;',
'  var directOrgLabel = '''';',
'  function same(a,b) {return String(a == null ? '''' : a) === String(b == null ? '''' : b);}',
'  function clearApproval() {',
'    [''P61_RUN_ID'',''P61_RUN_PERIOD'',''P61_RUN_SOURCE'',''P61_RUN_RESOLUTION'',''P61_ORG_ID'',''P61_TXN_TYPE''].forEach(function (name) {apex.item(name).setValue('''',null,true);});',
'    apex.item(''P61_READY'').setValue(''N'',null,true);',
'    export$.prop(''disabled'',true);',
'  }',
'  function accept(result) {',
'    var values={P61_RUN_ID:result.run_id,P61_READY:''Y'',P61_RUN_PERIOD:result.period,',
'      P61_RUN_SOURCE:result.source,P61_RUN_RESOLUTION:result.resolution,P61_ORG_ID:result.org||'''',P61_TXN_TYPE:result.type||''''};',
'    Object.keys(values).forEach(function (name) {apex.item(name).setValue(values[name],null,true);});',
'  }',
'  function responseMatches(result,data) {',
'    return result.version===''P61_SERVER_CONTEXT_V1'' && result.action===data.x01 && result.ready===''Y''',
'      && /^[0-9A-F]{32}$/.test(result.run_id||'''')',
'      && (data.x01===''RUN'' || same(result.run_id,data.x07))',
'      && same(result.period,data.x02) && same(result.source,data.x03) && same(result.resolution,data.x06)',
'      && same(result.org,data.x01===''DETAIL''?data.x04:'''') && same(result.type,data.x01===''DETAIL''?data.x05:'''');',
'  }',
'  function filtersMatch(data) {',
'    return same(apex.item(''P61_PERIOD_NAME'').getValue(),data.x02)',
'      && same(apex.item(''P61_DB_LINK'').getValue(),data.x03) && same(apex.item(''P61_RESOLUTION'').getValue(),data.x06);',
'  }',
'  function context(data,kind) {',
'    var job=active, expected=Object.assign({},data);',
'    try {',
'      // No pageItems: callback validates explicit inputs and creates the server snapshot.',
'      apex.server.process(''P61_SET_CONTEXT'',Object.assign({},data),{dataType:''json''}).then(function(result){',
'        if(active!==job)return;',
'        if(!result||result.ok!==true){finish(result&&result.message||''Unable to accept this run.'');return;}',
'        if(!responseMatches(result,expected)||!filtersMatch(expected)){',
'          snapshot=null;clearApproval();finish(''The accepted context does not match this selection. Run Analysis again.'');return;',
'        }',
'        accept(result);',
'        if(kind===''summary''){',
'          ownedRunId=result.run_id;',
'          snapshot={runId:result.run_id,period:result.period,source:result.source,resolution:result.resolution};',
'        }',
'        refresh(kind);',
'      },function(error){if(active===job)finish(message(error,''Unable to accept this run. Please retry.''));});',
'    }catch(error){finish(message(error,''Unable to start the request.''));}',
'  }',
'  function resolutionLabel(value) {return value === ''ALL'' ? ''All'' : value === ''RECOMMENDED'' ? ''Recommended'' : ''Required'';}',
'  function run() {',
'    if (active) return;',
'    var period = apex.item(''P61_PERIOD_NAME'').getValue();',
'    var source = apex.item(''P61_DB_LINK'').getValue();',
'    var resolution = apex.item(''P61_RESOLUTION'').getValue();',
'    if (!period || !source || [''REQUIRED'',''RECOMMENDED'',''ALL''].indexOf(resolution) < 0) {',
'      apex.message.showErrors([{type:''error'',location:''page'',message:''Select an accounting period, database source and resolution.'',unsafe:false}]);',
'      return;',
'    }',
'    apex.message.clearErrors();',
'    detailPane$.hide();',
'    snapshot = null;',
'    directOrgLabel = '''';',
unistr('    begin(''summary'', period + '' \00B7 '' + source + '' \00B7 '' + resolutionLabel(resolution));'),
'    clearApproval();',
'    context({x01:''RUN'',x02:period,x03:source,x06:resolution,x07:ownedRunId||''''}, ''summary'');',
'  }',
'  function runDirectOrgDetail(orgId, orgCode) {',
'    if (active || !/^\d+$/.test(orgId)) return;',
'    var period = apex.item(''P61_PERIOD_NAME'').getValue();',
'    var source = apex.item(''P61_DB_LINK'').getValue();',
'    var resolution = apex.item(''P61_RESOLUTION'').getValue();',
'    if (!period || !source || [''REQUIRED'',''RECOMMENDED'',''ALL''].indexOf(resolution) < 0) return;',
'    apex.message.clearErrors();',
'    summaryPane$.hide();',
'    export$.prop(''disabled'', true);',
'    snapshot = null;',
'    directOrgLabel = orgCode ? (''Inventory Org '' + orgCode) : (''Inventory Org ID '' + orgId);',
unistr('    var ctxLabel = directOrgLabel + '' \00B7 '' + resolutionLabel(resolution) + '' Pending Transactions \00B7 '' + period + '' \00B7 '' + source;'),
'    begin(''detail'', ctxLabel);',
unistr('    detailPane$.find(''.p61-pane-status'').text(''Loading pending transactions for '' + directOrgLabel + ''\2026'');'),
'    clearApproval();',
'    var job = active;',
'    var runReq = {x01:''RUN'', x02:period, x03:source, x06:resolution, x07:ownedRunId||''''};',
'    try {',
'      apex.server.process(''P61_SET_CONTEXT'', runReq, {dataType:''json''}).then(function (runRes) {',
'        if (active !== job) return;',
'        if (!runRes || runRes.ok !== true) { finish(runRes && runRes.message || ''Unable to prepare org context.''); return; }',
'        if (!responseMatches(runRes, runReq) || !filtersMatch(runReq)) {',
'          snapshot = null; clearApproval(); finish(''The accepted context does not match this selection. Run Analysis again.''); return;',
'        }',
'        ownedRunId = runRes.run_id;',
'        snapshot = {runId:runRes.run_id, period:runRes.period, source:runRes.source, resolution:runRes.resolution};',
'        var dtlReq = {x01:''DETAIL'', x02:snapshot.period, x03:snapshot.source, x04:orgId, x05:''Total'', x06:snapshot.resolution, x07:snapshot.runId};',
'        context(dtlReq, ''detail'');',
'      }, function (error) {',
'        if (active === job) finish(message(error, ''Unable to prepare org context. Please retry.''));',
'      });',
'    } catch (error) {',
'      finish(message(error, ''Unable to start the request.''));',
'    }',
'  }',
'  $(document).off(''.p61Ajax'');',
'  $(document).on(''click.p61Ajax'', ''#run-pending-analysis'', function (event) {event.preventDefault();run();});',
'  $(document).on(''click.p61Ajax'', ''#pending-summary .p61-count'', function (event) {',
'    event.preventDefault();',
'    if (active || !snapshot) return;',
'    directOrgLabel = '''';',
'    var button$ = $(this), org = button$.attr(''data-org-id''), type = button$.attr(''data-type'');',
'    var name = button$.attr(''data-org-name'');',
unistr('    begin(''detail'', name + '' \00B7 '' + type + '' \00B7 '' + snapshot.period + '' \00B7 '' + snapshot.source + '' \00B7 '' + resolutionLabel(snapshot.resolution));'),
'    detailPane$[0].scrollIntoView({behavior:''smooth'',block:''nearest''});',
'    context({x01:''DETAIL'',x02:snapshot.period,x03:snapshot.source,x04:org,x05:type,x06:snapshot.resolution,x07:snapshot.runId}, ''detail'');',
'  });',
'  filters$.off(''.p61Ajax'').on(''change.p61Ajax'', function () {',
'    directOrgLabel = '''';',
'    snapshot = null;',
'    clearApproval();',
'    summaryPane$.hide(); detailPane$.hide();',
'    $(''#pending-filter-message'').prop(''hidden'',false);',
'  });',
'  [summary$,details$].forEach(function (region$, index) {',
'    var kind = index === 0 ? ''summary'' : ''detail'';',
'    region$.off(''.p61Ajax'').on(''apexbeforerefresh.p61Ajax'', function (event) {',
'      if (!active && !snapshot) {event.preventDefault(); return false;}',
'      // Also give native pagination/filtering a loading indicator.',
'      if (!active) {begin(kind, (kind === ''summary'' ? summaryPane$ : detailPane$).find(''.p61-pane-context'').text());active.phase=''refresh'';}',
'      // BEGIN P61 TIMER ADDITION',
'      if (active && active.kind === kind && active.timing.refreshAt === null) reportTiming(active,true);',
'      // END P61 TIMER ADDITION',
'    }).on(''apexafterrefresh.p61Ajax'', function () {',
'      if (active && active.kind === kind && active.phase === ''refresh'') {',
'        var hasError = region$.find(''.a-IRR-error,.t-Report-error,.a-Notification--error'').length > 0;',
'        finish(hasError ? ''The report returned an error. Review the message and retry.'' : null);',
'        $(''#pending-filter-message'').prop(''hidden'',true);',
'      }',
'    });',
'  });',
'  $(document).on(''ajaxError.p61Ajax'', function () {',
'    if (active && active.phase === ''refresh'') finish(''The report request failed. Please retry.'');',
'  });',
'  if (apex.item(''P61_AUTO_RUN'').getValue() === ''Y'') {',
'    var drillOrg = String(apex.item(''P61_DRILL_ORG_ID'').getValue() || '''').trim();',
'    var drillCode = String(apex.item(''P61_DRILL_ORG_CODE'').getValue() || '''').trim();',
'    apex.item(''P61_AUTO_RUN'').setValue('''', null, true);',
'    apex.item(''P61_DRILL_ORG_ID'').setValue('''', null, true);',
'    apex.item(''P61_DRILL_ORG_CODE'').setValue('''', null, true);',
'    if (/^\d+$/.test(drillOrg) && apex.item(''P61_PERIOD_NAME'').getValue()) {',
'      runDirectOrgDetail(drillOrg, drillCode);',
'    }',
'  }',
'})(apex.jQuery);',
''))
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.p61-pane {position:relative; margin-bottom:1rem; min-height:100px; border:1px solid #ddd; border-radius:6px; padding:.75rem;}',
'.p61-pane-status {font-weight:600; min-height:1.5em;}',
'.p61-pane-context {margin:.25rem 0 .75rem; overflow-wrap:anywhere;}',
'.p61-pane[aria-busy="true"] {min-height:180px;}',
'.p61-loading-content,.p61-failed-content {visibility:hidden; max-height:180px; overflow:hidden;}',
'#pending-summary .t-Region-body {overflow:visible;}',
'#pending-summary .t-Report-wrap {max-height:42vh;overflow:auto;position:relative;}',
'#pending-summary .t-Report-report {min-width:1250px;}',
'#pending-summary .t-Report-colHead {white-space:normal; vertical-align:bottom;}',
'#pending-details .a-IRR-tableContainer {max-height:42vh; overflow:auto;}',
'.p61-count {border:0; background:transparent; padding:.25rem; color:var(--a-link-text-color,#056ac8); text-decoration:underline; cursor:pointer; font:inherit; font-weight:600;}',
'.p61-count:focus-visible {outline:2px solid currentColor; outline-offset:2px;}',
'#pending-filters .t-Form-fieldContainer {margin-bottom:.25rem;}',
'@media(max-width:640px){#pending-summary .t-Report-wrap,#pending-details .a-IRR-tableContainer {max-height:50vh;}}',
'/* Initial visual hiding is separate from the server-side empty-query guard. */',
'#pending-summary,#pending-details {display:none;}',
'#p61-summary-pane > #pending-summary,#p61-detail-pane > #pending-details {display:block;}',
'/* Keep the entire heading row inside the table scroll wrapper; no padded strip can expose scrolled rows. */',
'#pending-summary .t-Report-report thead {position:sticky;top:0;z-index:3;}',
'#pending-summary .t-Report-report thead th {background:var(--ut-component-background-color,#fff);box-shadow:0 1px 0 rgba(0,0,0,.15);}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(355328276289366655)
,p_plug_name=>'Breadcrumb'
,p_static_id=>'breadcrumb'
,p_title=>'Inventory Pending Transactions'
,p_region_template_options=>'#DEFAULT#:t-BreadcrumbRegion--useBreadcrumbTitle'
,p_component_template_options=>'#DEFAULT#'
,p_plug_template=>2534890969069732905
,p_plug_display_sequence=>10
,p_plug_display_point=>'REGION_POSITION_01'
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_menu_id=>wwv_flow_imp.id(199435849224420349)
,p_plug_source_type=>'NATIVE_BREADCRUMB'
,p_menu_template_id=>4075790987805660140
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(327394276929161661)
,p_plug_name=>'Interactive Report AI Notice'
,p_static_id=>'interactive-report-ai-notice'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>5
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal" role="note">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon">',
'      <span class="t-Icon fa fa-info-circle" aria-hidden="true"></span>',
'    </div>',
'    <div class="t-Alert-content">',
'      AI Assistant available: Use it to filter, sort, summarize, and create informational charts from this report. It cannot update data, and AI-generated charts are not drillable. Verify important conclusions against the report rows.',
'    </div>',
'  </div>',
'</div>'))
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(355328276289366668)
,p_plug_name=>'Transaction Details'
,p_static_id=>'pending-details'
,p_title=>'Transaction Details'
,p_region_name=>'pending-details'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_grid_column_span=>12
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'FUNC_BODY_RETURNING_SQL'
,p_function_body_language=>'PLSQL'
,p_plug_source=>'return xxme_inv_pending_ui_pkg_v2.details_sql;'
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P61_RUN_ID'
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
 p_id=>wwv_flow_imp.id(355328276289366865)
,p_no_data_found_message=>'No matching pending details remain for this selection. Transactions may have been processed since the summary was read.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>false
,p_show_detail_link=>'N'
,p_download_formats=>'CSV:XLSX'
,p_enable_mail_download=>'N'
,p_internal_uid=>120061000000000200
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Pending inventory, receiving, and WIP transactions blocking or affecting Inventory Organization period close (ORGANIZATION_NAME, PERIOD_NAME, TRANSACTION_TYPE, TRANSACTION_TYPE_NAME, RESOLUTION [Required vs. Resolution], TRANSACTION_DATE, TRANSACTION'
||'_REF, ITEM).'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366886)
,p_db_column_name=>'ITEM'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'Item'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366875)
,p_db_column_name=>'ORGANIZATION_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Organization ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366879)
,p_db_column_name=>'ORGANIZATION_NAME'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Inventory Organization'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366876)
,p_db_column_name=>'PERIOD_NAME'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Inventory Period'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366877)
,p_db_column_name=>'PERIOD_START_DATE'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Period Start Date'
,p_column_type=>'DATE'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366882)
,p_db_column_name=>'RESOLUTION'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Resolution'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366878)
,p_db_column_name=>'SCHEDULE_CLOSE_DATE'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Scheduled Close Date'
,p_column_type=>'DATE'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366881)
,p_db_column_name=>'TRANSACTION_DATE'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Transaction Date'
,p_column_type=>'DATE'
,p_format_mask=>'DD-MON-YYYY'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366883)
,p_db_column_name=>'TRANSACTION_REF'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Reference Type'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366884)
,p_db_column_name=>'TRANSACTION_REF_ID'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Transaction Reference'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366880)
,p_db_column_name=>'TRANSACTION_TYPE'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Pending Transaction Category'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(355328276289366885)
,p_db_column_name=>'TRANSACTION_TYPE_NAME'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'Transaction Type'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(355328276289366895)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>100000
,p_report_columns=>'PERIOD_NAME:ORGANIZATION_NAME:TRANSACTION_TYPE:TRANSACTION_DATE:RESOLUTION:TRANSACTION_REF:TRANSACTION_REF_ID:TRANSACTION_TYPE_NAME:ITEM'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(355328276289366669)
,p_plug_name=>'Analysis Information'
,p_static_id=>'pending-execution-info'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>15
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--horizontal t-Alert--defaultIcons t-Alert--info">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon"><span class="t-Icon"></span></div>',
'    <div class="t-Alert-content">',
'      <div class="t-Alert-header">',
'        <h2 class="t-Alert-title">Inventory Pending Transactions analysis runs on demand</h2>',
'      </div>',
'      <div class="t-Alert-body">',
'        Select an accounting period and database source, then click <strong>Run Analysis</strong>.',
'        The analysis may take approximately 30&ndash;60 seconds.',
'        Execution time varies by database source and workload. Please wait for the results before clicking again.',
'      </div>',
'    </div>',
'  </div>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(355328276289366666)
,p_plug_name=>'Filters'
,p_static_id=>'pending-filters'
,p_region_name=>'pending-filters'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<p>Select a period, source and resolution, then run analysis. Only organizations with pending transactions are shown. Click a nonzero count to view its details below.</p>',
'<p>Counts reflect current pending transactions within the selected period rules, not a historical snapshot. Required is the default. Total counts only the selected resolution; a dash means the category was not queried. Only records dated within the s'
||'elected period are included. .</p>',
'<p id="pending-filter-message" role="status" hidden>Filters changed. Select Run Analysis to load matching results.</p>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(355328276289366667)
,p_name=>'Pending Transactions by Inventory Organization'
,p_static_id=>'pending-summary'
,p_title=>'Pending Transactions by Inventory Organization'
,p_region_name=>'pending-summary'
,p_template=>4075786578761660127
,p_display_sequence=>20
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'FUNC_BODY_RETURNING_SQL'
,p_function_body_language=>'PLSQL'
,p_source=>'return xxme_inv_pending_ui_pkg_v2.summary_sql;'
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P61_RUN_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>100
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_no_data_found=>'No pending transactions found for the selected source and period.'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366776)
,p_query_column_id=>12
,p_column_alias=>'INCOMPLETE_WORK_ORDERS_COUNT'
,p_column_display_sequence=>120
,p_column_heading=>'Incomplete Work Orders'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366765)
,p_query_column_id=>1
,p_column_alias=>'ORGANIZATION_CODE'
,p_column_display_sequence=>10
,p_column_heading=>'Org Code'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366766)
,p_query_column_id=>2
,p_column_alias=>'ORGANIZATION_NAME'
,p_column_display_sequence=>20
,p_column_heading=>'Inventory Organization'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366771)
,p_query_column_id=>7
,p_column_alias=>'PENDING_LCM_INTERFACE_COUNT'
,p_column_display_sequence=>70
,p_column_heading=>'Pending LCM Interface'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366774)
,p_query_column_id=>10
,p_column_alias=>'PENDING_MATERIAL_COUNT'
,p_column_display_sequence=>100
,p_column_heading=>'Pending Material'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366773)
,p_query_column_id=>9
,p_column_alias=>'PENDING_RECEIVING_COUNT'
,p_column_display_sequence=>90
,p_column_heading=>'Pending Receiving'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366775)
,p_query_column_id=>11
,p_column_alias=>'PENDING_SHOP_FLOOR_MOVE_COUNT'
,p_column_display_sequence=>110
,p_column_heading=>'Pending Shop Floor Move'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366769)
,p_query_column_id=>5
,p_column_alias=>'PENDING_WIP_COSTING_COUNT'
,p_column_display_sequence=>50
,p_column_heading=>'Pending WIP Costing'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366770)
,p_query_column_id=>6
,p_column_alias=>'PENDING_WSM_INTERFACE_COUNT'
,p_column_display_sequence=>60
,p_column_heading=>'Pending WSM Interface'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366777)
,p_query_column_id=>13
,p_column_alias=>'TOTAL_COUNT'
,p_column_display_sequence=>130
,p_column_heading=>'Total'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366768)
,p_query_column_id=>4
,p_column_alias=>'UNCOSTED_MATERIAL_WSM_COUNT'
,p_column_display_sequence=>40
,p_column_heading=>'Uncosted Material/WSM'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366767)
,p_query_column_id=>3
,p_column_alias=>'UNPROCESSED_MATERIAL_COUNT'
,p_column_display_sequence=>30
,p_column_heading=>'Unprocessed Material'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(355328276289366772)
,p_query_column_id=>8
,p_column_alias=>'UNPROCESSED_SHIPPING_COUNT'
,p_column_display_sequence=>80
,p_column_heading=>'Unprocessed Shipping Transactions'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_display_as=>'WITHOUT_MODIFICATION'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(332682561127142360)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(355328276289366666)
,p_button_name=>'EXPORT_SUMMARY'
,p_static_id=>'export-pending-summary'
,p_button_static_id=>'export-pending-summary'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Export Summary to Excel'
,p_button_position=>'CREATE'
,p_button_execute_validations=>'N'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-file-excel-o'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(355328276289366685)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(355328276289366666)
,p_button_name=>'RUN_ANALYSIS'
,p_static_id=>'run-pending-analysis'
,p_button_static_id=>'run-pending-analysis'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Run Analysis'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-refresh'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12267790858335490)
,p_name=>'P61_AUTO_RUN'
,p_item_sequence=>37
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366696)
,p_name=>'P61_DB_LINK'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(355328276289366666)
,p_item_default=>'ADG'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12269048972520435)
,p_name=>'P61_DRILL_ORG_CODE'
,p_item_sequence=>39
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(12267856945335490)
,p_name=>'P61_DRILL_ORG_ID'
,p_item_sequence=>38
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366697)
,p_name=>'P61_ORG_ID'
,p_item_sequence=>30
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366695)
,p_name=>'P61_PERIOD_NAME'
,p_is_required=>true
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(355328276289366666)
,p_item_default=>'select upper(to_char(trunc(sysdate - 7, ''MM''), ''MON-YYYY'', ''NLS_DATE_LANGUAGE=English'')) from dual'
,p_item_default_type=>'SQL_QUERY'
,p_prompt=>'Accounting Period'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_named_lov=>'TMS_CLOSE_PERIODS'
,p_cHeight=>1
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'YES'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366699)
,p_name=>'P61_READY'
,p_item_sequence=>32
,p_item_default=>'N'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366755)
,p_name=>'P61_RESOLUTION'
,p_is_required=>true
,p_item_sequence=>25
,p_item_plug_id=>wwv_flow_imp.id(355328276289366666)
,p_item_default=>'REQUIRED'
,p_prompt=>'Resolution'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select ''Required'' d, ''REQUIRED'' r from dual',
'union all select ''Recommended'', ''RECOMMENDED'' from dual',
'union all select ''All'', ''ALL'' from dual'))
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289367699)
,p_name=>'P61_RUN_ID'
,p_item_sequence=>36
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366700)
,p_name=>'P61_RUN_PERIOD'
,p_item_sequence=>33
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366756)
,p_name=>'P61_RUN_RESOLUTION'
,p_item_sequence=>35
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366701)
,p_name=>'P61_RUN_SOURCE'
,p_item_sequence=>34
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(355328276289366698)
,p_name=>'P61_TXN_TYPE'
,p_item_sequence=>31
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(332682561127142361)
,p_process_sequence=>20
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Export Accepted Summary to XLSX'
,p_static_id=>'export-accepted-summary-xlsx'
,p_process_sql_clob=>'xxme_inv_pending_ui_pkg_v2.export_accepted_summary_xlsx;'
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(332682561127142360)
,p_internal_uid=>120061000000000052
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(355328276289366705)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Initialize AJAX Panes'
,p_static_id=>'initialize-ajax-panes'
,p_process_sql_clob=>'xxme_inv_pending_ui_pkg_v2.initialize_panes;'
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>120061000000000040
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(355328276289366707)
,p_process_sequence=>10
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'P61_SET_CONTEXT'
,p_static_id=>'p61-set-context'
,p_process_sql_clob=>'xxme_inv_pending_ui_pkg_v2.set_context;'
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>120061000000000042
);
end;
/
prompt --application/pages/delete_00062
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>62);
end;
/
prompt --application/pages/page_00062
begin
wwv_flow_imp_page.create_page(
 p_id=>62
,p_name=>'Inventory Pending Transaction Details'
,p_alias=>'INVENTORY-PENDING-TRANSACTION-DETAILS'
,p_page_mode=>'MODAL'
,p_step_title=>'Inventory Pending Transaction Details'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_step_template=>2103835248774687739
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_dialog_height=>'750'
,p_dialog_width=>'1200'
,p_dialog_chained=>'N'
,p_dialog_resizable=>'Y'
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1286062000000030)
,p_plug_name=>'Breadcrumb'
,p_static_id=>'breadcrumb'
,p_title=>'Pending Transaction Details'
,p_region_template_options=>'#DEFAULT#:t-BreadcrumbRegion--useBreadcrumbTitle'
,p_component_template_options=>'#DEFAULT#'
,p_plug_template=>2534890969069732905
,p_plug_display_sequence=>10
,p_plug_display_point=>'REGION_POSITION_01'
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_menu_id=>wwv_flow_imp.id(199435849224420349)
,p_plug_source_type=>'NATIVE_BREADCRUMB'
,p_menu_template_id=>4075790987805660140
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1286062000000031)
,p_plug_name=>'Selected Inventory Organization'
,p_static_id=>'inventory-detail-context'
,p_title=>'Selected Inventory Organization'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal" role="note">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon"><span class="t-Icon fa fa-info-circle" aria-hidden="true"></span></div>',
'    <div class="t-Alert-content">',
'      Required pending transactions captured for inventory organization &P62_ORG_NAME!HTML. in &P62_PERIOD_NAME!HTML..',
'      Reopen this detail window to refresh the operational results.',
'    </div>',
'  </div>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1286062000000032)
,p_name=>'Required Pending Transaction Details'
,p_static_id=>'inventory-pending-detail-report'
,p_title=>'Required Pending Transaction Details'
,p_template=>2103954283454391425
,p_display_sequence=>20
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select c001 period_name,',
'       d001 schedule_close_date,',
'       c002 organization_name,',
'       c003 transaction_type,',
'       d002 transaction_date,',
'       c004 resolution,',
'       c005 transaction_ref,',
'       c006 transaction_ref_id,',
'       c007 transaction_type_name,',
'       c008 item',
'  from apex_collections',
' where collection_name = ''P62DTL_'' || :P62_SNAPSHOT_ID',
' order by seq_id'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P62_SNAPSHOT_ID'
,p_lazy_loading=>true
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>50
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_no_data_found=>'No required pending transactions remain for this inventory organization.'
,p_query_num_rows_type=>'NEXT_PREVIOUS_LINKS'
,p_pagination_display_position=>'TOP_AND_BOTTOM_RIGHT'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000042)
,p_query_column_id=>10
,p_column_alias=>'ITEM'
,p_column_display_sequence=>100
,p_column_heading=>'Item'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000035)
,p_query_column_id=>3
,p_column_alias=>'ORGANIZATION_NAME'
,p_column_display_sequence=>30
,p_column_heading=>'Inventory Organization'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000033)
,p_query_column_id=>1
,p_column_alias=>'PERIOD_NAME'
,p_column_display_sequence=>10
,p_column_heading=>'Inventory Period'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000038)
,p_query_column_id=>6
,p_column_alias=>'RESOLUTION'
,p_column_display_sequence=>60
,p_column_heading=>'Resolution'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000034)
,p_query_column_id=>2
,p_column_alias=>'SCHEDULE_CLOSE_DATE'
,p_column_display_sequence=>20
,p_column_heading=>'Scheduled Close Date'
,p_column_format=>'DD-MON-YYYY'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000037)
,p_query_column_id=>5
,p_column_alias=>'TRANSACTION_DATE'
,p_column_display_sequence=>50
,p_column_heading=>'Transaction Date'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000039)
,p_query_column_id=>7
,p_column_alias=>'TRANSACTION_REF'
,p_column_display_sequence=>70
,p_column_heading=>'Reference Type'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000040)
,p_query_column_id=>8
,p_column_alias=>'TRANSACTION_REF_ID'
,p_column_display_sequence=>80
,p_column_heading=>'Transaction Reference'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000036)
,p_query_column_id=>4
,p_column_alias=>'TRANSACTION_TYPE'
,p_column_display_sequence=>40
,p_column_heading=>'Pending Transaction Category'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1286062000000041)
,p_query_column_id=>9
,p_column_alias=>'TRANSACTION_TYPE_NAME'
,p_column_display_sequence=>90
,p_column_heading=>'Transaction Type'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1286062000000043)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1286062000000031)
,p_button_name=>'BACK_TO_PERIOD_STATUS'
,p_static_id=>'back-to-period-status'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Back to Period Status'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-arrow-left'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1286062000000044)
,p_name=>'P62_LEDGER_ID'
,p_item_sequence=>40
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1286062000000050)
,p_name=>'P62_MONTH_OFFSET'
,p_item_sequence=>30
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1286062000000048)
,p_name=>'P62_ORG_ID'
,p_item_sequence=>20
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1286062000000049)
,p_name=>'P62_ORG_NAME'
,p_item_sequence=>25
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1286062000000047)
,p_name=>'P62_PERIOD_NAME'
,p_item_sequence=>10
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1286062000000051)
,p_name=>'P62_SNAPSHOT_ID'
,p_item_sequence=>50
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(1286062000000045)
,p_name=>'Back to Period Status'
,p_static_id=>'back-to-period-status'
,p_event_sequence=>10
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(1286062000000043)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(1286062000000046)
,p_event_id=>wwv_flow_imp.id(1286062000000045)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_name=>'Restore Period Status State'
,p_static_id=>'restore-period-status-state'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', 'apex.navigation.dialog.close(true);')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1286062000000052)
,p_process_sequence=>5
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Capture Pending Transaction Snapshot'
,p_static_id=>'capture-pending-transaction-snapshot'
,p_process_sql_clob=>'xxme_inv_pending_ui_pkg_v2.capture_p62_snapshot;'
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>1286062000000052
);
end;
/
prompt --application/end_environment
begin
wwv_flow_imp.import_end(p_auto_install_sup_obj => nvl(wwv_flow_application_install.get_auto_install_sup_obj, false)
);
commit;
end;
/
set verify on feedback on define on
prompt  ...done

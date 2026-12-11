prompt --application/set_environment
set define off verify off feedback off
whenever sqlerror exit sql.sqlcode rollback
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
--   Date and Time:   05:22 Monday December 7, 2026
--   Exported By:     GL_ACCOUNTS
--   Flashback:       0
--   Export Type:     Component Export
--   Manifest
--     PAGE: 96
--     PAGE: 97
--     PAGE: 98
--     PAGE: 99
--     LIST: 199436376416420357
--   Manifest End
--   Version:         26.2.0
--   Instance ID:     649767868204930
--

begin
  -- replace components
  wwv_flow_imp.g_mode := 'REPLACE';
end;
/
prompt --application/shared_components/navigation/lists/navigation_menu
begin
wwv_flow_imp_shared.create_list(
 p_id=>wwv_flow_imp.id(199436376416420357)
,p_name=>'Navigation Menu'
,p_static_id=>'navigation-menu'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(1047047221948404691)
,p_list_item_display_sequence=>9980
,p_list_item_link_text=>'AI Conversation Review'
,p_static_id=>'ai-conversation-review'
,p_list_item_link_target=>'f?p=&APP_ID.:92:&SESSION.::&DEBUG.:92,RP'
,p_list_item_icon=>'fa-comments-o'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'92,93,94,95'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(1048217221948404488)
,p_list_item_display_sequence=>9970
,p_list_item_link_text=>'AI Knowledge Manager'
,p_static_id=>'ai-knowledge-manager'
,p_list_item_link_target=>'f?p=&APP_ID.:96:&SESSION.::&DEBUG.:96,RP'
,p_list_item_icon=>'fa-book'
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'96,97,98,99'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(201707637933520903)
,p_list_item_display_sequence=>70
,p_list_item_link_text=>'AI Month-End Analyst'
,p_static_id=>'ai-month-end-analyst'
,p_list_item_link_target=>'f?p=&APP_ID.:50:&SESSION.::&DEBUG.'
,p_list_text_06=>'_blank'
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'50'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(13928050681013186)
,p_list_item_display_sequence=>72
,p_list_item_link_text=>'AI Token Usage'
,p_static_id=>'ai-token-usage-monitor'
,p_list_item_link_target=>'f?p=&APP_ID.:75:&SESSION.::&DEBUG.'
,p_list_item_icon=>'fa-bar-chart'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'75'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(15258726366524983)
,p_list_item_display_sequence=>55
,p_list_item_link_text=>'Fixed Assets'
,p_static_id=>'fixed-assets'
,p_list_item_link_target=>'f?p=&APP_ID.:71:&SESSION.::&DEBUG.'
,p_list_item_icon=>'fa-building'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'71'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(200018492116445685)
,p_list_item_display_sequence=>20
,p_list_item_link_text=>'General Ledger'
,p_static_id=>'general-ledger'
,p_list_item_link_target=>'f?p=&APP_ID.:10:&SESSION.::&DEBUG.'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'10'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(993480666741987294)
,p_list_item_display_sequence=>68
,p_list_item_link_text=>'GL/AP Reconciliation'
,p_static_id=>'gl-ap-reconciliation'
,p_list_item_link_target=>'f?p=&APP_ID.:22:&SESSION.::&DEBUG.:22,RP'
,p_list_item_icon=>'fa-balance-scale'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'22,23,24'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(1004946912307445785)
,p_list_item_display_sequence=>69
,p_list_item_link_text=>'GL/AR Reconciliation'
,p_static_id=>'gl-ar-reconciliation'
,p_list_item_link_target=>'f?p=&APP_ID.:32:&SESSION.::&DEBUG.:32,RP'
,p_list_item_icon=>'fa-balance-scale'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'32,33,34'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(199447797927420580)
,p_list_item_display_sequence=>10
,p_list_item_link_text=>'Home'
,p_static_id=>'home'
,p_list_item_link_target=>'f?p=&APP_ID.:1:&SESSION.::&DEBUG.:1'
,p_list_item_link_attributes=>'target="tms_dashboard"'
,p_list_item_current_type=>'TARGET_PAGE'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(264745415640464899)
,p_list_item_display_sequence=>65
,p_list_item_link_text=>'Inventory Pending Transactions'
,p_static_id=>'inventory-pending-transactions'
,p_list_item_link_target=>'f?p=&APP_ID.:61:&SESSION.::&DEBUG.'
,p_list_item_link_attributes=>'target="_blank" rel="noopener"'
,p_list_item_icon=>'fa-table'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'61'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(15421299320694280)
,p_list_item_display_sequence=>67
,p_list_item_link_text=>'Inventory Reconciliation'
,p_static_id=>'inventory-reconciliation'
,p_list_item_link_target=>'f?p=&APP_ID.:73:&SESSION.::&DEBUG.'
,p_list_item_icon=>'fa-balance-scale'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'73'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(1287000000099999)
,p_list_item_display_sequence=>63
,p_list_item_link_text=>'Month-End Activity'
,p_static_id=>'month-end-activity'
,p_list_item_link_target=>'f?p=&APP_ID.:70:&SESSION.::&DEBUG.'
,p_list_item_icon=>'fa-dashboard'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'70'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(201018647793131097)
,p_list_item_display_sequence=>30
,p_list_item_link_text=>'Payables'
,p_static_id=>'payables'
,p_list_item_link_target=>'f?p=&APP_ID.:20:&SESSION.::&DEBUG.'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'20'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(264744415640464899)
,p_list_item_display_sequence=>60
,p_list_item_link_text=>'Period Status'
,p_static_id=>'period-status'
,p_list_item_link_target=>'f?p=&APP_ID.:60:&SESSION.::&DEBUG.'
,p_list_item_icon=>'fa-calendar-check-o'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'60'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(201419254956110450)
,p_list_item_display_sequence=>40
,p_list_item_link_text=>'Receivables'
,p_static_id=>'receivables'
,p_list_item_link_target=>'f?p=&APP_ID.:30:&SESSION.::&DEBUG.'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'30'
);
wwv_flow_imp_shared.create_list_item(
 p_id=>wwv_flow_imp.id(201432585182237110)
,p_list_item_display_sequence=>50
,p_list_item_link_text=>'Cost Management'
,p_static_id=>'subledger-accounting'
,p_list_item_link_target=>'f?p=&APP_ID.:41:&SESSION.::&DEBUG.'
,p_list_text_06=>'_blank'
,p_list_item_current_type=>'COLON_DELIMITED_PAGE_LIST'
,p_list_item_current_for_pages=>'41'
);
end;
/
prompt --application/pages/delete_00096
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>96);
end;
/
prompt --application/pages/page_00096
begin
wwv_flow_imp_page.create_page(
 p_id=>96
,p_name=>'AI Knowledge Manager'
,p_alias=>'AI-KNOWLEDGE-MANAGER'
,p_step_title=>'AI Knowledge Manager'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.kb-kpis {',
'    display: grid;',
'    grid-template-columns: repeat(4, minmax(0, 1fr));',
'    gap: 12px;',
'    margin-bottom: 12px;',
'}',
'.kb-kpi {',
'    border: 1px solid var(--ut-component-border-color, #d9dce1);',
'    border-radius: 6px;',
'    padding: 12px 14px;',
'    background: var(--ut-component-background-color, #fff);',
'}',
'.kb-kpi-label {',
'    font-size: 11px;',
'    text-transform: uppercase;',
'    letter-spacing: 0.04em;',
'    opacity: 0.75;',
'}',
'.kb-kpi-value {',
'    font-size: 22px;',
'    font-weight: 700;',
'    font-variant-numeric: tabular-nums;',
'    margin-top: 4px;',
'}',
'.kb-kpi-sub {',
'    font-size: 12px;',
'    opacity: 0.82;',
'    margin-top: 6px;',
'    line-height: 1.4;',
'}',
'.kb-badge {',
'    display: inline-block;',
'    padding: 2px 7px;',
'    border-radius: 999px;',
'    font-size: 11px;',
'    font-weight: 600;',
'    margin-right: 4px;',
'    margin-top: 2px;',
'}',
'.kb-badge--ok { background: #e6f4eb; color: #185c37; }',
'.kb-badge--warn { background: #fff1d6; color: #704500; }',
'.kb-badge--bad { background: #fde5e7; color: #9d1521; }',
'.kb-badge--muted { background: #eef0f3; color: #4a5568; }',
'@media (max-width: 1100px) {',
'    .kb-kpis { grid-template-columns: repeat(2, minmax(0, 1fr)); }',
'}',
'@media (max-width: 640px) {',
'    .kb-kpis { grid-template-columns: 1fr; }',
'}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15314171441949875)
,p_plug_name=>'By Module'
,p_static_id=>'kb-by-module'
,p_title=>'Knowledge by Module'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select r.module,',
'       count(*) as item_count,',
'       sum(case when r.item_status=''ACTIVE'' then 1 else 0 end) as active_count,',
'       sum(case when r.review_status=''APPROVED'' then 1 else 0 end) as approved_count,',
'       sum(case when r.review_status=''DRAFT'' then 1 else 0 end) as draft_count,',
'       sum(case when r.review_status=''CHANGES_REQUESTED'' then 1 else 0 end) as changes_requested_count,',
'       sum(case when r.embedding_status=''PENDING'' then 1 else 0 end) as pending_embedding_count,',
'       sum(case when r.is_published=''Y'' then 1 else 0 end) as published_count,',
'       apex_page.get_url(',
'         p_page        => 97,',
'         p_clear_cache => ''97'',',
'         p_items       => ''P97_FLT_MODULE'',',
'         p_values      => r.module',
'       ) as open_url',
'from xxme_kb_review_v r',
'group by r.module',
'order by r.module'))
,p_plug_source_type=>'NATIVE_IR'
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
,p_prn_page_header_alignment=>'CENTER'
,p_prn_page_footer_alignment=>'CENTER'
,p_ai_enabled=>false
);
wwv_flow_imp_page.create_worksheet(
 p_id=>wwv_flow_imp.id(15314275491949874)
,p_no_data_found_message=>'No knowledge items loaded.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>false
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'Y'
,p_internal_uid=>15314275491949874
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314517067949870)
,p_db_column_name=>'ACTIVE_COUNT'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Active'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314658560949870)
,p_db_column_name=>'APPROVED_COUNT'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Approved'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314877198949870)
,p_db_column_name=>'CHANGES_REQUESTED_COUNT'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Changes Requested'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314756640949870)
,p_db_column_name=>'DRAFT_COUNT'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Draft'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314475602949870)
,p_db_column_name=>'ITEM_COUNT'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Items'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314336539949872)
,p_db_column_name=>'MODULE'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Module'
,p_column_link=>'#OPEN_URL#'
,p_column_linktext=>'#MODULE#'
,p_column_link_attr=>'class="t-Button t-Button--small t-Button--link"'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'Y'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15315104060949870)
,p_db_column_name=>'OPEN_URL'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Open URL'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15314952166949870)
,p_db_column_name=>'PENDING_EMBEDDING_COUNT'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Pending Embedding'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15315046149949870)
,p_db_column_name=>'PUBLISHED_COUNT'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Published'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(15315252650949869)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_report_columns=>'MODULE:ITEM_COUNT:ACTIVE_COUNT:APPROVED_COUNT:DRAFT_COUNT:CHANGES_REQUESTED_COUNT:PENDING_EMBEDDING_COUNT:PUBLISHED_COUNT'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15313927429949901)
,p_plug_name=>'Knowledge Base Overview'
,p_static_id=>'kb-overview-actions'
,p_title=>'Month-End Close Knowledge Base'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon"><span class="t-Icon fa fa-book" aria-hidden="true"></span></div>',
'    <div class="t-Alert-content">',
'      Manage curated month-end close knowledge items for App 128 (embedded locally with <strong>BGE_LARGE_EN_V15</strong>, 1024-dim FLOAT32).',
'      Edits create new versions and re-embed immediately in <strong>CANDIDATE</strong> scope; live <strong>PUBLISHED</strong> retrieval only updates when you publish from Page 98.',
'    </div>',
'  </div>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15314076276949876)
,p_plug_name=>'Knowledge Base Summary'
,p_static_id=>'kb-summary-cards'
,p_title=>'Knowledge Base Summary'
,p_region_template_options=>'#DEFAULT#'
,p_plug_template=>4504868307683981366
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_total           number := 0;',
'  l_active          number := 0;',
'  l_out_of_scope    number := 0;',
'  l_not_applicable  number := 0;',
'  l_planned         number := 0;',
'  l_retired         number := 0;',
'  l_draft           number := 0;',
'  l_in_review       number := 0;',
'  l_approved        number := 0;',
'  l_changes_req     number := 0;',
'  l_rejected        number := 0;',
'  l_embedded        number := 0;',
'  l_pending         number := 0;',
'  l_published       number := 0;',
'  l_pub_at          timestamp with time zone;',
'  l_pub_by          varchar2(255);',
'  l_pub_items       number;',
'  l_batch_id        number;',
'  l_batch_at        timestamp with time zone;',
'  l_req_passed      number := 0;',
'  l_req_total       number := 0;',
'  l_html            clob;',
'begin',
'  select count(*),',
'         nvl(sum(case when r.item_status=''ACTIVE'' then 1 else 0 end),0),',
'         nvl(sum(case when r.item_status=''OUT_OF_SCOPE'' then 1 else 0 end),0),',
'         nvl(sum(case when r.item_status=''NOT_APPLICABLE'' then 1 else 0 end),0),',
'         nvl(sum(case when r.item_status=''PLANNED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.item_status=''RETIRED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.review_status=''DRAFT'' then 1 else 0 end),0),',
'         nvl(sum(case when r.review_status=''IN_REVIEW'' then 1 else 0 end),0),',
'         nvl(sum(case when r.review_status=''APPROVED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.review_status=''CHANGES_REQUESTED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.review_status=''REJECTED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.embedding_status=''EMBEDDED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.embedding_status=''PENDING'' then 1 else 0 end),0),',
'         nvl(sum(case when r.is_published=''Y'' then 1 else 0 end),0)',
'    into l_total,l_active,l_out_of_scope,l_not_applicable,l_planned,l_retired,',
'         l_draft,l_in_review,l_approved,l_changes_req,l_rejected,',
'         l_embedded,l_pending,l_published',
'    from xxme_kb_review_v r;',
'',
'  begin',
'    select pl.published_at,pl.published_by,pl.items_published',
'      into l_pub_at,l_pub_by,l_pub_items',
'      from xxme_kb_publish_log pl',
'     order by pl.published_at desc,pl.publish_id desc',
'     fetch first 1 row only;',
'  exception',
'    when no_data_found then',
'      l_pub_at := null;',
'  end;',
'',
'  begin',
'    select max(tr.run_batch_id)',
'      into l_batch_id',
'      from xxme_kb_test_run tr',
'     where tr.scope=''CANDIDATE'';',
'',
'    if l_batch_id is not null then',
'      select max(tr.run_at),',
'             nvl(sum(case when kt.is_required=''Y'' and tr.passed=''Y'' then 1 else 0 end),0),',
'             nvl(sum(case when kt.is_required=''Y'' then 1 else 0 end),0)',
'        into l_batch_at,l_req_passed,l_req_total',
'        from xxme_kb_test_run tr',
'        join xxme_kb_test kt',
'          on kt.test_id=tr.test_id',
'       where tr.run_batch_id=l_batch_id;',
'    end if;',
'  exception',
'    when no_data_found then',
'      l_batch_id := null;',
'  end;',
'',
'  l_html := ''<div class="kb-kpis">'';',
'',
'  -- Card 1: Current Items & Item Statuses',
'  l_html := l_html',
'    || ''<div class="kb-kpi">''',
'    || ''<div class="kb-kpi-label">Current Knowledge Items</div>''',
'    || ''<div class="kb-kpi-value">'' || to_char(l_total) || ''</div>''',
'    || ''<div class="kb-kpi-sub">''',
'    || ''<span class="kb-badge kb-badge--ok">ACTIVE '' || to_char(l_active) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--muted">OUT_OF_SCOPE '' || to_char(l_out_of_scope) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--muted">N/A '' || to_char(l_not_applicable) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--muted">PLANNED '' || to_char(l_planned) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--muted">RETIRED '' || to_char(l_retired) || ''</span>''',
'    || ''</div></div>'';',
'',
'  -- Card 2: Review Status',
'  l_html := l_html',
'    || ''<div class="kb-kpi">''',
'    || ''<div class="kb-kpi-label">Review Workflow</div>''',
'    || ''<div class="kb-kpi-value">'' || to_char(l_approved) || '' Approved</div>''',
'    || ''<div class="kb-kpi-sub">''',
'    || ''<span class="kb-badge kb-badge--muted">DRAFT '' || to_char(l_draft) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--warn">IN_REVIEW '' || to_char(l_in_review) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--warn">CHANGES_REQ '' || to_char(l_changes_req) || ''</span>''',
'    || ''<span class="kb-badge kb-badge--bad">REJECTED '' || to_char(l_rejected) || ''</span>''',
'    || ''</div></div>'';',
'',
'  -- Card 3: Embeddings & Published',
'  l_html := l_html',
'    || ''<div class="kb-kpi">''',
'    || ''<div class="kb-kpi-label">Embeddings &amp; Live Publish</div>''',
'    || ''<div class="kb-kpi-value">'' || to_char(l_embedded) || '' Embedded</div>''',
'    || ''<div class="kb-kpi-sub">''',
'    || ''<span class="kb-badge '' || case when l_pending=0 then ''kb-badge--ok'' else ''kb-badge--warn'' end || ''">PENDING '' || to_char(l_pending) || ''</span>''',
'    || ''<span class="kb-badge '' || case when l_published>0 then ''kb-badge--ok'' else ''kb-badge--muted'' end || ''">PUBLISHED '' || to_char(l_published) || ''</span>''',
'    || ''<br>Last publish: ''',
'    || case',
'         when l_pub_at is null then ''<strong>Never published</strong>''',
'         else apex_escape.html(to_char(l_pub_at,''YYYY-MM-DD HH24:MI'') || '' by '' || l_pub_by || '' ('' || l_pub_items || '' items)'')',
'       end',
'    || ''</div></div>'';',
'',
'  -- Card 4: Last Test Batch',
'  l_html := l_html',
'    || ''<div class="kb-kpi">''',
'    || ''<div class="kb-kpi-label">Last Candidate Test Batch</div>''',
'    || ''<div class="kb-kpi-value">''',
'    || case',
'         when l_batch_id is null then ''Not Run''',
'         else to_char(l_req_passed) || '' / '' || to_char(l_req_total)',
'       end',
'    || ''</div>''',
'    || ''<div class="kb-kpi-sub">''',
'    || case',
'         when l_batch_id is null then ''Run the saved retrieval suite on Page 98.''',
'         else ''<span class="kb-badge ''',
'              || case when l_req_total>0 and l_req_passed=l_req_total then ''kb-badge--ok'' else ''kb-badge--warn'' end',
'              || ''">Batch #'' || to_char(l_batch_id) || '' (''',
'              || case when l_req_total>0 then to_char(round(100*l_req_passed/l_req_total,1),''FM990.0'') || ''%'' else ''0%'' end',
'              || '')</span><br>''',
'              || apex_escape.html(to_char(l_batch_at,''YYYY-MM-DD HH24:MI''))',
'       end',
'    || ''</div></div>'';',
'',
'  l_html := l_html || ''</div>'';',
'  return l_html;',
'end;'))
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15315300832949867)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15313927429949901)
,p_button_name=>'EMBED_PENDING'
,p_static_id=>'btn-embed-pending'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Embed Pending'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-bolt'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15315640091949866)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(15313927429949901)
,p_button_name=>'OPEN_HISTORY'
,p_static_id=>'btn-open-history'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'History'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:99:&SESSION.::&DEBUG.:99,RP'
,p_icon_css_classes=>'fa-history'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15315440163949867)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15313927429949901)
,p_button_name=>'OPEN_WORKSPACE'
,p_static_id=>'btn-open-workspace'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Open Workspace'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.:97,RP'
,p_icon_css_classes=>'fa-edit'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15315516763949866)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(15313927429949901)
,p_button_name=>'TEST_PUBLISH'
,p_static_id=>'btn-test-publish'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Test and Publish'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:98:&SESSION.::&DEBUG.:98,RP'
,p_icon_css_classes=>'fa-flask'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15315738290949866)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Embed Pending Knowledge Items'
,p_static_id=>'embed-pending-items'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_embedded number := 0;',
'begin',
'  xxme_kb_pkg.embed_pending(',
'    p_max_items => null,',
'    p_embedded  => l_embedded',
'  );',
'  apex_application.g_print_success_message := ''Embedded '' || l_embedded || '' pending item(s).'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15315300832949867)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9601001
);
end;
/
prompt --application/pages/delete_00097
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>97);
end;
/
prompt --application/pages/page_00097
begin
wwv_flow_imp_page.create_page(
 p_id=>97
,p_name=>'Knowledge Workspace'
,p_alias=>'KNOWLEDGE-WORKSPACE'
,p_step_title=>'Knowledge Workspace'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_javascript_code_onload=>wwv_flow_string.join(wwv_flow_t_varchar2(
'(function() {',
'  var ta = document.getElementById("P97_CONTENT");',
'  var box = document.getElementById("kb97-char-warn");',
'  if (!ta || !box) { return; }',
'  function updateCounter() {',
'    var len = ta.value ? ta.value.length : 0;',
'    var tok = Math.ceil(len / 4);',
'    box.className = "kb97-char-note";',
'    if (len > 4000) {',
'      box.className += " kb97-char-note--err";',
unistr('      box.textContent = "Characters: " + len + " / 4,000 (~" + tok + " tokens) \2014 Exceeds the 4,000-character hard limit.";'),
'    } else if (len > 1600) {',
'      box.className += " kb97-char-note--warn";',
unistr('      box.textContent = "Characters: " + len + " / 4,000 (~" + tok + " tokens) \2014 Warning: above 1,600 characters (~400 tokens), BGE embeddings may truncate trailing text.";'),
'    } else {',
'      box.textContent = "Characters: " + len + " / 4,000 (~" + tok + " tokens; recommended <= 1,600 chars).";',
'    }',
'  }',
'  ta.addEventListener("input", updateCounter);',
'  updateCounter();',
'})();'))
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.kb97-char-note {',
'    margin-top: 6px;',
'    padding: 6px 10px;',
'    border-radius: 4px;',
'    font-size: 12px;',
'    background: #f4f6f8;',
'    color: #4a5568;',
'}',
'.kb97-char-note--warn {',
'    background: #fff1d6;',
'    color: #704500;',
'    border-left: 3px solid #d97706;',
'    font-weight: 600;',
'}',
'.kb97-char-note--err {',
'    background: #fde5e7;',
'    color: #9d1521;',
'    border-left: 3px solid #dc2626;',
'    font-weight: 600;',
'}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15316036929944994)
,p_plug_name=>'Edit or Create Knowledge Item'
,p_static_id=>'kb-item-editor'
,p_title=>'Edit / Create Knowledge Item'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>':P97_MODE in (''EDIT'',''NEW'')'
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15316244856944994)
,p_plug_name=>'Knowledge Items'
,p_static_id=>'kb-item-list'
,p_title=>'Knowledge Items'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select r.item_id,',
'       r.item_key,',
'       r.title,',
'       r.module,',
'       r.knowledge_type,',
'       r.source,',
'       r.item_status,',
'       r.review_status,',
'       r.version_no,',
'       r.embedding_status,',
'       r.is_published,',
'       r.excel_ids,',
'       r.conflict_ids,',
'       r.char_count,',
'       r.created_by,',
'       r.created_at,',
'       ''Edit'' as edit_link,',
'       apex_page.get_url(',
'         p_page   => 97,',
'         p_items  => ''P97_EDIT_ITEM_ID,P97_MODE'',',
'         p_values => r.item_id || '',EDIT''',
'       ) as edit_url',
'from xxme_kb_review_v r',
'where',
'(:P97_FLT_MODULE is null or r.module=:P97_FLT_MODULE) and',
'(:P97_FLT_TYPE is null or r.knowledge_type=:P97_FLT_TYPE) and',
'(:P97_FLT_SOURCE is null or r.source=:P97_FLT_SOURCE) and',
'(:P97_FLT_ITEM_STATUS is null or r.item_status=:P97_FLT_ITEM_STATUS) and',
'(:P97_FLT_REVIEW_STATUS is null or r.review_status=:P97_FLT_REVIEW_STATUS) and',
'(:P97_FLT_EMBED_STATUS is null or r.embedding_status=:P97_FLT_EMBED_STATUS)',
'order by r.module,r.item_key'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P97_FLT_MODULE,P97_FLT_TYPE,P97_FLT_SOURCE,P97_FLT_ITEM_STATUS,P97_FLT_REVIEW_STATUS,P97_FLT_EMBED_STATUS'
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
,p_prn_page_header_alignment=>'CENTER'
,p_prn_page_footer_alignment=>'CENTER'
,p_ai_enabled=>false
);
wwv_flow_imp_page.create_worksheet(
 p_id=>wwv_flow_imp.id(15316322000944993)
,p_no_data_found_message=>'No knowledge items match the selected filters.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>false
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'Y'
,p_internal_uid=>15316322000944993
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317762617944992)
,p_db_column_name=>'CHAR_COUNT'
,p_display_order=>130
,p_column_identifier=>'N'
,p_column_label=>'Chars'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317694227944992)
,p_db_column_name=>'CONFLICT_IDS'
,p_display_order=>120
,p_column_identifier=>'M'
,p_column_label=>'Conflict IDs'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317954980944992)
,p_db_column_name=>'CREATED_AT'
,p_display_order=>150
,p_column_identifier=>'P'
,p_column_label=>'Created At'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'Y'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317856658944992)
,p_db_column_name=>'CREATED_BY'
,p_display_order=>140
,p_column_identifier=>'O'
,p_column_label=>'Created By'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15316425615944993)
,p_db_column_name=>'EDIT_LINK'
,p_display_order=>5
,p_column_identifier=>'A'
,p_column_label=>'Action'
,p_column_link=>'#EDIT_URL#'
,p_column_linktext=>'Edit'
,p_column_link_attr=>'class="t-Button t-Button--small t-Button--link"'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15318101451944992)
,p_db_column_name=>'EDIT_URL'
,p_display_order=>170
,p_column_identifier=>'R'
,p_column_label=>'Edit URL'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317320655944993)
,p_db_column_name=>'EMBEDDING_STATUS'
,p_display_order=>90
,p_column_identifier=>'J'
,p_column_label=>'Embedding'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317559573944993)
,p_db_column_name=>'EXCEL_IDS'
,p_display_order=>110
,p_column_identifier=>'L'
,p_column_label=>'Excel IDs'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317442790944993)
,p_db_column_name=>'IS_PUBLISHED'
,p_display_order=>100
,p_column_identifier=>'K'
,p_column_label=>'Pub'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15318010250944992)
,p_db_column_name=>'ITEM_ID'
,p_display_order=>160
,p_column_identifier=>'Q'
,p_column_label=>'Item ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15316516668944993)
,p_db_column_name=>'ITEM_KEY'
,p_display_order=>10
,p_column_identifier=>'B'
,p_column_label=>'Item Key'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'Y'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317088657944993)
,p_db_column_name=>'ITEM_STATUS'
,p_display_order=>60
,p_column_identifier=>'G'
,p_column_label=>'Item Status'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15316846531944993)
,p_db_column_name=>'KNOWLEDGE_TYPE'
,p_display_order=>40
,p_column_identifier=>'E'
,p_column_label=>'Type'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15316738591944993)
,p_db_column_name=>'MODULE'
,p_display_order=>30
,p_column_identifier=>'D'
,p_column_label=>'Module'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317174256944993)
,p_db_column_name=>'REVIEW_STATUS'
,p_display_order=>70
,p_column_identifier=>'H'
,p_column_label=>'Review Status'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15316940103944993)
,p_db_column_name=>'SOURCE'
,p_display_order=>50
,p_column_identifier=>'F'
,p_column_label=>'Source'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15316610989944993)
,p_db_column_name=>'TITLE'
,p_display_order=>20
,p_column_identifier=>'C'
,p_column_label=>'Title'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15317274106944993)
,p_db_column_name=>'VERSION_NO'
,p_display_order=>80
,p_column_identifier=>'I'
,p_column_label=>'Ver'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(15318227491944992)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_report_columns=>'EDIT_LINK:ITEM_KEY:TITLE:MODULE:KNOWLEDGE_TYPE:SOURCE:ITEM_STATUS:REVIEW_STATUS:VERSION_NO:EMBEDDING_STATUS:IS_PUBLISHED:EXCEL_IDS:CONFLICT_IDS:CHAR_COUNT:CREATED_BY:CREATED_AT'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15316155770944994)
,p_plug_name=>'Review Status'
,p_static_id=>'kb-item-review'
,p_title=>'Review Status'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>25
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_display_condition_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_plug_display_when_condition=>'P97_MODE'
,p_plug_display_when_cond2=>'EDIT'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15315920408944995)
,p_plug_name=>'Filter Knowledge Items'
,p_static_id=>'kb-workspace-filters'
,p_title=>'Filter Knowledge Items'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15320851341944982)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_button_name=>'BACK_OVERVIEW'
,p_static_id=>'btn-back-overview'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Overview'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:96:&SESSION.::&DEBUG.:96'
,p_icon_css_classes=>'fa-arrow-left'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321590468944981)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_button_name=>'CANCEL_EDIT'
,p_static_id=>'btn-cancel-edit'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Cancel'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.::P97_MODE:LIST'
,p_icon_css_classes=>'fa-times'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321203210944982)
,p_button_sequence=>15
,p_button_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_button_name=>'CREATE_ITEM'
,p_static_id=>'btn-create-item'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Create Item'
,p_button_position=>'CREATE'
,p_button_condition=>'P97_MODE'
,p_button_condition2=>'NEW'
,p_button_condition_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_icon_css_classes=>'fa-plus'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321041259944982)
,p_button_sequence=>50
,p_button_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_button_name=>'GO_HISTORY'
,p_static_id=>'btn-go-history'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'History'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:99:&SESSION.::&DEBUG.:99'
,p_icon_css_classes=>'fa-history'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15320959456944982)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_button_name=>'GO_TEST_PUBLISH'
,p_static_id=>'btn-go-test'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Test & Publish'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:98:&SESSION.::&DEBUG.:98'
,p_icon_css_classes=>'fa-flask'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15320638050944982)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_button_name=>'NEW_ITEM'
,p_static_id=>'btn-new-item'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'New Item'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.::P97_MODE:NEW'
,p_icon_css_classes=>'fa-plus'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15320776141944982)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_button_name=>'RESET_FILTERS'
,p_static_id=>'btn-reset-filters'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Reset Filters'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.:97,RP'
,p_icon_css_classes=>'fa-undo'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321318077944981)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_button_name=>'RETIRE_ITEM'
,p_static_id=>'btn-retire-item'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--danger'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Retire'
,p_button_position=>'CREATE'
,p_confirm_message=>'Retire this knowledge item? A new RETIRED version will be created and removed from AI search.'
,p_confirm_style=>'danger'
,p_button_condition=>'P97_MODE'
,p_button_condition2=>'EDIT'
,p_button_condition_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_icon_css_classes=>'fa-archive'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321196038944982)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_button_name=>'SAVE_CHANGES'
,p_static_id=>'btn-save-changes'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Save Changes'
,p_button_position=>'CREATE'
,p_button_condition=>'P97_MODE'
,p_button_condition2=>'EDIT'
,p_button_condition_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_icon_css_classes=>'fa-save'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321676276944981)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15316155770944994)
,p_button_name=>'SET_REVIEW'
,p_static_id=>'btn-set-review'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Set Review'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-check-circle'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15321439501944981)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_button_name=>'VIEW_ITEM_HISTORY'
,p_static_id=>'btn-view-item-history'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_URL'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'View History'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'&P97_HISTORY_URL.'
,p_button_condition=>'P97_MODE'
,p_button_condition2=>'EDIT'
,p_button_condition_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_icon_css_classes=>'fa-history'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15320390299944983)
,p_name=>'P97_CHANGE_NOTE'
,p_item_sequence=>150
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Change Note (Required on Save / Create / Retire)'
,p_placeholder=>'Explain why this knowledge item is being created, updated, or retired'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>100
,p_cMaxlength=>1000
,p_colspan=>12
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319791043944985)
,p_name=>'P97_CONFLICT_IDS'
,p_item_sequence=>70
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Conflict IDs'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404523)
,p_name=>'P97_CONTENT'
,p_item_sequence=>140
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Knowledge Content'
,p_post_element_text=>'<div id="kb97-char-warn" class="kb97-char-note"></div>'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>100
,p_cMaxlength=>4000
,p_cHeight=>12
,p_colspan=>12
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'Y',
  'character_counter', 'Y',
  'resizable', 'Y',
  'trim_spaces', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318318959944989)
,p_name=>'P97_EDIT_ITEM_ID'
,p_item_sequence=>2
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319683639944985)
,p_name=>'P97_EXCEL_IDS'
,p_item_sequence=>60
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Excel IDs'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_colspan=>4
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319040059944986)
,p_name=>'P97_FLT_EMBED_STATUS'
,p_item_sequence=>60
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_prompt=>'Embedding Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:EMBEDDED;EMBEDDED,PENDING;PENDING,RETIRED;RETIRED'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Embedding Statuses -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'execute_validations', 'N',
  'page_action_on_selection', 'SUBMIT')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318824911944986)
,p_name=>'P97_FLT_ITEM_STATUS'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_prompt=>'Item Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:ACTIVE;ACTIVE,OUT_OF_SCOPE;OUT_OF_SCOPE,NOT_APPLICABLE;NOT_APPLICABLE,PLANNED;PLANNED,RETIRED;RETIRED'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Item Statuses -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'execute_validations', 'N',
  'page_action_on_selection', 'SUBMIT')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318511200944988)
,p_name=>'P97_FLT_MODULE'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_prompt=>'Module'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:AP;AP,AR;AR,AP_AR;AP_AR,INV;INV,FA;FA,PO;PO,CE;CE,GL;GL,REC;REC,CP;CP,ALL;ALL'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Modules -'
,p_cHeight=>1
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'execute_validations', 'N',
  'page_action_on_selection', 'SUBMIT')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318997752944986)
,p_name=>'P97_FLT_REVIEW_STATUS'
,p_item_sequence=>50
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_prompt=>'Review Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:DRAFT;DRAFT,IN_REVIEW;IN_REVIEW,APPROVED;APPROVED,CHANGES_REQUESTED;CHANGES_REQUESTED,REJECTED;REJECTED'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Review Statuses -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'execute_validations', 'N',
  'page_action_on_selection', 'SUBMIT')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318737352944986)
,p_name=>'P97_FLT_SOURCE'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_prompt=>'Source'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'select distinct source d, source r from xxme_kb_review_v order by source'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Sources -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'execute_validations', 'N',
  'page_action_on_selection', 'SUBMIT')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318649583944987)
,p_name=>'P97_FLT_TYPE'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_prompt=>'Type'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:CLOSE_EVENT;CLOSE_EVENT,CLOSE_STEP;CLOSE_STEP,MODULE_GATE;MODULE_GATE,POLICY;POLICY,SCOPE_POLICY;SCOPE_POLICY,DECISION_POLICY;DECISION_POLICY,CLASSIFICATION;CLASSIFICATION,MEASUREMENT;MEASUREMENT,RESPONSE_POLICY;RESPONSE_POLICY,TERMINOLOGY;TE'
||'RMINOLOGY,BUSINESS_RULE;BUSINESS_RULE,TOOL_DESCRIPTION;TOOL_DESCRIPTION,COVERAGE_STATUS;COVERAGE_STATUS'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Types -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'execute_validations', 'N',
  'page_action_on_selection', 'SUBMIT')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15318451269944988)
,p_name=>'P97_HISTORY_URL'
,p_item_sequence=>3
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319166215944986)
,p_name=>'P97_ITEM_KEY'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Item Key'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_colspan=>3
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15320241163944984)
,p_name=>'P97_ITEM_STATUS'
,p_item_sequence=>130
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_item_default=>'ACTIVE'
,p_prompt=>'Item Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Active;ACTIVE,Out of Scope;OUT_OF_SCOPE,Not Applicable;NOT_APPLICABLE,Planned;PLANNED'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'YES'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404500)
,p_name=>'P97_MODE'
,p_item_sequence=>1
,p_item_plug_id=>wwv_flow_imp.id(15315920408944995)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319293621944986)
,p_name=>'P97_MODULE_DSP'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Module'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319956907944985)
,p_name=>'P97_NEW_ITEM_KEY'
,p_item_sequence=>90
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'New Item Key (Must start with USER:)'
,p_placeholder=>'USER:MY_RULE_KEY'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>50
,p_cMaxlength=>100
,p_colspan=>4
,p_display_when=>'P97_MODE'
,p_display_when2=>'NEW'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15320178826944984)
,p_name=>'P97_NEW_KNOWLEDGE_TYPE'
,p_item_sequence=>110
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Knowledge Type'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:CLOSE_EVENT;CLOSE_EVENT,CLOSE_STEP;CLOSE_STEP,MODULE_GATE;MODULE_GATE,POLICY;POLICY,SCOPE_POLICY;SCOPE_POLICY,DECISION_POLICY;DECISION_POLICY,CLASSIFICATION;CLASSIFICATION,MEASUREMENT;MEASUREMENT,RESPONSE_POLICY;RESPONSE_POLICY,TERMINOLOGY;TE'
||'RMINOLOGY,BUSINESS_RULE;BUSINESS_RULE,TOOL_DESCRIPTION;TOOL_DESCRIPTION,COVERAGE_STATUS;COVERAGE_STATUS'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- Select Type -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_display_when=>'P97_MODE'
,p_display_when2=>'NEW'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15320098047944984)
,p_name=>'P97_NEW_MODULE'
,p_item_sequence=>100
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Module'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:AP;AP,AR;AR,AP_AR;AP_AR,INV;INV,FA;FA,PO;PO,CE;CE,GL;GL,REC;REC,CP;CP,ALL;ALL'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- Select Module -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_display_when=>'P97_MODE'
,p_display_when2=>'NEW'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15320546695944982)
,p_name=>'P97_REVIEW_COMMENT'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15316155770944994)
,p_prompt=>'Review Comment'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>80
,p_cMaxlength=>1000
,p_begin_on_new_line=>'N'
,p_colspan=>8
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319874033944985)
,p_name=>'P97_REVIEW_FLAG'
,p_item_sequence=>80
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Review Flag'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15320492515944982)
,p_name=>'P97_REVIEW_STATUS'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15316155770944994)
,p_prompt=>'Review Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Draft;DRAFT,In Review;IN_REVIEW,Approved;APPROVED,Changes Requested;CHANGES_REQUESTED,Rejected;REJECTED'
,p_cHeight=>1
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319465353944985)
,p_name=>'P97_SOURCE_DSP'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Source'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404522)
,p_name=>'P97_TITLE'
,p_item_sequence=>120
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Title'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>80
,p_cMaxlength=>400
,p_colspan=>8
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319301616944986)
,p_name=>'P97_TYPE_DSP'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Knowledge Type'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15319510035944985)
,p_name=>'P97_VERSION_NO'
,p_item_sequence=>50
,p_item_plug_id=>wwv_flow_imp.id(15316036929944994)
,p_prompt=>'Current Version'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_DISPLAY_ONLY'
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_display_when=>'P97_MODE'
,p_display_when2=>'EDIT'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'based_on', 'VALUE',
  'format', 'PLAIN',
  'send_on_page_submit', 'N',
  'show_line_breaks', 'N')).to_clob
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15322165531944967)
,p_validation_name=>'Change Note Required'
,p_static_id=>'val-change-note-req'
,p_validation_sequence=>50
,p_validation=>'P97_CHANGE_NOTE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Change note is required for save, create, or retire actions.'
,p_validation_condition=>':REQUEST in (''SAVE_CHANGES'',''CREATE_ITEM'',''RETIRE_ITEM'')'
,p_validation_condition2=>'PLSQL'
,p_validation_condition_type=>'EXPRESSION'
,p_associated_item=>wwv_flow_imp.id(15320390299944983)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15321946355944980)
,p_validation_name=>'Content Max Length 4000'
,p_static_id=>'val-content-len'
,p_validation_sequence=>30
,p_validation=>'length(:P97_CONTENT) <= 4000'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Knowledge content must be 4,000 characters or fewer.'
,p_validation_condition=>':REQUEST in (''SAVE_CHANGES'',''CREATE_ITEM'') and :P97_CONTENT is not null'
,p_validation_condition2=>'PLSQL'
,p_validation_condition_type=>'EXPRESSION'
,p_associated_item=>wwv_flow_imp.id(1048217221948404523)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15321896186944980)
,p_validation_name=>'Content Required'
,p_static_id=>'val-content-req'
,p_validation_sequence=>20
,p_validation=>'P97_CONTENT'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Knowledge content is required.'
,p_validation_condition=>':REQUEST in (''SAVE_CHANGES'',''CREATE_ITEM'')'
,p_validation_condition2=>'PLSQL'
,p_validation_condition_type=>'EXPRESSION'
,p_associated_item=>wwv_flow_imp.id(1048217221948404523)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15322018839944980)
,p_validation_name=>'Valid Item Status'
,p_static_id=>'val-item-status'
,p_validation_sequence=>40
,p_validation=>':P97_ITEM_STATUS in (''ACTIVE'',''OUT_OF_SCOPE'',''NOT_APPLICABLE'',''PLANNED'')'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Select a valid item status (ACTIVE, OUT_OF_SCOPE, NOT_APPLICABLE, or PLANNED).'
,p_validation_condition=>':REQUEST in (''SAVE_CHANGES'',''CREATE_ITEM'')'
,p_validation_condition2=>'PLSQL'
,p_validation_condition_type=>'EXPRESSION'
,p_associated_item=>wwv_flow_imp.id(15320241163944984)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15322253309944967)
,p_validation_name=>'New Item Key Must Start With USER Colon'
,p_static_id=>'val-new-key-prefix'
,p_validation_sequence=>60
,p_validation=>':P97_NEW_ITEM_KEY is not null and substr(trim(:P97_NEW_ITEM_KEY),1,5) = ''USER:'' and length(trim(:P97_NEW_ITEM_KEY)) > 5'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'New item key must start with USER: followed by a unique code (for example, USER:GL_ACCRUAL_NOTE).'
,p_when_button_pressed=>wwv_flow_imp.id(15321203210944982)
,p_associated_item=>wwv_flow_imp.id(15319956907944985)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15322331200944967)
,p_validation_name=>'Module Required on Create'
,p_static_id=>'val-new-module-req'
,p_validation_sequence=>70
,p_validation=>'P97_NEW_MODULE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Module is required.'
,p_when_button_pressed=>wwv_flow_imp.id(15321203210944982)
,p_associated_item=>wwv_flow_imp.id(15320098047944984)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15322485066944967)
,p_validation_name=>'Knowledge Type Required on Create'
,p_static_id=>'val-new-type-req'
,p_validation_sequence=>80
,p_validation=>'P97_NEW_KNOWLEDGE_TYPE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Knowledge type is required.'
,p_when_button_pressed=>wwv_flow_imp.id(15321203210944982)
,p_associated_item=>wwv_flow_imp.id(15320178826944984)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15322517900944967)
,p_validation_name=>'Review Status Required'
,p_static_id=>'val-review-status-req'
,p_validation_sequence=>90
,p_validation=>':P97_REVIEW_STATUS in (''DRAFT'',''IN_REVIEW'',''APPROVED'',''CHANGES_REQUESTED'',''REJECTED'')'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Select a valid review status.'
,p_when_button_pressed=>wwv_flow_imp.id(15321676276944981)
,p_associated_item=>wwv_flow_imp.id(15320492515944982)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15321704501944981)
,p_validation_name=>'Title Required'
,p_static_id=>'val-title-req'
,p_validation_sequence=>10
,p_validation=>'P97_TITLE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Title is required.'
,p_validation_condition=>':REQUEST in (''SAVE_CHANGES'',''CREATE_ITEM'')'
,p_validation_condition2=>'PLSQL'
,p_validation_condition_type=>'EXPRESSION'
,p_associated_item=>wwv_flow_imp.id(1048217221948404522)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15322832985944966)
,p_process_sequence=>20
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Create New Knowledge Item'
,p_static_id=>'create-new-item'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_key    varchar2(100) := trim(:P97_NEW_ITEM_KEY);',
'  l_new_id number;',
'begin',
'  xxme_kb_pkg.create_item(',
'    p_item_key       => l_key,',
'    p_title          => :P97_TITLE,',
'    p_module         => :P97_NEW_MODULE,',
'    p_knowledge_type => :P97_NEW_KNOWLEDGE_TYPE,',
'    p_item_status    => nvl(:P97_ITEM_STATUS,''ACTIVE''),',
'    p_content        => :P97_CONTENT,',
'    p_change_note    => :P97_CHANGE_NOTE',
'  );',
'',
'  select r.item_id',
'    into l_new_id',
'    from xxme_kb_review_v r',
'   where r.item_key=l_key;',
'',
'  :P97_MODE := ''EDIT'';',
'  :P97_EDIT_ITEM_ID := l_new_id;',
'  :P97_ITEM_KEY := l_key;',
'  :P97_CHANGE_NOTE := null;',
'  apex_application.g_print_success_message := ''Created '' || l_key || '' as version 1 and embedded.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15321203210944982)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9701003
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15322664253944967)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Load Selected Knowledge Item'
,p_static_id=>'load-selected-item'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_item_id  number;',
'  l_key      xxme_kb_item.item_key%type;',
'begin',
'  if apex_error.have_errors_occurred then',
'    return;',
'  end if;',
'',
'  if :P97_MODE=''LIST'' then',
'    :P97_EDIT_ITEM_ID := null;',
'    :P97_CHANGE_NOTE := null;',
'    return;',
'  end if;',
'',
'  if :P97_MODE=''NEW'' then',
'    :P97_EDIT_ITEM_ID := null;',
'    :P97_ITEM_KEY := null;',
'    :P97_NEW_ITEM_KEY := null;',
'    :P97_NEW_MODULE := null;',
'    :P97_NEW_KNOWLEDGE_TYPE := null;',
'    :P97_TITLE := null;',
'    :P97_CONTENT := null;',
'    :P97_ITEM_STATUS := ''ACTIVE'';',
'    :P97_CHANGE_NOTE := null;',
'    return;',
'  end if;',
'',
'  if :P97_MODE=''EDIT'' and :P97_EDIT_ITEM_ID is not null then',
'    l_item_id := to_number(:P97_EDIT_ITEM_ID default null on conversion error);',
'    if l_item_id is null then',
'      :P97_MODE := ''LIST'';',
'      return;',
'    end if;',
'',
'    begin',
'      select r.item_id,r.item_key,r.module,r.knowledge_type,r.source,',
'             r.version_no,r.excel_ids,r.conflict_ids,r.review_flag,',
'             r.title,r.content,r.item_status,r.review_status,r.review_comment',
'        into :P97_EDIT_ITEM_ID,:P97_ITEM_KEY,:P97_MODULE_DSP,:P97_TYPE_DSP,:P97_SOURCE_DSP,',
'             :P97_VERSION_NO,:P97_EXCEL_IDS,:P97_CONFLICT_IDS,:P97_REVIEW_FLAG,',
'             :P97_TITLE,:P97_CONTENT,:P97_ITEM_STATUS,:P97_REVIEW_STATUS,:P97_REVIEW_COMMENT',
'        from xxme_kb_review_v r',
'       where r.item_id=l_item_id;',
'    exception',
'      when no_data_found then',
'        select i.item_key',
'          into l_key',
'          from xxme_kb_item i',
'         where i.item_id=l_item_id;',
'',
'        select r.item_id,r.item_key,r.module,r.knowledge_type,r.source,',
'               r.version_no,r.excel_ids,r.conflict_ids,r.review_flag,',
'               r.title,r.content,r.item_status,r.review_status,r.review_comment',
'          into :P97_EDIT_ITEM_ID,:P97_ITEM_KEY,:P97_MODULE_DSP,:P97_TYPE_DSP,:P97_SOURCE_DSP,',
'               :P97_VERSION_NO,:P97_EXCEL_IDS,:P97_CONFLICT_IDS,:P97_REVIEW_FLAG,',
'               :P97_TITLE,:P97_CONTENT,:P97_ITEM_STATUS,:P97_REVIEW_STATUS,:P97_REVIEW_COMMENT',
'          from xxme_kb_review_v r',
'         where r.item_key=l_key;',
'    end;',
'',
'    :P97_CHANGE_NOTE := null;',
'    :P97_HISTORY_URL := apex_page.get_url(',
'      p_page   => 99,',
'      p_items  => ''P99_ITEM_KEY'',',
'      p_values => :P97_ITEM_KEY',
'    );',
'  end if;',
'exception',
'  when no_data_found then',
'    :P97_MODE := ''LIST'';',
'    :P97_EDIT_ITEM_ID := null;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>9701001
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15323000726944966)
,p_process_sequence=>40
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Retire Knowledge Item'
,p_static_id=>'retire-selected-item'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_new_id  number;',
'  l_new_ver number;',
'begin',
'  xxme_kb_pkg.retire_item(',
'    p_item_key    => :P97_ITEM_KEY,',
'    p_change_note => :P97_CHANGE_NOTE',
'  );',
'',
'  select r.item_id,r.version_no',
'    into l_new_id,l_new_ver',
'    from xxme_kb_review_v r',
'   where r.item_key=:P97_ITEM_KEY;',
'',
'  :P97_EDIT_ITEM_ID := l_new_id;',
'  :P97_VERSION_NO := l_new_ver;',
'  :P97_CHANGE_NOTE := null;',
'  apex_application.g_print_success_message := ''Retired '' || :P97_ITEM_KEY || '' as version '' || l_new_ver || '' and removed from search.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15321318077944981)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9701005
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15322701349944966)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Save Item Changes'
,p_static_id=>'save-item-changes'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_new_id  number;',
'  l_new_ver number;',
'begin',
'  xxme_kb_pkg.update_item(',
'    p_item_key    => :P97_ITEM_KEY,',
'    p_title       => :P97_TITLE,',
'    p_content     => :P97_CONTENT,',
'    p_item_status => :P97_ITEM_STATUS,',
'    p_change_note => :P97_CHANGE_NOTE',
'  );',
'',
'  select r.item_id,r.version_no',
'    into l_new_id,l_new_ver',
'    from xxme_kb_review_v r',
'   where r.item_key=:P97_ITEM_KEY;',
'',
'  :P97_EDIT_ITEM_ID := l_new_id;',
'  :P97_VERSION_NO := l_new_ver;',
'  :P97_CHANGE_NOTE := null;',
'  apex_application.g_print_success_message := ''Saved as version '' || l_new_ver || '' and re-embedded.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15321196038944982)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9701002
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15322985545944966)
,p_process_sequence=>30
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Set Review Status'
,p_static_id=>'set-item-review'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  xxme_kb_pkg.set_review(',
'    p_item_key      => :P97_ITEM_KEY,',
'    p_review_status => :P97_REVIEW_STATUS,',
'    p_comment       => :P97_REVIEW_COMMENT',
'  );',
'  apex_application.g_print_success_message := ''Review status updated to '' || :P97_REVIEW_STATUS || ''.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15321676276944981)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9701004
);
end;
/
prompt --application/pages/delete_00098
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>98);
end;
/
prompt --application/pages/page_00098
begin
wwv_flow_imp_page.create_page(
 p_id=>98
,p_name=>'Knowledge Test and Publish'
,p_alias=>'KNOWLEDGE-TEST-PUBLISH'
,p_step_title=>'Knowledge Test and Publish'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.kb98-pub-box {',
'    display: grid;',
'    grid-template-columns: repeat(3, minmax(0, 1fr));',
'    gap: 12px;',
'    margin-bottom: 8px;',
'}',
'.kb98-pub-card {',
'    border: 1px solid var(--ut-component-border-color, #d9dce1);',
'    border-radius: 6px;',
'    padding: 12px 14px;',
'    background: var(--ut-component-background-color, #fff);',
'}',
'.kb98-pub-label {',
'    font-size: 11px;',
'    text-transform: uppercase;',
'    letter-spacing: 0.04em;',
'    opacity: 0.75;',
'}',
'.kb98-pub-val {',
'    font-size: 18px;',
'    font-weight: 700;',
'    margin-top: 4px;',
'}',
'.kb98-pub-sub {',
'    font-size: 12px;',
'    opacity: 0.85;',
'    margin-top: 4px;',
'}',
'.kb98-pill {',
'    display: inline-block;',
'    padding: 2px 8px;',
'    border-radius: 999px;',
'    font-size: 11px;',
'    font-weight: 600;',
'}',
'.kb98-pill--ok { background: #e6f4eb; color: #185c37; }',
'.kb98-pill--warn { background: #fff1d6; color: #704500; }',
'.kb98-pill--bad { background: #fde5e7; color: #9d1521; }',
'@media (max-width: 900px) {',
'    .kb98-pub-box { grid-template-columns: 1fr; }',
'}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15327566751942443)
,p_plug_name=>'Publish Controls'
,p_static_id=>'kb-publish-controls'
,p_title=>'Publish Actions'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>55
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_required_role=>wwv_flow_imp.id(18558063129193156)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15327494611942443)
,p_plug_name=>'Publish Gate Status'
,p_static_id=>'kb-publish-status'
,p_title=>'Publish Candidate Knowledge'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>50
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_batch_id    number;',
'  l_batch_at    timestamp with time zone;',
'  l_req_passed  number := 0;',
'  l_req_total   number := 0;',
'  l_approved    number := 0;',
'  l_draft_elig  number := 0;',
'  l_pub_chunks  number := 0;',
'  l_html        clob;',
'begin',
'  select nvl(sum(case when r.review_status=''APPROVED'' and r.item_status<>''RETIRED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.review_status in (''DRAFT'',''IN_REVIEW'',''CHANGES_REQUESTED'') and r.item_status<>''RETIRED'' then 1 else 0 end),0),',
'         nvl(sum(case when r.is_published=''Y'' then 1 else 0 end),0)',
'    into l_approved,l_draft_elig,l_pub_chunks',
'    from xxme_kb_review_v r;',
'',
'  select max(tr.run_batch_id)',
'    into l_batch_id',
'    from xxme_kb_test_run tr',
'   where tr.scope=''CANDIDATE'';',
'',
'  if l_batch_id is not null then',
'    select max(tr.run_at),',
'           nvl(sum(case when kt.is_required=''Y'' and tr.passed=''Y'' then 1 else 0 end),0),',
'           nvl(sum(case when kt.is_required=''Y'' then 1 else 0 end),0)',
'      into l_batch_at,l_req_passed,l_req_total',
'      from xxme_kb_test_run tr',
'      join xxme_kb_test kt',
'        on kt.test_id=tr.test_id',
'     where tr.run_batch_id=l_batch_id;',
'  end if;',
'',
'  l_html := ''<div class="kb98-pub-box">'';',
'',
'  l_html := l_html',
'    || ''<div class="kb98-pub-card">''',
'    || ''<div class="kb98-pub-label">Latest Candidate Test Gate</div>''',
'    || ''<div class="kb98-pub-val">''',
'    || case',
'         when l_batch_id is null then ''<span class="kb98-pill kb98-pill--bad">NO RUN</span>''',
'         when l_req_total>0 and l_req_passed=l_req_total then ''<span class="kb98-pill kb98-pill--ok">READY ('' || l_req_passed || ''/'' || l_req_total || '')</span>''',
'         else ''<span class="kb98-pill kb98-pill--bad">BLOCKED ('' || l_req_passed || ''/'' || l_req_total || '')</span>''',
'       end',
'    || ''</div>''',
'    || ''<div class="kb98-pub-sub">''',
'    || case',
'         when l_batch_id is null then ''Run all tests before publishing; Publish will refuse with -20901.''',
'         when l_req_total>0 and l_req_passed=l_req_total then apex_escape.html(''Batch #'' || l_batch_id || '' on '' || to_char(l_batch_at,''YYYY-MM-DD HH24:MI''))',
'         else apex_escape.html(''Batch #'' || l_batch_id || '' has failing required test(s). Publish will refuse (-20901) until all required tests pass.'')',
'       end',
'    || ''</div></div>'';',
'',
'  l_html := l_html',
'    || ''<div class="kb98-pub-card">''',
'    || ''<div class="kb98-pub-label">Eligible Candidate Items</div>''',
'    || ''<div class="kb98-pub-val">'' || to_char(l_approved) || '' Approved</div>''',
'    || ''<div class="kb98-pub-sub">Additional draft / in-review / changes-requested items if Include Draft is enabled: <strong>''',
'    || to_char(l_draft_elig) || ''</strong></div></div>'';',
'',
'  l_html := l_html',
'    || ''<div class="kb98-pub-card">''',
'    || ''<div class="kb98-pub-label">Currently Live (PUBLISHED)</div>''',
'    || ''<div class="kb98-pub-val">'' || to_char(l_pub_chunks) || '' Items</div>''',
'    || ''<div class="kb98-pub-sub">Only published chunks are visible in PUBLISHED search scope.</div></div>'';',
'',
'  l_html := l_html || ''</div>'';',
'  return l_html;',
'end;'))
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
,p_plug_required_role=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15324465137942445)
,p_plug_name=>'Saved Retrieval Tests'
,p_static_id=>'kb-saved-tests'
,p_title=>'Saved Retrieval Tests'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select t.test_id,',
'       t.test_code,',
'       t.test_type,',
'       t.module,',
'       t.question,',
'       t.expected_item_keys,',
'       t.forbidden_item_keys,',
'       t.top_k,',
'       t.is_required,',
'       t.enabled_flag,',
'       t.last_result,',
'       t.last_run_at,',
'       t.run_count,',
'       ''Edit'' as edit_link,',
'       ''Runs'' as runs_link,',
'       apex_page.get_url(',
'         p_page   => 98,',
'         p_items  => ''P98_EDIT_TEST_ID,P98_TEST_MODE'',',
'         p_values => t.test_id || '',EDIT''',
'       ) as edit_url,',
'       apex_page.get_url(',
'         p_page   => 98,',
'         p_items  => ''P98_HIST_TEST_ID'',',
'         p_values => t.test_id',
'       ) as hist_url',
'from xxme_kb_test_last_v t',
'order by t.test_code'))
,p_plug_source_type=>'NATIVE_IR'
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
,p_prn_page_header_alignment=>'CENTER'
,p_prn_page_footer_alignment=>'CENTER'
,p_ai_enabled=>false
);
wwv_flow_imp_page.create_worksheet(
 p_id=>wwv_flow_imp.id(15324511607942445)
,p_no_data_found_message=>'No saved tests defined yet.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>false
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'Y'
,p_internal_uid=>15324511607942445
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15324634844942445)
,p_db_column_name=>'EDIT_LINK'
,p_display_order=>5
,p_column_identifier=>'A'
,p_column_label=>'Edit'
,p_column_link=>'#EDIT_URL#'
,p_column_linktext=>'Edit'
,p_column_link_attr=>'class="t-Button t-Button--small t-Button--link"'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15326192469942444)
,p_db_column_name=>'EDIT_URL'
,p_display_order=>140
,p_column_identifier=>'P'
,p_column_label=>'Edit URL'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325642324942444)
,p_db_column_name=>'ENABLED_FLAG'
,p_display_order=>90
,p_column_identifier=>'K'
,p_column_label=>'Enabled'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325267717942444)
,p_db_column_name=>'EXPECTED_ITEM_KEYS'
,p_display_order=>50
,p_column_identifier=>'G'
,p_column_label=>'Expected Keys'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325304323942444)
,p_db_column_name=>'FORBIDDEN_ITEM_KEYS'
,p_display_order=>60
,p_column_identifier=>'H'
,p_column_label=>'Forbidden Keys'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15326237187942444)
,p_db_column_name=>'HIST_URL'
,p_display_order=>150
,p_column_identifier=>'Q'
,p_column_label=>'History URL'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325557944942444)
,p_db_column_name=>'IS_REQUIRED'
,p_display_order=>80
,p_column_identifier=>'J'
,p_column_label=>'Req'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325758489942444)
,p_db_column_name=>'LAST_RESULT'
,p_display_order=>100
,p_column_identifier=>'L'
,p_column_label=>'Last Result'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325852957942444)
,p_db_column_name=>'LAST_RUN_AT'
,p_display_order=>110
,p_column_identifier=>'M'
,p_column_label=>'Last Run'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'Y'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325019448942444)
,p_db_column_name=>'MODULE'
,p_display_order=>30
,p_column_identifier=>'E'
,p_column_label=>'Module'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325153980942444)
,p_db_column_name=>'QUESTION'
,p_display_order=>40
,p_column_identifier=>'F'
,p_column_label=>'Question'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15324792416942444)
,p_db_column_name=>'RUNS_LINK'
,p_display_order=>8
,p_column_identifier=>'B'
,p_column_label=>'History'
,p_column_link=>'#HIST_URL#'
,p_column_linktext=>'Runs (#RUN_COUNT#)'
,p_column_link_attr=>'class="t-Button t-Button--small t-Button--link"'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325956502942444)
,p_db_column_name=>'RUN_COUNT'
,p_display_order=>120
,p_column_identifier=>'N'
,p_column_label=>'Run Count'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15324833486942444)
,p_db_column_name=>'TEST_CODE'
,p_display_order=>10
,p_column_identifier=>'C'
,p_column_label=>'Code'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'Y'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15326000020942444)
,p_db_column_name=>'TEST_ID'
,p_display_order=>130
,p_column_identifier=>'O'
,p_column_label=>'Test ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15324958177942444)
,p_db_column_name=>'TEST_TYPE'
,p_display_order=>20
,p_column_identifier=>'D'
,p_column_label=>'Type'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15325497633942444)
,p_db_column_name=>'TOP_K'
,p_display_order=>70
,p_column_identifier=>'I'
,p_column_label=>'Top K'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(15326363961942444)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_report_columns=>'EDIT_LINK:RUNS_LINK:TEST_CODE:TEST_TYPE:MODULE:QUESTION:EXPECTED_ITEM_KEYS:IS_REQUIRED:ENABLED_FLAG:LAST_RESULT:LAST_RUN_AT'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(15323321370942448)
,p_name=>'Search Results'
,p_static_id=>'kb-search-results'
,p_title=>'Retrieval Search Results'
,p_template=>4075786578761660127
,p_display_sequence=>20
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select s.rank_no,',
'       s.item_key,',
'       s.title,',
'       s.module,',
'       to_char(round(s.distance,4),''FM90.0000'') as distance_fmt,',
'       s.item_status,',
'       s.review_status,',
'       s.is_published,',
'       s.chunk_text',
'from table(',
'  xxme_kb_pkg.search(',
'    p_question => :P98_QUESTION,',
'    p_top_k    => least(greatest(nvl(to_number(:P98_TOP_K default 5 on conversion error),5),1),20),',
'    p_scope    => nvl(:P98_SCOPE,''CANDIDATE''),',
'    p_module   => :P98_MODULE',
'  )',
') s',
'order by s.rank_no'))
,p_display_when_condition=>'P98_QUESTION'
,p_display_condition_type=>'ITEM_IS_NOT_NULL'
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P98_QUESTION,P98_TOP_K,P98_SCOPE,P98_MODULE'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>25
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_no_data_found=>'No matching knowledge items returned (PUBLISHED scope is empty until knowledge is published).'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15324293099942445)
,p_query_column_id=>9
,p_column_alias=>'CHUNK_TEXT'
,p_column_display_sequence=>90
,p_column_heading=>'Text'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15323817593942445)
,p_query_column_id=>5
,p_column_alias=>'DISTANCE_FMT'
,p_column_display_sequence=>50
,p_column_heading=>'Distance'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15324166826942445)
,p_query_column_id=>8
,p_column_alias=>'IS_PUBLISHED'
,p_column_display_sequence=>80
,p_column_heading=>'Pub'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15323516849942446)
,p_query_column_id=>2
,p_column_alias=>'ITEM_KEY'
,p_column_display_sequence=>20
,p_column_heading=>'Item Key'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15323945477942445)
,p_query_column_id=>6
,p_column_alias=>'ITEM_STATUS'
,p_column_display_sequence=>60
,p_column_heading=>'Item Status'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15323771888942445)
,p_query_column_id=>4
,p_column_alias=>'MODULE'
,p_column_display_sequence=>40
,p_column_heading=>'Module'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15323468220942447)
,p_query_column_id=>1
,p_column_alias=>'RANK_NO'
,p_column_display_sequence=>10
,p_column_heading=>'Rank'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15324087822942445)
,p_query_column_id=>7
,p_column_alias=>'REVIEW_STATUS'
,p_column_display_sequence=>70
,p_column_heading=>'Review'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15323652827942445)
,p_query_column_id=>3
,p_column_alias=>'TITLE'
,p_column_display_sequence=>30
,p_column_heading=>'Title'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15326408040942444)
,p_plug_name=>'Add or Edit Saved Test'
,p_static_id=>'kb-test-editor'
,p_title=>'Add / Edit Saved Test'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>35
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>':P98_TEST_MODE in (''EDIT'',''NEW'')'
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(15326598382942444)
,p_name=>'Test Run History'
,p_static_id=>'kb-test-run-history'
,p_title=>'Test Run History'
,p_template=>4075786578761660127
,p_display_sequence=>40
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select tr.run_batch_id,',
'       kt.test_code,',
'       tr.scope,',
'       case tr.passed when ''Y'' then ''PASS'' else ''FAIL'' end as result_label,',
'       tr.top_item_keys,',
'       tr.top_distances,',
'       tr.run_by,',
'       tr.run_at',
'from xxme_kb_test_run tr',
'join xxme_kb_test kt',
'  on kt.test_id=tr.test_id',
'where',
'tr.test_id=to_number(:P98_HIST_TEST_ID default null on conversion error)',
'order by tr.run_at desc,tr.run_id desc'))
,p_display_when_condition=>'P98_HIST_TEST_ID'
,p_display_condition_type=>'ITEM_IS_NOT_NULL'
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P98_HIST_TEST_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>50
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_no_data_found=>'No runs recorded yet for this test.'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15326919392942443)
,p_query_column_id=>4
,p_column_alias=>'RESULT_LABEL'
,p_column_display_sequence=>40
,p_column_heading=>'Result'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15327381156942443)
,p_query_column_id=>8
,p_column_alias=>'RUN_AT'
,p_column_display_sequence=>80
,p_column_heading=>'Run At'
,p_column_format=>'YYYY-MM-DD HH24:MI:SS'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15326657698942444)
,p_query_column_id=>1
,p_column_alias=>'RUN_BATCH_ID'
,p_column_display_sequence=>10
,p_column_heading=>'Batch'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15327215857942443)
,p_query_column_id=>7
,p_column_alias=>'RUN_BY'
,p_column_display_sequence=>70
,p_column_heading=>'Run By'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15326869391942444)
,p_query_column_id=>3
,p_column_alias=>'SCOPE'
,p_column_display_sequence=>30
,p_column_heading=>'Scope'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15326773076942444)
,p_query_column_id=>2
,p_column_alias=>'TEST_CODE'
,p_column_display_sequence=>20
,p_column_heading=>'Test Code'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15327102790942443)
,p_query_column_id=>6
,p_column_alias=>'TOP_DISTANCES'
,p_column_display_sequence=>60
,p_column_heading=>'Top Distances'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15327015308942443)
,p_query_column_id=>5
,p_column_alias=>'TOP_ITEM_KEYS'
,p_column_display_sequence=>50
,p_column_heading=>'Top Returned Keys'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15323241044942448)
,p_plug_name=>'Ask a Test Question'
,p_static_id=>'kb-test-search'
,p_title=>'Ask a Test Question'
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
 p_id=>wwv_flow_imp.id(15324367068942445)
,p_plug_name=>'Saved Retrieval Tests Actions'
,p_static_id=>'kb-test-suite-actions'
,p_title=>'Saved Retrieval Test Suite'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>28
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>'<p>Run the saved test suite against <strong>CANDIDATE</strong> scope to validate retrieval accuracy before publishing. Click <strong>Edit</strong> to modify a test or <strong>Runs</strong> to inspect run history.</p>'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329360297942441)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_button_name=>'BACK_OVERVIEW'
,p_static_id=>'btn-back-overview'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Overview'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:96:&SESSION.::&DEBUG.:96'
,p_icon_css_classes=>'fa-arrow-left'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329911528942427)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_button_name=>'CANCEL_TEST'
,p_static_id=>'btn-cancel-test'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Cancel'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:98:&SESSION.::&DEBUG.::P98_TEST_MODE:LIST'
,p_icon_css_classes=>'fa-times'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15330018348942427)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15326598382942444)
,p_button_name=>'CLOSE_HIST'
,p_static_id=>'btn-close-hist'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Close History'
,p_button_position=>'CREATE'
,p_button_execute_validations=>'N'
,p_icon_css_classes=>'fa-times'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329570856942441)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_button_name=>'GO_HISTORY'
,p_static_id=>'btn-go-history'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'History'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:99:&SESSION.::&DEBUG.:99'
,p_icon_css_classes=>'fa-history'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329429001942441)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_button_name=>'GO_WORKSPACE'
,p_static_id=>'btn-go-workspace'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Workspace'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.:97'
,p_icon_css_classes=>'fa-edit'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329799355942427)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15324367068942445)
,p_button_name=>'NEW_TEST'
,p_static_id=>'btn-new-test'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Add Test'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:98:&SESSION.::&DEBUG.::P98_TEST_MODE:NEW'
,p_icon_css_classes=>'fa-plus'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15330129957942427)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15327566751942443)
,p_button_name=>'PUBLISH_KB'
,p_static_id=>'btn-publish-kb'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--success'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Publish'
,p_button_position=>'CREATE'
,p_confirm_message=>'Publish eligible current items to the live PUBLISHED knowledge base? This atomically replaces all previously published chunks.'
,p_confirm_style=>'warning'
,p_icon_css_classes=>'fa-cloud-upload'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329667663942441)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15324367068942445)
,p_button_name=>'RUN_ALL_TESTS'
,p_static_id=>'btn-run-all-tests'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Run All Tests'
,p_button_position=>'CREATE'
,p_button_execute_validations=>'N'
,p_icon_css_classes=>'fa-play'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329834912942427)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_button_name=>'SAVE_TEST'
,p_static_id=>'btn-save-test'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Save Test'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-save'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15329260243942441)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_button_name=>'SEARCH_KB'
,p_static_id=>'btn-search-kb'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Search'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-search'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15327672611942443)
,p_name=>'P98_EDIT_TEST_ID'
,p_item_sequence=>1
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328510547942441)
,p_name=>'P98_ENABLED_FLAG'
,p_item_sequence=>60
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_item_default=>'Y'
,p_prompt=>'Enabled'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Enabled;Y,Disabled;N'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>1
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328713994942441)
,p_name=>'P98_EXPECTED_KEYS'
,p_item_sequence=>80
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_prompt=>'Expected Item Keys (Comma-Separated, Any Match Passes)'
,p_placeholder=>'e.g., EXCEL:GL-02,RULE_CODE:GL_UNPOSTED_DUE_HEADER'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>80
,p_cMaxlength=>500
,p_colspan=>6
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328816858942441)
,p_name=>'P98_FORBIDDEN_KEYS'
,p_item_sequence=>90
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_prompt=>'Forbidden Item Keys (Optional, Comma-Separated)'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>80
,p_cMaxlength=>500
,p_begin_on_new_line=>'N'
,p_colspan=>6
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15327860322942443)
,p_name=>'P98_HIST_TEST_ID'
,p_item_sequence=>3
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15329081902942441)
,p_name=>'P98_INCLUDE_DRAFT'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15327566751942443)
,p_item_default=>'N'
,p_prompt=>'Include Draft / In-Review Items'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_YES_NO'
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'off_label', 'No',
  'off_value', 'N',
  'on_label', 'Yes',
  'on_value', 'Y',
  'use_defaults', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404904)
,p_name=>'P98_IS_REQUIRED'
,p_item_sequence=>50
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_item_default=>'Y'
,p_prompt=>'Required'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Required;Y,Optional;N'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328003486942442)
,p_name=>'P98_MODULE'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_prompt=>'Module Filter (Optional)'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:AP;AP,AR;AR,AP_AR;AP_AR,INV;INV,FA;FA,PO;PO,CE;CE,GL;GL,REC;REC,CP;CP,ALL;ALL'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Modules -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>6
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15329154486942441)
,p_name=>'P98_PUBLISH_NOTE'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15327566751942443)
,p_prompt=>'Publish Note (Required)'
,p_placeholder=>'Describe what is being published in this release'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>80
,p_cMaxlength=>1000
,p_cHeight=>2
,p_begin_on_new_line=>'N'
,p_colspan=>8
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'Y',
  'character_counter', 'N',
  'resizable', 'Y',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404902)
,p_name=>'P98_QUESTION'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_prompt=>'Test Question'
,p_placeholder=>'e.g., Are unposted GL journals a blocker for closing the period?'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>100
,p_cMaxlength=>1000
,p_cHeight=>3
,p_colspan=>12
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'Y',
  'character_counter', 'N',
  'resizable', 'Y',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15327920918942442)
,p_name=>'P98_SCOPE'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_item_default=>'CANDIDATE'
,p_prompt=>'Scope'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Candidate;CANDIDATE,Published;PUBLISHED'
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
 p_id=>wwv_flow_imp.id(15328160016942442)
,p_name=>'P98_TEST_CODE'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_prompt=>'Test Code'
,p_placeholder=>'e.g., T-GL-02'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_cMaxlength=>50
,p_colspan=>3
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15327704516942443)
,p_name=>'P98_TEST_MODE'
,p_item_sequence=>2
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328398791942441)
,p_name=>'P98_TEST_MODULE'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_prompt=>'Module (Optional)'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:AP;AP,AR;AR,AP_AR;AP_AR,INV;INV,FA;FA,PO;PO,CE;CE,GL;GL,REC;REC,CP;CP,ALL;ALL'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- Any Module -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328978971942441)
,p_name=>'P98_TEST_NOTE'
,p_item_sequence=>100
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_prompt=>'Note'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>100
,p_cMaxlength=>1000
,p_colspan=>12
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328679388942441)
,p_name=>'P98_TEST_QUESTION'
,p_item_sequence=>70
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_prompt=>'Question'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>100
,p_cMaxlength=>1000
,p_cHeight=>3
,p_colspan=>12
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'Y',
  'character_counter', 'N',
  'resizable', 'Y',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328480811942441)
,p_name=>'P98_TEST_TOP_K'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_item_default=>'5'
,p_prompt=>'Top K'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_NUMBER_FIELD'
,p_cSize=>5
,p_begin_on_new_line=>'N'
,p_colspan=>1
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'max_value', '20',
  'min_value', '1',
  'number_alignment', 'right',
  'virtual_keyboard', 'numeric')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15328285450942441)
,p_name=>'P98_TEST_TYPE'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15326408040942444)
,p_item_default=>'POSITIVE'
,p_prompt=>'Test Type'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:POSITIVE;POSITIVE,POLICY;POLICY,CONFLICT;CONFLICT,NOT_ASSESSED;NOT_ASSESSED,SCOPE;SCOPE,COVERAGE;COVERAGE,NEGATIVE;NEGATIVE'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404905)
,p_name=>'P98_TOP_K'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15323241044942448)
,p_item_default=>'5'
,p_prompt=>'Top K'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_NUMBER_FIELD'
,p_cSize=>5
,p_colspan=>2
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'max_value', '20',
  'min_value', '1',
  'number_alignment', 'right',
  'virtual_keyboard', 'numeric')).to_clob
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330896936942427)
,p_validation_name=>'Publish Note Required'
,p_static_id=>'val-publish-note-req'
,p_validation_sequence=>70
,p_validation=>'P98_PUBLISH_NOTE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Publish note is required.'
,p_when_button_pressed=>wwv_flow_imp.id(15330129957942427)
,p_associated_item=>wwv_flow_imp.id(15329154486942441)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330209796942427)
,p_validation_name=>'Search Question Required'
,p_static_id=>'val-search-question'
,p_validation_sequence=>10
,p_validation=>'P98_QUESTION'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Enter a test question to search.'
,p_when_button_pressed=>wwv_flow_imp.id(15329260243942441)
,p_associated_item=>wwv_flow_imp.id(1078217221948404902)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330370156942427)
,p_validation_name=>'Search Top K Range 1 to 20'
,p_static_id=>'val-search-top-k'
,p_validation_sequence=>20
,p_validation=>'to_number(:P98_TOP_K default null on conversion error) between 1 and 20'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Top K must be an integer between 1 and 20.'
,p_when_button_pressed=>wwv_flow_imp.id(15329260243942441)
,p_associated_item=>wwv_flow_imp.id(1078217221948404905)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330428225942427)
,p_validation_name=>'Test Code Required'
,p_static_id=>'val-test-code-req'
,p_validation_sequence=>30
,p_validation=>'P98_TEST_CODE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Test code is required.'
,p_when_button_pressed=>wwv_flow_imp.id(15329834912942427)
,p_associated_item=>wwv_flow_imp.id(15328160016942442)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330621291942427)
,p_validation_name=>'Expected Item Keys Required'
,p_static_id=>'val-test-expected-req'
,p_validation_sequence=>50
,p_validation=>'P98_EXPECTED_KEYS'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'At least one expected item key is required.'
,p_when_button_pressed=>wwv_flow_imp.id(15329834912942427)
,p_associated_item=>wwv_flow_imp.id(15328713994942441)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330526031942427)
,p_validation_name=>'Test Question Required'
,p_static_id=>'val-test-question-req'
,p_validation_sequence=>40
,p_validation=>'P98_TEST_QUESTION'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Question is required.'
,p_when_button_pressed=>wwv_flow_imp.id(15329834912942427)
,p_associated_item=>wwv_flow_imp.id(15328679388942441)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15330797574942427)
,p_validation_name=>'Saved Test Top K Range 1 to 20'
,p_static_id=>'val-test-top-k'
,p_validation_sequence=>60
,p_validation=>'to_number(:P98_TEST_TOP_K default null on conversion error) between 1 and 20'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Top K must be between 1 and 20.'
,p_when_button_pressed=>wwv_flow_imp.id(15329834912942427)
,p_associated_item=>wwv_flow_imp.id(15328480811942441)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15331290280942426)
,p_process_sequence=>25
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Close Test Run History'
,p_static_id=>'close-test-history'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'  :P98_HIST_TEST_ID := null;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15330018348942427)
,p_internal_uid=>9801004
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15330971189942427)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Load Saved Test for Edit'
,p_static_id=>'load-test-for-edit'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_test_id number;',
'begin',
'  if apex_error.have_errors_occurred then',
'    return;',
'  end if;',
'',
'  if :P98_TEST_MODE=''LIST'' then',
'    :P98_EDIT_TEST_ID := null;',
'    return;',
'  end if;',
'',
'  if :P98_TEST_MODE=''NEW'' then',
'    :P98_EDIT_TEST_ID := null;',
'    :P98_TEST_CODE := null;',
'    :P98_TEST_TYPE := ''POSITIVE'';',
'    :P98_TEST_MODULE := null;',
'    :P98_TEST_TOP_K := 5;',
'    :P98_IS_REQUIRED := ''Y'';',
'    :P98_ENABLED_FLAG := ''Y'';',
'    :P98_TEST_QUESTION := null;',
'    :P98_EXPECTED_KEYS := null;',
'    :P98_FORBIDDEN_KEYS := null;',
'    :P98_TEST_NOTE := null;',
'    return;',
'  end if;',
'',
'  if :P98_TEST_MODE=''EDIT'' and :P98_EDIT_TEST_ID is not null then',
'    l_test_id := to_number(:P98_EDIT_TEST_ID default null on conversion error);',
'    if l_test_id is null then',
'      :P98_TEST_MODE := ''LIST'';',
'      return;',
'    end if;',
'',
'    select kt.test_code,kt.test_type,kt.module,kt.top_k,kt.is_required,',
'           kt.enabled_flag,kt.question,kt.expected_item_keys,',
'           kt.forbidden_item_keys,kt.note',
'      into :P98_TEST_CODE,:P98_TEST_TYPE,:P98_TEST_MODULE,:P98_TEST_TOP_K,:P98_IS_REQUIRED,',
'           :P98_ENABLED_FLAG,:P98_TEST_QUESTION,:P98_EXPECTED_KEYS,',
'           :P98_FORBIDDEN_KEYS,:P98_TEST_NOTE',
'      from xxme_kb_test kt',
'     where kt.test_id=l_test_id;',
'  end if;',
'exception',
'  when no_data_found then',
'    :P98_TEST_MODE := ''LIST'';',
'    :P98_EDIT_TEST_ID := null;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>9801001
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15331362782942426)
,p_process_sequence=>30
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Publish Candidate Knowledge'
,p_static_id=>'publish-kb'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_published number := 0;',
'begin',
'  xxme_kb_pkg.publish(',
'    p_include_draft => nvl(:P98_INCLUDE_DRAFT,''N''),',
'    p_note          => :P98_PUBLISH_NOTE,',
'    p_force         => ''N'',',
'    p_published     => l_published',
'  );',
'  :P98_PUBLISH_NOTE := null;',
'  apex_application.g_print_success_message := ''Published '' || l_published || '' knowledge item(s) to live retrieval.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15330129957942427)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9801005
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15331008081942427)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Run All Retrieval Tests'
,p_static_id=>'run-all-tests'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_batch_id number;',
'  l_passed   number;',
'  l_total    number;',
'begin',
'  xxme_kb_pkg.run_tests(',
'    p_scope        => ''CANDIDATE'',',
'    p_run_batch_id => l_batch_id,',
'    p_passed       => l_passed,',
'    p_total        => l_total',
'  );',
'  apex_application.g_print_success_message := ''Test batch #'' || l_batch_id || '' completed: '' || l_passed || '' / '' || l_total || '' required tests passed.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15329667663942441)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9801002
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15331120022942426)
,p_process_sequence=>20
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Save Retrieval Test'
,p_static_id=>'save-kb-test'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_test_id number := to_number(:P98_EDIT_TEST_ID default null on conversion error);',
'begin',
'  xxme_kb_pkg.save_test(',
'    p_test_id             => l_test_id,',
'    p_test_code           => trim(:P98_TEST_CODE),',
'    p_question            => :P98_TEST_QUESTION,',
'    p_expected_item_keys  => :P98_EXPECTED_KEYS,',
'    p_forbidden_item_keys => :P98_FORBIDDEN_KEYS,',
'    p_top_k               => to_number(:P98_TEST_TOP_K),',
'    p_test_type           => :P98_TEST_TYPE,',
'    p_module              => :P98_TEST_MODULE,',
'    p_is_required         => :P98_IS_REQUIRED,',
'    p_enabled_flag        => :P98_ENABLED_FLAG,',
'    p_note                => :P98_TEST_NOTE',
'  );',
'  :P98_EDIT_TEST_ID := l_test_id;',
'  :P98_TEST_MODE := ''LIST'';',
'  apex_application.g_print_success_message := ''Saved retrieval test '' || trim(:P98_TEST_CODE) || ''.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15329834912942427)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9801003
);
end;
/
prompt --application/pages/delete_00099
begin
wwv_flow_imp_page.remove_page (p_flow_id=>wwv_flow.g_flow_id, p_page_id=>99);
end;
/
prompt --application/pages/page_00099
begin
wwv_flow_imp_page.create_page(
 p_id=>99
,p_name=>'Knowledge History'
,p_alias=>'KNOWLEDGE-HISTORY'
,p_step_title=>'Knowledge History'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.kb99-diff-grid {',
'    display: grid;',
'    grid-template-columns: repeat(2, minmax(0, 1fr));',
'    gap: 14px;',
'}',
'.kb99-diff-pane {',
'    border: 1px solid var(--ut-component-border-color, #d9dce1);',
'    border-radius: 6px;',
'    padding: 12px 14px;',
'    background: var(--ut-component-background-color, #fff);',
'}',
'.kb99-diff-pane h4 {',
'    margin: 0 0 8px 0;',
'    font-size: 14px;',
'    font-weight: 700;',
'}',
'.kb99-diff-meta {',
'    font-size: 12px;',
'    opacity: 0.82;',
'    margin-bottom: 10px;',
'    line-height: 1.45;',
'}',
'.kb99-diff-body {',
'    margin: 0;',
'    padding: 10px;',
'    border-radius: 4px;',
'    background: #f8fafc;',
'    border: 1px solid #e2e8f0;',
'    font-family: inherit;',
'    font-size: 13px;',
'    line-height: 1.5;',
'    white-space: pre-wrap;',
'    word-break: break-word;',
'}',
'@media (max-width: 900px) {',
'    .kb99-diff-grid { grid-template-columns: 1fr; }',
'}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15331595875939814)
,p_plug_name=>'Select Knowledge Item'
,p_static_id=>'kb-history-picker'
,p_title=>'Select Knowledge Item'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(15333255328939813)
,p_name=>'Publish Log'
,p_static_id=>'kb-publish-log'
,p_title=>'Publish Log'
,p_template=>4075786578761660127
,p_display_sequence=>50
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select pl.publish_id,',
'       pl.published_at,',
'       pl.published_by,',
'       pl.items_published,',
'       pl.include_draft,',
'       pl.test_batch_id,',
'       pl.forced_flag,',
'       pl.note',
'from xxme_kb_publish_log pl',
'order by pl.published_at desc,pl.publish_id desc'))
,p_ajax_enabled=>'Y'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>50
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_no_data_found=>'No publish events recorded yet.'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333943097939812)
,p_query_column_id=>7
,p_column_alias=>'FORCED_FLAG'
,p_column_display_sequence=>70
,p_column_heading=>'Forced'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333756789939812)
,p_query_column_id=>5
,p_column_alias=>'INCLUDE_DRAFT'
,p_column_display_sequence=>50
,p_column_heading=>'Include Draft'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333656435939812)
,p_query_column_id=>4
,p_column_alias=>'ITEMS_PUBLISHED'
,p_column_display_sequence=>40
,p_column_heading=>'Items Published'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15334007691939812)
,p_query_column_id=>8
,p_column_alias=>'NOTE'
,p_column_display_sequence=>80
,p_column_heading=>'Note'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333486451939812)
,p_query_column_id=>2
,p_column_alias=>'PUBLISHED_AT'
,p_column_display_sequence=>20
,p_column_heading=>'Published At'
,p_column_format=>'YYYY-MM-DD HH24:MI:SS'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333513002939812)
,p_query_column_id=>3
,p_column_alias=>'PUBLISHED_BY'
,p_column_display_sequence=>30
,p_column_heading=>'Published By'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333357671939812)
,p_query_column_id=>1
,p_column_alias=>'PUBLISH_ID'
,p_column_display_sequence=>10
,p_column_heading=>'Publish ID'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15333802421939812)
,p_query_column_id=>6
,p_column_alias=>'TEST_BATCH_ID'
,p_column_display_sequence=>60
,p_column_heading=>'Test Batch'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15333162909939813)
,p_plug_name=>'Revert to Selected Version'
,p_static_id=>'kb-revert-region'
,p_title=>'Revert to Selected Version'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>40
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_required_role=>wwv_flow_imp.id(18558063129193156)
,p_plug_display_condition_type=>'ITEM_IS_NOT_NULL'
,p_plug_display_when_condition=>'P99_ITEM_KEY'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15333094564939813)
,p_plug_name=>'Side-by-Side Comparison'
,p_static_id=>'kb-version-compare'
,p_title=>'Side-by-Side Comparison (Selected vs Current Version)'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_cur     xxme_kb_history_v%rowtype;',
'  l_sel     xxme_kb_history_v%rowtype;',
'  l_sel_ver number;',
'  l_has_sel boolean := false;',
'  l_html    clob;',
'begin',
'  if :P99_ITEM_KEY is null then',
'    return ''<p>Select a knowledge item to inspect its version history.</p>'';',
'  end if;',
'',
'  select h.*',
'    into l_cur',
'    from xxme_kb_history_v h',
'   where h.item_key=:P99_ITEM_KEY and',
'         h.is_current=''Y'';',
'',
'  l_sel_ver := to_number(:P99_COMPARE_VERSION default null on conversion error);',
'  if l_sel_ver is null then',
'    if l_cur.version_no > 1 then',
'      l_sel_ver := l_cur.version_no - 1;',
'    else',
'      l_sel_ver := 1;',
'    end if;',
'  end if;',
'',
'  begin',
'    select h.*',
'      into l_sel',
'      from xxme_kb_history_v h',
'     where h.item_key=:P99_ITEM_KEY and',
'           h.version_no=l_sel_ver;',
'    l_has_sel := true;',
'  exception',
'    when no_data_found then',
'      l_has_sel := false;',
'  end;',
'',
'  l_html := ''<div class="kb99-diff-grid">'';',
'',
'  l_html := l_html',
'    || ''<div class="kb99-diff-pane">''',
'    || ''<h4>Current Version (v'' || to_char(l_cur.version_no) || '')</h4>''',
'    || ''<div class="kb99-diff-meta">''',
'    || ''<strong>Title:</strong> '' || apex_escape.html(l_cur.title) || ''<br>''',
'    || ''<strong>Status:</strong> '' || apex_escape.html(l_cur.item_status)',
'    || '' | <strong>Review:</strong> '' || apex_escape.html(l_cur.review_status)',
'    || '' | <strong>Chars:</strong> '' || to_char(l_cur.char_count) || ''<br>''',
'    || ''<strong>Created:</strong> '' || apex_escape.html(l_cur.created_by || '' on '' || to_char(l_cur.created_at,''YYYY-MM-DD HH24:MI:SS'')) || ''<br>''',
'    || ''<strong>Change Note:</strong> '' || apex_escape.html(nvl(l_cur.change_note,''-''))',
'    || ''</div>''',
'    || ''<pre class="kb99-diff-body">'' || apex_escape.html(l_cur.content) || ''</pre>''',
'    || ''</div>'';',
'',
'  if l_has_sel then',
'    l_html := l_html',
'      || ''<div class="kb99-diff-pane">''',
'      || ''<h4>Selected Version (v'' || to_char(l_sel.version_no) || '')</h4>''',
'      || ''<div class="kb99-diff-meta">''',
'      || ''<strong>Title:</strong> '' || apex_escape.html(l_sel.title) || ''<br>''',
'      || ''<strong>Status:</strong> '' || apex_escape.html(l_sel.item_status)',
'      || '' | <strong>Review:</strong> '' || apex_escape.html(l_sel.review_status)',
'      || '' | <strong>Chars:</strong> '' || to_char(l_sel.char_count) || ''<br>''',
'      || ''<strong>Created:</strong> '' || apex_escape.html(l_sel.created_by || '' on '' || to_char(l_sel.created_at,''YYYY-MM-DD HH24:MI:SS'')) || ''<br>''',
'      || ''<strong>Change Note:</strong> '' || apex_escape.html(nvl(l_sel.change_note,''-''))',
'      || ''</div>''',
'      || ''<pre class="kb99-diff-body">'' || apex_escape.html(l_sel.content) || ''</pre>''',
'      || ''</div>'';',
'  else',
'    l_html := l_html',
'      || ''<div class="kb99-diff-pane">''',
'      || ''<h4>Selected Version</h4>''',
'      || ''<p>Click <strong>Compare / Select</strong> on any row above to inspect that version side by side.</p>''',
'      || ''</div>'';',
'  end if;',
'',
'  l_html := l_html || ''</div>'';',
'  return l_html;',
'exception',
'  when no_data_found then',
'    return ''<p>No history found for '' || apex_escape.html(:P99_ITEM_KEY) || ''.</p>'';',
'end;'))
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
,p_plug_display_condition_type=>'ITEM_IS_NOT_NULL'
,p_plug_display_when_condition=>'P99_ITEM_KEY'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(15331600122939814)
,p_name=>'Version History'
,p_static_id=>'kb-version-history'
,p_title=>'Version History'
,p_template=>4075786578761660127
,p_display_sequence=>20
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select ''Compare / Select'' as compare_link,',
'       h.version_no,',
'       h.is_current,',
'       h.item_status,',
'       h.review_status,',
'       h.embedding_status,',
'       h.is_published,',
'       h.change_note,',
'       h.created_by,',
'       h.created_at,',
'       h.char_count,',
'       h.content,',
'       apex_page.get_url(',
'         p_page   => 99,',
'         p_items  => ''P99_ITEM_KEY,P99_COMPARE_VERSION,P99_REVERT_VERSION'',',
'         p_values => h.item_key || '','' || h.version_no || '','' || h.version_no',
'       ) as compare_url',
'from xxme_kb_history_v h',
'where',
'h.item_key=:P99_ITEM_KEY',
'order by h.version_no desc'))
,p_display_when_condition=>'P99_ITEM_KEY'
,p_display_condition_type=>'ITEM_IS_NOT_NULL'
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P99_ITEM_KEY'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>100
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_no_data_found=>'No versions found for the selected knowledge item.'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332441979939813)
,p_query_column_id=>8
,p_column_alias=>'CHANGE_NOTE'
,p_column_display_sequence=>70
,p_column_heading=>'Change Note'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332745243939813)
,p_query_column_id=>11
,p_column_alias=>'CHAR_COUNT'
,p_column_display_sequence=>100
,p_column_heading=>'Chars'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15331751162939814)
,p_query_column_id=>1
,p_column_alias=>'COMPARE_LINK'
,p_column_display_sequence=>5
,p_column_heading=>'Compare'
,p_column_link=>'#COMPARE_URL#'
,p_column_linktext=>'Compare / Select'
,p_column_link_attr=>'class="t-Button t-Button--small t-Button--link"'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332936539939813)
,p_query_column_id=>13
,p_column_alias=>'COMPARE_URL'
,p_column_display_sequence=>120
,p_hidden_column=>'Y'
,p_derived_column=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332804802939813)
,p_query_column_id=>12
,p_column_alias=>'CONTENT'
,p_column_display_sequence=>110
,p_column_heading=>'Content'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332674253939813)
,p_query_column_id=>10
,p_column_alias=>'CREATED_AT'
,p_column_display_sequence=>90
,p_column_heading=>'Created At'
,p_column_format=>'YYYY-MM-DD HH24:MI:SS'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332552833939813)
,p_query_column_id=>9
,p_column_alias=>'CREATED_BY'
,p_column_display_sequence=>80
,p_column_heading=>'Created By'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332279903939813)
,p_query_column_id=>6
,p_column_alias=>'EMBEDDING_STATUS'
,p_column_display_sequence=>50
,p_column_heading=>'Embedding'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15331961903939814)
,p_query_column_id=>3
,p_column_alias=>'IS_CURRENT'
,p_column_display_sequence=>20
,p_column_heading=>'Current'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332300461939813)
,p_query_column_id=>7
,p_column_alias=>'IS_PUBLISHED'
,p_column_display_sequence=>60
,p_column_heading=>'Pub'
,p_column_alignment=>'CENTER'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332078916939814)
,p_query_column_id=>4
,p_column_alias=>'ITEM_STATUS'
,p_column_display_sequence=>30
,p_column_heading=>'Item Status'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15332178803939813)
,p_query_column_id=>5
,p_column_alias=>'REVIEW_STATUS'
,p_column_display_sequence=>40
,p_column_heading=>'Review Status'
,p_heading_alignment=>'LEFT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(15331814820939814)
,p_query_column_id=>2
,p_column_alias=>'VERSION_NO'
,p_column_display_sequence=>10
,p_column_heading=>'Ver'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15334650005939811)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(15331595875939814)
,p_button_name=>'BACK_OVERVIEW'
,p_static_id=>'btn-back-overview'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Overview'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:96:&SESSION.::&DEBUG.:96'
,p_icon_css_classes=>'fa-arrow-left'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15334542047939811)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15331595875939814)
,p_button_name=>'LOAD_HISTORY'
,p_static_id=>'btn-load-history'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Load History'
,p_button_position=>'CREATE'
,p_button_execute_validations=>'N'
,p_icon_css_classes=>'fa-search'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15334789284939811)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(15331595875939814)
,p_button_name=>'OPEN_WORKSPACE'
,p_static_id=>'btn-open-workspace'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Workspace'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.:97'
,p_icon_css_classes=>'fa-edit'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15334977676939811)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15333162909939813)
,p_button_name=>'REVERT_VERSION'
,p_static_id=>'btn-revert-version'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--warning'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Revert to Selected Version'
,p_button_position=>'CREATE'
,p_confirm_message=>'Revert this knowledge item to the selected version? A new current version will be created with the historical text and re-embedded immediately.'
,p_confirm_style=>'warning'
,p_icon_css_classes=>'fa-undo'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15334863398939811)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(15331595875939814)
,p_button_name=>'TEST_PUBLISH'
,p_static_id=>'btn-test-publish'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Test & Publish'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:98:&SESSION.::&DEBUG.:98'
,p_icon_css_classes=>'fa-flask'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15334157986939812)
,p_name=>'P99_COMPARE_VERSION'
,p_item_sequence=>1
,p_item_plug_id=>wwv_flow_imp.id(15331595875939814)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15334297414939812)
,p_name=>'P99_ITEM_KEY'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15331595875939814)
,p_prompt=>'Knowledge Item'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_POPUP_LOV'
,p_lov=>unistr('select r.item_key || '' \2014 '' || r.title d, r.item_key r from xxme_kb_review_v r order by r.item_key')
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- Select Knowledge Item -'
,p_cSize=>80
,p_colspan=>8
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'YES'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'case_sensitive', 'N',
  'display_as', 'DIALOG',
  'fetch_on_search', 'Y',
  'initial_fetch', 'FIRST_ROWSET',
  'manual_entry', 'N',
  'match_type', 'CONTAINS',
  'min_chars', '0')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15334489806939811)
,p_name=>'P99_REVERT_NOTE'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15333162909939813)
,p_prompt=>'Revert Change Note (Required)'
,p_placeholder=>'Explain why you are reverting to this version'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>80
,p_cMaxlength=>1000
,p_begin_on_new_line=>'N'
,p_colspan=>8
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15334399975939812)
,p_name=>'P99_REVERT_VERSION'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15333162909939813)
,p_prompt=>'Version to Restore'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>wwv_flow_string.join(wwv_flow_t_varchar2(
unistr('select ''Version '' || h.version_no || '' \2014 '' || h.item_status || '' ('' || to_char(h.created_at,''YYYY-MM-DD HH24:MI'') || '')'' d,'),
'       h.version_no r',
'from xxme_kb_history_v h',
'where',
'h.item_key=:P99_ITEM_KEY',
'order by h.version_no desc'))
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- Select Version -'
,p_lov_cascade_parent_items=>'P99_ITEM_KEY'
,p_ajax_items_to_submit=>'P99_ITEM_KEY'
,p_ajax_optimize_refresh=>'Y'
,p_cHeight=>1
,p_colspan=>4
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15335071948939811)
,p_validation_name=>'Knowledge Item Required'
,p_static_id=>'val-item-key-req'
,p_validation_sequence=>10
,p_validation=>'P99_ITEM_KEY'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Select a knowledge item first.'
,p_when_button_pressed=>wwv_flow_imp.id(15334977676939811)
,p_associated_item=>wwv_flow_imp.id(15334297414939812)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15335223400939811)
,p_validation_name=>'Revert Change Note Required'
,p_static_id=>'val-revert-note-req'
,p_validation_sequence=>30
,p_validation=>'P99_REVERT_NOTE'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Change note is required when reverting a knowledge item.'
,p_when_button_pressed=>wwv_flow_imp.id(15334977676939811)
,p_associated_item=>wwv_flow_imp.id(15334489806939811)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15335190959939811)
,p_validation_name=>'Revert Version Required'
,p_static_id=>'val-revert-ver-req'
,p_validation_sequence=>20
,p_validation=>'to_number(:P99_REVERT_VERSION default null on conversion error) >= 1'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Select a version number to restore.'
,p_when_button_pressed=>wwv_flow_imp.id(15334977676939811)
,p_associated_item=>wwv_flow_imp.id(15334399975939812)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15335304801939811)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Revert Knowledge Item Version'
,p_static_id=>'revert-kb-version'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_new_ver number;',
'begin',
'  xxme_kb_pkg.revert_item(',
'    p_item_key    => :P99_ITEM_KEY,',
'    p_to_version  => to_number(:P99_REVERT_VERSION),',
'    p_change_note => :P99_REVERT_NOTE',
'  );',
'',
'  select r.version_no',
'    into l_new_ver',
'    from xxme_kb_review_v r',
'   where r.item_key=:P99_ITEM_KEY;',
'',
'  :P99_REVERT_NOTE := null;',
'  :P99_COMPARE_VERSION := null;',
'  apex_application.g_print_success_message := ''Reverted '' || :P99_ITEM_KEY || '' to version '' || :P99_REVERT_VERSION || '' (saved as new version '' || l_new_ver || '' and re-embedded).'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15334977676939811)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9901001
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

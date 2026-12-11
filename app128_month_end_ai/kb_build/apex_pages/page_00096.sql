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
--   Date and Time:   04:43 Monday December 7, 2026
--   Exported By:     GL_ACCOUNTS
--   Flashback:       0
--   Export Type:     Page Export
--   Manifest
--     PAGE: 96
--   Manifest End
--   Version:         26.2.0
--   Instance ID:     649767868204930
--

begin
null;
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
prompt --application/end_environment
begin
wwv_flow_imp.import_end(p_auto_install_sup_obj => nvl(wwv_flow_application_install.get_auto_install_sup_obj, false)
);
commit;
end;
/
set verify on feedback on define on
prompt  ...done

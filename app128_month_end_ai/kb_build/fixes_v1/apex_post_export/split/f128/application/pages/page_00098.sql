prompt --application/pages/page_00098
begin
--   Manifest
--     PAGE: 00098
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
'  l_gate        varchar2(30);',
'  l_batch_id    number;',
'  l_batch_at    timestamp with time zone;',
'  l_req_passed  number := 0;',
'  l_req_total   number := 0;',
'  l_approved    number := 0;',
'  l_draft_elig  number := 0;',
'  l_pub_chunks  number := 0;',
'  l_pill_class  varchar2(40);',
'  l_pill_label  varchar2(100);',
'  l_gate_sub    varchar2(500);',
'  l_html        clob;',
'begin',
'  l_gate := xxme_kb_pkg.publish_gate_status(nvl(:P98_INCLUDE_DRAFT,''N''));',
'',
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
'  case l_gate',
'    when ''READY'' then',
'      l_pill_class := ''kb98-pill--ok'';',
'      l_pill_label := ''READY'';',
'      l_gate_sub   := ''Batch #'' || l_batch_id || '' passed '' || l_req_passed || ''/'' || l_req_total || '' required tests on '' || to_char(l_batch_at,''YYYY-MM-DD HH24:MI'') || ''.'';',
'    when ''NO_RUN'' then',
'      l_pill_class := ''kb98-pill--bad'';',
'      l_pill_label := ''NO RUN'';',
'      l_gate_sub   := ''Run all tests before publishing; Publish will refuse with -20901.'';',
'    when ''INCOMPLETE'' then',
'      l_pill_class := ''kb98-pill--bad'';',
'      l_pill_label := ''INCOMPLETE'';',
'      l_gate_sub   := ''Batch #'' || l_batch_id || '' is missing one or more enabled required tests. Click Run All Tests.'';',
'    when ''STALE'' then',
'      l_pill_class := ''kb98-pill--warn'';',
'      l_pill_label := ''OUT OF DATE (re-run tests)'';',
'      l_gate_sub   := ''Items or tests changed after Batch #'' || l_batch_id || '' ('' || to_char(l_batch_at,''YYYY-MM-DD HH24:MI'') || ''). Click Run All Tests.'';',
'    when ''FAILED'' then',
'      l_pill_class := ''kb98-pill--bad'';',
'      l_pill_label := ''BLOCKED ('' || l_req_passed || ''/'' || l_req_total || '')'';',
'      l_gate_sub   := ''Batch #'' || l_batch_id || '' has failing required test(s). Publish will refuse (-20901) until all required tests pass.'';',
'    when ''NOTHING_ELIGIBLE'' then',
'      l_pill_class := ''kb98-pill--warn'';',
'      l_pill_label := ''NOTHING ELIGIBLE'';',
'      l_gate_sub   := ''Batch #'' || l_batch_id || '' passed ('' || l_req_passed || ''/'' || l_req_total || ''), but 0 items are eligible. Approve items on Page 97 or enable Include Draft.'';',
'    else',
'      l_pill_class := ''kb98-pill--warn'';',
'      l_pill_label := l_gate;',
'      l_gate_sub   := ''Check test suite and eligible items before publishing.'';',
'  end case;',
'',
'  l_html := ''<div class="kb98-pub-box">'';',
'',
'  l_html := l_html',
'    || ''<div class="kb98-pub-card">''',
'    || ''<div class="kb98-pub-label">Latest Candidate Test Gate</div>''',
'    || ''<div class="kb98-pub-val">''',
'    || ''<span class="kb98-pill '' || l_pill_class || ''">'' || apex_escape.html(l_pill_label) || ''</span>''',
'    || ''</div>''',
'    || ''<div class="kb98-pub-sub">'' || apex_escape.html(l_gate_sub) || ''</div></div>'';',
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
,p_ajax_items_to_submit=>'P98_INCLUDE_DRAFT'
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
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(15336444456669598)
,p_name=>'Refresh Publish Gate on Include Draft Toggle'
,p_static_id=>'da-refresh-pub-gate'
,p_event_sequence=>10
,p_triggering_element_type=>'ITEM'
,p_triggering_element=>'P98_INCLUDE_DRAFT'
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'change'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(15336599426669597)
,p_event_id=>wwv_flow_imp.id(15336444456669598)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_name=>'Refresh Publish Gate Status Region'
,p_static_id=>'act-refresh-pub-gate'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(15327494611942443)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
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
wwv_flow_imp.component_end;
end;
/

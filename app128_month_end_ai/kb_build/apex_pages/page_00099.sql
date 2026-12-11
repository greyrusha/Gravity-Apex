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
--     PAGE: 99
--   Manifest End
--   Version:         26.2.0
--   Instance ID:     649767868204930
--

begin
null;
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

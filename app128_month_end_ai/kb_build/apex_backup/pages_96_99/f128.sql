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
--   Date and Time:   04:24 Monday December 7, 2026
--   Exported By:     GL_ACCOUNTS
--   Flashback:       0
--   Export Type:     Component Export
--   Manifest
--     PAGE: 96
--     PAGE: 97
--     PAGE: 98
--     PAGE: 99
--   Manifest End
--   Version:         26.2.0
--   Instance ID:     649767868204930
--

begin
  -- replace components
  wwv_flow_imp.g_mode := 'REPLACE';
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
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
,p_page_component_map=>'18'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404390)
,p_plug_name=>'Effective Human-Readable Knowledge'
,p_static_id=>'effective-knowledge'
,p_title=>'Effective Human-Readable Knowledge'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select k.item_id,',
'       k.title,',
'       k.source_name,',
'       k.ownership_code,',
'       k.edit_mode,',
'       k.domain_name,',
'       k.knowledge_type,',
'       k.lifecycle_status,',
'       k.is_mandatory,',
'       k.version_no,',
'       k.embedding_status,',
'       k.embedding_model,',
'       k.embedded_on,',
'       k.updated_by,',
'       k.updated_on,',
'       apex_page.get_url(',
'           p_page        => 97,',
'           p_clear_cache => ''97'',',
'           p_items       => ''P97_ITEM_ID'',',
'           p_values      => k.item_id',
'       ) open_url',
'  from xxme_ai_km_effective_v k',
' where (:P96_SOURCE_CODE is null or k.source_code = :P96_SOURCE_CODE)',
'   and (:P96_OWNERSHIP is null or k.ownership_code = :P96_OWNERSHIP)',
'   and (:P96_EDIT_MODE is null or k.edit_mode = :P96_EDIT_MODE)',
'   and (:P96_STATUS is null or k.lifecycle_status = :P96_STATUS)',
' order by k.title, k.item_id'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P96_SOURCE_CODE,P96_OWNERSHIP,P96_EDIT_MODE,P96_STATUS'
,p_prn_content_disposition=>'ATTACHMENT'
,p_prn_units=>'INCHES'
,p_prn_paper_size=>'LETTER'
,p_prn_width=>11
,p_prn_height=>8.5
,p_prn_orientation=>'HORIZONTAL'
,p_prn_page_header=>'AI Knowledge Manager'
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
,p_ai_enabled=>false
);
wwv_flow_imp_page.create_worksheet(
 p_id=>wwv_flow_imp.id(1048217221948404390)
,p_no_data_found_message=>'No effective human-readable knowledge matches the selected filters.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'Y'
,p_internal_uid=>981170000000000650
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404454)
,p_db_column_name=>'DOMAIN_NAME'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Domain'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404453)
,p_db_column_name=>'EDIT_MODE'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Editability'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404461)
,p_db_column_name=>'EMBEDDED_ON'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'Embedded On'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'Y'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404460)
,p_db_column_name=>'EMBEDDING_MODEL'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'Embedding Model'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404459)
,p_db_column_name=>'EMBEDDING_STATUS'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'Embedding Status'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404457)
,p_db_column_name=>'IS_MANDATORY'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Mandatory'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404449)
,p_db_column_name=>'ITEM_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Item Id'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404455)
,p_db_column_name=>'KNOWLEDGE_TYPE'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Type'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404456)
,p_db_column_name=>'LIFECYCLE_STATUS'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Status'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404464)
,p_db_column_name=>'OPEN_URL'
,p_display_order=>160
,p_column_identifier=>'P'
,p_column_label=>'Open Url'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404452)
,p_db_column_name=>'OWNERSHIP_CODE'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Ownership'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404451)
,p_db_column_name=>'SOURCE_NAME'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Source'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404450)
,p_db_column_name=>'TITLE'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Knowledge'
,p_column_link=>'#OPEN_URL#'
,p_column_linktext=>'#TITLE#'
,p_column_link_attr=>'class="t-Button t-Button--link"'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'Y'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404462)
,p_db_column_name=>'UPDATED_BY'
,p_display_order=>140
,p_column_identifier=>'N'
,p_column_label=>'Updated By'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404463)
,p_db_column_name=>'UPDATED_ON'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Updated On'
,p_column_type=>'DATE'
,p_heading_alignment=>'LEFT'
,p_tz_dependent=>'Y'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(1048217221948404458)
,p_db_column_name=>'VERSION_NO'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Version'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(1048217221948404479)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_report_columns=>'ITEM_ID:TITLE:SOURCE_NAME:OWNERSHIP_CODE:EDIT_MODE:DOMAIN_NAME:KNOWLEDGE_TYPE:LIFECYCLE_STATUS:IS_MANDATORY:VERSION_NO:EMBEDDING_STATUS:EMBEDDING_MODEL:EMBEDDED_ON:UPDATED_BY:UPDATED_ON:OPEN_URL'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404391)
,p_plug_name=>'Knowledge Administration'
,p_static_id=>'knowledge-administration'
,p_region_template_options=>'#DEFAULT#:t-Region--hideHeader'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>5
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>'1 = 0'
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404389)
,p_plug_name=>'Knowledge Filters'
,p_static_id=>'knowledge-filters'
,p_title=>'Knowledge Filters'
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
 p_id=>wwv_flow_imp.id(1048217221948404409)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404389)
,p_button_name=>'APPLY_FILTERS'
,p_static_id=>'apply-filters'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Apply Filters'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-search'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404410)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404389)
,p_button_name=>'RESET_FILTERS'
,p_static_id=>'reset-filters'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Reset Filters'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:96:&SESSION.::&DEBUG.:96,RP'
,p_icon_css_classes=>'fa-undo'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404411)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404391)
,p_button_name=>'TEACH_NEW_KNOWLEDGE'
,p_static_id=>'teach-new-knowledge'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Teach New Knowledge'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:97:&SESSION.::&DEBUG.:97,RP:P97_MODE:NEW'
,p_icon_css_classes=>'fa-plus'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404401)
,p_name=>'P96_EDIT_MODE'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404389)
,p_prompt=>'Editability'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Direct;DIRECT,Governed Source;GOVERNED_SOURCE,Override Only;OVERRIDE_ONLY,Tool Definition;TOOL_DEFINITION'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Edit Modes -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404400)
,p_name=>'P96_OWNERSHIP'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404389)
,p_prompt=>'Ownership'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Knowledge Manager;KM_OWNED,Application;APP_OWNED,External;EXTERNAL,APEX Tool;APEX_OWNED'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Ownership -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404399)
,p_name=>'P96_SOURCE_CODE'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404389)
,p_prompt=>'Source'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'select source_name d, source_code r from xxme_ai_km_sources where is_enabled=''Y'' order by source_name'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Sources -'
,p_cHeight=>1
,p_colspan=>3
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404402)
,p_name=>'P96_STATUS'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404389)
,p_prompt=>'Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Active;ACTIVE,Retired;RETIRED'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- All Statuses -'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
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
,p_autocomplete_on_off=>'OFF'
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
,p_page_component_map=>'25'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404491)
,p_plug_name=>'Draft Difference and Preview'
,p_static_id=>'draft-difference-preview'
,p_title=>'Draft Difference and Preview'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'    l_effective_title varchar2(500);',
'    l_effective       clob;',
'    l_draft_title     varchar2(500);',
'    l_draft           clob;',
'begin',
'    if :P97_ITEM_ID is not null then',
'        begin',
'            select title, content into l_effective_title, l_effective',
'              from xxme_ai_km_effective_v where item_id = :P97_ITEM_ID;',
'        exception when no_data_found then null; end;',
'    end if;',
'    if :P97_REVISION_ID is not null then',
'        begin',
'            select title, content into l_draft_title, l_draft',
'              from xxme_ai_km_revisions',
'             where revision_id = :P97_REVISION_ID',
'               and item_id = :P97_ITEM_ID;',
'        exception when no_data_found then null; end;',
'    end if;',
'    sys.htp.prn(''<div class="row"><div class="col col-6"><h3>Effective revision</h3><pre class="km-diff">''||',
'        apex_escape.html(nvl(l_effective_title,''No effective revision'')||chr(10)||dbms_lob.substr(l_effective,30000,1))||''</pre></div>'');',
'    sys.htp.prn(''<div class="col col-6"><h3>Working draft</h3><pre class="km-diff">''||',
'        apex_escape.html(nvl(l_draft_title,''No saved draft'')||chr(10)||dbms_lob.substr(l_draft,30000,1))||''</pre></div></div>'');',
'end;',
''))
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404492)
,p_plug_name=>'Draft Editor'
,p_static_id=>'draft-editor'
,p_title=>'Draft Editor'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>40
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>':P97_CAN_EDIT = ''Y'''
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404490)
,p_plug_name=>'Effective Knowledge'
,p_static_id=>'effective-knowledge-preview'
,p_title=>'Effective Knowledge'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'    l_title   varchar2(500);',
'    l_content clob;',
'begin',
'    if :P97_ITEM_ID is null then',
'        sys.htp.prn(''<p class="u-textMuted">The effective preview will be available after this draft is published.</p>'');',
'    else',
'      select title, content into l_title, l_content',
'        from xxme_ai_km_effective_v',
'       where item_id = :P97_ITEM_ID;',
'      sys.htp.prn(''<h3>''||apex_escape.html(l_title)||''</h3><pre class="km-preview">''||apex_escape.html(dbms_lob.substr(l_content,32000,1))||''</pre>'');',
'    end if;',
'exception',
'    when no_data_found then',
'        sys.htp.prn(''<p class="u-textMuted">No effective published revision is available.</p>'');',
'end;',
''))
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404489)
,p_plug_name=>'Knowledge Summary'
,p_static_id=>'knowledge-summary'
,p_title=>'Knowledge Summary'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'    procedure outp(p_text varchar2) is begin sys.htp.prn(p_text); end;',
'begin',
'    if :P97_MODE = ''NEW'' then',
'        outp(''<div class="t-Alert t-Alert--info"><div class="t-Alert-body"><strong>Teach new knowledge.</strong> New items are created as human-readable Knowledge Manager drafts. No vector is exposed or activated until the governed publish workflow s'
||'ucceeds.</div></div>'');',
'    else',
'      for r in (',
'        select k.*, i.created_by, i.created_on',
'          from xxme_ai_km_effective_v k',
'          join xxme_ai_km_items i on i.item_id = k.item_id',
'         where k.item_id = :P97_ITEM_ID',
'    ) loop',
'        outp(''<dl class="t-AVPList t-AVPList--leftAligned">'');',
'        outp(''<dt>Source</dt><dd>''||apex_escape.html(r.source_name||'' (''||r.source_code||'')'')||''</dd>'');',
'        outp(''<dt>Ownership / Editability</dt><dd>''||apex_escape.html(r.ownership_code||'' / ''||r.edit_mode)||''</dd>'');',
'        outp(''<dt>Status / Mandatory / Version</dt><dd>''||apex_escape.html(r.lifecycle_status||'' / ''||r.is_mandatory||'' / ''||r.version_no)||''</dd>'');',
'        outp(''<dt>Embedding</dt><dd>''||apex_escape.html(r.embedding_status||'' / ''||nvl(r.embedding_model,''-'')||'' / ''||nvl(to_char(r.embedded_on,''YYYY-MM-DD HH24:MI:SS TZH:TZM''),''-'') )||''</dd>'');',
'        outp(''<dt>Created</dt><dd>''||apex_escape.html(r.created_by||'' / ''||to_char(r.created_on,''YYYY-MM-DD HH24:MI:SS TZH:TZM''))||''</dd>'');',
'        outp(''<dt>Last Updated</dt><dd>''||apex_escape.html(r.updated_by||'' / ''||to_char(r.updated_on,''YYYY-MM-DD HH24:MI:SS TZH:TZM''))||''</dd>'');',
'        outp(''<dt>Published</dt><dd>''||apex_escape.html(nvl(r.published_by,''-'')||'' / ''||nvl(to_char(r.published_on,''YYYY-MM-DD HH24:MI:SS TZH:TZM''),''-''))||''</dd>'');',
'        outp(''</dl>'');',
'        if r.edit_mode = ''TOOL_DEFINITION'' then',
'            outp(''<div class="t-Alert t-Alert--warning"><div class="t-Alert-body">This APEX agent tool contract is read-only here. Change the corresponding tool definition, then synchronize and re-embed it.</div></div>'');',
'        elsif r.edit_mode = ''OVERRIDE_ONLY'' then',
'            outp(''<div class="t-Alert t-Alert--warning"><div class="t-Alert-body">The authoritative source is externally controlled. It cannot be edited here; use a governed override with explicit provenance and precedence.</div></div>'');',
'        elsif r.edit_mode = ''GOVERNED_SOURCE'' then',
'            outp(''<div class="t-Alert t-Alert--info"><div class="t-Alert-body">Edits create a candidate revision. The authoritative Oracle source must be approved, updated, synchronized, and re-embedded before publication.</div></div>'');',
'        end if;',
'      end loop;',
'    end if;',
'end;',
''))
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1048217221948404493)
,p_plug_name=>'Retirement Action'
,p_static_id=>'retirement-action'
,p_title=>'Retirement Action'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>50
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>'<p>Retiring an item preserves its complete history but removes its active retrieval representation.</p>'
,p_plug_display_condition_type=>'EXPRESSION'
,p_plug_display_when_condition=>':P97_CAN_RETIRE = ''Y'''
,p_plug_display_when_cond2=>'PLSQL'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404509)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404489)
,p_button_name=>'BACK_TO_BROWSE'
,p_static_id=>'back-to-browse'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Back to Browse'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:96:&SESSION.::&DEBUG.:96,RP'
,p_icon_css_classes=>'fa-arrow-left'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404513)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404489)
,p_button_name=>'OPEN_HISTORY'
,p_static_id=>'open-knowledge-history'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Version History and Audit'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:99:&SESSION.::&DEBUG.:99,RP:P99_ITEM_ID:&P97_ITEM_ID.'
,p_button_condition=>'P97_ITEM_ID'
,p_button_condition_type=>'ITEM_IS_NOT_NULL'
,p_icon_css_classes=>'fa-history'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404512)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404489)
,p_button_name=>'OPEN_TEST_PUBLISH'
,p_static_id=>'open-test-publish'
,p_show_as_disabled=>false
,p_button_action=>'REDIRECT_PAGE'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Test and Publish'
,p_button_position=>'CREATE'
,p_button_redirect_url=>'f?p=&APP_ID.:98:&SESSION.::&DEBUG.:98,RP:P98_ITEM_ID,P98_REVISION_ID:&P97_ITEM_ID.,&P97_REVISION_ID.'
,p_button_condition=>'P97_REVISION_ID'
,p_button_condition_type=>'ITEM_IS_NOT_NULL'
,p_icon_css_classes=>'fa-flask'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404511)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404493)
,p_button_name=>'RETIRE_ITEM'
,p_static_id=>'retire-item'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--danger'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Retire Knowledge Item'
,p_button_position=>'CREATE'
,p_confirm_message=>'Retire this knowledge item and deactivate its current retrieval representation? Version and audit history will be retained.'
,p_confirm_style=>'danger'
,p_icon_css_classes=>'fa-archive'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1048217221948404510)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_button_name=>'SAVE_DRAFT'
,p_static_id=>'save-draft'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Save Draft'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-save'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404504)
,p_name=>'P97_CAN_EDIT'
,p_item_sequence=>60
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404505)
,p_name=>'P97_CAN_RETIRE'
,p_item_sequence=>70
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404540)
,p_name=>'P97_CLOSE_IMPACT'
,p_is_required=>true
,p_item_sequence=>120
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Close Impact'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_colspan=>3
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404539)
,p_name=>'P97_CONDITION_TYPE'
,p_is_required=>true
,p_item_sequence=>110
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Condition Type'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404523)
,p_name=>'P97_CONTENT'
,p_is_required=>true
,p_item_sequence=>50
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Human-Readable Knowledge'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>80
,p_cHeight=>18
,p_colspan=>12
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'Y',
  'character_counter', 'Y',
  'resizable', 'Y',
  'trim_spaces', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404542)
,p_name=>'P97_DISPLAY_SEQUENCE'
,p_is_required=>true
,p_item_sequence=>140
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Display Sequence'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_NUMBER_FIELD'
,p_cSize=>10
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'number_alignment', 'left',
  'virtual_keyboard', 'decimal')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404520)
,p_name=>'P97_DOMAIN_NAME'
,p_is_required=>true
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Domain'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404506)
,p_name=>'P97_EDIT_MODE'
,p_item_sequence=>80
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404543)
,p_name=>'P97_ENABLED_FLAG'
,p_is_required=>true
,p_item_sequence=>150
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Enabled'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Yes;Y,No;N'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404525)
,p_name=>'P97_IS_MANDATORY'
,p_is_required=>true
,p_item_sequence=>70
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_item_default=>'N'
,p_prompt=>'Mandatory'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:No;N,Yes;Y'
,p_cHeight=>1
,p_colspan=>3
,p_read_only_when=>'P97_EDIT_MODE'
,p_read_only_when2=>'GOVERNED_SOURCE'
,p_read_only_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404499)
,p_name=>'P97_ITEM_ID'
,p_item_sequence=>10
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404502)
,p_name=>'P97_ITEM_LOCK_VERSION'
,p_item_sequence=>40
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404521)
,p_name=>'P97_KNOWLEDGE_TYPE'
,p_is_required=>true
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Knowledge Type'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404524)
,p_name=>'P97_METADATA_JSON'
,p_item_sequence=>60
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404500)
,p_name=>'P97_MODE'
,p_item_sequence=>20
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404526)
,p_name=>'P97_PRIORITY'
,p_is_required=>true
,p_item_sequence=>80
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_item_default=>'50'
,p_prompt=>'Priority'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_NUMBER_FIELD'
,p_cSize=>10
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_read_only_when=>'P97_EDIT_MODE'
,p_read_only_when2=>'GOVERNED_SOURCE'
,p_read_only_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'number_alignment', 'right',
  'virtual_keyboard', 'text')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404541)
,p_name=>'P97_PRIORITY_ELIGIBLE'
,p_is_required=>true
,p_item_sequence=>130
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Priority Eligible'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Yes;Y,No;N'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404528)
,p_name=>'P97_QUESTION_SCOPE'
,p_is_required=>true
,p_item_sequence=>100
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Question Scope'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404501)
,p_name=>'P97_REVISION_ID'
,p_item_sequence=>30
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404503)
,p_name=>'P97_REVISION_LOCK_VERSION'
,p_item_sequence=>50
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'Y')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404527)
,p_name=>'P97_RULE_CODE'
,p_item_sequence=>90
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Rule Code'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>30
,p_colspan=>4
,p_display_when=>'P97_EDIT_MODE'
,p_display_when2=>'GOVERNED_SOURCE'
,p_display_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_read_only_when_type=>'ALWAYS'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404519)
,p_name=>'P97_SOURCE_KEY'
,p_is_required=>true
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Source Key'
,p_placeholder=>'Stable human-readable key'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>50
,p_colspan=>4
,p_read_only_when=>'P97_EDIT_MODE'
,p_read_only_when2=>'GOVERNED_SOURCE'
,p_read_only_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1048217221948404522)
,p_name=>'P97_TITLE'
,p_is_required=>true
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(1048217221948404492)
,p_prompt=>'Title'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXT_FIELD'
,p_cSize=>80
,p_colspan=>12
,p_read_only_when=>'P97_EDIT_MODE'
,p_read_only_when2=>'GOVERNED_SOURCE'
,p_read_only_when_type=>'VAL_OF_ITEM_IN_COND_EQ_COND2'
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'disabled', 'N',
  'submit_when_enter_pressed', 'N',
  'subtype', 'TEXT',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1048217221948404529)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Load Knowledge Workspace'
,p_static_id=>'load-knowledge-workspace'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'    l_authorized boolean := false;',
'    l_edit_mode  xxme_ai_km_items.edit_mode%type;',
'    l_status     xxme_ai_km_items.lifecycle_status%type;',
'begin',
'    :P97_CAN_EDIT := ''N'';',
'    :P97_CAN_RETIRE := ''N'';',
'    if :P97_MODE = ''NEW'' then',
'        :P97_EDIT_MODE := ''DIRECT'';',
'        :P97_SOURCE_KEY := null;',
'        :P97_DOMAIN_NAME := ''MONTH_END'';',
'        :P97_KNOWLEDGE_TYPE := ''POLICY'';',
'        :P97_TITLE := null;',
'        :P97_CONTENT := null;',
'        :P97_METADATA_JSON := null;',
'        :P97_IS_MANDATORY := ''N'';',
'        :P97_PRIORITY := 50;',
'        if l_authorized then :P97_CAN_EDIT := ''Y''; end if;',
'        return;',
'    end if;',
'    if :P97_ITEM_ID is null then',
'        raise_application_error(-20120,''Knowledge item is required.'');',
'    end if;',
'    select i.source_key, i.source_locator, i.domain_name, i.knowledge_type, i.lock_version,',
'           i.edit_mode, i.lifecycle_status',
'      into :P97_SOURCE_KEY, :P97_RULE_CODE, :P97_DOMAIN_NAME, :P97_KNOWLEDGE_TYPE, :P97_ITEM_LOCK_VERSION,',
'           l_edit_mode, l_status',
'      from xxme_ai_km_items i',
'     where i.item_id = :P97_ITEM_ID;',
'    begin',
'        select revision_id, lock_version, title, content, metadata_json, is_mandatory, priority',
'          into :P97_REVISION_ID, :P97_REVISION_LOCK_VERSION, :P97_TITLE, :P97_CONTENT,',
'               :P97_METADATA_JSON, :P97_IS_MANDATORY, :P97_PRIORITY',
'          from (',
'              select r.*',
'                from xxme_ai_km_revisions r',
'               where r.item_id = :P97_ITEM_ID',
'                 and r.revision_state in (''DRAFT'',''FAILED'')',
'               order by r.version_no desc',
'          )',
'         where rownum = 1;',
'    exception',
'        when no_data_found then',
'            :P97_REVISION_ID := null;',
'            :P97_REVISION_LOCK_VERSION := null;',
'            select title, content, metadata_json, is_mandatory, priority',
'              into :P97_TITLE, :P97_CONTENT, :P97_METADATA_JSON, :P97_IS_MANDATORY, :P97_PRIORITY',
'              from xxme_ai_km_effective_v',
'             where item_id = :P97_ITEM_ID;',
'    end;',
'    :P97_EDIT_MODE := l_edit_mode;',
'    if l_edit_mode = ''GOVERNED_SOURCE'' then',
'        :P97_QUESTION_SCOPE := json_value(:P97_METADATA_JSON,''$.question_scope'' returning varchar2(30) null on error);',
'        :P97_CONDITION_TYPE := json_value(:P97_METADATA_JSON,''$.condition_type'' returning varchar2(60) null on error);',
'        :P97_CLOSE_IMPACT := json_value(:P97_METADATA_JSON,''$.close_impact'' returning varchar2(30) null on error);',
'        :P97_PRIORITY_ELIGIBLE := json_value(:P97_METADATA_JSON,''$.priority_eligible'' returning varchar2(1) null on error);',
'        :P97_DISPLAY_SEQUENCE := json_value(:P97_METADATA_JSON,''$.display_sequence'' returning number null on error);',
'        :P97_ENABLED_FLAG := json_value(:P97_METADATA_JSON,''$.enabled_flag'' returning varchar2(1) null on error);',
'    end if;',
'    if l_authorized and l_status = ''ACTIVE'' and l_edit_mode in (''DIRECT'',''GOVERNED_SOURCE'') then',
'        :P97_CAN_EDIT := ''Y'';',
'        if l_edit_mode = ''DIRECT'' then :P97_CAN_RETIRE := ''Y''; end if;',
'    end if;',
'end;',
''))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>981170000000000740
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1048217221948404531)
,p_process_sequence=>30
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Retire Knowledge Item'
,p_static_id=>'retire-knowledge-item'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'begin',
'    raise_application_error(-20123,''AI administration is disabled pending App 400 role integration.'');',
'    xxme_ai_km_pkg.retire_item(',
'        p_item_id               => :P97_ITEM_ID,',
'        p_expected_lock_version => :P97_ITEM_LOCK_VERSION',
'    );',
'    commit;',
'    apex_application.g_print_success_message := ''Knowledge item retired; history is retained and active retrieval is disabled.'';',
'end;',
''))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1048217221948404511)
,p_internal_uid=>981170000000000742
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1048217221948404530)
,p_process_sequence=>20
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Save Knowledge Draft'
,p_static_id=>'save-knowledge-draft'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'    l_item_id     number;',
'    l_revision_id number;',
'    l_request_id  number;',
'    l_request_count number;',
'    l_metadata    clob;',
'    l_edit_mode   xxme_ai_km_items.edit_mode%type;',
'    l_status      xxme_ai_km_items.lifecycle_status%type;',
'begin',
'    raise_application_error(-20121,''AI administration is disabled pending App 400 role integration.'');',
'    if :P97_MODE = ''NEW'' then',
'        l_metadata := :P97_METADATA_JSON;',
'        xxme_ai_km_pkg.create_curated_item(',
'            p_source_key        => :P97_SOURCE_KEY,',
'            p_domain_name       => :P97_DOMAIN_NAME,',
'            p_knowledge_type    => :P97_KNOWLEDGE_TYPE,',
'            p_title             => :P97_TITLE,',
'            p_content           => :P97_CONTENT,',
'            p_metadata_json     => l_metadata,',
'            p_is_mandatory      => :P97_IS_MANDATORY,',
'            p_priority          => :P97_PRIORITY,',
'            p_overrides_item_id => null,',
'            p_item_id           => l_item_id,',
'            p_revision_id       => l_revision_id',
'        );',
'        :P97_ITEM_ID := l_item_id;',
'        :P97_REVISION_ID := l_revision_id;',
'        :P97_MODE := null;',
'    else',
'        select edit_mode, lifecycle_status into l_edit_mode, l_status',
'          from xxme_ai_km_items where item_id = :P97_ITEM_ID;',
'        if l_status <> ''ACTIVE'' or l_edit_mode not in (''DIRECT'',''GOVERNED_SOURCE'') then',
'            raise_application_error(-20122,''This knowledge source is read-only in Knowledge Manager.'');',
'        end if;',
'        if l_edit_mode = ''GOVERNED_SOURCE'' then',
'            l_metadata := json_object(',
'                ''rule_code'' value :P97_RULE_CODE,',
'                ''question_scope'' value :P97_QUESTION_SCOPE,',
'                ''condition_type'' value :P97_CONDITION_TYPE,',
'                ''close_impact'' value :P97_CLOSE_IMPACT,',
'                ''priority_eligible'' value :P97_PRIORITY_ELIGIBLE,',
'                ''display_sequence'' value to_number(:P97_DISPLAY_SEQUENCE),',
'                ''enabled_flag'' value :P97_ENABLED_FLAG returning clob);',
'        else',
'            l_metadata := :P97_METADATA_JSON;',
'        end if;',
'        if :P97_REVISION_ID is null then',
'            xxme_ai_km_pkg.create_draft(',
'                p_item_id               => :P97_ITEM_ID,',
'                p_expected_lock_version => :P97_ITEM_LOCK_VERSION,',
'                p_title                 => :P97_TITLE,',
'                p_content               => :P97_CONTENT,',
'                p_metadata_json         => l_metadata,',
'                p_is_mandatory          => :P97_IS_MANDATORY,',
'                p_priority              => :P97_PRIORITY,',
'                p_revision_id           => l_revision_id',
'            );',
'            :P97_REVISION_ID := l_revision_id;',
'        else',
'            xxme_ai_km_pkg.update_draft(',
'                p_revision_id            => :P97_REVISION_ID,',
'                p_expected_revision_lock => :P97_REVISION_LOCK_VERSION,',
'                p_title                  => :P97_TITLE,',
'                p_content                => :P97_CONTENT,',
'                p_metadata_json          => l_metadata,',
'                p_is_mandatory           => :P97_IS_MANDATORY,',
'                p_priority               => :P97_PRIORITY',
'            );',
'        end if;',
'        l_revision_id := :P97_REVISION_ID;',
'        if l_edit_mode = ''GOVERNED_SOURCE'' then',
'            select count(*) into l_request_count',
'              from xxme_ai_km_source_requests',
'             where candidate_revision_id = l_revision_id',
'               and request_state in (''SUBMITTED'',''APPROVED'',''APPLYING'',''SYNCED'');',
'            if l_request_count = 0 then',
'                xxme_ai_km_pkg.create_source_request(',
'                    p_item_id => :P97_ITEM_ID,',
'                    p_candidate_revision_id => l_revision_id,',
'                    p_idempotency_key => lower(rawtohex(sys_guid())),',
'                    p_requested_change => to_clob(''Structured Knowledge Manager update for Oracle rule ''||:P97_RULE_CODE),',
'                    p_request_id => l_request_id);',
'            end if;',
'        end if;',
'    end if;',
'    commit;',
'    apex_application.g_print_success_message := ''Draft saved. Validate, test, and publish it through the governed activation workflow.'';',
'end;',
''))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1048217221948404510)
,p_internal_uid=>981170000000000741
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
,p_autocomplete_on_off=>'OFF'
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
,p_page_component_map=>'03'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1078217221948404790)
,p_plug_name=>'Candidate Readiness'
,p_static_id=>'km-candidate-readiness'
,p_title=>'Candidate Readiness'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal"><div class="t-Alert-wrap">',
'<div class="t-Alert-icon"><span class="t-Icon fa fa-flask" aria-hidden="true"></span></div>',
'<div class="t-Alert-content">Prepare and test the human-readable candidate before publication. Vectors are never displayed. The currently published revision remains active until publication succeeds.</div>',
'</div></div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1078217221948404799)
,p_name=>'Candidate Summary'
,p_static_id=>'km-candidate-summary'
,p_title=>'Candidate Summary'
,p_template=>2103954283454391425
,p_display_sequence=>20
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select r.version_no, r.title, r.revision_state, r.validation_status,',
'       r.validation_message, r.is_mandatory, r.priority,',
'       s.source_name, i.edit_mode,',
'       (select count(*) from xxme_ai_km_chunks c where c.revision_id=r.revision_id) chunk_count,',
'       (select count(*) from xxme_ai_km_tests t where t.revision_id=r.revision_id and t.is_required=''Y'' and t.test_status=''PASSED'') required_passed,',
'       (select count(*) from xxme_ai_km_tests t where t.revision_id=r.revision_id and t.is_required=''Y'' and t.test_status=''FAILED'') required_failed',
'  from xxme_ai_km_revisions r',
'  join xxme_ai_km_items i on i.item_id=r.item_id',
'  join xxme_ai_km_sources s on s.source_id=i.source_id',
' where r.revision_id=:P98_REVISION_ID',
'   and r.item_id=:P98_ITEM_ID'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P98_ITEM_ID,P98_REVISION_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>5
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404809)
,p_query_column_id=>10
,p_column_alias=>'CHUNK_COUNT'
,p_column_display_sequence=>100
,p_column_heading=>'Chunks'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404808)
,p_query_column_id=>9
,p_column_alias=>'EDIT_MODE'
,p_column_display_sequence=>90
,p_column_heading=>'Edit Mode'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404805)
,p_query_column_id=>6
,p_column_alias=>'IS_MANDATORY'
,p_column_display_sequence=>60
,p_column_heading=>'Mandatory'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404806)
,p_query_column_id=>7
,p_column_alias=>'PRIORITY'
,p_column_display_sequence=>70
,p_column_heading=>'Priority'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404811)
,p_query_column_id=>12
,p_column_alias=>'REQUIRED_FAILED'
,p_column_display_sequence=>120
,p_column_heading=>'Required Failed'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404810)
,p_query_column_id=>11
,p_column_alias=>'REQUIRED_PASSED'
,p_column_display_sequence=>110
,p_column_heading=>'Required Passed'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404802)
,p_query_column_id=>3
,p_column_alias=>'REVISION_STATE'
,p_column_display_sequence=>30
,p_column_heading=>'State'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404807)
,p_query_column_id=>8
,p_column_alias=>'SOURCE_NAME'
,p_column_display_sequence=>80
,p_column_heading=>'Source'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404801)
,p_query_column_id=>2
,p_column_alias=>'TITLE'
,p_column_display_sequence=>20
,p_column_heading=>'Title'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404804)
,p_query_column_id=>5
,p_column_alias=>'VALIDATION_MESSAGE'
,p_column_display_sequence=>50
,p_column_heading=>'Validation Message'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404803)
,p_query_column_id=>4
,p_column_alias=>'VALIDATION_STATUS'
,p_column_display_sequence=>40
,p_column_heading=>'Validation'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404800)
,p_query_column_id=>1
,p_column_alias=>'VERSION_NO'
,p_column_display_sequence=>10
,p_column_heading=>'Version'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1078217221948404839)
,p_name=>'Persisted Test Evidence'
,p_static_id=>'km-persisted-test-evidence'
,p_title=>'Persisted Test Evidence'
,p_template=>2103954283454391425
,p_display_sequence=>50
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select test_id, dbms_lob.substr(question,1000,1) question,',
'       expected_text, is_required, test_status, top_k,',
'       json_value(result_json,''$[0].title'' returning varchar2(500) null on error) top_result_title,',
'       json_value(result_json,''$[0].content'' returning varchar2(1000) null on error) top_result_content,',
'       json_value(result_json,''$[0].similarity'' returning number null on error) top_similarity,',
'       error_message, run_by, run_on',
'  from xxme_ai_km_tests',
' where revision_id=:P98_REVISION_ID',
' order by run_on desc, test_id desc'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P98_REVISION_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>50
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404849)
,p_query_column_id=>10
,p_column_alias=>'ERROR_MESSAGE'
,p_column_display_sequence=>100
,p_column_heading=>'Error'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404842)
,p_query_column_id=>3
,p_column_alias=>'EXPECTED_TEXT'
,p_column_display_sequence=>30
,p_column_heading=>'Expected Outcome'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404843)
,p_query_column_id=>4
,p_column_alias=>'IS_REQUIRED'
,p_column_display_sequence=>40
,p_column_heading=>'Required'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404841)
,p_query_column_id=>2
,p_column_alias=>'QUESTION'
,p_column_display_sequence=>20
,p_column_heading=>'Question'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404850)
,p_query_column_id=>11
,p_column_alias=>'RUN_BY'
,p_column_display_sequence=>110
,p_column_heading=>'Run By'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404851)
,p_query_column_id=>12
,p_column_alias=>'RUN_ON'
,p_column_display_sequence=>120
,p_column_heading=>'Run On'
,p_column_format=>'DD-MON-YYYY HH24:MI:SS'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404840)
,p_query_column_id=>1
,p_column_alias=>'TEST_ID'
,p_column_display_sequence=>10
,p_column_heading=>'Test'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404844)
,p_query_column_id=>5
,p_column_alias=>'TEST_STATUS'
,p_column_display_sequence=>50
,p_column_heading=>'Result'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404845)
,p_query_column_id=>6
,p_column_alias=>'TOP_K'
,p_column_display_sequence=>60
,p_column_heading=>'Top K'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404847)
,p_query_column_id=>8
,p_column_alias=>'TOP_RESULT_CONTENT'
,p_column_display_sequence=>80
,p_column_heading=>'Top Result Content'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404846)
,p_query_column_id=>7
,p_column_alias=>'TOP_RESULT_TITLE'
,p_column_display_sequence=>70
,p_column_heading=>'Top Result'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404848)
,p_query_column_id=>9
,p_column_alias=>'TOP_SIMILARITY'
,p_column_display_sequence=>90
,p_column_heading=>'Similarity'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1078217221948404819)
,p_name=>'Readable Candidate Chunks'
,p_static_id=>'km-readable-candidate-chunks'
,p_title=>'Readable Candidate Chunks'
,p_template=>2103954283454391425
,p_display_sequence=>30
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select chunk_no, chunk_title, dbms_lob.substr(chunk_content,3200,1) chunk_content,',
'       activation_status, embedding_model, embedded_on, validation_message',
'  from xxme_ai_km_chunks',
' where revision_id=:P98_REVISION_ID',
' order by chunk_no'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P98_REVISION_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>50
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'N'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404823)
,p_query_column_id=>4
,p_column_alias=>'ACTIVATION_STATUS'
,p_column_display_sequence=>40
,p_column_heading=>'Status'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404822)
,p_query_column_id=>3
,p_column_alias=>'CHUNK_CONTENT'
,p_column_display_sequence=>30
,p_column_heading=>'Human-readable Content'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404820)
,p_query_column_id=>1
,p_column_alias=>'CHUNK_NO'
,p_column_display_sequence=>10
,p_column_heading=>'Chunk'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404821)
,p_query_column_id=>2
,p_column_alias=>'CHUNK_TITLE'
,p_column_display_sequence=>20
,p_column_heading=>'Title'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404825)
,p_query_column_id=>6
,p_column_alias=>'EMBEDDED_ON'
,p_column_display_sequence=>60
,p_column_heading=>'Embedded On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404824)
,p_query_column_id=>5
,p_column_alias=>'EMBEDDING_MODEL'
,p_column_display_sequence=>50
,p_column_heading=>'Embedding Model'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1078217221948404826)
,p_query_column_id=>7
,p_column_alias=>'VALIDATION_MESSAGE'
,p_column_display_sequence=>70
,p_column_heading=>'Message'
,p_derived_column=>'N'
,p_include_in_export=>'N'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1078217221948404829)
,p_plug_name=>'Run Representative Test'
,p_static_id=>'km-run-representative-test'
,p_title=>'Run Representative Test'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>40
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>'<p>Ask a representative question and record the expected human-readable outcome. Required tests gate publication.</p>'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1078217221948404890)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1078217221948404790)
,p_button_name=>'PREPARE_CANDIDATE'
,p_static_id=>'prepare-km-candidate'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Prepare Candidate'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-cogs'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1078217221948404892)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(1078217221948404790)
,p_button_name=>'PUBLISH_REVISION'
,p_static_id=>'publish-km-revision'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--success'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Publish Revision'
,p_button_position=>'CREATE'
,p_confirm_message=>'Publish this tested revision and atomically replace the active retrieval representation?'
,p_confirm_style=>'warning'
,p_icon_css_classes=>'fa-check'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1078217221948404891)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(1078217221948404829)
,p_button_name=>'RUN_TEST'
,p_static_id=>'run-km-test'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Run and Save Test'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-play'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404903)
,p_name=>'P98_EXPECTED_TEXT'
,p_is_required=>true
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(1078217221948404829)
,p_prompt=>'Expected Human-readable Outcome'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>80
,p_cMaxlength=>1000
,p_cHeight=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'N',
  'character_counter', 'N',
  'resizable', 'Y',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404904)
,p_name=>'P98_IS_REQUIRED'
,p_is_required=>true
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(1078217221948404829)
,p_item_default=>'Y'
,p_prompt=>'Publication Gate'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Required;Y,Informational;N'
,p_cHeight=>1
,p_colspan=>3
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404900)
,p_name=>'P98_ITEM_ID'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(1078217221948404790)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404902)
,p_name=>'P98_QUESTION'
,p_is_required=>true
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(1078217221948404829)
,p_prompt=>'Representative Question'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_TEXTAREA'
,p_cSize=>80
,p_cHeight=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'auto_height', 'N',
  'character_counter', 'N',
  'resizable', 'Y',
  'trim_spaces', 'BOTH')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404901)
,p_name=>'P98_REVISION_ID'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(1078217221948404790)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1078217221948404905)
,p_name=>'P98_TOP_K'
,p_is_required=>true
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(1078217221948404829)
,p_item_default=>'5'
,p_prompt=>'Top Results'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_NUMBER_FIELD'
,p_cSize=>5
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'number_alignment', 'right',
  'virtual_keyboard', 'numeric')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1078217221948404990)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Prepare Knowledge Candidate'
,p_static_id=>'prepare-knowledge-candidate'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_count number;',
'begin',
'  raise_application_error(-20200,''AI administration is disabled pending App 400 role integration.'');',
'  select count(*) into l_count from xxme_ai_km_revisions where revision_id=:P98_REVISION_ID and item_id=:P98_ITEM_ID;',
'  if l_count<>1 then raise_application_error(-20205,''The selected revision does not belong to this knowledge item.''); end if;',
'  xxme_ai_km_pkg.prepare_revision(:P98_REVISION_ID);',
'  commit;',
'  apex_application.g_print_success_message:=''Candidate validated, chunked, and embedded.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1078217221948404890)
,p_internal_uid=>1014353499250103268
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1078217221948404992)
,p_process_sequence=>30
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Publish Tested Knowledge Revision'
,p_static_id=>'publish-tested-knowledge-revision'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_count number;',
'begin',
'  raise_application_error(-20204,''AI administration is disabled pending App 400 role integration.'');',
'  select count(*) into l_count from xxme_ai_km_revisions where revision_id=:P98_REVISION_ID and item_id=:P98_ITEM_ID;',
'  if l_count<>1 then raise_application_error(-20205,''The selected revision does not belong to this knowledge item.''); end if;',
'  xxme_ai_km_pkg.publish_revision(:P98_REVISION_ID);',
'  commit;',
'  apex_application.g_print_success_message:=''Knowledge revision published and activated.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1078217221948404892)
,p_internal_uid=>1014353499250103270
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1078217221948404991)
,p_process_sequence=>20
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Run Persisted Knowledge Test'
,p_static_id=>'run-persisted-knowledge-test'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_test_id number; l_count number;',
'begin',
'  raise_application_error(-20201,''AI administration is disabled pending App 400 role integration.'');',
'  select count(*) into l_count from xxme_ai_km_revisions where revision_id=:P98_REVISION_ID and item_id=:P98_ITEM_ID;',
'  if l_count<>1 then raise_application_error(-20205,''The selected revision does not belong to this knowledge item.''); end if;',
'  if :P98_QUESTION is null or :P98_EXPECTED_TEXT is null then raise_application_error(-20202,''Question and expected outcome are required.''); end if;',
'  if to_number(:P98_TOP_K default null on conversion error) not between 1 and 12 then raise_application_error(-20203,''Top Results must be from 1 through 12.''); end if;',
'  xxme_ai_km_pkg.run_revision_test(',
'    p_revision_id=>:P98_REVISION_ID, p_question=>:P98_QUESTION,',
'    p_expected_text=>:P98_EXPECTED_TEXT, p_is_required=>:P98_IS_REQUIRED,',
'    p_top_k=>to_number(:P98_TOP_K), p_test_id=>l_test_id);',
'  commit;',
'  apex_application.g_print_success_message:=''Test ''||l_test_id||'' completed and saved.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1078217221948404891)
,p_internal_uid=>1014353499250103269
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
,p_name=>'Knowledge History and Source Requests'
,p_alias=>'KNOWLEDGE-HISTORY-SOURCE-REQUESTS'
,p_step_title=>'Knowledge History and Source Requests'
,p_autocomplete_on_off=>'OFF'
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_required_patch=>wwv_flow_imp.id(1026514276929100661)
,p_protection_level=>'C'
,p_page_component_map=>'03'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1088217221948404859)
,p_name=>'Audit Timeline'
,p_static_id=>'km-audit-timeline'
,p_title=>'Audit Timeline'
,p_template=>2103954283454391425
,p_display_sequence=>50
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select e.event_type, r.version_no, e.from_state, e.to_state, e.event_by, e.event_on',
'  from xxme_ai_km_events e',
'  left join xxme_ai_km_revisions r on r.revision_id=e.revision_id',
' where e.item_id=:P99_ITEM_ID',
' order by e.event_on desc, e.event_id desc'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P99_ITEM_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>100
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'Y'
,p_csv_output_link_text=>'Download'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404864)
,p_query_column_id=>5
,p_column_alias=>'EVENT_BY'
,p_column_display_sequence=>50
,p_column_heading=>'By'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404865)
,p_query_column_id=>6
,p_column_alias=>'EVENT_ON'
,p_column_display_sequence=>60
,p_column_heading=>'On'
,p_column_format=>'DD-MON-YYYY HH24:MI:SS'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404860)
,p_query_column_id=>1
,p_column_alias=>'EVENT_TYPE'
,p_column_display_sequence=>10
,p_column_heading=>'Event'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404862)
,p_query_column_id=>3
,p_column_alias=>'FROM_STATE'
,p_column_display_sequence=>30
,p_column_heading=>'From'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404863)
,p_query_column_id=>4
,p_column_alias=>'TO_STATE'
,p_column_display_sequence=>40
,p_column_heading=>'To'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404861)
,p_query_column_id=>2
,p_column_alias=>'VERSION_NO'
,p_column_display_sequence=>20
,p_column_heading=>'Version'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(1088217221948404790)
,p_plug_name=>'History Actions'
,p_static_id=>'km-history-actions'
,p_title=>'History Actions'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--info t-Alert--horizontal"><div class="t-Alert-wrap">',
'<div class="t-Alert-icon"><span class="t-Icon fa fa-history" aria-hidden="true"></span></div>',
'<div class="t-Alert-content">History is immutable. Rollback creates a new draft. Oracle rule requests use the approved source adapter; APEX tool definitions remain read-only here.</div>',
'</div></div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1088217221948404819)
,p_name=>'Persisted Test Evidence'
,p_static_id=>'km-history-tests'
,p_title=>'Persisted Test Evidence'
,p_template=>2103954283454391425
,p_display_sequence=>30
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select t.test_id, r.version_no, dbms_lob.substr(t.question,1000,1) question,',
'       t.expected_text, t.is_required, t.test_status, t.top_k,',
'       json_value(t.result_json,''$[0].title'' returning varchar2(500) null on error) top_result_title,',
'       json_value(t.result_json,''$[0].content'' returning varchar2(1000) null on error) top_result_content,',
'       json_value(t.result_json,''$[0].similarity'' returning number null on error) top_similarity,',
'       t.error_message, t.run_by, t.run_on',
'  from xxme_ai_km_tests t',
'  join xxme_ai_km_revisions r on r.revision_id=t.revision_id',
' where r.item_id=:P99_ITEM_ID',
' order by t.run_on desc, t.test_id desc'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P99_ITEM_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>100
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'Y'
,p_csv_output_link_text=>'Download'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404830)
,p_query_column_id=>11
,p_column_alias=>'ERROR_MESSAGE'
,p_column_display_sequence=>110
,p_column_heading=>'Error'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404823)
,p_query_column_id=>4
,p_column_alias=>'EXPECTED_TEXT'
,p_column_display_sequence=>40
,p_column_heading=>'Expected Outcome'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404824)
,p_query_column_id=>5
,p_column_alias=>'IS_REQUIRED'
,p_column_display_sequence=>50
,p_column_heading=>'Required'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404822)
,p_query_column_id=>3
,p_column_alias=>'QUESTION'
,p_column_display_sequence=>30
,p_column_heading=>'Question'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404831)
,p_query_column_id=>12
,p_column_alias=>'RUN_BY'
,p_column_display_sequence=>120
,p_column_heading=>'Run By'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404832)
,p_query_column_id=>13
,p_column_alias=>'RUN_ON'
,p_column_display_sequence=>130
,p_column_heading=>'Run On'
,p_column_format=>'DD-MON-YYYY HH24:MI:SS'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404820)
,p_query_column_id=>1
,p_column_alias=>'TEST_ID'
,p_column_display_sequence=>10
,p_column_heading=>'Test'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404825)
,p_query_column_id=>6
,p_column_alias=>'TEST_STATUS'
,p_column_display_sequence=>60
,p_column_heading=>'Result'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404826)
,p_query_column_id=>7
,p_column_alias=>'TOP_K'
,p_column_display_sequence=>70
,p_column_heading=>'Top K'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404828)
,p_query_column_id=>9
,p_column_alias=>'TOP_RESULT_CONTENT'
,p_column_display_sequence=>90
,p_column_heading=>'Top Result Content'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404827)
,p_query_column_id=>8
,p_column_alias=>'TOP_RESULT_TITLE'
,p_column_display_sequence=>80
,p_column_heading=>'Top Result'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404829)
,p_query_column_id=>10
,p_column_alias=>'TOP_SIMILARITY'
,p_column_display_sequence=>100
,p_column_heading=>'Similarity'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404821)
,p_query_column_id=>2
,p_column_alias=>'VERSION_NO'
,p_column_display_sequence=>20
,p_column_heading=>'Version'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1088217221948404799)
,p_name=>'Revision History'
,p_static_id=>'km-revision-history'
,p_title=>'Revision History'
,p_template=>2103954283454391425
,p_display_sequence=>20
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select revision_id, version_no, revision_state, title, is_mandatory, priority,',
'       validation_status, validation_message, source_version, source_synced_on,',
'       created_by, created_on, published_by, published_on, rollback_of_revision_id',
'  from xxme_ai_km_revisions',
' where item_id=:P99_ITEM_ID',
' order by version_no desc'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P99_ITEM_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>100
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'Y'
,p_csv_output_link_text=>'Download'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404810)
,p_query_column_id=>11
,p_column_alias=>'CREATED_BY'
,p_column_display_sequence=>110
,p_column_heading=>'Created By'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404811)
,p_query_column_id=>12
,p_column_alias=>'CREATED_ON'
,p_column_display_sequence=>120
,p_column_heading=>'Created On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404804)
,p_query_column_id=>5
,p_column_alias=>'IS_MANDATORY'
,p_column_display_sequence=>50
,p_column_heading=>'Mandatory'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404805)
,p_query_column_id=>6
,p_column_alias=>'PRIORITY'
,p_column_display_sequence=>60
,p_column_heading=>'Priority'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404812)
,p_query_column_id=>13
,p_column_alias=>'PUBLISHED_BY'
,p_column_display_sequence=>130
,p_column_heading=>'Published By'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404813)
,p_query_column_id=>14
,p_column_alias=>'PUBLISHED_ON'
,p_column_display_sequence=>140
,p_column_heading=>'Published On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404800)
,p_query_column_id=>1
,p_column_alias=>'REVISION_ID'
,p_column_display_sequence=>10
,p_column_heading=>'Revision'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404802)
,p_query_column_id=>3
,p_column_alias=>'REVISION_STATE'
,p_column_display_sequence=>30
,p_column_heading=>'State'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404814)
,p_query_column_id=>15
,p_column_alias=>'ROLLBACK_OF_REVISION_ID'
,p_column_display_sequence=>150
,p_column_heading=>'Rollback Source'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404809)
,p_query_column_id=>10
,p_column_alias=>'SOURCE_SYNCED_ON'
,p_column_display_sequence=>100
,p_column_heading=>'Source Synced'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404808)
,p_query_column_id=>9
,p_column_alias=>'SOURCE_VERSION'
,p_column_display_sequence=>90
,p_column_heading=>'Source Version'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404803)
,p_query_column_id=>4
,p_column_alias=>'TITLE'
,p_column_display_sequence=>40
,p_column_heading=>'Title'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404807)
,p_query_column_id=>8
,p_column_alias=>'VALIDATION_MESSAGE'
,p_column_display_sequence=>80
,p_column_heading=>'Message'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404806)
,p_query_column_id=>7
,p_column_alias=>'VALIDATION_STATUS'
,p_column_display_sequence=>70
,p_column_heading=>'Validation'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404801)
,p_query_column_id=>2
,p_column_alias=>'VERSION_NO'
,p_column_display_sequence=>20
,p_column_heading=>'Version'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_region(
 p_id=>wwv_flow_imp.id(1088217221948404839)
,p_name=>'Source Requests'
,p_static_id=>'km-source-requests'
,p_title=>'Source Requests'
,p_template=>2103954283454391425
,p_display_sequence=>40
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_component_template_options=>'#DEFAULT#:t-Report--altRowsDefault:t-Report--rowHighlight'
,p_source_type=>'NATIVE_SQL_REPORT'
,p_query_type=>'SQL'
,p_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select q.request_id, r.version_no candidate_version, s.source_name, s.source_code,',
'       q.request_state, dbms_lob.substr(q.requested_change,2000,1) requested_change,',
'       q.requested_by, q.requested_on, q.approved_by, q.approved_on,',
'       q.applied_on, q.synced_on, q.error_message,',
'       case when s.source_code=''APEX_TOOL_CONTRACT'' then ''Read-only: update through the APEX tool definition/export workflow''',
'            when s.source_code=''MONTH_END_RULES'' then ''Approved Oracle source adapter''',
'            else ''No in-page source adapter'' end workflow',
'  from xxme_ai_km_source_requests q',
'  join xxme_ai_km_revisions r on r.revision_id=q.candidate_revision_id',
'  join xxme_ai_km_items i on i.item_id=q.item_id',
'  join xxme_ai_km_sources s on s.source_id=i.source_id',
' where q.item_id=:P99_ITEM_ID',
' order by q.requested_on desc, q.request_id desc'))
,p_ajax_enabled=>'Y'
,p_ajax_items_to_submit=>'P99_ITEM_ID'
,p_lazy_loading=>false
,p_query_row_template=>2542081983073888486
,p_query_num_rows=>100
,p_query_options=>'DERIVED_REPORT_COLUMNS'
,p_query_num_rows_type=>'SHOW_ALL'
,p_csv_output=>'Y'
,p_csv_output_link_text=>'Download'
,p_prn_output=>'N'
,p_sort_null=>'L'
,p_plug_query_strip_html=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404850)
,p_query_column_id=>11
,p_column_alias=>'APPLIED_ON'
,p_column_display_sequence=>110
,p_column_heading=>'Applied On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404848)
,p_query_column_id=>9
,p_column_alias=>'APPROVED_BY'
,p_column_display_sequence=>90
,p_column_heading=>'Approved By'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404849)
,p_query_column_id=>10
,p_column_alias=>'APPROVED_ON'
,p_column_display_sequence=>100
,p_column_heading=>'Approved On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404841)
,p_query_column_id=>2
,p_column_alias=>'CANDIDATE_VERSION'
,p_column_display_sequence=>20
,p_column_heading=>'Candidate Version'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404852)
,p_query_column_id=>13
,p_column_alias=>'ERROR_MESSAGE'
,p_column_display_sequence=>130
,p_column_heading=>'Error'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404846)
,p_query_column_id=>7
,p_column_alias=>'REQUESTED_BY'
,p_column_display_sequence=>70
,p_column_heading=>'Requested By'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404845)
,p_query_column_id=>6
,p_column_alias=>'REQUESTED_CHANGE'
,p_column_display_sequence=>60
,p_column_heading=>'Requested Change'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404847)
,p_query_column_id=>8
,p_column_alias=>'REQUESTED_ON'
,p_column_display_sequence=>80
,p_column_heading=>'Requested On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404840)
,p_query_column_id=>1
,p_column_alias=>'REQUEST_ID'
,p_column_display_sequence=>10
,p_column_heading=>'Request'
,p_column_alignment=>'RIGHT'
,p_heading_alignment=>'RIGHT'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404844)
,p_query_column_id=>5
,p_column_alias=>'REQUEST_STATE'
,p_column_display_sequence=>50
,p_column_heading=>'State'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404843)
,p_query_column_id=>4
,p_column_alias=>'SOURCE_CODE'
,p_column_display_sequence=>40
,p_column_heading=>'Source Code'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404842)
,p_query_column_id=>3
,p_column_alias=>'SOURCE_NAME'
,p_column_display_sequence=>30
,p_column_heading=>'Source'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404851)
,p_query_column_id=>12
,p_column_alias=>'SYNCED_ON'
,p_column_display_sequence=>120
,p_column_heading=>'Synced On'
,p_column_format=>'DD-MON-YYYY HH24:MI'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_report_columns(
 p_id=>wwv_flow_imp.id(1088217221948404853)
,p_query_column_id=>14
,p_column_alias=>'WORKFLOW'
,p_column_display_sequence=>140
,p_column_heading=>'Workflow'
,p_derived_column=>'N'
,p_include_in_export=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1088217221948404902)
,p_button_sequence=>30
,p_button_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_button_name=>'APPLY_ORACLE_REQUEST'
,p_static_id=>'apply-km-oracle-request'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--success'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Apply and Synchronize Oracle Rule'
,p_button_position=>'CREATE'
,p_confirm_message=>'Apply this approved change to the authoritative Oracle rule source and synchronize the candidate?'
,p_confirm_style=>'warning'
,p_icon_css_classes=>'fa-database'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1088217221948404901)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_button_name=>'APPROVE_SOURCE_REQUEST'
,p_static_id=>'approve-km-source-request'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Approve Source Request'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-thumbs-up'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1088217221948404900)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_button_name=>'CREATE_ROLLBACK_DRAFT'
,p_static_id=>'create-km-rollback-draft'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Create Rollback Draft'
,p_button_position=>'CREATE'
,p_icon_css_classes=>'fa-undo'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(1088217221948404903)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_button_name=>'RETIRE_DIRECT_ITEM'
,p_static_id=>'retire-km-direct-item'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#:t-Button--danger'
,p_button_template_id=>4075790603270660137
,p_button_image_alt=>'Retire Direct Knowledge'
,p_button_position=>'CREATE'
,p_confirm_message=>'Retire this directly managed knowledge item and deactivate its retrieval representation?'
,p_confirm_style=>'danger'
,p_icon_css_classes=>'fa-archive'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1088217221948404890)
,p_name=>'P99_ITEM_ID'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1088217221948404891)
,p_name=>'P99_ITEM_LOCK_VERSION'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_source=>'select lock_version from xxme_ai_km_items where item_id=:P99_ITEM_ID'
,p_source_type=>'QUERY'
,p_display_as=>'NATIVE_HIDDEN'
,p_protection_level=>'S'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(1088217221948404893)
,p_name=>'P99_REQUEST_ID'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_prompt=>'Source Request'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select ''Request ''||q.request_id||'' - ''||q.request_state||'' - ''||s.source_name d, q.request_id r',
'  from xxme_ai_km_source_requests q join xxme_ai_km_items i on i.item_id=q.item_id join xxme_ai_km_sources s on s.source_id=i.source_id',
' where q.item_id=:P99_ITEM_ID order by q.request_id desc'))
,p_lov_cascade_parent_items=>'P99_ITEM_ID'
,p_ajax_items_to_submit=>'P99_ITEM_ID'
,p_ajax_optimize_refresh=>'Y'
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
 p_id=>wwv_flow_imp.id(1088217221948404892)
,p_name=>'P99_REVISION_ID'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(1088217221948404790)
,p_prompt=>'Historical Revision'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select ''Version ''||version_no||'' - ''||title d, revision_id r',
'  from xxme_ai_km_revisions where item_id=:P99_ITEM_ID order by version_no desc'))
,p_lov_cascade_parent_items=>'P99_ITEM_ID'
,p_ajax_items_to_submit=>'P99_ITEM_ID'
,p_ajax_optimize_refresh=>'Y'
,p_cHeight=>1
,p_colspan=>4
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1088217221948404992)
,p_process_sequence=>30
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Apply Oracle Rule Request'
,p_static_id=>'apply-oracle-rule-request'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_count number;',
'begin',
'  raise_application_error(-20214,''AI administration is disabled pending App 400 role integration.'');',
'  select count(*) into l_count from xxme_ai_km_source_requests q join xxme_ai_km_items i on i.item_id=q.item_id join xxme_ai_km_sources s on s.source_id=i.source_id where q.request_id=:P99_REQUEST_ID and q.item_id=:P99_ITEM_ID and q.request_state=''AP'
||'PROVED'' and s.source_code=''MONTH_END_RULES'';',
'  if l_count<>1 then raise_application_error(-20215,''Only an approved Oracle month-end rule request can be applied here. APEX tool definitions are read-only.''); end if;',
'  xxme_ai_km_pkg.apply_month_end_rule_request(:P99_REQUEST_ID);',
'  commit;',
'  apex_application.g_print_success_message:=''Authoritative Oracle rule updated and candidate synchronized.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1088217221948404902)
,p_internal_uid=>1024353499250103270
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1088217221948404991)
,p_process_sequence=>20
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Approve Source Request'
,p_static_id=>'approve-source-request'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_count number;',
'begin',
'  raise_application_error(-20212,''AI administration is disabled pending App 400 role integration.'');',
'  if :P99_REQUEST_ID is null then raise_application_error(-20213,''Select a source request.''); end if;',
'  select count(*) into l_count from xxme_ai_km_source_requests q join xxme_ai_km_items i on i.item_id=q.item_id join xxme_ai_km_sources s on s.source_id=i.source_id where q.request_id=:P99_REQUEST_ID and q.item_id=:P99_ITEM_ID and q.request_state=''SU'
||'BMITTED'' and s.source_code=''MONTH_END_RULES'';',
'  if l_count<>1 then raise_application_error(-20219,''Only a submitted Oracle month-end rule request can be approved here. APEX tool definitions are read-only.''); end if;',
'  xxme_ai_km_pkg.approve_source_request(:P99_REQUEST_ID);',
'  commit;',
'  apex_application.g_print_success_message:=''Source request approved.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1088217221948404901)
,p_internal_uid=>1024353499250103269
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1088217221948404990)
,p_process_sequence=>10
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Create Rollback Draft'
,p_static_id=>'create-rollback-draft'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_revision_id number; l_count number;',
'begin',
'  raise_application_error(-20210,''AI administration is disabled pending App 400 role integration.'');',
'  if :P99_REVISION_ID is null then raise_application_error(-20211,''Select a historical revision.''); end if;',
'  select count(*) into l_count from xxme_ai_km_items where item_id=:P99_ITEM_ID and edit_mode in (''DIRECT'',''GOVERNED_SOURCE'');',
'  if l_count<>1 then raise_application_error(-20218,''This source is read-only in Knowledge Manager; use its governed source workflow.''); end if;',
'  xxme_ai_km_pkg.create_rollback_draft(:P99_ITEM_ID,:P99_REVISION_ID,:P99_ITEM_LOCK_VERSION,l_revision_id);',
'  commit;',
'  apex_application.g_print_success_message:=''Rollback draft ''||l_revision_id||'' created. It must be prepared, tested, and published.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1088217221948404900)
,p_internal_uid=>1024353499250103268
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(1088217221948404993)
,p_process_sequence=>40
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Retire Direct Knowledge'
,p_static_id=>'retire-direct-knowledge'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare l_count number;',
'begin',
'  raise_application_error(-20216,''AI administration is disabled pending App 400 role integration.'');',
'  select count(*) into l_count from xxme_ai_km_items where item_id=:P99_ITEM_ID and edit_mode=''DIRECT'' and lifecycle_status=''ACTIVE'';',
'  if l_count<>1 then raise_application_error(-20217,''Only active directly managed knowledge can be retired here.''); end if;',
'  xxme_ai_km_pkg.retire_item(:P99_ITEM_ID,:P99_ITEM_LOCK_VERSION);',
'  commit;',
'  apex_application.g_print_success_message:=''Knowledge item retired.'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_process_when_button_id=>wwv_flow_imp.id(1088217221948404903)
,p_internal_uid=>1024353499250103271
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

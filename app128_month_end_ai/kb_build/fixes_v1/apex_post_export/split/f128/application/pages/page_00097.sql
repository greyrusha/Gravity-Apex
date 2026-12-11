prompt --application/pages/page_00097
begin
--   Manifest
--     PAGE: 00097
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
,p_protection_level=>'C'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15335644400670081)
,p_plug_name=>'Bulk Review'
,p_static_id=>'kb-bulk-review'
,p_title=>'Bulk Review'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>15
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_required_role=>wwv_flow_imp.id(18558063129193156)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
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
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="t-Alert t-Alert--warning t-Alert--horizontal">',
'  <div class="t-Alert-wrap">',
'    <div class="t-Alert-icon"><span class="t-Icon fa fa-info-circle" aria-hidden="true"></span></div>',
'    <div class="t-Alert-content">',
'      If this item is published, saving removes it from live search until you publish again.',
'    </div>',
'  </div>',
'</div>'))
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
 p_id=>wwv_flow_imp.id(15335924872670061)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(15335644400670081)
,p_button_name=>'APPLY_BULK_REVIEW'
,p_static_id=>'btn-bulk-review'
,p_show_as_disabled=>false
,p_button_action=>'SUBMIT'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Apply to filtered items'
,p_button_position=>'CREATE'
,p_confirm_message=>'Apply the selected review status and comment to all non-retired items matching the current filters?'
,p_confirm_style=>'warning'
,p_icon_css_classes=>'fa-check-square-o'
,p_grid_new_row=>'Y'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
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
 p_id=>wwv_flow_imp.id(15335891818670078)
,p_name=>'P97_BULK_REVIEW_COMMENT'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15335644400670081)
,p_prompt=>'Comment (Required)'
,p_placeholder=>'Enter review comment to apply to all filtered items'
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
 p_id=>wwv_flow_imp.id(15335720845670078)
,p_name=>'P97_BULK_REVIEW_STATUS'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15335644400670081)
,p_prompt=>'Review Status'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Draft;DRAFT,In Review;IN_REVIEW,Approved;APPROVED,Changes Requested;CHANGES_REQUESTED,Rejected;REJECTED'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'- Select Review Status -'
,p_cHeight=>1
,p_colspan=>4
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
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
 p_id=>wwv_flow_imp.id(15336111408670061)
,p_validation_name=>'Bulk Review Comment Required'
,p_static_id=>'val-bulk-review-comment'
,p_validation_sequence=>110
,p_validation=>'P97_BULK_REVIEW_COMMENT'
,p_validation_type=>'ITEM_NOT_NULL'
,p_error_message=>'Review comment is required for bulk review.'
,p_when_button_pressed=>wwv_flow_imp.id(15335924872670061)
,p_associated_item=>wwv_flow_imp.id(15335891818670078)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
);
wwv_flow_imp_page.create_page_validation(
 p_id=>wwv_flow_imp.id(15336097870670061)
,p_validation_name=>'Bulk Review Status Required'
,p_static_id=>'val-bulk-review-status'
,p_validation_sequence=>100
,p_validation=>':P97_BULK_REVIEW_STATUS in (''DRAFT'',''IN_REVIEW'',''APPROVED'',''CHANGES_REQUESTED'',''REJECTED'')'
,p_validation2=>'PLSQL'
,p_validation_type=>'EXPRESSION'
,p_error_message=>'Select a valid review status for bulk review.'
,p_when_button_pressed=>wwv_flow_imp.id(15335924872670061)
,p_associated_item=>wwv_flow_imp.id(15335720845670078)
,p_error_display_location=>'INLINE_WITH_FIELD_AND_NOTIFICATION'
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
 p_id=>wwv_flow_imp.id(15336216450670060)
,p_process_sequence=>50
,p_process_point=>'AFTER_SUBMIT'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Apply Bulk Review to Filtered Items'
,p_static_id=>'apply-bulk-review'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_updated number := 0;',
'begin',
'  xxme_kb_pkg.set_review_bulk(',
'    p_module             => :P97_FLT_MODULE,',
'    p_knowledge_type     => :P97_FLT_TYPE,',
'    p_source             => :P97_FLT_SOURCE,',
'    p_item_status        => :P97_FLT_ITEM_STATUS,',
'    p_from_review_status => :P97_FLT_REVIEW_STATUS,',
'    p_review_status      => :P97_BULK_REVIEW_STATUS,',
'    p_comment            => :P97_BULK_REVIEW_COMMENT,',
'    p_updated            => l_updated',
'  );',
'  :P97_BULK_REVIEW_COMMENT := null;',
'  apex_application.g_print_success_message := ''Review status set on '' || l_updated || '' item(s).'';',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_error_display_location=>'INLINE_IN_NOTIFICATION'
,p_process_when_button_id=>wwv_flow_imp.id(15335924872670061)
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
,p_internal_uid=>9701006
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
'    p_content        => replace(:P97_CONTENT,chr(13)||chr(10),chr(10)),',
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
'    p_item_key         => :P97_ITEM_KEY,',
'    p_title            => :P97_TITLE,',
'    p_content          => replace(:P97_CONTENT,chr(13)||chr(10),chr(10)),',
'    p_item_status      => :P97_ITEM_STATUS,',
'    p_change_note      => :P97_CHANGE_NOTE,',
'    p_expected_item_id => to_number(:P97_EDIT_ITEM_ID default null on conversion error)',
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
wwv_flow_imp.component_end;
end;
/

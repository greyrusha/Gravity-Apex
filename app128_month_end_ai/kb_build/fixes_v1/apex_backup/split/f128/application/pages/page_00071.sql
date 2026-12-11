prompt --application/pages/page_00071
begin
--   Manifest
--     PAGE: 00071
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
 p_id=>71
,p_name=>'Fixed Assets Month-End Close'
,p_alias=>'FIXED-ASSETS'
,p_step_title=>'Fixed Assets Month-End Close'
,p_autocomplete_on_off=>'OFF'
,p_javascript_code_onload=>wwv_flow_string.join(wwv_flow_t_varchar2(
'(function(){const $=apex.jQuery;',
' function decorate(){const r=$(''#fa71-report'');r.find(''.fa71-status'').each(function(){const s=this.textContent.trim();this.className=''fa71-status fa71-badge ''+(s===''COMPLETE''||s===''COMPLETE (NO GL POSTING)''?''fa71-good'':[''GL NOT POSTED'',''NOT TRANSFERR'
||'ED TO GL'',''ANNUAL CALENDAR - CONFIRM SCOPE''].includes(s)?''fa71-warn'':''fa71-bad'');});',
' r.find(''.fa71-activity'').each(function(){if(this.textContent.trim())this.className=''fa71-activity fa71-badge fa71-note'';});',
' r.find(''.fa71-reconciliation'').each(function(){const s=this.textContent.trim();this.className=''fa71-reconciliation fa71-badge ''+(s===''MATCHED''?''fa71-good'':s===''DIFFERENCE''?''fa71-bad'':''fa71-warn'');});',
' r.find(''.fa71-indicator'').each(function(){this.classList.toggle(''fa71-warn'',/[1-9]/.test(this.textContent));this.classList.toggle(''fa71-badge'',/[1-9]/.test(this.textContent));});}',
' $(''#fa71-report'').on(''apexafterrefresh'',decorate);',
' $(document).on(''click'',''.fa71-refresh'',function(){apex.region(''fa71-report'').refresh();});decorate();})();'))
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'#fa71-filters .apex-item-group--popup-lov,#fa71-filters .apex-item-multi,#fa71-filters .apex-item-select{min-height:76px}',
'#fa71-filters .apex-item-multi{padding-top:26px!important;padding-bottom:6px!important;align-content:flex-start}',
'#fa71-filters .apex-item-multi:has([data-value])>.apex-item-multi-item:last-child{flex:0 0 1px;min-width:1px;width:1px}',
'#fa71-filters .apex-item-multi:has([data-value])>.apex-item-multi-item:last-child input{width:1px!important;min-width:1px!important;padding:0}',
'#fa71-filters .a-Button--popupLOV{min-height:76px}',
'.fa71-intro h1{margin:0 0 8px}.fa71-intro p{margin:6px 0;color:var(--ut-body-text-color,#333)}',
'.fa71-muted{font-size:12px;opacity:.8}',
'.fa71-badge{display:inline-block;padding:4px 8px;border-radius:4px;font-weight:600;white-space:nowrap}',
'.fa71-good{background:#e6f4eb;color:#185c37}.fa71-warn{background:#fff1d6;color:#704500}.fa71-bad{background:#fde5e7;color:#9d1521}.fa71-note{background:var(--ut-component-background-color,#eef0f3);color:var(--ut-body-text-color,#333);font-size:11px}',
'#fa71-report .a-IRR-tableContainer{max-height:560px;overflow:auto;isolation:isolate}',
'#fa71-report .a-IRR-header:not(.a-IRR-header--group){position:sticky;top:0;z-index:2;background:var(--ut-region-header-background-color,#edf2f6);font-weight:700;text-align:center;border-bottom:2px solid var(--ut-component-border-color,#a5b5c1)}',
'#fa71-report .a-IRR-headerLink{color:inherit;font-weight:700}',
''))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
,p_page_component_map=>'18'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15258152637524983)
,p_plug_name=>'Filters'
,p_static_id=>'filters'
,p_region_name=>'fa71-filters'
,p_region_template_options=>'#DEFAULT#:t-Region--noBorder:t-Region--hideHeader'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15258096844524983)
,p_plug_name=>'Fixed Assets'
,p_static_id=>'fixed-assets'
,p_region_name=>'fa71-intro'
,p_region_template_options=>'#DEFAULT#:t-Region--noBorder:t-Region--hideHeader'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>'<div class="fa71-intro"><h1>Fixed Assets Month-End Close</h1><p>Compare net FA depreciation with final SLA expense and posted GL expense, using expense debits minus credits.</p><p class="fa71-muted">Select a book or difference to open the accounting '
||'bridge and asset details. Unresolved GL mappings require review. Books with GL posting disabled are exempt from the SLA and GL checks.</p></div>'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(15258208970524983)
,p_plug_name=>'Fixed Assets Close Status'
,p_static_id=>'fixed-assets-close-status'
,p_region_name=>'fa71-report'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>'select q.*,apex_page.get_url(p_page=>72,p_clear_cache=>''72'',p_items=>''P72_LEDGER_ID,P72_BOOK_TYPE_CODE,P72_PERIOD_NAME'',p_values=>to_char(q.ledger_id)||'',''||q.book_type_code||'',''||q.period_name) bridge_url from table(xxme_fa_close_pkg.get_close_statu'
||'s(:P71_PERIOD_NAME,:P71_LEDGER_IDS,:P71_BOOK_CLASS)) q'
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P71_PERIOD_NAME,P71_LEDGER_IDS,P71_BOOK_CLASS'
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
 p_id=>wwv_flow_imp.id(15258367436524983)
,p_no_data_found_message=>'No books match the selected filters.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_fixed_header=>'REGION'
,p_fixed_header_max_height=>560
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_download_formats=>'CSV:XLSX'
,p_enable_mail_download=>'N'
,p_internal_uid=>15258367436524983
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Fixed Assets book-level period close and reconciliation status by LEDGER_NAME, BOOK_TYPE_CODE, BOOK_CLASS, and PERIOD_NAME: DEPRN_RUN, FA_DEPRN_AMOUNT, FA_CATCHUP_AMOUNT, UNACCOUNTED_EVENTS, ENTRIES_NOT_FINAL, ENTRIES_NOT_TRANSFERRED, GL_UNPOSTED, SL'
||'A_EXPENSE_NET, GL_POSTED_EXPENSE_NET, FA_VS_GL_EXPENSE_DIFF, CLOSE_STATUS, and RECONCILIATION_STATUS.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261706369524983)
,p_db_column_name=>'ACTIVITY_NOTE'
,p_display_order=>270
,p_column_identifier=>'AA'
,p_column_label=>'Activity Note'
,p_column_html_expression=>'<span class="fa71-activity">#ACTIVITY_NOTE#</span>'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259562752524983)
,p_db_column_name=>'BOOK_CLASS'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Book Class'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259418956524983)
,p_db_column_name=>'BOOK_TYPE_CODE'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'FA Book'
,p_column_link=>'#BRIDGE_URL#'
,p_column_linktext=>'#BOOK_TYPE_CODE#'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263238529525003)
,p_db_column_name=>'BRIDGE_URL'
,p_display_order=>420
,p_column_identifier=>'AP'
,p_column_label=>'Bridge Url'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261841015524983)
,p_db_column_name=>'CLOSE_STATUS'
,p_display_order=>280
,p_column_identifier=>'AB'
,p_column_label=>'Close Status'
,p_column_html_expression=>'<span class="fa71-status">#CLOSE_STATUS#</span>'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259359162524983)
,p_db_column_name=>'CURRENCY_CODE'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Currency'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259620579524983)
,p_db_column_name=>'DEPRN_CALENDAR'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Calendar'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260527640524983)
,p_db_column_name=>'DEPRN_EVENTS'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Deprn Events'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260091927524983)
,p_db_column_name=>'DEPRN_RUN'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Depreciation Run'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260784043524983)
,p_db_column_name=>'ENTRIES_NOT_FINAL'
,p_display_order=>170
,p_column_identifier=>'Q'
,p_column_label=>'Entries Not Final'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260808274524983)
,p_db_column_name=>'ENTRIES_NOT_TRANSFERRED'
,p_display_order=>180
,p_column_identifier=>'R'
,p_column_label=>'Entries Not Transferred'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260477298524983)
,p_db_column_name=>'FA_CATCHUP_AMOUNT'
,p_display_order=>140
,p_column_identifier=>'N'
,p_column_label=>'FA Catch-up'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260332623524983)
,p_db_column_name=>'FA_DEPRN_AMOUNT'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'FA Net Depreciation'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263495051525003)
,p_db_column_name=>'FA_NEGATIVE_DEPRN'
,p_display_order=>440
,p_column_identifier=>'AR'
,p_column_label=>'Fa Negative Deprn'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260211937524983)
,p_db_column_name=>'FA_NONZERO_ROWS'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'Fa Nonzero Rows'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263324026525003)
,p_db_column_name=>'FA_POSITIVE_DEPRN'
,p_display_order=>430
,p_column_identifier=>'AQ'
,p_column_label=>'Fa Positive Deprn'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260174028524983)
,p_db_column_name=>'FA_SUMMARY_ROWS'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'Fa Summary Rows'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261535805524983)
,p_db_column_name=>'FA_VS_GL_DR_DIFF'
,p_display_order=>250
,p_column_identifier=>'Y'
,p_column_label=>'Net FA vs Gross Debits (Legacy)'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263060020525003)
,p_db_column_name=>'FA_VS_GL_EXPENSE_DIFF'
,p_display_order=>400
,p_column_identifier=>'AN'
,p_column_label=>'FA vs GL Difference'
,p_column_link=>'#BRIDGE_URL#'
,p_column_linktext=>'#FA_VS_GL_EXPENSE_DIFF#'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261697566524983)
,p_db_column_name=>'GL_BATCH_NAMES'
,p_display_order=>260
,p_column_identifier=>'Z'
,p_column_label=>'GL Batches'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260924034524983)
,p_db_column_name=>'GL_GROUPS_EXPECTED'
,p_display_order=>190
,p_column_identifier=>'S'
,p_column_label=>'Gl Groups Expected'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261065340524983)
,p_db_column_name=>'GL_GROUPS_MISSING'
,p_display_order=>200
,p_column_identifier=>'T'
,p_column_label=>'Gl Groups Missing'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261230338524983)
,p_db_column_name=>'GL_JOURNALS'
,p_display_order=>220
,p_column_identifier=>'V'
,p_column_label=>'Gl Journals'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261403211524983)
,p_db_column_name=>'GL_JOURNAL_DR_TOTAL'
,p_display_order=>240
,p_column_identifier=>'X'
,p_column_label=>'Whole Journal Debit Total'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262739287524983)
,p_db_column_name=>'GL_LINE_COUNT'
,p_display_order=>370
,p_column_identifier=>'AK'
,p_column_label=>'Gl Line Count'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262808412524983)
,p_db_column_name=>'GL_MAPPING_ISSUES'
,p_display_order=>380
,p_column_identifier=>'AL'
,p_column_label=>'GL Mapping Issues'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262525707524983)
,p_db_column_name=>'GL_POSTED_EXPENSE_CR'
,p_display_order=>350
,p_column_identifier=>'AI'
,p_column_label=>'Gl Posted Expense Cr'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262484794524983)
,p_db_column_name=>'GL_POSTED_EXPENSE_DR'
,p_display_order=>340
,p_column_identifier=>'AH'
,p_column_label=>'Gl Posted Expense Dr'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262967202524983)
,p_db_column_name=>'GL_POSTED_EXPENSE_LINES'
,p_display_order=>390
,p_column_identifier=>'AM'
,p_column_label=>'Gl Posted Expense Lines'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262601523524983)
,p_db_column_name=>'GL_POSTED_EXPENSE_NET'
,p_display_order=>360
,p_column_identifier=>'AJ'
,p_column_label=>'Posted GL Net Expense'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261175918524983)
,p_db_column_name=>'GL_SHARED_GROUPS'
,p_display_order=>210
,p_column_identifier=>'U'
,p_column_label=>'Shared GL Groups'
,p_column_html_expression=>'<span class="fa71-indicator">#GL_SHARED_GROUPS#</span>'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261387263524983)
,p_db_column_name=>'GL_UNPOSTED'
,p_display_order=>230
,p_column_identifier=>'W'
,p_column_label=>'Gl Unposted'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259144676524983)
,p_db_column_name=>'LEDGER_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Ledger Id'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259203136524983)
,p_db_column_name=>'LEDGER_NAME'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Ledger'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262306037524983)
,p_db_column_name=>'ORPHAN_ASSET_LINES'
,p_display_order=>330
,p_column_identifier=>'AG'
,p_column_label=>'Orphan Asset Lines'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259902941524983)
,p_db_column_name=>'PERIOD_CLOSE_DATE'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Period Close Date'
,p_column_type=>'DATE'
,p_format_mask=>'DD-MON-YYYY HH24:MI:SS'
,p_tz_dependent=>'N'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259791905524983)
,p_db_column_name=>'PERIOD_NAME'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Period'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15259878540524983)
,p_db_column_name=>'PERIOD_STATUS'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Period Status'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263120539525003)
,p_db_column_name=>'RECONCILIATION_STATUS'
,p_display_order=>410
,p_column_identifier=>'AO'
,p_column_label=>'Reconciliation'
,p_column_html_expression=>'<span class="fa71-reconciliation">#RECONCILIATION_STATUS#</span>'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262082613524983)
,p_db_column_name=>'SLA_EXPENSE_CR'
,p_display_order=>300
,p_column_identifier=>'AD'
,p_column_label=>'Sla Expense Cr'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15261923057524983)
,p_db_column_name=>'SLA_EXPENSE_DR'
,p_display_order=>290
,p_column_identifier=>'AC'
,p_column_label=>'Sla Expense Dr'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262265840524983)
,p_db_column_name=>'SLA_EXPENSE_LINES'
,p_display_order=>320
,p_column_identifier=>'AF'
,p_column_label=>'Sla Expense Lines'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15262148156524983)
,p_db_column_name=>'SLA_EXPENSE_NET'
,p_display_order=>310
,p_column_identifier=>'AE'
,p_column_label=>'SLA Net Expense'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263549705525003)
,p_db_column_name=>'SLA_PERIOD_MISMATCH_LINES'
,p_display_order=>450
,p_column_identifier=>'AS'
,p_column_label=>'Sla Period Mismatch Lines'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15263616456525003)
,p_db_column_name=>'SLA_UNLINKED_LINES'
,p_display_order=>460
,p_column_identifier=>'AT'
,p_column_label=>'Sla Unlinked Lines'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(15260604713524983)
,p_db_column_name=>'UNACCOUNTED_EVENTS'
,p_display_order=>160
,p_column_identifier=>'P'
,p_column_label=>'Unaccounted Events'
,p_column_type=>'NUMBER'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(15258429503524983)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'fa-close-primary'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'LEDGER_NAME:BOOK_TYPE_CODE:PERIOD_NAME:CURRENCY_CODE:CLOSE_STATUS:FA_DEPRN_AMOUNT:SLA_EXPENSE_NET:GL_POSTED_EXPENSE_NET:FA_VS_GL_EXPENSE_DIFF:RECONCILIATION_STATUS'
,p_sort_column_1=>'LEDGER_NAME'
,p_sort_direction_1=>'ASC'
,p_sort_column_2=>'BOOK_CLASS'
,p_sort_direction_2=>'ASC'
,p_sort_column_3=>'BOOK_TYPE_CODE'
,p_sort_direction_3=>'ASC'
,p_break_on=>'LEDGER_NAME'
,p_break_enabled_on=>'LEDGER_NAME'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(15258522740524983)
,p_button_sequence=>40
,p_button_plug_id=>wwv_flow_imp.id(15258152637524983)
,p_button_name=>'REFRESH'
,p_static_id=>'refresh'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#'
,p_button_template_id=>4075790603270660137
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Refresh'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_button_css_classes=>'fa71-refresh'
,p_icon_css_classes=>'fa-refresh'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15259005952524983)
,p_name=>'P71_BOOK_CLASS'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(15258152637524983)
,p_item_default=>'CORPORATE'
,p_prompt=>'Book class'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'STATIC2:Corporate;CORPORATE,Tax;TAX'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'All book classes'
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'YES'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15258986276524983)
,p_name=>'P71_LEDGER_IDS'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(15258152637524983)
,p_item_default=>'1003:5001:10001'
,p_prompt=>'Ledgers'
,p_placeholder=>'All in-scope ledgers'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_POPUP_LOV'
,p_named_lov=>'TMS_APPROVED_LEDGERS'
,p_begin_on_new_line=>'N'
,p_colspan=>4
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'case_sensitive', 'N',
  'display_as', 'POPUP',
  'fetch_on_search', 'N',
  'initial_fetch', 'FIRST_ROWSET',
  'manual_entry', 'N',
  'match_type', 'CONTAINS',
  'min_chars', '0')).to_clob
,p_multi_value_type=>'SEPARATED'
,p_multi_value_separator=>':'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(15258807836524983)
,p_name=>'P71_PERIOD_NAME'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(15258152637524983)
,p_item_default=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select upper(to_char(trunc(sysdate - 7, ''MM''), ''MON-YYYY'', ''NLS_DATE_LANGUAGE=English''))',
'from dual'))
,p_item_default_type=>'SQL_QUERY'
,p_prompt=>'Period'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_named_lov=>'TMS_CLOSE_PERIODS'
,p_cHeight=>1
,p_colspan=>4
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(15258690378524983)
,p_process_sequence=>5
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Normalize Fixed Assets filters'
,p_static_id=>'normalize-fixed-assets-filters'
,p_process_sql_clob=>'xxme_fa_close_pkg.normalize_p71_filters;'
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>15258690378524983
);
wwv_flow_imp.component_end;
end;
/

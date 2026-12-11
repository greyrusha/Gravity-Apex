prompt --application/pages/page_00073
begin
--   Manifest
--     PAGE: 00073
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
 p_id=>73
,p_name=>'Inventory Reconciliation'
,p_alias=>'INVENTORY-RECONCILIATION'
,p_step_title=>'Inventory Reconciliation'
,p_warn_on_unsaved_changes=>'N'
,p_autocomplete_on_off=>'OFF'
,p_javascript_code=>wwv_flow_string.join(wwv_flow_t_varchar2(
'var inv73PollTimer = null;',
'function inv73SelectAccount(ccid) {',
'  apex.item("P73_SELECTED_CCID").setValue(String(ccid));',
'  apex.item("P73_SELECTED_ORG_ID").setValue("");',
'  apex.event.trigger(document, "inv73SelectAccount");',
'}',
'function inv73StopPolling() {',
'  if (inv73PollTimer) {',
'    clearTimeout(inv73PollTimer);',
'    inv73PollTimer = null;',
'  }',
'}',
'function inv73SchedulePoll() {',
'  inv73StopPolling();',
'  inv73PollTimer = setTimeout(inv73PollOnce, 4000);',
'}',
'function inv73RefreshAllSnapshots() {',
'  ["inv73-kpis", "inv73-acct-recon", "inv73-drill-context", "inv73-tab-org-sub", "inv73-tab-gl-bridge", "inv73-tab-org-health"].forEach(function(id) {',
'    var r = apex.region(id);',
'    if (r) { r.refresh(); }',
'  });',
'}',
'function inv73UpdateProgressDom(data) {',
'  var kpis = document.getElementById("inv73-kpis");',
'  if (!kpis) { return; }',
'  var bar = kpis.querySelector(".inv73-progress-bar");',
'  if (!bar) {',
'    var r = apex.region("inv73-kpis");',
'    if (r) { r.refresh(); }',
'    return;',
'  }',
'  var strong = document.createElement("strong");',
unistr('  strong.textContent = "Run " + data.runId + " \00B7 " + (data.status || "RUNNING");'),
'  var elapsed = (data.elapsedSec != null && !isNaN(Number(data.elapsedSec))) ? Number(data.elapsedSec).toFixed(1) + "s" : "";',
unistr('  var tail = " \00B7 " + (data.stage || data.status || "Running") + (elapsed ? " \00B7 " + elapsed : "");'),
'  bar.innerHTML = "";',
'  bar.appendChild(strong);',
'  bar.appendChild(document.createTextNode(tail));',
'}',
'function inv73PollOnce() {',
'  var activeRunId = apex.item("P73_ACTIVE_RUN_ID").getValue();',
'  if (!activeRunId) {',
'    inv73StopPolling();',
'    return;',
'  }',
'  apex.server.process("POLL_RUN_STATUS", {',
'    pageItems: "#P73_ACTIVE_RUN_ID"',
'  }, {',
'    dataType: "json",',
'    success: function(data) {',
'      if (apex.item("P73_ACTIVE_RUN_ID").getValue() !== activeRunId) {',
'        return;',
'      }',
'      if (!data || data.status === "QUEUED" || data.status === "RUNNING") {',
'        if (data) { inv73UpdateProgressDom(data); }',
'        inv73SchedulePoll();',
'        return;',
'      }',
'      inv73StopPolling();',
'      apex.item("P73_ACTIVE_RUN_ID").setValue("", null, true);',
'      if (data.status === "COMPLETED") {',
'        if (data.runId != null) {',
'          apex.item("P73_RUN_ID").setValue(String(data.runId), null, true);',
'        }',
'        inv73RefreshAllSnapshots();',
'        apex.message.showPageSuccess("Inventory reconciliation capture completed.");',
'      } else {',
'        var kpisReg = apex.region("inv73-kpis");',
'        if (kpisReg) { kpisReg.refresh(); }',
'        if (data.status === "FAILED" || data.status === "ERROR") {',
'          apex.message.clearErrors();',
'          apex.message.showErrors([{ type: "error", location: "page", message: data.error || "Inventory reconciliation capture failed." }]);',
'        }',
'      }',
'    },',
'    error: function() {',
'      inv73StopPolling();',
'    }',
'  });',
'}',
'function inv73StartPolling() {',
'  inv73StopPolling();',
'  if (apex.item("P73_ACTIVE_RUN_ID").getValue()) {',
'    inv73SchedulePoll();',
'  }',
'}'))
,p_javascript_code_onload=>'inv73StartPolling();'
,p_inline_css=>wwv_flow_string.join(wwv_flow_t_varchar2(
'.inv73-health-bar{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:10px;padding:10px 14px;margin-bottom:12px;border:1px solid var(--ut-component-border-color,#d9dce1);border-radius:6px;background:var(--ut-component-bac'
||'kground-color,#fff)}',
'.inv73-health-meta{display:flex;flex-wrap:wrap;gap:12px;font-size:12px;align-items:center}',
'.inv73-health-pills{display:flex;flex-wrap:wrap;gap:6px}',
'.inv73-pill,.inv73-badge{display:inline-block;padding:3px 8px;border-radius:999px;font-size:11px;font-weight:600;white-space:nowrap}',
'.inv73-pill--good,.inv73-st-RECONCILED,.inv73-hl-OK{background:#e6f4eb;color:#185c37}',
'.inv73-pill--warn,.inv73-st-PROVISIONAL,.inv73-hl-OPEN_PERIOD,.inv73-hl-CPCS_MISMATCH{background:#fff1d6;color:#704500}',
'.inv73-pill--bad,.inv73-st-VARIANCE,.inv73-st-GL_RESIDUAL,.inv73-hl-MISSING_OH_DATA{background:#fde5e7;color:#9d1521}',
'.inv73-pill--info,.inv73-sh-Y,.inv73-hl-PENDING_TXNS{background:#e8f0fe;color:#174ea6}',
'.inv73-sh-N{background:#eef0f3;color:#4a5568}',
'.inv73-kpis{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:12px;margin-bottom:12px}',
'.inv73-kpi{border:1px solid var(--ut-component-border-color,#d9dce1);border-radius:6px;padding:12px 14px;background:var(--ut-component-background-color,#fff)}',
'.inv73-kpi-label{font-size:11px;text-transform:uppercase;letter-spacing:.04em;opacity:.75}',
'.inv73-kpi-value{font-size:20px;font-weight:700;font-variant-numeric:tabular-nums;margin-top:4px}',
'.inv73-kpi-sub{font-size:11px;opacity:.75;margin-top:4px}',
'.inv73-text-warn{color:#9d1521}.inv73-text-good{color:#185c37}',
'.inv73-empty-box,.inv73-drill-empty{padding:12px 14px;border-left:3px solid var(--ut-palette-primary,#2563eb);background:var(--ut-component-background-color,#f5f6fa);border-radius:4px;font-size:13px}',
'.inv73-progress-bar{padding:10px 14px;margin-bottom:12px;border-left:4px solid var(--ut-palette-primary,#2563eb);background:#eff6ff;color:#1e3a8a;border-radius:4px;font-size:13px;font-variant-numeric:tabular-nums}',
'.inv73-drill-bar{display:flex;flex-direction:column;gap:6px;padding:10px 14px;border:1px solid var(--ut-component-border-color,#d9dce1);border-radius:6px;background:var(--ut-component-background-color,#f8fafc)}',
'.inv73-drill-nums{display:flex;flex-wrap:wrap;gap:14px;font-size:12px;font-variant-numeric:tabular-nums}',
'.inv73-acct-code{font-family:Consolas,monospace;font-size:12px}',
'@media(max-width:1050px){.inv73-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}',
'.inv73-help-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}',
'.inv73-help-card{border:1px solid var(--ut-component-border-color,#d9dce1);border-radius:6px;padding:12px 14px;background:var(--ut-component-background-color,#fff)}',
'.inv73-help-card h4{margin:0 0 6px;font-size:13px;font-weight:700}',
'.inv73-help-card p,.inv73-help-card li{font-size:12.5px;line-height:1.45;margin:0 0 6px}',
'.inv73-help-card ul,.inv73-help-card ol{margin:0;padding-left:18px}',
'.inv73-help-card li:last-child,.inv73-help-card p:last-child{margin-bottom:0}',
'@media(max-width:900px){.inv73-help-grid{grid-template-columns:1fr}}'))
,p_step_template=>4075783602716660119
,p_page_template_options=>'#DEFAULT#'
,p_required_role=>wwv_flow_imp.id(18558063129193156)
,p_protection_level=>'C'
,p_help_text=>'Reconciles Inventory subledger valuation (On-hand + WIP + Intransit) to General Ledger ending balances per Ledger and Period using Hybrid snapshots (BOLINF + TMS Period Close for closed orgs, live EBS for open orgs). Expand "How This Page Works (Fina'
||'nce Guide)" on the page for formulas, workflow steps, and status definitions.'
,p_page_component_map=>'25'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000103)
,p_plug_name=>'Account Reconciliation'
,p_static_id=>'inv73-acct-recon'
,p_title=>'Account Reconciliation (On-hand + WIP + Intransit vs GL)'
,p_region_name=>'inv73-acct-recon'
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select a.run_id,',
'       a.ccid,',
'       a.account_concat,',
'       a.natural_acct,',
'       a.bucket_types,',
'       case',
'         when :P73_OU_ID is null and :P73_ORG_ID is null then a.subledger_total',
'         else nvl(sc.scoped_val, 0)',
'       end selected_scope_val,',
'       case',
'         when :P73_OU_ID is null and :P73_ORG_ID is null then 0',
'         else a.subledger_total - nvl(sc.scoped_val, 0)',
'       end other_orgs_val,',
'       a.onhand_val,',
'       a.wip_val,',
'       a.intransit_val,',
'       a.subledger_total,',
'       a.gl_begin_bal,',
'       a.gl_period_net,',
'       a.gl_end_bal,',
'       a.variance_amt,',
'       a.abs_variance,',
'       a.gl_cm_posted_net,',
'       a.gl_cm_unposted_net,',
'       a.gl_other_src_net,',
'       a.sla_untransferred_net,',
'       a.owner_org_count,',
'       a.owner_org_codes,',
'       a.shared_flag,',
'       case',
'         when a.shared_flag = ''Y'' then ''Shared ('' || a.owner_org_count || '' orgs)''',
'         else ''Single Org''',
'       end shared_badge,',
'       a.recon_status,',
'       a.primary_driver',
'  from xxme_inv_recon_acct_snap a,',
'       (',
'         select os.ccid,',
'                sum(os.val_amount) scoped_val',
'           from xxme_inv_recon_org_snap os',
'          where os.run_id = to_number(:P73_RUN_ID default null on conversion error)',
'            and (:P73_OU_ID is null or os.ou_id = to_number(:P73_OU_ID default null on conversion error))',
'            and (:P73_ORG_ID is null or os.org_id = to_number(:P73_ORG_ID default null on conversion error))',
'          group by os.ccid',
'       ) sc',
' where a.run_id = to_number(:P73_RUN_ID default null on conversion error)',
'   and a.ccid = sc.ccid(+)',
'   and (',
'     (:P73_OU_ID is null and :P73_ORG_ID is null)',
'     or sc.ccid is not null',
'     or exists (',
'       select 1',
'         from xxme_inv_recon_org_status st',
'        where st.run_id = a.run_id',
'          and (:P73_OU_ID is null or st.ou_id = to_number(:P73_OU_ID default null on conversion error))',
'          and (:P73_ORG_ID is null or st.org_id = to_number(:P73_ORG_ID default null on conversion error))',
'          and instr('', '' || a.owner_org_codes || '', '', '', '' || st.org_code || '', '') > 0',
'     )',
'   )'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P73_RUN_ID,P73_OU_ID,P73_ORG_ID'
,p_prn_content_disposition=>'ATTACHMENT'
,p_prn_units=>'INCHES'
,p_prn_paper_size=>'LETTER'
,p_prn_width=>11
,p_prn_height=>8.5
,p_prn_orientation=>'HORIZONTAL'
,p_prn_page_header=>'Inventory Account Reconciliation'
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
 p_id=>wwv_flow_imp.id(7326040000000201)
,p_no_data_found_message=>'Click Refresh Snapshot or clear OU/Org filters to view account balances.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_show_notify=>'Y'
,p_download_formats=>'CSV:HTML:XLSX:PDF'
,p_enable_mail_download=>'N'
,p_internal_uid=>7326040000000201
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Account-level Inventory Valuation vs. GL reconciliation snapshot (XXME_INV_RECON_ACCT_SNAP) across 3 subledger buckets (ONHAND_VAL, WIP_VAL, INTRANSIT_VAL -> SUBLEDGER_TOTAL) vs. GL_END_BAL (GL_BEGIN_BAL + GL_PERIOD_NET), with VARIANCE_AMT, ABS_VARIA'
||'NCE, GL Cost Management posted/unposted/other-source net, SLA_UNTRANSFERRED_NET, shared-CCID ownership (OWNER_ORG_COUNT, OWNER_ORG_CODES, SHARED_FLAG), RECON_STATUS, and PRIMARY_DRIVER.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000226)
,p_db_column_name=>'ABS_VARIANCE'
,p_display_order=>160
,p_column_identifier=>'P'
,p_column_label=>'Abs Variance'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000213)
,p_db_column_name=>'ACCOUNT_CONCAT'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Account'
,p_column_link=>'javascript:inv73SelectAccount(#CCID#);'
,p_column_linktext=>'#ACCOUNT_CONCAT#'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000215)
,p_db_column_name=>'BUCKET_TYPES'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Buckets'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000212)
,p_db_column_name=>'CCID'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'CCID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000222)
,p_db_column_name=>'GL_BEGIN_BAL'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'GL Begin Bal'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000227)
,p_db_column_name=>'GL_CM_POSTED_NET'
,p_display_order=>170
,p_column_identifier=>'Q'
,p_column_label=>'GL INV Posted'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000228)
,p_db_column_name=>'GL_CM_UNPOSTED_NET'
,p_display_order=>180
,p_column_identifier=>'R'
,p_column_label=>'GL INV Unposted'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000224)
,p_db_column_name=>'GL_END_BAL'
,p_display_order=>140
,p_column_identifier=>'N'
,p_column_label=>'GL Ending Bal'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000229)
,p_db_column_name=>'GL_OTHER_SRC_NET'
,p_display_order=>190
,p_column_identifier=>'S'
,p_column_label=>'Non-INV GL'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000223)
,p_db_column_name=>'GL_PERIOD_NET'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'GL Period Net'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000220)
,p_db_column_name=>'INTRANSIT_VAL'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Intransit'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000214)
,p_db_column_name=>'NATURAL_ACCT'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Nat Acct'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000218)
,p_db_column_name=>'ONHAND_VAL'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'On-hand'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000217)
,p_db_column_name=>'OTHER_ORGS_VAL'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Other Orgs'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000232)
,p_db_column_name=>'OWNER_ORG_CODES'
,p_display_order=>220
,p_column_identifier=>'V'
,p_column_label=>'Owning Orgs'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000231)
,p_db_column_name=>'OWNER_ORG_COUNT'
,p_display_order=>210
,p_column_identifier=>'U'
,p_column_label=>'Owner Count'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000236)
,p_db_column_name=>'PRIMARY_DRIVER'
,p_display_order=>260
,p_column_identifier=>'Z'
,p_column_label=>'Primary Driver'
,p_column_type=>'STRING'
,p_heading_alignment=>'LEFT'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000235)
,p_db_column_name=>'RECON_STATUS'
,p_display_order=>250
,p_column_identifier=>'Y'
,p_column_label=>'Status'
,p_column_html_expression=>'<span class="inv73-badge inv73-st-#RECON_STATUS#">#RECON_STATUS#</span>'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000211)
,p_db_column_name=>'RUN_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Run ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000216)
,p_db_column_name=>'SELECTED_SCOPE_VAL'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Selected Scope'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000234)
,p_db_column_name=>'SHARED_BADGE'
,p_display_order=>240
,p_column_identifier=>'X'
,p_column_label=>'Sharing'
,p_column_html_expression=>'<span class="inv73-badge inv73-sh-#SHARED_FLAG#">#SHARED_BADGE#</span>'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000233)
,p_db_column_name=>'SHARED_FLAG'
,p_display_order=>230
,p_column_identifier=>'W'
,p_column_label=>'Shared Flag'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000230)
,p_db_column_name=>'SLA_UNTRANSFERRED_NET'
,p_display_order=>200
,p_column_identifier=>'T'
,p_column_label=>'SLA Untransferred'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000221)
,p_db_column_name=>'SUBLEDGER_TOTAL'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'Total Subledger'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000225)
,p_db_column_name=>'VARIANCE_AMT'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Variance'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000219)
,p_db_column_name=>'WIP_VAL'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'WIP'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(7326040000000251)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'PRIMARY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'ACCOUNT_CONCAT:NATURAL_ACCT:BUCKET_TYPES:SELECTED_SCOPE_VAL:OTHER_ORGS_VAL:ONHAND_VAL:WIP_VAL:INTRANSIT_VAL:SUBLEDGER_TOTAL:GL_END_BAL:VARIANCE_AMT:RECON_STATUS:PRIMARY_DRIVER:SHARED_BADGE:OWNER_ORG_CODES:GL_CM_UNPOSTED_NET:GL_OTHER_SRC_NET:SLA_UNTRA'
||'NSFERRED_NET'
,p_sort_column_1=>'ABS_VARIANCE'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(7326040000000254)
,p_application_user=>'APXWS_ALTERNATIVE'
,p_name=>'Shared Accounts'
,p_report_seq=>10
,p_report_alias=>'SHARED_ACCOUNTS'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'ACCOUNT_CONCAT:NATURAL_ACCT:BUCKET_TYPES:SELECTED_SCOPE_VAL:OTHER_ORGS_VAL:SUBLEDGER_TOTAL:GL_END_BAL:VARIANCE_AMT:RECON_STATUS:PRIMARY_DRIVER:SHARED_BADGE:OWNER_ORG_CODES'
,p_sort_column_1=>'ABS_VARIANCE'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_worksheet_condition(
 p_id=>wwv_flow_imp.id(14573233946968841)
,p_report_id=>wwv_flow_imp.id(7326040000000254)
,p_static_id=>'inv73-cond-shared'
,p_condition_type=>'FILTER'
,p_allow_delete=>'Y'
,p_column_name=>'SHARED_FLAG'
,p_operator=>'='
,p_expr=>'Y'
,p_condition_sql=>'"SHARED_FLAG" = #APXWS_EXPR#'
,p_condition_display=>'#APXWS_COL_NAME# = ''Y''  '
,p_enabled=>'Y'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(7326040000000252)
,p_application_user=>'APXWS_ALTERNATIVE'
,p_name=>'Variances Only'
,p_report_seq=>10
,p_report_alias=>'VARIANCES_ONLY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'ACCOUNT_CONCAT:NATURAL_ACCT:BUCKET_TYPES:SELECTED_SCOPE_VAL:OTHER_ORGS_VAL:ONHAND_VAL:WIP_VAL:INTRANSIT_VAL:SUBLEDGER_TOTAL:GL_END_BAL:VARIANCE_AMT:RECON_STATUS:PRIMARY_DRIVER:SHARED_BADGE:OWNER_ORG_CODES:GL_CM_UNPOSTED_NET:GL_OTHER_SRC_NET:SLA_UNTRA'
||'NSFERRED_NET'
,p_sort_column_1=>'ABS_VARIANCE'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_worksheet_condition(
 p_id=>wwv_flow_imp.id(14573316161968839)
,p_report_id=>wwv_flow_imp.id(7326040000000252)
,p_static_id=>'inv73-cond-variances'
,p_condition_type=>'FILTER'
,p_allow_delete=>'Y'
,p_column_name=>'ABS_VARIANCE'
,p_operator=>'>'
,p_expr=>'1'
,p_condition_sql=>'"ABS_VARIANCE" > to_number(#APXWS_EXPR#)'
,p_condition_display=>'#APXWS_COL_NAME# > #APXWS_EXPR_NUMBER#  '
,p_enabled=>'Y'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000104)
,p_plug_name=>'Selected Account Context'
,p_static_id=>'inv73-drill-context'
,p_title=>'Selected Account Context'
,p_region_name=>'inv73-drill-context'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>40
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>'return xxme_inv_recon_pkg.render_selected_account_html(to_number(:P73_RUN_ID default null on conversion error), to_number(:P73_SELECTED_CCID default null on conversion error), to_number(:P73_SELECTED_ORG_ID default null on conversion error));'
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
,p_ajax_items_to_submit=>'P73_RUN_ID,P73_SELECTED_CCID,P73_SELECTED_ORG_ID'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000105)
,p_plug_name=>'Reconciliation Drill-Down'
,p_static_id=>'inv73-drill-tabs'
,p_region_name=>'inv73-drill-tabs'
,p_region_template_options=>'#DEFAULT#:js-useLocalStorage:t-TabsRegion-mod--simple'
,p_plug_template=>3226599460854093574
,p_plug_display_sequence=>50
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000101)
,p_plug_name=>'Reconciliation Filters'
,p_static_id=>'inv73-filters'
,p_title=>'Inventory Reconciliation'
,p_region_name=>'inv73-filters'
,p_region_template_options=>'#DEFAULT#:t-Region--scrollBody'
,p_plug_template=>4075786578761660127
,p_plug_display_sequence=>10
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>'<p>Reconcile unified <strong>On-hand + WIP + Intransit</strong> valuation to GL ending balances using Hybrid snapshots (<strong>BOLINF</strong> + TMS Period Close for closed orgs, live <strong>EBS</strong> for open orgs). Background capture runs once'
||' per Ledger and Period and auto-refreshes twice daily; Operating Unit and Inventory Org filters slice locally without blocking shared accounts.</p>'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000109)
,p_plug_name=>'How This Page Works (Finance Guide)'
,p_static_id=>'inv73-help-guide'
,p_title=>'How This Page Works (Finance Guide)'
,p_region_name=>'inv73-help-guide'
,p_region_template_options=>'#DEFAULT#:is-collapsed:t-Region--scrollBody'
,p_plug_template=>2667762537863948531
,p_plug_display_sequence=>15
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'<div class="inv73-help-grid">',
'  <div class="inv73-help-card">',
'    <h4>1. What This Page Reconciles</h4>',
'    <p>Compares <strong>Total Subledger Valuation</strong> (<strong>On-hand + WIP + Intransit</strong>) against <strong>GL Ending Balance</strong> for every inventory asset account in the selected Ledger and Period, including zero-stock accounts with'
||' residual GL balances (<code>GL ONLY</code>).</p>',
'    <p><strong>Variance Formula:</strong> <code>Variance = Total Subledger - GL Ending Bal</code>. Closed-org accounts within <strong>&plusmn;$1.00</strong> are marked reconciled.</p>',
'  </div>',
'  <div class="inv73-help-card">',
'    <h4>2. Snapshots &amp; Hybrid Data Sources</h4>',
'    <ul>',
'      <li><strong>Automatic &amp; On-Demand Refresh:</strong> Snapshots auto-refresh twice daily (<strong>04:00 &amp; 12:00</strong>) for active/recent periods. Click <strong>Refresh Snapshot</strong> anytime to queue a background refresh (the page a'
||'uto-updates when complete).</li>',
'      <li><strong>Closed Orgs (BOLINF):</strong> Frozen period-end valuations from TREX Back Dated Inventory (On-hand &amp; Intransit), cross-checked to <strong>TMS Period Close</strong>, plus cumulative period-end WIP.</li>',
unistr('      <li><strong>Open Orgs (Live EBS \2014 Provisional):</strong> Live EBS On-hand &amp; Intransit plus period-to-date WIP so variances can be monitored before close.</li>'),
'    </ul>',
'  </div>',
'  <div class="inv73-help-card">',
'    <h4>3. Filters &amp; Shared Accounts</h4>',
'    <ul>',
'      <li><strong>Ledger &amp; Period:</strong> Loads the latest stored snapshot immediately without re-querying EBS.</li>',
'      <li><strong>Operating Unit &amp; Inventory Org:</strong> Slice the snapshot locally in real time.</li>',
'      <li><strong>Shared Accounts:</strong> When multiple orgs post to the same GL account and you filter to one OU or Org, <strong>Selected Scope</strong> shows your filtered orgs, <strong>Other Orgs</strong> shows the remaining orgs sharing that ac'
||'count, and <strong>GL Ending Bal</strong> stays at the full account level so the tie-out remains valid.</li>',
'    </ul>',
'  </div>',
'  <div class="inv73-help-card">',
'    <h4>4. Step-by-Step Variance Investigation</h4>',
'    <ol>',
'      <li>Switch <strong>Account Reconciliation</strong> to the <strong>Variances Only</strong> saved view (sorted by largest absolute variance).</li>',
'      <li>Review <strong>Primary Driver</strong> and the bridge columns (<strong>GL INV Unposted</strong>, <strong>Non-INV GL</strong>, <strong>SLA Untransferred</strong>).</li>',
'      <li>Click any <strong>Account</strong> link to populate <strong>Selected Account Context</strong> and filter all three tabs below: <strong>Org &amp; Subinventory Breakdown</strong>, <strong>GL &amp; SLA Variance Bridge</strong>, and <strong>Org'
||' Close &amp; Data Health</strong>.</li>',
'      <li>On <strong>Org Close &amp; Data Health</strong>, click any non-zero <strong>Pending Txns</strong> count to open <strong>Inventory Pending Transactions</strong> (opens in a new tab filtered to that period and org). Click <strong>Clear Accoun'
||'t Filter</strong> to return to all accounts.</li>',
'    </ol>',
'  </div>',
'  <div class="inv73-help-card">',
'    <h4>5. Account Status &amp; Primary Driver Guide</h4>',
'    <ul>',
'      <li><span class="inv73-badge inv73-st-RECONCILED">RECONCILED</span> Closed orgs tied within &plusmn;$1.00.</li>',
'      <li><span class="inv73-badge inv73-st-PROVISIONAL">PROVISIONAL</span> At least one owning org is still open or has a TMS Period Close / data warning.</li>',
'      <li><span class="inv73-badge inv73-st-VARIANCE">VARIANCE</span> Closed orgs with variance &gt; $1.00 requiring review.</li>',
'      <li><span class="inv73-badge inv73-st-GL_RESIDUAL">GL_RESIDUAL</span> Zero subledger valuation (<code>GL ONLY</code>), but GL still holds a balance.</li>',
'      <li><strong>Key Drivers:</strong> <em>Unposted INV JE</em> (post Cost Management batches in GL), <em>SLA Awaiting Transfer</em> (run Create Accounting / Transfer to GL), <em>Non-INV GL Activity</em> (manual/non-INV journals in Tab 2), <em>TMS P'
||'eriod Close Timing or Open Period</em>, <em>Zero-Stock GL Residual</em>, <em>Review Subledger vs GL</em>.</li>',
'    </ul>',
'  </div>',
'  <div class="inv73-help-card">',
'    <h4>6. Org Health Badges (Tab 3)</h4>',
'    <ul>',
'      <li><span class="inv73-badge inv73-hl-OK">OK</span> Period closed and TREX valuation ties to TMS Period Close.</li>',
'      <li><span class="inv73-badge inv73-hl-OPEN_PERIOD">Open Period</span> Inventory period is still open (provisional live EBS data).</li>',
unistr('      <li><span class="inv73-badge inv73-hl-PENDING_TXNS">Pending Txns</span> Uncosted material or unprocessed material/WIP interface rows exist \2014 click the count to drill into details.</li>'),
'      <li><span class="inv73-badge inv73-hl-CPCS_MISMATCH">TMS Close Diff</span> TREX On-hand + Intransit differs from TMS Period Close by &gt; $1.00.</li>',
'      <li><span class="inv73-badge inv73-hl-MISSING_OH_DATA">Missing OH Data</span> TMS Period Close has value while TREX On-hand has 0 rows or null extended cost.</li>',
'    </ul>',
'  </div>',
'</div>'))
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'expand_shortcuts', 'N',
  'output_as', 'HTML')).to_clob
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000102)
,p_plug_name=>'Summary KPIs'
,p_static_id=>'inv73-kpis'
,p_region_name=>'inv73-kpis'
,p_region_template_options=>'#DEFAULT#'
,p_plug_template=>4504868307683981366
,p_plug_display_sequence=>20
,p_plug_item_display_point=>'ABOVE'
,p_location=>null
,p_function_body_language=>'PLSQL'
,p_plug_source=>'return xxme_inv_recon_pkg.render_status_and_kpis_html(to_number(:P73_RUN_ID default null on conversion error), to_number(:P73_OU_ID default null on conversion error), to_number(:P73_ORG_ID default null on conversion error), to_number(:P73_ACTIVE_RUN_'
||'ID default null on conversion error));'
,p_lazy_loading=>false
,p_plug_source_type=>'NATIVE_DYNAMIC_CONTENT'
,p_ajax_items_to_submit=>'P73_RUN_ID,P73_OU_ID,P73_ORG_ID,P73_ACTIVE_RUN_ID'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000107)
,p_plug_name=>'GL & SLA Variance Bridge'
,p_static_id=>'inv73-tab-gl-bridge'
,p_region_name=>'inv73-tab-gl-bridge'
,p_parent_plug_id=>wwv_flow_imp.id(7326040000000105)
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>20
,p_plug_display_point=>'SUB_REGIONS'
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select b.ccid,',
'       b.account_concat,',
'       b.source_layer,',
'       b.je_source,',
'       b.je_category,',
'       b.entry_status,',
'       b.net_amount,',
'       b.line_count',
'  from xxme_inv_recon_gl_bridge b',
' where b.run_id = to_number(:P73_RUN_ID default null on conversion error)',
'   and (:P73_SELECTED_CCID is null or b.ccid = to_number(:P73_SELECTED_CCID default null on conversion error))'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P73_RUN_ID,P73_SELECTED_CCID'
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
 p_id=>wwv_flow_imp.id(7326040000000401)
,p_no_data_found_message=>'No GL journal or untransferred SLA activity recorded for this scope.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_download_formats=>'CSV:XLSX'
,p_enable_mail_download=>'N'
,p_internal_uid=>7326040000000401
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Variance bridge lines by ACCOUNT_CONCAT, SOURCE_LAYER, JE_SOURCE, JE_CATEGORY, and ENTRY_STATUS showing NET_AMOUNT and LINE_COUNT contributing to inventory account variances.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000412)
,p_db_column_name=>'ACCOUNT_CONCAT'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Account'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000411)
,p_db_column_name=>'CCID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'CCID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000416)
,p_db_column_name=>'ENTRY_STATUS'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Status'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000415)
,p_db_column_name=>'JE_CATEGORY'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'JE Category'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000414)
,p_db_column_name=>'JE_SOURCE'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'JE Source'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000418)
,p_db_column_name=>'LINE_COUNT'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Line Count'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000417)
,p_db_column_name=>'NET_AMOUNT'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Period Net Amount'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000413)
,p_db_column_name=>'SOURCE_LAYER'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Source Layer'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(7326040000000451)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'PRIMARY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'ACCOUNT_CONCAT:SOURCE_LAYER:JE_SOURCE:JE_CATEGORY:ENTRY_STATUS:NET_AMOUNT:LINE_COUNT'
,p_sort_column_1=>'NET_AMOUNT'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000108)
,p_plug_name=>'Org Close & Data Health'
,p_static_id=>'inv73-tab-org-health'
,p_region_name=>'inv73-tab-org-health'
,p_parent_plug_id=>wwv_flow_imp.id(7326040000000105)
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>30
,p_plug_display_point=>'SUB_REGIONS'
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select st.org_id,',
'       st.ou_name,',
'       st.org_code,',
'       st.org_name,',
'       st.open_flag,',
'       st.summarized_flag,',
'       st.source_mode,',
'       st.health_status,',
'       case st.health_status',
'         when ''CPCS_MISMATCH'' then ''TMS Close Diff''',
'         when ''OPEN_PERIOD'' then ''Open Period''',
'         when ''MISSING_OH_DATA'' then ''Missing OH Data''',
'         when ''PENDING_TXNS'' then ''Pending Txns''',
'         else st.health_status',
'       end health_label,',
'       st.oh_value,',
'       st.intst_value,',
'       st.wip_value,',
'       st.cpcs_total_value,',
'       st.trex_vs_cpcs_diff,',
'       nvl(st.pending_mmt_cnt, 0) + nvl(st.pending_mti_cnt, 0) + nvl(st.pending_wcti_cnt, 0) pending_total,',
'       st.oh_row_cnt,',
'       st.expense_sub_value,',
'       st.health_notes,',
'       case',
'         when nvl(st.pending_mmt_cnt, 0) + nvl(st.pending_mti_cnt, 0) + nvl(st.pending_wcti_cnt, 0) > 0 then',
'           apex_page.get_url(',
'             p_page => 61,',
'             p_clear_cache => ''61'',',
'             p_items => ''P61_PERIOD_NAME,P61_RESOLUTION,P61_DRILL_ORG_ID,P61_DRILL_ORG_CODE,P61_AUTO_RUN'',',
'             p_values => rn.period_name || '',ALL,'' || to_char(st.org_id) || '','' || replace(st.org_code, '','', '''') || '',Y'',',
'             p_plain_url => true',
'           )',
'       end pending_url',
'  from xxme_inv_recon_org_status st,',
'       xxme_inv_recon_run rn',
' where st.run_id = to_number(:P73_RUN_ID default null on conversion error)',
'   and st.run_id = rn.run_id',
'   and (:P73_OU_ID is null or st.ou_id = to_number(:P73_OU_ID default null on conversion error))',
'   and (:P73_ORG_ID is null or st.org_id = to_number(:P73_ORG_ID default null on conversion error))',
'   and (',
'     :P73_SELECTED_CCID is null',
'     or exists (',
'       select 1',
'         from xxme_inv_recon_org_snap os',
'        where os.run_id = st.run_id',
'          and os.org_id = st.org_id',
'          and os.ccid = to_number(:P73_SELECTED_CCID default null on conversion error)',
'     )',
'     or exists (',
'       select 1',
'         from xxme_inv_recon_acct_snap ac',
'        where ac.run_id = st.run_id',
'          and ac.ccid = to_number(:P73_SELECTED_CCID default null on conversion error)',
'          and instr('', '' || ac.owner_org_codes || '', '', '', '' || st.org_code || '', '') > 0',
'     )',
'   )'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P73_RUN_ID,P73_OU_ID,P73_ORG_ID,P73_SELECTED_CCID'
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
 p_id=>wwv_flow_imp.id(7326040000000501)
,p_no_data_found_message=>'Click Refresh Snapshot to inspect organization period close and TMS Period Close health.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_download_formats=>'CSV:XLSX'
,p_enable_mail_download=>'N'
,p_internal_uid=>7326040000000501
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Inventory organization close and valuation health summary (ORG_CODE, ORG_NAME, OPEN_FLAG, SUMMARIZED_FLAG, HEALTH_STATUS, OH_VALUE, INTST_VALUE, WIP_VALUE, CPCS_TOTAL_VALUE, TREX_VS_CPCS_DIFF, PENDING_TOTAL, EXPENSE_SUB_VALUE, SOURCE_MODE, HEALTH_NOT'
||'ES).'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000521)
,p_db_column_name=>'CPCS_TOTAL_VALUE'
,p_display_order=>110
,p_column_identifier=>'K'
,p_column_label=>'TMS Period Close'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000525)
,p_db_column_name=>'EXPENSE_SUB_VALUE'
,p_display_order=>150
,p_column_identifier=>'O'
,p_column_label=>'Expense Subinv (Excl)'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000529)
,p_db_column_name=>'HEALTH_LABEL'
,p_display_order=>190
,p_column_identifier=>'S'
,p_column_label=>'Health Label'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000526)
,p_db_column_name=>'HEALTH_NOTES'
,p_display_order=>160
,p_column_identifier=>'P'
,p_column_label=>'Notes'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000517)
,p_db_column_name=>'HEALTH_STATUS'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Health'
,p_column_html_expression=>'<span class="inv73-badge inv73-hl-#HEALTH_STATUS#">#HEALTH_LABEL#</span>'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000519)
,p_db_column_name=>'INTST_VALUE'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'TREX Intransit'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000524)
,p_db_column_name=>'OH_ROW_CNT'
,p_display_order=>140
,p_column_identifier=>'N'
,p_column_label=>'OH Rows'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000518)
,p_db_column_name=>'OH_VALUE'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'TREX On-hand'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000515)
,p_db_column_name=>'OPEN_FLAG'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Open'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000513)
,p_db_column_name=>'ORG_CODE'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Org Code'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000511)
,p_db_column_name=>'ORG_ID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'Org ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000514)
,p_db_column_name=>'ORG_NAME'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Org Name'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000512)
,p_db_column_name=>'OU_NAME'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Operating Unit'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000523)
,p_db_column_name=>'PENDING_TOTAL'
,p_display_order=>130
,p_column_identifier=>'M'
,p_column_label=>'Pending Txns'
,p_column_html_expression=>'{if PENDING_URL/}<a href="#PENDING_URL#" target="_blank" rel="noopener noreferrer">#PENDING_TOTAL#</a>{else/}#PENDING_TOTAL#{endif/}'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000527)
,p_db_column_name=>'PENDING_URL'
,p_display_order=>170
,p_column_identifier=>'Q'
,p_column_label=>'Pending URL'
,p_column_type=>'STRING'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000528)
,p_db_column_name=>'SOURCE_MODE'
,p_display_order=>180
,p_column_identifier=>'R'
,p_column_label=>'Data Source'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000516)
,p_db_column_name=>'SUMMARIZED_FLAG'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Summarized'
,p_column_type=>'STRING'
,p_column_alignment=>'CENTER'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000522)
,p_db_column_name=>'TREX_VS_CPCS_DIFF'
,p_display_order=>120
,p_column_identifier=>'L'
,p_column_label=>'TREX vs TMS Close Diff'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000520)
,p_db_column_name=>'WIP_VALUE'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'WIP Valuation'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(7326040000000551)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'PRIMARY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_report_columns=>'OU_NAME:ORG_CODE:ORG_NAME:OPEN_FLAG:SUMMARIZED_FLAG:HEALTH_STATUS:OH_VALUE:INTST_VALUE:WIP_VALUE:CPCS_TOTAL_VALUE:TREX_VS_CPCS_DIFF:PENDING_TOTAL:OH_ROW_CNT:EXPENSE_SUB_VALUE:SOURCE_MODE:HEALTH_NOTES'
,p_sort_column_1=>'ORG_CODE'
,p_sort_direction_1=>'ASC'
);
wwv_flow_imp_page.create_page_plug(
 p_id=>wwv_flow_imp.id(7326040000000106)
,p_plug_name=>'Org & Subinventory Breakdown'
,p_static_id=>'inv73-tab-org-sub'
,p_region_name=>'inv73-tab-org-sub'
,p_parent_plug_id=>wwv_flow_imp.id(7326040000000105)
,p_region_template_options=>'#DEFAULT#:t-IRR-region--hideHeader js-addHiddenHeadingRoleDesc'
,p_plug_template=>2103954283454391425
,p_plug_display_sequence=>10
,p_plug_display_point=>'SUB_REGIONS'
,p_plug_item_display_point=>'ABOVE'
,p_query_type=>'SQL'
,p_plug_source=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select os.ccid,',
'       os.org_id,',
'       os.ou_name,',
'       os.org_code,',
'       os.org_name,',
'       os.account_concat,',
'       os.bucket,',
'       os.subinventory_code,',
'       os.val_amount,',
'       os.source_row_cnt',
'  from xxme_inv_recon_org_snap os',
' where os.run_id = to_number(:P73_RUN_ID default null on conversion error)',
'   and (:P73_SELECTED_CCID is null or os.ccid = to_number(:P73_SELECTED_CCID default null on conversion error))',
'   and (:P73_OU_ID is null or os.ou_id = to_number(:P73_OU_ID default null on conversion error))',
'   and (:P73_ORG_ID is null or os.org_id = to_number(:P73_ORG_ID default null on conversion error))'))
,p_plug_source_type=>'NATIVE_IR'
,p_ajax_items_to_submit=>'P73_RUN_ID,P73_SELECTED_CCID,P73_OU_ID,P73_ORG_ID'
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
 p_id=>wwv_flow_imp.id(7326040000000301)
,p_no_data_found_message=>'No org or subinventory breakdown rows for the active filters.'
,p_pagination_type=>'ROWS_X_TO_Y'
,p_pagination_display_pos=>'BOTTOM_RIGHT'
,p_report_list_mode=>'TABS'
,p_lazy_loading=>true
,p_show_detail_link=>'N'
,p_download_formats=>'CSV:XLSX'
,p_enable_mail_download=>'N'
,p_internal_uid=>7326040000000301
,p_ai_search_mode=>'A'
,p_ai_report_hint=>'Inventory valuation breakdown by OU_NAME, ORG_CODE, ORG_NAME, ACCOUNT_CONCAT, BUCKET (On-hand/WIP/Intransit), and SUBINVENTORY_CODE with VAL_AMOUNT and SOURCE_ROW_CNT.'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000316)
,p_db_column_name=>'ACCOUNT_CONCAT'
,p_display_order=>60
,p_column_identifier=>'F'
,p_column_label=>'Account'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000317)
,p_db_column_name=>'BUCKET'
,p_display_order=>70
,p_column_identifier=>'G'
,p_column_label=>'Bucket'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000311)
,p_db_column_name=>'CCID'
,p_display_order=>10
,p_column_identifier=>'A'
,p_column_label=>'CCID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000314)
,p_db_column_name=>'ORG_CODE'
,p_display_order=>40
,p_column_identifier=>'D'
,p_column_label=>'Org Code'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000312)
,p_db_column_name=>'ORG_ID'
,p_display_order=>20
,p_column_identifier=>'B'
,p_column_label=>'Org ID'
,p_column_type=>'NUMBER'
,p_display_text_as=>'HIDDEN_ESCAPE_SC'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000315)
,p_db_column_name=>'ORG_NAME'
,p_display_order=>50
,p_column_identifier=>'E'
,p_column_label=>'Org Name'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000313)
,p_db_column_name=>'OU_NAME'
,p_display_order=>30
,p_column_identifier=>'C'
,p_column_label=>'Operating Unit'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000320)
,p_db_column_name=>'SOURCE_ROW_CNT'
,p_display_order=>100
,p_column_identifier=>'J'
,p_column_label=>'Source Rows'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G990'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000318)
,p_db_column_name=>'SUBINVENTORY_CODE'
,p_display_order=>80
,p_column_identifier=>'H'
,p_column_label=>'Subinventory / Element / FOB'
,p_column_type=>'STRING'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_column(
 p_id=>wwv_flow_imp.id(7326040000000319)
,p_db_column_name=>'VAL_AMOUNT'
,p_display_order=>90
,p_column_identifier=>'I'
,p_column_label=>'Valuation Amount'
,p_column_type=>'NUMBER'
,p_heading_alignment=>'RIGHT'
,p_column_alignment=>'RIGHT'
,p_format_mask=>'FM999G999G999G990D00'
,p_use_as_row_header=>'N'
,p_available_clientside=>'N'
);
wwv_flow_imp_page.create_worksheet_rpt(
 p_id=>wwv_flow_imp.id(7326040000000351)
,p_application_user=>'APXWS_DEFAULT'
,p_report_seq=>10
,p_report_alias=>'PRIMARY'
,p_status=>'PUBLIC'
,p_is_default=>'Y'
,p_display_rows=>25
,p_report_columns=>'OU_NAME:ORG_CODE:ORG_NAME:ACCOUNT_CONCAT:BUCKET:SUBINVENTORY_CODE:VAL_AMOUNT:SOURCE_ROW_CNT'
,p_sort_column_1=>'VAL_AMOUNT'
,p_sort_direction_1=>'DESC'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(7326040000000704)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(7326040000000104)
,p_button_name=>'CLEAR_ACCOUNT'
,p_static_id=>'inv73-clear-account'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#:t-Button--iconLeft'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Clear Account Filter'
,p_button_position=>'CREATE'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-times'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(7326040000000702)
,p_button_sequence=>10
,p_button_plug_id=>wwv_flow_imp.id(7326040000000101)
,p_button_name=>'CLEAR_FILTERS'
,p_static_id=>'inv73-clear-filters'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#:t-Button--iconLeft'
,p_button_template_id=>2086257187394300437
,p_button_image_alt=>'Reset Filters'
,p_button_position=>'EDIT'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-undo'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_button(
 p_id=>wwv_flow_imp.id(7326040000000701)
,p_button_sequence=>20
,p_button_plug_id=>wwv_flow_imp.id(7326040000000101)
,p_button_name=>'RUN_RECON'
,p_static_id=>'inv73-run-recon'
,p_show_as_disabled=>false
,p_button_action=>'DEFINED_BY_DA'
,p_button_template_options=>'#DEFAULT#:t-Button--iconLeft'
,p_button_template_id=>2086257187394300437
,p_button_is_hot=>'Y'
,p_button_image_alt=>'Refresh Snapshot'
,p_button_position=>'EDIT'
,p_warn_on_unsaved_changes=>null
,p_icon_css_classes=>'fa-refresh'
,p_grid_new_row=>'Y'
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000809)
,p_name=>'P73_ACTIVE_RUN_ID'
,p_item_sequence=>130
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000801)
,p_name=>'P73_LEDGER_ID'
,p_item_sequence=>10
,p_item_plug_id=>wwv_flow_imp.id(7326040000000101)
,p_item_default=>'5001'
,p_prompt=>'Ledger'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_named_lov=>'TMS_APPROVED_LEDGERS'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'Select Ledger'
,p_cHeight=>1
,p_colspan=>3
,p_grid_label_column_span=>0
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_help_text=>'Select the General Ledger. Changing Ledger or Period loads the latest stored snapshot automatically without re-querying EBS.'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000804)
,p_name=>'P73_ORG_ID'
,p_item_sequence=>40
,p_item_plug_id=>wwv_flow_imp.id(7326040000000101)
,p_prompt=>'Inventory Org (Optional)'
,p_placeholder=>'All Inventory Orgs'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_POPUP_LOV'
,p_lov=>unistr('select max(org_code || '' \00B7 '' || org_name) d, to_char(org_id) r from xxinv128_org_period_mv where ledger_id = to_number(:P73_LEDGER_ID default null on conversion error) and (:P73_OU_ID is null or ou_id = to_number(:P73_OU_ID default null on conversion')
||' error)) and acct_period_id is not null group by org_id order by max(org_code)'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'All Inventory Orgs'
,p_lov_cascade_parent_items=>'P73_LEDGER_ID,P73_OU_ID'
,p_ajax_items_to_submit=>'P73_LEDGER_ID,P73_OU_ID'
,p_ajax_optimize_refresh=>'Y'
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_help_text=>'Optional local filter by Inventory Organization. Filters the current snapshot instantaneously without re-running extraction.'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'case_sensitive', 'N',
  'display_as', 'POPUP',
  'fetch_on_search', 'N',
  'initial_fetch', 'FIRST_ROWSET',
  'manual_entry', 'N',
  'match_type', 'CONTAINS',
  'min_chars', '0')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000803)
,p_name=>'P73_OU_ID'
,p_item_sequence=>30
,p_item_plug_id=>wwv_flow_imp.id(7326040000000101)
,p_prompt=>'Operating Unit (Optional)'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_SELECT_LIST'
,p_lov=>'select max(ou_name) d, to_char(ou_id) r from xxinv128_org_period_mv where ledger_id = to_number(:P73_LEDGER_ID default null on conversion error) and ou_id is not null group by ou_id order by max(ou_name)'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'All Operating Units'
,p_lov_cascade_parent_items=>'P73_LEDGER_ID'
,p_ajax_items_to_submit=>'P73_LEDGER_ID'
,p_ajax_optimize_refresh=>'Y'
,p_cHeight=>1
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_grid_label_column_span=>0
,p_field_template=>1612549609962752680
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'NO'
,p_help_text=>'Optional local filter by Operating Unit. Shared accounts keep GL Ending Balance at the full account level and split subledger value into Selected Scope and Other Orgs.'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'page_action_on_selection', 'NONE')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000802)
,p_name=>'P73_PERIOD_NAME'
,p_item_sequence=>20
,p_item_plug_id=>wwv_flow_imp.id(7326040000000101)
,p_item_default=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select m.period_name',
'  from xxinv128_org_period_mv m',
' where m.ledger_id = to_number(:P73_LEDGER_ID default null on conversion error)',
'   and m.period_start_date <= trunc(sysdate)',
' group by m.period_name',
' order by',
'   case',
'     when exists (',
'       select 1',
'         from xxme_inv_recon_run r',
'        where r.ledger_id = to_number(:P73_LEDGER_ID default null on conversion error)',
'          and r.period_name = m.period_name',
'          and r.status = ''COMPLETED''',
'     ) then 1',
'     when max(m.open_flag) = ''N'' then 2',
'     else 3',
'   end,',
'   max(m.period_start_date) desc',
' fetch first 1 row only'))
,p_item_default_type=>'SQL_QUERY'
,p_prompt=>'Period'
,p_placeholder=>'Select period'
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_POPUP_LOV'
,p_lov=>'select period_name d, period_name r from xxinv128_org_period_mv where ledger_id = to_number(:P73_LEDGER_ID default null on conversion error) and period_start_date <= trunc(sysdate) group by period_name order by max(period_start_date) desc'
,p_lov_display_null=>'YES'
,p_lov_null_text=>'Select period'
,p_lov_cascade_parent_items=>'P73_LEDGER_ID'
,p_ajax_items_to_submit=>'P73_LEDGER_ID'
,p_ajax_optimize_refresh=>'Y'
,p_begin_on_new_line=>'N'
,p_colspan=>3
,p_grid_label_column_span=>0
,p_field_template=>1612549789555753698
,p_item_template_options=>'#DEFAULT#'
,p_lov_display_extra=>'YES'
,p_help_text=>'Select the accounting period. Closed periods use frozen BOLINF + TMS Period Close snapshots; open periods use provisional live EBS balances.'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'case_sensitive', 'N',
  'display_as', 'POPUP',
  'fetch_on_search', 'N',
  'initial_fetch', 'FIRST_ROWSET',
  'manual_entry', 'N',
  'match_type', 'CONTAINS',
  'min_chars', '0')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000805)
,p_name=>'P73_RUN_ID'
,p_item_sequence=>100
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000806)
,p_name=>'P73_SELECTED_CCID'
,p_item_sequence=>110
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_item(
 p_id=>wwv_flow_imp.id(7326040000000807)
,p_name=>'P73_SELECTED_ORG_ID'
,p_item_sequence=>120
,p_source_type=>'ALWAYS_NULL'
,p_display_as=>'NATIVE_HIDDEN'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'value_protected', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(7326040000000971)
,p_name=>'DA_CLEAR_ACCOUNT'
,p_static_id=>'da-clear-account'
,p_event_sequence=>50
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(7326040000000704)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000972)
,p_event_id=>wwv_flow_imp.id(7326040000000971)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-clear'
,p_action=>'NATIVE_CLEAR'
,p_affected_elements_type=>'ITEM'
,p_affected_elements=>'P73_SELECTED_CCID,P73_SELECTED_ORG_ID'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000974)
,p_event_id=>wwv_flow_imp.id(7326040000000971)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000104)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000975)
,p_event_id=>wwv_flow_imp.id(7326040000000971)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-2'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000106)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000976)
,p_event_id=>wwv_flow_imp.id(7326040000000971)
,p_event_result=>'TRUE'
,p_action_sequence=>40
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-3'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000107)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000978)
,p_event_id=>wwv_flow_imp.id(7326040000000971)
,p_event_result=>'TRUE'
,p_action_sequence=>50
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-4'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000108)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(7326040000000981)
,p_name=>'DA_CLEAR_FILTERS'
,p_static_id=>'da-clear-filters'
,p_event_sequence=>60
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(7326040000000702)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000982)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-javascript-code'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', wwv_flow_string.join(wwv_flow_t_varchar2(
    'apex.item("P73_OU_ID").setValue("", null, true);',
    'apex.item("P73_ORG_ID").setValue("", null, true);',
    'apex.item("P73_SELECTED_CCID").setValue("", null, true);',
    'apex.item("P73_SELECTED_ORG_ID").setValue("", null, true);',
    'apex.jQuery("#P73_ORG_ID").trigger("apexrefresh");')))).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000984)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000102)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000985)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>40
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-2'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000103)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000986)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>50
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-3'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000104)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000987)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>60
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-4'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000106)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000988)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>70
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-5'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000107)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000989)
,p_event_id=>wwv_flow_imp.id(7326040000000981)
,p_event_result=>'TRUE'
,p_action_sequence=>80
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-6'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000108)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(7326040000000921)
,p_name=>'DA_LEDGER_PERIOD_CHANGE'
,p_static_id=>'da-ledger-period-change'
,p_event_sequence=>20
,p_triggering_element_type=>'ITEM'
,p_triggering_element=>'P73_LEDGER_ID,P73_PERIOD_NAME'
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'change'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000922)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-execute-plsql-code'
,p_action=>'NATIVE_EXECUTE_PLSQL_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'items_to_return', 'P73_RUN_ID,P73_ACTIVE_RUN_ID,P73_SELECTED_CCID,P73_SELECTED_ORG_ID',
  'items_to_submit', 'P73_LEDGER_ID,P73_PERIOD_NAME',
  'language', 'PLSQL',
  'plsql_code', wwv_flow_string.join(wwv_flow_t_varchar2(
    'declare',
    '  l_ledger_id number := to_number(:P73_LEDGER_ID default null on conversion error);',
    'begin',
    '  :P73_RUN_ID := to_char(xxme_inv_recon_pkg.get_latest_run_id(l_ledger_id, :P73_PERIOD_NAME));',
    '  :P73_ACTIVE_RUN_ID := to_char(xxme_inv_recon_pkg.get_active_run_id(l_ledger_id, :P73_PERIOD_NAME));',
    '  :P73_SELECTED_CCID := null;',
    '  :P73_SELECTED_ORG_ID := null;',
    'end;')),
  'show_processing', 'N',
  'suppress_change_event', 'N')).to_clob
,p_wait_for_result=>'Y'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000930)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>80
,p_execute_on_page_init=>'N'
,p_static_id=>'native-javascript-code'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', 'inv73StartPolling();')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000923)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000102)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000924)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-2'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000103)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000925)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>40
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-3'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000104)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000926)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>50
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-4'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000106)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000927)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>60
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-5'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000107)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000928)
,p_event_id=>wwv_flow_imp.id(7326040000000921)
,p_event_result=>'TRUE'
,p_action_sequence=>70
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-6'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000108)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(7326040000000901)
,p_name=>'DA_RUN_RECON'
,p_static_id=>'da-run-recon'
,p_event_sequence=>10
,p_triggering_element_type=>'BUTTON'
,p_triggering_button_id=>wwv_flow_imp.id(7326040000000701)
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'click'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000902)
,p_event_id=>wwv_flow_imp.id(7326040000000901)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_name=>'Queue Background Capture'
,p_static_id=>'da-run-exec'
,p_action=>'NATIVE_EXECUTE_PLSQL_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'items_to_return', 'P73_ACTIVE_RUN_ID',
  'items_to_submit', 'P73_LEDGER_ID,P73_PERIOD_NAME',
  'language', 'PLSQL',
  'plsql_code', wwv_flow_string.join(wwv_flow_t_varchar2(
    'declare',
    '  l_run_id          number;',
    '  l_already_running varchar2(1);',
    'begin',
    '  xxme_inv_recon_pkg.submit_reconciliation(',
    '    p_ledger_id       => to_number(:P73_LEDGER_ID default null on conversion error),',
    '    p_period_name     => :P73_PERIOD_NAME,',
    '    p_requested_by    => coalesce(v(''APP_USER''), user),',
    '    p_run_id          => l_run_id,',
    '    p_already_running => l_already_running',
    '  );',
    '  :P73_ACTIVE_RUN_ID := to_char(l_run_id);',
    'end;')),
  'show_processing', 'Y',
  'suppress_change_event', 'N')).to_clob
,p_wait_for_result=>'Y'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000910)
,p_event_id=>wwv_flow_imp.id(7326040000000901)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-javascript-code'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', 'inv73StartPolling(); apex.message.showPageSuccess("Background capture active (Run " + apex.item("P73_ACTIVE_RUN_ID").getValue() + "). Page will auto-refresh every 4s until complete.");')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000903)
,p_event_id=>wwv_flow_imp.id(7326040000000901)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000102)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(7326040000000931)
,p_name=>'DA_SCOPE_FILTER_CHANGE'
,p_static_id=>'da-scope-filter-change'
,p_event_sequence=>30
,p_triggering_element_type=>'ITEM'
,p_triggering_element=>'P73_OU_ID,P73_ORG_ID'
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'change'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000932)
,p_event_id=>wwv_flow_imp.id(7326040000000931)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000102)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000933)
,p_event_id=>wwv_flow_imp.id(7326040000000931)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-2'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000103)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000934)
,p_event_id=>wwv_flow_imp.id(7326040000000931)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-3'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000106)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000935)
,p_event_id=>wwv_flow_imp.id(7326040000000931)
,p_event_result=>'TRUE'
,p_action_sequence=>40
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-4'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000108)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_event(
 p_id=>wwv_flow_imp.id(7326040000000941)
,p_name=>'DA_SELECT_ACCOUNT'
,p_static_id=>'da-select-account'
,p_event_sequence=>40
,p_triggering_element_type=>'JAVASCRIPT_EXPRESSION'
,p_triggering_element=>'document'
,p_bind_type=>'bind'
,p_execution_type=>'IMMEDIATE'
,p_bind_event_type=>'custom'
,p_bind_event_type_custom=>'inv73SelectAccount'
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000946)
,p_event_id=>wwv_flow_imp.id(7326040000000941)
,p_event_result=>'TRUE'
,p_action_sequence=>40
,p_execute_on_page_init=>'N'
,p_static_id=>'native-javascript-code'
,p_action=>'NATIVE_JAVASCRIPT_CODE'
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'js_code', 'var el = document.getElementById("inv73-drill-context"); if (el) { el.scrollIntoView({behavior: "smooth", block: "start"}); }')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000942)
,p_event_id=>wwv_flow_imp.id(7326040000000941)
,p_event_result=>'TRUE'
,p_action_sequence=>10
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000104)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000943)
,p_event_id=>wwv_flow_imp.id(7326040000000941)
,p_event_result=>'TRUE'
,p_action_sequence=>20
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-2'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000106)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000944)
,p_event_id=>wwv_flow_imp.id(7326040000000941)
,p_event_result=>'TRUE'
,p_action_sequence=>30
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-3'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000107)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_da_action(
 p_id=>wwv_flow_imp.id(7326040000000947)
,p_event_id=>wwv_flow_imp.id(7326040000000941)
,p_event_result=>'TRUE'
,p_action_sequence=>35
,p_execute_on_page_init=>'N'
,p_static_id=>'native-refresh-4'
,p_action=>'NATIVE_REFRESH'
,p_affected_elements_type=>'REGION'
,p_affected_region_id=>wwv_flow_imp.id(7326040000000108)
,p_attributes=>wwv_flow_t_plugin_attributes(wwv_flow_t_varchar2(
  'maintain_pagination', 'N')).to_clob
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(7326040000001001)
,p_process_sequence=>10
,p_process_point=>'BEFORE_HEADER'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'Initialize Inventory Reconciliation Context'
,p_static_id=>'init-inv73-context'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_ledger_id number;',
'begin',
'  if :P73_LEDGER_ID is null then',
'    :P73_LEDGER_ID := ''5001'';',
'  end if;',
'  l_ledger_id := to_number(:P73_LEDGER_ID default null on conversion error);',
'  if :P73_PERIOD_NAME is null then',
'    for c in (',
'      select m.period_name',
'        from xxinv128_org_period_mv m',
'       where m.ledger_id = l_ledger_id',
'         and m.period_start_date <= trunc(sysdate)',
'       group by m.period_name',
'       order by',
'         case',
'           when exists (',
'             select 1',
'               from xxme_inv_recon_run r',
'              where r.ledger_id = l_ledger_id',
'                and r.period_name = m.period_name',
'                and r.status = ''COMPLETED''',
'           ) then 1',
'           when max(m.open_flag) = ''N'' then 2',
'           else 3',
'         end,',
'         max(m.period_start_date) desc',
'       fetch first 1 row only',
'    ) loop',
'      :P73_PERIOD_NAME := c.period_name;',
'    end loop;',
'  end if;',
'  :P73_RUN_ID := to_char(xxme_inv_recon_pkg.get_latest_run_id(l_ledger_id, :P73_PERIOD_NAME));',
'  :P73_ACTIVE_RUN_ID := to_char(xxme_inv_recon_pkg.get_active_run_id(l_ledger_id, :P73_PERIOD_NAME));',
'  :P73_SELECTED_CCID := null;',
'  :P73_SELECTED_ORG_ID := null;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>7326040000001001
);
wwv_flow_imp_page.create_page_process(
 p_id=>wwv_flow_imp.id(7326040000001002)
,p_process_sequence=>20
,p_process_point=>'ON_DEMAND'
,p_process_type=>'NATIVE_PLSQL'
,p_process_name=>'POLL_RUN_STATUS'
,p_static_id=>'poll-run-status'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_run_id number := to_number(:P73_ACTIVE_RUN_ID default null on conversion error);',
'  l_json   varchar2(4000);',
'begin',
'  if l_run_id is null then',
'    l_json := ''{"status":"NOT_FOUND"}'';',
'  else',
'    l_json := xxme_inv_recon_pkg.get_run_status_json(l_run_id);',
'  end if;',
'  htp.p(l_json);',
'exception',
'  when others then',
'    apex_json.open_object;',
'    apex_json.write(''status'', ''ERROR'');',
'    apex_json.write(''error'', substr(sqlerrm, 1, 300));',
'    apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_internal_uid=>7326040000001002
);
wwv_flow_imp.component_end;
end;
/

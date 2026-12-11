prompt --application/shared_components/logic/application_processes/tms_set_appearance
begin
--   Manifest
--     APPLICATION PROCESS: TMS_SET_APPEARANCE
--   Manifest End
wwv_flow_imp.component_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
wwv_flow_imp_shared.create_flow_process(
 p_id=>wwv_flow_imp.id(1282310000000201)
,p_process_sequence=>10
,p_process_point=>'ON_DEMAND'
,p_process_name=>'TMS_SET_APPEARANCE'
,p_static_id=>'tms-set-appearance'
,p_process_sql_clob=>wwv_flow_string.join(wwv_flow_t_varchar2(
'declare',
'  l_app_id   number := to_number(:APP_ID default null on conversion error);',
'  l_mode     varchar2(10) := lower(trim(apex_application.g_x01));',
'  l_style_id number;',
'begin',
'  if l_app_id is null or not apex_authentication.is_authenticated then',
'    raise_application_error(-20001, ''Authentication required'');',
'  end if;',
'  if l_mode not in (''light'', ''dark'') or l_mode is null then',
'    raise_application_error(-20002, ''Invalid appearance'');',
'  end if;',
'  select min(s.theme_style_id)',
'    into l_style_id',
'    from apex_application_theme_styles s',
'   where s.application_id=l_app_id',
'     and s.theme_number=42',
'     and lower(s.name)=case l_mode when ''dark'' then ''dark mode'' else ''light mode'' end;',
'  if l_style_id is null then',
'    raise_application_error(-20003, ''Theme style not found for application '' || l_app_id);',
'  end if;',
'  apex_theme.set_user_style(',
'    p_application_id => l_app_id,',
'    p_user           => :APP_USER,',
'    p_theme_number   => 42,',
'    p_id             => l_style_id',
'  );',
'  apex_json.open_object;',
'  apex_json.write(''ok'', true);',
'  apex_json.close_object;',
'end;'))
,p_process_clob_language=>'PLSQL'
,p_security_scheme=>wwv_flow_imp.id(18558063129193156)
);
wwv_flow_imp.component_end;
end;
/

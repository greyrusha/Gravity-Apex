prompt --application/shared_components/user_interface/lovs/tms_close_periods
begin
--   Manifest
--     TMS_CLOSE_PERIODS
--   Manifest End
wwv_flow_imp.component_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
wwv_flow_imp_shared.create_list_of_values(
 p_id=>wwv_flow_imp.id(257401733729708814)
,p_lov_name=>'TMS_CLOSE_PERIODS'
,p_static_id=>'tms-close-periods'
,p_lov_query=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select upper(to_char(period_start, ''MON-YYYY'', ''NLS_DATE_LANGUAGE=English'')) as display_value,',
'       upper(to_char(period_start, ''MON-YYYY'', ''NLS_DATE_LANGUAGE=English'')) as return_value,',
'       sort_seq',
'  from (',
'    select add_months(trunc(sysdate, ''MM''), 2 - level) as period_start,',
'           level as sort_seq',
'      from dual',
'    connect by level <= 6',
'  )'))
,p_source_type=>'SQL'
,p_location=>'LOCAL'
,p_return_column_name=>'RETURN_VALUE'
,p_display_column_name=>'DISPLAY_VALUE'
,p_default_sort_column_name=>'SORT_SEQ'
,p_default_sort_direction=>'ASC'
);
wwv_flow_imp.component_end;
end;
/

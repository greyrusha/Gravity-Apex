prompt --application/shared_components/user_interface/lovs/tms_approved_ledgers
begin
--   Manifest
--     TMS_APPROVED_LEDGERS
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
 p_id=>wwv_flow_imp.id(11630133870743781)
,p_lov_name=>'TMS_APPROVED_LEDGERS'
,p_static_id=>'tms-approved-ledgers'
,p_lov_query=>wwv_flow_string.join(wwv_flow_t_varchar2(
'select display_value,',
'       return_value,',
'       sort_seq',
'  from (',
'    select ''TEREX US'' as display_value, ''1003'' as return_value, 1 as sort_seq from dual',
'    union all',
'    select ''TEREX UK 120'' as display_value, ''5001'' as return_value, 2 as sort_seq from dual',
'    union all',
'    select ''TEREX CH'' as display_value, ''10001'' as return_value, 3 as sort_seq from dual',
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

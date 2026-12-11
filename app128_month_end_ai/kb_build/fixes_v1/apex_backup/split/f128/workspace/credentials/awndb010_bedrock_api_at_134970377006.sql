prompt --workspace/credentials/awndb010_bedrock_api_at_134970377006
begin
--   Manifest
--     CREDENTIAL: AWNDB010_BedRock_API-at-134970377006
--   Manifest End
wwv_flow_imp.component_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
wwv_imp_workspace.create_credential(
 p_id=>11449048424274988
,p_name=>'AWNDB010_BedRock_API-at-134970377006'
,p_static_id=>'AWS_BEDROCK_API_KEY'
,p_authentication_type=>'HTTP_HEADER'
,p_valid_for_urls=>wwv_flow_string.join(wwv_flow_t_varchar2(
'https://bedrock-runtime.us-east-1.amazonaws.com/',
''))
,p_prompt_on_install=>true
);
wwv_flow_imp.component_end;
end;
/

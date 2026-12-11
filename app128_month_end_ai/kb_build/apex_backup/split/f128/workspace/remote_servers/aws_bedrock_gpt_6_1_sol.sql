prompt --workspace/remote_servers/aws_bedrock_gpt_6_1_sol
begin
--   Manifest
--     REMOTE SERVER: AWS Bedrock GPT-6.1 Sol
--   Manifest End
wwv_flow_imp.component_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>100789
,p_default_application_id=>128
,p_default_id_offset=>9401733729708713
,p_default_owner=>'GL_ACCOUNTS'
);
wwv_imp_workspace.create_remote_server(
 p_id=>11451614811700715
,p_name=>'AWS Bedrock GPT-6.1 Sol'
,p_static_id=>'aws-bedrock-gpt-6-1-sol'
,p_base_url=>nvl(wwv_flow_application_install.get_remote_server_base_url('aws-bedrock-gpt-6-1-sol'),'https://bedrock-runtime.us-east-1.amazonaws.com/openai/v1')
,p_https_host=>nvl(wwv_flow_application_install.get_remote_server_https_host('aws-bedrock-gpt-6-1-sol'),'')
,p_server_type=>'GENERATIVE_AI'
,p_credential_id=>11449048424274988
,p_ai_provider_type=>'GENERIC_OPENAI'
,p_ai_provider_api=>'RESPONSES'
,p_ai_is_builder_service=>true
,p_ai_is_default_for_new_apps=>true
,p_ai_model_name=>nvl(wwv_flow_application_install.get_remote_server_ai_model('aws-bedrock-gpt-6-1-sol'),'us.openai.gpt-6.1-sol')
,p_ai_oci_compartment_id=>nvl(wwv_flow_application_install.get_remote_server_ai_oci_comp('aws-bedrock-gpt-6-1-sol'),'')
,p_ai_oci_serving_mode=>nvl(wwv_flow_application_install.get_remote_server_ai_oci_srvmd('aws-bedrock-gpt-6-1-sol'),'')
,p_ai_oci_endpoint_id=>nvl(wwv_flow_application_install.get_remote_server_ai_oci_endpt('aws-bedrock-gpt-6-1-sol'),'')
,p_ai_oci_project_id=>nvl(wwv_flow_application_install.get_remote_server_ai_oci_proj('aws-bedrock-gpt-6-1-sol'),'')
,p_ai_http_headers=>nvl(wwv_flow_application_install.get_remote_server_ai_headers('aws-bedrock-gpt-6-1-sol'),'')
,p_ai_attributes=>nvl(wwv_flow_application_install.get_remote_server_ai_attrs('aws-bedrock-gpt-6-1-sol'),'')
,p_ai_max_tokens=>nvl(wwv_flow_application_install.get_remote_server_ai_maxtokens('aws-bedrock-gpt-6-1-sol'),'')
,p_prompt_on_install=>false
);
wwv_flow_imp.component_end;
end;
/

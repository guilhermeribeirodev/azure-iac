output "developer_group_object_id" { value = azuread_group.developers.object_id }
output "developer_group_name"     { value = azuread_group.developers.display_name }
output "developer_role_name"      { value = azurerm_role_definition.developer.name }
output "cicd_sp_client_id"        { value = azuread_application.cicd.client_id }
output "cicd_sp_client_secret"    {
  value     = azuread_service_principal_password.cicd.value
  sensitive = true
}
output "cicd_sp_tenant_id"        { value = data.azuread_client_config.current.tenant_id }

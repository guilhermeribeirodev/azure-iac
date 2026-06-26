output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "app_url" {
  description = "Primary application URL"
  value       = "https://${module.app_service.app_hostname}"
}

output "front_door_url" {
  description = "Global entry point (Front Door)"
  value       = module.traffic_routing.front_door_endpoint
}

output "app_config_endpoint" {
  description = "Azure App Configuration endpoint for feature flags"
  value       = module.feature_flags.app_config_endpoint
}

output "acr_login_server" {
  description = "Container Registry login server"
  value       = module.app_service.acr_login_server
}

output "developer_role_name" {
  description = "Custom developer RBAC role name"
  value       = module.iam.developer_role_name
}

output "developer_group_name" {
  description = "Azure AD developer security group"
  value       = module.iam.developer_group_name
}

output "pipeline_service_connection_instructions" {
  description = "Manual step: create a Service Connection in Azure DevOps using this SP"
  value       = module.pipeline.service_principal_instructions
}

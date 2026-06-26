output "app_hostname"      { value = azurerm_linux_web_app.main.default_hostname }
output "app_service_id"    { value = azurerm_linux_web_app.main.id }
output "app_service_name"  { value = azurerm_linux_web_app.main.name }
output "staging_hostname"  { value = azurerm_linux_web_app_slot.staging.default_hostname }
output "acr_login_server"  { value = azurerm_container_registry.main.login_server }
output "acr_id"            { value = azurerm_container_registry.main.id }
output "app_msi_id"        { value = azurerm_linux_web_app.main.identity[0].principal_id }
output "instrumentation_key" {
  value     = azurerm_application_insights.main.instrumentation_key
  sensitive = true
}

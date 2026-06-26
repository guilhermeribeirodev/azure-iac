output "service_principal_instructions" {
  value = <<-EOT
    ─────────────────────────────────────────────────────────────
    Manual step: Azure DevOps Service Connection setup
    ─────────────────────────────────────────────────────────────
    1. In Azure DevOps → Project Settings → Service Connections
    2. New Service Connection → Azure Resource Manager → Service Principal (manual)
    3. Subscription ID  : (from Key Vault secret: azure-subscription-id)
    4. Client ID        : (from Key Vault secret: devops-sp-client-id)
    5. Client Secret    : (from Key Vault secret: devops-sp-client-secret)
    6. Tenant ID        : (from Key Vault secret: devops-sp-tenant-id)
    7. Name the connection: "sc-${var.prefix}"
    Key Vault: kv-${var.prefix}-pipe
    ─────────────────────────────────────────────────────────────
  EOT
}

output "artifact_storage_name" { value = azurerm_storage_account.artifacts.name }
output "key_vault_name"        { value = azurerm_key_vault.pipeline.name }
output "devops_sp_client_id"   { value = azuread_application.devops.client_id }

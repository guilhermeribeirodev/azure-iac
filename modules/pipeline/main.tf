# This module provisions the Azure-side infrastructure for CI/CD.
# The actual pipeline is defined in .devops/azure-pipelines.yml.
# After applying, create a Service Connection in Azure DevOps using the SP outputs.

data "azurerm_subscription" "current" {}
data "azuread_client_config" "current" {}

# ─── Key Vault (stores pipeline secrets) ─────────────────────────────────────

resource "azurerm_key_vault" "pipeline" {
  name                        = "kv-${var.prefix}-pipe"
  resource_group_name         = var.resource_group_name
  location                    = var.location
  tenant_id                   = data.azuread_client_config.current.tenant_id
  sku_name                    = "standard"
  purge_protection_enabled    = true
  soft_delete_retention_days  = 7
  enable_rbac_authorization   = true
  tags                        = var.tags
}

# ─── Storage for pipeline artefacts ──────────────────────────────────────────

resource "random_string" "storage_suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "azurerm_storage_account" "artifacts" {
  name                     = "st${replace(var.prefix, "-", "")}pipe${random_string.storage_suffix.result}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = var.tags
}

resource "azurerm_storage_container" "artifacts" {
  name                  = "build-artifacts"
  storage_account_name  = azurerm_storage_account.artifacts.name
  container_access_type = "private"
}

# ─── Service Principal for Azure DevOps Service Connection ───────────────────

resource "azuread_application" "devops" {
  display_name = "sp-${var.prefix}-devops"
}

resource "azuread_service_principal" "devops" {
  client_id = azuread_application.devops.client_id
}

resource "azuread_service_principal_password" "devops" {
  service_principal_id = azuread_service_principal.devops.id
  end_date_relative    = "8760h"
}

resource "azurerm_role_assignment" "devops_contributor" {
  scope                = "/subscriptions/${data.azurerm_subscription.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.devops.object_id
}

resource "azurerm_role_assignment" "devops_acr_push" {
  scope                = var.acr_id
  role_definition_name = "AcrPush"
  principal_id         = azuread_service_principal.devops.object_id
}

# ─── Store SP credentials in Key Vault ───────────────────────────────────────

resource "azurerm_key_vault_secret" "sp_client_id" {
  name         = "devops-sp-client-id"
  value        = azuread_application.devops.client_id
  key_vault_id = azurerm_key_vault.pipeline.id
  depends_on   = [azurerm_role_assignment.devops_contributor]
}

resource "azurerm_key_vault_secret" "sp_client_secret" {
  name         = "devops-sp-client-secret"
  value        = azuread_service_principal_password.devops.value
  key_vault_id = azurerm_key_vault.pipeline.id
  depends_on   = [azurerm_role_assignment.devops_contributor]
}

resource "azurerm_key_vault_secret" "sp_tenant_id" {
  name         = "devops-sp-tenant-id"
  value        = data.azuread_client_config.current.tenant_id
  key_vault_id = azurerm_key_vault.pipeline.id
  depends_on   = [azurerm_role_assignment.devops_contributor]
}

resource "azurerm_key_vault_secret" "subscription_id" {
  name         = "azure-subscription-id"
  value        = data.azurerm_subscription.current.subscription_id
  key_vault_id = azurerm_key_vault.pipeline.id
  depends_on   = [azurerm_role_assignment.devops_contributor]
}

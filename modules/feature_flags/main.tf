resource "azurerm_app_configuration" "main" {
  name                = "appcfg-${var.prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "standard"  # standard supports labels & snapshots

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# ─── Feature flags ────────────────────────────────────────────────────────────
# Each flag is stored as a .appconfig.featureflag key.
# Label = ticket number so you can trace which ticket enabled what.

resource "azurerm_app_configuration_feature" "flags" {
  for_each = var.feature_flags

  configuration_store_id = azurerm_app_configuration.main.id
  description            = "Managed by Terraform | ticket: ${var.ticket_number}"
  name                   = each.key
  label                  = var.ticket_number != "" ? var.ticket_number : "terraform"
  enabled                = each.value
}

# ─── App Configuration Data Reader role for the App Service MSI ──────────────

resource "azurerm_role_assignment" "app_reads_config" {
  count                = var.app_service_principal_id != "" ? 1 : 0
  scope                = azurerm_app_configuration.main.id
  role_definition_name = "App Configuration Data Reader"
  principal_id         = var.app_service_principal_id
}

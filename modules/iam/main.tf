data "azurerm_subscription" "current" {}
data "azuread_client_config" "current" {}

# ─── Security Group ────────────────────────────────────────────────────────────

resource "azuread_group" "developers" {
  display_name     = "grp-${var.prefix}-developers"
  security_enabled = true
  description      = "Developer group — build, deploy, and read Azure resources"
}

data "azuread_user" "members" {
  for_each            = toset(var.developer_group_members)
  user_principal_name = each.value
}

resource "azuread_group_member" "developers" {
  for_each         = data.azuread_user.members
  group_object_id  = azuread_group.developers.object_id
  member_object_id = each.value.object_id
}

# ─── Custom Developer RBAC Role ────────────────────────────────────────────────

resource "azurerm_role_definition" "developer" {
  name        = "Developer-${var.prefix}"
  scope       = data.azurerm_subscription.current.id
  description = "Single developer role: build, deploy, read logs, manage feature flags"

  permissions {
    actions = [
      # App Service — deploy & read
      "Microsoft.Web/sites/read",
      "Microsoft.Web/sites/write",
      "Microsoft.Web/sites/restart/action",
      "Microsoft.Web/sites/publishxml/action",
      "Microsoft.Web/sites/slots/read",
      "Microsoft.Web/sites/slots/write",
      "Microsoft.Web/sites/slots/slotsswap/action",
      "Microsoft.Web/sites/config/read",
      "Microsoft.Web/sites/config/write",
      "Microsoft.Web/sites/deployments/read",
      "Microsoft.Web/sites/deployments/write",
      "Microsoft.Web/serverfarms/read",

      # Container Registry — push/pull images
      "Microsoft.ContainerRegistry/registries/read",
      "Microsoft.ContainerRegistry/registries/pull/read",
      "Microsoft.ContainerRegistry/registries/push/write",
      "Microsoft.ContainerRegistry/registries/listCredentials/action",

      # App Configuration — feature flags
      "Microsoft.AppConfiguration/configurationStores/read",
      "Microsoft.AppConfiguration/configurationStores/keyValues/read",
      "Microsoft.AppConfiguration/configurationStores/keyValues/write",
      "Microsoft.AppConfiguration/configurationStores/keyValues/delete",

      # Monitor & Logs
      "Microsoft.Insights/components/read",
      "Microsoft.Insights/logs/read",
      "Microsoft.OperationalInsights/workspaces/read",
      "Microsoft.OperationalInsights/workspaces/query/read",

      # Key Vault — read secrets (no write/delete)
      "Microsoft.KeyVault/vaults/read",
      "Microsoft.KeyVault/vaults/secrets/read",

      # Resource group — read only
      "Microsoft.Resources/subscriptions/resourceGroups/read",
      "Microsoft.Resources/deployments/read",
    ]

    not_actions = [
      # Prevent deleting production infrastructure
      "Microsoft.Web/sites/delete",
      "Microsoft.Web/serverfarms/delete",
      "Microsoft.ContainerRegistry/registries/delete",
      "Microsoft.KeyVault/vaults/write",
      "Microsoft.KeyVault/vaults/delete",
      "Microsoft.Authorization/*/write",
      "Microsoft.Authorization/*/delete",
    ]
  }

  assignable_scopes = [data.azurerm_subscription.current.id]
}

# ─── Assign Role to Developer Group ────────────────────────────────────────────

resource "azurerm_role_assignment" "developers" {
  scope              = "/resourceGroups/${var.resource_group_name}"
  role_definition_id = azurerm_role_definition.developer.role_definition_resource_id
  principal_id       = azuread_group.developers.object_id
  description        = "Developer access for ${var.prefix}"
}

# ─── Service Principal for CI/CD pipelines ─────────────────────────────────────

resource "azuread_application" "cicd" {
  display_name = "sp-${var.prefix}-cicd"
}

resource "azuread_service_principal" "cicd" {
  client_id = azuread_application.cicd.client_id
}

resource "azuread_service_principal_password" "cicd" {
  service_principal_id = azuread_service_principal.cicd.id
  end_date_relative    = "8760h" # 1 year
}

resource "azurerm_role_assignment" "cicd_contributor" {
  scope                = "/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.cicd.object_id
}

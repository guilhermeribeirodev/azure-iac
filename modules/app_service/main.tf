locals {
  use_container = var.container_image != ""

  # Runtime stack mapping per language
  site_config_map = {
    dotnet = {
      application_stack = { dotnet_version = var.runtime_version }
    }
    node = {
      application_stack = { node_version = var.runtime_version }
    }
    python = {
      application_stack = { python_version = var.runtime_version }
    }
    java = {
      application_stack = {
        java_version            = var.runtime_version
        java_server             = "TOMCAT"
        java_server_version     = "10.0"
      }
    }
    go = {
      # Go uses custom startup command; treated as linux app
      application_stack = { go_version = var.runtime_version }
    }
    php = {
      application_stack = { php_version = var.runtime_version }
    }
  }
}

# ─── Container Registry ───────────────────────────────────────────────────────

resource "azurerm_container_registry" "main" {
  name                = "acr${replace(var.prefix, "-", "")}${var.app_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Standard"
  admin_enabled       = false  # use managed identity, not admin password

  tags = var.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = var.developer_principal_id
}

# ─── App Service Plan ─────────────────────────────────────────────────────────

resource "azurerm_service_plan" "main" {
  name                = "asp-${var.prefix}-${var.app_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = var.sku_name
  tags                = var.tags
}

# ─── Application Insights ─────────────────────────────────────────────────────

resource "azurerm_log_analytics_workspace" "main" {
  name                = "law-${var.prefix}-${var.app_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

resource "azurerm_application_insights" "main" {
  name                = "ai-${var.prefix}-${var.app_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  workspace_id        = azurerm_log_analytics_workspace.main.id
  application_type    = "web"
  tags                = var.tags
}

# ─── App Service ──────────────────────────────────────────────────────────────

resource "azurerm_linux_web_app" "main" {
  name                = "app-${var.prefix}-${var.app_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.main.id

  https_only = true

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on        = true
    http2_enabled    = true
    ftps_state       = "Disabled"
    health_check_path = "/health"

    dynamic "application_stack" {
      for_each = local.use_container ? [] : [local.site_config_map[var.runtime].application_stack]
      content {
        dotnet_version  = lookup(application_stack.value, "dotnet_version", null)
        node_version    = lookup(application_stack.value, "node_version", null)
        python_version  = lookup(application_stack.value, "python_version", null)
        java_version    = lookup(application_stack.value, "java_version", null)
        java_server     = lookup(application_stack.value, "java_server", null)
        java_server_version = lookup(application_stack.value, "java_server_version", null)
        php_version     = lookup(application_stack.value, "php_version", null)
        go_version      = lookup(application_stack.value, "go_version", null)

        dynamic "docker" {
          for_each = local.use_container ? [1] : []
          content {
            image_name   = var.container_image
            registry_url = "https://${azurerm_container_registry.main.login_server}"
          }
        }
      }
    }
  }

  app_settings = {
    # Feature flags
    "AZURE_APP_CONFIG_ENDPOINT"        = var.app_config_endpoint
    # Observability
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = azurerm_application_insights.main.connection_string
    "ApplicationInsightsAgent_EXTENSION_VERSION" = "~3"
    # Deployment tracking
    "DEPLOYMENT_TICKET"                = var.ticket_number
    # Runtime-specific
    "WEBSITE_RUN_FROM_PACKAGE"         = var.runtime == "dotnet" || var.runtime == "java" ? "1" : "0"
    "SCM_DO_BUILD_DURING_DEPLOYMENT"   = var.runtime == "node" || var.runtime == "python" ? "true" : "false"
  }

  tags = merge(var.tags, {
    ticket = var.ticket_number
  })
}

# ─── App Config Data Reader for App's MSI ─────────────────────────────────────

resource "azurerm_role_assignment" "app_reads_config" {
  scope                = var.app_config_id
  role_definition_name = "App Configuration Data Reader"
  principal_id         = azurerm_linux_web_app.main.identity[0].principal_id
}

# ─── Staging Slot (blue/green) ────────────────────────────────────────────────

resource "azurerm_linux_web_app_slot" "staging" {
  name           = "staging"
  app_service_id = azurerm_linux_web_app.main.id

  https_only = true

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on = false
    http2_enabled = true
    ftps_state = "Disabled"

    dynamic "application_stack" {
      for_each = local.use_container ? [] : [local.site_config_map[var.runtime].application_stack]
      content {
        dotnet_version  = lookup(application_stack.value, "dotnet_version", null)
        node_version    = lookup(application_stack.value, "node_version", null)
        python_version  = lookup(application_stack.value, "python_version", null)
        java_version    = lookup(application_stack.value, "java_version", null)
        java_server     = lookup(application_stack.value, "java_server", null)
        java_server_version = lookup(application_stack.value, "java_server_version", null)
        php_version     = lookup(application_stack.value, "php_version", null)
        go_version      = lookup(application_stack.value, "go_version", null)
      }
    }
  }

  app_settings = {
    "AZURE_APP_CONFIG_ENDPOINT"        = var.app_config_endpoint
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = azurerm_application_insights.main.connection_string
    "DEPLOYMENT_TICKET"                = var.ticket_number
    "SLOT_NAME"                        = "staging"
  }

  tags = var.tags
}

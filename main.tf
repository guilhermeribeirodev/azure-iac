locals {
  prefix = "${var.company_name}-${var.environment}"

  common_tags = {
    environment  = var.environment
    managed_by   = "terraform"
    ticket       = var.ticket_number
    app          = var.app_name
    company      = var.company_name
  }
}

# ─── Resource Groups ─────────────────────────────────────────────────────────

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.prefix}-${var.app_name}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "secondary" {
  name     = "rg-${local.prefix}-${var.app_name}-secondary"
  location = var.secondary_location
  tags     = local.common_tags
}

# ─── Modules ──────────────────────────────────────────────────────────────────

module "iam" {
  source = "./modules/iam"

  prefix                  = local.prefix
  resource_group_name     = azurerm_resource_group.main.name
  developer_group_members = var.developer_group_members
  tags                    = local.common_tags
}

module "feature_flags" {
  source = "./modules/feature_flags"

  prefix              = local.prefix
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  feature_flags       = var.feature_flags
  ticket_number       = var.ticket_number
  tags                = local.common_tags
}

module "app_service" {
  source = "./modules/app_service"

  prefix               = local.prefix
  resource_group_name  = azurerm_resource_group.main.name
  location             = var.location
  app_name             = var.app_name
  sku_name             = var.sku_name
  runtime              = var.app_runtime
  runtime_version      = var.app_runtime_version
  container_image      = var.container_image
  ticket_number        = var.ticket_number
  app_config_endpoint  = module.feature_flags.app_config_endpoint
  app_config_id        = module.feature_flags.app_config_id
  developer_principal_id = module.iam.developer_group_object_id
  tags                 = local.common_tags
}

module "app_service_secondary" {
  source = "./modules/app_service"

  prefix               = "${local.prefix}-secondary"
  resource_group_name  = azurerm_resource_group.secondary.name
  location             = var.secondary_location
  app_name             = var.app_name
  sku_name             = var.sku_name
  runtime              = var.app_runtime
  runtime_version      = var.app_runtime_version
  container_image      = var.container_image
  ticket_number        = var.ticket_number
  app_config_endpoint  = module.feature_flags.app_config_endpoint
  app_config_id        = module.feature_flags.app_config_id
  developer_principal_id = module.iam.developer_group_object_id
  tags                 = local.common_tags
}

module "traffic_routing" {
  source = "./modules/traffic_routing"

  prefix              = local.prefix
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  primary_hostname    = module.app_service.app_hostname
  secondary_hostname  = module.app_service_secondary.app_hostname
  routing_rules       = var.traffic_routing_rules
  tags                = local.common_tags
}

module "pipeline" {
  source = "./modules/pipeline"

  prefix              = local.prefix
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  app_name            = var.app_name
  environment         = var.environment
  devops_org_url      = var.devops_org_url
  devops_project_name = var.devops_project_name
  approver_emails     = var.approver_emails
  acr_login_server    = module.app_service.acr_login_server
  acr_id              = module.app_service.acr_id
  app_service_id      = module.app_service.app_service_id
  app_service_name    = module.app_service.app_service_name
  tags                = local.common_tags
}

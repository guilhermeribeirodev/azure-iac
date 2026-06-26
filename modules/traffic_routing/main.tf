# Azure Front Door (Standard) — geo-based weighted traffic routing
# Sends a configurable % of traffic per IP region to different origins.

resource "azurerm_cdn_frontdoor_profile" "main" {
  name                = "afd-${var.prefix}"
  resource_group_name = var.resource_group_name
  sku_name            = "Standard_AzureFrontDoor"
  tags                = var.tags
}

resource "azurerm_cdn_frontdoor_endpoint" "main" {
  name                     = "fde-${var.prefix}"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id
  tags                     = var.tags
}

# ─── Origin Groups — one per region with weight ───────────────────────────────

resource "azurerm_cdn_frontdoor_origin_group" "primary" {
  name                     = "og-primary"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id

  load_balancing {
    sample_size                 = 4
    successful_samples_required = 2
    additional_latency_in_milliseconds = 0
  }

  health_probe {
    path                = "/health"
    request_type        = "GET"
    protocol            = "Https"
    interval_in_seconds = 30
  }
}

resource "azurerm_cdn_frontdoor_origin" "primary" {
  name                          = "origin-primary"
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.primary.id
  enabled                       = true
  host_name                     = var.primary_hostname
  http_port                     = 80
  https_port                    = 443
  origin_host_header            = var.primary_hostname
  priority                      = 1
  weight                        = 1000  # max weight = always preferred within group
  certificate_name_check_enabled = true
}

resource "azurerm_cdn_frontdoor_origin_group" "secondary" {
  name                     = "og-secondary"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id

  load_balancing {
    sample_size                 = 4
    successful_samples_required = 2
  }

  health_probe {
    path                = "/health"
    request_type        = "GET"
    protocol            = "Https"
    interval_in_seconds = 30
  }
}

resource "azurerm_cdn_frontdoor_origin" "secondary" {
  name                          = "origin-secondary"
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.secondary.id
  enabled                       = true
  host_name                     = var.secondary_hostname
  http_port                     = 80
  https_port                    = 443
  origin_host_header            = var.secondary_hostname
  priority                      = 1
  weight                        = 1000
  certificate_name_check_enabled = true
}

# ─── Rule Set — geo-based routing ────────────────────────────────────────────

resource "azurerm_cdn_frontdoor_rule_set" "geo_routing" {
  name                     = "georouting"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id
}

# Route EU traffic to secondary origin
resource "azurerm_cdn_frontdoor_rule" "eu_to_secondary" {
  depends_on = [
    azurerm_cdn_frontdoor_origin_group.secondary,
    azurerm_cdn_frontdoor_origin.secondary
  ]

  name                      = "EUToSecondary"
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.geo_routing.id
  order                     = 1
  behavior_on_match         = "Continue"

  conditions {
    remote_address_condition {
      operator         = "GeoMatch"
      match_values     = ["DE", "FR", "GB", "NL", "ES", "IT", "PL", "SE"]
      negate_condition = false
    }
  }

  actions {
    route_configuration_override_action {
      cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.secondary.id
      forwarding_protocol           = "HttpsOnly"
      cache_behavior                = "Disabled"
    }
  }
}

# ─── Routes ──────────────────────────────────────────────────────────────────

resource "azurerm_cdn_frontdoor_route" "primary_route" {
  name                          = "route-primary"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.main.id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.primary.id
  cdn_frontdoor_origin_ids      = [azurerm_cdn_frontdoor_origin.primary.id]
  cdn_frontdoor_rule_set_ids    = [azurerm_cdn_frontdoor_rule_set.geo_routing.id]

  enabled             = true
  forwarding_protocol = "HttpsOnly"
  https_redirect_enabled = true
  patterns_to_match   = ["/*"]
  supported_protocols = ["Http", "Https"]
}

# ─── WAF Policy ──────────────────────────────────────────────────────────────

resource "azurerm_cdn_frontdoor_firewall_policy" "waf" {
  name                = "waf${replace(var.prefix, "-", "")}"
  resource_group_name = var.resource_group_name
  sku_name            = azurerm_cdn_frontdoor_profile.main.sku_name
  enabled             = true
  mode                = "Prevention"

  managed_rule {
    type    = "DefaultRuleSet"
    version = "1.0"
    action  = "Block"
  }

  tags = var.tags
}

resource "azurerm_cdn_frontdoor_security_policy" "waf" {
  name                     = "security-policy-waf"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id

  security_policies {
    firewall {
      cdn_frontdoor_firewall_policy_id = azurerm_cdn_frontdoor_firewall_policy.waf.id
      association {
        domain {
          cdn_frontdoor_domain_id = azurerm_cdn_frontdoor_endpoint.main.id
        }
        patterns_to_match = ["/*"]
      }
    }
  }
}

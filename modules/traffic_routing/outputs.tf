output "front_door_endpoint" {
  value = "https://${azurerm_cdn_frontdoor_endpoint.main.host_name}"
}
output "front_door_profile_id" {
  value = azurerm_cdn_frontdoor_profile.main.id
}

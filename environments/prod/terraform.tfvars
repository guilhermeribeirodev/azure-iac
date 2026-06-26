company_name  = "myco"
environment   = "prod"
location      = "eastus"
secondary_location = "westeurope"
app_name      = "platform"
app_runtime   = "node"
app_runtime_version = "18-lts"
sku_name      = "P2v3"  # production grade

developer_group_members = [
  "dev1@yourcompany.com",
  "dev2@yourcompany.com",
]

feature_flags = {
  "feature-new-ui"         = false  # controlled rollout in prod
  "feature-new-api-v2"     = false
  "feature-dark-mode"      = true
  "feature-beta-checkout"  = false
}

# 70% of traffic stays in US, 30% routed to EU origin
traffic_routing_rules = [
  { name = "us-origin", region_code = "US", weight = 70, origin_hostname = "" },
  { name = "eu-origin", region_code = "EU", weight = 30, origin_hostname = "" },
]

approver_emails = [
  "lead@yourcompany.com",
  "manager@yourcompany.com",
]

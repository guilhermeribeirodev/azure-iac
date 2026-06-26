company_name  = "myco"
environment   = "dev"
location      = "eastus"
app_name      = "platform"
app_runtime   = "node"
app_runtime_version = "18-lts"
sku_name      = "B2"   # cheaper for dev

developer_group_members = [
  "dev1@yourcompany.com",
  "dev2@yourcompany.com",
]

feature_flags = {
  "feature-new-ui"         = true   # enabled in dev for testing
  "feature-new-api-v2"     = true
  "feature-dark-mode"      = true
  "feature-beta-checkout"  = true
}

traffic_routing_rules = [
  { name = "us-origin", region_code = "US", weight = 100, origin_hostname = "" },
]

approver_emails = []  # no approval in dev

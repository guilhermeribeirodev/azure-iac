variable "company_name" {
  description = "Short name for the company (used in resource naming)"
  type        = string
  default     = "myco"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "location" {
  description = "Primary Azure region"
  type        = string
  default     = "eastus"
}

variable "secondary_location" {
  description = "Secondary Azure region for traffic routing"
  type        = string
  default     = "westeurope"
}

variable "ticket_number" {
  description = "Ticket/issue number driving this deployment (e.g. PROJ-1234)"
  type        = string
  default     = ""
}

# --- IAM ---
variable "developer_group_members" {
  description = "List of user principal names (emails) to add to the Developer role"
  type        = list(string)
  default     = []
}

# --- App ---
variable "app_name" {
  description = "Application name"
  type        = string
  default     = "platform"
}

variable "app_runtime" {
  description = "Runtime stack: dotnet | node | python | java | go | php"
  type        = string
  default     = "node"
  validation {
    condition     = contains(["dotnet", "node", "python", "java", "go", "php"], var.app_runtime)
    error_message = "Unsupported runtime. Choose: dotnet, node, python, java, go, php."
  }
}

variable "app_runtime_version" {
  description = "Runtime version string (e.g. '18-lts' for node, '3.11' for python)"
  type        = string
  default     = "18-lts"
}

variable "container_image" {
  description = "Full container image URI when deploying via container (optional)"
  type        = string
  default     = ""
}

variable "sku_name" {
  description = "App Service Plan SKU"
  type        = string
  default     = "P1v3"
}

# --- Traffic routing ---
variable "traffic_routing_rules" {
  description = "Weighted traffic routing rules per region"
  type = list(object({
    name            = string
    region_code     = string  # ISO country or Azure region prefix
    weight          = number  # 0-100, total across rules should equal 100
    origin_hostname = string
  }))
  default = [
    { name = "us-origin",  region_code = "US", weight = 70, origin_hostname = "" },
    { name = "eu-origin",  region_code = "EU", weight = 30, origin_hostname = "" },
  ]
}

# --- Feature flags ---
variable "feature_flags" {
  description = "Map of feature flag key => enabled (true/false)"
  type        = map(bool)
  default = {
    "feature-new-ui"         = false
    "feature-new-api-v2"     = false
    "feature-dark-mode"      = true
    "feature-beta-checkout"  = false
  }
}

# --- Pipeline ---
variable "devops_org_url" {
  description = "Azure DevOps organisation URL (https://dev.azure.com/yourorg)"
  type        = string
  default     = ""
}

variable "devops_project_name" {
  description = "Azure DevOps project name"
  type        = string
  default     = ""
}

variable "approver_emails" {
  description = "Email addresses of people allowed to approve a production deployment"
  type        = list(string)
  default     = []
}

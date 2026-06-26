variable "prefix"               { type = string }
variable "resource_group_name"  { type = string }
variable "location"             { type = string }
variable "app_name"             { type = string }
variable "environment"          { type = string }
variable "devops_org_url"       { type = string; default = "" }
variable "devops_project_name"  { type = string; default = "" }
variable "approver_emails"      { type = list(string); default = [] }
variable "acr_login_server"     { type = string }
variable "acr_id"               { type = string }
variable "app_service_id"       { type = string }
variable "app_service_name"     { type = string }
variable "tags"                 { type = map(string) }

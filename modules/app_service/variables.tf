variable "prefix"                  { type = string }
variable "resource_group_name"     { type = string }
variable "location"                { type = string }
variable "app_name"                { type = string }
variable "sku_name"                { type = string }
variable "runtime"                 { type = string }
variable "runtime_version"         { type = string }
variable "container_image"         { type = string; default = "" }
variable "ticket_number"           { type = string; default = "" }
variable "app_config_endpoint"     { type = string }
variable "app_config_id"           { type = string }
variable "developer_principal_id"  { type = string }
variable "tags"                    { type = map(string) }

variable "prefix"                   { type = string }
variable "resource_group_name"      { type = string }
variable "location"                 { type = string }
variable "feature_flags"            { type = map(bool) }
variable "ticket_number"            { type = string; default = "" }
variable "app_service_principal_id" { type = string; default = "" }
variable "tags"                     { type = map(string) }

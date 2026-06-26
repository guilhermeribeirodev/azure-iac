variable "prefix"               { type = string }
variable "resource_group_name"  { type = string }
variable "location"             { type = string }
variable "primary_hostname"     { type = string }
variable "secondary_hostname"   { type = string }
variable "routing_rules" {
  type = list(object({
    name            = string
    region_code     = string
    weight          = number
    origin_hostname = string
  }))
}
variable "tags" { type = map(string) }

variable "name_prefix" {
  type        = string
  description = "Prefix applied to network resource names"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC"
  default     = "10.20.0.0/16"
}

variable "az_count" {
  type        = number
  description = "Number of Availability Zones to span"
  default     = 3
}

variable "single_nat_gateway" {
  type        = bool
  description = "Use a single NAT Gateway (cost-saving for dev) instead of one per AZ"
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to network resources"
  default     = {}
}

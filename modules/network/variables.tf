variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR"
  type        = string
}

variable "nat_mode" {
  description = "none, single or per_az"
  type        = string
  default     = "none"
}

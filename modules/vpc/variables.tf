variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR. Subnets are carved out four bits smaller (/16 gives /20s)."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0)) && try(tonumber(split("/", var.cidr_block)[1]) <= 24, false)
    error_message = "Must be a valid IPv4 CIDR of /24 or larger."
  }
}

variable "availability_zones" {
  description = "Zones to spread subnets across. Append only: order decides each subnet's CIDR."
  type        = list(string)

  validation {
    condition = (
      length(var.availability_zones) >= 2 &&
      length(var.availability_zones) <= 8 &&
      length(distinct(var.availability_zones)) == length(var.availability_zones)
    )
    error_message = "Give 2 to 8 different availability zones."
  }
}

variable "nat_mode" {
  description = "none (free, no private egress), single (cheaper) or per_az (highly available)"
  type        = string
  default     = "none"

  validation {
    condition     = contains(["none", "single", "per_az"], var.nat_mode)
    error_message = "nat_mode must be none, single or per_az."
  }
}

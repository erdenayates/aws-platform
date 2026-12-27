variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets, in at least two zones"
  type        = list(string)
}

variable "security_group_id" {
  description = "Security group for the instance"
  type        = string
}

variable "instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "multi_az" {
  description = "Standby in a second zone. Roughly doubles the instance cost."
  type        = bool
  default     = false
}

variable "protect" {
  description = "Deletion protection and a final snapshot"
  type        = bool
  default     = true
}

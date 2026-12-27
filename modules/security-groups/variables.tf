variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "vpc_id" {
  description = "VPC the groups belong to"
  type        = string
}

variable "app_port" {
  description = "Port the application listens on"
  type        = number
  default     = 8080
}

variable "alb_port" {
  description = "Port the load balancer accepts from the internet"
  type        = number
  default     = 443
}

variable "db_port" {
  description = "Database port"
  type        = number
  default     = 5432
}

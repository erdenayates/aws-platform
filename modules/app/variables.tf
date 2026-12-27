variable "name" {
  description = "Prefix for resource names (32 characters or fewer with a suffix)"
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}

variable "app_security_group_id" {
  type = string
}

variable "db_address" {
  type = string
}

variable "db_secret_arn" {
  type = string
}

variable "image" {
  description = "Container image listening on container_port. Change it to trigger a deployment."
  type        = string
  default     = "public.ecr.aws/nginx/nginx-unprivileged:stable-alpine"
}

variable "container_port" {
  type    = number
  default = 8080
}

variable "certificate_arn" {
  description = "ACM certificate. Null serves HTTP on port 80."
  type        = string
  default     = null
}

variable "min_tasks" {
  type    = number
  default = 2
}

variable "max_tasks" {
  type    = number
  default = 4
}

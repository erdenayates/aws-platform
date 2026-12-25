variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "nat_mode" {
  description = "none, single or per_az"
  type        = string
  default     = "none"
}

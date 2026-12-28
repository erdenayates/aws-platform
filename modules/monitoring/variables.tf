variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "alb_arn_suffix" {
  type = string
}

variable "target_group_arn_suffixes" {
  type = map(string)
}

variable "cluster_name" {
  type = string
}

variable "service_name" {
  type = string
}

variable "db_identifier" {
  type = string
}

variable "alert_email" {
  description = "Where alarms are sent. Empty creates no subscription."
  type        = string
  default     = ""
}

variable "slo_availability" {
  description = "Share of requests that must not fail with a 5xx"
  type        = number
  default     = 0.995

  validation {
    condition     = var.slo_availability > 0.9 && var.slo_availability < 1
    error_message = "Use a fraction between 0.9 and 1."
  }
}

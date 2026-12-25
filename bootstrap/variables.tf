variable "region" {
  description = "AWS region for the state bucket"
  type        = string
  default     = "eu-north-1"
}

variable "github_subject_prefix" {
  description = <<-EOT
    Start of the GitHub OIDC "sub" claim, up to but excluding the first ":" after
    the repository. Repositories created after mid-2026 include numeric IDs:
    repo:OWNER@OWNER_ID/REPO@REPO_ID. Leave null to skip the GitHub resources.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.github_subject_prefix == null || can(regex("^repo:[^:*?/]+/[^:*?/]+$", var.github_subject_prefix))
    error_message = "Use repo:OWNER/REPO or repo:OWNER@ID/REPO@ID, with no wildcards."
  }
}

variable "github_environment" {
  description = "GitHub environment allowed to assume the apply role"
  type        = string
  default     = "production"
}

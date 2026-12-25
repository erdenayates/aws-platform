output "state_bucket" {
  description = "Name of the Terraform state bucket"
  value       = aws_s3_bucket.state.bucket
}

output "github_role_arns" {
  description = "Roles for GitHub Actions to assume (empty until GitHub is configured)"
  value       = { for name, role in aws_iam_role.github : name => role.arn }
}

# Runs against a mock provider: no credentials, no cost.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111122223333"
    }
  }
}

run "state_bucket_is_protected" {
  command = plan

  # Ignore any local terraform.tfvars.
  variables {
    github_subject_prefix = null
  }

  assert {
    condition     = aws_s3_bucket.state.bucket == "tfstate-111122223333-eu-north-1"
    error_message = "Unexpected bucket name."
  }

  assert {
    condition     = aws_s3_bucket_versioning.state.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning must be enabled."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.state.block_public_acls,
      aws_s3_bucket_public_access_block.state.block_public_policy,
      aws_s3_bucket_public_access_block.state.ignore_public_acls,
      aws_s3_bucket_public_access_block.state.restrict_public_buckets,
    ])
    error_message = "All public access must be blocked."
  }

  assert {
    condition     = length(aws_iam_role.github) == 0
    error_message = "No GitHub roles without a repository."
  }
}

run "github_roles_are_scoped" {
  command = plan

  variables {
    github_subject_prefix = "repo:octo@1/demo@2"
  }

  assert {
    condition     = length(aws_iam_role.github) == 2
    error_message = "Expected a plan role and an apply role."
  }
}

run "rejects_wildcard_repository" {
  command = plan

  variables {
    github_subject_prefix = "repo:octo/*"
  }

  expect_failures = [var.github_subject_prefix]
}

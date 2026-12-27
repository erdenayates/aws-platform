# Shared by every unit: where state lives and how the provider is set up.
locals {
  environment = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals.environment
  region      = "eu-north-1"
}

remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = "tfstate-${get_aws_account_id()}-${local.region}"
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.region
    encrypt      = true
    use_lockfile = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-PROVIDER
    provider "aws" {
      region = "${local.region}"

      default_tags {
        tags = {
          Project     = "aws-platform"
          ManagedBy   = "terraform"
          Environment = "${local.environment}"
        }
      }
    }
  PROVIDER
}

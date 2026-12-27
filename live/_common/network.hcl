locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}//modules/network"
}

inputs = {
  name       = "aws-platform-${local.env.environment}"
  cidr_block = local.env.cidr_block
  nat_mode   = local.env.nat_mode
}

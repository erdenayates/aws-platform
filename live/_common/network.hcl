locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "git::https://github.com/erdenayates/aws-platform.git//modules/network?ref=network-${local.env.versions["network"]}"
}

inputs = {
  name       = "aws-platform-${local.env.environment}"
  cidr_block = local.env.cidr_block
  nat_mode   = local.env.nat_mode
  flow_logs  = try(local.env.flow_logs, false)
}

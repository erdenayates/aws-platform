locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "git::https://github.com/erdenayates/aws-platform.git//modules/security-groups?ref=security-groups-${local.env.versions["security-groups"]}"
}

dependency "network" {
  config_path = "${get_original_terragrunt_dir()}/../network"

  # Lets a plan run before the network exists. Never used by apply.
  mock_outputs                            = { vpc_id = "vpc-00000000000000000" }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name     = "aws-platform-${local.env.environment}"
  vpc_id   = dependency.network.outputs.vpc_id
  alb_port = try(local.env.alb_port, 443)
}

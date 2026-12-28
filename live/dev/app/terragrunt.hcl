include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Costs money: runs only during a session.
exclude {
  if      = get_env("DEPLOY_APP", "false") != "true"
  actions = ["all"]
  no_run  = true
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "git::https://github.com/erdenayates/aws-platform.git//modules/app?ref=app-${local.env.versions["app"]}"
}

dependency "network" {
  config_path = "../network"
  mock_outputs = {
    vpc_id             = "vpc-mock"
    public_subnet_ids  = { a = "subnet-mock-a", b = "subnet-mock-b" }
    private_subnet_ids = { a = "subnet-mock-c", b = "subnet-mock-d" }
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "destroy"]
}

dependency "security_groups" {
  config_path                             = "../security-groups"
  mock_outputs                            = { alb_security_group_id = "sg-mock-alb", app_security_group_id = "sg-mock-app" }
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "destroy"]
}

dependency "database" {
  config_path = "../database"
  mock_outputs = {
    address    = "db.mock"
    secret_arn = "arn:aws:secretsmanager:eu-north-1:111122223333:secret:mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "destroy"]
}

inputs = {
  name                  = "aws-platform-dev"
  vpc_id                = dependency.network.outputs.vpc_id
  public_subnet_ids     = values(dependency.network.outputs.public_subnet_ids)
  private_subnet_ids    = values(dependency.network.outputs.private_subnet_ids)
  alb_security_group_id = dependency.security_groups.outputs.alb_security_group_id
  app_security_group_id = dependency.security_groups.outputs.app_security_group_id
  db_address            = dependency.database.outputs.address
  db_secret_arn         = dependency.database.outputs.secret_arn
}

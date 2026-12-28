include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Watches the app, so it exists only during a session.
exclude {
  if      = get_env("DEPLOY_APP", "false") != "true"
  actions = ["all"]
  no_run  = true
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "git::https://github.com/erdenayates/aws-platform.git//modules/monitoring?ref=monitoring-${local.env.versions["monitoring"]}"
}

dependency "app" {
  config_path = "../app"
  mock_outputs = {
    alb_arn_suffix            = "app/mock/0"
    target_group_arn_suffixes = { blue = "targetgroup/mock-blue/0", green = "targetgroup/mock-green/0" }
    cluster_name              = "mock"
    service_name              = "mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "destroy"]
  # The app may be deployed from an older version that lacks the new outputs.
  mock_outputs_merge_strategy_with_state = "shallow"
}

dependency "database" {
  config_path  = "../database"
  skip_outputs = true
}

inputs = {
  name                      = "aws-platform-dev"
  alb_arn_suffix            = dependency.app.outputs.alb_arn_suffix
  target_group_arn_suffixes = dependency.app.outputs.target_group_arn_suffixes
  cluster_name              = dependency.app.outputs.cluster_name
  service_name              = dependency.app.outputs.service_name
  db_identifier             = "aws-platform-dev"
  # Set ALERT_EMAIL in your shell: the repository is public.
  alert_email = get_env("ALERT_EMAIL", "")
}

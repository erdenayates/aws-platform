include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Costs money: runs only during a session.
exclude {
  if      = get_env("DEPLOY_APP", "false") != "true"
  actions = ["all"]
  no_run  = true
}

terraform {
  source = "${get_repo_root()}//modules/database"
}

dependency "network" {
  config_path                             = "../network"
  mock_outputs                            = { private_subnet_ids = { a = "subnet-mock-a", b = "subnet-mock-b" } }
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "destroy"]
}

dependency "security_groups" {
  config_path                             = "../security-groups"
  mock_outputs                            = { db_security_group_id = "sg-mock" }
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "destroy"]
  mock_outputs_merge_strategy_with_state  = "shallow"
}

inputs = {
  name              = "aws-platform-dev"
  subnet_ids        = values(dependency.network.outputs.private_subnet_ids)
  security_group_id = dependency.security_groups.outputs.db_security_group_id
  protect           = false
}

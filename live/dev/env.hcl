locals {
  environment = "dev"
  cidr_block  = "10.0.0.0/16"
  # NAT runs only during an app session (scripts/session.sh).
  nat_mode = get_env("DEPLOY_APP", "false") == "true" ? "single" : "none"
  # No domain or certificate yet, so the demo serves plain HTTP.
  alb_port = 80

  # Module release used by each unit. Bump dev first, then staging, then prod.
  versions = {
    network         = "v1.0.0"
    security-groups = "v1.0.0"
    database        = "v1.0.0"
    app             = "v1.0.0"
  }
}

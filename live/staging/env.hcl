locals {
  environment = "staging"
  cidr_block  = "10.1.0.0/16"
  nat_mode    = "none"

  # Module release used by each unit. Bump dev first, then staging, then prod.
  versions = {
    network         = "v1.0.0"
    security-groups = "v1.0.0"
  }
}

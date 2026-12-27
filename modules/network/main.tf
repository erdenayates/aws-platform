data "aws_availability_zones" "available" {
  #checkov:skip=CKV_AWS_394:Only the first two names in sorted order are used
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

module "vpc" {
  source = "../vpc"

  name               = var.name
  cidr_block         = var.cidr_block
  availability_zones = slice(sort(data.aws_availability_zones.available.names), 0, 2)
  nat_mode           = var.nat_mode
}

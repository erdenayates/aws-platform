mock_provider "aws" {}

variables {
  name               = "test"
  availability_zones = ["eu-north-1a", "eu-north-1b"]
}

run "no_nat_by_default" {
  command = plan

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_route.private_nat) == 0
    error_message = "NAT must be opt-in, because it bills by the hour."
  }

  assert {
    condition     = aws_subnet.public["eu-north-1b"].cidr_block == "10.0.16.0/20"
    error_message = "Unexpected public CIDR."
  }

  assert {
    condition     = aws_subnet.private["eu-north-1a"].cidr_block == "10.0.128.0/20"
    error_message = "Unexpected private CIDR."
  }
}

run "single_nat" {
  command = plan

  variables {
    nat_mode = "single"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_route.private_nat) == 2
    error_message = "Both zones should route through one NAT gateway."
  }
}

run "nat_per_zone" {
  command = plan

  variables {
    nat_mode = "per_az"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 2
    error_message = "Expected a NAT gateway in each zone."
  }
}

run "rejects_one_zone" {
  command = plan

  variables {
    availability_zones = ["eu-north-1a"]
  }

  expect_failures = [var.availability_zones]
}

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["eu-north-1c", "eu-north-1a", "eu-north-1b"]
    }
  }
}

run "builds_a_vpc" {
  command = plan

  variables {
    name       = "test"
    cidr_block = "10.9.0.0/16"
  }

  assert {
    condition     = data.aws_availability_zones.available.state == "available"
    error_message = "Only available zones should be used."
  }
}

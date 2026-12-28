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

run "flow_logs_are_opt_in" {
  command = plan

  variables {
    name       = "test"
    cidr_block = "10.9.0.0/16"
  }

  assert {
    condition     = length(aws_flow_log.this) == 0 && length(aws_s3_bucket.flow_logs) == 0
    error_message = "Flow logs must be off by default."
  }
}

run "flow_logs_when_enabled" {
  command = plan

  variables {
    name       = "test"
    cidr_block = "10.9.0.0/16"
    flow_logs  = true
  }

  assert {
    condition     = length(aws_flow_log.this) == 1
    error_message = "Expected a flow log."
  }
}

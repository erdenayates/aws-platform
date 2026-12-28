mock_provider "aws" {}

variables {
  name                      = "test"
  alb_arn_suffix            = "app/test/123"
  target_group_arn_suffixes = { blue = "targetgroup/b/1", green = "targetgroup/g/2" }
  cluster_name              = "test"
  service_name              = "test"
  db_identifier             = "test"
}

run "slo_alarms" {
  command = plan

  assert {
    condition     = abs(aws_cloudwatch_metric_alarm.burn["fast-long"].threshold - 0.072) < 0.000001
    error_message = "A 99.5% target should page at a 7.2% error rate."
  }

  assert {
    condition     = length(aws_cloudwatch_composite_alarm.slo) == 2
    error_message = "Expected fast and slow burn alerts."
  }

  assert {
    condition     = length(aws_sns_topic_subscription.email) == 0
    error_message = "No subscription without an address."
  }
}

locals {
  error_budget = 1 - var.slo_availability

  alb = { LoadBalancer = var.alb_arn_suffix }
  ecs = { ClusterName = var.cluster_name, ServiceName = var.service_name }
  rds = { DBInstanceIdentifier = var.db_identifier }
}

resource "aws_sns_topic" "alerts" {
  #checkov:skip=CKV_AWS_26:CloudWatch cannot publish to a topic using the AWS-managed SNS key; a customer key costs money
  name = "${var.name}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alert_email == "" ? 0 : 1

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Cause alarms: they help explain an SLO breach.
locals {
  simple_alarms = {
    latency-p95 = {
      namespace = "AWS/ApplicationELB", metric = "TargetResponseTime", dimensions = local.alb
      statistic = null, percentile = "p95", comparison = "GreaterThanThreshold", threshold = 1
    }
    ecs-cpu = {
      namespace = "AWS/ECS", metric = "CPUUtilization", dimensions = local.ecs
      statistic = "Average", percentile = null, comparison = "GreaterThanThreshold", threshold = 80
    }
    db-cpu = {
      namespace = "AWS/RDS", metric = "CPUUtilization", dimensions = local.rds
      statistic = "Average", percentile = null, comparison = "GreaterThanThreshold", threshold = 80
    }
    db-free-storage = {
      namespace = "AWS/RDS", metric = "FreeStorageSpace", dimensions = local.rds
      statistic = "Minimum", percentile = null, comparison = "LessThanThreshold", threshold = 2147483648
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "simple" {
  for_each = local.simple_alarms

  alarm_name          = "${var.name}-${each.key}"
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = each.value.statistic
  extended_statistic  = each.value.percentile
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  period              = 60
  evaluation_periods  = 5
  datapoints_to_alarm = 3
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_hosts" {
  for_each = var.target_group_arn_suffixes

  alarm_name          = "${var.name}-unhealthy-${each.key}"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  dimensions          = merge(local.alb, { TargetGroup = each.value })
  statistic           = "Maximum"
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  period              = 60
  evaluation_periods  = 3
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

# SLO burn rate: page when the error budget is being spent too fast. Each alert
# needs a long window (it matters) and a short one (it is still happening).
locals {
  burn_windows = {
    fast-long  = { period = 3600, rate = 14.4 }
    fast-short = { period = 300, rate = 14.4 }
    slow-long  = { period = 21600, rate = 6 }
    slow-short = { period = 1800, rate = 6 }
  }
}

resource "aws_cloudwatch_metric_alarm" "burn" {
  for_each = local.burn_windows

  alarm_name          = "${var.name}-burn-${each.key}"
  comparison_operator = "GreaterThanThreshold"
  threshold           = each.value.rate * local.error_budget
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"

  metric_query {
    id          = "ratio"
    expression  = "IF(requests > 0, (FILL(target5xx, 0) + FILL(elb5xx, 0)) / requests, 0)"
    label       = "Share of failed requests"
    return_data = true
  }

  dynamic "metric_query" {
    for_each = {
      requests  = "RequestCount"
      target5xx = "HTTPCode_Target_5XX_Count"
      elb5xx    = "HTTPCode_ELB_5XX_Count"
    }

    content {
      id = metric_query.key

      metric {
        namespace   = "AWS/ApplicationELB"
        metric_name = metric_query.value
        dimensions  = local.alb
        period      = each.value.period
        stat        = "Sum"
      }
    }
  }
}

resource "aws_cloudwatch_composite_alarm" "slo" {
  for_each = toset(["fast", "slow"])

  alarm_name    = "${var.name}-slo-${each.key}-burn"
  alarm_rule    = "ALARM(\"${aws_cloudwatch_metric_alarm.burn["${each.key}-long"].alarm_name}\") AND ALARM(\"${aws_cloudwatch_metric_alarm.burn["${each.key}-short"].alarm_name}\")"
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

data "aws_region" "current" {}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = var.name

  dashboard_body = jsonencode({
    widgets = [
      for index, widget in [
        { title = "Requests", stat = "Sum", metrics = [["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix]] },
        { title = "5xx errors", stat = "Sum", metrics = [
          ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.alb_arn_suffix],
          ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", "LoadBalancer", var.alb_arn_suffix],
        ] },
        { title = "Latency p95 (s)", stat = "p95", metrics = [["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.alb_arn_suffix]] },
        { title = "ECS CPU %", stat = "Average", metrics = [["AWS/ECS", "CPUUtilization", "ClusterName", var.cluster_name, "ServiceName", var.service_name]] },
        { title = "Database CPU %", stat = "Average", metrics = [["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.db_identifier]] },
        { title = "Database connections", stat = "Maximum", metrics = [["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", var.db_identifier]] },
        ] : {
        type   = "metric"
        x      = (index % 2) * 12
        y      = floor(index / 2) * 6
        width  = 12
        height = 6
        properties = {
          title   = widget.title
          region  = data.aws_region.current.region
          stat    = widget.stat
          period  = 60
          metrics = widget.metrics
        }
      }
    ]
  })
}

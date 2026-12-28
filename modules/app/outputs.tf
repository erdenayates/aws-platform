output "url" {
  value = "${var.certificate_arn == null ? "http" : "https"}://${aws_lb.this.dns_name}"
}

output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.this.name
}

output "alb_arn_suffix" {
  description = "Load balancer dimension for CloudWatch"
  value       = aws_lb.this.arn_suffix
}

output "target_group_arn_suffixes" {
  description = "Target group dimensions for CloudWatch"
  value       = { for color, group in aws_lb_target_group.this : color => group.arn_suffix }
}

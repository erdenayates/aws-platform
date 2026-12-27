output "alb_security_group_id" {
  description = "Load balancer security group"
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Application security group"
  value       = aws_security_group.app.id
}

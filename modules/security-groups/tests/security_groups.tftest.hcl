mock_provider "aws" {}

run "app_is_not_public" {
  command = plan

  variables {
    name   = "test"
    vpc_id = "vpc-123"
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.app_from_alb.cidr_ipv4 == null
    error_message = "The application must not accept traffic from an address range."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.alb_https.from_port == 443
    error_message = "The load balancer should accept HTTPS only."
  }
}

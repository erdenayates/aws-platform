mock_provider "aws" {}

variables {
  name                  = "test"
  vpc_id                = "vpc-123"
  public_subnet_ids     = ["subnet-a", "subnet-b"]
  private_subnet_ids    = ["subnet-c", "subnet-d"]
  alb_security_group_id = "sg-alb"
  app_security_group_id = "sg-app"
  db_address            = "db.example"
  db_secret_arn         = "arn:aws:secretsmanager:eu-north-1:111122223333:secret:test"
}

run "tasks_are_private_and_blue_green" {
  command = plan

  assert {
    condition     = !aws_ecs_service.this.network_configuration[0].assign_public_ip
    error_message = "Tasks must not have public IPs."
  }

  assert {
    condition     = aws_ecs_service.this.deployment_configuration[0].strategy == "BLUE_GREEN"
    error_message = "Deployments must be blue/green."
  }

  assert {
    condition     = length(aws_lb_target_group.this) == 2
    error_message = "Blue/green needs two target groups."
  }

  assert {
    condition     = aws_lb_listener.this.port == 80
    error_message = "Without a certificate the listener is HTTP."
  }
}

resource "aws_db_subnet_group" "this" {
  name       = var.name
  subnet_ids = var.subnet_ids
}

resource "aws_db_instance" "this" {
  #checkov:skip=CKV_AWS_157:Multi-AZ is a variable, off in dev to save money
  #checkov:skip=CKV_AWS_293:Deletion protection is a variable, off for disposable sessions
  #checkov:skip=CKV_AWS_118:Enhanced monitoring belongs to project 6
  #checkov:skip=CKV_AWS_353:Performance insights belongs to project 6
  #checkov:skip=CKV_AWS_161:The app uses the managed password, not IAM authentication
  #checkov:skip=CKV2_AWS_30:Query logging belongs to project 6
  identifier     = var.name
  engine         = "postgres"
  engine_version = "17"
  instance_class = var.instance_class

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "app"
  username = "app_admin"
  # RDS creates and rotates the password in Secrets Manager; it never enters state.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  auto_minor_version_upgrade      = true
  copy_tags_to_snapshot           = true
  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
  backup_retention_period         = 1

  deletion_protection       = var.protect
  skip_final_snapshot       = !var.protect
  final_snapshot_identifier = var.protect ? "${var.name}-final" : null
}

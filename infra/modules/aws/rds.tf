resource "aws_db_subnet_group" "wordpress" {
  name       = "${local.name}-db-subnet"
  subnet_ids = aws_subnet.private[*].id

  tags = merge(var.tags, { Name = "${local.name}-db-subnet-group" })
}

resource "aws_db_parameter_group" "wordpress" {
  family = "mysql8.0"
  name   = "${local.name}-params"

  parameter {
    name  = "max_connections"
    value = local.is_production ? "500" : "100"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(var.tags, { Name = "${local.name}-param-group" })
}

resource "aws_db_instance" "wordpress" {
  identifier        = "${local.name}-db"
  engine            = "mysql"
  engine_version    = "8.0"
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_user
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.wordpress.name
  parameter_group_name   = aws_db_parameter_group.wordpress.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  multi_az                  = local.is_production
  deletion_protection       = local.is_production
  skip_final_snapshot       = !local.is_production
  final_snapshot_identifier = local.is_production ? "${local.name}-db-final-snapshot" : null

  backup_retention_period = local.is_production ? 30 : 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "mon:04:00-mon:05:00"

  tags = merge(var.tags, { Name = "${local.name}-db" })
}

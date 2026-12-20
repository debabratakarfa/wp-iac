locals {
  sizing = {
    dev        = { instance_type = "t3.micro", instances = 1, db_class = "db.t3.micro", db_storage = 20 }
    staging    = { instance_type = "t3.small", instances = 1, db_class = "db.t3.small", db_storage = 50 }
    production = { instance_type = "t3.medium", instances = 2, db_class = "db.t3.medium", db_storage = 100 }
  }
  size = local.sizing[var.environment]
}

module "aws" {
  source = "../../modules/aws"

  environment          = var.environment
  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  instance_type        = local.size.instance_type
  instance_count       = local.size.instances
  db_instance_class    = local.size.db_class
  db_allocated_storage = local.size.db_storage
  db_name              = var.db_name
  db_user              = var.db_user
  db_password          = var.db_password
  wordpress_version    = var.wordpress_version
  ssh_allowed_cidrs    = var.ssh_allowed_cidrs
  certificate_arn      = var.certificate_arn
}

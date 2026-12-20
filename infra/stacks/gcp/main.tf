locals {
  sizing = {
    dev        = { machine_type = "e2-small", instances = 1, db_tier = "db-f1-micro" }
    staging    = { machine_type = "e2-medium", instances = 1, db_tier = "db-g1-small" }
    production = { machine_type = "e2-medium", instances = 2, db_tier = "db-custom-2-7680" }
  }
  size = local.sizing[var.environment]
}

module "gcp" {
  source = "../../modules/gcp"

  environment       = var.environment
  project_name      = var.project_name
  region            = var.region
  subnet_cidr       = var.subnet_cidr
  machine_type      = local.size.machine_type
  instance_count    = local.size.instances
  db_tier           = local.size.db_tier
  db_name           = var.db_name
  db_user           = var.db_user
  db_password       = var.db_password
  wordpress_version = var.wordpress_version
  ssh_source_ranges = var.ssh_source_ranges
}

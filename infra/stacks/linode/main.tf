locals {
  sizing = {
    dev        = { instance_type = "g6-standard-1", instances = 1, db_type = "g6-nanode-1", db_nodes = 1 }
    staging    = { instance_type = "g6-standard-1", instances = 1, db_type = "g6-standard-1", db_nodes = 1 }
    production = { instance_type = "g6-standard-2", instances = 2, db_type = "g6-dedicated-2", db_nodes = 3 }
  }
  size = local.sizing[var.environment]
}

module "linode" {
  source = "../../modules/linode"

  environment       = var.environment
  project_name      = var.project_name
  region            = var.region
  instance_type     = local.size.instance_type
  instance_count    = local.size.instances
  db_type           = local.size.db_type
  db_cluster_size   = local.size.db_nodes
  db_name           = var.db_name
  wordpress_version = var.wordpress_version
  authorized_keys   = var.authorized_keys
  ssh_allowed_cidrs = var.ssh_allowed_cidrs
  tags              = concat(var.tags, ["truewordpress"])
}

resource "linode_database_mysql_v2" "wordpress" {
  label        = "${local.name}-db"
  engine_id    = "mysql/8"
  region       = var.region
  type         = var.db_type
  cluster_size = var.db_cluster_size

  updates = {
    frequency   = "weekly"
    day_of_week = 1
    hour_of_day = 4
    duration    = 1
  }
}

# Only the WordPress servers may connect. This lives in its own resource
# (not allow_list above) because the servers need the database host at boot,
# and the database needs the servers' IPs: a separate resource breaks the cycle.
# The bootstrap script retries until this has been applied.
resource "linode_database_access_controls" "wordpress" {
  database_id   = linode_database_mysql_v2.wordpress.id
  database_type = "mysql"
  allow_list    = [for ip in local.public_ips : "${ip}/32"]
}

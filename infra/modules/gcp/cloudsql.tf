resource "google_sql_database_instance" "wordpress" {
  name             = "${local.name}-db"
  database_version = "MYSQL_8_0"
  region           = var.region

  settings {
    edition           = "ENTERPRISE"
    tier              = var.db_tier
    availability_type = local.is_production ? "REGIONAL" : "ZONAL"
    user_labels       = var.labels

    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.wordpress.id
      ssl_mode        = "ENCRYPTED_ONLY"
    }

    backup_configuration {
      enabled            = true
      binary_log_enabled = local.is_production
      backup_retention_settings {
        retained_backups = local.is_production ? 30 : 7
        retention_unit   = "COUNT"
      }
    }

    database_flags {
      name  = "max_connections"
      value = local.is_production ? "500" : "100"
    }
  }

  deletion_protection = local.is_production

  depends_on = [google_service_networking_connection.sql]
}

resource "google_sql_database" "wordpress" {
  name     = var.db_name
  instance = google_sql_database_instance.wordpress.name
}

resource "google_sql_user" "wordpress" {
  name     = var.db_user
  instance = google_sql_database_instance.wordpress.name
  password = var.db_password
}

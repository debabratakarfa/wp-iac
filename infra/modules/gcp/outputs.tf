output "wordpress_url" {
  description = "WordPress URL (load balancer IP)"
  value       = "http://${google_compute_global_address.wordpress.address}"
}

output "db_connection_name" {
  description = "Cloud SQL connection name"
  value       = google_sql_database_instance.wordpress.connection_name
}

output "instance_count" {
  description = "Number of WordPress instances"
  value       = google_compute_instance_group_manager.wordpress.target_size
}

output "db_availability_type" {
  description = "ZONAL or REGIONAL"
  value       = google_sql_database_instance.wordpress.settings[0].availability_type
}

output "db_backup_retention_count" {
  description = "Number of daily backups kept"
  value       = google_sql_database_instance.wordpress.settings[0].backup_configuration[0].backup_retention_settings[0].retained_backups
}

output "wordpress_url" {
  description = "WordPress URL"
  value       = module.gcp.wordpress_url
}

output "db_connection_name" {
  description = "Cloud SQL connection name"
  value       = module.gcp.db_connection_name
}

output "environment" {
  description = "Deployed environment"
  value       = var.environment
}

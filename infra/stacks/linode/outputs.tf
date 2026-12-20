output "wordpress_url" {
  description = "WordPress URL"
  value       = module.linode.wordpress_url
}

output "db_host" {
  description = "Database primary host"
  value       = module.linode.db_host
  sensitive   = true
}

output "environment" {
  description = "Deployed environment"
  value       = var.environment
}

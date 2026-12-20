output "wordpress_url" {
  description = "WordPress URL"
  value       = module.aws.wordpress_url
}

output "db_endpoint" {
  description = "RDS endpoint"
  value       = module.aws.db_endpoint
  sensitive   = true
}

output "environment" {
  description = "Deployed environment"
  value       = var.environment
}

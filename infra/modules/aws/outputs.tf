output "wordpress_url" {
  description = "WordPress URL (load balancer DNS name)"
  value       = "${var.certificate_arn == "" ? "http" : "https"}://${aws_lb.wordpress.dns_name}"
}

output "db_endpoint" {
  description = "RDS endpoint (host:port)"
  value       = aws_db_instance.wordpress.endpoint
  sensitive   = true
}

output "instance_count" {
  description = "Number of WordPress servers"
  value       = length(aws_instance.wordpress)
}

output "db_multi_az" {
  description = "Whether the database is Multi-AZ"
  value       = aws_db_instance.wordpress.multi_az
}

output "db_backup_retention_days" {
  description = "Database backup retention in days"
  value       = aws_db_instance.wordpress.backup_retention_period
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

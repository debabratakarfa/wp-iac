output "wordpress_url" {
  description = "WordPress URL (NodeBalancer, or the single server)"
  value       = var.instance_count > 1 ? "http://${linode_nodebalancer.wordpress[0].ipv4}" : "http://${local.public_ips[0]}"
}

output "db_host" {
  description = "Database primary host"
  value       = linode_database_mysql_v2.wordpress.host_primary
  sensitive   = true
}

output "instance_count" {
  description = "Number of WordPress servers"
  value       = length(linode_instance.wordpress)
}

output "db_cluster_size" {
  description = "Number of database nodes"
  value       = linode_database_mysql_v2.wordpress.cluster_size
}

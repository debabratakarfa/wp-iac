variable "environment" {
  description = "Environment name (dev, staging, production)"
  type        = string
}

variable "project_name" {
  description = "Prefix for resource labels"
  type        = string
}

variable "region" {
  description = "Linode region, for example us-east"
  type        = string
}

variable "instance_type" {
  description = "Linode plan for the WordPress servers"
  type        = string
}

variable "instance_count" {
  description = "Number of WordPress servers. More than 1 also creates a NodeBalancer."
  type        = number
}

variable "db_type" {
  description = "Linode plan for the managed MySQL database"
  type        = string
}

variable "db_cluster_size" {
  description = "Database nodes: 1, 2 or 3 (3 gives automatic failover)"
  type        = number
}

variable "db_name" {
  description = "WordPress database name (created by the bootstrap script)"
  type        = string
}

variable "wordpress_version" {
  description = "WordPress version to install, or \"latest\""
  type        = string
}

variable "authorized_keys" {
  description = "SSH public keys for root on the servers"
  type        = list(string)
  default     = []
}

variable "ssh_allowed_cidrs" {
  description = "IPv4 CIDR blocks allowed to SSH. Empty means no SSH access."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags added to resources"
  type        = list(string)
  default     = []
}

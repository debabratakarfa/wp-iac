variable "environment" {
  description = "Environment name (dev, staging, production)"
  type        = string
}

variable "project_name" {
  description = "Prefix for resource names"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC. Subnets are carved out of it as /24s."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the WordPress servers"
  type        = string
}

variable "instance_count" {
  description = "Number of WordPress servers (spread across 2 availability zones)"
  type        = number
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
}

variable "db_allocated_storage" {
  description = "RDS storage in GB"
  type        = number
}

variable "db_name" {
  description = "WordPress database name"
  type        = string
}

variable "db_user" {
  description = "RDS master username"
  type        = string
}

variable "db_password" {
  description = "RDS master password"
  type        = string
  sensitive   = true
}

variable "wordpress_version" {
  description = "WordPress version to install, or \"latest\""
  type        = string
}

variable "ssh_allowed_cidrs" {
  description = "CIDR blocks allowed to SSH to the servers. Empty means no SSH access."
  type        = list(string)
  default     = []
}

variable "certificate_arn" {
  description = "ACM certificate ARN. When set, the load balancer also listens on HTTPS (443)."
  type        = string
  default     = ""
}

variable "ami_id" {
  description = "AMI to use. Empty means the latest Canonical Ubuntu 22.04 image."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags added to every resource"
  type        = map(string)
  default     = {}
}

variable "environment" {
  description = "Environment name"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "production"], var.environment)
    error_message = "Environment must be dev, staging, or production."
  }
}

variable "project_name" {
  description = "Prefix for resource names"
  type        = string
  default     = "truewordpress"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC (a /16 is expected)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "db_name" {
  description = "WordPress database name"
  type        = string
  default     = "wordpress"
}

variable "db_user" {
  description = "Database master username"
  type        = string
  default     = "wpadmin"
}

variable "db_password" {
  description = "Database master password. Set it with the TF_VAR_db_password environment variable; never put it in a file."
  type        = string
  sensitive   = true
  validation {
    condition     = length(var.db_password) >= 12
    error_message = "db_password must be at least 12 characters."
  }
}

variable "wordpress_version" {
  description = "WordPress version to install, or \"latest\""
  type        = string
  default     = "latest"
}

variable "ssh_allowed_cidrs" {
  description = "CIDR blocks allowed to SSH to the servers. Empty means no SSH."
  type        = list(string)
  default     = []
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS on the load balancer. Empty means HTTP only."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Extra tags for every resource"
  type        = map(string)
  default     = {}
}

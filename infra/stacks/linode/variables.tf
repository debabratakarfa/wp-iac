variable "environment" {
  description = "Environment name"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "production"], var.environment)
    error_message = "Environment must be dev, staging, or production."
  }
}

variable "project_name" {
  description = "Prefix for resource labels"
  type        = string
  default     = "truewordpress"
}

variable "region" {
  description = "Linode region (must support the Metadata service)"
  type        = string
  default     = "us-east"
}

variable "db_name" {
  description = "WordPress database name"
  type        = string
  default     = "wordpress"
}

variable "wordpress_version" {
  description = "WordPress version to install, or \"latest\""
  type        = string
  default     = "latest"
}

variable "authorized_keys" {
  description = "SSH public keys for root on the servers"
  type        = list(string)
  default     = []
}

variable "ssh_allowed_cidrs" {
  description = "IPv4 CIDR blocks allowed to SSH. Empty means no SSH."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags for every resource"
  type        = list(string)
  default     = []
}

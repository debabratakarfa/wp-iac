variable "project_id" {
  description = "GCP project ID. Set it with TF_VAR_project_id or scripts/deploy.sh."
  type        = string
}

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
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "subnet_cidr" {
  description = "CIDR block for the WordPress subnet"
  type        = string
  default     = "10.1.0.0/16"
}

variable "db_name" {
  description = "WordPress database name"
  type        = string
  default     = "wordpress"
}

variable "db_user" {
  description = "Cloud SQL user for WordPress"
  type        = string
  default     = "wpadmin"
}

variable "db_password" {
  description = "Cloud SQL user password. Set it with TF_VAR_db_password; never put it in a file."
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

variable "ssh_source_ranges" {
  description = "CIDR blocks allowed to SSH. Default: Google IAP only."
  type        = list(string)
  default     = ["35.235.240.0/20"]
}

variable "labels" {
  description = "Extra labels for every resource"
  type        = map(string)
  default     = {}
}

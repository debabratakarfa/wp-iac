variable "environment" {
  description = "Environment name (dev, staging, production)"
  type        = string
}

variable "project_name" {
  description = "Prefix for resource names"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
}

variable "zone" {
  description = "Zone for the WordPress instance group. Empty means \"<region>-a\"."
  type        = string
  default     = ""
}

variable "subnet_cidr" {
  description = "CIDR block for the WordPress subnet"
  type        = string
}

variable "machine_type" {
  description = "Compute Engine machine type"
  type        = string
}

variable "instance_count" {
  description = "Number of WordPress instances"
  type        = number
}

variable "db_tier" {
  description = "Cloud SQL tier, for example db-f1-micro or db-custom-2-7680"
  type        = string
}

variable "db_name" {
  description = "WordPress database name"
  type        = string
}

variable "db_user" {
  description = "Cloud SQL user for WordPress"
  type        = string
}

variable "db_password" {
  description = "Cloud SQL user password"
  type        = string
  sensitive   = true
}

variable "wordpress_version" {
  description = "WordPress version to install, or \"latest\""
  type        = string
}

variable "ssh_source_ranges" {
  description = "CIDR blocks allowed to SSH. The default is Google's IAP range, for `gcloud compute ssh --tunnel-through-iap`."
  type        = list(string)
  default     = ["35.235.240.0/20"]
}

variable "labels" {
  description = "Labels added to resources that support them"
  type        = map(string)
  default     = {}
}

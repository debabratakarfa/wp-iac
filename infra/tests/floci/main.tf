# Deploys the AWS module against Floci, a local AWS emulator
# (https://github.com/floci-io/floci). Run it with scripts/test-floci.sh.
#
# What this proves: the module applies end to end, resources wire together,
# RDS starts a real MySQL container, and the bootstrap script installs
# WordPress in an Ubuntu container and connects to it. What it does not prove:
# real AWS networking (security groups are not enforced) or ALB traffic routing.

terraform {
  required_version = ">= 1.8"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "floci_endpoint" {
  description = "Floci URL"
  type        = string
  default     = "http://localhost:4566"
}

provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  # Every service the module calls must point at Floci
  endpoints {
    ec2   = var.floci_endpoint
    elbv2 = var.floci_endpoint
    iam   = var.floci_endpoint
    rds   = var.floci_endpoint
    sts   = var.floci_endpoint
  }
}

module "aws" {
  source = "../../modules/aws"

  environment          = "dev"
  project_name         = "twp-floci"
  vpc_cidr             = "10.0.0.0/16"
  instance_type        = "t3.micro"
  instance_count       = 1
  db_instance_class    = "db.t3.micro"
  db_allocated_storage = 20
  db_name              = "wordpress"
  db_user              = "wpadmin"
  db_password          = "local-floci-password"
  wordpress_version    = "latest"
  ami_id               = "ami-ubuntu2404-amd64" # Floci runs this as an ubuntu:24.04 container
}

output "wordpress_url" {
  value = module.aws.wordpress_url
}

output "instance_count" {
  value = module.aws.instance_count
}

output "db_endpoint" {
  value     = module.aws.db_endpoint
  sensitive = true
}

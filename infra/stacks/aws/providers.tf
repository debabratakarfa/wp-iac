provider "aws" {
  region = var.region

  default_tags {
    tags = merge(var.tags, {
      Project     = "TrueWordPress"
      Environment = var.environment
      ManagedBy   = "OpenTofu"
    })
  }
}

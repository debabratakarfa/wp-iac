terraform {
  required_version = ">= 1.8" # OpenTofu

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # State is local by default, with one workspace per environment
  # (scripts/deploy.sh runs `tofu workspace select -or-create <env>`).
  # For a team, switch to a remote backend, for example:
  #
  # backend "s3" {
  #   bucket       = "your-org-tofu-state"
  #   key          = "truewordpress/aws.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}

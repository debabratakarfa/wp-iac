terraform {
  required_version = ">= 1.8" # OpenTofu

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }

  # State is local by default, with one workspace per environment.
  # For a team, switch to a remote backend, for example:
  #
  # backend "gcs" {
  #   bucket = "your-org-tofu-state"
  #   prefix = "truewordpress/gcp"
  # }
}

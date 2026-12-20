terraform {
  required_version = ">= 1.8" # OpenTofu

  required_providers {
    linode = {
      source  = "linode/linode"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # State is local by default, with one workspace per environment.
  # Linode Object Storage is S3-compatible and can hold remote state, for example:
  #
  # backend "s3" {
  #   bucket                      = "your-org-tofu-state"
  #   key                         = "truewordpress/linode.tfstate"
  #   region                      = "us-east-1"
  #   endpoints                   = { s3 = "https://us-east-1.linodeobjects.com" }
  #   skip_credentials_validation = true
  #   skip_region_validation      = true
  #   skip_requesting_account_id  = true
  #   use_path_style              = true
  # }
}

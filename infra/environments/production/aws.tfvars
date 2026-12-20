# AWS settings for production. Sizes come from the environment name (stacks/aws/main.tf).
# The database password is NOT set here: export TF_VAR_db_password instead.
environment = "production"
region      = "us-east-1"
vpc_cidr    = "10.0.0.0/16"

# Admin networks allowed to SSH, for example ["203.0.113.10/32"]
ssh_allowed_cidrs = []

# ACM certificate ARN to turn on HTTPS
certificate_arn = ""

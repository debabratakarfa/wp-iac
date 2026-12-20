# GCP settings for production. Sizes come from the environment name (stacks/gcp/main.tf).
# project_id and the database password are NOT set here: export TF_VAR_project_id
# and TF_VAR_db_password (scripts/deploy.sh sets project_id for you).
environment = "production"
region      = "us-central1"
subnet_cidr = "10.1.0.0/16"

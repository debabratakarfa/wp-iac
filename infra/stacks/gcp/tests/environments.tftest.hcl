# Unit tests: run with `tofu test` from infra/stacks/gcp. No GCP account needed.
# Mocks invent random strings for computed values; give the ones the Google
# provider validates (resource paths) realistic defaults.
mock_provider "google" {
  mock_resource "google_compute_network" {
    defaults = { id = "projects/test-project/global/networks/test-vpc" }
  }
  mock_resource "google_compute_subnetwork" {
    defaults = { id = "projects/test-project/regions/us-central1/subnetworks/test-subnet" }
  }
}

override_data {
  target = module.gcp.data.google_compute_image.ubuntu
  values = { self_link = "projects/ubuntu-os-cloud/global/images/ubuntu-2204-test" }
}

variables {
  project_id  = "test-project"
  db_password = "a-test-password-123"
}

run "dev_is_small_and_zonal" {
  command = plan
  variables { environment = "dev" }

  assert {
    condition     = module.gcp.instance_count == 1
    error_message = "dev should run one WordPress instance"
  }
  assert {
    condition     = module.gcp.db_availability_type == "ZONAL"
    error_message = "dev Cloud SQL should be zonal"
  }
  assert {
    condition     = module.gcp.db_backup_retention_count == 7
    error_message = "dev should keep 7 backups"
  }
}

run "production_is_regional" {
  command = plan
  variables { environment = "production" }

  assert {
    condition     = module.gcp.instance_count == 2
    error_message = "production should run two WordPress instances"
  }
  assert {
    condition     = module.gcp.db_availability_type == "REGIONAL"
    error_message = "production Cloud SQL should be regional (HA)"
  }
  assert {
    condition     = module.gcp.db_backup_retention_count == 30
    error_message = "production should keep 30 backups"
  }
}

run "rejects_unknown_environment" {
  command = plan
  variables { environment = "qa" }
  expect_failures = [var.environment]
}

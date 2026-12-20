provider "google" {
  project = var.project_id
  region  = var.region

  default_labels = merge(var.labels, {
    project     = "truewordpress"
    environment = var.environment
    managed-by  = "opentofu"
  })
}

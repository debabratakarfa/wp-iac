locals {
  name          = "${var.project_name}-${var.environment}"
  is_production = var.environment == "production"
  zone          = var.zone != "" ? var.zone : "${var.region}-a"
}

resource "google_compute_network" "wordpress" {
  name                    = "${local.name}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "wordpress" {
  name                     = "${local.name}-subnet"
  ip_cidr_range            = var.subnet_cidr
  region                   = var.region
  network                  = google_compute_network.wordpress.id
  private_ip_google_access = true
}

# Instances have no public IP; Cloud NAT gives them outbound internet access
# for apt, the PHP PPA and the WordPress download.
resource "google_compute_router" "wordpress" {
  name    = "${local.name}-router"
  region  = var.region
  network = google_compute_network.wordpress.id
}

resource "google_compute_router_nat" "wordpress" {
  name                               = "${local.name}-nat"
  router                             = google_compute_router.wordpress.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}

# Private services access, so Cloud SQL gets a private IP inside this VPC.
# Needs the Service Networking API (servicenetworking.googleapis.com).
resource "google_compute_global_address" "sql_peering" {
  name          = "${local.name}-sql-peering"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.wordpress.id
}

resource "google_service_networking_connection" "sql" {
  network                 = google_compute_network.wordpress.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.sql_peering.name]
}

# HTTP from the internet and from Google's load balancer health checkers
resource "google_compute_firewall" "http" {
  name    = "${local.name}-allow-http"
  network = google_compute_network.wordpress.name

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["wordpress"]
}

resource "google_compute_firewall" "ssh" {
  count   = length(var.ssh_source_ranges) > 0 ? 1 : 0
  name    = "${local.name}-allow-ssh"
  network = google_compute_network.wordpress.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.ssh_source_ranges
  target_tags   = ["wordpress"]
}

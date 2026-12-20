data "google_compute_image" "ubuntu" {
  family  = "ubuntu-2204-lts"
  project = "ubuntu-os-cloud"
}

resource "google_compute_instance_template" "wordpress" {
  name_prefix  = "${local.name}-"
  description  = "WordPress instance template"
  machine_type = var.machine_type
  labels       = var.labels

  disk {
    source_image = data.google_compute_image.ubuntu.self_link
    disk_size_gb = 20
  }

  network_interface {
    subnetwork = google_compute_subnetwork.wordpress.id
  }

  service_account {
    scopes = ["logging-write", "monitoring-write"]
  }

  shielded_instance_config {
    enable_secure_boot = true
  }

  metadata = {
    block-project-ssh-keys = "true"
  }

  metadata_startup_script = templatefile("${path.module}/../shared/wordpress-init.sh.tftpl", {
    db_host           = google_sql_database_instance.wordpress.private_ip_address
    db_port           = 3306
    db_name           = var.db_name
    db_user           = var.db_user
    db_password       = var.db_password
    db_ssl            = true
    wordpress_version = var.wordpress_version
  })

  tags = ["wordpress", var.environment]

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [google_compute_router_nat.wordpress, google_sql_user.wordpress]
}

resource "google_compute_health_check" "wordpress" {
  name = "${local.name}-hc"

  http_health_check {
    port         = 80
    request_path = "/"
  }
}

resource "google_compute_instance_group_manager" "wordpress" {
  name               = "${local.name}-igm"
  base_instance_name = "${local.name}-wordpress"
  zone               = local.zone
  target_size        = var.instance_count

  version {
    instance_template = google_compute_instance_template.wordpress.id
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.wordpress.id
    initial_delay_sec = 600 # first boot installs packages and WordPress
  }
}

resource "google_compute_backend_service" "wordpress" {
  name                  = "${local.name}-backend"
  protocol              = "HTTP"
  port_name             = "http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  health_checks         = [google_compute_health_check.wordpress.id]

  backend {
    group           = google_compute_instance_group_manager.wordpress.instance_group
    balancing_mode  = "UTILIZATION"
    capacity_scaler = 1.0
  }
}

resource "google_compute_url_map" "wordpress" {
  name            = "${local.name}-url-map"
  default_service = google_compute_backend_service.wordpress.id
}

resource "google_compute_target_http_proxy" "wordpress" {
  name    = "${local.name}-http-proxy"
  url_map = google_compute_url_map.wordpress.id
}

# Global load balancer, so it needs a global (not regional) address
resource "google_compute_global_address" "wordpress" {
  name = "${local.name}-ip"
}

resource "google_compute_global_forwarding_rule" "wordpress" {
  name                  = "${local.name}-fwd-rule"
  ip_address            = google_compute_global_address.wordpress.id
  target                = google_compute_target_http_proxy.wordpress.id
  port_range            = "80"
  load_balancing_scheme = "EXTERNAL_MANAGED"
}

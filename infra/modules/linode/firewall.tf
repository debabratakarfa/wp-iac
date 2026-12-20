locals {
  name = "${var.project_name}-${var.environment}"
  tags = distinct(concat(var.tags, [var.environment, "wordpress"]))

  # Public IPv4 of each server (ipv4 also holds the 192.168.x private address)
  public_ips = [
    for i in linode_instance.wordpress :
    one([for ip in i.ipv4 : ip if !startswith(ip, "192.168.")])
  ]
}

resource "linode_firewall" "wordpress" {
  label           = "${local.name}-fw"
  inbound_policy  = "DROP"
  outbound_policy = "ACCEPT"
  tags            = local.tags

  inbound {
    label    = "allow-http"
    action   = "ACCEPT"
    protocol = "TCP"
    ports    = "80"
    ipv4     = ["0.0.0.0/0"]
    ipv6     = ["::/0"]
  }

  inbound {
    label    = "allow-https"
    action   = "ACCEPT"
    protocol = "TCP"
    ports    = "443"
    ipv4     = ["0.0.0.0/0"]
    ipv6     = ["::/0"]
  }

  dynamic "inbound" {
    for_each = length(var.ssh_allowed_cidrs) > 0 ? [1] : []
    content {
      label    = "allow-ssh"
      action   = "ACCEPT"
      protocol = "TCP"
      ports    = "22"
      ipv4     = var.ssh_allowed_cidrs
    }
  }
}

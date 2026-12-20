resource "random_password" "root" {
  length  = 32
  special = true
}

resource "linode_instance" "wordpress" {
  count           = var.instance_count
  label           = "${local.name}-wordpress-${count.index + 1}"
  image           = "linode/ubuntu22.04"
  region          = var.region
  type            = var.instance_type
  root_pass       = random_password.root.result
  authorized_keys = var.authorized_keys
  firewall_id     = linode_firewall.wordpress.id
  private_ip      = true
  tags            = local.tags

  # Linode-generated admin credentials; managed Linode MySQL requires TLS.
  metadata {
    user_data = base64encode(templatefile("${path.module}/../shared/wordpress-init.sh.tftpl", {
      db_host           = linode_database_mysql_v2.wordpress.host_primary
      db_port           = linode_database_mysql_v2.wordpress.port
      db_name           = var.db_name
      db_user           = linode_database_mysql_v2.wordpress.root_username
      db_password       = linode_database_mysql_v2.wordpress.root_password
      db_ssl            = true
      wordpress_version = var.wordpress_version
    }))
  }
}

# With more than one server, put a NodeBalancer in front of them
resource "linode_nodebalancer" "wordpress" {
  count  = var.instance_count > 1 ? 1 : 0
  label  = "${local.name}-nb"
  region = var.region
  tags   = local.tags
}

resource "linode_nodebalancer_config" "http" {
  count           = var.instance_count > 1 ? 1 : 0
  nodebalancer_id = linode_nodebalancer.wordpress[0].id
  port            = 80
  protocol        = "http"
  check           = "http"
  check_path      = "/"
  stickiness      = "http_cookie"
  algorithm       = "roundrobin"
}

resource "linode_nodebalancer_node" "wordpress" {
  count           = var.instance_count > 1 ? var.instance_count : 0
  nodebalancer_id = linode_nodebalancer.wordpress[0].id
  config_id       = linode_nodebalancer_config.http[0].id
  label           = "wordpress-${count.index + 1}"
  address         = "${linode_instance.wordpress[count.index].private_ip_address}:80"
  mode            = "accept"
}

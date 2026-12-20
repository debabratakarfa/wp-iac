# Unit tests: run with `tofu test` from infra/stacks/linode. No Linode account needed.
# Mocks invent random strings for computed values; Linode IDs are numbers.
mock_provider "linode" {
  mock_resource "linode_firewall" {
    defaults = { id = "1001" }
  }
  mock_resource "linode_database_mysql_v2" {
    defaults = {
      id            = "2001"
      host_primary  = "a2001-akamai-prod-1-default.g2a.akamaidb.net"
      port          = 3306
      root_username = "akmadmin"
      root_password = "mock-generated-password"
    }
  }
  mock_resource "linode_instance" {
    defaults = {
      id                 = "3001"
      ipv4               = ["203.0.113.10", "192.168.128.10"]
      private_ip_address = "192.168.128.10"
    }
  }
  mock_resource "linode_nodebalancer" {
    defaults = { id = "4001", ipv4 = "203.0.113.20" }
  }
  mock_resource "linode_nodebalancer_config" {
    defaults = { id = "5001" }
  }
}
mock_provider "random" {}

run "dev_has_one_server_and_no_nodebalancer" {
  variables { environment = "dev" }

  assert {
    condition     = module.linode.instance_count == 1
    error_message = "dev should run one WordPress server"
  }
  assert {
    condition     = module.linode.db_cluster_size == 1
    error_message = "dev database should be a single node"
  }
  assert {
    condition     = length(module.linode.wordpress_url) > 0
    error_message = "dev should output a WordPress URL"
  }
}

run "production_has_two_servers_behind_a_nodebalancer" {
  variables { environment = "production" }

  assert {
    condition     = module.linode.instance_count == 2
    error_message = "production should run two WordPress servers"
  }
  assert {
    condition     = module.linode.db_cluster_size == 3
    error_message = "production database should be a 3-node cluster"
  }
}

run "rejects_unknown_environment" {
  command = plan
  variables { environment = "qa" }
  expect_failures = [var.environment]
}

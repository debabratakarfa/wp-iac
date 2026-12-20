# Unit tests: run with `tofu test` from infra/stacks/aws. No AWS account needed.
# Mocks invent random strings for computed values; give the ones the AWS
# provider validates (ARNs) realistic defaults.
mock_provider "aws" {
  mock_resource "aws_lb" {
    defaults = {
      arn      = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/test/0123456789abcdef"
      dns_name = "test-alb-123456.us-east-1.elb.amazonaws.com"
    }
  }
  mock_resource "aws_lb_target_group" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/test/0123456789abcdef"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/test" }
  }
  mock_resource "aws_iam_instance_profile" {
    defaults = { arn = "arn:aws:iam::123456789012:instance-profile/test" }
  }
}

override_data {
  target = module.aws.data.aws_availability_zones.available
  values = { names = ["us-east-1a", "us-east-1b"] }
}

override_data {
  target = module.aws.data.aws_ami.ubuntu
  values = { id = "ami-0123456789abcdef0" }
}

variables {
  db_password = "a-test-password-123"
}

run "dev_is_small_and_disposable" {
  command = plan
  variables { environment = "dev" }

  assert {
    condition     = module.aws.instance_count == 1
    error_message = "dev should run one WordPress server"
  }
  assert {
    condition     = module.aws.db_multi_az == false
    error_message = "dev database should not be Multi-AZ"
  }
  assert {
    condition     = module.aws.db_backup_retention_days == 7
    error_message = "dev should keep 7 days of backups"
  }
}

run "production_is_highly_available" {
  command = plan
  variables { environment = "production" }

  assert {
    condition     = module.aws.instance_count == 2
    error_message = "production should run two WordPress servers"
  }
  assert {
    condition     = module.aws.db_multi_az == true
    error_message = "production database should be Multi-AZ"
  }
  assert {
    condition     = module.aws.db_backup_retention_days == 30
    error_message = "production should keep 30 days of backups"
  }
}

run "https_url_when_certificate_is_set" {
  variables {
    environment     = "staging"
    certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/test"
  }

  assert {
    condition     = startswith(output.wordpress_url, "https://")
    error_message = "with a certificate, the URL should be https"
  }
}

run "rejects_unknown_environment" {
  command = plan
  variables { environment = "qa" }
  expect_failures = [var.environment]
}

run "rejects_short_password" {
  command = plan
  variables {
    environment = "dev"
    db_password = "short"
  }
  expect_failures = [var.db_password]
}

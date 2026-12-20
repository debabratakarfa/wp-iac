data "aws_ami" "ubuntu" {
  count       = var.ami_id == "" ? 1 : 0
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "wordpress" {
  count                  = var.instance_count
  ami                    = var.ami_id != "" ? var.ami_id : data.aws_ami.ubuntu[0].id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[count.index % 2].id
  vpc_security_group_ids = [aws_security_group.wordpress.id]
  iam_instance_profile   = aws_iam_instance_profile.wordpress.name

  metadata_options {
    http_tokens = "required" # IMDSv2 only
  }

  root_block_device {
    encrypted = true
  }

  user_data_base64 = base64encode(templatefile("${path.module}/../shared/wordpress-init.sh.tftpl", {
    db_host           = aws_db_instance.wordpress.address
    db_port           = aws_db_instance.wordpress.port
    db_name           = var.db_name
    db_user           = var.db_user
    db_password       = var.db_password
    db_ssl            = false
    wordpress_version = var.wordpress_version
  }))

  tags = merge(var.tags, { Name = "${local.name}-wordpress-${count.index + 1}" })
}

resource "aws_iam_role" "wordpress" {
  name = "${local.name}-wordpress-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = var.tags
}

# CloudWatch metrics and logs only. The original policy also allowed
# s3:GetObject/PutObject on every bucket in the account; add a policy scoped to a
# specific bucket if WordPress needs S3 (for example for media offload).
resource "aws_iam_role_policy" "wordpress" {
  name = "${local.name}-wordpress-policy"
  role = aws_iam_role.wordpress.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "cloudwatch:PutMetricData",
        "logs:PutLogEvents",
        "logs:CreateLogGroup",
        "logs:CreateLogStream"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iam_instance_profile" "wordpress" {
  name = "${local.name}-wordpress-profile"
  role = aws_iam_role.wordpress.name
}

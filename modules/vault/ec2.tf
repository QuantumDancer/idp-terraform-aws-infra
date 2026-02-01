data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "architecture"
    values = ["arm64"]
  }
  filter {
    name   = "name"
    values = ["al2023-ami-2023*"]
  }
}

locals {
  vault_nodes = {
    1 = {
      subnet_index = 0
      private_ip   = cidrhost(var.private_subnet_cidrs[0], 10)
    }
    2 = {
      subnet_index = 1
      private_ip   = cidrhost(var.private_subnet_cidrs[1], 10)
    }
    3 = {
      subnet_index = 2
      private_ip   = cidrhost(var.private_subnet_cidrs[2], 10)
    }
  }
  leader_ip = local.vault_nodes[1].private_ip
}

resource "aws_security_group" "ec2" {
  name        = "vault-ec2"
  description = "Security group for HashiCorp Vault cluster"
  vpc_id      = var.vpc_id
}

# Allow internet access for installation, updates, and TLS certificates via certbot
# trivy:ignore:AVD-AWS-0104 (CRITICAL): Security group rule allows unrestricted egress to any IP address.
resource "aws_vpc_security_group_egress_rule" "ec2_internet_access" {
  description       = "Allow outbound access"
  security_group_id = aws_security_group.ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Allow ALB to reach Vault API port for health checks and traffic forwarding
resource "aws_vpc_security_group_ingress_rule" "ec2_from_lb" {
  description                  = "Allow traffic from ALB to Vault API"
  security_group_id            = aws_security_group.ec2.id
  referenced_security_group_id = aws_security_group.lb.id
  ip_protocol                  = "tcp"
  from_port                    = 8200
  to_port                      = 8200
}

# Allow Vault nodes to communicate with each other for Raft cluster
resource "aws_vpc_security_group_ingress_rule" "ec2_raft_cluster" {
  description                  = "Allow Raft cluster communication between Vault nodes"
  security_group_id            = aws_security_group.ec2.id
  referenced_security_group_id = aws_security_group.ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 8201
  to_port                      = 8201
}

# Allow Vault nodes to reach each other's API for raft join
resource "aws_vpc_security_group_ingress_rule" "ec2_api_cluster" {
  description                  = "Allow API communication between Vault nodes for raft join"
  security_group_id            = aws_security_group.ec2.id
  referenced_security_group_id = aws_security_group.ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 8200
  to_port                      = 8200
}

resource "aws_iam_role" "this" {
  name_prefix = "vault-cluster-"
  description = "IAM role for HashiCorp Vault EC2 instances"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EC2AssumeRole"
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "vault_ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  name_prefix = "vault-cluster-"
  role        = aws_iam_role.this.name
}

# Simple approach: I need to communicate between the vault nodes via their FQDN because the TLS certificates can't have private IPs in the SAN list.
# The more AWS native approach would be a Route 53 private hosted zone attached to the VPC, but this would be more complex.
resource "cloudflare_dns_record" "vault_nodes" {
  for_each = local.vault_nodes

  zone_id = var.cloudflare_zone_id
  name    = "vault-${each.key}.${var.domain_name}"
  type    = "A"
  content = each.value.private_ip
  ttl     = 300
  proxied = false
}

resource "aws_instance" "this" {
  for_each = local.vault_nodes

  ami                    = data.aws_ami.al2023.id
  instance_type          = "t4g.micro"
  subnet_id              = var.private_subnet_ids[each.value.subnet_index]
  private_ip             = each.value.private_ip
  vpc_security_group_ids = [aws_security_group.ec2.id]
  iam_instance_profile   = aws_iam_instance_profile.this.name

  # Ensure block devices are encrypted
  # https://avd.aquasec.com/misconfig/aws/ec2/avd-aws-0131/#Terraform

  root_block_device {
    encrypted = true
  }

  # Enforce IMDS v2
  # https://avd.aquasec.com/misconfig/aws/ec2/avd-aws-0028/
  metadata_options {
    http_tokens = "required"
  }

  user_data = templatefile("${path.module}/vault_init.sh.tftpl", {
    vault_id                    = each.key
    kms_key_id                  = aws_kms_key.this.id
    lb_dns_name                 = cloudflare_dns_record.this.name
    leader_ip                   = local.leader_ip
    domain_name                 = var.domain_name
    cloudflare_secret_arn       = aws_secretsmanager_secret.cloudflare_token.arn
    certbot_letsencrypt_email   = var.certbot_letsencrypt_email
    vault_root_token_secret_arn = aws_secretsmanager_secret.vault_root_token.arn
    account_id                  = var.account_id
  })

  tags = {
    Name = "vault-${each.key}"
  }
}

# Vault data is kept on a separate EBS volume not tied to the lifecycle of the EC2 instances.
# This allows for replacement of the EC2 instance without losing data
# trivy:ignore:AVD-AWS-0027 (LOW): EBS volume does not use a customer-managed KMS key.
resource "aws_ebs_volume" "vault_data" {
  for_each = local.vault_nodes

  availability_zone = var.azs[each.value.subnet_index]
  type              = "gp3"
  size              = 5 # GB

  encrypted = true

  tags = {
    Name = "vault-data-${each.key}"
  }
}

resource "aws_volume_attachment" "vault_data" {
  for_each = local.vault_nodes

  # https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/device_naming.html
  # This will appear as nvme1n1 inside the EC2 instance
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.vault_data[each.key].id
  instance_id = aws_instance.this[each.key].id
}

output "ec2_security_group_id" {
  description = "Security group ID of the Vault EC2 instances"
  value       = aws_security_group.ec2.id
}

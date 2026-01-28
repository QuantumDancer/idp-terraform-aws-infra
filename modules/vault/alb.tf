resource "cloudflare_dns_record" "this" {
  zone_id = var.cloudflare_zone_id
  name    = "vault.${var.domain_name}"
  content = aws_lb.this.dns_name
  type    = "CNAME"
  ttl     = 60
  proxied = false
}

# trivy:ignore:AVD-AWS-0053 (HIGH): Load balancer is exposed publicly.
resource "aws_lb" "this" {
  name                       = "vault"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.lb.id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true

  access_logs {
    bucket  = aws_s3_bucket.lb_logs.id
    prefix  = "vault-lb-access"
    enabled = true
  }
  connection_logs {
    bucket  = aws_s3_bucket.lb_logs.id
    prefix  = "vault-lb-connection"
    enabled = true
  }

  # Ensure bucket policy is in place before ALB tries to write logs
  depends_on = [aws_s3_bucket_policy.lb_logs]
}

resource "aws_lb_listener" "this" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = aws_acm_certificate_validation.lb.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}

resource "aws_lb_target_group" "this" {
  name             = "vault"
  port             = 8200
  protocol         = "HTTPS"
  protocol_version = "HTTP2"
  vpc_id           = var.vpc_id

  # https://developer.hashicorp.com/vault/api-docs/system/health
  health_check {
    enabled             = true
    path                = "/v1/sys/health?standbycode=200&perfstandbycode=200" # converts standby (429) and perfstandby (473) to 200
    protocol            = "HTTPS"
    matcher             = "200"
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_target_group_attachment" "this" {
  for_each = {
    for k, v in aws_instance.this : k => v
  }

  target_group_arn = aws_lb_target_group.this.arn
  target_id        = each.value.id
}

# Dedicated security group to manage access for load balancer nodes
resource "aws_security_group" "lb" {
  name        = "vault-lb"
  description = "Allow access to HashiCorp Vault cluster"
  vpc_id      = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "lb_tls" {
  for_each = toset(var.lb_public_access_cidrs)

  description       = "Allow HTTPS access from allowed public IPs/CIDRs"
  security_group_id = aws_security_group.lb.id
  cidr_ipv4         = each.value
  from_port         = 443
  ip_protocol       = "tcp"
  to_port           = 443
}

# # TODO: Remove - vault is not using the LB during initial raft join
# resource "aws_vpc_security_group_ingress_rule" "lb_vault_cluster" {
#   description                  = "Allow access from HashiCorp Vault nodes"
#   security_group_id            = aws_security_group.lb.id
#   referenced_security_group_id = aws_security_group.ec2.id
#   ip_protocol                  = "tcp"
#   from_port                    = 443
#   to_port                      = 443
# }

resource "aws_vpc_security_group_egress_rule" "lb_vault_cluster" {
  description                  = "Allow access to cluster port of HashiCorp Vault nodes"
  security_group_id            = aws_security_group.lb.id
  referenced_security_group_id = aws_security_group.ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 8200
  to_port                      = 8200
}

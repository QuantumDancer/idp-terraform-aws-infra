resource "aws_acm_certificate" "lb" {
  domain_name       = "vault.${var.domain_name}"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "vault.${var.domain_name}"
  }
}

resource "cloudflare_dns_record" "cert_validation_lb" {
  for_each = {
    for dvo in aws_acm_certificate.lb.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  zone_id = var.cloudflare_zone_id
  name    = trimsuffix(each.value.name, ".")
  content = trimsuffix(each.value.record, ".")
  type    = each.value.type
  ttl     = 60
  proxied = false # Must be false for ACM validation
}

resource "aws_acm_certificate_validation" "lb" {
  certificate_arn         = aws_acm_certificate.lb.arn
  validation_record_fqdns = [for record in cloudflare_dns_record.cert_validation_lb : record.name]
}

output "certificate_arn" {
  value = aws_acm_certificate_validation.lb.certificate_arn
}

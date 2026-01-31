module "vault" {
  source = "../../../../modules/vault"

  account_id                = var.account_id
  domain_name               = local.domain_name
  cloudflare_api_token      = var.cloudflare_api_token
  cloudflare_zone_id        = var.cloudflare_zone_id
  certbot_letsencrypt_email = var.certbot_letsencrypt_email

  azs                  = local.azs
  vpc_id               = local.vpc_id
  private_subnet_ids   = local.private_subnet_ids
  private_subnet_cidrs = local.private_subnet_cidr_blocks
  public_subnet_ids    = local.public_subnet_ids

  # Kubernetes traffic to Vault is going via the NAT gateway.
  # This is not optimal and should be improved in the future,
  # so that traffic stays inside the VPC.
  lb_public_access_cidrs = concat([local.my_public_ip_cidr], [for ip in local.nat_gateway_ips : "${ip}/32"])
}

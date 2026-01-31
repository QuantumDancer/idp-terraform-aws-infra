module "vault-config" {
  source = "../../../../modules/vault-config"

  account_id                         = var.account_id
  cluster_endpoint                   = local.cluster_endpoint
  cluster_certificate_authority_data = local.cluster_certificate_authority_data

  cloudflare_api_token = var.cloudflare_api_token
}

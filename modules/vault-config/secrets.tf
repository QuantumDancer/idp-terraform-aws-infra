resource "vault_mount" "secrets" {
  path        = "secrets"
  type        = "kv"
  options     = { version = "2" }
  description = "KV Version 2 secret engine mount"
}

resource "vault_kv_secret_v2" "external_dns_cloudflare_api_token" {
  mount = vault_mount.secrets.path
  name  = "idp/platform/external-dns/cloudflare-api-token"
  data_json = jsonencode(
    {
      api-token = var.cloudflare_api_token,
    }
  )
}

resource "vault_kv_secret_v2" "cert_manager_cloudflare_api_token" {
  mount = vault_mount.secrets.path
  name  = "idp/platform/cert-manager/cloudflare-api-token"
  data_json = jsonencode(
    {
      api-token = var.cloudflare_api_token,
    }
  )
}

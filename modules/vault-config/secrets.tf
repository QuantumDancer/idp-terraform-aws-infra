resource "vault_mount" "secrets" {
  path        = "secrets"
  type        = "kv"
  options     = { version = "2" }
  description = "KV Version 2 secret engine mount"
}

# Each consumer gets its own Vault secret path for the Cloudflare token.
# This allows per-consumer access policies and independent rotation in the future,
# even though the underlying token value is currently shared.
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

resource "vault_kv_secret_v2" "grafana_admin_user" {
  mount = vault_mount.secrets.path
  name  = "idp/platform/observability/grafana"
  data_json = jsonencode(
    {
      admin-user     = var.grafana_admin_user,
      admin-password = var.grafana_admin_password,
    }
  )
}

resource "vault_kv_secret_v2" "grafana_database" {
  mount = vault_mount.secrets.path
  name  = "idp/platform/observability/grafana-database"
  data_json = jsonencode(
    {
      username = var.grafana_database_username,
      password = var.grafana_database_password,
    }
  )
}

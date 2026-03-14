# https://external-secrets.io/latest/provider/hashicorp-vault/#authentication
# https://developer.hashicorp.com/vault/docs/auth/kubernetes#configuring-kubernetes

locals {
  external_secrets_namespace = "external-secrets-operator"
}

resource "vault_auth_backend" "kubernetes" {
  type = "kubernetes"
}

resource "vault_policy" "external_secrets_operator" {
  name = "external-secrets-operator"

  # KV v2 stores data and metadata at separate paths;
  # ESO needs metadata list access to discover available secret keys
  policy = <<EOT
path "secrets/data/idp/*" {
  capabilities = ["read", "list"]
}

path "secrets/metadata/idp/*" {
  capabilities = ["list"]
}
EOT
}

# Create namespace before ESO is deployed so Terraform can provision
# the Vault auth resources (SA, secret, RBAC) into it.
# ArgoCD later adopts this namespace when deploying the ESO Helm chart.
resource "kubernetes_namespace_v1" "external_secrets" {
  metadata {
    name = local.external_secrets_namespace
  }
}

# Dedicated service account for Vault token review
resource "kubernetes_service_account_v1" "vault_auth" {
  metadata {
    name      = "vault-auth"
    namespace = kubernetes_namespace_v1.external_secrets.metadata[0].name
  }
}

# Vault's Kubernetes auth backend requires a stable JWT for TokenReview API calls.
# A service-account-token Secret provides a non-expiring token, unlike projected
# tokens which rotate and would break Vault auth when they expire.
resource "kubernetes_secret_v1" "vault_auth_token" {
  metadata {
    name      = "vault-auth-token"
    namespace = kubernetes_namespace_v1.external_secrets.metadata[0].name
    annotations = {
      "kubernetes.io/service-account.name" = kubernetes_service_account_v1.vault_auth.metadata[0].name
    }
  }
  type = "kubernetes.io/service-account-token"
}

# Grant token review permissions to vault-auth SA
resource "kubernetes_cluster_role_binding_v1" "vault_auth" {
  metadata { name = "vault-auth-delegator" }
  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "system:auth-delegator"
  }
  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.vault_auth.metadata[0].name
    namespace = kubernetes_namespace_v1.external_secrets.metadata[0].name
  }
}

resource "vault_kubernetes_auth_backend_config" "this" {
  backend            = vault_auth_backend.kubernetes.path
  kubernetes_host    = var.cluster_endpoint
  kubernetes_ca_cert = base64decode(var.cluster_certificate_authority_data)
  token_reviewer_jwt = kubernetes_secret_v1.vault_auth_token.data["token"]
  # EKS uses a cluster-specific OIDC issuer URL that differs from the default
  # "kubernetes/serviceaccount" issuer, causing Vault's issuer validation to
  # reject otherwise valid tokens. Disabling is the recommended approach for EKS.
  # https://developer.hashicorp.com/vault/docs/auth/kubernetes#discovering-the-service-account-issuer
  disable_iss_validation = true
}

# Role for ESO - bound to 'external-secrets' SA (created by ESO Helm chart)
resource "vault_kubernetes_auth_backend_role" "external_secrets" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "external-secrets-operator"
  bound_service_account_names      = ["external-secrets"]
  bound_service_account_namespaces = [local.external_secrets_namespace]
  # Must match the audience configured in ESO's ClusterSecretStore resource
  audience       = "vault"
  token_policies = [vault_policy.external_secrets_operator.name]
  token_ttl      = 3600  # 1h — matches ESO's default refresh interval
  token_max_ttl  = 86400 # 24h
}

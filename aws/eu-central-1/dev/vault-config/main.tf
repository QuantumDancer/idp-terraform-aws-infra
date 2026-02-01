module "vault-config" {
  source = "../../../../modules/vault-config"

  account_id                         = var.account_id
  cluster_endpoint                   = local.cluster_endpoint
  cluster_certificate_authority_data = local.cluster_certificate_authority_data

  cloudflare_api_token      = var.cloudflare_api_token
  grafana_admin_password    = var.grafana_admin_password
  grafana_database_password = var.grafana_database_password
}

# Allow Vault EC2 instances to reach the EKS private API endpoint.
# Required for Vault's Kubernetes auth backend to perform TokenReview calls.
resource "aws_vpc_security_group_ingress_rule" "eks_from_vault" {
  description                  = "Allow Vault to reach EKS API for TokenReview"
  security_group_id            = local.cluster_primary_security_group_id
  referenced_security_group_id = local.vault_ec2_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

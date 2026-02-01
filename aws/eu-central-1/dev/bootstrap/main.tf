module "bootstrap" {
  source = "../../../../modules/bootstrap"

  account_id         = var.account_id
  cluster_name       = local.cluster_name
  argocd_url         = "argocd.${local.domain_name}"
  argocd_sso_url     = var.argocd_sso_url
  argocd_sso_ca_cert = var.argocd_sso_ca_cert

  root_app_target_revision = "development"
  environment              = "development"
}

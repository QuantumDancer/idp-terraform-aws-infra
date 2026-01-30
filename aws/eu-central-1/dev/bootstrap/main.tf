module "bootstrap" {
  source = "../../../../modules/bootstrap"

  account_id   = var.account_id
  cluster_name = local.cluster_name
  argocd_url   = "argocd.${local.domain_name}"
}

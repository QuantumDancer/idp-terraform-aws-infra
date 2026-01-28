module "bootstrap" {
  source = "../../../../modules/bootstrap"

  account_id   = var.account_id
  cluster_name = local.cluster_name
}

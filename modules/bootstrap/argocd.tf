resource "helm_release" "argocd" {
  upgrade_install  = true
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "9.3.7" # renovate: github-releases=argoproj/argo-cd
  namespace        = local.namespace
  create_namespace = true

  values = [
    templatefile("${path.module}/argocd-values.yaml.tftpl", {
      argocd_url         = var.argocd_url
      argocd_sso_url     = var.argocd_sso_url
      argocd_sso_ca_cert = var.argocd_sso_ca_cert
    })
  ]

  depends_on = [
    time_sleep.argocd_wait_after_delete
  ]
}

# Give ArgoCD some time to clean up after itself before the Karpenter NodePool and StorageClass are deleted.
resource "time_sleep" "argocd_wait_after_delete" {
  destroy_duration = "1m"

  depends_on = [
    kubernetes_manifest.karpenter_node_pool,
    kubernetes_storage_class_v1.gp3
  ]
}

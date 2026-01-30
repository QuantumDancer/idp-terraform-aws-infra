locals {
  namespace = "argocd"
}

resource "helm_release" "argocd" {
  upgrade_install  = true
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "9.2.2" # renovate: github-releases=argoproj/argo-cd
  namespace        = local.namespace
  create_namespace = true

  values = [
    templatefile("${path.module}/argocd-values.yaml.tftpl", {
      argocd_url = var.argocd_url
    })
  ]

  depends_on = [
    kubernetes_manifest.karpenter_node_pool
  ]
}

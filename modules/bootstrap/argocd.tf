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

  # On destroy, Terraform deletes ArgoCD first, then the time_sleep delay keeps
  # dependent infrastructure alive while ArgoCD-managed apps clean up.
  depends_on = [
    time_sleep.argocd_wait_after_delete
  ]
}

# All resources listed here are kept alive until after ArgoCD is fully removed,
# preventing Terraform from tearing down infrastructure that ArgoCD-managed apps
# still need during the root-app cleanup window.
resource "time_sleep" "argocd_wait_after_delete" {
  destroy_duration = "1m"

  depends_on = [
    kubernetes_manifest.karpenter_node_pool,
    kubernetes_storage_class_v1.gp3,
    helm_release.metrics_server,
    kubernetes_manifest.gateway_external,
    kubernetes_manifest.gatewayclass_eg,
    kubernetes_namespace_v1.gateway,
    aws_s3_bucket.loki_chunks,
    aws_s3_bucket.loki_ruler,
    aws_eks_pod_identity_association.loki,
  ]
}

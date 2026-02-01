resource "helm_release" "root_app" {
  upgrade_install = true
  name            = "platform-root-app"
  repository      = "https://argoproj.github.io/argo-helm"
  chart           = "argocd-apps"
  namespace       = local.namespace

  values = [
    templatefile("${path.module}/root-app-values.yaml.tftpl", {
      repo_url                   = var.root_app_repo_url
      target_revision            = var.root_app_target_revision
      path                       = var.root_app_path
      environment                = var.environment
      namespace                  = local.namespace
      aws_region                 = data.aws_region.current.region
      loki_s3_bucket_name_chunks = aws_s3_bucket.loki_chunks.id
      loki_s3_bucket_name_ruler  = aws_s3_bucket.loki_ruler.id
    })
  ]

  # Required for proper cleanup order
  depends_on = [
    time_sleep.root_app_wait_after_delete
  ]
}

# Give apps some time to clean up after themselves before ArgoCD is deleted.
resource "time_sleep" "root_app_wait_after_delete" {
  destroy_duration = "5m"

  depends_on = [
    helm_release.argocd,
    aws_s3_bucket.loki_chunks,
    aws_s3_bucket.loki_ruler,
    aws_eks_pod_identity_association.loki
  ]
}

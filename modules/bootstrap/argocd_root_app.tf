resource "kubernetes_manifest" "root_app" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "platform-root-app"
      namespace = local.namespace
    }
    spec = {
      project = "default"

      source = {
        repoURL        = var.root_app_repo_url
        targetRevision = var.root_app_target_revision
        path           = var.root_app_path
        helm = {
          releaseName = "platform-apps"
          parameters = [
            {
              name  = "environment"
              value = var.environment
            },
          ]
        }
      }

      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = local.namespace
      }

      syncPolicy = {
        automated = {
          prune    = true
          selfHeal = true
        }
        syncOptions = ["CreateNamespace=true"]
        retry = {
          limit = 5
          backoff = {
            duration    = "5s"
            factor      = 2
            maxDuration = "3m"
          }
        }
      }
    }
  }

  depends_on = [
    helm_release.argocd,
  ]

}

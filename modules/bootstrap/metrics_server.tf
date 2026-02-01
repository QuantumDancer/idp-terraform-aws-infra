resource "helm_release" "metrics_server" {
  upgrade_install = true
  name            = "metrics-server"
  repository      = "https://kubernetes-sigs.github.io/metrics-server/"
  chart           = "metrics-server"
  version         = "3.12.2" # renovate: github-releases=kubernetes-sigs/metrics-server
  namespace       = "kube-system"

  depends_on = [
    kubernetes_manifest.karpenter_node_pool
  ]
}

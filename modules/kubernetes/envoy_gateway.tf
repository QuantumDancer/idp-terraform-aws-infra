# https://gateway.envoyproxy.io/docs/tasks/quickstart/

resource "helm_release" "envoy_gateway" {
  name             = "eg"
  namespace        = "envoy-gateway-system"
  create_namespace = true

  repository = "oci://docker.io/envoyproxy"
  chart      = "gateway-helm"
  version    = "v1.6.3"
  wait       = false

  depends_on = [
    module.eks
  ]
}


# https://gateway.envoyproxy.io/docs/tasks/quickstart/

resource "helm_release" "envoy_gateway" {
  # "eg" is the GatewayClass name referenced by Gateway resources in modules/bootstrap/gateway.tf
  name             = "eg"
  namespace        = "envoy-gateway-system"
  create_namespace = true

  repository = "oci://docker.io/envoyproxy"
  chart      = "gateway-helm"
  version    = "v1.6.3"
  # Don't block Terraform while pods schedule; may take time on Fargate
  wait = false

  depends_on = [
    module.eks
  ]
}


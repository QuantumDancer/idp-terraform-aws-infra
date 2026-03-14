# Envoy Gateway and Gateway API CRDs are already installed in ../kubernetes/
# because here we need the Gateway CRD already present

resource "kubernetes_namespace_v1" "gateway" {
  metadata {
    name = "gateway"

    labels = {
      name = "gateway"
    }
  }
}

resource "kubernetes_manifest" "gatewayclass_eg" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "GatewayClass"

    metadata = {
      name = "eg"
    }

    spec = {
      controllerName = "gateway.envoyproxy.io/gatewayclass-controller"
    }
  }
}

resource "kubernetes_manifest" "gateway_external" {
  manifest = {
    apiVersion = "gateway.networking.k8s.io/v1"
    kind       = "Gateway"

    metadata = {
      name      = "external"
      namespace = kubernetes_namespace_v1.gateway.metadata[0].name
    }

    spec = {
      # "eg" = Envoy Gateway, the conventional GatewayClass name from the Envoy Gateway project
      gatewayClassName = "eg"

      listeners = [
        {
          name     = "http"
          port     = 80
          protocol = "HTTP"
          allowedRoutes = {
            namespaces = {
              from = "All"
            }
          }
        },
        {
          name     = "https"
          port     = 443
          protocol = "HTTPS"
          allowedRoutes = {
            namespaces = {
              from = "All"
            }
          }
          tls = {
            mode = "Terminate"
            certificateRefs = [
              {
                name = "external-tls-cert"
                kind = "Secret"
              }
            ]
          }
        }
      ]
    }
  }
}

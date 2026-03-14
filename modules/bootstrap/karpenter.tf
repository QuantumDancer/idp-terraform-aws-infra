# https://karpenter.sh/docs/concepts/nodepools/

resource "kubernetes_manifest" "karpenter_node_class" {
  manifest = {
    apiVersion = "karpenter.k8s.aws/v1"
    kind       = "EC2NodeClass"
    metadata = {
      name = "default"
    }
    spec = {
      # Bottlerocket: minimal, immutable OS purpose-built for containers; reduces attack surface and patching burden
      # https://docs.aws.amazon.com/eks/latest/userguide/eks-optimized-ami-bottlerocket.html
      # In production, this should be pinned to a specific version to avoid unplanned node replacement
      # https://karpenter.sh/docs/tasks/managing-amis/
      amiSelectorTerms = [
        {
          alias = "bottlerocket@latest"
        }
      ]
      role = var.cluster_name
      subnetSelectorTerms = [
        {
          tags = {
            "karpenter.sh/discovery" = var.cluster_name
          }
        }
      ]
      securityGroupSelectorTerms = [
        {
          tags = {
            "karpenter.sh/discovery" = var.cluster_name
          }
        }
      ]
      tags = {
        "karpenter.sh/discovery" = var.cluster_name
      }
    }
  }
}

resource "kubernetes_manifest" "karpenter_node_pool" {
  manifest = {
    apiVersion = "karpenter.sh/v1"
    kind       = "NodePool"
    metadata = {
      name = "default"
    }
    spec = {
      template = {
        spec = {
          nodeClassRef = {
            group = "karpenter.k8s.aws"
            kind  = "EC2NodeClass"
            name  = "default"
          }
          requirements = [
            {
              key      = "karpenter.k8s.aws/instance-category"
              operator = "In"
              values   = ["c", "m", "r", "t"]
            },
            {
              key      = "karpenter.k8s.aws/instance-cpu"
              operator = "In"
              values   = ["1", "2", "4", "8", "16"]
            },
            {
              key      = "karpenter.k8s.aws/instance-hypervisor"
              operator = "In"
              values   = ["nitro"]
            },
            {
              key      = "karpenter.k8s.aws/instance-generation"
              operator = "Gt"
              values   = ["2"]
            },
            {
              key      = "karpenter.sh/capacity-type"
              operator = "In"
              values   = ["spot", "on-demand"]
            },
            # ARM64 instances offer better price/performance; all workloads are multi-arch compatible
            {
              key      = "kubernetes.io/arch"
              operator = "In"
              values   = ["arm64"]
            },
            # Minimum 2GB RAM to avoid memory pressure from DaemonSets
            {
              key      = "karpenter.k8s.aws/instance-memory"
              operator = "Gt"
              values   = ["2048"]
            },

          ]
        }
      }
      limits = {
        # Cost guardrail: cap total cluster CPU to prevent runaway scaling
        cpu = "100"
      }
      disruption = {
        consolidationPolicy = "WhenEmptyOrUnderutilized"
        consolidateAfter    = "2m"
        budgets = [{
          nodes = "10%"
        }]
      }
    }
  }

  # NodePool references the EC2NodeClass; must be destroyed before it
  depends_on = [
    kubernetes_manifest.karpenter_node_class
  ]
}

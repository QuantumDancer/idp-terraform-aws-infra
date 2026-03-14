# https://github.com/aws-ia/terraform-aws-eks-blueprints/blob/main/patterns/karpenter/eks.tf

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.10.1"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  # Give the Terraform identity admin access to the cluster
  # which will allow it to deploy resources into the cluster
  enable_cluster_creator_admin_permissions = true

  # Allow public access to the EKS API, but limit access to a given set of CIDRs
  endpoint_public_access       = true
  endpoint_public_access_cidrs = var.endpoint_public_access_cidrs

  access_entries = {
    platform_engineer = {
      # TODO: Get ARN dynamically
      principal_arn = "arn:aws:iam::${var.account_id}:role/aws-reserved/sso.amazonaws.com/eu-central-1/AWSReservedSSO_PlatformEngineer_eb3d205903a54290"
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  addons = {
    coredns = {
      coredns = {
        most_recent = true
        configuration_values = jsonencode({
          computeType = "Fargate"
        })
      }
    }
    eks-pod-identity-agent = {
      before_compute = true
      most_recent    = true
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      most_recent    = true
      before_compute = true
      configuration_values = jsonencode({
        env = {
          # Prefix delegation assigns /28 prefixes to ENIs instead of individual IPs,
          # increasing pod density per node from ~29 to ~110 for most instance types
          # https://docs.aws.amazon.com/eks/latest/userguide/cni-increase-ip-addresses.html
          ENABLE_PREFIX_DELEGATION = "true"
          WARM_PREFIX_TARGET       = "1"
        }
      })
    }
  }

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  # Fargate pods and Karpenter-provisioned nodes both use the cluster primary
  # security group (Karpenter discovers it via karpenter.sh/discovery tag),
  # so no additional module-managed security groups are needed
  create_security_group      = false
  create_node_security_group = false

  fargate_profiles = {
    karpenter = {
      selectors = [
        { namespace = "karpenter" }
      ]
    },
    coredns = {
      selectors = [
        {
          namespace = "kube-system"
          labels = {
            k8s-app = "kube-dns"
          }
        }
      ]
    }
    ebs_csi_controller = {
      selectors = [
        {
          namespace = "kube-system"
          labels = {
            app = "ebs-csi-controller"
          }
        }
      ]
    }
    envoy_certgen = {
      selectors = [
        {
          namespace = "envoy-gateway-system"
          labels = {
            app = "certgen"
          }
        }
      ]
    }

  }

  upgrade_policy = {
    support_type = "STANDARD"
  }

  tags = {
    # Propagated to the cluster's primary security group and subnets,
    # allowing Karpenter's EC2NodeClass to auto-discover them
    "karpenter.sh/discovery" = var.cluster_name
  }
}

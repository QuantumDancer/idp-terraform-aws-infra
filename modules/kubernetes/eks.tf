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
          # Reference docs https://docs.aws.amazon.com/eks/latest/userguide/cni-increase-ip-addresses.html
          ENABLE_PREFIX_DELEGATION = "true"
          WARM_PREFIX_TARGET       = "1"
        }
      })
    }
  }

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  # Fargate profiles use the cluster primary security group
  # Therefore these are not used and can be skipped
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
    # NOTE - if creating multiple security groups with this module, only tag the
    # security group that Karpenter should utilize with the following tag
    # (i.e. - at most, only one security group should have this tag in your account)
    "karpenter.sh/discovery" = var.cluster_name
  }
}

# output "configure_kubectl" {
#   description = "Configure kubectl: make sure you're logged in with the correct AWS profile and run the following command to update your kubeconfig"
#   value       = "aws eks --region ${local.region} update-kubeconfig --name ${module.eks.cluster_name}"
# }

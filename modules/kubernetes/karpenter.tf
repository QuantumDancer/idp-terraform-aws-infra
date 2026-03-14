# https://github.com/aws-ia/terraform-aws-eks-blueprints/blob/main/patterns/karpenter/karpenter.tf

locals {
  namespace = "karpenter"
}

data "aws_ecrpublic_authorization_token" "token" {
  provider = aws.ecr
}

# Create IRSA trust policy for Karpenter controller
data "aws_iam_policy_document" "karpenter_controller_assume_role" {
  statement {
    sid     = "EKSIRSAAssume"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:sub"
      values   = ["system:serviceaccount:${local.namespace}:karpenter"]
    }

    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }

  depends_on = [
    module.eks
  ]
}

################################################################################
# Controller & Node IAM roles, SQS Queue, Eventbridge Rules
################################################################################

module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "21.10.1"

  cluster_name = module.eks.cluster_name
  namespace    = local.namespace

  # Must match the role name in the EC2NodeClass (modules/bootstrap/karpenter.tf)
  # to allow Karpenter-provisioned nodes to use this IAM role
  node_iam_role_use_name_prefix = false
  node_iam_role_name            = var.cluster_name

  # EKS Fargate does not support Pod Identity, so Karpenter uses IRSA instead
  create_pod_identity_association           = false
  iam_role_override_assume_policy_documents = [data.aws_iam_policy_document.karpenter_controller_assume_role.json]

  depends_on = [
    module.eks
  ]
}

################################################################################
# Helm charts
################################################################################

resource "helm_release" "karpenter" {
  name                = "karpenter"
  namespace           = local.namespace
  create_namespace    = true
  repository          = "oci://public.ecr.aws/karpenter"
  repository_username = data.aws_ecrpublic_authorization_token.token.user_name
  repository_password = data.aws_ecrpublic_authorization_token.token.password
  chart               = "karpenter"
  version             = "1.8.3" # TODO: Convert to variable to have different versions on different environments
  # Don't block Terraform while pods schedule; Karpenter runs on Fargate
  # which may take time to provision compute
  wait = false

  values = [
    <<-EOT
    dnsPolicy: Default
    settings:
      clusterName: ${module.eks.cluster_name}
      clusterEndpoint: ${module.eks.cluster_endpoint}
      interruptionQueue: ${module.karpenter.queue_name}
      featureGates:
        spotToSpotConsolidation: true
    serviceAccount:
      annotations:
        eks.amazonaws.com/role-arn: ${module.karpenter.iam_role_arn}
    webhook:
      enabled: false
    EOT
  ]

  lifecycle {
    ignore_changes = [
      repository_password
    ]
  }

  depends_on = [
    module.karpenter
  ]
}

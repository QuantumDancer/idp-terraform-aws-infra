locals {
  remote_state_name_eks = "aws_eu-central-1_dev_eks"

  cluster_name                       = data.terraform_remote_state.eks.outputs.cluster_name
  cluster_endpoint                   = data.terraform_remote_state.eks.outputs.cluster_endpoint
  cluster_certificate_authority_data = data.terraform_remote_state.eks.outputs.cluster_certificate_authority_data

  domain_name = "dev.idp.rottlr.de"
}

locals {
  remote_state_name_vault = "aws_eu-central-1_dev_vault"
  remote_state_name_eks   = "aws_eu-central-1_dev_eks"

  vault_domain_name                  = data.terraform_remote_state.vault.outputs.vault_domain_name
  vault_ec2_security_group_id        = data.terraform_remote_state.vault.outputs.vault_ec2_security_group_id
  cluster_name                       = try(data.terraform_remote_state.eks.outputs.cluster_name, "dummy")
  cluster_endpoint                   = try(data.terraform_remote_state.eks.outputs.cluster_endpoint, "dummy")
  cluster_certificate_authority_data = try(data.terraform_remote_state.eks.outputs.cluster_certificate_authority_data, "dummy")
  cluster_primary_security_group_id  = data.terraform_remote_state.eks.outputs.cluster_primary_security_group_id
}

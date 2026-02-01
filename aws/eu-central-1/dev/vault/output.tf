output "vault_domain_name" {
  description = "Domain name of the HashiCorp Vault cluster"
  value       = local.domain_name
}

output "vault_ec2_security_group_id" {
  description = "Security group ID of the Vault EC2 instances"
  value       = module.vault.ec2_security_group_id
}

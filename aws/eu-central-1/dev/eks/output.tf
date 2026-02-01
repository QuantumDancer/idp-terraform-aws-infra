output "configure_kubectl" {
  description = "Configure kubectl: make sure you're logged in with the correct AWS profile and run the following command to update your kubeconfig"
  value       = "aws eks --region eu-central-1 update-kubeconfig --name ${local.cluster_name}"
}

output "cluster_name" {
  description = "Name of the Kubernetes cluster"
  value       = local.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint of the Kubernetes API server"
  value       = module.kubernetes.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = module.kubernetes.cluster_certificate_authority_data
}

output "cluster_primary_security_group_id" {
  description = "Security group ID of the EKS cluster's primary security group"
  value       = module.kubernetes.cluster_primary_security_group_id
}

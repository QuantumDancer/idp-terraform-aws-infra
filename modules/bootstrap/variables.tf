variable "account_id" {
  description = "ID of the AWS Account"
  type        = string
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "argocd_url" {
  description = "Public URL where ArgoCD will be accessible"
  type        = string
}

variable "argocd_sso_url" {
  description = "IAM Identity Center SAML issuer URL for ArgoCD SSO"
  type        = string
  sensitive   = true
}

variable "argocd_sso_ca_cert" {
  description = "IAM Identity Center Certificate"
  type        = string
}

variable "root_app_repo_url" {
  description = "Git repository URL for ArgoCD applications"
  type        = string
  default     = "https://github.com/QuantumDancer/idp-argocd-platform-apps.git"
}

variable "root_app_path" {
  description = "Path in repository containing the root application"
  type        = string
  default     = "apps"
}

variable "root_app_target_revision" {
  description = "Git branch/tag/commit for root application"
  type        = string
  default     = "main"
}

variable "environment" {
  description = "Environment to be used for the ArgoCD applications"
  type        = string
}

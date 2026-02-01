variable "account_id" {
  description = "ID of the AWS Account"
  type        = string
}

variable "gitlab_url" {
  description = "GitLab instance URL for remote state backend"
  type        = string
  sensitive   = true
}

variable "gitlab_project_id" {
  description = "GitLab project ID for remote state backend"
  type        = string
}

variable "gitlab_token" {
  description = "GitLab access token for remote state backend"
  type        = string
  sensitive   = true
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

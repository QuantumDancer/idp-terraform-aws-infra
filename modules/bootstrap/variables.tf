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

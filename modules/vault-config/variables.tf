variable "account_id" {
  description = "ID of the AWS Account"
  type        = string
}

variable "cluster_endpoint" {
  description = "Endpoint of the Kubernetes API server"
  type        = string
}

variable "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  type        = string
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token for cert-manager and external-dns"
  type        = string
  sensitive   = true
}


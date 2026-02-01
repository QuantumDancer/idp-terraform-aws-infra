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


variable "grafana_admin_user" {
  description = "Grafana admin username"
  type        = string
  default     = "admin"
}

variable "grafana_admin_password" {
  description = "Grafana admin password"
  type        = string
  sensitive   = true
}

variable "grafana_database_username" {
  description = "Grafana database username"
  type        = string
  default     = "grafana"
}

variable "grafana_database_password" {
  description = "Grafana database password"
  type        = string
  sensitive   = true
}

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

variable "cloudflare_api_token" {
  description = "Cloudflare API token"
  type        = string
  sensitive   = true
}

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID"
  type        = string
}

variable "certbot_letsencrypt_email" {
  description = "Email to be used for Certbot certificate request"
  type        = string
}

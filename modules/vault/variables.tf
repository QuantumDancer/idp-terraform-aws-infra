variable "account_id" {
  description = "ID of the AWS Account"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where HashiCorp Vault be provisioned."
  type        = string
}

variable "private_subnet_ids" {
  description = "A list of private subnet IDs where the HashiCorp Vault nodes will be provisioned."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "A list of private subnet CIDRs matching the subnet IDs (used to assign fixed private IPs)."
  type        = list(string)
}

variable "public_subnet_ids" {
  description = "A list of public subnet IDs where the load balancer nodes will be provisioned."
  type        = list(string)
}

variable "azs" {
  description = "List of availability zones matching the subnet ids."
  type        = list(string)
}

variable "lb_public_access_cidrs" {
  description = "List of (public) CIDRs from which access to the load balancer is allowed."
  type        = list(string)
}

variable "domain_name" {
  description = "Domain name to use as suffix for DNS entries."
  type        = string
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token for certbot on vault nodes"
  type        = string
  sensitive   = true
}

variable "cloudflare_zone_id" {
  description = "ID of the Cloudflare zone where DNS entries should be created."
  type        = string
}

variable "certbot_letsencrypt_email" {
  description = "Email to be used for certbot certificate request"
  type        = string
}

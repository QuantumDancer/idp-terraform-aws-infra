provider "aws" {
  region = "eu-central-1"

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/TerraformExecutionRole"
  }

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "vault"
      Environment = "dev"
      Project     = "idp-infra"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

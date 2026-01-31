provider "aws" {
  region = "eu-central-1"

  assume_role {
    role_arn = "arn:aws:iam::${var.account_id}:role/TerraformExecutionRole"
  }

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Module      = "vault-config"
      Environment = "dev"
      Project     = "idp-infra"
    }
  }
}

# The auth_login_aws meth does not support AWS SSO credentials,
# which is the method I use for local development.
# See https://github.com/hashicorp/terraform-provider-vault/issues/1672.
# This is a workaround without any dependencies other than the AWS CLI proposed here:
# https://github.com/hashicorp/terraform-provider-vault/issues/1672#issuecomment-3184234325
data "external" "vault_aws_credentials" {
  program = [
    "aws", "sts", "assume-role",
    "--role-arn", "arn:aws:iam::${var.account_id}:role/TerraformExecutionRole",
    "--role-session-name", "vault-aws-auth-terraform",
    "--query", "Credentials",
  ]
}

provider "vault" {
  address = "https://vault.${local.vault_domain_name}"

  auth_login_aws {
    role                  = "terraform-admin"
    aws_access_key_id     = data.external.vault_aws_credentials.result.AccessKeyId
    aws_secret_access_key = data.external.vault_aws_credentials.result.SecretAccessKey
    aws_session_token     = data.external.vault_aws_credentials.result.SessionToken
  }
}

provider "kubernetes" {
  host                   = local.cluster_endpoint
  cluster_ca_certificate = base64decode(local.cluster_certificate_authority_data)

  # This requires the awscli to be installed locally where Terraform is executed
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", local.cluster_name]
  }
}


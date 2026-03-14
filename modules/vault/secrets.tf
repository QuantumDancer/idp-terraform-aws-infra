# Note on recovery_window_in_days:
# The value 0 is chosen so that I can delete the secrets at any time, as this is a personal project.
# In the real world, non-prod environments could have this between 7 and 14 days,
# while for production the maximum of 30 days should be used.

# trivy:ignore:AVD-AWS-0098 (LOW): Secret explicitly uses the default key.
# AWS-managed key is sufficient for this project
resource "aws_secretsmanager_secret" "cloudflare_token" {
  name_prefix             = "vault-certbot-cloudflare-"
  description             = "Cloudflare API token for Vault certificate management"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_token" {
  secret_id     = aws_secretsmanager_secret.cloudflare_token.id
  secret_string = var.cloudflare_api_token
}

# trivy:ignore:AVD-AWS-0098 (LOW): Secret explicitly uses the default key.
# AWS-managed key is sufficient for this project
resource "aws_secretsmanager_secret" "vault_root_token" {
  name_prefix             = "vault-root-token-"
  description             = "Vault root token for Terraform provider authentication"
  recovery_window_in_days = 0
}

resource "aws_iam_role_policy" "vault_secrets" {
  name = "vault-secrets-access"
  role = aws_iam_role.this.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = aws_secretsmanager_secret.cloudflare_token.arn
      },
      {
        Effect   = "Allow"
        Action   = "secretsmanager:PutSecretValue"
        Resource = aws_secretsmanager_secret.vault_root_token.arn
      }
    ]
  })
}

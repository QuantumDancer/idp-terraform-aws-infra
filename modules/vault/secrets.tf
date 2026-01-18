resource "aws_secretsmanager_secret" "cloudflare_token" {
  name_prefix             = "vault-certbot-cloudflare-"
  description             = "Cloudflare API token for Vault certificate management"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_token" {
  secret_id     = aws_secretsmanager_secret.cloudflare_token.id
  secret_string = var.cloudflare_api_token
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
      }
    ]
  })
}

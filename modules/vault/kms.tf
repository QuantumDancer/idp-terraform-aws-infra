resource "aws_kms_key" "this" {
  description             = "Vault auto-unseal key"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = {
    Name = "vault-unseal"
  }
}

resource "aws_kms_alias" "this" {
  name          = "alias/vault-unseal"
  target_key_id = aws_kms_key.this.key_id
}

resource "aws_iam_policy" "vault_unseal" {
  name        = "vault-kms-unseal"
  description = "Allow access to KMS for Vault auto-unseal"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "VaultKMSUnseal"
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = aws_kms_key.this.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "vault_unseal" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.vault_unseal.arn
}

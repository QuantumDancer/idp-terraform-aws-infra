# https://registry.terraform.io/modules/hashicorp/vault/aws/latest/examples/vault-iam-auth
# https://developer.hashicorp.com/vault/docs/auth/aws#recommended-vault-iam-policy

resource "aws_iam_policy" "vault_aws_auth" {
  name        = "vault-aws-auth"
  description = "Allow Vault to read IAM users and roles for AWS auth method"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        "Effect" : "Allow",
        "Action" : [
          "iam:GetUser",
          "iam:GetRole",
          "sts:GetCallerIdentity"
        ],
        "Resource" : "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "vault_aws_auth" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.vault_aws_auth.arn
}

# terraform-aws-infra

## Setup

For each account, allow the usage of Spot instances (refer to [Service-linked role for Spot Instance requests](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/service-linked-roles-spot-instance-requests.html) for details):

```bash
aws iam create-service-linked-role --aws-service-name spot.amazonaws.com
```

## SSO

### ArgoCD

Follow the instructions at https://argo-cd.readthedocs.io/en/stable/operator-manual/user-management/identity-center/ to set up a IAM Identity Center Application in the Organization account.
This can not be automated with Terraform (see the note at https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_application).

Provide the SSO URL and SSO CA certificate via the `argocd_sso_url` and `argocd_sso_ca_cert` variables in the `bootstrap` component.

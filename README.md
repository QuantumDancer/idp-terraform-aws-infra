# terraform-aws-infra

This repository contains all ephemeral AWS infrastructure configuration of my [IDP reference implementation](https://github.com/QuantumDancer/idp).

## What this repository deploys

This repository deploys several components:

- A VPC where all the infrastructure lives, using the [terraform-aws-modules/terraform-aws-vpc](https://github.com/terraform-aws-modules/terraform-aws-vpc) module.
- A three-node HashiCorp Vault cluster running on EC2 instances.
- An EKS cluster with CoreDNS and Karpenter running on Fargate. Karpenter handles spinning up EC2 instances for all other workloads.
- Configuration for Vault so that it can be used by External Secrets Operator later. Also, Vault is prepopulated with secrets that are later used by services running on EKS.
- Bootstrapping of the EKS cluster with ArgoCD, Karpenter configuration, etc. Initial deployment of the ArgoCD root app from [idp-argocd-platform-apps](https://github.com/QuantumDancer/idp-argocd-platform-apps).

## Repository structure

The repository is structured based on the architecture described in the
[KISS vs DRY in Infrastructure as Code: Why Simple Often Beats Clever](https://rosesecurity.dev/2025/11/14/kiss-versus-dry-iac.html) blog article
from [RoseSecurity](https://github.com/RoseSecurity).

The idea is to follow the KISS principle through a flat folder structure for multiple environments and components, rather than pursuing DRY via abstractions with tools like Terragrunt.
Deployment order of different components can be defined in scripts or the CI/CD pipeline.

Here, the main structure looks like this:

```
├── aws
│   └── eu-central-1
│       ├── dev
│       │   ├── bootstrap
│       │   ├── eks
│       │   ├── vault
│       │   ├── vault-config
│       │   └── vpc
│       └── prod
│           ├── bootstrap
│           ├── eks
│           ├── vault
│           ├── vault-config
│           └── vpc
└── modules
    ├── bootstrap
    ├── kubernetes
    ├── vault
    └── vault-config
```

The `<cloud>/<region>/<environment>` folder structure makes it clear where the resources are deployed.
Each service has its own state file, reducing the blast radius when something goes wrong.
Central modules are provided in `modules/` and are consumed by the service level modules.

Right now, I don't yet have a CI/CD pipeline for deployment. Instead I use the start and stop scripts in `scripts/`.

The start script looks like this:

```bash
#!/bin/bash

start_component() {
  local cloud="$1"
  local region="$2"
  local environment="$3"
  local component="$4"

  cd "${cloud}/${region}/${environment}/${component}" || exit
  terraform apply -auto-approve
  cd - >/dev/null || exit
}

ENVIRONMENT=${1:-dev}

source .env
AWS_PROFILE="idp-${ENVIRONMENT}-platform"
start_component "aws" "eu-central-1" "$ENVIRONMENT" "vpc"
start_component "aws" "eu-central-1" "$ENVIRONMENT" "vault"
start_component "aws" "eu-central-1" "$ENVIRONMENT" "eks"
start_component "aws" "eu-central-1" "$ENVIRONMENT" "vault-config"
start_component "aws" "eu-central-1" "$ENVIRONMENT" "bootstrap"
```

The order of individual services or service configurations is clearly defined here.
The stop script performs a `terraform destroy` in reverse order.

## Cost management

While designing this infrastructure, one of the main objectives was to keep costs down, as this is a personal project for learning purposes.
Therefore, I needed a simple way to spin up the infrastructure when I need it and to spin it down when I'm done for the session.
The Terraform modules are written in such a way that I only need to run the start script and all infrastructure provisions automatically without any interaction on my part.
Spinning up an environment takes around 20 minutes (with EKS start up being the main driver here).
Automatically cleaning up an environment was also a challenge. In the beginning, ArgoCD itself was uninstalled but all the workloads it managed stayed alive.
This could be solved by setting the `resources-finalizer.argocd.argoproj.io` finalizer on each ArgoCD application. When the deletion of the root application is requested, it cascades down deletion
to all applications it manages, in reverse order based on the sync waves. This allows custom resources to be cleaned up correctly before the corresponding controller gets deleted.

A second factor to consider was compute. I'm using Graviton/ARM-based nodes for EKS, as these provide better performance at the same cost.
I also make exclusive use of spot instances, to further drive down the cost of compute.
As an additional measure, I'm using autoscaling based on Karpenter with aggressive consolidation timings and spot-to-spot consolidation to ensure that the cluster is always right-sized for the workloads it is running.

With the current setup, I'm billed around $5 for 4h of cluster usage. The main driver here is the NAT Gateway, followed by cross-AZ traffic. Both of which are areas that I want to improve in the future.

## Setup

Each environment requires its own AWS account. I set these up using [idp-terraform-aws-bootstrap](https://github.com/QuantumDancer/idp-terraform-aws-bootstrap).

### Manual actions during first-time setup

While I try to keep things as automatic as possible, there is some configuration that needs to be done on a fresh AWS account that cannot be automated with Terraform.
For simplicity, these actions are documented here and need to be performed manually on each new account.

#### Spot instances

Allow the usage of Spot instances (refer to [Service-linked role for Spot Instance requests](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/service-linked-roles-spot-instance-requests.html) for details):

```bash
aws iam create-service-linked-role --aws-service-name spot.amazonaws.com
```

#### SSO

##### ArgoCD

Follow the instructions at https://argo-cd.readthedocs.io/en/stable/operator-manual/user-management/identity-center/ to set up an IAM Identity Center Application in the Organization account.
This can not be automated with Terraform (see the note at https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_application).

Provide the SSO URL and SSO CA certificate via the `argocd_sso_url` and `argocd_sso_ca_cert` variables in the `bootstrap` component.

### Environment variables

The deployment scripts (`scripts/start.sh`, `scripts/stop.sh`) source a `.env` file from the repository root before running Terraform.
This file should export any environment variables needed at runtime.

At minimum it must provide the GitLab remote state credentials so Terraform can initialize and access the backend:

```bash
export TF_VAR_gitlab_url="https://gitlab.example.com"
export TF_VAR_gitlab_project_id="123"
export TF_VAR_gitlab_token="glpat-..."
```

The `.env` file is listed in `.gitignore` and must be created manually on each machine.

## Component configuration

Each component requires some configuration. These can be set either in `terraform.tfvars` (ignored by git) for local development or `TF_VAR_*` variables for CI/CD pipelines.

### VPC

| Variable     | Description           |
| ------------ | --------------------- |
| `account_id` | ID of the AWS Account |

### Vault

| Variable                    | Description                                                   |
| --------------------------- | ------------------------------------------------------------- |
| `account_id`                | ID of the AWS Account                                         |
| `gitlab_url`                | GitLab instance URL for remote state backend                  |
| `gitlab_project_id`         | GitLab project ID for remote state backend                    |
| `gitlab_token`              | GitLab access token for remote state backend                  |
| `cloudflare_api_token`      | Cloudflare API token                                          |
| `cloudflare_zone_id`        | Cloudflare Zone ID                                            |
| `certbot_letsencrypt_email` | Email used for Let's Encrypt certificate requests via Certbot |

### EKS

| Variable            | Description                                  |
| ------------------- | -------------------------------------------- |
| `account_id`        | ID of the AWS Account                        |
| `gitlab_url`        | GitLab instance URL for remote state backend |
| `gitlab_project_id` | GitLab project ID for remote state backend   |
| `gitlab_token`      | GitLab access token for remote state backend |

### Vault config

| Variable                    | Description                                  |
| --------------------------- | -------------------------------------------- |
| `account_id`                | ID of the AWS Account                        |
| `gitlab_url`                | GitLab instance URL for remote state backend |
| `gitlab_project_id`         | GitLab project ID for remote state backend   |
| `gitlab_token`              | GitLab access token for remote state backend |
| `cloudflare_api_token`      | Cloudflare API token                         |
| `grafana_admin_password`    | Grafana admin password                       |
| `grafana_database_password` | Grafana database password                    |

### Bootstrap

| Variable             | Description                                        |
| -------------------- | -------------------------------------------------- |
| `account_id`         | ID of the AWS Account                              |
| `gitlab_url`         | GitLab instance URL for remote state backend       |
| `gitlab_project_id`  | GitLab project ID for remote state backend         |
| `gitlab_token`       | GitLab access token for remote state backend       |
| `argocd_sso_url`     | IAM Identity Center SAML issuer URL for ArgoCD SSO |
| `argocd_sso_ca_cert` | IAM Identity Center certificate for ArgoCD SSO     |

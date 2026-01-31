#!/bin/bash

stop_component() {
  local cloud="$1"
  local region="$2"
  local environment="$3"
  local component="$4"

  cd "${cloud}/${region}/${environment}/${component}" || exit
  terraform destroy -auto-approve
  cd - >/dev/null || exit
}

ENVIRONMENT=${1:-dev}

source .env
AWS_PROFILE="idp-${ENVIRONMENT}-platform"
stop_component "aws" "eu-central-1" "$ENVIRONMENT" "bootstrap"
stop_component "aws" "eu-central-1" "$ENVIRONMENT" "vault-config"
stop_component "aws" "eu-central-1" "$ENVIRONMENT" "eks"
stop_component "aws" "eu-central-1" "$ENVIRONMENT" "vault"
stop_component "aws" "eu-central-1" "$ENVIRONMENT" "vpc"

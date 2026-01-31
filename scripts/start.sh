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

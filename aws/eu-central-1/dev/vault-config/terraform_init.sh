#!/bin/bash

export TF_STATE_NAME=aws_eu-central-1_dev_vault-config

terraform init \
  -backend-config="address=${TF_VAR_gitlab_url}/api/v4/projects/${TF_VAR_gitlab_project_id}/terraform/state/${TF_STATE_NAME}" \
  -backend-config="lock_address=${TF_VAR_gitlab_url}/api/v4/projects/${TF_VAR_gitlab_project_id}/terraform/state/${TF_STATE_NAME}/lock" \
  -backend-config="unlock_address=${TF_VAR_gitlab_url}/api/v4/projects/${TF_VAR_gitlab_project_id}/terraform/state/${TF_STATE_NAME}/lock" \
  -backend-config="username=terraform" \
  -backend-config="password=${TF_VAR_gitlab_token}" \
  -backend-config="lock_method=POST" \
  -backend-config="unlock_method=DELETE" \
  -backend-config="retry_wait_min=5"

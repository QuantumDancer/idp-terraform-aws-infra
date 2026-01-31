data "terraform_remote_state" "vault" {
  backend = "http"

  config = {
    address  = "${var.gitlab_url}/api/v4/projects/${var.gitlab_project_id}/terraform/state/${local.remote_state_name_vault}"
    username = "terraform"
    password = var.gitlab_token
  }
}

data "terraform_remote_state" "eks" {
  backend = "http"

  config = {
    address  = "${var.gitlab_url}/api/v4/projects/${var.gitlab_project_id}/terraform/state/${local.remote_state_name_eks}"
    username = "terraform"
    password = var.gitlab_token
  }
}

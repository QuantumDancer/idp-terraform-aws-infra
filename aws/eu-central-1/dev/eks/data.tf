data "terraform_remote_state" "vpc" {
  backend = "http"

  config = {
    address  = "${var.gitlab_url}/api/v4/projects/${var.gitlab_project_id}/terraform/state/${local.remote_state_name_vpc}"
    username = "terraform"
    password = var.gitlab_token
  }
}

data "http" "my_public_ip" {
  url = "https://checkip.amazonaws.com"
}


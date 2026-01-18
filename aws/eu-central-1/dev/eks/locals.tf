locals {
  remote_state_name_vpc = "aws_eu-central-1_dev_vpc"

  cluster_name       = "idp-dev"
  kubernetes_version = "1.34"
  vpc_id             = try(data.terraform_remote_state.vpc.outputs.vpc_id, "not-ready-yet")
  subnet_ids         = try(data.terraform_remote_state.vpc.outputs.private_subnets, ["not-ready-yet"])

  my_public_ip_cidr = "${chomp(data.http.my_public_ip.response_body)}/32"

}

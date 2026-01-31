locals {
  remote_state_name_vpc = "aws_eu-central-1_dev_vpc"

  domain_name = "dev.idp.rottlr.de"

  azs                        = try(data.terraform_remote_state.vpc.outputs.azs, ["not-ready-yet", "not-ready-yet", "not-ready-yet"])
  vpc_id                     = try(data.terraform_remote_state.vpc.outputs.vpc_id, "not-ready-yet")
  private_subnet_ids         = try(data.terraform_remote_state.vpc.outputs.private_subnets, ["not-ready-yet", "not-ready-yet", "not-ready-yet"])
  private_subnet_cidr_blocks = try(data.terraform_remote_state.vpc.outputs.private_subnets_cidr_blocks, ["10.0.0.0/20", "10.0.16.0/20", "10.0.32.0/20"])
  public_subnet_ids          = try(data.terraform_remote_state.vpc.outputs.public_subnets, ["not-ready-yet", "not-ready-yet", "not-ready-yet"])
  nat_gateway_ips            = try(data.terraform_remote_state.vpc.outputs.nat_gateway_ips, ["not-ready-yet"])

  my_public_ip_cidr = "${chomp(data.http.my_public_ip.response_body)}/32"
}

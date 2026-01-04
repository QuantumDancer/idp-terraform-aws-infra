module "kubernetes" {
  source = "../../../../modules/kubernetes"

  account_id         = var.account_id
  cluster_name       = local.cluster_name
  kubernetes_version = local.kubernetes_version
  vpc_id             = local.vpc_id
  subnet_ids         = local.subnet_ids

  # Limit access to public EKS endpoint to my current public IP address
  endpoint_public_access_cidrs = ["${chomp(data.http.my_public_ip.response_body)}/32"]

  providers = {
    aws.ecr = aws.ecr
  }
}

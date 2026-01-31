terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6"
    }
    vault = {
      source  = "hashicorp/vault"
      version = "~> 5"
    }
  }
}


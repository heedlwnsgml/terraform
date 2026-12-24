# Terraform 및 AWS Provider 버전
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# AWS Provider 설정
provider "aws" {
  region = "us-east-2"
}
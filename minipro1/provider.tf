terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# aws configure list 출력 결과로 확인한다.
provider "aws" {
  region = var.aws_region
  # cat ~/.aws/config
  shared_config_files = ["~/.aws/config"]
  # cat ~/.aws/credentials
  shared_credentials_files = ["~/.aws/credentials"]
  # aws configure list-profiles
  profile = "default"
}
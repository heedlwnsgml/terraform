terraform {
  backend "local" {}
  required_version = ">= 1.10, < 2"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.75.0"
    }
  }
}
provider "aws" {
  region = var.region
  default_tags {
    tags = { Project = "minipro3" }
  }
}

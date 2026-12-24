provider "aws" {
  region = "us-east-2"
}

module "myVPC" {
  source = "../modules/vpc"

  vpc_cidr     = "172.16.0.0/16"
  myPubSN_cidr = "172.16.1.0/24"
}

module "myEC2" {
  source = "../modules/ec2"

  network = module.myVPC.network
}
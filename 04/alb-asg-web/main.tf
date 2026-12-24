provider "aws" {
  region = "us-east-2"
}

# net module 실행
module "mynet" {
  source       = "./modules/net"
  myVPC_cidr   = "172.16.0.0/16"
  myPubSN_cidr = "172.16.1.0/24"
}

module "myec2" {
  source = "./modules/ec2"

  net_out = module.mynet.net_out
}
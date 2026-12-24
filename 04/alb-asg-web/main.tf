provider "aws" {
  region = "us-east-2"
}

module "mynet" {
  source = "./modules/net"

  myVPC_cidr = "172.16.0.0/16"

  public_subnets = {
    a = {
      cidr = "172.16.1.0/24"
      az   = "us-east-2a"
    }
    b = {
      cidr = "172.16.2.0/24"
      az   = "us-east-2b"
    }
    c = {
      cidr = "172.16.3.0/24"
      az   = "us-east-2c"
    }
  }
}

module "myec2" {
  source = "./modules/ec2"

  net_out               = module.mynet.net_out
  subnet_keys           = toset(keys(module.mynet.public_subnet_config))
  alb_security_group_id = module.myalb.security_group_id
  key_name              = var.key_name
}

module "myalb" {
  source = "./modules/alb"

  net_out               = module.mynet.net_out
  ec2_security_group_id = module.myec2.security_group_id
  instance_ids          = module.myec2.instance_ids
}
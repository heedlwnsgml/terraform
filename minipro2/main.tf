# 네트워크 모듈 호출
module "network" {
  source = "./net"
}

# ALB 모듈 호출
module "alb" {
  source                = "./alb"
  network               = module.network.network
  web_security_group_id = module.web.security_group_id
}

# Aurora MySQL 모듈 호출
module "database" {
  source                = "./DB"
  network               = module.network.network
  web_security_group_id = module.web.security_group_id
}

# EC2 Auto Scaling 모듈 호출
module "web" {
  source             = "./ec2"
  network            = module.network.network
  alb_security_group = module.alb.security_group_id
  target_group_arn   = module.alb.target_group_arn
  database           = module.database.connection
}
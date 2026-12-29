# 이미지 및 빌드 산출물
module "storage" {
  source = "./modules/storage"
  name   = var.name
}

# CI: 응답 검사, 컨테이너 검사, ECR push
module "ci" {
  source  = "./modules/ci"
  name    = var.name
  storage = module.storage.info
}

# CD 활성화 시에만 네트워크 및 서비스 생성
module "net" {
  source       = "./modules/net"
  count        = var.deploy ? 1 : 0
  name         = var.name
  client_cidrs = var.client_cidrs
}

module "ecs" {
  source  = "./modules/ecs"
  count   = var.deploy ? 1 : 0
  name    = var.name
  monitor = var.monitor
  email   = var.email
  scale   = var.scale
  digest  = var.digest
  network = module.net[0].info
  storage = module.storage.info
}

# GitHub → CodeBuild → ECS 표준 배포
module "pipeline" {
  source     = "./modules/pipeline"
  name       = var.name
  repo       = var.repository
  branch     = var.branch
  connection = var.connection_arn
  storage    = module.storage.info
  build_arn  = module.ci.arn
  deploy     = var.deploy
  service    = var.deploy ? module.ecs[0].info : null
}

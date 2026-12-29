output "pipeline" { value = module.pipeline.name }
output "registry" { value = module.storage.info.url }
output "url" { value = var.deploy ? module.ecs[0].info.url : null }
output "audit" {
  value = var.deploy ? {
    region   = var.region
    alb_sg   = module.net[0].info.alb
    web_sg   = module.net[0].info.web
    cidrs    = var.client_cidrs
    service  = module.ecs[0].info
    repo     = module.storage.info.repo
    bucket   = module.storage.info.bucket
    pipeline = module.pipeline.name
  } : null
}

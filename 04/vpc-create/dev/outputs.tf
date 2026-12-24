output "vpc_id" {
  value = module.myVPC.network.vpc_id
}

output "subnet_id" {
  value = module.myVPC.network.subnet_id
}
output "vpc_id" {
  value = module.mynet.net_out.vpc_id
}
output "subnet_id" {
  value = module.mynet.net_out.subnet_id
}

output "ec2_id" {
  value = module.myec2.ec2_public_ip
}
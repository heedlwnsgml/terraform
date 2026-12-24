output "vpc_id" {
  value = module.mynet.net_out.vpc_id
}

output "subnet_ids" {
  value = module.mynet.net_out.subnet_ids
}

output "ec2_ids" {
  value = module.myec2.instance_ids
}

output "ec2_public_ips" {
  value = module.myec2.ec2_public_ips
}

output "alb_url" {
  value = module.myalb.url
}
output "vpc_id" {
  value = module.myVPC.network.vpc_id
}

output "subnet_id" {
  value = module.myVPC.network.subnet_id
}

output "ec2_public_ip" {
  value = module.myEC2.ec2_public_ip
}

output "ec2_url" {
  value = "http://$(module.myEC2.ec2_public_ip)"
}

output "ec2_ssh" {
  value = "ssh -i ~/.ssh/id_rsa ec2-user@${module.myEC2.ec2_public_ip}"
}
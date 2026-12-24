output "security_group_id" {
  value = aws_security_group.mySG.id
}

output "instance_ids" {
  description = "EC2 instance IDs for ALB target registration"

  value = {
    for key, instance in aws_instance.myEC2 : key => instance.id
  }
}

output "ec2_public_ips" {
  value = {
    for key, instance in aws_instance.myEC2 : key => instance.public_ip
  }
}
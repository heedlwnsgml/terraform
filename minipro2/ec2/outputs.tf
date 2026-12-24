output "security_group_id" {
  value = aws_security_group.myWebSG.id
}

output "asg_name" {
  value = aws_autoscaling_group.myASG.name
}
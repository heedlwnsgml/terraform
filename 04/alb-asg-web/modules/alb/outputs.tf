output "security_group_id" {
  description = "ALB security group ID used by the EC2 ingress rule"
  value       = aws_security_group.myALBSG.id
}

output "url" {
  description = "Public HTTP URL of the ALB"
  value       = "http://${aws_lb.myALB.dns_name}"
}
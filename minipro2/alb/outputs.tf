output "security_group_id" {
  value = aws_security_group.myALBSG.id
}

output "target_group_arn" {
  value      = aws_lb_target_group.myALB_TG.arn
  depends_on = [aws_lb_listener.myALB_listener]
}

output "url" {
  value = "http://${aws_lb.myALB.dns_name}"
}
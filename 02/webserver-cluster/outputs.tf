output "myALB_dns_name" {
  value = aws_lb.myALB.dns_name
}

output "myALB_url" {
  value = "http://${aws_lb.myALB.dns_name}"
}
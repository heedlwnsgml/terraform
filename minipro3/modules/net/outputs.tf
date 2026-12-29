output "info" {
  value = {
    vpc     = aws_vpc.main.id
    subnets = aws_subnet.public[*].id
    alb     = aws_security_group.alb.id
    web     = aws_security_group.web.id
  }
  depends_on = [
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.https,
    aws_vpc_security_group_ingress_rule.web,
    aws_vpc_security_group_egress_rule.alb
  ]
}

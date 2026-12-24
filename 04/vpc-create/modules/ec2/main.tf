
# SG 생성
resource "aws_security_group" "mySG" {
  name        = "myVPCSG"
  description = "Allow 80, 22 inbound traffic and all outbound traffic"
  vpc_id      = var.network.vpc_id
  # vpc_id      = var.vpc_id
  tags = var.mysg_tag
}

resource "aws_vpc_security_group_ingress_rule" "mySG_in_22" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "mySG_in_80" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}


resource "aws_vpc_security_group_egress_rule" "mySG_out_all" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# EC2 생성
# * AMI
# * subnet_id
# * key_name
# * 
# * 

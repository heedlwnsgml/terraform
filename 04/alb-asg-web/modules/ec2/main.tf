# Security Group 생성
resource "aws_security_group" "mySG" {
  name        = "mySG"
  description = "Allow ALL inbound traffic and all outbound traffic"
  vpc_id      = var.net_out.vpc_id

  tags = var.mySG_tag
}

resource "aws_vpc_security_group_ingress_rule" "mySG_in" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "mySG_out" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

# 새로 생성한 VPC/Public Subnet에 EC2 인스턴스 생성
data "aws_ami" "amazonAMI" {
  most_recent = true

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*.0-kernel-6.18-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["137112412989"] # Canonical
}

resource "aws_instance" "myEC2" {
  ami                    = data.aws_ami.amazonAMI.id
  instance_type          = "t3.micro"
  subnet_id              = var.net_out.subnet_id
  key_name               = "mykeypair"
  vpc_security_group_ids = [aws_security_group.mySG.id]

  user_data = file("${path.module}/user_data.sh")
  tags      = var.myEC2_tag
}


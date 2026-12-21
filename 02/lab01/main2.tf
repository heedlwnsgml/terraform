######################################
# 1. SG 생성
# 2. EC2 생성
######################################

######################################
# 1. SG 생성
######################################
# SG 생성
# * ingress: 22/tcp, 80/tcp
# * egress: 전체 허용

resource "aws_security_group" "myPubSG" {
  name        = "myPubSG"
  description = "Allow 22, 80/tcp inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.myVPC.id

  tags = {
    Name = "myPubSG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "myPub_allow_22" {
  security_group_id = aws_security_group.myPubSG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "myPub_allow_80" {
  security_group_id = aws_security_group.myPubSG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "myPub_allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.myPubSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}



######################################
# 2. EC2 생성
######################################
# EC2 생성
# * 새로 생성된 mySubSN에 EC2를 위치
# * security group(myPubSG) 포함
# * user_data(80/tcp, 443/tcp)
#   => user_data 변경이 되면 EC2 재 생성하도록 설정

data "aws_ami" "myPubAMI" { #애는 명칭이 다른 리소스에서 사용중인 명칭이 똑같아도 상관 없음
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

resource "aws_key_pair" "mykeypair2" {
  key_name   = "mykeypair2-key"
  public_key = file("~/.ssh/id_rsa.pub")
}

resource "aws_instance" "myPubEC2" {
  ami                    = data.aws_ami.myPubAMI.id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.myPubSG.id]
  subnet_id              = aws_subnet.myPubSN.id
  key_name               = "mykeypair2-key"

  depends_on = [aws_route_table_association.myPubRTassoc]

  user_data_replace_on_change = true
  user_data                   = <<-EOF
        #!/bin/bash
        dnf install -yq httpd mod_ssl
        echo "My Web Server Test Page" > /var/www/html/index.html
        systemctl enable --now httpd
  EOF

  tags = {
    Name = "myPubEC2"
  }
}

######################################
# Public Subnet NAT GW 추가
# Private Subnet 생성
# Private Subnet RT 생성 및 연결
# * default route(NAT GW)
# EC2 생성
# - AMI - Amazon Linux 2023 AMI
# - Private Subnet 지정
# - SG 생성 및 연결
# - key_pair (Pri -> Pub)
# - user_data 
######################################

#
# 1. Public Subnet NAT GW 추가
# 
# aws_eip 추가하고 nat gw 추가
resource "aws_eip" "myEIP" {
  domain = "vpc"

  tags = {
    Name = "myEIP"
  }
}

resource "aws_nat_gateway" "myNAT-GW" {
  allocation_id = aws_eip.myEIP.id
  subnet_id     = aws_subnet.myPubSN.id

  tags = {
    Name = "myNAT-GW"
  }


  # 의존성 
  depends_on = [aws_internet_gateway.myIGW]
  #myIGW가 생성되어 있어야 한다.
}

#
# 2. Private Subnet 생성
#
resource "aws_subnet" "myPriSN" {
  vpc_id     = aws_vpc.myVPC.id
  cidr_block = "10.0.2.0/24"

  tags = {
    Name = "myPriSN"
  }
}

#
# 3. Private Subnet RT 생성 및 연결
# * default route(NAT GW)
#

resource "aws_route_table" "myPriRT" {
  vpc_id = aws_vpc.myVPC.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.myNAT-GW.id
  }

  tags = {
    Name = "myPriRT"
  }
}

resource "aws_route_table_association" "myPriRTassoc" {
  subnet_id      = aws_subnet.myPriSN.id
  route_table_id = aws_route_table.myPriRT.id
}

#
# 4. SG 생성
#

resource "aws_security_group" "myPriSG" {
  name        = "myPriSG"
  description = "Allow 22, 80/tcp inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.myVPC.id

  tags = {
    Name = "myPriSG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "myPri_allow_22" {
  security_group_id = aws_security_group.myPriSG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "myPri_allow_80" {
  security_group_id = aws_security_group.myPriSG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "myPri_allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.myPriSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

#
# EC2 생성
# - AMI - Amazon Linux 2023 AMI
# - Private Subnet 지정
# - SG 생성 및 연결
# - key_pair (Pri -> Pub)
# - user_data 

data "aws_ami" "myPriAMI" {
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

resource "aws_key_pair" "mykeypair3" {
  key_name   = "mykeypair3-key"
  public_key = file("~/.ssh/id_rsa.pub")
}

resource "aws_instance" "myPriEC2" {
  ami                    = data.aws_ami.myPriAMI.id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.myPriSG.id]
  subnet_id              = aws_subnet.myPriSN.id
  key_name               = "mykeypair3-key"

  depends_on = [aws_route_table_association.myPriRTassoc]

  user_data_replace_on_change = true
  user_data                   = <<-EOF
        #!/bin/bash
        dnf install -yq httpd mod_ssl
        echo "My Web Server Test Page" > /var/www/html/index.html
        systemctl enable --now httpd
  EOF

  tags = {
    Name = "myPriEC2"
  }
}



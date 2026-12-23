# Mini Project 1 - (개발 환경 구축)
# * 개발자를 위한 EC2 Instance 만들기

# * provier 설정 - provider.tf 파일
# * VPC 설정
resource "aws_vpc" "myVPC" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "myVPC"
  }
}

# * Internet Gateway 설정
resource "aws_internet_gateway" "myIGW" {
  vpc_id = aws_vpc.myVPC.id

  tags = {
    Name = "myIGW"
  }
}

# * Public subnet 설정
resource "aws_subnet" "myPubSN" {
  vpc_id                  = aws_vpc.myVPC.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true # 공인 Ip 사용

  tags = {
    Name = "myPubSN"
  }
}

# * Public Routing 설정
resource "aws_route_table" "myPubRT" {
  vpc_id = aws_vpc.myVPC.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myIGW.id
  }

  tags = {
    Name = "myPubRT"
  }
}

# * Public Routing Table Association(Public subnet <-> Public Routing) 설정
resource "aws_route_table_association" "myPubRTassoc" {
  subnet_id      = aws_subnet.myPubSN.id
  route_table_id = aws_route_table.myPubRT.id
}

# * Public Security Group 설정

resource "aws_security_group" "mySG" {
  name        = "mySG"
  description = "Allow TLS inbound traffic and all outbound traffic"
  vpc_id      = aws_vpc.myVPC.id

  tags = {
    Name = "mySG"
  }
}

# 개발자용은 port 0(전부), ip_protocol "-1"로 설정
resource "aws_vpc_security_group_ingress_rule" "mySG_in_80" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "mySG_out_all" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

# * AMI Data Source 설정
data "aws_ami" "myAMI" {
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

# * SSH Key 생성 - vmware에서 따로 생성함 $ ssh-keygen -t alias(id_ed25519)
resource "aws_key_pair" "developer" {
  key_name   = "developer-key"
  public_key = file("~/.ssh/id_ed25519.pub")
}

# * EC2 Instance 생성
resource "aws_instance" "myDEVEC2" {
  ami                    = data.aws_ami.myAMI.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.myPubSN.id
  vpc_security_group_ids = [aws_security_group.mySG.id]
  key_name               = "developer-key"
  #   depends_on = [
  #   aws_route_table_association.myPubRTassoc,
  #   aws_vpc_security_group_egress_rule.mySG_out_all
  #   ]
  tags = {
    Name = "myDEVEC2"
  }
}

# * User Data 
#  * docker 설치


# * 테스트 (SSH Connection 연결 -> docker 실행) (vmware에서 직접 하세요)

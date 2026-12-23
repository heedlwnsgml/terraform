# Mini Project 1 - (개발 환경 구축)
# * 개발자를 위한 EC2 Instance 만들기

# * provider 설정 - provider.tf 파일

# * VPC 설정
resource "aws_vpc" "myVPC" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true

  tags = var.vpc_tags
}

# * Internet Gateway 설정
resource "aws_internet_gateway" "myIGW" {
  vpc_id = aws_vpc.myVPC.id

  tags = var.IGW_tags
}

# * Public Subnet 설정
resource "aws_subnet" "myPubSN" {
  vpc_id                  = aws_vpc.myVPC.id
  cidr_block              = var.myPubSN_cidr
  map_public_ip_on_launch = true # 공인 IP 사용

  tags = var.myPubSN_tags
}

# * Public Routing 설정
resource "aws_route_table" "myPubRT" {
  vpc_id = aws_vpc.myVPC.id

  route {
    cidr_block = var.all_cidr
    gateway_id = aws_internet_gateway.myIGW.id
  }

  tags = var.myPubRT_tags
}

# * Public Routing Table Association 설정
resource "aws_route_table_association" "myPubRTassoc" {
  subnet_id      = aws_subnet.myPubSN.id
  route_table_id = aws_route_table.myPubRT.id
}

# * Public Security Group 설정
resource "aws_security_group" "mySG" {
  name        = var.mySG_name
  description = var.mySG_description
  vpc_id      = aws_vpc.myVPC.id

  tags = var.mySG_tags
}

# 개발자용 인바운드 전체 허용
resource "aws_vpc_security_group_ingress_rule" "mySG_in_80" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = var.all_cidr
  ip_protocol       = "-1"
}

# 아웃바운드 전체 허용
resource "aws_vpc_security_group_egress_rule" "mySG_out_all" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = var.all_cidr
  ip_protocol       = "-1"
}

# * AMI Data Source 설정
data "aws_ami" "myAMI" {
  most_recent = true

  filter {
    name   = "name"
    values = var.ami_name
  }

  filter {
    name   = "virtualization-type"
    values = var.ami_virtualization_type
  }

  owners = var.ami_owners
}

# * SSH Key 생성
# VMware에서 별도로 생성
# $ ssh-keygen -t ed25519
resource "aws_key_pair" "developer" {
  key_name   = var.key_name
  public_key = file(var.public_key)
}

# * EC2 Instance 생성
resource "aws_instance" "myDEVEC2" {
  ami                    = data.aws_ami.myAMI.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.myPubSN.id
  vpc_security_group_ids = [aws_security_group.mySG.id]
  key_name               = aws_key_pair.developer.key_name

  # * User Data
  # * Docker 설치 && Web 설정
  user_data_replace_on_change = true
  user_data                   = file(var.user_data_file)

  depends_on = [
    aws_route_table_association.myPubRTassoc,
    aws_vpc_security_group_egress_rule.mySG_out_all
  ]

  tags = var.myDEVEC2_tags

  # Provisioner
  # * self.public_ip
  # * templatefile(path, vars)
  provisioner "local-exec" {
    command = templatefile("config.tftpl", {
      hostname     = self.public_ip
      user         = var.ssh_user
      identityfile = var.identityfile
    })

    interpreter = ["bash", "-c"]
  }
}
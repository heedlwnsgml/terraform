# Provider 설정
provider "aws" {
  region = "us-east-2"
}

# SG 생성 및 설정(22/tcp만 허용)
resource "aws_security_group" "mySG" {
  name        = "mySG"
  description = "Allow 22/tcp inbound traffic and all outbound traffic"

  tags = {
    Name = "mySG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_tls_ipv4" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}
resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}


# EC2 인스턴스 AMI ID를 위한 Data Source 조회
# * Amazon Linux 2023 AMI
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["099720109477"]
}

# EC2 생성

resource "aws_key_pair" "mykeypair2" {
  key_name   = "mykeypair2"
  public_key = file("~/.ssh/id_rsa.pub")
}

resource "aws_instance" "myweb" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  key_name               = "mykeypair2"
  vpc_security_group_ids = [aws_security_group.mySG.id]

  tags = {
    Name = "myweb"
  }
}

output "ami_id" {
  value       = aws_instance.myweb.ami
  description = "Amazon Linux 2023 AMI ID"
}
#VPC 생성
resource "aws_vpc" "myVPC" {
  cidr_block           = var.vpc_cidr
  instance_tenancy     = "default"
  tags                 = var.vpc_tag
  enable_dns_hostnames = true
}

#IGW 생성
resource "aws_internet_gateway" "myIGW" {
  vpc_id = aws_vpc.myVPC.id
  tags   = var.IGW_tag
}

#SubNT 생성
resource "aws_subnet" "myPubSN" {
  vpc_id                  = aws_vpc.myVPC.id
  cidr_block              = var.myPubSN_cidr
  tags                    = var.myPubSN_tag
  map_public_ip_on_launch = true
}

#Routing Table 생성 및 연결
resource "aws_route_table" "myPubRT" {
  vpc_id = aws_vpc.myVPC.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myIGW.id
  }
  tags = var.myPubRT_tag
}

resource "aws_route_table_association" "myPubRTassoc" {
  subnet_id      = aws_subnet.myPubSN.id
  route_table_id = aws_route_table.myPubRT.id
}


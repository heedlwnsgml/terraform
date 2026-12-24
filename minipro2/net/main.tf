# 사용 가능한 표준 가용 영역 조회
data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

# VPC CIDR과 서브넷 배치 정의
locals {
  cidr = "10.20.0.0/16"

  zones = {
    first  = { az = data.aws_availability_zones.available.names[0], public = 1, private = 11 }
    second = { az = data.aws_availability_zones.available.names[1], public = 2, private = 12 }
  }
}

# VPC 생성
resource "aws_vpc" "myVPC" {
  cidr_block           = local.cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = var.myVPC_tag
}

# 인터넷 게이트웨이 생성 및 VPC 연결
resource "aws_internet_gateway" "myIGW" {
  vpc_id = aws_vpc.myVPC.id
  tags   = var.myIGW_tag

  lifecycle {
    replace_triggered_by = [aws_vpc.myVPC.id]
  }
}

# 퍼블릭 서브넷 2개 생성
resource "aws_subnet" "myPubSN" {
  for_each = local.zones

  vpc_id            = aws_vpc.myVPC.id
  availability_zone = each.value.az
  cidr_block        = cidrsubnet(local.cidr, 8, each.value.public)
  tags              = merge(var.myPubSN_tag, { Name = "${var.myPubSN_tag.Name}${each.value.public}" })
}

# 프라이빗 서브넷 2개 생성
resource "aws_subnet" "myPriSN" {
  for_each = local.zones

  vpc_id            = aws_vpc.myVPC.id
  availability_zone = each.value.az
  cidr_block        = cidrsubnet(local.cidr, 8, each.value.private)
  tags              = merge(var.myPriSN_tag, { Name = "${var.myPriSN_tag.Name}${each.value.public}" })
}

# 퍼블릭 라우팅 테이블과 인터넷 경로 생성
resource "aws_route_table" "myPubRT" {
  vpc_id = aws_vpc.myVPC.id
  tags   = var.myPubRT_tag

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myIGW.id
  }
}

# 퍼블릭 서브넷과 라우팅 테이블 연결
resource "aws_route_table_association" "myPubRTassoc" {
  for_each = aws_subnet.myPubSN

  subnet_id      = each.value.id
  route_table_id = aws_route_table.myPubRT.id
}

# NAT 게이트웨이용 탄력적 IP 생성
resource "aws_eip" "myEIP" {
  domain = "vpc"
  tags   = var.myEIP_tag
}

# 퍼블릭 서브넷에 NAT 게이트웨이 생성
resource "aws_nat_gateway" "myNATGW" {
  allocation_id = aws_eip.myEIP.id
  subnet_id     = aws_subnet.myPubSN["first"].id
  tags          = var.myNATGW_tag

  depends_on = [aws_route_table_association.myPubRTassoc]
}

# 프라이빗 라우팅 테이블과 NAT 경로 생성
resource "aws_route_table" "myPriRT" {
  vpc_id = aws_vpc.myVPC.id
  tags   = var.myPriRT_tag

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.myNATGW.id
  }
}

# 프라이빗 서브넷과 라우팅 테이블 연결
resource "aws_route_table_association" "myPriRTassoc" {
  for_each = aws_subnet.myPriSN

  subnet_id      = each.value.id
  route_table_id = aws_route_table.myPriRT.id
}
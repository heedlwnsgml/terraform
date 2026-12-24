# VPC 생성
resource "aws_vpc" "myVPC" {
  cidr_block           = var.myVPC_cidr
  instance_tenancy     = "default"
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

# 퍼블릭 서브넷 3개 생성
resource "aws_subnet" "myPubSN" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.myVPC.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = true

  tags = merge(var.myPubSN_tag, {
    Name = "${var.myPubSN_tag["Name"]}-${each.key}"
  })
}

# 서브넷별 퍼블릭 라우팅 테이블 생성
resource "aws_route_table" "myPubRT" {
  for_each = var.public_subnets

  vpc_id = aws_vpc.myVPC.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.myIGW.id
  }

  tags = merge(var.myPubRT_tag, {
    Name = "${var.myPubRT_tag["Name"]}-${each.key}"
  })
}

# 각 퍼블릭 서브넷을 같은 키의 라우팅 테이블에 연결
resource "aws_route_table_association" "myPubRTassoc" {
  for_each = var.public_subnets

  subnet_id      = aws_subnet.myPubSN[each.key].id
  route_table_id = aws_route_table.myPubRT[each.key].id
}

moved {
  from = aws_subnet.myPubSN
  to   = aws_subnet.myPubSN["a"]
}

moved {
  from = aws_route_table.myPubRT
  to   = aws_route_table.myPubRT["a"]
}

moved {
  from = aws_route_table_association.myPubRTassoc
  to   = aws_route_table_association.myPubRTassoc["a"]
}
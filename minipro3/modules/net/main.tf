# 사용 가능한 표준 가용 영역 조회
data "aws_availability_zones" "az" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

# VPC 생성
resource "aws_vpc" "main" {
  cidr_block           = "10.33.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name}-vpc"
  }
}

# Internet Gateway 생성 및 VPC 연결
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
}

# Public Subnet 2개 생성
resource "aws_subnet" "public" {
  count             = 2
  vpc_id            = aws_vpc.main.id
  availability_zone = data.aws_availability_zones.az.names[count.index]
  cidr_block        = cidrsubnet(aws_vpc.main.cidr_block, 8, count.index + 1)

  tags = {
    Name = "${var.name}-pub-${count.index + 1}"
  }
}

# Public Routing Table 생성
resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

# Public Subnet과 Routing Table 연결
resource "aws_route_table_association" "public" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.rt.id
}

# ALB Security Group 생성
resource "aws_security_group" "alb" {
  name_prefix = "${var.name}-alb-"
  vpc_id      = aws_vpc.main.id
}

# ECS Security Group 생성
resource "aws_security_group" "web" {
  name_prefix = "${var.name}-web-"
  vpc_id      = aws_vpc.main.id
}

# 기존 단일 보안 그룹 규칙을 for_each 구조로 이전
moved {
  from = aws_vpc_security_group_ingress_rule.user
  to   = aws_vpc_security_group_ingress_rule.user["121.160.42.202/32"]
}

# ALB Inbound 설정
# 등록된 공인 IP 개수만큼 HTTP 접근 규칙 생성
resource "aws_vpc_security_group_ingress_rule" "user" {
  for_each = var.client_cidrs

  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

# ALB Outbound 설정
# ALB에서 ECS로 TCP 8080 통신 허용
resource "aws_vpc_security_group_egress_rule" "alb" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.web.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

# ECS Inbound 설정
# ALB Security Group에서만 TCP 8080 접근 허용
resource "aws_vpc_security_group_ingress_rule" "web" {
  security_group_id            = aws_security_group.web.id
  referenced_security_group_id = aws_security_group.alb.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

# ECS Outbound 설정
# ECR 이미지 Pull 및 CloudWatch 로그 전송용 HTTPS 허용
resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}
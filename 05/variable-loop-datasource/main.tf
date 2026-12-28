# Provider 설정
provider "aws" {
  region = var.region
}

# VPC 생성
resource "aws_vpc" "main" {
  cidr_block       = var.vpc_cidr
  instance_tenancy = "default"

  tags = {
    Name     = "Main"
    Location = "Ohio"
  }
}

# 가용 영역 개수만큼 Subnet 생성
resource "aws_subnet" "subnets" {
  count = length(data.aws_availability_zones.azs.names)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.vsubnet_cidr[count.index]
  availability_zone = data.aws_availability_zones.azs.names[count.index]

  tags = {
    Name = "Subnet-${count.index + 1}"
  }
}
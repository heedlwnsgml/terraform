variable "region" {
  default = "us-east-2"
}

variable "vpc_cidr" {
  default = "190.160.0.0/16"
}

variable "vsubnet_cidr" {
  type = list(string)

  default = [
    "190.160.1.0/24",
    "190.160.2.0/24",
    "190.160.3.0/24"
  ]
}

# 사용 가능한 가용 영역 조회
data "aws_availability_zones" "azs" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}
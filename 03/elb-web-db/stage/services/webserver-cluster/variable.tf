##################################################
# 1. AWS Provider
##################################################

# AWS Region 설정
variable "aws_region" {
  type    = string
  default = "us-east-2"
}


##################################################
# 2. Web Server
##################################################

# EC2 Web Server HTTP 포트
variable "server_port" {
  type    = number
  default = 8080
}

# EC2 Instance Type
variable "instance_type" {
  type    = string
  default = "t3.micro"
}


##################################################
# 3. Security Group
##################################################

# ALB Inbound Source CIDR
# 모든 IPv4 주소에서 HTTP 접근 허용
variable "client_cidr" {
  type    = string
  default = "0.0.0.0/0"
}


##################################################
# 4. S3 Remote State
##################################################

# MySQL Terraform State가 저장된 S3 Bucket
variable "remote_bucket" {
  type    = string
  default = "mybucket-ljh-1228"
}

# MySQL Terraform State 파일 경로
variable "remote_key" {
  type    = string
  default = "stage/data-stores/mysql/db.tfstate"
}


##################################################
# 5. Application Load Balancer
##################################################

# ALB 이름
variable "alb_name" {
  type    = string
  default = "myALB"
}

# Target Group 이름
variable "target_group_name" {
  type    = string
  default = "myALB-TG"
}

# ALB Listener HTTP 포트
variable "alb_port" {
  type    = number
  default = 80
}


##################################################
# 6. Auto Scaling Group
##################################################

# 최소 인스턴스 개수
variable "asg_min" {
  type    = number
  default = 2
}

# 최대 인스턴스 개수
variable "asg_max" {
  type    = number
  default = 10
}

# 희망 인스턴스 개수
variable "asg_desired" {
  type    = number
  default = 2
}

# ASG 및 ASG에서 생성되는 EC2의 태그 설정
variable "asg_tag" {
  type = object({
    key                 = string
    value               = string
    propagate_at_launch = bool
  })

  default = {
    key                 = "Name"
    value               = "myASG"
    propagate_at_launch = true
  }
}

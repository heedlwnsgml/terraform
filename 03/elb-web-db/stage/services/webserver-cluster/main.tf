##################################################
# Terraform Remote State - Web Server Cluster
##################################################
# 1. AWS Provider 설정
# 2. S3 Backend 설정
# 3. Default VPC 및 Default Subnet 조회
# 4. Security Group 생성
# 5. MySQL Remote State 조회
# 6. AMI Data Source 설정
# 7. Launch Template 생성
# 8. Target Group 생성
# 9. Application Load Balancer 생성
# 10. ALB Listener 생성
# 11. ALB Listener Rule 생성
# 12. Auto Scaling Group 생성
##################################################


##################################################
# 1. AWS Provider 설정
##################################################

provider "aws" {
  region = var.aws_region
}


##################################################
# 2. S3 Backend 설정
##################################################

# Terraform State 원격 저장 및 잠금 설정
# encrypt      : State 및 잠금 파일 서버 측 암호화
# use_lockfile : S3 자체 State 잠금 기능 사용
# Backend 내부에서는 var.변수명 사용 불가능

terraform {
  backend "s3" {
    bucket       = "mybucket-ljh-1228"
    key          = "stage/services/webserver-cluster/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}


##################################################
# 3. Default VPC 및 Default Subnet 조회
##################################################

# Default VPC 조회
data "aws_vpc" "default" {
  default = true
}

# Default VPC에 속한 AZ별 Default Subnet 조회
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}


##################################################
# 4. Security Group 생성
##################################################

# 1) ALB Security Group 생성
resource "aws_security_group" "myALB-SG" {
  name_prefix = "lab03-alb-"
  vpc_id      = data.aws_vpc.default.id
}

# 2) EC2 Security Group 생성
resource "aws_security_group" "myInstanceSG" {
  name_prefix = "lab03-web-"
  vpc_id      = data.aws_vpc.default.id
}


# 3) ALB Inbound Rule 생성
# 클라이언트 -> ALB
# TCP 80 허용
resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.myALB-SG.id
  cidr_ipv4         = var.client_cidr
  ip_protocol       = "tcp"
  from_port         = var.alb_port
  to_port           = var.alb_port
}


# 4) ALB Outbound Rule 생성
# ALB -> EC2
# EC2 Security Group을 대상으로 TCP 8080 허용
resource "aws_vpc_security_group_egress_rule" "forward" {
  security_group_id            = aws_security_group.myALB-SG.id
  referenced_security_group_id = aws_security_group.myInstanceSG.id
  ip_protocol                  = "tcp"
  from_port                    = var.server_port
  to_port                      = var.server_port
}


# 5) EC2 Inbound Rule 생성
# ALB -> EC2
# ALB Security Group에서 들어오는 TCP 8080만 허용
resource "aws_vpc_security_group_ingress_rule" "web" {
  security_group_id            = aws_security_group.myInstanceSG.id
  referenced_security_group_id = aws_security_group.myALB-SG.id
  ip_protocol                  = "tcp"
  from_port                    = var.server_port
  to_port                      = var.server_port
}


# 6) EC2 Outbound Rule 생성
# httpd 패키지 설치 등을 위한 모든 아웃바운드 허용
resource "aws_vpc_security_group_egress_rule" "web" {
  security_group_id = aws_security_group.myInstanceSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}


##################################################
# 5. MySQL Remote State 조회
##################################################

# 기존 MySQL 프로젝트의 Terraform State 조회
# MySQL 프로젝트의 outputs.tf에 정의된 값 사용
#
# data.terraform_remote_state.myRemoteState.outputs.address
# data.terraform_remote_state.myRemoteState.outputs.port

data "terraform_remote_state" "myRemoteState" {
  backend = "s3"

  config = {
    bucket = var.remote_bucket
    key    = var.remote_key
    region = var.aws_region
  }
}


##################################################
# 6. AMI Data Source 설정
##################################################

# AWS Systems Manager Parameter Store를 통해
# Amazon Linux 2023 최신 표준 AMI ID 조회
# Architecture: x86_64

data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}


##################################################
# 7. Launch Template 생성
##################################################

# 기존 aws_launch_configuration 대신
# aws_launch_template 사용
#
# AMI           : Amazon Linux 2023
# Instance Type : t3.micro
# Security Group: myInstanceSG
# User Data     : user-data.sh

resource "aws_launch_template" "myLT" {
  name_prefix   = "lab03-"
  image_id      = data.aws_ssm_parameter.ami.value
  instance_type = var.instance_type

  # 네트워크 인터페이스 설정
  # Public IP 자동 할당 및 Security Group 연결
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.myInstanceSG.id]
  }

  # EC2 Instance Metadata Service 설정
  # IMDSv2 사용 강제
  metadata_options {
    http_tokens = "required"
  }

  # User Data 설정
  #
  # templatefile()   : 외부 파일에 Terraform 변수 전달
  # base64encode()   : Base64 인코딩
  # path.module      : 현재 모듈의 디렉터리 경로
  #
  # server_port : Web Server 포트
  # db_address  : Aurora Writer Endpoint
  # db_port     : Aurora MySQL 포트

  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    server_port = var.server_port
    db_address  = data.terraform_remote_state.myRemoteState.outputs.address
    db_port     = data.terraform_remote_state.myRemoteState.outputs.port
  }))
}


##################################################
# 8. Target Group 생성
##################################################

# ALB에서 EC2로 요청을 전달하기 위한 Target Group
# Protocol: HTTP
# Port    : 8080

resource "aws_lb_target_group" "myALB-TG" {
  name     = var.target_group_name
  port     = var.server_port
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.default.id

  # Health Check 설정
  # interval            : 검사 주기 15초
  # timeout             : 응답 대기 시간 3초
  # healthy_threshold   : 연속 2회 성공 시 정상
  # unhealthy_threshold : 연속 2회 실패 시 비정상
  # path                : 검사 대상 경로
  # matcher             : 정상 HTTP 응답 코드

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 15
    timeout             = 3
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}


##################################################
# 9. Application Load Balancer 생성
##################################################

# 인터넷 연결용 ALB 생성
# internal = false : 인터넷 연결용
# internal = true  : 내부 연결용

resource "aws_lb" "myALB" {
  name               = var.alb_name
  load_balancer_type = "application"
  internal           = false
  security_groups    = [aws_security_group.myALB-SG.id]
  subnets            = data.aws_subnets.default.ids
}


##################################################
# 10. ALB Listener 생성
##################################################

# 클라이언트의 HTTP 80 요청 수신
# Listener Rule과 일치하지 않을 경우 HTTP 404 반환

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.myALB.arn
  port              = var.alb_port
  protocol          = "HTTP"

  # 기본 동작 설정
  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "404: page not found"
      status_code  = "404"
    }
  }
}


##################################################
# 11. ALB Listener Rule 생성
##################################################

# 모든 일반 URI 경로에 대한 요청을 Target Group으로 전달
# 우선순위: 100

resource "aws_lb_listener_rule" "myALB-Listener-Rule" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 100

  # 요청 조건
  condition {
    path_pattern {
      values = ["/*"]
    }
  }

  # 조건과 일치하는 요청을 Target Group으로 전달
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.myALB-TG.arn
  }
}


##################################################
# 12. Auto Scaling Group 생성
##################################################

# 최소 EC2 개수: 2
# 최대 EC2 개수: 10
# 희망 EC2 개수: 2
# Health Check : ELB
# Health Check 유예 시간: 300초

resource "aws_autoscaling_group" "MyASG" {
  min_size                  = var.asg_min
  max_size                  = var.asg_max
  desired_capacity          = var.asg_desired
  vpc_zone_identifier       = data.aws_subnets.default.ids
  target_group_arns         = [aws_lb_target_group.myALB-TG.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300

  # Launch Template 연결
  # Terraform에서 관리하는 최신 버전 사용
  launch_template {
    id      = aws_launch_template.myLT.id
    version = aws_launch_template.myLT.latest_version
  }

  # ASG에서 생성하는 EC2에 태그 적용
  tag {
    key                 = var.asg_tag.key
    value               = var.asg_tag.value
    propagate_at_launch = var.asg_tag.propagate_at_launch
  }

  # Launch Template 변경 시 기존 EC2 순차 교체
  # 교체 작업 중 최소 50% 정상 인스턴스 유지
  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 50
    }
  }

  # 명시적 의존성 설정
  # ALB Listener Rule과 EC2 Outbound Rule 생성 후 ASG 생성
  depends_on = [
    aws_lb_listener_rule.myALB-Listener-Rule,
    aws_vpc_security_group_egress_rule.web
  ]
}
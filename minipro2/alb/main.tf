# ALB 보안 그룹 생성
resource "aws_security_group" "myALBSG" {
  name        = "${var.name}-SG"
  description = "Public HTTP to the ALB"
  vpc_id      = var.network.vpc_id

  tags = var.myALBSG_tag
}

# 인터넷에서 ALB로 HTTP 허용
resource "aws_vpc_security_group_ingress_rule" "myALBSG_in_80" {
  security_group_id = aws_security_group.myALBSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

# 두 퍼블릭 서브넷에 ALB 생성
resource "aws_lb" "myALB" {
  name               = var.name
  internal           = false
  load_balancer_type = "application"
  subnets            = var.network.public_subnet_ids
  security_groups    = [aws_security_group.myALBSG.id]

  tags = var.myALB_tag
}

# EC2 대상 그룹과 상태 확인 설정
resource "aws_lb_target_group" "myALB_TG" {
  name        = "${var.name}-TG"
  vpc_id      = var.network.vpc_id
  target_type = "instance"
  protocol    = "HTTP"
  port        = 80

  health_check {
    path    = "/healthz"
    matcher = "200"
  }

  tags = var.myALB_TG_tag
}

# HTTP 리스너에서 대상 그룹으로 전달
resource "aws_lb_listener" "myALB_listener" {
  load_balancer_arn = aws_lb.myALB.arn
  protocol          = "HTTP"
  port              = 80

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.myALB_TG.arn
  }

  tags = var.myALB_listener_tag
}

# ALB에서 웹 서버로 HTTP 요청과 상태 확인 허용
resource "aws_vpc_security_group_egress_rule" "myALBSG_out_80" {
  security_group_id            = aws_security_group.myALBSG.id
  referenced_security_group_id = var.web_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
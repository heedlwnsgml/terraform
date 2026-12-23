#################################
# ALB - TG(ASG)
#################################
# 작업 절차
# 0. Basic infra
# 1. TG + ALB
# * SG 생성
# * TG 생성
# * ALB 생성
# * LB listener 구성
# 2. LT + ASG
#################################

#
# 0. Basic infra
#
# * default vpc
# * default subnet(public subnet)
# 1) Default VPC
data "aws_vpc" "default" {
  default = true
}

# 2) Default subnet (public subnet)
data "aws_subnets" "default_sub" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}


# 1. TG + ALB
# 1) TG 생성
# * SG
resource "aws_security_group" "mySG_TG" {
  name        = "mySG_TG"
  description = "Allow HTTP - 80/tcp inbound traffic and all outbound traffic"
  vpc_id      = data.aws_vpc.default.id

  tags = var.mySG_TG_tag
}

resource "aws_vpc_security_group_ingress_rule" "mySG_TG_80" {
  security_group_id = aws_security_group.mySG_TG.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = var.http_port
  ip_protocol       = "tcp"
  to_port           = var.http_port

  tags = var.mySG_TG_80_tag
}

resource "aws_vpc_security_group_egress_rule" "mySG_TG_out" {
  security_group_id = aws_security_group.mySG_TG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports

  tags = var.mySG_TG_80_out
}

# * TG
resource "aws_lb_target_group" "myALB_TG" {
  name     = "myALB-TG"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.default.id
}

# 2) ALB 생성
# * ALB listener 구성
resource "aws_lb" "myALB" {
  name               = "myALB"
  internal           = false # 공인 IP 설정 true = 내부용 | false = 외부 연결
  load_balancer_type = "application"
  security_groups    = [aws_security_group.mySG_TG.id]
  subnets            = data.aws_subnets.default_sub.ids
}

resource "aws_lb_listener" "myALB_listener" {
  load_balancer_arn = aws_lb.myALB.arn
  port              = var.http_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.myALB_TG.arn
  }
}


# 2. LT + ASG
# * LT
#   - SG (위에 생성된 것으로 사용함)

# AMI : Amazon 2023 AMI
data "aws_ami" "amazon2023AMI" {

  most_recent = true

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*.0-kernel-6.18-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["137112412989"] # Canonical
}

#   - LT
# * ASG 생성
resource "aws_launch_template" "myLT" {
  name                   = "myLT"
  image_id               = data.aws_ami.amazon2023AMI.id
  instance_type          = var.myLT_instance_type
  key_name               = "mykeypair"
  vpc_security_group_ids = [aws_security_group.mySG_TG.id]

  user_data = filebase64("user_data.sh")
}

# Auto Scaling Group
resource "aws_autoscaling_group" "myASG" {
  name                      = "myASG"
  max_size                  = var.myASG_max
  min_size                  = var.myASG_min
  health_check_type         = "ELB"
  vpc_zone_identifier       = data.aws_subnets.default_sub.ids
  health_check_grace_period = 300

  target_group_arns = [aws_lb_target_group.myALB_TG.arn]
  depends_on        = [aws_lb_target_group.myALB_TG]

  launch_template {
    id      = aws_launch_template.myLT.id
    version = "$Latest"
  }

  tag {
    key                 = var.myASG_tag.key
    value               = var.myASG_tag.value
    propagate_at_launch = var.myASG_tag.propagate_at_launch
  }
}


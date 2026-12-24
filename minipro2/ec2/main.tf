# Amazon Linux 2023 AMI 조회
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.*-x86_64"]
  }
}

# EC2 보안 그룹 생성
resource "aws_security_group" "myWebSG" {
  name        = "myWebSG"
  description = "HTTP from the ALB"
  vpc_id      = var.network.vpc_id

  tags = var.myWebSG_tag
}

# ALB에서 EC2로 HTTP 허용
resource "aws_vpc_security_group_ingress_rule" "myWebSG_in_80" {
  security_group_id            = aws_security_group.myWebSG.id
  referenced_security_group_id = var.alb_security_group
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

# EC2 아웃바운드 트래픽 허용
resource "aws_vpc_security_group_egress_rule" "myWebSG_out" {
  security_group_id = aws_security_group.myWebSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# EC2가 사용할 IAM 역할 생성 <-- 사용할 사람이 개발자여서 넣은 것
resource "aws_iam_role" "myEC2Role" {
  name = "myEC2Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = var.myEC2Role_tag
}

# 지정된 Aurora 시크릿 조회 권한 부여
resource "aws_iam_role_policy" "read_database_secret" {
  name = "read-database-secret"
  role = aws_iam_role.myEC2Role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = var.database.secret_arn
    }]
  })
}

# EC2 인스턴스 프로파일 생성
resource "aws_iam_instance_profile" "myEC2Profile" {
  name = "myEC2Profile"
  role = aws_iam_role.myEC2Role.name

  tags = var.myEC2Profile_tag
}

# EC2 시작 템플릿 생성
resource "aws_launch_template" "myLT" {
  name                   = "myLT"
  image_id               = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.myWebSG.id]

  iam_instance_profile {
    name = aws_iam_instance_profile.myEC2Profile.name
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    config = jsonencode(var.database)
    php    = file("${path.module}/index.php")
  }))

  tag_specifications {
    resource_type = "instance"
    tags          = var.myEC2_tag
  }

  tags = var.myLT_tag
}

# 프라이빗 서브넷에서 EC2 2대를 유지하는 ASG 생성
resource "aws_autoscaling_group" "myASG" {
  name                      = var.name
  vpc_zone_identifier       = var.network.private_subnet_ids
  target_group_arns         = [var.target_group_arn]
  min_size                  = 2
  max_size                  = 2
  desired_capacity          = 2
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.myLT.id
    version = tostring(aws_launch_template.myLT.latest_version)
  }

  tag {
    key                 = "Name"
    value               = var.myASG_tag.Name
    propagate_at_launch = false
  }

  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 50
      instance_warmup        = 120
    }
  }

  depends_on = [
    aws_iam_role_policy.read_database_secret,
    aws_vpc_security_group_egress_rule.myWebSG_out
  ]
}
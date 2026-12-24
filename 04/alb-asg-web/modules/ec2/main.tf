# EC2 보안 그룹 생성
resource "aws_security_group" "mySG" {
  name        = "mySG"
  description = "EC2 web server security group"
  vpc_id      = var.net_out.vpc_id

  tags = var.mySG_tag
}

# ALB에서 들어오는 HTTP 요청 허용
resource "aws_vpc_security_group_ingress_rule" "mySG_in" {
  security_group_id            = aws_security_group.mySG.id
  referenced_security_group_id = var.alb_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

# 패키지 설치 등 EC2 아웃바운드 트래픽 허용
resource "aws_vpc_security_group_egress_rule" "mySG_out" {
  security_group_id = aws_security_group.mySG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Amazon Linux 2023 AMI 조회
data "aws_ami" "amazonAMI" {
  most_recent = true
  owners      = ["137112412989"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*.0-kernel-6.18-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# 각 퍼블릭 서브넷에 EC2 한 대씩 생성
resource "aws_instance" "myEC2" {
  for_each = var.subnet_keys

  ami                    = data.aws_ami.amazonAMI.id
  instance_type          = "t3.micro"
  subnet_id              = var.net_out.subnet_ids[each.key]
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.mySG.id]

  user_data = file("${path.module}/user_data.sh")

  depends_on = [aws_vpc_security_group_egress_rule.mySG_out]

  tags = merge(var.myEC2_tag, {
    Name = "${var.myEC2_tag["Name"]}-${each.key}"
  })
}

moved {
  from = aws_instance.myEC2
  to   = aws_instance.myEC2["a"]
}
resource "aws_security_group" "myALBSG" {
  name        = "myALB-SG"
  description = "Allow public HTTP traffic to the ALB"
  vpc_id      = var.net_out.vpc_id

  tags = {
    Name = "myALB-SG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "myALBSG_http" {
  security_group_id = aws_security_group.myALBSG.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_egress_rule" "myALBSG_to_ec2" {
  security_group_id            = aws_security_group.myALBSG.id
  referenced_security_group_id = var.ec2_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

resource "aws_lb" "myALB" {
  name               = "myALB"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.myALBSG.id]
  subnets            = values(var.net_out.subnet_ids)

  tags = {
    Name = "myALB"
  }
}

resource "aws_lb_target_group" "myTG" {
  name        = "myALB-TG"
  target_type = "instance"
  vpc_id      = var.net_out.vpc_id
  protocol    = "HTTP"
  port        = 80

  health_check {
    protocol = "HTTP"
    path     = "/"
    matcher  = "200"
  }
}

resource "aws_lb_listener" "myHTTP" {
  load_balancer_arn = aws_lb.myALB.arn
  protocol          = "HTTP"
  port              = 80

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.myTG.arn
  }
}

resource "aws_lb_target_group_attachment" "myEC2" {
  for_each = var.instance_ids

  target_group_arn = aws_lb_target_group.myTG.arn
  target_id        = each.value
  port             = 80
}
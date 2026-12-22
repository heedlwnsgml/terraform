provider "aws" {
  region = "us-east-2"
}

resource "aws_security_group" "allow_8080" {
  name        = var.security_group_name
  description = "Allow TLS inbound traffic and all outbound traffic"

  tags = {
    Name = "allow_8080"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_8080_http" {
  security_group_id = aws_security_group.allow_8080.id
  cidr_ipv4         = "0.0.0.0/0"
# [수정전] 
# from_port         = 8080
# to_port           = 8080
# [수정후]
  from_port         = var.server_port
  to_port           = var.server_port
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.allow_8080.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_instance" "myinstance" {
  ami                    = "ami-0f5fcdfbd140e4ab7"
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.allow_8080.id]

  user_data_replace_on_change = true
  user_data                   = <<-EOF
        #!/bin/bash
        echo "Hello World" > index.html
        nohup busybox httpd -f -p 8080 &
        EOF

  tags = {
    Name = "My-First-Instance"
  }
}

# 이 부분은 varisbles.tf 파일로 옮긴다.
# Input Variable
  #variable "security_group_name" {
  #  description = "The name of the security group"
#  type        = string
#  default     = "allow_8080"
#}

# 이 부분을 outputs.tf 파일로 옮긴다.
# Output Variable
#output "public_ip" {
#  description = "The public IP of the Instance"
#  value = aws_instance.myinstance.public_ip
#}
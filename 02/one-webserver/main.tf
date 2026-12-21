#
# ONE Web Server Configuration
#
####################
# 1) Security Group - 8080/tcp
# 2) EC2
####################

# 1) Security Group - 8080/tcp

resource "aws_security_group" "mysg" {
  name        = "mysg"
  description = "Allow 8080/tcp inbound traffic and all outbound traffic"

  tags = {
    Name = "mysg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_8080" {
  security_group_id = aws_security_group.mysg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 8080
  ip_protocol       = "tcp"
  to_port           = 8080
}

resource "aws_vpc_security_group_ingress_rule" "allow_22" {
  security_group_id = aws_security_group.mysg.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "allow_all" {
  security_group_id = aws_security_group.mysg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

# 2) EC2
# * Ubuntu 26.04 LTS
# * user_data
resource "aws_instance" "myinstance" {
  ami                    = "ami-03a112ae6a20795ec"
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.mysg.id]
  key_name               = "mykeypair"

  user_data_replace_on_change = true
  user_data                   = <<-EOF
    #!/bin/bash
    echo 'Hello' > index.html
    nohup busybox httpd -f -p 8080 &
  EOF  

  tags = {
    Name = "myinstance"
  }
}

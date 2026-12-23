variable "aws_region" {
  default = "us-east-2"
}

variable "http_port" {
  default = 80
}

variable "mySG_TG_tag" {
  default = {
    Name = "mySG_TG"
  }
}

variable "mySG_TG_80_tag" {
  default = {
    Name = "mySG_TG_80"
  }
}

variable "mySG_TG_80_out" {
  default = {
    Name = "mySG_TG_out"
  }
}

variable "myLT_instance_type" {
  default = "t3.micro"
}

variable "myASG_min" {
  default = 2
}

variable "myASG_max" {
  default = 2
}

variable "myASG_tag" {
  default = {
    key                 = "Name"
    value               = "myASG"
    propagate_at_launch = true
  }
}
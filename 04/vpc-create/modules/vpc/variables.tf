variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

variable "vpc_tag" {
  default = {
    Name = "myVPC"
  }
}

variable "IGW_tag" {
  default = {
    Name = "myIGW"
  }
}

variable "myPubSN_cidr" {
  default = "10.0.1.0/24"
}

variable "myPubSN_tag" {
  default = {
    Name = "myPubSN"
  }
}

variable "myPubRT_tag" {
  default = {
    Name = "myPubRT"
  }
}
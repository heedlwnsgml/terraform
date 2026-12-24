variable "myVPC_tag" {
  default = {
    Name = "myVPC"
  }
}

variable "myIGW_tag" {
  default = {
    Name = "myIGW"
  }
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

variable "myVPC_cidr" {
  default = "10.0.0.0/16"
}

variable "myPubSN_cidr" {
  default = "10.0.1.0/24"
}
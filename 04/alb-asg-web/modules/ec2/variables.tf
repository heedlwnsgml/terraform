variable "net_out" {
  type = object({
    vpc_id    = string
    subnet_id = string
  })
}

variable "mySG_tag" {
  default = {
    Name = "mySG"
  }
}

variable "myEC2_tag" {
  default = {
    Name = "myEC2"
  }
}
variable "mysg_tag" {
  default = {
    Name = "myVPCSG"
  }
}

variable "network" {
  type = object({
    vpc_id    = string
    subnet_id = string
  })
}
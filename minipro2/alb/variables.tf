variable "name" {
  type    = string
  default = "myALB"
}

variable "network" {
  type = object({
    vpc_id            = string
    public_subnet_ids = list(string)
  })
}

variable "web_security_group_id" {
  type = string
}

variable "myALBSG_tag" {
  type    = map(string)
  default = { Name = "myALB-SG" }
}

variable "myALB_tag" {
  type    = map(string)
  default = { Name = "myALB" }
}

variable "myALB_TG_tag" {
  type    = map(string)
  default = { Name = "myALB-TG" }
}

variable "myALB_listener_tag" {
  type    = map(string)
  default = { Name = "myALB-listener" }
}
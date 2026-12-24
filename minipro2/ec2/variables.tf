variable "name" {
  type    = string
  default = "myASG"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "network" {
  type = object({
    vpc_id             = string
    private_subnet_ids = list(string)
  })
}

variable "alb_security_group" {
  type = string
}

variable "target_group_arn" {
  type = string
}

variable "database" {
  type = object({
    host       = string
    port       = number
    database   = string
    secret_arn = string
  })
}

variable "myWebSG_tag" {
  type    = map(string)
  default = { Name = "myWebSG" }
}

variable "myEC2Role_tag" {
  type    = map(string)
  default = { Name = "myEC2Role" }
}

variable "myEC2Profile_tag" {
  type    = map(string)
  default = { Name = "myEC2Profile" }
}

variable "myEC2_tag" {
  type    = map(string)
  default = { Name = "myEC2" }
}

variable "myLT_tag" {
  type    = map(string)
  default = { Name = "myLT" }
}

variable "myASG_tag" {
  type    = map(string)
  default = { Name = "myASG" }
}
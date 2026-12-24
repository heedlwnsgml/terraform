variable "name" {
  type    = string
  default = "myaurora"
}

variable "instance_type" {
  type    = string
  default = "db.t4g.medium"
}

variable "network" {
  type = object({
    vpc_id             = string
    private_subnet_ids = list(string)
    availability_zones = list(string)
  })
}

variable "web_security_group_id" {
  type = string
}

variable "myDBSG_tag" {
  type    = map(string)
  default = { Name = "myDBSG" }
}

variable "myDBSubnetGroup_tag" {
  type    = map(string)
  default = { Name = "myDBSubnetGroup" }
}

variable "myDBParamGroup_tag" {
  type    = map(string)
  default = { Name = "myDBParamGroup" }
}

variable "myAurora_tag" {
  type    = map(string)
  default = { Name = "myAurora" }
}

variable "myDB1_tag" {
  type    = map(string)
  default = { Name = "myDB1" }
}

variable "myDB2_tag" {
  type    = map(string)
  default = { Name = "myDB2" }
}
variable "myVPC_tag" {
  type    = map(string)
  default = { Name = "myVPC" }
}

variable "myIGW_tag" {
  type    = map(string)
  default = { Name = "myIGW" }
}

variable "myPubSN_tag" {
  type    = map(string)
  default = { Name = "myPubSN" }
}

variable "myPriSN_tag" {
  type    = map(string)
  default = { Name = "myPriSN" }
}

variable "myPubRT_tag" {
  type    = map(string)
  default = { Name = "myPubRT" }
}

variable "myEIP_tag" {
  type    = map(string)
  default = { Name = "myEIP" }
}

variable "myNATGW_tag" {
  type    = map(string)
  default = { Name = "myNAT-GW" }
}

variable "myPriRT_tag" {
  type    = map(string)
  default = { Name = "myPriRT" }
}
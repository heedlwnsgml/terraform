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

variable "myPubRT_tag" {
  type    = map(string)
  default = { Name = "myPubRT" }
}

variable "myVPC_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Public subnet CIDRs and Availability Zones keyed by name"

  type = map(object({
    cidr = string
    az   = string
  }))
}
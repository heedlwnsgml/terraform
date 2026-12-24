variable "net_out" {
  description = "VPC ID and public subnet IDs for the EC2 instances"

  type = object({
    vpc_id     = string
    subnet_ids = map(string)
  })
}

variable "subnet_keys" {
  description = "Subnet keys used to create one EC2 instance per subnet"
  type        = set(string)
}

variable "alb_security_group_id" {
  description = "ALB security group allowed to reach the web servers"
  type        = string
}

variable "key_name" {
  description = "Name of the EC2 key pair"
  type        = string
}

variable "mySG_tag" {
  type    = map(string)
  default = { Name = "mySG" }
}

variable "myEC2_tag" {
  type    = map(string)
  default = { Name = "myEC2" }
}
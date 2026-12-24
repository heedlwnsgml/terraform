variable "net_out" {
  description = "VPC and public subnets for the ALB"

  type = object({
    vpc_id     = string
    subnet_ids = map(string)
  })
}

variable "ec2_security_group_id" {
  description = "Security group ID of the EC2 web servers"
  type        = string
}

variable "instance_ids" {
  description = "EC2 instance IDs keyed by subnet label"
  type        = map(string)
}
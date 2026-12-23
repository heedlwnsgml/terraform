# AWS Region
variable "aws_region" {
  default = "us-east-2"
}

# VPC
variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

variable "vpc_tags" {
  default = {
    Name = "myVPC"
  }
}

# Internet Gateway
variable "IGW_tags" {
  default = {
    Name = "myIGW"
  }
}

# Public Subnet
variable "myPubSN_cidr" {
  default = "10.0.1.0/24"
}

variable "myPubSN_tags" {
  default = {
    Name = "myPubSN"
  }
}

# Routing Table
variable "all_cidr" {
  default = "0.0.0.0/0"
}

variable "myPubRT_tags" {
  default = {
    Name = "myPubRT"
  }
}

# Security Group
variable "mySG_name" {
  default = "mySG"
}

variable "mySG_description" {
  default = "Allow all inbound and outbound traffic"
}

variable "mySG_tags" {
  default = {
    Name = "mySG"
  }
}

# AMI Data Source
variable "ami_name" {
  default = ["al2023-ami-2023.*.0-kernel-6.18-x86_64"]
}

variable "ami_virtualization_type" {
  default = ["hvm"]
}

variable "ami_owners" {
  default = ["137112412989"]
}

# SSH Key Pair
variable "key_name" {
  default = "developer-key"
}

variable "public_key" {
  default = "~/.ssh/id_ed25519.pub"
}

# EC2 Instance
variable "instance_type" {
  default = "t3.micro"
}

variable "myDEVEC2_tags" {
  default = {
    Name = "myDEVEC2"
  }
}

# User Data
variable "user_data_file" {
  default = "user_data.sh"
}

# SSH Configuration
variable "ssh_user" {
  default = "ec2-user"
}

variable "identityfile" {
  default = "~/.ssh/id_ed25519"
}
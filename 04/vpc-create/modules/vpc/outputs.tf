output "network" {
  description = "VPC ID와 퍼블릭 서브넷 ID"

  value = {
    vpc_id    = aws_vpc.myVPC.id
    subnet_id = aws_subnet.myPubSN.id
  }
}

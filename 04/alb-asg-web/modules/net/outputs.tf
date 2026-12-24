output "net_out" {
  value = {
    vpc_id    = aws_vpc.myVPC.id
    subnet_id = aws_subnet.myPubSN.id
  }
}
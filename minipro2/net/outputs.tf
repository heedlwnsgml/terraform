output "network" {
  value = {
    vpc_id             = aws_vpc.myVPC.id
    public_subnet_ids  = values(aws_subnet.myPubSN)[*].id
    private_subnet_ids = values(aws_subnet.myPriSN)[*].id
    availability_zones = values(local.zones)[*].az
  }

  depends_on = [
    aws_route_table_association.myPubRTassoc,
    aws_route_table_association.myPriRTassoc
  ]
}
output "net_out" {
  description = "VPC ID and public subnet IDs keyed by name"

  value = {
    vpc_id = aws_vpc.myVPC.id
    subnet_ids = {
      for key, subnet in aws_subnet.myPubSN : key => subnet.id
    }
  }

  depends_on = [aws_route_table_association.myPubRTassoc]
}

output "public_subnet_config" {
  description = "Public subnet configuration with keys known during planning"
  value       = var.public_subnets
}
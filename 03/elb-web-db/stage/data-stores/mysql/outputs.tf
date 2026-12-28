output "address" {
  value = aws_rds_cluster.mydb.endpoint
}
output "port" {
  value = aws_rds_cluster.mydb.port
}

output "security_group_id" {
  value = aws_security_group.myDBSG.id
}

output "connection" {
  value = {
    host       = aws_rds_cluster.myAurora.endpoint
    port       = aws_rds_cluster.myAurora.port
    database   = aws_rds_cluster.myAurora.database_name
    secret_arn = aws_rds_cluster.myAurora.master_user_secret[0].secret_arn
  }

  depends_on = [aws_rds_cluster_instance.myDB1]
}

output "reader_endpoint" {
  value = aws_rds_cluster.myAurora.reader_endpoint
}
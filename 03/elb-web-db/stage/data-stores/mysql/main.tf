provider "aws" {
  region = "us-east-2"
}
resource "aws_rds_cluster" "mydb" {
  cluster_identifier = "auroracluster"
  engine             = "aurora-mysql"
  engine_version     = "5.7.mysql_aurora.2.11.6"
  availability_zones = ["us-east-2a", "us-east-2b", "us-east-2c"]
  database_name      = "mydb"
  master_username    = var.user_name
  master_password    = var.user_passwd

  skip_final_snapshot = true
}

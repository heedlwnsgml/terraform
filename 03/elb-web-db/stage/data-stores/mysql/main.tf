provider "aws" {
  region = "us-east-2"
}

# Terraform State 원격 저장 및 잠금 설정
terraform {
  backend "s3" {
    bucket       = "mybucket-ljh-1228"
    key          = "stage/data-stores/mysql/db.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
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


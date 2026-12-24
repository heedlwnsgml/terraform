# Aurora 보안 그룹 생성
resource "aws_security_group" "myDBSG" {
  name        = "myDBSG"
  description = "MySQL from the web security group"
  vpc_id      = var.network.vpc_id

  tags = var.myDBSG_tag
}

# 프라이빗 서브넷 2개를 DB 서브넷 그룹으로 묶기
resource "aws_db_subnet_group" "myDBSubnetGroup" {
  name       = "mydb-subnet-group"
  subnet_ids = var.network.private_subnet_ids

  tags = var.myDBSubnetGroup_tag
}

# Aurora MySQL의 TLS 연결 강제
resource "aws_rds_cluster_parameter_group" "myDBParamGroup" {
  name   = "${var.name}-mysql8"
  family = "aurora-mysql8.0"

  parameter {
    name  = "require_secure_transport"
    value = "ON"
  }

  tags = var.myDBParamGroup_tag
}

# Aurora MySQL 클러스터 생성
resource "aws_rds_cluster" "myAurora" {
  cluster_identifier              = var.name
  engine                          = "aurora-mysql"
  engine_version                  = "8.0.mysql_aurora.3.10.3"
  database_name                   = "webapp"
  master_username                 = "dbadmin"
  manage_master_user_password     = true
  storage_encrypted               = true
  db_subnet_group_name            = aws_db_subnet_group.myDBSubnetGroup.name
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.myDBParamGroup.name
  vpc_security_group_ids          = [aws_security_group.myDBSG.id]

  # 실습 리소스 정리 시 최종 스냅샷을 생략한다.
  skip_final_snapshot = true

  tags = var.myAurora_tag
}

# 첫 번째 AZ에 초기 Writer 생성
resource "aws_rds_cluster_instance" "myDB1" {
  identifier           = "mydb-1"
  cluster_identifier   = aws_rds_cluster.myAurora.id
  engine               = aws_rds_cluster.myAurora.engine
  engine_version       = aws_rds_cluster.myAurora.engine_version
  db_subnet_group_name = aws_db_subnet_group.myDBSubnetGroup.name
  instance_class       = var.instance_type
  availability_zone    = var.network.availability_zones[0]
  publicly_accessible  = false

  tags = var.myDB1_tag
}

# 두 번째 AZ에 초기 Reader 생성
resource "aws_rds_cluster_instance" "myDB2" {
  identifier           = "mydb-2"
  cluster_identifier   = aws_rds_cluster.myAurora.id
  engine               = aws_rds_cluster.myAurora.engine
  engine_version       = aws_rds_cluster.myAurora.engine_version
  db_subnet_group_name = aws_db_subnet_group.myDBSubnetGroup.name
  instance_class       = var.instance_type
  availability_zone    = var.network.availability_zones[1]
  publicly_accessible  = false

  depends_on = [aws_rds_cluster_instance.myDB1]

  tags = var.myDB2_tag
}

# 웹 서버에서 Aurora로 MySQL 접속 허용
resource "aws_vpc_security_group_ingress_rule" "myDBSG_in_3306" {
  security_group_id            = aws_security_group.myDBSG.id
  referenced_security_group_id = var.web_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}
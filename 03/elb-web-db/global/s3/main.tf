# Provider 설정
provider "aws" {
  region = "us-east-2"
}

# S3 버킷 생성
resource "aws_s3_bucket" "myTFstate" {
  bucket        = "mybucket-ljh-1228"
  force_destroy = false

  tags = {
    Name = "myTFstate"
  }
}

# S3 버킷 - 버전 관리 활성화
resource "aws_s3_bucket_versioning" "enabled" {
  bucket = aws_s3_bucket.myTFstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 버킷 - 서버 측 암호화 설정
resource "aws_s3_bucket_server_side_encryption_configuration" "default" {
  bucket = aws_s3_bucket.myTFstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 버킷 - 퍼블릭 액세스 차단
resource "aws_s3_bucket_public_access_block" "restrict_public_access" {
  bucket = aws_s3_bucket.myTFstate.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


# # Terraform State 원격 저장 및 잠금 설정
# terraform {
#   backend "s3" {
#     bucket       = "mybucket-ljh-1228"
#     key          = "global/s3/terraform.tfstate"
#     region       = "us-east-2"
#     encrypt      = true # State 파일 및 잠금 파일 서버 측 암호화
#     use_lockfile = true # State 파일 동시 수정 방지
#   }
# }
# CI 이미지 태그는 덮어쓰기 금지
resource "aws_ecr_repository" "app" {
  name                 = var.name
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false
  image_scanning_configuration { scan_on_push = true }
  encryption_configuration { encryption_type = "AES256" }
}

# 파이프라인 전용 아티팩트 버킷
resource "aws_s3_bucket" "art" {
  bucket_prefix = "${var.name}-art-"
  force_destroy = false
}
resource "aws_s3_bucket_public_access_block" "block" {
  bucket                  = aws_s3_bucket.art.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
resource "aws_s3_bucket_server_side_encryption_configuration" "enc" {
  bucket = aws_s3_bucket.art.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}
resource "aws_s3_bucket_lifecycle_configuration" "expiry" {
  bucket = aws_s3_bucket.art.id
  rule {
    id     = "expire-builds"
    status = "Enabled"
    filter {}
    expiration { days = 7 }
  }
}

output "info" {
  value = {
    repo       = aws_ecr_repository.app.name
    url        = aws_ecr_repository.app.repository_url
    arn        = aws_ecr_repository.app.arn
    bucket     = aws_s3_bucket.art.id
    bucket_arn = aws_s3_bucket.art.arn
  }
  depends_on = [
    aws_s3_bucket_public_access_block.block,
    aws_s3_bucket_server_side_encryption_configuration.enc
  ]
}

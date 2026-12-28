output "s3_bucket_arn" {
  value       = aws_s3_bucket.myTFstate.arn
  description = "The ARN of the S3 bucket"
}

output "s3_bucket_id" {
  value       = aws_s3_bucket.myTFstate.id
  description = "The ARN of the S3 bucket"
}

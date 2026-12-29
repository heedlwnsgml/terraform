resource "aws_cloudwatch_log_group" "ci" {
  name              = "/aws/codebuild/${var.name}"
  retention_in_days = 3
}
# 지정 버킷과 저장소에만 쓰기 허용
resource "aws_iam_role_policy" "ci" {
  role = aws_iam_role.this.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.ci.arn}:*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation", "s3:GetBucketVersioning", "s3:GetBucketAcl"]
        Resource = var.storage.bucket_arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject"]
        Resource = "${var.storage.bucket_arn}/*"
      },
      { Effect = "Allow", Action = "ecr:GetAuthorizationToken", Resource = "*" },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:DescribeImageScanFindings",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = var.storage.arn
      }
    ]
  })
}

# Docker 빌드 작업은 신뢰한 브랜치에만 연결
resource "aws_codebuild_project" "ci" {
  name          = var.name
  service_role  = aws_iam_role.this.arn
  build_timeout = 10
  source {
    type      = "CODEPIPELINE"
    buildspec = "minipro3/buildspec.yml"
  }
  artifacts { type = "CODEPIPELINE" }
  environment {
    compute_type    = "BUILD_GENERAL1_SMALL"
    image           = "aws/codebuild/standard:7.0"
    type            = "LINUX_CONTAINER"
    privileged_mode = true
    environment_variable {
      name  = "IMAGE_REPO"
      value = var.storage.url
    }
  }
  logs_config {
    cloudwatch_logs {
      group_name = aws_cloudwatch_log_group.ci.name
      status     = "ENABLED"
    }
  }
  depends_on = [aws_iam_role_policy.ci]
}

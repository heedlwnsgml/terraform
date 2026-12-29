# 서비스별 신뢰 정책
resource "aws_iam_role" "this" {
  name_prefix = "${var.name}-ci-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "codebuild.amazonaws.com" }
    }]
  })
}

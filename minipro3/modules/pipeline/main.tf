data "aws_region" "current" {}
# 소스 연결, 아티팩트, 지정 빌드 프로젝트 권한
resource "aws_iam_role_policy" "flow" {
  role = aws_iam_role.this.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["codeconnections:UseConnection", "codestar-connections:UseConnection"]
        Resource = var.connection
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
      {
        Effect   = "Allow"
        Action   = ["codebuild:BatchGetBuilds", "codebuild:StartBuild"]
        Resource = var.build_arn
      }
    ]
  })
}
# 서비스가 준비된 뒤 CD 권한만 추가
resource "aws_iam_role_policy" "cd" {
  count = var.deploy ? 1 : 0
  role  = aws_iam_role.this.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecs:DescribeTaskDefinition", "ecs:RegisterTaskDefinition"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["ecs:DescribeServices", "ecs:UpdateService"]
        Resource = var.service.arn
      },
      {
        Effect   = "Allow"
        Action   = "ecs:TagResource"
        Resource = "arn:aws:ecs:${data.aws_region.current.region}:*:task-definition/${var.name}:*"
        Condition = {
          StringEquals = { "ecs:CreateAction" = "RegisterTaskDefinition" }
        }
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = var.service.role
        Condition = {
          StringEquals = { "iam:PassedToService" = "ecs-tasks.amazonaws.com" }
        }
      }
    ]
  })
}
resource "aws_codepipeline" "flow" {
  name           = var.name
  role_arn       = aws_iam_role.this.arn
  pipeline_type  = "V2"
  execution_mode = "QUEUED"
  artifact_store {
    location = var.storage.bucket
    type     = "S3"
  }
  # 모노레포에서 앱과 빌드 정의의 변경만 자동 감지
  trigger {
    provider_type = "CodeStarSourceConnection"
    git_configuration {
      source_action_name = "GitHub"
      push {
        branches { includes = [var.branch] }
        file_paths { includes = ["minipro3/app/**", "minipro3/buildspec.yml"] }
      }
    }
  }
  stage {
    name = "Source"
    action {
      name             = "GitHub"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["SourceZip"]
      configuration = {
        ConnectionArn        = var.connection
        FullRepositoryId     = var.repo
        BranchName           = var.branch
        OutputArtifactFormat = "CODE_ZIP"
      }
    }
  }
  stage {
    name = "CI"
    action {
      name             = "BuildTestPush"
      namespace        = "BuildVars"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["SourceZip"]
      output_artifacts = ["ImageDefinition"]
      configuration    = { ProjectName = var.name }
    }
  }
  dynamic "stage" {
    for_each = var.deploy ? [var.service] : []
    content {
      name = "CD"
      action {
        name            = "DeployECS"
        category        = "Deploy"
        owner           = "AWS"
        provider        = "ECS"
        version         = "1"
        input_artifacts = ["ImageDefinition"]
        configuration = {
          ClusterName       = stage.value.cluster
          ServiceName       = stage.value.service
          FileName          = "imagedefinitions.json"
          DeploymentTimeout = "15"
        }
      }
    }
  }
  depends_on = [aws_iam_role_policy.flow, aws_iam_role_policy.cd]
}

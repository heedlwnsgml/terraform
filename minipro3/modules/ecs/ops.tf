variable "monitor" { type = bool }
variable "scale" { type = bool }
variable "email" { type = string }

# CloudWatch 지표 차원
locals {
  lb      = aws_lb.web.arn_suffix
  tg      = aws_lb_target_group.web.arn_suffix
  cluster = aws_ecs_cluster.app.name
  svc     = aws_ecs_service.app.name
  metrics = [
    ["AWS/ECS", "CPUUtilization", "ClusterName", local.cluster,
    "ServiceName", local.svc],
    ["AWS/ECS", "MemoryUtilization", "ClusterName", local.cluster,
    "ServiceName", local.svc],
    ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", local.lb],
    ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", "LoadBalancer", local.lb],
    ["AWS/ApplicationELB", "UnHealthyHostCount", "LoadBalancer", local.lb,
    "TargetGroup", local.tg],
    ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", local.lb]
  ]
}
# 2열 대시보드
resource "aws_cloudwatch_dashboard" "web" {
  count          = var.monitor ? 1 : 0
  dashboard_name = var.name
  dashboard_body = jsonencode({
    widgets = [for i, m in local.metrics : {
      type   = "metric"
      x      = (i % 2) * 12
      y      = floor(i / 2) * 6
      width  = 12
      height = 6
      properties = {
        title   = m[1]
        metrics = [m]
        period  = 60
        stat    = i == 4 ? "Maximum" : i >= 3 ? "Sum" : "Average"
        region  = data.aws_region.current.region
      }
    }]
  })
}

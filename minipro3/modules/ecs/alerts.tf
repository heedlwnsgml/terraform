# 비정상 대상 발생 및 정상 복귀 통지
resource "aws_sns_topic" "ops" {
  count = var.monitor ? 1 : 0
  name  = "${var.name}-ops"
}
resource "aws_sns_topic_subscription" "mail" {
  count     = var.monitor && var.email != "" ? 1 : 0
  topic_arn = aws_sns_topic.ops[0].arn
  protocol  = "email"
  endpoint  = var.email
}
resource "aws_cloudwatch_metric_alarm" "bad" {
  count       = var.monitor ? 1 : 0
  alarm_name  = "${var.name}-unhealthy"
  namespace   = "AWS/ApplicationELB"
  metric_name = "UnHealthyHostCount"
  dimensions = {
    LoadBalancer = local.lb
    TargetGroup  = local.tg
  }
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 1
  evaluation_periods  = 1
  period              = 60
  statistic           = "Maximum"
  treat_missing_data  = "missing"
  alarm_actions       = [aws_sns_topic.ops[0].arn]
  ok_actions          = [aws_sns_topic.ops[0].arn]
}

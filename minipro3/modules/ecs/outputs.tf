output "info" {
  value = {
    cluster = aws_ecs_cluster.app.name
    service = aws_ecs_service.app.name
    arn     = aws_ecs_service.app.id
    role    = aws_iam_role.this.arn
    url     = "http://${aws_lb.web.dns_name}"
    tg      = aws_lb_target_group.web.arn
  }
}

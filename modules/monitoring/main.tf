# --- 1. TOPIC SNS & ABONNEMENT E-MAIL ---
resource "aws_sns_topic" "alerts" {
  name = "taskflow-${var.environment}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# --- 2. ALARME CLOUDWATCH (CPU ECS > 70%) ---
resource "aws_cloudwatch_metric_alarm" "ecs_high_cpu" {
  alarm_name          = "taskflow-${var.environment}-ecs-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 70
  alarm_description   = "Alerte lorsque le CPU moyen ECS depasse 70 pourcent"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_name
  }
}

# --- 3. DASHBOARD CLOUDWATCH CENTRALISE ---
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "TaskFlow-${var.environment}-Overview"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "ECS Fargate - Utilisation CPU & Memoire (${var.environment})"
          region  = var.aws_region
          stat    = "Average"
          period  = 60
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name],
            ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "RDS PostgreSQL - CPU & Connexions actives (${var.environment})"
          region  = var.aws_region
          stat    = "Average"
          period  = 60
          metrics = [
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", "taskflow-${var.environment}-db"],
            ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", "taskflow-${var.environment}-db"]
          ]
        }
      }
    ]
  })
}

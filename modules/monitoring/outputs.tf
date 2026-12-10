output "sns_topic_arn" {
  description = "ARN du topic SNS d'alerte"
  value       = aws_sns_topic.alerts.arn
}

output "dashboard_name" {
  description = "Nom du Dashboard CloudWatch"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

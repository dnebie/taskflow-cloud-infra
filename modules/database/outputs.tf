output "db_endpoint" {
  description = "Adresse de connexion RDS PostgreSQL"
  value       = aws_db_instance.postgres.endpoint
}

output "db_secret_arn" {
  description = "ARN du secret dans AWS Secrets Manager (utilisé par ECS Fargate)"
  value       = aws_secretsmanager_secret.db_credentials.arn
}

output "rds_security_group_id" {
  description = "ID du Security Group RDS"
  value       = aws_security_group.rds.id
}

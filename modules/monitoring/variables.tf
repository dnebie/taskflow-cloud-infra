variable "environment" {
  description = "Environnement (dev ou prod)"
  type        = string
}

variable "aws_region" {
  description = "Region AWS pour les widgets CloudWatch"
  type        = string
  default     = "eu-north-1"
}

variable "ecs_cluster_name" {
  description = "Nom du cluster ECS a surveiller"
  type        = string
}

variable "ecs_service_name" {
  description = "Nom du service ECS a surveiller"
  type        = string
}

variable "alert_email" {
  description = "Adresse e-mail recevant les alertes CloudWatch via SNS"
  type        = string
}

variable "environment" {
  description = "Environnement (dev ou prod)"
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "Sous-réseaux publics pour l'Application Load Balancer"
  type        = list(string)
}

variable "private_app_subnet_ids" {
  description = "Sous-réseaux privés pour les tâches ECS Fargate"
  type        = list(string)
}

variable "db_secret_arn" {
  description = "ARN du secret AWS Secrets Manager contenant les accès RDS"
  type        = string
}

variable "desired_count" {
  description = "Nombre initial de conteneurs ECS"
  type        = number
  default     = 2
}

variable "min_capacity" {
  description = "Nombre minimum de conteneurs (Auto-Scaling)"
  type        = number
  default     = 2
}

variable "max_capacity" {
  description = "Nombre maximum de conteneurs (Auto-Scaling)"
  type        = number
  default     = 4
}

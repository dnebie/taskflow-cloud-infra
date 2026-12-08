variable "environment" {
  description = "Environnement (dev ou prod)"
  type        = string
}

variable "vpc_id" {
  description = "ID du VPC"
  type        = string
}

variable "isolated_db_subnet_ids" {
  description = "Liste des sous-réseaux isolés pour RDS"
  type        = list(string)
}

variable "ecs_security_group_id" {
  description = "ID du Security Group des conteneurs ECS (autorisé à accéder au port 5432)"
  type        = string
  default     = ""
}

variable "instance_class" {
  description = "Taille de l'instance RDS"
  type        = string
  default     = "db.t3.micro"
}

variable "multi_az" {
  description = "Activer le déploiement Multi-AZ (true en prod, false en dev)"
  type        = bool
  default     = false
}

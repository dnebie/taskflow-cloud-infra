variable "environment" {
  description = "Environnement (dev ou prod)"
  type        = string
}

variable "vpc_cidr" {
  description = "Bloc CIDR du VPC"
  type        = string
}

variable "azs" {
  description = "Liste de 2 zones de disponibilité"
  type        = list(string)
}

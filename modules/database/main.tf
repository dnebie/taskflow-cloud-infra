# 1. Subnet Group dans les sous-réseaux isolés
resource "aws_db_subnet_group" "rds" {
  name       = "taskflow-${var.environment}-db-subnet-group"
  subnet_ids = var.isolated_db_subnet_ids

  tags = {
    Name        = "taskflow-${var.environment}-db-subnet-group"
    Environment = var.environment
  }
}

# 2. Security Group de la base de données (Port 5432 uniquement)
resource "aws_security_group" "rds" {
  name        = "taskflow-${var.environment}-rds-sg"
  description = "Autorise uniquement le trafic PostgreSQL depuis le VPC interne"
  vpc_id      = var.vpc_id

  ingress {
    description = "PostgreSQL depuis les sous-reseaux prives applicatifs"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["10.0.11.0/24", "10.0.12.0/24"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "taskflow-${var.environment}-rds-sg"
    Environment = var.environment
  }
}

# 3. Génération sécurisée du mot de passe maître
resource "random_password" "db_password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# 4. Stockage dans AWS Secrets Manager (Exigence clé de l'énoncé)
resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "taskflow/${var.environment}/rds-credentials"
  description             = "Identifiants PostgreSQL pour TaskFlow (${var.environment})"
  recovery_window_in_days = 0 # Suppression immédiate lors du terraform destroy en lab

  tags = {
    Name        = "taskflow-${var.environment}-db-secret"
    Environment = var.environment
  }
}

resource "aws_secretsmanager_secret_version" "db_credentials_val" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = "taskflow_admin"
    password = random_password.db_password.result
    engine   = "postgres"
    host     = aws_db_instance.postgres.address
    port     = 5432
    dbname   = "taskflowdb"
  })
}

# 5. Instance Amazon RDS PostgreSQL
resource "aws_db_instance" "postgres" {
  identifier             = "taskflow-${var.environment}-db"
  engine                 = "postgres"
  engine_version         = "16"
  instance_class         = var.instance_class
  allocated_storage      = 20
  storage_type           = "gp2"
  db_name                = "taskflowdb"
  username               = "taskflow_admin"
  password               = random_password.db_password.result
  db_subnet_group_name   = aws_db_subnet_group.rds.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  multi_az               = var.multi_az
  publicly_accessible    = false
  skip_final_snapshot    = true
  storage_encrypted      = true

  tags = {
    Name        = "taskflow-${var.environment}-rds"
    Environment = var.environment
  }
}

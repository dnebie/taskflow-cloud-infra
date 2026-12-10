terraform {
  backend "s3" {
    bucket       = "taskflow-tf-state-96dc12eb"
    key          = "env-prod/database/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = "eu-north-1"
}

# Lecture automatique des sorties du module networking depuis S3
data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = "taskflow-tf-state-96dc12eb"
    key    = "env-prod/networking/terraform.tfstate"
    region = "eu-north-1"
  }
}

module "database" {
  source = "../../../modules/database"

  environment            = "dev"
  vpc_id                 = data.terraform_remote_state.networking.outputs.vpc_id
  isolated_db_subnet_ids = data.terraform_remote_state.networking.outputs.isolated_db_subnet_ids
  instance_class         = "db.t3.micro"
  multi_az               = true
}

output "db_endpoint" {
  value = module.database.db_endpoint
}

output "db_secret_arn" {
  value = module.database.db_secret_arn
}

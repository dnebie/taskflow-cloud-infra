terraform {
  backend "s3" {
    bucket         = "taskflow-tf-state-96dc12eb"
    key            = "env-prod/networking/terraform.tfstate"
    region         = "eu-north-1"
    use_lockfile = true
    encrypt        = true
  }
}

provider "aws" {
  region = "eu-north-1"
}

module "networking" {
  source = "../../../modules/networking"

  environment = "prod"
  vpc_cidr    = "10.0.0.0/16"
  azs         = ["eu-north-1a", "eu-north-1b"]
}

output "vpc_id" {
  value = module.networking.vpc_id
}

output "public_subnet_ids" {
  value = module.networking.public_subnet_ids
}

output "private_app_subnet_ids" {
  value = module.networking.private_app_subnet_ids
}

output "isolated_db_subnet_ids" {
  value = module.networking.isolated_db_subnet_ids
}

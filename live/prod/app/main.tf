terraform {
  backend "s3" {
    bucket       = "taskflow-tf-state-96dc12eb"
    key          = "env-prod/app/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = "eu-north-1"
}

data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = "taskflow-tf-state-96dc12eb"
    key    = "env-prod/networking/terraform.tfstate"
    region = "eu-north-1"
  }
}

data "terraform_remote_state" "database" {
  backend = "s3"
  config = {
    bucket = "taskflow-tf-state-96dc12eb"
    key    = "env-prod/database/terraform.tfstate"
    region = "eu-north-1"
  }
}

module "app" {
  source = "../../../modules/app"

  environment            = "dev"
  vpc_id                 = data.terraform_remote_state.networking.outputs.vpc_id
  public_subnet_ids      = data.terraform_remote_state.networking.outputs.public_subnet_ids
  private_app_subnet_ids = data.terraform_remote_state.networking.outputs.private_app_subnet_ids
  db_secret_arn          = data.terraform_remote_state.database.outputs.db_secret_arn
  desired_count          = 2
  min_capacity           = 2
  max_capacity           = 10
}

output "alb_url" {
  value = module.app.alb_dns_name
}

output "ecs_cluster_name" {
  value = module.app.ecs_cluster_name
}

output "ecs_service_name" {
  value = module.app.ecs_service_name
}

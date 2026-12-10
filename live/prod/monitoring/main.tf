terraform {
  backend "s3" {
    bucket       = "taskflow-tf-state-96dc12eb"
    key          = "env-prod/monitoring/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
    encrypt      = true
  }
}

provider "aws" {
  region = "eu-north-1"
}

data "terraform_remote_state" "app" {
  backend = "s3"
  config = {
    bucket = "taskflow-tf-state-96dc12eb"
    key    = "env-prod/app/terraform.tfstate"
    region = "eu-north-1"
  }
}

module "monitoring" {
  source = "../../../modules/monitoring"

  environment      = "dev"
  aws_region       = "eu-north-1"
  ecs_cluster_name = data.terraform_remote_state.app.outputs.ecs_cluster_name
  ecs_service_name = data.terraform_remote_state.app.outputs.ecs_service_name
  alert_email      = "nebiehyacinthe@proton.me"
}

output "dashboard_name" {
  value = module.monitoring.dashboard_name
}

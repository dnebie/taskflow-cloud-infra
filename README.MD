# TaskFlow Cloud Infrastructure (AWS & Terraform)

[![Terraform CI - Format, Validate & Plan](https://github.com/dnebie/taskflow-cloud-infra/actions/workflows/terraform.yml/badge.svg)](https://github.com/dnebie/taskflow-cloud-infra/actions/workflows/terraform.yml)

Production-grade, modular **Infrastructure as Code (IaC)** provisioning a highly available, multi-tier containerized web application (**TaskFlow**) on **Amazon Web Services (`eu-north-1`)** using **Terraform** and **GitHub Actions**.

---

## Architecture Overview

![TaskFlow AWS Architecture](docs/architecture.png)

The infrastructure follows AWS Well-Architected Framework best practices across **two Availability Zones (`eu-north-1a`, `eu-north-1b`)** for fault tolerance, observability, and strict network segmentation:

1. **Public Tier:** An **Application Load Balancer (ALB)** deployed across public subnets handles incoming HTTP traffic and distributes requests securely to backend containers.
2. **Application Tier:** Stateless containerized services running on **AWS ECS Fargate** inside **private subnets**, eliminating server management overhead while ensuring zero direct exposure to the public internet, with **Application Auto Scaling** triggered at **70% CPU utilization**.
3. **Database Tier:** A managed **Amazon RDS PostgreSQL 16** instance isolated inside dedicated **private database subnets** (`Multi-AZ` enabled in `prod`), accessible strictly from the ECS security group.
4. **Outbound Connectivity:** Managed **NAT Gateway** routing allows private Fargate tasks to pull container images and reach AWS APIs (Secrets Manager, CloudWatch Logs) securely.
5. **Observability & Alerting:** Centralized **Amazon CloudWatch Dashboard** (`ECS` + `RDS` metrics) coupled with **CloudWatch Metric Alarms** and **Amazon SNS** real-time email notifications.

---

## Tech Stack & AWS Services

| Domain | Technology / AWS Service | Purpose |
| :--- | :--- | :--- |
| **Infrastructure as Code** | Terraform >= 1.11 (Modular Architecture) | Declarative provisioning, isolated states, and reusable modules |
| **Networking** | Amazon VPC, Public/Private Subnets, IGW, NAT Gateway, Route Tables | Multi-AZ network isolation and controlled ingress/egress traffic |
| **Compute & Containers** | Amazon ECS (Fargate), Application Load Balancer (ALB), Auto Scaling | Serverless container orchestration, Layer 7 load balancing, and dynamic scaling |
| **Database** | Amazon RDS (PostgreSQL 16 — `db.t4g.micro`) | Managed relational database in isolated private subnets (`Multi-AZ` in prod) |
| **Security & Secrets** | IAM Roles (Least Privilege), Security Groups, AWS Secrets Manager | Automated credential generation/injection and stateful firewall chaining |
| **Observability** | Amazon CloudWatch (Dashboards & Alarms), Amazon SNS | Real-time infrastructure metrics and automated email alerting |
| **State Management** | Amazon S3 (Versioning, AES-256, Native Lockfile) | Encrypted remote state storage and concurrent S3 state locking (`use_lockfile = true`) |
| **CI/CD Automation** | GitHub Actions | Automated formatting (`fmt`), validation (`validate`), and planning (`plan`) |

---

## Repository Structure

```text
taskflow-cloud-infra/
├── .github/
│   └── workflows/
│       └── terraform.yml       # GitHub Actions CI/CD pipeline (fmt, validate, plan)
├── docs/
│   ├── architecture.png        # High-level AWS multi-tier architecture diagram
│   └── screenshots/            # Deployment verification & AWS console screenshots
├── global/
│   ├── state-backend/          # S3 bucket (versioned, AES-256 encrypted) for remote state
│   └── github-oidc/            # IAM OIDC identity provider & role configuration
├── modules/
│   ├── networking/             # Reusable VPC, Multi-AZ subnets, NAT, IGW, and routing
│   ├── database/               # Reusable RDS PostgreSQL, subnet group & Secrets Manager
│   ├── app/                    # Reusable ALB, ECS Cluster, Fargate Service, IAM & Auto Scaling
│   └── monitoring/             # Reusable CloudWatch Dashboard, Alarms & SNS alerts
└── live/
    ├── dev/                    # Development environment (Single-AZ, cost-optimized)
    │   ├── networking/
    │   ├── database/
    │   ├── app/
    │   └── monitoring/
    └── prod/                   # Production environment (RDS Multi-AZ, Auto Scaling up to 10 tasks)
        ├── networking/
        ├── database/
        ├── app/
        └── monitoring/
```

### Architectural Decision: Folder Isolation vs. Terraform Workspaces
Rather than relying on `terraform workspace` to separate environments, this repository uses **directory-based environment isolation (`live/dev/` and `live/prod/`)** combined with layered state files (`networking` → `database` → `app` → `monitoring`). This design guarantees separate remote state files, smaller blast radius per layer, and eliminates the risk of accidentally modifying production resources while testing in `dev`.

---

## Security & Best Practices Implemented

* **Zero Hardcoded Credentials:** Database passwords are dynamically generated via Terraform (`random_password`) and stored in **AWS Secrets Manager**, injected securely into ECS task definitions at runtime.
* **Defense-in-Depth Networking:** Application containers and database instances reside exclusively in private subnets; Security Groups enforce strict least-privilege chaining (`Internet → ALB SG → ECS SG → RDS SG`).
* **Least-Privilege IAM:** Separate IAM Execution Roles (pulling container images and Secrets Manager values) and Task Roles.
* **Remote State Integrity:** Terraform state is stored in an encrypted (`AES-256`), versioned **S3 bucket** with Terraform's **native S3 state locking (`use_lockfile = true`)** to prevent concurrent state corruption without requiring a DynamoDB table.
* **CI/CD Secret Management:** Automated pipelines authenticate using encrypted **GitHub Repository Secrets** (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`).

---

## FinOps & Cost Optimization Analysis

| AWS Resource (`eu-north-1`) | Est. `dev` (24/7) | Est. `prod` (24/7) | FinOps Optimization Strategy |
| :--- | :---: | :---: | :--- |
| **NAT Gateway + Elastic IP** | ~$33.00 / mo | ~$33.00 / mo | Single NAT Gateway in `dev`; full teardown outside active test sessions. |
| **ECS Fargate (`0.25 vCPU / 0.5 GB`)** | ~$9.00 / mo | ~$18.00 / mo (2 tasks min) | Right-sized task definitions + CPU-based Auto Scaling (`1→4` dev, `2→10` prod). |
| **RDS PostgreSQL (`db.t4g.micro`)** | ~$13.00 / mo | ~$26.00 / mo (`Multi-AZ`) | **AWS Graviton (`t4g`)** instances delivering ~20% better price-performance over x86. |
| **Application Load Balancer (ALB)** | ~$18.00 / mo | ~$20.00 / mo | Single shared ALB per environment. |
| **S3 State, Secrets Manager & CloudWatch** | ~$1.50 / mo | ~$2.50 / mo | Native S3 state locking (`use_lockfile = true`) eliminates DynamoDB table costs. |
| **Total Continuous Estimate** | **~$74.50 / mo** | **~$99.50 / mo** | **Actual project spend: $0.36** via disciplined `apply` → verify → `destroy` cycles. |

---

## Deployment Guide (Quick Start)

### Prerequisites
* **Terraform >= 1.11.0**
* AWS credentials exported in your shell (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION=eu-north-1`)

### Step-by-Step Provisioning (`dev` Environment)

1. **Bootstrap the Remote State Backend:**
   ```bash
   cd global/state-backend
   terraform init
   terraform apply -auto-approve
   ```

2. **Deploy All 4 Layers in Dependency Order (`networking` → `database` → `app` → `monitoring`):**
   ```bash
   for layer in networking database app monitoring; do
     (cd ../../live/dev/\$layer && terraform init && terraform apply -auto-approve)
   done
   ```

3. **Tear Down Resources in Reverse Order (FinOps Cost Control):**
   ```bash
   for layer in monitoring app database networking; do
     (cd ../../live/dev/\$layer && terraform destroy -auto-approve)
   done
   ```

---

## CI/CD Pipeline (GitHub Actions)

Every push or pull request targeting `main` triggers the automated workflow in [`.github/workflows/terraform.yml`](.github/workflows/terraform.yml):
* **`terraform fmt -check -recursive`**: Enforces consistent HCL code formatting across all modules and live layers.
* **`terraform validate`**: Verifies syntax and internal configuration consistency across all 8 layers (`dev` and `prod`).
* **`terraform plan`**: Generates an execution plan against the live S3 remote state (`live/dev/networking`) to catch infrastructure drift before deployment.

---

## Deployment Verification

End-to-end verification screenshots of the provisioned AWS resources (VPC Multi-AZ topology, NAT Gateway, RDS PostgreSQL, Secrets Manager, ALB healthy targets, ECS Fargate running tasks, Auto Scaling policy, CloudWatch Dashboard, and SNS Alarm) are available in [`docs/screenshots/`](docs/screenshots/).

---

## Future Roadmap

* **Multi-Account Isolation (AWS Organizations):** Separate `dev` and `prod` into dedicated AWS accounts using `assume_role` in the `live/prod` provider block.
* **OIDC Federation:** Activate short-lived token authentication via **AWS IAM OpenID Connect (OIDC)** (`global/github-oidc/`) in an enterprise AWS Organization without sandbox SCP restrictions.
* **HTTPS & Custom Domain:** Integrate **Amazon Route 53** and **AWS Certificate Manager (ACM)** to enforce TLS/HTTPS encryption on the ALB.
* **Edge Security:** Attach **AWS WAF** to the Application Load Balancer to protect against OWASP Top 10 web exploits.

---

## Author

**Domon Nebie** — *AWS Certified Solutions Architect – Associate (SAA-C03)*
* GitHub: [@dnebie](https://github.com/dnebie)

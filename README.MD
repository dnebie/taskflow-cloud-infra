# TaskFlow Cloud Infrastructure (AWS & Terraform)

[![Terraform CI - Format, Validate & Plan](https://github.com/dnebie/taskflow-cloud-infra/actions/workflows/terraform.yml/badge.svg)](https://github.com/dnebie/taskflow-cloud-infra/actions/workflows/terraform.yml)
![Terraform](https://shields.io)
![AWS](https://shields.io)


Production-grade, modular **Infrastructure as Code (IaC)** provisioning a highly available, multi-tier containerized web application (**TaskFlow**) on **Amazon Web Services (AWS)** using **Terraform** and **GitHub Actions**.

---

## Architecture Overview

![TaskFlow AWS Architecture](docs/architecture.png)

The infrastructure follows AWS Well-Architected Framework best practices across **two Availability Zones (Multi-AZ)** for fault tolerance and strict network segmentation:

1. **Public Tier:** An **Application Load Balancer (ALB)** deployed across public subnets handles incoming HTTP traffic and distributes requests securely to backend containers.
2. **Application Tier:** Stateless containerized services running on **AWS ECS Fargate** inside **private subnets**, eliminating server management overhead while ensuring zero direct exposure to the public internet.
3. **Database Tier:** A managed **Amazon RDS PostgreSQL** instance isolated inside dedicated **private database subnets**, accessible strictly from the ECS security group.
4. **Outbound Connectivity:** Managed **NAT Gateway** routing allows private Fargate tasks to pull container images from ECR/Docker Hub and reach AWS APIs securely.

---

## Tech Stack & AWS Services

| Domain | Technology / AWS Service | Purpose |
| :--- | :--- | :--- |
| **Infrastructure as Code** | Terraform (Modular Architecture) | Declarative provisioning, state management, and reusable modules |
| **Networking** | Amazon VPC, Public/Private Subnets, IGW, NAT Gateway, Route Tables | Multi-AZ network isolation and controlled ingress/egress traffic |
| **Compute & Containers** | Amazon ECS (Fargate), Application Load Balancer (ALB) | Serverless container orchestration and Layer 7 load balancing |
| **Database** | Amazon RDS (PostgreSQL) | Managed relational database in isolated private subnets |
| **Security & Secrets** | IAM Roles (Least Privilege), Security Groups, AWS Secrets Manager | Credential rotation/storage and stateful firewall rules |
| **State Management** | Amazon S3 + Amazon DynamoDB | Encrypted remote state storage and concurrent state locking |
| **CI/CD Automation** | GitHub Actions | Automated formatting (`fmt`), validation (`validate`), and planning (`plan`) |

---

## Repository Structure

```text
taskflow-cloud-infra/
├── .github/
│   └── workflows/          # GitHub Actions CI/CD pipelines (fmt, validate, plan)
├── docs/
│   ├── architecture.png    # High-level AWS multi-tier architecture diagram
│   └── screenshots/        # Deployment verification & AWS console screenshots
├── global/
│   └── state-backend/      # S3 bucket (versioned, encrypted) & DynamoDB lock table
├── modules/
│   ├── networking/         # Reusable VPC, subnets, NAT, IGW, and routing module
│   ├── database/           # Reusable RDS PostgreSQL & subnet group module
│   └── app/                # Reusable ALB, ECS Cluster, Fargate Service & IAM module
└── live/
    └── env-dev/            # Environment-specific live configurations
        ├── networking/
        ├── database/
        └── app/
```

### Architectural Decision: Folder Isolation vs. Terraform Workspaces
Rather than relying on `terraform workspace` to separate environments, this repository uses **directory-based environment isolation (`live/env-dev/`)**. This design guarantees separate remote state files, stricter IAM blast-radius control, and eliminates the risk of accidentally applying or destroying resources in the wrong environment.

---

## Security & Best Practices Implemented

* **Zero Hardcoded Credentials:** Database passwords and runtime secrets are dynamically generated and stored in **AWS Secrets Manager**, injected securely into ECS task definitions at runtime.
* **Defense-in-Depth Networking:** Application containers and database instances reside exclusively in private subnets; Security Groups enforce strict least-privilege chaining (`Internet → ALB SG → ECS SG → RDS SG`).
* **Least-Privilege IAM:** Separate IAM Execution Roles (pulling images and secrets) and Task Roles (application-level AWS permissions).
* **Remote State Integrity:** Terraform state is stored in an encrypted, versioned **S3 bucket** with **DynamoDB state locking** to prevent concurrent state corruption.
* **CI/CD Secret Management:** Automated pipelines authenticate using encrypted **GitHub Repository Secrets** (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`).

---

## Deployment Guide (Quick Start)

### Prerequisites
* [Terraform](https://hashicorp.com) `>= 1.9.0`
* [AWS CLI](https://amazon.com) configured with appropriate IAM permissions
* An active AWS account

### Step-by-Step Provisioning

1. **Bootstrap the Remote State Backend:**
   ```bash
   cd global/state-backend
   terraform init
   terraform apply
   ```

2. **Deploy the Networking Layer (VPC, Subnets, NAT, IGW):**
   ```bash
   cd ../../live/env-dev/networking
   terraform init
   terraform plan
   terraform apply
   ```

3. **Deploy the Database Layer (RDS PostgreSQL & Secrets):**
   ```bash
   cd ../database
   terraform init
   terraform plan
   terraform apply
   ```

4. **Deploy the Application Layer (ALB & ECS Fargate):**
   ```bash
   cd ../app
   terraform init
   terraform plan
   terraform apply
   ```

5. **Tear Down Resources (Cost Control):**
   Destroy layers in reverse dependency order (`app` → `database` → `networking`) when testing is complete:
   ```bash
   terraform destroy
   ```

---

## CI/CD Pipeline (GitHub Actions)

Every push or pull request targeting `main` triggers the automated workflow in `.github/workflows/`:
* **`terraform fmt -check -recursive`**: Enforces consistent HCL code formatting across all modules and live layers.
* **`terraform validate`**: Verifies syntax and internal configuration consistency per layer (`networking`, `database`, `app`).
* **`terraform plan`**: Generates an execution plan against the live remote state to catch infrastructure drift before deployment.

---

## Deployment Verification

Verification screenshots of the provisioned AWS resources (VPC topology, ECS Fargate running tasks, ALB target health checks, RDS instance, and passing GitHub Actions runs) are available in [`docs/screenshots/`](docs/screenshots/).

---

## Future Roadmap

* **OIDC Federation:** Migrate GitHub Actions authentication from static IAM secrets to short-lived tokens via **AWS IAM OpenID Connect (OIDC)** in a dedicated non-sandbox AWS account.
* **HTTPS & Custom Domain:** Integrate **Amazon Route 53** and **AWS Certificate Manager (ACM)** to enforce TLS/HTTPS encryption on the ALB.
* **Edge Security:** Attach **AWS WAF** to the Application Load Balancer to protect against OWASP Top 10 web exploits.
* **Auto Scaling & Observability:** Configure ECS Service Auto Scaling policies based on CPU/memory utilization alongside **Amazon CloudWatch Alarms** and SNS notifications.

---

## Author

**Domon Nebie** — *AWS Certified Solutions Architect – Associate (SAA-C03)*
* GitHub: [@dnebie](https://github.com/dnebie)

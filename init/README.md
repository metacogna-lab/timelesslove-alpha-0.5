# Timeless Love Infrastructure Init

This directory packages everything needed to ship the Timeless Love full‑stack (TypeScript frontend + Python backend) on AWS Lightsail while reusing the networking layer that already exists in `~/repos-0x0/Pratejra/pratejra-automation-hub/infra/aws`. The goal is to keep the shared VPC/ALB/security-groups exactly as provisioned there and only customise the application specific pieces (Lightsail compute, Docker stack, secrets, deployment workflow).

## Architecture Overview

```
Existing (automation-hub Terraform)
└─ VPC: metacogna-automation-vpc (10.0.0.0/16)
   ├─ Public subnets: metacogna-public-subnet-2a/b
   ├─ Route tables + IGW
   ├─ Security groups (lightsail, database, alb)
   └─ Application Load Balancer (shared front door)

This project (init)
└─ Lightsail layer (Terraform)
   ├─ 1× Lightsail compute instance (Ubuntu 22.04, 1 vCPU/2GB default)
   ├─ Static IP + Firewall (80/443/22/8000)
   ├─ Optional Lightsail LB for TLS termination or integration with shared ALB
   └─ User data bootstrap → git clone repo → docker compose up

└─ Docker layer
   ├─ Python backend container (FastAPI + Supabase integration)
   ├─ TypeScript frontend container (Vite/Next build → served on port 4173 by default)
   └─ Reverse proxy responsibility handled by Lightsail LB/ALB/DNS
```

> **Important:** The Terraform state in `Pratejra-automation-hub` must be applied first. This project only reads those resources via tags/data sources; it will not recreate or mutate them.

## Directory Map

| Path | Purpose |
|------|---------|
| `docker-compose.yml` | Production-ready compose file that builds both frontend and backend containers |
| `docker/` | Dockerfiles and helpers for backend + frontend builds |
| `env/` | Sample `.env` files for both services (copy and fill secrets before deploying) |
| `scripts/lightsail_user_data.sh` | Cloud-init/bootstrap script that Terraform injects into the Lightsail instance |
| `terraform/` | Terraform stack that provisions Lightsail resources while referencing shared VPC/ALB |

## Prerequisites

1. **Apply shared networking stack**  
   From `~/repos-0x0/Pratejra/pratejra-automation-hub/infra/aws/terraform` run the usual `terraform init/plan/apply`. Capture the outputs for VPC ID, subnet IDs, security groups, and ALB name. These values are consumed in `init/terraform/terraform.tfvars`.

2. **AWS credentials** configured for the same account/region (`ap-southeast-2`). Lightsail CLI/terraform both rely on it.

3. **Docker / Compose v2** installed locally so you can build and push test images.

## Configuring Environment Files

Before provisioning the server copy the examples:

```bash
cp init/env/backend.env.example init/env/backend.env
cp init/env/frontend.env.example init/env/frontend.env
```

Populate Supabase, JWT, analytics and frontend configuration values. During bootstrap Terraform will upload these files to `/opt/timelesslove-alpha/init/env/*.env` on the Lightsail instance (never commit the filled secrets).

## Terraform Workflow

```bash
cd init/terraform
terraform init
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

`terraform.tfvars` Example:

```hcl
project_name   = "timelesslove"
environment    = "production"
git_repository = "https://github.com/Metacogna/timelesslove-alpha.git"
git_branch     = "main"
shared_vpc_name        = "metacogna-automation-vpc"
shared_alb_name        = "metacogna-shared-alb"
lightsail_bundle_id    = "medium_2_0"
backend_env_file       = "${path.module}/../env/backend.env"
frontend_env_file      = "${path.module}/../env/frontend.env"
```

Adjust `shared_alb_name` to the actual ALB created in the automation project or leave it blank if you only plan to use the Lightsail load balancer output from this stack.

### Outputs

- `lightsail_instance_ip` – Public IP bound to the static IP.
- `lightsail_lb_dns` – DNS name if you enable the optional Lightsail load balancer.
- `shared_alb_listener_arn` – Reference pulled from the existing ALB so you can add listener rules manually (Route 53 or ACM updates happen outside this stack).

## Deployment Flow

1. **Provision** – Terraform creates the Lightsail instance/static IP/LB and injects the bootstrap script.
2. **Bootstrap** – On first boot the script:
   - Installs Docker Engine + Compose plugin.
   - Clones this repository and checks out the requested branch/tag.
   - Places backend/frontend env files under `init/env/`.
   - Runs `docker compose -f init/docker-compose.yml up -d --build`.
3. **Verify** – Hit the LB DNS or the static IP directly:
   - `https://<lb-dns>/api/health` → backend FastAPI healthcheck.
   - `https://<lb-dns>/` → frontend application.
4. **Integrate with existing ALB** – Point the ALB target rule to the Lightsail LB DNS or create a Route 53 record that aliases to the Lightsail LB. This keeps the rest of the shared infra unchanged.

## Local Development

You can reuse the same compose file locally:

```bash
docker compose -f init/docker-compose.yml up --build
```

By default the backend runs on `localhost:8000` and the frontend on `localhost:4173` (Vite production preview). Update ports via the `BACKEND_PORT` and `FRONTEND_PORT` variables in the env files if they collide with other services.

## Next Steps

1. Finish wiring CI/CD for container image builds (e.g. push to GHCR/ECR and switch Compose services to use published images).
2. Add automated health checks + alarms (CloudWatch) to restart the Lightsail instance if Docker fails.
3. When moving to a multi-node setup replace Lightsail compute with ECS/Fargate behind the same shared ALB – the Terraform layout already isolates shared resources to data sources so the migration is straightforward.


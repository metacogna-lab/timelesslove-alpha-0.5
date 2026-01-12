# Terraform Stack – Lightsail Layer

This stack provisions only the application-specific Lightsail resources and assumes the base networking (VPC, public subnets, ALB, security groups) already exists via [`~/repos-0x0/Pratejra/pratejra-automation-hub/infra/aws`](~/repos-0x0/Pratejra/pratejra-automation-hub/infra/aws).

## How It Reuses the Shared Infrastructure

| Shared Resource | Source Project | How This Stack Uses It |
|-----------------|---------------|------------------------|
| VPC (`metacogna-automation-vpc`) | automation-hub Terraform | Looked up via `data "aws_vpc"` for tagging/outputs so we never create another VPC |
| Public subnets (`metacogna-public-subnet-2a/b`) | automation-hub Terraform | Queried via the `Type=public` tag to expose IDs in `outputs.tf` for reference |
| Lightsail security group (`metacogna-lightsail-sg`) | automation-hub Terraform | Read via `data "aws_security_group"` so you can confirm membership from one place |
| Application Load Balancer | automation-hub Terraform | Discovered via `data "aws_lb"` (if you pass `shared_alb_name`) so you can wire listener rules without recreating it |

Because Lightsail resources do not live inside the VPC, the integration point is at the DNS/LB layer. After Terraform completes, point either the existing ALB listener or a Route 53 record at the Lightsail LB DNS that this stack outputs.

## Prerequisites

1. Deploy the automation-hub Terraform (`infra/aws/terraform`) so the VPC/subnets/ALB/SG already exist.
2. Capture the exact Name tags (or ARNs) for:
   - VPC (`terraform output -raw vpc_id`)
   - Public subnets (if you changed the `Type` tag adjust `shared_public_subnet_tag` accordingly)
   - Lightsail security group name tag (defaults to `metacogna-lightsail-sg`)
   - Optional ALB name (visible in AWS console or via `aws elbv2 describe-load-balancers`).
3. Have the backend/frontend `.env` files ready; Terraform will inline them into the user-data script, so keep those files out of version control.

## Configuring `terraform.tfvars`

Example:

```hcl
project_name        = "timelesslove"
environment         = "production"
git_repository      = "https://github.com/Metacogna/timelesslove-alpha.git"
git_branch          = "main"
lightsail_bundle_id = "medium_2_0"
backend_env_file    = "${path.module}/../env/backend.env"
frontend_env_file   = "${path.module}/../env/frontend.env"

# Shared infra references
shared_vpc_name           = "metacogna-automation-vpc"
shared_public_subnet_tag  = "public"
shared_alb_name           = "metacogna-shared-alb"
shared_lightsail_sg_name  = "metacogna-lightsail-sg"
enable_lightsail_lb       = true
lb_health_check_path      = "/api/health"
```

> `lightsail_bundle_id` maps to AWS plan sizes (run `aws lightsail get-bundles` to inspect options). Use at least `medium_2_0` (1 vCPU / 2 GB) for the combined stack; upgrade if thumbnail processing becomes heavy.

## Running Terraform

```bash
cd init/terraform
terraform init
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

During `apply` the Lightsail instance downloads Docker, clones this repo, writes your env files and runs `docker compose up -d --build`. You can watch `/var/log/cloud-init-output.log` on the instance for bootstrap details.

## Integrating with the Shared ALB

1. Note the Lightsail load balancer DNS from `terraform output lightsail_lb_dns`.
2. In the automation-hub Terraform (or the AWS console) add a new ALB listener rule (host- or path-based) that forwards traffic to a target group of type `ip` pointing at the Lightsail load balancer’s public IP. Because Lightsail sits outside the VPC, the cleanest approach is to create a Route 53 record (e.g. `app.timelesslove.com`) that aliases directly to the Lightsail LB DNS, then point the shared ALB to that hostname if required.
3. Once DNS propagates, verify `https://<your-domain>/api/health` returns `{"status":"ok"}` from FastAPI and the frontend renders at the root path.

## Operational Tips

- **Rolling updates:** SSH into the Lightsail instance (`ssh ubuntu@<static-ip>`) and run `cd /opt/<project> && git pull && docker compose -f init/docker-compose.yml up -d --build`.
- **Secrets refresh:** Edit `init/env/*.env` on the instance and re-run the compose command to propagate new variables.
- **Log access:** `docker logs -f timelesslove-backend` / `timelesslove-frontend` / `timelesslove-proxy`.
- **Destruction:** `terraform destroy -var-file="terraform.tfvars"` removes only the Lightsail assets, leaving the shared VPC/ALB untouched.


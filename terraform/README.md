# Netflix Clone — Production AWS 3-Tier Terraform

Modular, production-grade Terraform configuration provisioning a 3-tier AWS architecture for the Netflix Clone application.

## Architecture

```
Internet ──▶ IGW ──▶ Public Subnet (Frontend EC2 + EIP, :80/:443, SSH from admin_ssh_cidr)
                         │
                         ▼ (port 8000 & SSH ProxyJump only from Frontend SG)
                   Private App Subnet (Backend EC2 + IAM S3 Role, outbound via NAT GW)
                         │
                         ▼ (port 5432 only from Backend SG)
                   Private DB Subnet (Encrypted RDS PostgreSQL 16, SSL enforced)

                   S3 Video Bucket (Private, AES-256, Versioning, CORS, Lifecycle)
```

## Module Layout

- `modules/vpc` — VPC, IGW, 2 Public + 2 Private App + 2 Private DB subnets, NAT Gateway (`single_nat_gateway` toggle), Route Tables
- `modules/security` — Least-privilege Security Groups chaining `Frontend SG → Backend SG → RDS SG`
- `modules/compute` — Ubuntu 24.04 LTS EC2s (IMDSv2 enforced, encrypted `gp3` EBS, Docker bootstrap `user_data`), IAM Instance Profile for S3
- `modules/rds` — Encrypted PostgreSQL 16 (`gp3`, SSL forced via Parameter Group, Multi-AZ & deletion protection toggles)
- `modules/s3` — Private S3 bucket with Public Access Block, Versioning, SSE-AES256, CORS, and multipart cleanup lifecycle

## Usage

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your admin_ssh_cidr, ssh_public_key, db_password, and s3_bucket_name

terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

## Destroy

```bash
terraform destroy
```

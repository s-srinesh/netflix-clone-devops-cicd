variable "project_name" {
  description = "Project identifier used in resource naming and tags"
  type        = string
  default     = "netflix-clone"
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-southeast-2"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway (true saves cost; false deploys one per AZ for HA)"
  type        = bool
  default     = true
}

variable "admin_ssh_cidr" {
  description = "Your IP CIDR allowed to SSH into the Frontend/Bastion EC2 (e.g. 203.0.113.10/32)"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key string for EC2 access"
  type        = string
}

variable "frontend_instance_type" {
  description = "EC2 instance type for Frontend tier"
  type        = string
  default     = "t3.micro"
}

variable "backend_instance_type" {
  description = "EC2 instance type for Backend tier"
  type        = string
  default     = "t3.small"
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "netflix"
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
  default     = "postgres"
}

variable "db_password" {
  description = "PostgreSQL master password (min 8 chars)"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8
    error_message = "db_password must be at least 8 characters."
  }
}

variable "db_instance_class" {
  description = "RDS PostgreSQL instance class"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_multi_az" {
  description = "Enable Multi-AZ standby for RDS"
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "Protect RDS instance from accidental deletion"
  type        = bool
  default     = true
}

variable "db_skip_final_snapshot" {
  description = "Skip final snapshot on RDS destroy"
  type        = bool
  default     = false
}

variable "s3_bucket_name" {
  description = "Globally unique S3 bucket name for video uploads"
  type        = string
}

variable "s3_force_destroy" {
  description = "Allow destroying S3 bucket even when non-empty"
  type        = bool
  default     = false
}

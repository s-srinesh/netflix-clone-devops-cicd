variable "name_prefix" {
  description = "Naming prefix for compute resources"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet ID for Frontend/Bastion EC2"
  type        = string
}

variable "private_app_subnet_id" {
  description = "Private app subnet ID for Backend EC2"
  type        = string
}

variable "frontend_sg_id" {
  description = "Security Group ID for Frontend EC2"
  type        = string
}

variable "backend_sg_id" {
  description = "Security Group ID for Backend EC2"
  type        = string
}

variable "s3_bucket_arn" {
  description = "ARN of the S3 video bucket for Backend IAM role"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key material for EC2 access"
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

variable "root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 20
}

variable "name_prefix" {
  description = "Naming prefix for security groups"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where security groups are created"
  type        = string
}

variable "admin_ssh_cidr" {
  description = "CIDR block allowed to SSH to the Frontend/Bastion instance (e.g. YOUR_IP/32)"
  type        = string
}

variable "backend_port" {
  description = "Backend API listening port"
  type        = number
  default     = 8000
}

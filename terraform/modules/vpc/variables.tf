variable "name_prefix" {
  description = "Naming prefix for VPC resources"
  type        = string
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

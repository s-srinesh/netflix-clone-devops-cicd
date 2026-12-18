output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "frontend_public_ip" {
  description = "Public Elastic IP of Frontend/Bastion EC2"
  value       = module.compute.frontend_public_ip
}

output "frontend_url" {
  description = "Public HTTP URL of the application"
  value       = "http://${module.compute.frontend_public_ip}"
}

output "backend_private_ip" {
  description = "Private IP of Backend EC2"
  value       = module.compute.backend_private_ip
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = module.rds.db_endpoint
}

output "rds_host" {
  description = "RDS PostgreSQL hostname (use as DB_HOST)"
  value       = module.rds.db_address
}

output "s3_bucket_name" {
  description = "S3 video storage bucket name"
  value       = module.s3.bucket_name
}

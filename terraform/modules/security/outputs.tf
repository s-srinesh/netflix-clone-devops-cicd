output "frontend_sg_id" {
  description = "Security Group ID for Frontend/Bastion tier"
  value       = aws_security_group.frontend.id
}

output "backend_sg_id" {
  description = "Security Group ID for Backend tier"
  value       = aws_security_group.backend.id
}

output "rds_sg_id" {
  description = "Security Group ID for RDS PostgreSQL tier"
  value       = aws_security_group.rds.id
}

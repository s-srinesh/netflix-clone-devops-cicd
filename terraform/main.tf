module "vpc" {
  source = "./modules/vpc"

  name_prefix        = local.name_prefix
  vpc_cidr           = var.vpc_cidr
  single_nat_gateway = var.single_nat_gateway
}

module "security" {
  source = "./modules/security"

  name_prefix    = local.name_prefix
  vpc_id         = module.vpc.vpc_id
  admin_ssh_cidr = var.admin_ssh_cidr
  backend_port   = 8000
}

module "s3" {
  source = "./modules/s3"

  bucket_name   = var.s3_bucket_name
  force_destroy = var.s3_force_destroy
}

module "rds" {
  source = "./modules/rds"

  name_prefix           = local.name_prefix
  private_db_subnet_ids = module.vpc.private_db_subnet_ids
  rds_sg_id             = module.security.rds_sg_id
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
  instance_class        = var.db_instance_class
  multi_az              = var.db_multi_az
  deletion_protection   = var.db_deletion_protection
  skip_final_snapshot   = var.db_skip_final_snapshot
}

module "compute" {
  source = "./modules/compute"

  name_prefix            = local.name_prefix
  public_subnet_id       = module.vpc.public_subnet_ids[0]
  private_app_subnet_id  = module.vpc.private_app_subnet_ids[0]
  frontend_sg_id         = module.security.frontend_sg_id
  backend_sg_id          = module.security.backend_sg_id
  s3_bucket_arn          = module.s3.bucket_arn
  ssh_public_key         = var.ssh_public_key
  frontend_instance_type = var.frontend_instance_type
  backend_instance_type  = var.backend_instance_type
}

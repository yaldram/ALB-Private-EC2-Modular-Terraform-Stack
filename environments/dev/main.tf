

# Data source for availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Local variables
locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  }

  availability_zones = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

# Network Module
module "network" {
  source = "../../modules/network"

  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = local.availability_zones
  name_prefix          = local.name_prefix
  tags                 = local.common_tags
}

# Security Module
module "security" {
  source = "../../modules/security"

  vpc_id      = module.network.vpc_id
  name_prefix = local.name_prefix
  tags        = local.common_tags

  enable_https = var.enable_https
  db_port      = var.db_port
}

# Database Module
module "database" {
  source = "../../modules/database"

  private_subnet_ids    = module.network.private_subnet_ids
  rds_security_group_id = module.security.rds_security_group_id

  name_prefix = local.name_prefix
  tags        = local.common_tags

  db_engine         = var.db_engine
  db_engine_version = var.db_engine_version
  db_instance_class = var.db_instance_class
  db_name           = var.db_name
  db_username       = var.db_username
  db_port           = var.db_port

  allocated_storage   = var.db_allocated_storage
  multi_az            = var.db_multi_az
  skip_final_snapshot = var.db_skip_final_snapshot
  deletion_protection = var.db_deletion_protection

  backup_retention_period      = var.db_backup_retention_period
  monitoring_interval          = var.db_monitoring_interval
  performance_insights_enabled = var.db_performance_insights_enabled
}

# Compute Module
module "compute" {
  source = "../../modules/compute"

  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  private_subnet_ids    = module.network.private_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id
  ec2_security_group_id = module.security.ec2_security_group_id

  name_prefix = local.name_prefix
  tags        = local.common_tags

  instance_type     = var.instance_type
  instance_count    = var.instance_count
  target_port       = var.app_port
  health_check_path = var.health_check_path

  # Database connection details
  db_secret_arn  = module.database.secret_arn

  depends_on = [module.database]
}

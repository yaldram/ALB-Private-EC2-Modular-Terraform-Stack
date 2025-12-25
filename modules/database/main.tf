# Generate secure random password
resource "random_password" "db_password" {
  length           = 32
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Create Secrets Manager secret for database credentials
# Layer 1: The container / metadata - Name, Description, Tags, KMS keys, etc.
resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "${var.name_prefix}-db-credentials"
  description             = "Database master credentials for ${var.name_prefix}"
  recovery_window_in_days = var.recovery_window_in_days

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db-credentials"
  })
}

# Store the database credentials in Secrets Manager
# Layer 2: Actual Secret Content
resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username             = var.db_username
    password             = random_password.db_password.result
    engine               = var.db_engine
    host                 = aws_db_instance.main.address
    port                 = aws_db_instance.main.port
    dbInstanceIdentifier = aws_db_instance.main.id
    dbname               = var.db_name
  })

  depends_on = [aws_db_instance.main]
}

########################################
# RDS Subnet Group
# -----------------
# Defines which private subnets the RDS instance should use.
# RDS must be deployed inside at least two subnets (for Multi-AZ).
# These subnets should be private so the database is not publicly accessible.
########################################
resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db-subnet-group"
  })
}


########################################
# RDS Parameter Group (Optional)
# ------------------------------
# Customizes database engine-level parameters. log_min_duration_statement, max_connections, timezone, etc.
# Use this only if your application requires non-default DB configuration.
# Otherwise, RDS can use the default parameter group.
########################################
resource "aws_db_parameter_group" "main" {
  name   = "${var.name_prefix}-db-params"
  family = var.db_parameter_group_family

  # Dynamically create parameters from a list or map passed via variables.
  dynamic "parameter" {
    for_each = var.db_parameters
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db-params"
  })
}


# RDS Instance
resource "aws_db_instance" "main" {
  identifier     = "${var.name_prefix}-rds"
  engine         = var.db_engine
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  # Storage Configuration
  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = var.kms_key_id

  # Database Configuration
  db_name  = var.db_name
  username = var.db_username
  password = random_password.db_password.result
  port     = var.db_port

  # Network Configuration
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.rds_security_group_id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  # Parameter and Option Groups
  parameter_group_name = aws_db_parameter_group.main.name

  # Backup Configuration
  backup_retention_period = var.backup_retention_period
  backup_window           = var.backup_window
  maintenance_window      = var.maintenance_window
  copy_tags_to_snapshot   = true

  # Snapshot Configuration
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  # Monitoring
  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports
  monitoring_interval             = var.monitoring_interval
  monitoring_role_arn             = var.monitoring_interval > 0 ? aws_iam_role.rds_monitoring[0].arn : null
  performance_insights_enabled    = var.performance_insights_enabled

  # Security
  deletion_protection = var.deletion_protection
  # Password Auth is enabled you can also enable IAM Databse Auth
  iam_database_authentication_enabled = var.iam_database_authentication_enabled

  # Updates
  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  # Controls whether AWS applies DB changes immediately (possibly causing downtime) or waits for your maintenance window.
  apply_immediately = var.apply_immediately

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-rds"
  })

  # Prevents Terraform from modifying or overwriting the RDS password when it changes outside Terraform
  # Important for secure password rotation and avoiding unwanted DB updates
  lifecycle {
    ignore_changes = [password]
  }
}


# IAM Role for Enhanced Monitoring (if enabled)
resource "aws_iam_role" "rds_monitoring" {
  count = var.monitoring_interval > 0 ? 1 : 0
  name  = "${var.name_prefix}-rds-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  count      = var.monitoring_interval > 0 ? 1 : 0
  role       = aws_iam_role.rds_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

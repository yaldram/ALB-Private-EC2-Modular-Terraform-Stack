output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.compute.alb_dns_name
}

output "alb_url" {
  description = "URL to access the application"
  value       = "http://${module.compute.alb_dns_name}"
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.network.vpc_id
}

output "ec2_instance_ids" {
  description = "IDs of EC2 instances"
  value       = module.compute.ec2_instance_ids
}

output "security_groups" {
  description = "Security group IDs"
  value = {
    alb = module.security.alb_security_group_id
    ec2 = module.security.ec2_security_group_id
    rds = module.security.rds_security_group_id
  }
}

output "rds_endpoint" {
  description = "RDS endpoint"
  value       = module.database.db_endpoint
  sensitive   = true
}

output "rds_address" {
  description = "RDS address (hostname only)"
  value       = module.database.db_address
  sensitive   = true
}

output "database_secret_name" {
  description = "Name of the Secrets Manager secret containing database credentials"
  value       = module.database.secret_name
}

output "database_secret_arn" {
  description = "ARN of the Secrets Manager secret containing database credentials"
  value       = module.database.secret_arn
}

output "ssm_connection_commands" {
  description = "Commands to connect to EC2 instances via SSM"
  value = {
    for idx, instance_id in module.compute.ec2_instance_ids :
    "instance-${idx + 1}" => "aws ssm start-session --target ${instance_id} --region ${var.aws_region}"
  }
}
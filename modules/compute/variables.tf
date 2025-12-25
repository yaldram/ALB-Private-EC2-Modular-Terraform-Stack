variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default     = {}

}

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet Ids"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "List of private subnet Ids"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group Id for ALB."
  type        = string
}

variable "target_port" {
  description = "Target port where application listens"
  type        = number
}

variable "vpc_id" {
  description = "VPC Id"
  type        = string
  default     = 80
}

variable "health_check_path" {
  description = "Path for ALB health check"
  type        = string
  default     = "/"
}

variable "healthy_threshold" {
  description = "Number of consecutive health checks before healthy"
  type        = number
  default     = 2
}

variable "unhealthy_threshold" {
  description = "Number of consecutive health checks before unhealthy"
  type        = number
  default     = 10
}

variable "instance_count" {
  description = "Number of EC2 instances to create"
  type        = number
  default     = 2
}

variable "custom_ami" {
  description = "AMI ARN for EC2 instances"
  type        = string
  default     = null
}

variable "instance_type" {
  description = "Type of EC2 instance."
  type        = string
  default     = "t3.micro"
}

variable "ec2_security_group_id" {
  description = "EC2 security group Id."
  type        = string
}

variable "root_volume_size" {
  description = "Size of the root volume"
  type        = number
  default     = 20
}

variable "db_secret_arn" {
  description = "Database ARN"
  type        = string
}
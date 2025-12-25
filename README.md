# ALB + Private EC2 + RDS Terraform Modules

![aws-image](./high_availability_web_tier.png)

This modular Terraform configuration deploys a highly available web tier with a database backend. The infrastructure is organized into reusable modules that can be composed to create complete environments. The stack places an Internet-facing Application Load Balancer in public subnets while keeping Amazon Linux 2 application servers and RDS databases inside private subnets. Traffic flows public → ALB security group → EC2 security group, and instances gain outbound Internet access through NAT gateways. Database credentials are securely stored in AWS Secrets Manager.

## Architecture

The infrastructure is organized into four reusable modules:

### Network Module
- VPC with DNS support, public subnets, and private subnets across distinct AZs
- Internet gateway, per-AZ route tables, and NAT gateways tied to Elastic IPs

### Security Module
- Security groups for ALB (HTTP/HTTPS), EC2 instances, and RDS database
- Configurable HTTPS support and database port access

### Compute Module
- Application Load Balancer with HTTP listener, target group, and health checks
- Auto-counted EC2 instances (default `t3.micro`) launched in private subnets
- User data scripts and SSM-ready IAM profile
- Integration with Secrets Manager for database credentials

### Database Module
- RDS instance in private subnets with configurable engine, version, and instance class
- AWS Secrets Manager integration for secure credential storage
- Multi-AZ support, automated backups, and performance insights
- Subnet group and parameter group configuration

## What Gets Created

When deployed, this stack creates:
- VPC with DNS support, two public subnets, and two private subnets across distinct AZs
- Internet gateway, per-AZ route tables, and NAT gateways tied to Elastic IPs
- Application Load Balancer, HTTP listener, target group, and health checks
- Auto-counted EC2 instances (default `t3.micro`) launched in private subnets with user data and SSM-ready IAM profile
- RDS database instance in private subnets with Secrets Manager integration
- Security groups limiting inbound exposure to the ALB while allowing outbound traffic
- Outputs for the ALB DNS name, instance IDs, private IPs, and database connection details

## Prerequisites

- Terraform `>= 1.0`
- AWS provider `~> 5.0`
- AWS credentials with rights to create networking, compute, IAM, EIP, RDS, and Secrets Manager resources

## Module Structure

```
modules/
├── network/    # VPC, subnets, gateways, and routing
├── security/   # Security groups for ALB, EC2, and RDS
├── compute/    # Application Load Balancer and EC2 instances
└── database/   # RDS instance and Secrets Manager integration

environments/
└── dev/        # Example environment using all modules
```

## How to Use

### Using an Existing Environment

1. Navigate to an environment directory (e.g., `environments/dev/`):
   ```bash
   cd environments/dev
   ```

2. Set any variable overrides in `terraform.tfvars` or via CLI flags (e.g., `region`, `project_name`, `environment`, CIDR blocks, `instance_type`, `db_engine`, etc.).

3. Initialize the working directory:
   ```bash
   terraform init
   ```

4. Review the plan:
   ```bash
   terraform plan -out=tfplan
   ```

5. Apply when ready:
   ```bash
   terraform apply tfplan
   ```

6. Fetch the ALB endpoint, instance metadata, and database connection details from the Terraform outputs once the apply succeeds.

### Creating a New Environment

1. Copy an existing environment directory (e.g., `environments/dev/`) to create a new one:
   ```bash
   cp -r environments/dev environments/prod
   ```

2. Update the `terraform.tfvars` file with environment-specific values.

3. Follow the steps above to initialize, plan, and apply.

## Customization Tips

- **Network**: Adjust subnet CIDRs in environment `variables.tf` to fit your network layout.
- **Compute**: Update `modules/compute/userdata.sh` to install or configure your application stack.
- **Security**: Extend `modules/security/main.tf` to open additional ports or to peer with other security groups as needed.
- **Database**: Modify `modules/database/main.tf` to adjust RDS configuration, enable Multi-AZ, or change backup retention policies.
- **Environments**: Create multiple environment directories (dev, staging, prod) with different variable values for each.

## Module Reusability

Each module is designed to be reusable and can be integrated into other Terraform configurations. Modules expose outputs that can be consumed by other modules or root modules, following Terraform best practices for module composition.

Destroy the stack with `terraform destroy` when you no longer need the environment.


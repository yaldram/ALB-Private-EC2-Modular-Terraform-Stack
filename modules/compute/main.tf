data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  # Filter AMIs by name pattern (Amazon Linux 2, HVM, x86_64, gp2)
  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  # Filter AMIs by virtualization type (HVM)
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Application Load Balancer. Distributes traffic but doesn’t know where to send it.
resource "aws_lb" "main" {
  name               = "${var.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [var.alb_security_group_id]
  subnets         = var.public_subnet_ids

  enable_deletion_protection = false

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-alb"
  })
}

# Defines the actual backend targets (EC2, ECS, Lambda) that receive the traffic.
resource "aws_lb_target_group" "main" {
  name = "${var.name_prefix}-tg"

  port     = var.target_port # Port on which the target group forwards traffic to targets
  protocol = "HTTP"
  vpc_id   = var.vpc_id # VPC where the target group exists

  health_check {
    enabled             = true
    path                = var.health_check_path   # Path the load balancer checks to verify target health
    healthy_threshold   = var.healthy_threshold   # Number of successful checks before marking target healthy
    unhealthy_threshold = var.unhealthy_threshold # Number of failed checks before marking target unhealthy
    timeout             = 5                       # Time (in seconds) the health check waits for a response
    interval            = 30                      # The health check runs once every 30 seconds
    matcher             = "200"                   # Expected HTTP status code for a healthy response
  }


  deregistration_delay = 30 # Time to wait before removing a target after it’s deregistered

  tags = merge(var.tags, {
    Name : "${var.name_prefix}-tg"
  })
}

# HTTP Listner. Defines which port/protocol the ALB listens on and what to do with requests.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn

  port     = var.target_port
  protocol = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }
}

# IAM Policy for Secrets Manager Access
resource "aws_iam_policy" "secrets_manager_access" {
  name = "${var.name_prefix}-secrets-manager-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = var.db_secret_arn
      }
    ]
  })

  tags = var.tags
}

# IAM Role for EC2
resource "aws_iam_role" "ec2_ssm_role" {
  name = "${var.name_prefix}-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ec2-ssm-role"
  })
}

# Attach SSM Policy for Session Manager
resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ec2_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Attach Secrets Manager Policy
resource "aws_iam_role_policy_attachment" "secrets_policy" {
  role       = aws_iam_role.ec2_ssm_role.name
  policy_arn = aws_iam_policy.secrets_manager_access.arn
}

# Create an Instance Profile
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.name_prefix}-ec2-profile"
  role = aws_iam_role.ec2_ssm_role.name

  tags = var.tags
}

# EC2 Instances
resource "aws_instance" "app_server" {
  count         = var.instance_count
  ami           = var.custom_ami != null ? var.custom_ami : data.aws_ami.amazon_linux_2.id
  instance_type = var.instance_type

  subnet_id              = var.private_subnet_ids[count.index % length(var.private_subnet_ids)]
  vpc_security_group_ids = [var.ec2_security_group_id]

  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name

  user_data = file("${path.module}/userdata.sh")

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"  # Allows the instance to access metadata.
    http_tokens                 = "required" # Enforces IMDSv2, requiring session tokens for security.
    http_put_response_hop_limit = 1          # Limits metadata requests to the instance only (prevents hop to other instances).
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-app-server-${count.index + 1}"
  })
}

# Associate EC2 instance to target group
resource "aws_lb_target_group_attachment" "app_server" {
  count            = var.instance_count
  target_group_arn = aws_lb_target_group.main.arn
  target_id        = aws_instance.app_server[count.index].id
  port             = var.target_port
}
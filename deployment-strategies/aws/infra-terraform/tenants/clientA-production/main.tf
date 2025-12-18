# Hybrid Deployment - Client A Production
# Combines Fargate (critical services) + EC2 Spot (batch) + Lambda (background)

terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {}
}

provider "aws" {
  region = var.region
}

# Get current AWS account ID
data "aws_caller_identity" "current" {}

# Get latest ECS-optimized AMI
data "aws_ami" "ecs_optimized" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-ecs-hvm-*-x86_64-ebs"]
  }
}

locals {
  name_prefix = "${var.client}-${var.env}"
  account_id  = data.aws_caller_identity.current.account_id

  # Fargate Services (Critical - High Traffic)
  fargate_services = {
    rest-api = {
      cpu                   = 1024
      memory                = 2048
      container_port        = 4000
      desired_count         = 2
      min_count             = 2
      max_count             = 10
      health_check_path     = "/api/healthz"
      hostname              = var.hostnames.rest_api
      alb_priority          = 10
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "rest-api" }
      ]
    }
    crm-admin = {
      cpu                   = 1024
      memory                = 2048
      container_port        = 3000
      desired_count         = 1
      min_count             = 1
      max_count             = 5
      health_check_path     = "/api/health"
      hostname              = var.hostnames.crm_admin
      alb_priority          = 20
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "crm-admin" }
      ]
    }
    crm-client = {
      cpu                   = 1024
      memory                = 2048
      container_port        = 3001
      desired_count         = 1
      min_count             = 1
      max_count             = 5
      health_check_path     = "/api/health"
      hostname              = var.hostnames.crm_client
      alb_priority          = 30
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "crm-client" }
      ]
    }
    mt5-sockets-service = {
      cpu                   = 1024
      memory                = 2048
      container_port        = 4015
      desired_count         = 2
      min_count             = 2
      max_count             = 10
      health_check_path     = "/healthz"
      hostname              = var.hostnames.mt5_sockets
      alb_priority          = 40
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "mt5-sockets-service" }
      ]
    }
    mt5-manager-microservice = {
      cpu                   = 1024
      memory                = 2048
      container_port        = 4100
      desired_count         = 1
      min_count             = 1
      max_count             = 3
      health_check_path     = "/healthz"
      hostname              = var.hostnames.mt5_manager
      alb_priority          = 60
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "mt5-manager-microservice" }
      ]
    }
    notification-microservice = {
      cpu                   = 1024
      memory                = 2048
      container_port        = 4010
      desired_count         = 1
      min_count             = 1
      max_count             = 5
      health_check_path     = "/healthz"
      hostname              = var.hostnames.notification
      alb_priority          = 50
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "notification-microservice" }
      ]
    }
  }

  # EC2 Spot Services (Batch Processing)
  ec2_services = {
    mt5-history-microservice = {
      memory                = 1024
      container_port        = 4200
      desired_count         = 1
      min_count             = 1
      max_count             = 3
      health_check_path     = "/healthz"
      environment_variables = [
        { name = "NODE_ENV", value = var.env },
        { name = "SERVICE_NAME", value = "mt5-history-microservice" }
      ]
    }
  }

  # Lambda Services (Background Jobs)
  lambda_functions = {
    mail-microservice = {
      memory_mb             = 1024
      timeout_seconds       = 30
      environment_variables = {
        NODE_ENV     = var.env
        SERVICE_NAME = "mail-microservice"
      }
      sqs_trigger_queue_arn = ""  # Set this to your SQS queue ARN
      schedule_expression   = ""   # Not scheduled, triggered by queue
    }
    mail-microservice-cron = {
      memory_mb             = 512
      timeout_seconds       = 60
      environment_variables = {
        NODE_ENV     = var.env
        SERVICE_NAME = "mail-microservice-cron"
      }
      sqs_trigger_queue_arn = ""                    # Not triggered by queue
      schedule_expression   = "rate(5 minutes)"     # Runs every 5 minutes
    }
  }

  # All services for ECR
  all_services = concat(
    keys(local.fargate_services),
    keys(local.ec2_services),
    keys(local.lambda_functions)
  )
}

# ═══════════════════════════════════════════════════════════
# NETWORKING
# ═══════════════════════════════════════════════════════════

module "vpc" {
  source = "../../modules/vpc"

  name_prefix        = local.name_prefix
  vpc_cidr           = "10.${var.env == "production" ? 42 : 24}.0.0/16"
  region             = var.region
  availability_zones = ["${var.region}a", "${var.region}b", "${var.region}c"]

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
    Strategy    = "Hybrid"
  }
}

# ═══════════════════════════════════════════════════════════
# SECURITY GROUPS
# ═══════════════════════════════════════════════════════════

module "security_groups" {
  source = "../../modules/security-groups"

  name_prefix = local.name_prefix
  vpc_id      = module.vpc.vpc_id
  vpc_cidr    = module.vpc.vpc_cidr

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# SSL CERTIFICATE (DNS Validation)
# ═══════════════════════════════════════════════════════════

resource "aws_acm_certificate" "wildcard" {
  domain_name               = "*.${var.domain}"
  subject_alternative_names = [var.domain]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name        = "wildcard-${local.name_prefix}"
    Environment = var.env
    Client      = var.client
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# APPLICATION LOAD BALANCER
# ═══════════════════════════════════════════════════════════

module "alb" {
  source = "../../modules/alb"

  name_prefix          = local.name_prefix
  vpc_id               = module.vpc.vpc_id
  public_subnet_ids    = module.vpc.public_subnet_ids
  alb_security_group_id = module.security_groups.alb_sg_id
  certificate_arn      = aws_acm_certificate.wildcard.arn

  enable_deletion_protection = var.env == "production" ? true : false
  access_logs_enabled        = false

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# CONTAINER REGISTRY (ECR)
# ═══════════════════════════════════════════════════════════

module "ecr" {
  source = "../../modules/ecr"

  name_prefix      = local.name_prefix
  repository_names = local.all_services
  scan_on_push     = true

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# FARGATE SERVICES (Critical Public Services)
# ═══════════════════════════════════════════════════════════

module "ecs_fargate" {
  source = "../../modules/ecs-fargate"

  name_prefix                = "${local.name_prefix}-fargate"
  region                     = var.region
  account_id                 = local.account_id
  vpc_id                     = module.vpc.vpc_id
  private_subnet_ids         = module.vpc.private_subnet_ids
  ecs_security_group_id      = module.security_groups.ecs_fargate_tasks_sg_id
  alb_https_listener_arn     = module.alb.https_listener_arn
  alb_https_test_listener_arn = module.alb.https_test_listener_arn
  ecr_repository_url         = module.ecr.base_url

  services = local.fargate_services

  log_retention_days = var.env == "production" ? 30 : 14

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
    Platform    = "Fargate"
  }
}

# ═══════════════════════════════════════════════════════════
# EC2 SPOT SERVICES (Batch Processing)
# ═══════════════════════════════════════════════════════════

module "ec2_spot" {
  source = "../../modules/ec2-spot"

  name_prefix            = "${local.name_prefix}-ec2"
  region                 = var.region
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnet_ids
  ec2_security_group_id  = module.security_groups.ec2_instances_sg_id
  ecr_repository_url     = module.ecr.base_url

  ami_id = data.aws_ami.ecs_optimized.id

  instance_types = ["t3.medium", "t3a.medium"]  # Diversification for spot
  min_instances  = 1
  max_instances  = 3
  desired_instances = 1

  on_demand_base_capacity = 0                    # 0 on-demand (all spot for cost savings)
  on_demand_percentage    = 0                    # 0% on-demand above base

  services = local.ec2_services

  log_retention_days = var.env == "production" ? 30 : 14

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
    Platform    = "EC2Spot"
  }
}

# ═══════════════════════════════════════════════════════════
# LAMBDA SERVICES (Background Jobs)
# ═══════════════════════════════════════════════════════════

module "lambda" {
  source = "../../modules/lambda"

  name_prefix        = "${local.name_prefix}-lambda"
  region             = var.region
  account_id         = local.account_id
  environment        = var.env
  ecr_repository_url = module.ecr.base_url

  functions = local.lambda_functions

  attach_to_vpc           = var.lambda_attach_to_vpc
  private_subnet_ids      = var.lambda_attach_to_vpc ? module.vpc.private_subnet_ids : []
  lambda_security_group_id = var.lambda_attach_to_vpc ? module.security_groups.lambda_sg_id : ""

  enable_dlq         = true
  log_retention_days = var.env == "production" ? 30 : 14

  tags = {
    Client      = var.client
    Environment = var.env
    ManagedBy   = "Terraform"
    Platform    = "Lambda"
  }
}

# ═══════════════════════════════════════════════════════════
# OUTPUTS
# ═══════════════════════════════════════════════════════════

output "alb_dns_name" {
  description = "DNS name of the load balancer - Point your DNS to this!"
  value       = module.alb.alb_dns_name
}

output "acm_certificate_validation_records" {
  description = "DNS records needed for SSL certificate validation"
  value = {
    for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  }
}

output "dns_configuration_guide" {
  description = "Complete DNS configuration guide"
  value = <<-EOT
    
    ═══════════════════════════════════════════════════════════
    🌐 DNS CONFIGURATION REQUIRED - ${upper(var.env)}
    ═══════════════════════════════════════════════════════════
    
    CLIENT MANAGES DNS (Cloudflare, GoDaddy, etc.)
    Add these records to your DNS provider:
    
    ───────────────────────────────────────────────────────────
    STEP 1: SSL VALIDATION RECORD
    ───────────────────────────────────────────────────────────
    
    Type: CNAME
    Name: ${[for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.resource_record_name][0]}
    Value: ${[for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.resource_record_value][0]}
    
    ───────────────────────────────────────────────────────────
    STEP 2: SERVICE RECORDS (All point to ALB)
    ───────────────────────────────────────────────────────────
    
    ALB DNS: ${module.alb.alb_dns_name}
    
    ${var.hostnames.rest_api}        → ${module.alb.alb_dns_name}
    ${var.hostnames.crm_admin}       → ${module.alb.alb_dns_name}
    ${var.hostnames.crm_client}      → ${module.alb.alb_dns_name}
    ${var.hostnames.mt5_sockets}     → ${module.alb.alb_dns_name}
    ${var.hostnames.notification}    → ${module.alb.alb_dns_name}
    ${var.hostnames.mt5_manager}     → ${module.alb.alb_dns_name}
    
    ⚠️ Cloudflare: DISABLE PROXY (grey cloud)
    
    ═══════════════════════════════════════════════════════════
  EOT
}

output "infrastructure_summary" {
  description = "Summary of deployed infrastructure"
  value = {
    deployment_strategy = "Hybrid (Fargate + EC2 Spot + Lambda)"
    fargate_services    = keys(local.fargate_services)
    ec2_services        = keys(local.ec2_services)
    lambda_functions    = keys(local.lambda_functions)
    total_services      = length(local.all_services)
    estimated_cost      = "$360/month"
  }
}

output "service_endpoints" {
  description = "Public service endpoints"
  value = {
    rest_api      = "https://${var.hostnames.rest_api}"
    crm_admin     = "https://${var.hostnames.crm_admin}"
    crm_client    = "https://${var.hostnames.crm_client}"
    mt5_sockets   = "https://${var.hostnames.mt5_sockets}"
    notification  = "https://${var.hostnames.notification}"
    mt5_manager   = "https://${var.hostnames.mt5_manager}"
  }
}

output "ecs_fargate_cluster" {
  description = "ECS Fargate cluster name"
  value       = module.ecs_fargate.cluster_name
}

output "ecs_ec2_cluster" {
  description = "ECS EC2 Spot cluster name"
  value       = module.ec2_spot.cluster_name
}

output "ecr_repositories" {
  description = "ECR repository URLs"
  value       = module.ecr.repository_urls
}

output "lambda_functions" {
  description = "Lambda function names"
  value       = module.lambda.function_names
}


# Hybrid Deployment - Internal (Dev + QA)
# Development company's shared environment
# Lower resource allocation for cost optimization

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
  name_prefix = "internal"  # Shared by all clients
  account_id  = data.aws_caller_identity.current.account_id

  # Fargate Services - Dev Environment (Lower resources)
  fargate_services_dev = {
    rest-api = {
      cpu                   = 256
      memory                = 512
      container_port        = 4000
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/api/healthz"
      hostname              = var.hostnames.dev.rest_api
      alb_priority          = 10
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "rest-api" },
        { name = "ENVIRONMENT", value = "dev" }
      ]
    }
    crm-admin = {
      cpu                   = 256
      memory                = 512
      container_port        = 3000
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/api/health"
      hostname              = var.hostnames.dev.crm_admin
      alb_priority          = 20
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "crm-admin" }
      ]
    }
    crm-client = {
      cpu                   = 256
      memory                = 512
      container_port        = 3001
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/api/health"
      hostname              = var.hostnames.dev.crm_client
      alb_priority          = 30
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "crm-client" }
      ]
    }
    mt5-sockets-service = {
      cpu                   = 256
      memory                = 512
      container_port        = 4015
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/healthz"
      hostname              = var.hostnames.dev.mt5_sockets
      alb_priority          = 40
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "mt5-sockets-service" }
      ]
    }
    mt5-manager-microservice = {
      cpu                   = 256
      memory                = 512
      container_port        = 4100
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/healthz"
      hostname              = var.hostnames.dev.mt5_manager
      alb_priority          = 60
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "mt5-manager-microservice" }
      ]
    }
    notification-microservice = {
      cpu                   = 256
      memory                = 512
      container_port        = 4010
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/healthz"
      hostname              = var.hostnames.dev.notification
      alb_priority          = 50
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "notification-microservice" }
      ]
    }
  }

  # Fargate Services - QA Environment (Lower resources)
  fargate_services_qa = {
    rest-api = {
      cpu                   = 256
      memory                = 512
      container_port        = 4000
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/api/healthz"
      hostname              = var.hostnames.qa.rest_api
      alb_priority          = 110
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "rest-api" },
        { name = "ENVIRONMENT", value = "qa" }
      ]
    }
    crm-admin = {
      cpu                   = 256
      memory                = 512
      container_port        = 3000
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/api/health"
      hostname              = var.hostnames.qa.crm_admin
      alb_priority          = 120
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "crm-admin" }
      ]
    }
    crm-client = {
      cpu                   = 256
      memory                = 512
      container_port        = 3001
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/api/health"
      hostname              = var.hostnames.qa.crm_client
      alb_priority          = 130
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "crm-client" }
      ]
    }
    mt5-sockets-service = {
      cpu                   = 256
      memory                = 512
      container_port        = 4015
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/healthz"
      hostname              = var.hostnames.qa.mt5_sockets
      alb_priority          = 140
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "mt5-sockets-service" }
      ]
    }
    mt5-manager-microservice = {
      cpu                   = 256
      memory                = 512
      container_port        = 4100
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/healthz"
      hostname              = var.hostnames.qa.mt5_manager
      alb_priority          = 160
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "mt5-manager-microservice" }
      ]
    }
    notification-microservice = {
      cpu                   = 256
      memory                = 512
      container_port        = 4010
      desired_count         = 1
      min_count             = 1
      max_count             = 2
      health_check_path     = "/healthz"
      hostname              = var.hostnames.qa.notification
      alb_priority          = 150
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "notification-microservice" }
      ]
    }
  }

  # EC2 Spot Services - Dev (1 instance shared)
  ec2_services_dev = {
    mt5-history-microservice = {
      memory                = 512
      container_port        = 4200
      desired_count         = 1
      min_count             = 1
      max_count             = 1
      health_check_path     = "/healthz"
      environment_variables = [
        { name = "NODE_ENV", value = "dev" },
        { name = "SERVICE_NAME", value = "mt5-history-microservice" }
      ]
    }
  }

  # EC2 Spot Services - QA (1 instance shared)
  ec2_services_qa = {
    mt5-history-microservice = {
      memory                = 512
      container_port        = 4200
      desired_count         = 1
      min_count             = 1
      max_count             = 1
      health_check_path     = "/healthz"
      environment_variables = [
        { name = "NODE_ENV", value = "qa" },
        { name = "SERVICE_NAME", value = "mt5-history-microservice" }
      ]
    }
  }

  # Lambda Services - Dev
  lambda_functions_dev = {
    mail-microservice = {
      memory_mb             = 512
      timeout_seconds       = 30
      environment_variables = {
        NODE_ENV     = "dev"
        SERVICE_NAME = "mail-microservice"
      }
      sqs_trigger_queue_arn = ""
      schedule_expression   = ""
    }
    mail-microservice-cron = {
      memory_mb             = 256
      timeout_seconds       = 60
      environment_variables = {
        NODE_ENV     = "dev"
        SERVICE_NAME = "mail-microservice-cron"
      }
      sqs_trigger_queue_arn = ""
      schedule_expression   = "rate(10 minutes)"
    }
  }

  # Lambda Services - QA
  lambda_functions_qa = {
    mail-microservice = {
      memory_mb             = 512
      timeout_seconds       = 30
      environment_variables = {
        NODE_ENV     = "qa"
        SERVICE_NAME = "mail-microservice"
      }
      sqs_trigger_queue_arn = ""
      schedule_expression   = ""
    }
    mail-microservice-cron = {
      memory_mb             = 256
      timeout_seconds       = 60
      environment_variables = {
        NODE_ENV     = "qa"
        SERVICE_NAME = "mail-microservice-cron"
      }
      sqs_trigger_queue_arn = ""
      schedule_expression   = "rate(10 minutes)"
    }
  }

  # All services for ECR
  all_services = [
    "rest-api",
    "crm-admin",
    "crm-client",
    "mt5-sockets-service",
    "notification-microservice",
    "mt5-manager-microservice",
    "mt5-history-microservice",
    "mail-microservice",
    "mail-microservice-cron"
  ]

  # Combine all Fargate services for single module call
  fargate_services_combined = merge(
    { for k, v in local.fargate_services_dev : "dev-${k}" => v },
    { for k, v in local.fargate_services_qa : "qa-${k}" => v }
  )

  # Combine all EC2 services
  ec2_services_combined = merge(
    { for k, v in local.ec2_services_dev : "dev-${k}" => v },
    { for k, v in local.ec2_services_qa : "qa-${k}" => v }
  )

  # Combine all Lambda functions
  lambda_functions_combined = merge(
    { for k, v in local.lambda_functions_dev : "dev-${k}" => v },
    { for k, v in local.lambda_functions_qa : "qa-${k}" => v }
  )
}

# ═══════════════════════════════════════════════════════════
# NETWORKING
# ═══════════════════════════════════════════════════════════

module "vpc" {
  source = "../../modules/vpc"

  name_prefix        = local.name_prefix
  vpc_cidr           = "10.10.0.0/16"  # Internal uses 10.10.x.x
  region             = var.region
  availability_zones = ["${var.region}a", "${var.region}b", "${var.region}c"]

  tags = {
    Client      = "internal"
    Environment = "dev-qa"
    ManagedBy   = "Terraform"
    Strategy    = "Hybrid"
    Shared      = "true"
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
    Client      = "internal"
    Environment = "dev-qa"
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
    Environment = "dev-qa"
    Client      = "internal"
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# APPLICATION LOAD BALANCER
# ═══════════════════════════════════════════════════════════

module "alb" {
  source = "../../modules/alb"

  name_prefix           = local.name_prefix
  vpc_id                = module.vpc.vpc_id
  public_subnet_ids     = module.vpc.public_subnet_ids
  alb_security_group_id = module.security_groups.alb_sg_id
  certificate_arn       = aws_acm_certificate.wildcard.arn

  enable_deletion_protection = false  # Dev/QA can be destroyed
  access_logs_enabled        = false

  tags = {
    Client      = "internal"
    Environment = "dev-qa"
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# CONTAINER REGISTRY (ECR) - Shared for all services
# ═══════════════════════════════════════════════════════════

module "ecr" {
  source = "../../modules/ecr"

  name_prefix      = local.name_prefix
  repository_names = local.all_services
  scan_on_push     = true

  tags = {
    Client      = "internal"
    Environment = "shared"
    ManagedBy   = "Terraform"
  }
}

# ═══════════════════════════════════════════════════════════
# FARGATE SERVICES (Dev + QA)
# ═══════════════════════════════════════════════════════════

module "ecs_fargate" {
  source = "../../modules/ecs-fargate"

  name_prefix                 = "${local.name_prefix}-fargate"
  region                      = var.region
  account_id                  = local.account_id
  vpc_id                      = module.vpc.vpc_id
  private_subnet_ids          = module.vpc.private_subnet_ids
  ecs_security_group_id       = module.security_groups.ecs_fargate_tasks_sg_id
  alb_https_listener_arn      = module.alb.https_listener_arn
  alb_https_test_listener_arn = module.alb.https_test_listener_arn
  ecr_repository_url          = module.ecr.base_url

  services = local.fargate_services_combined

  log_retention_days = 14  # Shorter retention for dev/qa

  tags = {
    Client      = "internal"
    Environment = "dev-qa"
    ManagedBy   = "Terraform"
    Platform    = "Fargate"
  }
}

# ═══════════════════════════════════════════════════════════
# EC2 SPOT SERVICES (Dev + QA Shared)
# ═══════════════════════════════════════════════════════════

module "ec2_spot" {
  source = "../../modules/ec2-spot"

  name_prefix           = "${local.name_prefix}-ec2"
  region                = var.region
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  ec2_security_group_id = module.security_groups.ec2_instances_sg_id
  ecr_repository_url    = module.ecr.base_url

  ami_id = data.aws_ami.ecs_optimized.id

  instance_types    = ["t3.small"]  # Smaller for dev/qa
  min_instances     = 1
  max_instances     = 2
  desired_instances = 1

  on_demand_base_capacity = 0
  on_demand_percentage    = 0

  services = local.ec2_services_combined

  log_retention_days = 14

  tags = {
    Client      = "internal"
    Environment = "dev-qa"
    ManagedBy   = "Terraform"
    Platform    = "EC2Spot"
  }
}

# ═══════════════════════════════════════════════════════════
# LAMBDA SERVICES (Dev + QA)
# ═══════════════════════════════════════════════════════════

module "lambda" {
  source = "../../modules/lambda"

  name_prefix        = "${local.name_prefix}-lambda"
  region             = var.region
  account_id         = local.account_id
  environment        = "dev-qa"
  ecr_repository_url = module.ecr.base_url

  functions = local.lambda_functions_combined

  attach_to_vpc            = false  # Dev/QA doesn't need VPC attachment
  private_subnet_ids       = []
  lambda_security_group_id = ""

  enable_dlq         = true
  log_retention_days = 14

  tags = {
    Client      = "internal"
    Environment = "dev-qa"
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
    🌐 DNS CONFIGURATION - INTERNAL (DEV + QA)
    ═══════════════════════════════════════════════════════════
    
    Company manages DNS (Cloudflare, GoDaddy, etc.)
    Add these records to your DNS provider:
    
    ───────────────────────────────────────────────────────────
    STEP 1: SSL VALIDATION RECORD
    ───────────────────────────────────────────────────────────
    
    Type: CNAME
    Name: ${[for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.resource_record_name][0]}
    Value: ${[for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.resource_record_value][0]}
    
    ───────────────────────────────────────────────────────────
    STEP 2: DEV SERVICE RECORDS (All point to ALB)
    ───────────────────────────────────────────────────────────
    
    ALB DNS: ${module.alb.alb_dns_name}
    
    ${var.hostnames.dev.rest_api}        → ${module.alb.alb_dns_name}
    ${var.hostnames.dev.crm_admin}       → ${module.alb.alb_dns_name}
    ${var.hostnames.dev.crm_client}      → ${module.alb.alb_dns_name}
    ${var.hostnames.dev.mt5_sockets}     → ${module.alb.alb_dns_name}
    ${var.hostnames.dev.notification}    → ${module.alb.alb_dns_name}
    ${var.hostnames.dev.mt5_manager}     → ${module.alb.alb_dns_name}
    
    ───────────────────────────────────────────────────────────
    STEP 3: QA SERVICE RECORDS (All point to ALB)
    ───────────────────────────────────────────────────────────
    
    ${var.hostnames.qa.rest_api}         → ${module.alb.alb_dns_name}
    ${var.hostnames.qa.crm_admin}        → ${module.alb.alb_dns_name}
    ${var.hostnames.qa.crm_client}       → ${module.alb.alb_dns_name}
    ${var.hostnames.qa.mt5_sockets}      → ${module.alb.alb_dns_name}
    ${var.hostnames.qa.notification}     → ${module.alb.alb_dns_name}
    ${var.hostnames.qa.mt5_manager}      → ${module.alb.alb_dns_name}
    
    ⚠️ Cloudflare: DISABLE PROXY (grey cloud)
    
    ═══════════════════════════════════════════════════════════
    
  EOT
}

output "infrastructure_summary" {
  description = "Summary of deployed infrastructure"
  value = {
    deployment_strategy = "Hybrid (Fargate + EC2 Spot + Lambda)"
    environments        = ["dev", "qa"]
    fargate_services    = 12  # 6 dev + 6 qa
    ec2_services        = 2   # 1 dev + 1 qa
    lambda_functions    = 4   # 2 dev + 2 qa
    total_services      = 18  # Total tasks
    estimated_cost      = "$120/month (shared across all clients)"
  }
}

output "service_endpoints" {
  description = "Public service endpoints"
  value = {
    dev = {
      rest_api     = "https://${var.hostnames.dev.rest_api}"
      crm_admin    = "https://${var.hostnames.dev.crm_admin}"
      crm_client   = "https://${var.hostnames.dev.crm_client}"
      mt5_sockets  = "https://${var.hostnames.dev.mt5_sockets}"
      notification = "https://${var.hostnames.dev.notification}"
      mt5_manager  = "https://${var.hostnames.dev.mt5_manager}"
    }
    qa = {
      rest_api     = "https://${var.hostnames.qa.rest_api}"
      crm_admin    = "https://${var.hostnames.qa.crm_admin}"
      crm_client   = "https://${var.hostnames.qa.crm_client}"
      mt5_sockets  = "https://${var.hostnames.qa.mt5_sockets}"
      notification = "https://${var.hostnames.qa.notification}"
      mt5_manager  = "https://${var.hostnames.qa.mt5_manager}"
    }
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



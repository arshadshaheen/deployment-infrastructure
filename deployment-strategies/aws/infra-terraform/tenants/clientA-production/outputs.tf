# Outputs for Hybrid Deployment - Client A Production

# DNS Configuration
output "alb_dns_name" {
  description = "Point your DNS provider to this ALB DNS name"
  value       = module.alb.alb_dns_name
}

output "acm_certificate_arn" {
  description = "SSL certificate ARN"
  value       = aws_acm_certificate.wildcard.arn
}

output "acm_certificate_status" {
  description = "SSL certificate status (should be ISSUED after DNS validation)"
  value       = aws_acm_certificate.wildcard.status
}

output "acm_certificate_validation_records" {
  description = "Add these DNS records to your DNS provider for SSL validation"
  value = {
    for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  }
}

# Service Information
output "service_endpoints" {
  description = "Public service endpoints (after DNS configured)"
  value = {
    rest_api      = "https://${var.hostnames.rest_api}"
    crm_admin     = "https://${var.hostnames.crm_admin}"
    crm_client    = "https://${var.hostnames.crm_client}"
    mt5_sockets   = "https://${var.hostnames.mt5_sockets}"
    notification  = "https://${var.hostnames.notification}"
    mt5_manager   = "https://${var.hostnames.mt5_manager}"
  }
}

# ECS Clusters
output "ecs_fargate_cluster_name" {
  description = "Fargate cluster name"
  value       = module.ecs_fargate.cluster_name
}

output "ecs_ec2_cluster_name" {
  description = "EC2 Spot cluster name"
  value       = module.ec2_spot.cluster_name
}

# ECR
output "ecr_repositories" {
  description = "ECR repository URLs"
  value       = module.ecr.repository_urls
}

output "ecr_base_url" {
  description = "ECR base URL"
  value       = module.ecr.base_url
}

# Lambda
output "lambda_function_names" {
  description = "Lambda function names"
  value       = module.lambda.function_names
}

output "lambda_function_arns" {
  description = "Lambda function ARNs"
  value       = module.lambda.function_arns
}

# Networking
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

# Deployment Summary
output "deployment_summary" {
  description = "Summary of hybrid deployment"
  value = <<-EOT
    
    ═══════════════════════════════════════════════════════════
    🎯 HYBRID DEPLOYMENT SUMMARY - ${upper(var.env)}
    ═══════════════════════════════════════════════════════════
    
    Client: ${var.client}
    Environment: ${var.env}
    Region: ${var.region}
    
    ───────────────────────────────────────────────────────────
    SERVICES DEPLOYED:
    ───────────────────────────────────────────────────────────
    
    ☁️  Fargate (6 services):
        • rest-api, crm-admin, crm-client
        • mt5-sockets, notification, mt5-manager
        
    💻 EC2 Spot (1 service):
        • mt5-history-microservice
        
    λ  Lambda (2 functions):
        • mail-microservice
        • mail-microservice-cron
    
    ───────────────────────────────────────────────────────────
    INFRASTRUCTURE:
    ───────────────────────────────────────────────────────────
    
    VPC:            ${module.vpc.vpc_id}
    Fargate Cluster: ${module.ecs_fargate.cluster_name}
    EC2 Cluster:    ${module.ec2_spot.cluster_name}
    ALB DNS:        ${module.alb.alb_dns_name}
    
    ───────────────────────────────────────────────────────────
    NEXT STEPS:
    ───────────────────────────────────────────────────────────
    
    1. Configure DNS (see dns_configuration_guide output)
    2. Wait for SSL validation
    3. Deploy services via GitHub Actions
    4. Verify all endpoints
    
    ═══════════════════════════════════════════════════════════
    
  EOT
}

output "dns_configuration_guide" {
  description = "Step-by-step DNS configuration guide"
  value = <<-EOT
    
    ═══════════════════════════════════════════════════════════
    🌐 DNS CONFIGURATION - ${upper(var.env)}
    ═══════════════════════════════════════════════════════════
    
    Go to your DNS provider (Cloudflare, GoDaddy, etc.)
    
    ───────────────────────────────────────────────────────────
    STEP 1: SSL VALIDATION (1 CNAME record)
    ───────────────────────────────────────────────────────────
    
    Add this exact record for SSL validation:
    
    ${jsonencode({
      for dvo in aws_acm_certificate.wildcard.domain_validation_options : dvo.domain_name => {
        Type  = "CNAME"
        Name  = dvo.resource_record_name
        Value = dvo.resource_record_value
      }
    })}
    
    ───────────────────────────────────────────────────────────
    STEP 2: SERVICE CNAMES (6 records)
    ───────────────────────────────────────────────────────────
    
    All point to: ${module.alb.alb_dns_name}
    
    ${var.hostnames.rest_api}        → ${module.alb.alb_dns_name}
    ${var.hostnames.crm_admin}       → ${module.alb.alb_dns_name}
    ${var.hostnames.crm_client}      → ${module.alb.alb_dns_name}
    ${var.hostnames.mt5_sockets}     → ${module.alb.alb_dns_name}
    ${var.hostnames.notification}    → ${module.alb.alb_dns_name}
    ${var.hostnames.mt5_manager}     → ${module.alb.alb_dns_name}
    
    ⚠️ CLOUDFLARE USERS: Disable proxy (grey cloud, NOT orange)
    
    ───────────────────────────────────────────────────────────
    STEP 3: VERIFY
    ───────────────────────────────────────────────────────────
    
    # Check SSL validation
    aws acm describe-certificate --certificate-arn ${aws_acm_certificate.wildcard.arn}
    
    # Wait for Status: "ISSUED"
    
    # Test endpoints
    curl https://${var.hostnames.rest_api}/api/healthz
    
    ═══════════════════════════════════════════════════════════
    
  EOT
}

output "next_steps" {
  description = "What to do after Terraform deployment"
  value = <<-EOT
    
    ✅ Infrastructure deployed successfully!
    
    📋 NEXT STEPS:
    
    1. Configure DNS:
       terraform output dns_configuration_guide
    
    2. Wait for SSL validation (5-30 min):
       aws acm describe-certificate --certificate-arn ${aws_acm_certificate.wildcard.arn}
    
    3. Configure GitHub Secrets for all 9 services:
       AWS_ROLE_ARN, AWS_REGION, ECR_REGISTRY
    
    4. Deploy services:
       git push origin production-clientA
    
    5. Verify:
       curl https://${var.hostnames.rest_api}/api/healthz
    
  EOT
}


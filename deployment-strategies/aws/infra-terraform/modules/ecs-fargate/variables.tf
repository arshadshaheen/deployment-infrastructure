# ECS Fargate Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "account_id" {
  description = "AWS account ID"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for ECS tasks"
  type        = list(string)
}

variable "ecs_security_group_id" {
  description = "Security group ID for ECS tasks"
  type        = string
}

variable "alb_https_listener_arn" {
  description = "ARN of ALB HTTPS listener (port 443)"
  type        = string
}

variable "alb_https_test_listener_arn" {
  description = "ARN of ALB HTTPS test listener (port 8443)"
  type        = string
}

variable "ecr_repository_url" {
  description = "Base URL for ECR repositories"
  type        = string
}

variable "services" {
  description = "Map of services to deploy on Fargate"
  type = map(object({
    cpu                    = number
    memory                 = number
    container_port         = number
    desired_count          = number
    min_count              = number
    max_count              = number
    health_check_path      = string
    hostname               = string
    alb_priority           = number
    environment_variables  = list(object({
      name  = string
      value = string
    }))
  }))
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 30
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default     = {}
}


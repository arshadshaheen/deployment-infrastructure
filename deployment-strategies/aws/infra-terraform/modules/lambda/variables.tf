# Lambda Module Variables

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

variable "environment" {
  description = "Environment name (dev, qa, staging, production)"
  type        = string
}

variable "ecr_repository_url" {
  description = "Base URL for ECR repositories"
  type        = string
}

variable "functions" {
  description = "Map of Lambda functions to deploy"
  type = map(object({
    memory_mb              = number
    timeout_seconds        = number
    environment_variables  = map(string)
    sqs_trigger_queue_arn  = string # Optional: SQS queue ARN to trigger function
    schedule_expression    = string # Optional: EventBridge cron expression (e.g., "rate(5 minutes)")
  }))
}

variable "attach_to_vpc" {
  description = "Whether to attach Lambda functions to VPC"
  type        = bool
  default     = false
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs (required if attach_to_vpc is true)"
  type        = list(string)
  default     = []
}

variable "lambda_security_group_id" {
  description = "Security group ID for Lambda (required if attach_to_vpc is true)"
  type        = string
  default     = ""
}

variable "enable_dlq" {
  description = "Enable Dead Letter Queue for failed invocations"
  type        = bool
  default     = true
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


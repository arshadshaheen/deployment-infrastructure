# EC2 Spot Module Variables

variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for EC2 instances"
  type        = list(string)
}

variable "ec2_security_group_id" {
  description = "Security group ID for EC2 instances"
  type        = string
}

variable "ecr_repository_url" {
  description = "Base URL for ECR repositories"
  type        = string
}

variable "ami_id" {
  description = "ECS-optimized AMI ID (leave empty for auto-detect latest)"
  type        = string
  default     = ""
}

variable "instance_types" {
  description = "List of instance types for spot diversification"
  type        = list(string)
  default     = ["t3.medium", "t3a.medium", "t4g.medium"]
}

variable "min_instances" {
  description = "Minimum number of EC2 instances"
  type        = number
  default     = 1
}

variable "max_instances" {
  description = "Maximum number of EC2 instances"
  type        = number
  default     = 3
}

variable "desired_instances" {
  description = "Desired number of EC2 instances"
  type        = number
  default     = 1
}

variable "on_demand_base_capacity" {
  description = "Number of on-demand instances as base"
  type        = number
  default     = 0
}

variable "on_demand_percentage" {
  description = "Percentage of on-demand instances above base"
  type        = number
  default     = 0
}

variable "services" {
  description = "Map of services to deploy on EC2"
  type = map(object({
    memory                = number
    container_port        = number
    desired_count         = number
    min_count             = number
    max_count             = number
    health_check_path     = string
    environment_variables = list(object({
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


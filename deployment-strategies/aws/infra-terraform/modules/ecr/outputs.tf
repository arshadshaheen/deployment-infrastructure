# ECR Module Outputs

output "repository_urls" {
  description = "Map of ECR repository URLs"
  value       = { for k, v in aws_ecr_repository.repos : k => v.repository_url }
}

output "repository_arns" {
  description = "Map of ECR repository ARNs"
  value       = { for k, v in aws_ecr_repository.repos : k => v.arn }
}

output "repository_registry_ids" {
  description = "Map of ECR repository registry IDs"
  value       = { for k, v in aws_ecr_repository.repos : k => v.registry_id }
}

output "base_url" {
  description = "Base ECR URL (without repository name)"
  value       = length(aws_ecr_repository.repos) > 0 ? split("/", values(aws_ecr_repository.repos)[0].repository_url)[0] : ""
}


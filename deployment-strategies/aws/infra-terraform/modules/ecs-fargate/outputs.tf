# ECS Fargate Module Outputs

output "cluster_id" {
  description = "ECS cluster ID"
  value       = aws_ecs_cluster.main.id
}

output "cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.main.name
}

output "cluster_arn" {
  description = "ECS cluster ARN"
  value       = aws_ecs_cluster.main.arn
}

output "service_names" {
  description = "Map of service names"
  value       = { for k, v in aws_ecs_service.main : k => v.name }
}

output "service_arns" {
  description = "Map of service ARNs"
  value       = { for k, v in aws_ecs_service.main : k => v.id }
}

output "task_definition_arns" {
  description = "Map of task definition ARNs"
  value       = { for k, v in aws_ecs_task_definition.services : k => v.arn }
}

output "blue_target_group_arns" {
  description = "Map of blue target group ARNs"
  value       = { for k, v in aws_lb_target_group.blue : k => v.arn }
}

output "green_target_group_arns" {
  description = "Map of green target group ARNs"
  value       = { for k, v in aws_lb_target_group.green : k => v.arn }
}

output "codedeploy_app_name" {
  description = "CodeDeploy application name"
  value       = aws_codedeploy_app.ecs.name
}

output "codedeploy_deployment_groups" {
  description = "Map of CodeDeploy deployment group names"
  value       = { for k, v in aws_codedeploy_deployment_group.ecs_services : k => v.deployment_group_name }
}

output "log_groups" {
  description = "Map of CloudWatch log group names"
  value       = { for k, v in aws_cloudwatch_log_group.services : k => v.name }
}

output "task_execution_role_arn" {
  description = "ECS task execution role ARN"
  value       = aws_iam_role.ecs_task_execution.arn
}

output "task_role_arn" {
  description = "ECS task role ARN"
  value       = aws_iam_role.ecs_task.arn
}


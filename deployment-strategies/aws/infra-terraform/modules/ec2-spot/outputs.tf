# EC2 Spot Module Outputs

output "cluster_id" {
  description = "ECS cluster ID"
  value       = aws_ecs_cluster.ec2.id
}

output "cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.ec2.name
}

output "cluster_arn" {
  description = "ECS cluster ARN"
  value       = aws_ecs_cluster.ec2.arn
}

output "asg_name" {
  description = "Auto Scaling Group name"
  value       = aws_autoscaling_group.ecs_spot.name
}

output "asg_arn" {
  description = "Auto Scaling Group ARN"
  value       = aws_autoscaling_group.ecs_spot.arn
}

output "launch_template_id" {
  description = "Launch template ID"
  value       = aws_launch_template.ecs_spot.id
}

output "capacity_provider_name" {
  description = "Capacity provider name"
  value       = aws_ecs_capacity_provider.spot.name
}

output "service_names" {
  description = "Map of service names"
  value       = { for k, v in aws_ecs_service.ec2 : k => v.name }
}

output "service_arns" {
  description = "Map of service ARNs"
  value       = { for k, v in aws_ecs_service.ec2 : k => v.id }
}

output "task_definition_arns" {
  description = "Map of task definition ARNs"
  value       = { for k, v in aws_ecs_task_definition.ec2_services : k => v.arn }
}

output "log_groups" {
  description = "Map of CloudWatch log group names"
  value       = { for k, v in aws_cloudwatch_log_group.ec2_services : k => v.name }
}


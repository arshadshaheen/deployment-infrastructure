# Security Groups Module Outputs

output "alb_sg_id" {
  description = "ALB security group ID"
  value       = aws_security_group.alb.id
}

output "ecs_fargate_tasks_sg_id" {
  description = "ECS Fargate tasks security group ID"
  value       = aws_security_group.ecs_fargate_tasks.id
}

output "ec2_instances_sg_id" {
  description = "EC2 instances security group ID"
  value       = aws_security_group.ec2_instances.id
}

output "lambda_sg_id" {
  description = "Lambda security group ID"
  value       = aws_security_group.lambda.id
}

output "rds_sg_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

output "redis_sg_id" {
  description = "Redis security group ID"
  value       = aws_security_group.redis.id
}


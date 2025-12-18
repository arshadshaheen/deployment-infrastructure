# Lambda Module Outputs

output "function_names" {
  description = "Map of Lambda function names"
  value       = { for k, v in aws_lambda_function.main : k => v.function_name }
}

output "function_arns" {
  description = "Map of Lambda function ARNs"
  value       = { for k, v in aws_lambda_function.main : k => v.arn }
}

output "function_invoke_arns" {
  description = "Map of Lambda function invoke ARNs"
  value       = { for k, v in aws_lambda_function.main : k => v.invoke_arn }
}

output "function_qualified_arns" {
  description = "Map of Lambda function qualified ARNs (with version)"
  value       = { for k, v in aws_lambda_function.main : k => v.qualified_arn }
}

output "alias_arns" {
  description = "Map of Lambda alias ARNs"
  value       = { for k, v in aws_lambda_alias.main : k => v.arn }
}

output "log_groups" {
  description = "Map of CloudWatch log group names"
  value       = { for k, v in aws_cloudwatch_log_group.lambda_functions : k => v.name }
}

output "dlq_urls" {
  description = "Map of Dead Letter Queue URLs"
  value       = { for k, v in aws_sqs_queue.dlq : k => v.url }
}

output "execution_role_arns" {
  description = "Map of Lambda execution role ARNs"
  value       = { for k, v in aws_iam_role.lambda_execution : k => v.arn }
}


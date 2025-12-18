# Lambda Container Module for Hybrid Deployment
# For background services: mail-microservice, mail-microservice-cron

terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# CloudWatch Log Groups for Lambda
resource "aws_cloudwatch_log_group" "lambda_functions" {
  for_each = var.functions

  name              = "/aws/lambda/${var.name_prefix}-${each.key}"
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name     = "${var.name_prefix}-${each.key}-logs"
    Function = each.key
  })
}

# IAM Role for Lambda Execution
resource "aws_iam_role" "lambda_execution" {
  for_each = var.functions

  name_prefix = "${var.name_prefix}-${each.key}-exec-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = merge(var.tags, {
    Name     = "${var.name_prefix}-${each.key}-exec-role"
    Function = each.key
  })
}

# Attach basic Lambda execution policy
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  for_each = var.functions

  role       = aws_iam_role.lambda_execution[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Attach VPC execution policy (for VPC-attached Lambdas)
resource "aws_iam_role_policy_attachment" "lambda_vpc" {
  for_each = var.attach_to_vpc ? var.functions : {}

  role       = aws_iam_role.lambda_execution[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

# Additional permissions for Lambda functions
resource "aws_iam_role_policy" "lambda_additional" {
  for_each = var.functions

  name_prefix = "${var.name_prefix}-${each.key}-policy-"
  role        = aws_iam_role.lambda_execution[each.key].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = "arn:aws:secretsmanager:${var.region}:${var.account_id}:secret:${var.name_prefix}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "sqs:SendMessage",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = "arn:aws:sqs:${var.region}:${var.account_id}:${var.name_prefix}-*"
      }
    ]
  })
}

# Lambda Functions
resource "aws_lambda_function" "main" {
  for_each = var.functions

  function_name = "${var.name_prefix}-${each.key}"
  role          = aws_iam_role.lambda_execution[each.key].arn
  package_type  = "Image"
  image_uri     = "${var.ecr_repository_url}/${each.key}:latest"

  memory_size = each.value.memory_mb
  timeout     = each.value.timeout_seconds

  environment {
    variables = merge(
      {
        NODE_ENV     = var.environment
        SERVICE_NAME = each.key
        ENVIRONMENT  = var.environment
      },
      each.value.environment_variables
    )
  }

  # VPC configuration (optional)
  dynamic "vpc_config" {
    for_each = var.attach_to_vpc ? [1] : []
    content {
      subnet_ids         = var.private_subnet_ids
      security_group_ids = [var.lambda_security_group_id]
    }
  }

  # Dead Letter Queue configuration
  dynamic "dead_letter_config" {
    for_each = var.enable_dlq ? [1] : []
    content {
      target_arn = aws_sqs_queue.dlq[each.key].arn
    }
  }

  tags = merge(var.tags, {
    Name     = "${var.name_prefix}-${each.key}"
    Function = each.key
  })

  depends_on = [
    aws_cloudwatch_log_group.lambda_functions
  ]
}

# Dead Letter Queues (optional)
resource "aws_sqs_queue" "dlq" {
  for_each = var.enable_dlq ? var.functions : {}

  name                      = "${var.name_prefix}-${each.key}-dlq"
  message_retention_seconds = 1209600 # 14 days

  tags = merge(var.tags, {
    Name     = "${var.name_prefix}-${each.key}-dlq"
    Function = each.key
  })
}

# SQS Trigger for mail-microservice (if specified)
resource "aws_lambda_event_source_mapping" "sqs_trigger" {
  for_each = {
    for k, v in var.functions : k => v
    if v.sqs_trigger_queue_arn != ""
  }

  event_source_arn = each.value.sqs_trigger_queue_arn
  function_name    = aws_lambda_function.main[each.key].arn
  batch_size       = 10
  enabled          = true
}

# EventBridge Scheduled Trigger for mail-cron (if specified)
resource "aws_cloudwatch_event_rule" "schedule" {
  for_each = {
    for k, v in var.functions : k => v
    if v.schedule_expression != ""
  }

  name                = "${var.name_prefix}-${each.key}-schedule"
  description         = "Trigger for ${each.key} Lambda function"
  schedule_expression = each.value.schedule_expression

  tags = merge(var.tags, {
    Name     = "${var.name_prefix}-${each.key}-schedule"
    Function = each.key
  })
}

resource "aws_cloudwatch_event_target" "lambda" {
  for_each = {
    for k, v in var.functions : k => v
    if v.schedule_expression != ""
  }

  rule      = aws_cloudwatch_event_rule.schedule[each.key].name
  target_id = "Lambda"
  arn       = aws_lambda_function.main[each.key].arn
}

resource "aws_lambda_permission" "eventbridge" {
  for_each = {
    for k, v in var.functions : k => v
    if v.schedule_expression != ""
  }

  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.main[each.key].function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.schedule[each.key].arn
}

# Lambda Alias for versioning
resource "aws_lambda_alias" "main" {
  for_each = var.functions

  name             = var.environment
  description      = "${var.environment} environment alias"
  function_name    = aws_lambda_function.main[each.key].arn
  function_version = "$LATEST"

  # lifecycle {
  #   ignore_changes = [function_version]
  # }
}

# Reserved Concurrency (optional, prevents runaway costs)
resource "aws_lambda_function_event_invoke_config" "main" {
  for_each = var.functions

  function_name                = aws_lambda_function.main[each.key].function_name
  maximum_retry_attempts       = 2
  maximum_event_age_in_seconds = 21600 # 6 hours

  # destination_config {
  #   on_failure {
  #     destination = aws_sqs_queue.dlq[each.key].arn
  #   }
  # }
}


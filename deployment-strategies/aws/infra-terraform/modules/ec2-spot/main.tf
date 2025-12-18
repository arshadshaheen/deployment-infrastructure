# EC2 Spot Module for Hybrid Deployment
# ECS on EC2 with Spot instances for batch processing

terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# ECS Cluster for EC2
resource "aws_ecs_cluster" "ec2" {
  name = "${var.name_prefix}-ec2"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ec2-cluster"
  })
}

# ECS Cluster Capacity Provider
resource "aws_ecs_capacity_provider" "spot" {
  name = "${var.name_prefix}-spot"

  auto_scaling_group_provider {
    auto_scaling_group_arn         = aws_autoscaling_group.ecs_spot.arn
    managed_termination_protection = "ENABLED"

    managed_scaling {
      maximum_scaling_step_size = 2
      minimum_scaling_step_size = 1
      status                    = "ENABLED"
      target_capacity           = 75
    }
  }

  tags = var.tags
}

resource "aws_ecs_cluster_capacity_providers" "ec2" {
  cluster_name = aws_ecs_cluster.ec2.name

  capacity_providers = [aws_ecs_capacity_provider.spot.name]

  default_capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.spot.name
    weight            = 1
    base              = 1
  }
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "ec2_services" {
  for_each = var.services

  name              = "/aws/ecs/ec2/${var.name_prefix}-${each.key}"
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-${each.key}-logs"
    Service = each.key
  })
}

# IAM Role for EC2 instances
resource "aws_iam_role" "ecs_instance" {
  name_prefix = "${var.name_prefix}-ec2-instance-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ecs_instance" {
  role       = aws_iam_role.ecs_instance.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceforEC2Role"
}

# Additional policy for EC2 instances
resource "aws_iam_role_policy" "ecs_instance_additional" {
  name_prefix = "${var.name_prefix}-ec2-additional-"
  role        = aws_iam_role.ecs_instance.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeTags",
          "ec2:DescribeInstances",
          "ecs:DeregisterContainerInstance",
          "ecs:DiscoverPollEndpoint",
          "ecs:Poll",
          "ecs:RegisterContainerInstance",
          "ecs:StartTelemetrySession",
          "ecs:Submit*",
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

# Instance Profile
resource "aws_iam_instance_profile" "ecs" {
  name_prefix = "${var.name_prefix}-ec2-profile-"
  role        = aws_iam_role.ecs_instance.name

  tags = var.tags
}

# User data script for ECS instances
locals {
  user_data = <<-EOF
    #!/bin/bash
    echo ECS_CLUSTER=${aws_ecs_cluster.ec2.name} >> /etc/ecs/ecs.config
    echo ECS_ENABLE_SPOT_INSTANCE_DRAINING=true >> /etc/ecs/ecs.config
    echo ECS_ENABLE_CONTAINER_METADATA=true >> /etc/ecs/ecs.config
    
    # Install CloudWatch agent
    wget https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm
    rpm -U ./amazon-cloudwatch-agent.rpm
    
    # Start ECS agent
    systemctl enable --now ecs
  EOF
}

# Launch Template for EC2 Spot instances
resource "aws_launch_template" "ecs_spot" {
  name_prefix   = "${var.name_prefix}-ecs-spot-"
  image_id      = var.ami_id
  instance_type = var.instance_types[0] # Primary instance type

  iam_instance_profile {
    name = aws_iam_instance_profile.ecs.name
  }

  vpc_security_group_ids = [var.ec2_security_group_id]

  user_data = base64encode(local.user_data)

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 30
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true
    }
  }

  monitoring {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"

    tags = merge(var.tags, {
      Name = "${var.name_prefix}-ecs-spot-instance"
    })
  }

  tags = var.tags
}

# Auto Scaling Group with Spot instances
resource "aws_autoscaling_group" "ecs_spot" {
  name_prefix = "${var.name_prefix}-ecs-spot-asg-"
  
  min_size         = var.min_instances
  max_size         = var.max_instances
  desired_capacity = var.desired_instances

  vpc_zone_identifier = var.private_subnet_ids

  health_check_type         = "EC2"
  health_check_grace_period = 300

  # Spot instance configuration with multiple instance types
  mixed_instances_policy {
    instances_distribution {
      on_demand_base_capacity                  = var.on_demand_base_capacity
      on_demand_percentage_above_base_capacity = var.on_demand_percentage
      spot_allocation_strategy                 = "capacity-optimized"
      spot_instance_pools                      = 0 # Use capacity-optimized
    }

    launch_template {
      launch_template_specification {
        launch_template_id = aws_launch_template.ecs_spot.id
        version            = "$Latest"
      }

      # Instance type overrides for diversification
      dynamic "override" {
        for_each = var.instance_types
        content {
          instance_type = override.value
        }
      }
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-ecs-spot-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "AmazonECSManaged"
    value               = "true"
    propagate_at_launch = true
  }

  dynamic "tag" {
    for_each = var.tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }
}

# ECS Task Definitions for EC2
resource "aws_ecs_task_definition" "ec2_services" {
  for_each = var.services

  family                = "${var.name_prefix}-ec2-${each.key}"
  network_mode          = "bridge"
  requires_compatibilities = []

  container_definitions = jsonencode([
    {
      name      = each.key
      image     = "${var.ecr_repository_url}/${each.key}:latest"
      essential = true
      memory    = each.value.memory

      portMappings = [
        {
          containerPort = each.value.container_port
          hostPort      = 0 # Dynamic port mapping
          protocol      = "tcp"
        }
      ]

      environment = each.value.environment_variables

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ec2_services[each.key].name
          "awslogs-region"        = var.region
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:${each.value.container_port}${each.value.health_check_path} || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-ec2-${each.key}-td"
    Service = each.key
  })
}

# ECS Services on EC2
resource "aws_ecs_service" "ec2" {
  for_each = var.services

  name            = "${var.name_prefix}-ec2-${each.key}"
  cluster         = aws_ecs_cluster.ec2.id
  task_definition = aws_ecs_task_definition.ec2_services[each.key].arn
  desired_count   = each.value.desired_count

  capacity_provider_strategy {
    capacity_provider = aws_ecs_capacity_provider.spot.name
    weight            = 1
    base              = 1
  }

  deployment_configuration {
    maximum_percent         = 200
    minimum_healthy_percent = 100
  }

  placement_constraints {
    type = "distinctInstance"
  }

  # Ignore changes managed by auto-scaling
  lifecycle {
    ignore_changes = [desired_count, task_definition]
  }

  tags = merge(var.tags, {
    Name    = "${var.name_prefix}-ec2-${each.key}-service"
    Service = each.key
  })
}

# Auto Scaling Target for EC2 services
resource "aws_appautoscaling_target" "ec2_services" {
  for_each = var.services

  max_capacity       = each.value.max_count
  min_capacity       = each.value.min_count
  resource_id        = "service/${aws_ecs_cluster.ec2.name}/${aws_ecs_service.ec2[each.key].name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Auto Scaling Policy - CPU
resource "aws_appautoscaling_policy" "ec2_cpu" {
  for_each = var.services

  name               = "${var.name_prefix}-ec2-${each.key}-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ec2_services[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.ec2_services[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.ec2_services[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    target_value       = 75.0
    scale_in_cooldown  = 300
    scale_out_cooldown = 60

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
  }
}

# Spot Instance Termination Handler (Lambda function)
resource "aws_lambda_function" "spot_termination_handler" {
  filename      = "${path.module}/spot-termination-handler.zip"
  function_name = "${var.name_prefix}-spot-termination-handler"
  role          = aws_iam_role.spot_termination_handler.arn
  handler       = "index.handler"
  runtime       = "python3.11"
  timeout       = 60

  environment {
    variables = {
      CLUSTER_NAME = aws_ecs_cluster.ec2.name
    }
  }

  tags = var.tags
}

# IAM Role for Spot Termination Handler
resource "aws_iam_role" "spot_termination_handler" {
  name_prefix = "${var.name_prefix}-spot-handler-"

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

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "spot_termination_handler_basic" {
  role       = aws_iam_role.spot_termination_handler.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "spot_termination_handler" {
  name_prefix = "${var.name_prefix}-spot-handler-"
  role        = aws_iam_role.spot_termination_handler.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:ListContainerInstances",
          "ecs:DescribeContainerInstances",
          "ecs:UpdateContainerInstancesState",
          "autoscaling:CompleteLifecycleAction"
        ]
        Resource = "*"
      }
    ]
  })
}

# EventBridge Rule for Spot Interruption Warnings
resource "aws_cloudwatch_event_rule" "spot_interruption" {
  name_prefix = "${var.name_prefix}-spot-interruption-"
  description = "Capture EC2 Spot Instance Interruption Warnings"

  event_pattern = jsonencode({
    source      = ["aws.ec2"]
    detail-type = ["EC2 Spot Instance Interruption Warning"]
  })

  tags = var.tags
}

resource "aws_cloudwatch_event_target" "spot_interruption" {
  rule      = aws_cloudwatch_event_rule.spot_interruption.name
  target_id = "SpotTerminationHandler"
  arn       = aws_lambda_function.spot_termination_handler.arn
}

resource "aws_lambda_permission" "spot_interruption" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.spot_termination_handler.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.spot_interruption.arn
}


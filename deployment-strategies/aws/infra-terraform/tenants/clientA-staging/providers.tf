# AWS Provider Configuration

terraform {
  required_version = ">= 1.6.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "GatesoTrading"
      Client      = var.client
      Environment = var.env
      ManagedBy   = "Terraform"
      Strategy    = "Hybrid"
      CostCenter  = var.client
    }
  }
}



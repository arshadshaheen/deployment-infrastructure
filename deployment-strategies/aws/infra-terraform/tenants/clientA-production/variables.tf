# Hybrid Deployment Variables - Client A Production

variable "client" {
  description = "Client identifier (e.g., clientA, clientB)"
  type        = string
}

variable "env" {
  description = "Environment (staging, production)"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "domain" {
  description = "Base domain name (managed by client's DNS provider)"
  type        = string
}

variable "hostnames" {
  description = "Service hostnames/subdomains"
  type = object({
    rest_api      = string
    crm_admin     = string
    crm_client    = string
    mt5_sockets   = string
    notification  = string
    mt5_manager   = string
  })
}

variable "lambda_attach_to_vpc" {
  description = "Attach Lambda functions to VPC (needed if accessing RDS/Redis)"
  type        = bool
  default     = false
}


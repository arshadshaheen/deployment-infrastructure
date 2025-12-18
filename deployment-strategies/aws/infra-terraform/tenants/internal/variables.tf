# Hybrid Deployment Variables - Internal (Dev + QA)

variable "region" {
  description = "AWS region"
  type        = string
}

variable "domain" {
  description = "Base domain name (managed by company's DNS provider)"
  type        = string
}

variable "hostnames" {
  description = "Service hostnames for dev and qa environments"
  type = object({
    dev = object({
      rest_api     = string
      crm_admin    = string
      crm_client   = string
      mt5_sockets  = string
      notification = string
      mt5_manager  = string
    })
    qa = object({
      rest_api     = string
      crm_admin    = string
      crm_client   = string
      mt5_sockets  = string
      notification = string
      mt5_manager  = string
    })
  })
}



# Hybrid Deployment Configuration - Client A Production

client = "clientA"
env    = "production"
region = "ap-southeast-1"
domain = "clientA.naqdi.com"

# Service hostnames (managed by client's DNS provider)
hostnames = {
  rest_api      = "api.clientA.naqdi.com"
  crm_admin     = "admin.clientA.naqdi.com"
  crm_client    = "app.clientA.naqdi.com"
  mt5_sockets   = "ws.clientA.naqdi.com"
  notification  = "notifications.clientA.naqdi.com"
  mt5_manager   = "mt5.clientA.naqdi.com"
}

# Lambda VPC attachment (set to true if Lambda needs to access RDS/Redis)
lambda_attach_to_vpc = false


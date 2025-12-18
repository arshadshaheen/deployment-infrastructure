# Hybrid Deployment Configuration - Internal (Dev + QA)
# Shared environment for development company

region = "us-east-1"  # Or your preferred region
domain = "yourcompany.com"  # REPLACE with your company domain

# Service hostnames (managed by company's DNS provider)
hostnames = {
  dev = {
    rest_api     = "dev-api.yourcompany.com"
    crm_admin    = "dev-admin.yourcompany.com"
    crm_client   = "dev-app.yourcompany.com"
    mt5_sockets  = "dev-ws.yourcompany.com"
    notification = "dev-notifications.yourcompany.com"
    mt5_manager  = "dev-mt5.yourcompany.com"
  }
  qa = {
    rest_api     = "qa-api.yourcompany.com"
    crm_admin    = "qa-admin.yourcompany.com"
    crm_client   = "qa-app.yourcompany.com"
    mt5_sockets  = "qa-ws.yourcompany.com"
    notification = "qa-notifications.yourcompany.com"
    mt5_manager  = "qa-mt5.yourcompany.com"
  }
}



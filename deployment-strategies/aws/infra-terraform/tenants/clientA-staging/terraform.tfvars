# Hybrid Deployment Configuration - Client A Staging

client = "clientA"
env    = "staging"
region = "ap-southeast-1"
domain = "staging.clientA.naqdi.com"

# Service hostnames (managed by client's DNS provider)
hostnames = {
  rest_api     = "staging-api.clientA.naqdi.com"
  crm_admin    = "staging-admin.clientA.naqdi.com"
  crm_client   = "staging-app.clientA.naqdi.com"
  mt5_sockets  = "staging-ws.clientA.naqdi.com"
  notification = "staging-notifications.clientA.naqdi.com"
  mt5_manager  = "staging-mt5.clientA.naqdi.com"
}



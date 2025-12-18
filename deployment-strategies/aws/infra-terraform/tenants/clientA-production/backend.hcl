# Terraform Backend Configuration - Client A Production

bucket         = "tf-state-clientA-production-hybrid"
key            = "hybrid/clientA/production/terraform.tfstate"
region         = "ap-southeast-1"
dynamodb_table = "tf-locks-clientA-production-hybrid"
encrypt        = true


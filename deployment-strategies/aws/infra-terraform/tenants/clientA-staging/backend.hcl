# Terraform Backend Configuration - Client A Staging

bucket         = "tf-state-clientA-staging-hybrid"
key            = "hybrid/clientA/staging/terraform.tfstate"
region         = "ap-southeast-1"
dynamodb_table = "tf-locks-clientA-staging-hybrid"
encrypt        = true



# Terraform Backend Configuration - Internal (Dev + QA)
# Organization: naqdi
# Environment: dev + qa (shared)
#
# Note: Using shared backend for internal dev/qa environments
# For production, use separate backend per client

bucket         = "naqdi-tf-state"
key            = "internal/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "naqdi-tf-locks"
encrypt        = true
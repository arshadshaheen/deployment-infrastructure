# Client A Production - Hybrid Deployment

**Deployment Strategy:** Fargate (critical) + EC2 Spot (batch) + Lambda (background)

---

## 🎯 Overview

- **Client:** Client A
- **Environment:** Production
- **Region:** ap-southeast-1
- **Domain:** clientA.naqdi.com
- **Cost:** ~$360/month
- **Deployment:** Hybrid (3 platforms)

---

## 📊 Service Distribution

### Fargate Services (6 critical services)
```
✅ rest-api (2-10 tasks)          - Main API
✅ crm-admin (1-5 tasks)          - Admin panel
✅ crm-client (1-5 tasks)         - Client app
✅ mt5-sockets-service (2-10)     - WebSocket service
✅ notification-microservice (1-5) - Notifications
✅ mt5-manager-microservice (1-3) - MT5 management

Platform: ECS Fargate
Deployment: Blue/Green
Auto-scaling: Yes
Cost: ~$228/month
```

### EC2 Spot Services (1 batch service)
```
✅ mt5-history-microservice (1-3 tasks) - Price history batch processing

Platform: ECS on EC2 Spot instances
Deployment: Rolling update
Auto-scaling: Yes (instance + service level)
Cost: ~$28/month
```

### Lambda Services (2 background jobs)
```
✅ mail-microservice              - Email sending (SQS triggered)
✅ mail-microservice-cron         - Email cron jobs (every 5 min)

Platform: AWS Lambda (container images)
Deployment: Instant
Scaling: Automatic (0-1000 concurrent)
Cost: ~$1/month
```

### Infrastructure (Shared)
```
✅ Application Load Balancer       - $25/month
✅ NAT Gateway                      - $35/month
✅ ECR (9 images)                   - $10/month
✅ CloudWatch Logs                  - $20/month
✅ AWS WAF                          - $20/month

Cost: ~$110/month
```

---

## 💰 Cost Breakdown

```
Fargate (6 services):      $228/month
EC2 Spot (1 service):      $28/month
Lambda (2 functions):      $1/month
Infrastructure:            $110/month
────────────────────────────────────
TOTAL:                     $367/month

Optimized total:           ~$360/month

vs All-Fargate:            $400/month
Savings:                   $40/month (10%)

vs All-EC2 Spot:           $180/month
Additional cost:           $180/month
Benefit:                   Better reliability for critical services
```

---

## 🚀 Quick Deploy

### Prerequisites

```powershell
# Create S3 bucket for state
aws s3 mb s3://tf-state-clientA-production-hybrid --region ap-southeast-1

# Create DynamoDB table for locks
aws dynamodb create-table `
  --table-name tf-locks-clientA-production-hybrid `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST `
  --region ap-southeast-1
```

### Deploy Infrastructure

```powershell
# Navigate to this directory
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\hybrid\infra-terraform\tenants\clientA-production

# Initialize
terraform init -backend-config=backend.hcl

# Review plan
terraform plan

# Deploy
terraform apply

# Get DNS configuration
terraform output dns_configuration_guide
```

**Time:** 15-20 minutes

---

## 🌐 DNS Configuration

After Terraform deployment:

1. Get DNS records: `terraform output acm_certificate_validation_records`
2. Add to client's DNS provider (Cloudflare, GoDaddy, etc.)
3. Add service CNAMEs
4. Wait for SSL validation (5-30 minutes)

**Detailed guide:** See `../../../DNS-CONFIGURATION-GUIDE.md`

---

## 🔄 Deployment Process

### GitHub Actions Workflow

**Fargate services:**
```yaml
# Triggers on:
- push to: production-clientA branch

# Deploys via:
- CodeDeploy Blue/Green deployment
- Test on port 8443
- Traffic switch after health checks
- 5-minute monitoring
```

**EC2 Spot services:**
```yaml
# Triggers on:
- push to: production-clientA branch

# Deploys via:
- Rolling update
- One task at a time
- Health check validation
```

**Lambda functions:**
```yaml
# Triggers on:
- push to: production-clientA branch

# Deploys via:
- Lambda update function
- Instant switch to new version
- Alias management
```

---

## 📁 Resources Created

```
VPC:
├── vpc-clientA-production
├── 3 Public subnets (ALB)
├── 3 Private subnets (Tasks/Lambda)
├── NAT Gateway
├── Internet Gateway
└── Route tables

ECS Fargate:
├── Cluster: clientA-production-fargate
├── 6 Services (rest-api, crm-admin, etc.)
├── 12 Target Groups (Blue/Green pairs)
├── 6 CodeDeploy deployment groups
└── Auto-scaling policies

ECS EC2 Spot:
├── Cluster: clientA-production-ec2
├── Auto Scaling Group (1-3 instances)
├── Launch Template (t3.medium, t3a.medium)
├── 1 Service (mt5-history-microservice)
├── Capacity Provider
└── Spot termination handler

Lambda:
├── 2 Functions (container images)
├── EventBridge schedule (mail-cron)
├── SQS trigger (mail-microservice)
├── Dead Letter Queues
└── Execution roles

Shared:
├── Application Load Balancer
├── 9 ECR Repositories
├── AWS WAF Web ACL
├── SSL Certificate (ACM)
├── CloudWatch Log Groups (12)
├── Security Groups (6)
└── IAM Roles
```

---

## 🔍 Verification

### Check Infrastructure

```powershell
# Check Fargate cluster
aws ecs describe-clusters --clusters clientA-production-fargate

# Check EC2 Spot cluster
aws ecs describe-clusters --clusters clientA-production-ec2

# Check Lambda functions
aws lambda list-functions --query 'Functions[?starts_with(FunctionName, `clientA-production`)].FunctionName'

# Check ALB
aws elbv2 describe-load-balancers --names public-clientA-production
```

### Test Endpoints

```powershell
# Test Fargate services
curl https://api.clientA.naqdi.com/api/healthz
curl https://admin.clientA.naqdi.com/api/health
curl https://app.clientA.naqdi.com/api/health
curl https://ws.clientA.naqdi.com/healthz
curl https://notifications.clientA.naqdi.com/healthz
curl https://mt5.clientA.naqdi.com/healthz

# Test Lambda (trigger via SQS or EventBridge)
# Lambda logs:
aws logs tail /aws/lambda/clientA-production-lambda-mail-microservice --follow
```

---

## 📈 Monitoring

### CloudWatch Dashboards

```
Fargate Services:
├── /aws/ecs/fargate/clientA-production-fargate-rest-api
├── /aws/ecs/fargate/clientA-production-fargate-crm-admin
└── ... (6 total)

EC2 Spot Services:
└── /aws/ecs/ec2/clientA-production-ec2-mt5-history-microservice

Lambda Functions:
├── /aws/lambda/clientA-production-lambda-mail-microservice
└── /aws/lambda/clientA-production-lambda-mail-microservice-cron
```

### View Logs (PowerShell)

```powershell
# Fargate
aws logs tail /aws/ecs/fargate/clientA-production-fargate-rest-api --follow

# EC2 Spot
aws logs tail /aws/ecs/ec2/clientA-production-ec2-mt5-history-microservice --follow

# Lambda
aws logs tail /aws/lambda/clientA-production-lambda-mail-microservice --follow
```

---

## 🔄 Scaling

### Fargate Auto-Scaling

Configured in `main.tf`:
- **rest-api:** 2-10 tasks (CPU 70%, Memory 80%)
- **mt5-sockets:** 2-10 tasks (high concurrency)
- **Others:** 1-5 tasks

### EC2 Spot Auto-Scaling

- **Instances:** 1-3 (based on CPU/memory reservation)
- **Service tasks:** 1-3 (can run multiple per instance)
- **Strategy:** Capacity-optimized (best price/availability)

### Lambda Auto-Scaling

- **Automatic:** 0-1000 concurrent executions
- **Reserved concurrency:** Not configured (unlimited)
- **Cost-based throttling:** Handled by AWS

---

## 🔐 Security

```
Network Security:
├── All services in private subnets
├── Only ALB has public access
├── Security groups follow least privilege
├── VPC endpoints for cost savings

Application Security:
├── AWS WAF protecting ALB
├── TLS 1.3 encryption
├── Secrets Manager for credentials
├── Container image scanning

Access Control:
├── IAM roles (no long-lived credentials)
├── GitHub OIDC authentication
├── Least privilege policies
└── Separate roles per platform
```

---

## 🆘 Troubleshooting

### Fargate Service Issues

```powershell
aws ecs describe-services `
  --cluster clientA-production-fargate `
  --services clientA-production-fargate-rest-api

# Check task health
aws ecs describe-tasks `
  --cluster clientA-production-fargate `
  --tasks $(aws ecs list-tasks --cluster clientA-production-fargate --service-name clientA-production-fargate-rest-api --query 'taskArns[0]' --output text)
```

### EC2 Spot Issues

```powershell
# Check Auto Scaling Group
aws autoscaling describe-auto-scaling-groups `
  --auto-scaling-group-names clientA-production-ec2-ecs-spot-asg

# Check Spot interruptions
aws ec2 describe-spot-instance-requests
```

### Lambda Issues

```powershell
# Check function status
aws lambda get-function --function-name clientA-production-lambda-mail-microservice

# Test invocation
aws lambda invoke `
  --function-name clientA-production-lambda-mail-microservice `
  --payload '{"test":"true"}' `
  response.json

Get-Content response.json
```

---

## 📞 Support

- **Documentation:** See `../../README.md`
- **DNS Setup:** See `../../../DNS-CONFIGURATION-GUIDE.md`
- **Terraform Modules:** See `../../modules/README.md`

---

**Last Updated:** November 3, 2025  
**Status:** Ready to deploy  
**Cost:** $360/month


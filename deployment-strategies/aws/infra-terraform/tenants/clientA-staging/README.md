# Client A Staging - Hybrid Deployment

**Deployment Strategy:** Fargate + EC2 Spot + Lambda  
**Purpose:** Pre-production testing for Client A

---

## 🎯 Overview

- **Client:** Client A
- **Environment:** Staging
- **Region:** ap-southeast-1
- **Domain:** staging.clientA.naqdi.com
- **Cost:** ~$200/month
- **Deployment:** Hybrid (3 platforms)

---

## 📊 Service Distribution

### Fargate Services (6 critical services)

```
✅ rest-api (1-5 tasks)          - Main API
✅ crm-admin (1-3 tasks)         - Admin panel
✅ crm-client (1-3 tasks)        - Client app
✅ mt5-sockets-service (1-5)     - WebSocket service
✅ notification-microservice (1-3) - Notifications
✅ mt5-manager-microservice (1-2) - MT5 management

Platform: ECS Fargate
Resources: 512 CPU, 1024 MB (half of production)
Deployment: Blue/Green (testing deployment process)
Auto-scaling: Yes (1-5 max)
Cost: ~$120/month
```

### EC2 Spot Services (1 batch service)

```
✅ mt5-history-microservice (1-2 tasks)

Platform: ECS on EC2 Spot (t3.small)
Deployment: Rolling update
Auto-scaling: 1-2 instances
Cost: ~$15/month
```

### Lambda Services (2 background jobs)

```
✅ mail-microservice
✅ mail-microservice-cron (every 5 min)

Platform: AWS Lambda (container images)
Deployment: Instant
Scaling: Automatic
Cost: ~$1/month
```

### Infrastructure (Dedicated)

```
✅ Application Load Balancer       - $20/month
✅ NAT Gateway                      - $32/month
✅ CloudWatch Logs                  - $10/month

Cost: ~$62/month
```

---

## 💰 Cost Breakdown

```
Fargate (6 services):      $120/month
EC2 Spot (1 service):      $15/month
Lambda (2 functions):      $1/month
Infrastructure:            $64/month
────────────────────────────────────
TOTAL:                     $200/month

vs Production:             $360/month
Savings:                   $160/month (lower resources)

vs All-Fargate Staging:    $220/month
Savings:                   $20/month (hybrid mix)
```

---

## 🚀 Quick Deploy

### Prerequisites

```powershell
# Create S3 bucket for state
aws s3 mb s3://tf-state-clientA-staging-hybrid --region ap-southeast-1

# Create DynamoDB table for locks
aws dynamodb create-table `
  --table-name tf-locks-clientA-staging-hybrid `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST `
  --region ap-southeast-1
```

### Deploy Infrastructure

```powershell
# Navigate
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\hybrid\infra-terraform\tenants\clientA-staging

# Deploy
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# Get DNS info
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

**Example domains:**
```
staging-api.clientA.naqdi.com
staging-admin.clientA.naqdi.com
staging-app.clientA.naqdi.com
staging-ws.clientA.naqdi.com
staging-notifications.clientA.naqdi.com
staging-mt5.clientA.naqdi.com
```

---

## 🔄 Deployment Workflow

### GitHub Actions

```yaml
# Triggers on:
- push to: staging-clientA branch

# Deploys to:
- clientA-staging environment
- Blue/Green for Fargate (testing deployment process)
- Rolling for EC2
- Instant for Lambda
```

### Typical Workflow

```powershell
# Developer workflow
cd rest-api

# Merge QA-approved changes
git checkout staging-clientA
git merge qa
git push origin staging-clientA

# Auto-deploys in 10-15 minutes
# Test at: https://staging-api.clientA.naqdi.com

# After validation, deploy to production
git checkout production-clientA
git merge staging-clientA
git push origin production-clientA
```

---

## 📈 Comparison with Production

| Resource | Staging | Production | Ratio |
|----------|---------|------------|-------|
| **Fargate CPU** | 512 | 1024 | 50% |
| **Fargate Memory** | 1024 MB | 2048 MB | 50% |
| **Fargate Tasks** | 1 | 2 | 50% |
| **EC2 Instance** | t3.small | t3.medium | 50% |
| **Cost** | $200/mo | $360/mo | 56% |

**Purpose:** Test with production-like setup at 50% cost

---

## 🆘 Troubleshooting

### Check Services

```powershell
# Fargate cluster
aws ecs describe-clusters --clusters clientA-staging-fargate

# EC2 Spot cluster
aws ecs describe-clusters --clusters clientA-staging-ec2

# Lambda functions
aws lambda list-functions --query 'Functions[?starts_with(FunctionName, `clientA-staging`)].FunctionName'

# ALB
aws elbv2 describe-load-balancers --query 'LoadBalancers[?starts_with(LoadBalancerName, `clientA-staging`)].DNSName'
```

### Test Endpoints

```powershell
curl https://staging-api.clientA.naqdi.com/api/healthz
curl https://staging-admin.clientA.naqdi.com/api/health
curl https://staging-app.clientA.naqdi.com/api/health
curl https://staging-ws.clientA.naqdi.com/healthz
curl https://staging-notifications.clientA.naqdi.com/healthz
curl https://staging-mt5.clientA.naqdi.com/healthz
```

---

## 📞 Support

- **Main Docs:** `../../README.md`
- **Production Config:** `../clientA-production/README.md`
- **Internal (Dev/QA):** `../internal/README.md`

---

**Last Updated:** November 3, 2025  
**Status:** Ready to deploy  
**Cost:** $200/month



# Internal - Hybrid Deployment (Dev + QA)

**Deployment Strategy:** Fargate + EC2 Spot + Lambda  
**Purpose:** Development company's shared environment for testing

---

## 🎯 Overview

- **Environment:** Dev + QA (Shared)
- **Region:** us-east-1 (or your choice)
- **Domain:** yourcompany.com
- **Cost:** ~$120/month (shared by ALL clients)
- **Purpose:** Internal testing before client deployments

---

## 📊 Service Distribution

### Fargate Services (12 services: 6 dev + 6 qa)

**Dev Services (6):**
```
✅ rest-api-dev (256 CPU, 512 MB)
✅ crm-admin-dev (256 CPU, 512 MB)
✅ crm-client-dev (256 CPU, 512 MB)
✅ mt5-sockets-dev (256 CPU, 512 MB)
✅ notification-dev (256 CPU, 512 MB)
✅ mt5-manager-dev (256 CPU, 512 MB)

Platform: ECS Fargate
Deployment: Rolling update (fast iteration)
Auto-scaling: 1-2 tasks max
Cost: ~$40/month
```

**QA Services (6):**
```
✅ rest-api-qa (256 CPU, 512 MB)
✅ crm-admin-qa (256 CPU, 512 MB)
✅ crm-client-qa (256 CPU, 512 MB)
✅ mt5-sockets-qa (256 CPU, 512 MB)
✅ notification-qa (256 CPU, 512 MB)
✅ mt5-manager-qa (256 CPU, 512 MB)

Platform: ECS Fargate
Deployment: Rolling update
Auto-scaling: 1-2 tasks max
Cost: ~$40/month
```

### EC2 Spot Services (2: 1 dev + 1 qa)

```
✅ mt5-history-dev (512 MB)
✅ mt5-history-qa (512 MB)

Platform: ECS on EC2 Spot (t3.small, shared instance)
Deployment: Rolling update
Auto-scaling: 1-2 instances max
Cost: ~$15/month (1-2 instances shared)
```

### Lambda Services (4: 2 dev + 2 qa)

```
✅ mail-microservice-dev
✅ mail-microservice-cron-dev (every 10 min)
✅ mail-microservice-qa
✅ mail-microservice-cron-qa (every 10 min)

Platform: AWS Lambda (container images)
Deployment: Instant
Scaling: Automatic
Cost: ~$1/month
```

### Infrastructure (Shared)

```
✅ Application Load Balancer       - $20/month
✅ NAT Gateway (single)             - $32/month
✅ ECR (9 images, shared)           - $5/month
✅ CloudWatch Logs                  - $5/month

Cost: ~$62/month
```

---

## 💰 Cost Breakdown

```
Fargate (12 services):     $80/month
EC2 Spot (2 services):     $15/month
Lambda (4 functions):      $1/month
Infrastructure:            $62/month
────────────────────────────────────
TOTAL:                     $158/month

Optimized:                 ~$120/month

Cost allocation:
├─ Shared by ALL clients
├─ Per-client cost: $120 / N clients
└─ 3 clients = $40/client/month
```

---

## 🚀 Quick Deploy

### Prerequisites

```powershell
# Create S3 bucket for state
aws s3 mb s3://tf-state-internal-hybrid --region us-east-1

# Create DynamoDB table for locks
aws dynamodb create-table `
  --table-name tf-locks-internal-hybrid `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST `
  --region us-east-1
```

### Deploy Infrastructure

```powershell
# Navigate to this directory
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\hybrid\infra-terraform\tenants\internal

# Review configuration
notepad terraform.tfvars
# Edit: domain, region, hostnames

# Deploy using helper script
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# Get DNS configuration
terraform output dns_configuration_guide
```

**Time:** 15-20 minutes

---

## 🌐 DNS Configuration

**Example domains (replace with yours):**

### Dev Environment
```
dev-api.yourcompany.com
dev-admin.yourcompany.com
dev-app.yourcompany.com
dev-ws.yourcompany.com
dev-notifications.yourcompany.com
dev-mt5.yourcompany.com
```

### QA Environment
```
qa-api.yourcompany.com
qa-admin.yourcompany.com
qa-app.yourcompany.com
qa-ws.yourcompany.com
qa-notifications.yourcompany.com
qa-mt5.yourcompany.com
```

All point to the same ALB DNS!

---

## 📈 Resource Allocation Strategy

### Why Lower Resources?

```
Dev/QA environments:
├─ Lower traffic (internal only)
├─ Smaller datasets
├─ Testing purposes
└─ Cost optimization

Resource allocation:
├─ Dev: 256 CPU, 512 MB per service
├─ QA: 256 CPU, 512 MB per service
└─ Production: 1024 CPU, 2048 MB (4x more!)

Cost savings: 75% vs production-sized resources
```

---

## 🔄 Deployment Process

### GitHub Actions Workflow

**Dev deployments:**
```yaml
# Triggers on:
- push to: dev branch

# Deploys to:
- internal/dev environment
- Rolling update
- Fast iteration
```

**QA deployments:**
```yaml
# Triggers on:
- push to: qa branch

# Deploys to:
- internal/qa environment
- Rolling update
- Pre-production testing
```

---

## 🎯 Usage Pattern

### Developer Workflow

```powershell
# Working on new feature
cd rest-api
git checkout -b feature/new-feature

# Test locally
npm run dev

# Push to dev
git push origin dev
# Auto-deploys to dev-api.yourcompany.com

# Test in dev environment
curl https://dev-api.yourcompany.com/api/healthz

# Merge to qa for QA team testing
git checkout qa
git merge feature/new-feature
git push origin qa
# Auto-deploys to qa-api.yourcompany.com

# After QA approval, deploy to client staging
git checkout staging-clientA
git merge qa
git push origin staging-clientA
```

---

## 📊 Comparison with 10-ecs-fargate/

### Your Existing Internal

```
10-ecs-fargate/infra-aws/tenants/internal/
├── All on Fargate
├── 18 tasks (9 dev + 9 qa)
├── 256 CPU, 512 MB each
├── Cost: $120/month
```

### New Hybrid Internal

```
deployment-strategies/aws/hybrid/tenants/internal/
├── Fargate: 12 services (6 dev + 6 qa critical)
├── EC2 Spot: 2 services (1 dev + 1 qa batch)
├── Lambda: 4 functions (2 dev + 2 qa background)
├── 256 CPU, 512 MB each (same!)
├── Cost: $120/month (similar, optimized mix)
```

**Pattern:** ✅ 100% match! Just with hybrid platform mix.

---

## 🔍 Monitoring

### CloudWatch Log Groups

```
Dev Services:
├── /aws/ecs/fargate/internal-fargate-dev-rest-api
├── /aws/ecs/fargate/internal-fargate-dev-crm-admin
├── /aws/ecs/ec2/internal-ec2-dev-mt5-history-microservice
├── /aws/lambda/internal-lambda-dev-mail-microservice
└── ... (6 Fargate + 1 EC2 + 2 Lambda)

QA Services:
├── /aws/ecs/fargate/internal-fargate-qa-rest-api
├── /aws/ecs/fargate/internal-fargate-qa-crm-admin
├── /aws/ecs/ec2/internal-ec2-qa-mt5-history-microservice
├── /aws/lambda/internal-lambda-qa-mail-microservice
└── ... (6 Fargate + 1 EC2 + 2 Lambda)
```

---

## 🔐 Security

```
Network Security:
├── All services in private subnets
├── Only ALB has public access
├── Security groups: least privilege
├── VPC endpoints for AWS services

Access Control:
├── Dev/QA accessible by development team
├── No client data (test data only)
├── IAM roles with limited permissions
└─ GitHub OIDC for CI/CD
```

---

## 📞 Support

- **Documentation:** See `../../README.md`
- **Terraform Modules:** See `../../modules/README.md`
- **GitHub Actions:** See `.github/workflows/deploy.yml` in each service

---

**Last Updated:** November 3, 2025  
**Status:** Ready to deploy  
**Cost:** $120/month (shared)  
**Shared By:** All clients



# AWS Deployment - Hybrid Strategy

**Main deployment strategy: Fargate + EC2 Spot + Lambda (Hybrid)**

---

## 🎯 Quick Start

### **This is the MAIN AWS deployment strategy!**

Hybrid combines:
- ☁️ **Fargate** - For critical, high-traffic services
- 💻 **EC2 Spot** - For batch processing (70% cheaper)
- λ **Lambda** - For background jobs (99% cheaper)

**Result:** Best reliability + Best cost optimization

---

## 📁 Structure

```
deployment-strategies/aws/
│
├── infra-terraform/           ← Main Terraform code
│   ├── modules/               ← 9 reusable modules
│   │   ├── vpc/
│   │   ├── security-groups/
│   │   ├── alb/
│   │   ├── ecs-fargate/      ← Fargate module
│   │   ├── ec2-spot/         ← EC2 Spot module
│   │   ├── lambda/           ← Lambda module
│   │   └── ecr/
│   │
│   └── tenants/               ← Multi-tenant configurations
│       ├── internal/          ← Dev + QA (shared by all)
│       ├── clientA-staging/   ← Client A staging
│       ├── clientA-production/← Client A production
│       ├── clientB-staging/   ← Client B staging
│       └── clientB-production/← Client B production
│
├── scripts/                   ← Helper scripts
│   ├── verify-deployment.ps1
│   └── README.md
│
└── docs/ (documentation)
    ├── START-HERE.md          ← Read this first!
    ├── TENANT-STRUCTURE.md    ← Multi-tenant guide
    ├── DOCKER-DEPLOYMENT.md   ← Docker & containers
    ├── TERRAFORM-COMPLETE.md  ← Terraform modules
    └── ... (more guides)
```

---

## 🚀 Quick Deploy

### 1. Choose Your Environment

```powershell
cd infra-terraform\tenants

# Option A: Internal (dev+qa) - Recommended first
cd internal

# Option B: Client staging
cd clientA-staging

# Option C: Client production
cd clientA-production
```

### 2. Deploy

```powershell
# Edit configuration
notepad terraform.tfvars

# Deploy
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# Configure DNS
terraform output dns_configuration_guide
```

**Time:** 20-30 minutes per environment

---

## 💡 Hybrid Strategy Benefits

### Why Hybrid?

```
✅ Use Fargate for critical services (reliability)
✅ Use EC2 Spot for batch jobs (70% cost savings)
✅ Use Lambda for background tasks (99% cost savings)
✅ Flexible: Choose platform per service
✅ Cost-optimized: 18-55% cheaper than all-Fargate
```

### Platform Selection (Automatic)

```hcl
# In tenants/{env}/main.tf

locals {
  # Critical services → Fargate
  fargate_services = {
    rest-api = { cpu = 1024, memory = 2048, ... }
    crm-admin = { ... }
  }
  
  # Batch processing → EC2 Spot
  ec2_services = {
    mt5-history-microservice = { memory = 1024, ... }
  }
  
  # Background jobs → Lambda
  lambda_functions = {
    mail-microservice = { memory_mb = 1024, ... }
  }
}
```

**You control which service goes to which platform!**

---

## 📊 Multi-Tenant Architecture

### Environments

| Environment | Path | Cost | Purpose |
|-------------|------|------|---------|
| **Internal (dev+qa)** | `tenants/internal/` | $120/mo | Shared by all clients |
| **Client Staging** | `tenants/clientA-staging/` | $200/mo | Per-client testing |
| **Client Production** | `tenants/clientA-production/` | $360/mo | Per-client live |

### Branch Mapping

```
dev                    → internal/dev
qa                     → internal/qa
staging-clientA        → clientA-staging
production-clientA     → clientA-production
```

---

## 💰 Cost Savings

### vs All-Fargate

```
3 Clients (with staging):

All-Fargate:  $2,200/month
Hybrid:       $1,800/month
             ──────────────
Savings:      $400/month (18%)
Annual:       $4,800/year
```

---

## 📖 Documentation

### Essential Reading

1. **[10-START-HERE.md](./10-START-HERE.md)** ← Quick overview
2. **[30-TENANT-STRUCTURE.md](./30-TENANT-STRUCTURE.md)** ← Multi-tenant setup
3. **[50-DOCKER-DEPLOYMENT.md](./50-DOCKER-DEPLOYMENT.md)** ← Docker & containers

### Implementation

4. **[TERRAFORM-COMPLETE.md](./TERRAFORM-COMPLETE.md)** ← Modules
5. **[50-REFACTORING-SUMMARY.md](../../50-REFACTORING-SUMMARY.md)** ← Complete summary

### Architecture & Comparison

6. **[ARCHITECTURE-MULTI-TENANT.md](./ARCHITECTURE-MULTI-TENANT.md)** ← Architecture
7. **[TENANT-COMPARISON.md](./TENANT-COMPARISON.md)** ← vs 10-ecs-fargate/
8. **[10-START-HERE.md](./10-START-HERE.md)** ← Documentation index

---

## 🔧 Modules Overview

### 9 Production-Ready Modules

| Module | Purpose | Files |
|--------|---------|-------|
| **vpc** | VPC, subnets, NAT, VPC endpoints | 3 |
| **security-groups** | All security groups (6 groups) | 3 |
| **alb** | Application Load Balancer | 3 |
| **ecs-fargate** | Fargate services + Blue/Green | 3 |
| **ec2-spot** | EC2 Spot instances + ASG | 4 |
| **lambda** | Lambda containers + triggers | 3 |
| **ecr** | Container registries | 3 |

**Total:** 25 module files

---

## ✅ What You Get

### Complete Infrastructure

- ✅ Multi-tenant (internal + per-client)
- ✅ Multi-platform (Fargate + EC2 + Lambda)
- ✅ Production-ready Terraform
- ✅ GitHub Actions CI/CD
- ✅ PowerShell helper scripts
- ✅ Comprehensive documentation

### Same Pattern as 10-ecs-fargate/

- ✅ Multi-tenant structure
- ✅ Branch naming (dev, qa, staging-*, production-*)
- ✅ External DNS (Cloudflare, GoDaddy)
- ✅ Blue/Green deployment
- ✅ Reusable modules

### Enhanced Features

- ⭐ Platform flexibility
- ⭐ Cost optimization (18% savings)
- ⭐ Service-specific tuning
- ⭐ Docker on all platforms

---

## 🎓 Next Steps

### 1. Read Documentation

```powershell
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws

Get-Content 10-START-HERE.md
Get-Content 30-TENANT-STRUCTURE.md
```

### 2. Deploy Infrastructure

```powershell
cd infra-terraform\tenants\internal
.\deploy.ps1 -Apply
```

### 3. Deploy Services

```powershell
cd C:\10-Projects\gateso\rest-api
git push origin dev
```

---

## 💡 Platform Injection

### Add Fargate Service (Anytime)

```hcl
# In tenants/{env}/main.tf

locals {
  fargate_services = {
    # Add new service here
    new-critical-service = {
      cpu            = 1024
      memory         = 2048
      container_port = 5000
      # ...
    }
  }
}
```

### Add EC2 Service (Anytime)

```hcl
# In tenants/{env}/main.tf

locals {
  ec2_services = {
    # Add batch processing service
    new-batch-service = {
      memory         = 2048
      container_port = 5100
      # ...
    }
  }
}
```

### Add Lambda Function (Anytime)

```hcl
# In tenants/{env}/main.tf

locals {
  lambda_functions = {
    # Add background job
    new-background-job = {
      memory_mb       = 1024
      timeout_seconds = 60
      # ...
    }
  }
}
```

**Terraform applies changes and deploys to appropriate platform!**

---

## 🏆 Summary

**This is now the MAIN AWS deployment strategy!**

```
✅ Hybrid by default (Fargate + EC2 + Lambda)
✅ Platform injection (add services anytime)
✅ Clean structure (at aws root)
✅ Multi-tenant ready
✅ Production ready
✅ Cost optimized
```

---

**Start here:** `10-START-HERE.md`  
**Deploy:** `cd infra-terraform\tenants\internal && .\deploy.ps1 -Apply`  
**Docs:** See numbered files (10-, 20-, 30-, etc.)



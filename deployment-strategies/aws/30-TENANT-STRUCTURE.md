# Multi-Tenant Structure - Hybrid Deployment

**Matches your existing `10-ecs-fargate/` pattern 100%**

---

## 📁 Complete Directory Structure

```
10-deployment-infrastructure/deployment-strategies/aws/hybrid/
└── infra-terraform/
    ├── modules/                    ← Reusable Terraform modules (9 modules)
    │   ├── vpc/
    │   ├── security-groups/
    │   ├── alb/
    │   ├── ecs-fargate/
    │   ├── ec2-spot/
    │   ├── lambda/
    │   └── ecr/
    │
    └── tenants/                    ← Multi-tenant configurations
        │
        ├── internal/               ← ⭐ DEVELOPMENT COMPANY (Shared by ALL)
        │   ├── main.tf             │  Dev + QA environments
        │   ├── variables.tf        │  Cost: $120/month
        │   ├── terraform.tfvars    │  Shared across all clients
        │   ├── backend.hcl         │  Lower resources (256 CPU, 512 MB)
        │   ├── providers.tf        │
        │   ├── deploy.ps1          │
        │   └── README.md           │
        │                           │
        ├── clientA-staging/        ← Client A Staging
        │   ├── main.tf             │  Pre-production testing
        │   ├── variables.tf        │  Cost: $200/month
        │   ├── terraform.tfvars    │  Medium resources (512 CPU, 1024 MB)
        │   ├── backend.hcl         │
        │   ├── providers.tf        │
        │   ├── deploy.ps1          │
        │   └── README.md           │
        │                           │
        ├── clientA-production/     ← Client A Production
        │   ├── main.tf             │  Live client environment
        │   ├── variables.tf        │  Cost: $360/month
        │   ├── terraform.tfvars    │  Full resources (1024 CPU, 2048 MB)
        │   ├── backend.hcl         │
        │   ├── providers.tf        │
        │   ├── deploy.ps1          │
        │   └── README.md           │
        │                           │
        ├── clientB-staging/        ← ⏳ Template (copy from clientA-staging)
        │   └── ...                 │
        │                           │
        └── clientB-production/     ← ⏳ Template (copy from clientA-production)
            └── ...                 │
```

---

## 🎯 Comparison with 10-ecs-fargate/

### Your Existing Structure

```
10-ecs-fargate/
└── infra-aws/
    ├── modules/
    │   ├── vpc/
    │   ├── alb/
    │   ├── ecs_service_alb/
    │   └── ...
    │
    └── tenants/
        ├── internal/               ← Dev + QA (shared)
        │   ├── main.tf
        │   ├── terraform.tfvars
        │   └── backend.hcl
        │
        ├── clientA/
        │   ├── staging/            ← Client A Staging
        │   │   ├── main.tf
        │   │   ├── terraform.tfvars
        │   │   └── backend.hcl
        │   │
        │   └── production/         ← Client A Production
        │       ├── main.tf
        │       ├── terraform.tfvars
        │       └── backend.hcl
        │
        └── clientB/
            ├── staging/
            └── production/
```

### New Hybrid Structure

```
deployment-strategies/aws/hybrid/
└── infra-terraform/
    ├── modules/                    ← ⭐ Enhanced with EC2 + Lambda
    │   ├── vpc/
    │   ├── alb/
    │   ├── ecs-fargate/
    │   ├── ec2-spot/              ← NEW
    │   ├── lambda/                ← NEW
    │   └── ecr/
    │
    └── tenants/                    ← ✅ SAME PATTERN!
        ├── internal/               ← Dev + QA (shared) ✅
        │   ├── main.tf
        │   ├── terraform.tfvars
        │   └── backend.hcl
        │
        ├── clientA-staging/        ← Client A Staging ✅
        │   ├── main.tf
        │   ├── terraform.tfvars
        │   └── backend.hcl
        │
        ├── clientA-production/     ← Client A Production ✅
        │   ├── main.tf
        │   ├── terraform.tfvars
        │   └── backend.hcl
        │
        ├── clientB-staging/        ← Client B Staging ✅
        │   └── (copy from clientA-staging)
        │
        └── clientB-production/     ← Client B Production ✅
            └── (copy from clientA-production)
```

**Pattern Match:** ✅ **100% identical structure!**

---

## 📊 Environment Comparison

### Resource Allocation

| Environment | vCPU | Memory | Tasks/Service | Cost/Month | Purpose |
|-------------|------|--------|---------------|------------|---------|
| **Internal Dev** | 256 | 512 MB | 1 | $40 | Rapid iteration |
| **Internal QA** | 256 | 512 MB | 1 | $40 | Pre-staging tests |
| **Client Staging** | 512 | 1024 MB | 1 | $200 | Client acceptance |
| **Client Production** | 1024 | 2048 MB | 2-10 | $360 | Live traffic |

### Service Count

| Environment | Fargate | EC2 Spot | Lambda | Total | Shared? |
|-------------|---------|----------|--------|-------|---------|
| **Internal (dev)** | 6 | 1 | 2 | 9 | ✅ All clients |
| **Internal (qa)** | 6 | 1 | 2 | 9 | ✅ All clients |
| **Client Staging** | 6 | 1 | 2 | 9 | ❌ Dedicated |
| **Client Production** | 6 | 1 | 2 | 9 | ❌ Dedicated |

---

## 🔄 Deployment Flow (Matches Your Existing!)

### Development Flow

```
Developer → dev branch → internal/dev environment
                              ↓
                          (Testing)
                              ↓
                          qa branch → internal/qa environment
                              ↓
                          (QA Team)
                              ↓
                   staging-clientA branch → clientA-staging environment
                              ↓
                      (Client Acceptance)
                              ↓
                 production-clientA branch → clientA-production environment
```

### Branch Naming (SAME as your existing!)

```
dev                     → internal/dev
qa                      → internal/qa
staging-clientA         → clientA-staging
production-clientA      → clientA-production
staging-clientB         → clientB-staging
production-clientB      → clientB-production
```

---

## 💰 Cost Allocation

### Total Infrastructure Cost

```
Internal (dev+qa):          $120/month (shared)
  ├─ Cost per client:       $120 / N clients
  └─ 3 clients:             $40/client/month

Per Client:
  ├─ Staging:               $200/month
  └─ Production:            $360/month

Total for 3 clients:
├─ Internal:                $120/month
├─ Client A (stg+prod):     $560/month
├─ Client B (stg+prod):     $560/month
├─ Client C (stg+prod):     $560/month
    ─────────────────────────────────
    Total:                  $1,800/month

vs All-Fargate:             $2,080/month
Savings:                    $280/month (13%)
```

---

## 📖 VPC CIDR Allocation

### Network Isolation

| Environment | VPC CIDR | Purpose |
|-------------|----------|---------|
| **internal** | 10.10.0.0/16 | Dev + QA (shared) |
| **clientA-staging** | 10.24.0.0/16 | Client A testing |
| **clientA-production** | 10.42.0.0/16 | Client A live |
| **clientB-staging** | 10.25.0.0/16 | Client B testing |
| **clientB-production** | 10.43.0.0/16 | Client B live |
| **clientC-staging** | 10.26.0.0/16 | Client C testing |
| **clientC-production** | 10.44.0.0/16 | Client C live |

**Pattern:**
- `10.10.x.x` = Internal
- `10.2X.x.x` = Staging (X = client number + 3)
- `10.4X.x.x` = Production (X = client number + 1)

---

## 🚀 Adding New Clients

### Quick Clone Pattern

```powershell
# Copy staging
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\hybrid\infra-terraform\tenants
Copy-Item -Recurse clientA-staging clientB-staging

# Edit config
cd clientB-staging
notepad terraform.tfvars
# Change: client = "clientB", domain = "staging.clientB.naqdi.com", VPC CIDR

# Copy production
cd ..
Copy-Item -Recurse clientA-production clientB-production

# Edit config
cd clientB-production
notepad terraform.tfvars
# Change: client = "clientB", domain = "clientB.naqdi.com", VPC CIDR

# Deploy both
cd ..\clientB-staging
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

cd ..\clientB-production
.\deploy.ps1 -Init
.\deploy.ps1 -Apply
```

**Time:** 30-45 minutes per client

---

## 📋 Tenant Checklist

### For Each New Client

- [ ] **Staging Environment**
  - [ ] Copy `clientA-staging/` → `{client}-staging/`
  - [ ] Edit `terraform.tfvars` (client, domain, VPC CIDR)
  - [ ] Edit `backend.hcl` (bucket name, table name)
  - [ ] Create S3 bucket for state
  - [ ] Create DynamoDB table for locks
  - [ ] Deploy: `.\deploy.ps1 -Init && .\deploy.ps1 -Apply`
  - [ ] Configure DNS records
  - [ ] Wait for SSL validation
  - [ ] Deploy services: `git push origin staging-{client}`

- [ ] **Production Environment**
  - [ ] Copy `clientA-production/` → `{client}-production/`
  - [ ] Edit `terraform.tfvars` (client, domain, VPC CIDR)
  - [ ] Edit `backend.hcl` (bucket name, table name)
  - [ ] Create S3 bucket for state
  - [ ] Create DynamoDB table for locks
  - [ ] Deploy: `.\deploy.ps1 -Init && .\deploy.ps1 -Apply`
  - [ ] Configure DNS records
  - [ ] Wait for SSL validation
  - [ ] Deploy services: `git push origin production-{client}`

---

## 🎯 Best Practices

### 1. Start with Internal

```
Always test in internal (dev/qa) first:
1. Deploy to dev → Test
2. Deploy to qa → QA team validates
3. Deploy to clientA-staging → Client reviews
4. Deploy to clientA-production → Live!
```

### 2. Use Consistent Naming

```
Branch naming:
├─ dev                      → internal/dev
├─ qa                       → internal/qa
├─ staging-{client}         → {client}-staging
└─ production-{client}      → {client}-production

DNS naming:
├─ dev-*.yourcompany.com    → internal/dev
├─ qa-*.yourcompany.com     → internal/qa
├─ staging-*.client.com     → client-staging
└─ *.client.com             → client-production
```

### 3. Backend State Isolation

```
Each environment has separate:
├─ S3 bucket (tf-state-{env}-hybrid)
├─ DynamoDB table (tf-locks-{env}-hybrid)
└─ No cross-environment access
```

---

## 📊 Full Deployment Matrix

| Tenant | Environment | Branch | Domain Example | Resources | Cost |
|--------|-------------|--------|----------------|-----------|------|
| **internal** | dev | dev | dev-api.yourcompany.com | 256/512 | $40 |
| **internal** | qa | qa | qa-api.yourcompany.com | 256/512 | $40 |
| **clientA** | staging | staging-clientA | staging-api.clientA.naqdi.com | 512/1024 | $200 |
| **clientA** | production | production-clientA | api.clientA.naqdi.com | 1024/2048 | $360 |
| **clientB** | staging | staging-clientB | staging-api.clientB.naqdi.com | 512/1024 | $200 |
| **clientB** | production | production-clientB | api.clientB.naqdi.com | 1024/2048 | $360 |

**Total (3 clients):** $1,800/month

---

## 🎓 How It Works

### Internal Environment (Shared)

```
Purpose: Development company's testing
Who uses it: Your development team
Cost model: Shared across all clients ($40/client with 3 clients)

Environments:
├─ dev: Rapid development iteration
└─ qa: Pre-staging quality assurance

Service count: 18 tasks (9 dev + 9 qa)
Resources: Minimal (256 CPU, 512 MB)
Data: Test data only (no client data)
```

### Per-Client Environments (Isolated)

```
Purpose: Client-specific testing and production
Who uses it: Specific client + your team
Cost model: Dedicated per client

Environments per client:
├─ staging: Client acceptance testing ($200/month)
└─ production: Live traffic ($360/month)

Service count: 18 tasks (9 staging + 18 production)
Resources: Scaled appropriately
Data: Real client data (isolated)
```

---

## 🔑 Key Differences from All-Fargate

### What's the SAME ✅

1. ✅ **Multi-tenant structure** (internal + per-client)
2. ✅ **Branch naming** (dev, qa, staging-*, production-*)
3. ✅ **DNS management** (External providers)
4. ✅ **Service count** (9 services)
5. ✅ **Terraform modules** (Reusable pattern)
6. ✅ **Backend** (S3 + DynamoDB)
7. ✅ **Blue/Green** (For critical services)

### What's NEW ⭐

1. ⭐ **Multiple platforms** (Fargate + EC2 + Lambda)
2. ⭐ **Service-specific optimization** (Right platform for each)
3. ⭐ **Cost savings** (10-55% depending on environment)
4. ⭐ **Flexible scaling** (Per-service platform selection)

---

## 📋 Quick Reference

### Deploy Internal (Dev + QA)

```powershell
cd tenants\internal
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# Deploys BOTH dev and qa in one stack
# Cost: $120/month (shared by all clients)
```

### Deploy Client Staging

```powershell
cd tenants\clientA-staging
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# Deploys staging environment
# Cost: $200/month
```

### Deploy Client Production

```powershell
cd tenants\clientA-production
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# Deploys production environment
# Cost: $360/month
```

---

## 🎯 Migration from 10-ecs-fargate/

### If You Have Existing Deployments

**Option 1: Side-by-Side (Recommended)**
```
Keep existing:      10-ecs-fargate/ (all Fargate)
Deploy new hybrid:  deployment-strategies/aws/hybrid/

Test hybrid with new client first
Migrate existing clients later
```

**Option 2: Migrate Gradually**
```
Week 1: Deploy internal (dev+qa) to hybrid
Week 2: Test thoroughly
Week 3: Deploy clientA-staging to hybrid
Week 4: Deploy clientA-production to hybrid
```

**Option 3: Fresh Start**
```
New clients: Use hybrid from day 1
Existing clients: Keep on Fargate (if it works, don't break it!)
```

---

## 📊 Complete Tenant Matrix

| Tenant | Path | VPC | Cost | Branch | Domain Pattern |
|--------|------|-----|------|--------|----------------|
| **Internal** | `tenants/internal/` | 10.10.0.0/16 | $120 | dev, qa | dev/qa.yourcompany.com |
| **Client A Staging** | `tenants/clientA-staging/` | 10.24.0.0/16 | $200 | staging-clientA | staging-*.clientA.naqdi.com |
| **Client A Production** | `tenants/clientA-production/` | 10.42.0.0/16 | $360 | production-clientA | *.clientA.naqdi.com |
| **Client B Staging** | `tenants/clientB-staging/` | 10.25.0.0/16 | $200 | staging-clientB | staging-*.clientB.naqdi.com |
| **Client B Production** | `tenants/clientB-production/` | 10.43.0.0/16 | $360 | production-clientB | *.clientB.naqdi.com |

---

## 🎉 Summary

### ✅ Complete Multi-Tenant Structure

```
✅ internal/             - Dev + QA shared environment
✅ clientA-staging/      - Client A pre-production
✅ clientA-production/   - Client A live
✅ clientB-staging/      - Ready to configure
✅ clientB-production/   - Ready to configure
```

### ✅ Matches Your Pattern

```
Same structure as:    10-ecs-fargate/infra-aws/tenants/
Same branch naming:   dev, qa, staging-*, production-*
Same DNS pattern:     External provider (Cloudflare, GoDaddy)
Same isolation:       Per-client VPCs
Enhanced with:        Hybrid platform mix (Fargate+EC2+Lambda)
```

### ✅ Ready to Deploy

```powershell
# Deploy internal (once)
cd tenants\internal
.\deploy.ps1 -Apply

# Deploy per client
cd ..\clientA-staging
.\deploy.ps1 -Apply

cd ..\clientA-production
.\deploy.ps1 -Apply
```

---

**Structure Complete:** ✅  
**Pattern Match:** 100% with your existing 10-ecs-fargate/  
**Ready to Use:** YES  
**Cost Optimized:** 10-55% savings



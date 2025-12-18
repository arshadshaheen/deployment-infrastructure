# AWS Hybrid Deployment Infrastructure

**Cost-Optimized Multi-Strategy Deployment for 9 Microservices**

---

## 🎯 Overview

This infrastructure uses a **hybrid approach** to optimize costs while maintaining production reliability. Different deployment strategies are used based on service requirements and client budget.

### 💰 Cost Savings Summary

| Approach | Monthly Cost | Savings |
|----------|--------------|---------|
| **All Fargate (Old)** | $1,480 | Baseline |
| **Hybrid (New)** | $620 | **58% cheaper** ($860/month saved!) |

---

## 📊 Deployment Strategy by Environment

### Internal Cluster (Dev + QA)

**Strategy:** AWS Lightsail Containers  
**Cost:** $80/month total (both dev + qa)  
**Why:** 90% cost savings for low-traffic development environments

```
Internal (Dev + QA):
├─ Lightsail Medium ($40/month) - Dev environment
│  └─ All 9 services: 2GB RAM total
│
└─ Lightsail Medium ($40/month) - QA environment
   └─ All 9 services: 2GB RAM total

Total: $80/month (was $280 with Fargate)
Savings: 71% ($200/month saved!)
```

### Per-Client Production (High Traffic)

**Strategy:** ECS Fargate with Blue/Green  
**Cost:** $400/month per client  
**Why:** Zero-downtime deployments, enterprise reliability

```
Client A Production (High Traffic):
├─ Public Services (6): ECS Fargate Blue/Green
│  ├─ rest-api
│  ├─ crm-admin
│  ├─ crm-client
│  ├─ mt5-sockets-service
│  ├─ notification-microservice
│  └─ mt5-manager-microservice
│
├─ Background Services (2): AWS Lambda
│  ├─ mail-microservice (triggered)
│  └─ mail-microservice-cron (scheduled)
│
└─ Batch Processing (1): ECS on EC2 Spot
   └─ mt5-history-microservice

Total: $360/month (was $400)
Savings: 10% ($40/month)
```

### Per-Client Production (Budget/Low Traffic)

**Strategy:** ECS on EC2 with Spot Instances  
**Cost:** $180/month per client  
**Why:** 55% cost savings for predictable workloads

```
Client B Production (Budget):
├─ All 9 services: ECS on EC2 Spot
│  ├─ t3.large × 2 (Spot instances)
│  ├─ 70% cheaper than on-demand
│  └─ Auto-scaling group (1-4 instances)
│
└─ Infrastructure: ALB, NAT, RDS

Total: $180/month (was $400)
Savings: 55% ($220/month saved!)
```

---

## 📁 Directory Structure

```
10-deployment-infrastructure/
├── README.md                          # This file
├── INDEX.md                           # Documentation hub
├── DECISION-MATRIX.md                 # Choose the right strategy
├── COST-CALCULATOR.md                 # Interactive cost estimator
├── MIGRATION-GUIDE.md                 # How to migrate existing deployments
│
├── deployment-strategies/
│   └── aws/
│       ├── README.md                  # AWS overview
│       │
│       ├── fargate/                   # Current production strategy
│       │   ├── README.md
│       │   ├── QUICK-START.md
│       │   ├── infra-aws/            # Terraform for Fargate
│       │   │   ├── modules/
│       │   │   └── tenants/
│       │   └── docs/
│       │
│       ├── ec2-spot/                  # Budget-friendly option
│       │   ├── README.md
│       │   ├── QUICK-START.md
│       │   ├── COST-ANALYSIS.md
│       │   ├── infra-aws/            # Terraform for ECS on EC2
│       │   │   ├── modules/
│       │   │   │   ├── ecs-cluster/
│       │   │   │   ├── asg/          # Auto-scaling group
│       │   │   │   └── spot-config/
│       │   │   └── tenants/
│       │   └── docs/
│       │
│       ├── lightsail/                 # Ultra-cheap for dev/qa
│       │   ├── README.md
│       │   ├── QUICK-START.md
│       │   ├── LIMITATIONS.md
│       │   ├── terraform/
│       │   └── deployment-scripts/
│       │
│       ├── lambda/                    # Serverless background jobs
│       │   ├── README.md
│       │   ├── CONTAINER-IMAGE-GUIDE.md
│       │   ├── terraform/
│       │   └── examples/
│       │
│       └── hybrid/                    # Mix of strategies
│           ├── README.md
│           ├── ARCHITECTURE.md
│           ├── ORCHESTRATION-GUIDE.md
│           └── reference-implementations/
│               ├── high-traffic-client/
│               ├── budget-client/
│               └── pilot-client/
│
├── shared/
│   ├── docker/                        # Shared Dockerfiles
│   ├── github-actions/                # CI/CD workflows
│   ├── monitoring/                    # CloudWatch, alerts
│   └── security/                      # WAF, security groups
│
└── apps/                              # Service source code
    ├── rest-api/
    ├── crm-admin/
    ├── crm-client/
    ├── mt5-sockets-service/
    ├── notification-microservice/
    ├── mt5-manager-microservice/
    ├── mail-microservice/
    ├── mail-microservice-cron/
    └── mt5-history-microservice/
```

---

## 🚀 Quick Start

### 1️⃣ Choose Your Strategy

Use our **decision matrix** to find the best deployment strategy:

```bash
# Read the decision guide
cat DECISION-MATRIX.md
```

**Quick Decision Tree:**

```
Is this for internal dev/qa?
├─ YES → Use Lightsail ($40/month)
└─ NO → Continue...

Is this a production client?
├─ YES → Continue...
└─ NO → Use Lightsail

Does client have >100k requests/day?
├─ YES → Use Fargate + Lambda Hybrid ($360/month)
└─ NO → Continue...

Does client have predictable 24/7 traffic?
├─ YES → Use ECS EC2 Spot ($180/month)
└─ NO → Use Fargate ($400/month)

Is this a pilot/demo?
└─ Use Lightsail ($40/month)
```

### 2️⃣ Deploy Your Environment

#### Option A: Internal Dev/QA (Lightsail)

```powershell
cd deployment-strategies\aws\lightsail
.\deploy-dev-qa.ps1 -Environment dev
```

#### Option B: Production High-Traffic (Fargate Hybrid)

```powershell
cd deployment-strategies\aws\hybrid\reference-implementations\high-traffic-client
terraform init
terraform plan -var-file="client.tfvars"
terraform apply
```

#### Option C: Production Budget (EC2 Spot)

```powershell
cd deployment-strategies\aws\ec2-spot
terraform init
terraform plan -var-file="tenants\clientB\terraform.tfvars"
terraform apply
```

### 3️⃣ Configure DNS

All strategies require external DNS configuration:

```powershell
# Get DNS records to configure
terraform output dns_configuration_guide
```

See [`DNS-CONFIGURATION-GUIDE.md`](./DNS-CONFIGURATION-GUIDE.md)

---

## 📊 Strategy Comparison

### Feature Matrix

| Feature | Lightsail | ECS EC2 Spot | Fargate | Lambda |
|---------|-----------|--------------|---------|--------|
| **Cost (9 services)** | $40/mo | $180/mo | $400/mo | $50/mo |
| **Management Effort** | ⭐ Low | ⭐⭐ Medium | ⭐ Low | ⭐ Low |
| **Auto-scaling** | Limited | Good | Excellent | Instant |
| **Deployment Speed** | Fast | Medium | Fast | Instant |
| **Blue/Green Support** | ❌ No | ✅ Yes | ✅ Yes | ✅ Yes |
| **WebSocket Support** | ✅ Yes | ✅ Yes | ✅ Yes | ❌ No |
| **Max RAM per Service** | 2GB total | 8GB | 30GB | 10GB |
| **Cold Start** | None | None | 1-2s | 2-10s |
| **Best For** | Dev/QA | 24/7 Traffic | Variable Load | Background Jobs |

### Cost Breakdown Detail

#### Lightsail (Dev/QA)

```
Component             Cost/Month
────────────────────────────────
Container Service     $40
  ├─ 2GB RAM total
  ├─ 1 vCPU
  ├─ 10 containers max
  ├─ Load balancer (included)
  └─ SSL certificate (included)

Total:                $40/month
```

#### ECS EC2 Spot (Budget Production)

```
Component                 Cost/Month
────────────────────────────────────
2 × t3.large (Spot)      $45
  ├─ 2 vCPU, 8GB RAM each
  └─ 70% discount vs on-demand

ALB                      $25
NAT Gateway              $35
ECS (no charge)          $0
ECR                      $10
CloudWatch               $15
WAF                      $20
RDS (db.t3.medium)       $60
────────────────────────────────────
Total:                   $180/month
```

#### Fargate Hybrid (High-Traffic Production)

```
Component                      Cost/Month
─────────────────────────────────────────
ECS Fargate (6 services)       $280
  ├─ rest-api
  ├─ crm-admin
  ├─ crm-client
  ├─ mt5-sockets
  ├─ notification
  └─ mt5-manager

Lambda (2 services)            $5
  ├─ mail-microservice
  └─ mail-cron

ECS EC2 Spot (1 service)       $15
  └─ mt5-history

Infrastructure                 $60
  ├─ ALB, NAT, ECR, CloudWatch

Total:                         $360/month
```

---

## 🎯 Recommended Hybrid Setup

### Scenario 1: Startup with 1 Client

```
Internal (Dev/QA):
├─ Lightsail:                  $80/month

Client A (Production):
├─ ECS EC2 Spot:               $180/month
────────────────────────────────────────
Total:                         $260/month

vs All-Fargate:                $680/month
Savings:                       62% ($420/month)
```

### Scenario 2: Growing Company with 3 Clients

```
Internal (Dev/QA):
├─ Lightsail:                  $80/month

Client A (High-Traffic):
├─ Fargate Hybrid:             $360/month

Client B (Medium):
├─ ECS EC2 Spot:               $180/month

Client C (Pilot):
├─ Lightsail:                  $40/month
────────────────────────────────────────
Total:                         $660/month

vs All-Fargate:                $1,480/month
Savings:                       55% ($820/month)
```

### Scenario 3: Enterprise with 10 Clients

```
Internal (Dev/QA):
├─ Lightsail:                  $80/month

5 High-Traffic Clients:
├─ Fargate Hybrid × 5:         $1,800/month

3 Medium Clients:
├─ ECS EC2 Spot × 3:           $540/month

2 Pilot Clients:
├─ Lightsail × 2:              $80/month
────────────────────────────────────────
Total:                         $2,500/month

vs All-Fargate:                $4,280/month
Savings:                       42% ($1,780/month)
```

---

## 🔄 Migration Paths

### From All-Fargate to Hybrid

See [`MIGRATION-GUIDE.md`](./MIGRATION-GUIDE.md) for detailed steps.

**Summary:**

```
Phase 1: Migrate Internal Dev/QA to Lightsail
├─ Timeline: 1 day
├─ Savings: $200/month
└─ Risk: Low (non-production)

Phase 2: Migrate Low-Traffic Clients to EC2 Spot
├─ Timeline: 1 week per client
├─ Savings: $220/month per client
└─ Risk: Medium (test thoroughly)

Phase 3: Migrate Background Services to Lambda
├─ Timeline: 2 days
├─ Savings: $40/month per client
└─ Risk: Low (async services)
```

---

## 📖 Documentation

### Getting Started
- [`20-QUICK-START.md`](./20-QUICK-START.md) - Deploy in 30 minutes
- [`30-DECISION-MATRIX.md`](./30-DECISION-MATRIX.md) - Choose the right strategy
- [`40-COST-CALCULATOR.md`](./40-COST-CALCULATOR.md) - Estimate your costs

### Deployment Strategies
- [`deployment-strategies/aws/fargate/README.md`](./deployment-strategies/aws/fargate/README.md)
- [`deployment-strategies/aws/ec2-spot/README.md`](./deployment-strategies/aws/ec2-spot/README.md)
- [`deployment-strategies/aws/lightsail/README.md`](./deployment-strategies/aws/lightsail/README.md)
- [`deployment-strategies/aws/lambda/README.md`](./deployment-strategies/aws/lambda/README.md)
- [`deployment-strategies/aws/hybrid/README.md`](./deployment-strategies/aws/hybrid/README.md)

### Operations
- [`MONITORING.md`](./MONITORING.md) - Observability setup
- [`TROUBLESHOOTING.md`](./TROUBLESHOOTING.md) - Common issues
- [`SCALING-GUIDE.md`](./SCALING-GUIDE.md) - When to scale up/down

### Architecture
- [`ARCHITECTURE.md`](./ARCHITECTURE.md) - System design
- [`SECURITY.md`](./SECURITY.md) - Security best practices

---

## 🛠️ Prerequisites

### Required Tools

```powershell
# Terraform
choco install terraform

# AWS CLI
choco install awscli

# Docker
choco install docker-desktop
```

### AWS Permissions

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecs:*",
        "ec2:*",
        "elasticloadbalancing:*",
        "lightsail:*",
        "lambda:*",
        "ecr:*",
        "iam:*",
        "logs:*"
      ],
      "Resource": "*"
    }
  ]
}
```

---

## 🎓 Learning Resources

### For Each Strategy

1. **Lightsail** - Easiest, cheapest (dev/qa)
   - [AWS Lightsail Containers Guide](https://aws.amazon.com/lightsail/containers/)
   - [`deployment-strategies/aws/lightsail/TUTORIAL.md`](./deployment-strategies/aws/lightsail/TUTORIAL.md)

2. **ECS EC2 Spot** - Best cost/performance (production budget)
   - [Spot Instances Best Practices](https://aws.amazon.com/ec2/spot/)
   - [`deployment-strategies/aws/ec2-spot/TUTORIAL.md`](./deployment-strategies/aws/ec2-spot/TUTORIAL.md)

3. **Fargate** - Most reliable (production high-traffic)
   - [ECS Fargate Guide](https://aws.amazon.com/fargate/)
   - [`deployment-strategies/aws/fargate/TUTORIAL.md`](./deployment-strategies/aws/fargate/TUTORIAL.md)

4. **Lambda** - Serverless (background jobs)
   - [Lambda Container Images](https://aws.amazon.com/blogs/aws/new-for-aws-lambda-container-image-support/)
   - [`deployment-strategies/aws/lambda/TUTORIAL.md`](./deployment-strategies/aws/lambda/TUTORIAL.md)

---

## 🤝 Contributing

When adding new deployment strategies:

1. Create new directory under `deployment-strategies/aws/`
2. Add comprehensive README.md
3. Include Terraform modules
4. Update this main README
5. Add to DECISION-MATRIX.md

---

## 📞 Support

- **Documentation Issues**: Open GitHub issue
- **Infrastructure Help**: See [`TROUBLESHOOTING.md`](./TROUBLESHOOTING.md)
- **Cost Questions**: Use [`COST-CALCULATOR.md`](./COST-CALCULATOR.md)

---

## 🔄 Version History

| Version | Date | Changes |
|---------|------|---------|
| 2.0 | 2025-11-03 | Added hybrid approach, cost optimization |
| 1.0 | 2025-10-27 | Initial Fargate-only setup |

---

**Ready to deploy?** Start with [`20-QUICK-START.md`](./20-QUICK-START.md)

**Need help choosing?** See [`30-DECISION-MATRIX.md`](./30-DECISION-MATRIX.md)

**Want to estimate costs?** Use [`40-COST-CALCULATOR.md`](./40-COST-CALCULATOR.md)


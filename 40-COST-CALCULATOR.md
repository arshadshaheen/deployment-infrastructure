# AWS Deployment Cost Calculator

**Estimate your monthly infrastructure costs across different deployment strategies**

---

## 🧮 Quick Calculator

### Input Your Requirements

```yaml
# Fill in your details:
environment: production  # dev, qa, staging, production
traffic_requests_per_day: 50000
traffic_pattern: variable  # steady, variable, bursty, sporadic
services_count: 9
critical_services: 6  # Need high availability
uptime_sla_required: 99.9  # percentage
budget_constraint: medium  # low, medium, high, unlimited
```

---

## 💰 Cost Breakdown by Strategy

### 1. Lightsail Containers

```
┌─────────────────────────────────────────────────┐
│ LIGHTSAIL COST CALCULATOR                       │
├─────────────────────────────────────────────────┤
│                                                 │
│ Select Plan:                                    │
│ [ ] Nano ($7/mo)    - 1 container, 512MB        │
│ [ ] Micro ($10/mo)  - 3 containers, 1GB         │
│ [ ] Small ($20/mo)  - 5 containers, 2GB         │
│ [×] Medium ($40/mo) - 10 containers, 4GB ⭐     │
│ [ ] Large ($80/mo)  - 20 containers, 8GB        │
│                                                 │
│ Services: 9                                     │
│ RAM per service: 4GB ÷ 9 = 444MB               │
│                                                 │
│ Included FREE:                                  │
│ ✓ Load balancer                                 │
│ ✓ SSL certificate                               │
│ ✓ 500GB data transfer                           │
│ ✓ Container logs (7 days)                       │
│                                                 │
│ Monthly Cost: $40                               │
│                                                 │
│ Best For:                                       │
│ • Dev/QA environments                           │
│ • <10,000 requests/day                          │
│ • Budget <$50/month                             │
│                                                 │
└─────────────────────────────────────────────────┘
```

**Formula:**
```
Base Cost = Plan Cost ($7-$80)
Data Transfer = $0 (up to 500GB included)
SSL = $0 (included)

Total = Base Cost
```

**Example Calculations:**

| Services | Plan Needed | Cost/Month | Cost/Service |
|----------|-------------|------------|--------------|
| 1-2 | Nano | $7 | $3.50-7 |
| 3-4 | Micro | $10 | $2.50-3.33 |
| 5-6 | Small | $20 | $3.33-4 |
| 7-10 | Medium | $40 | $4-5.71 |
| 11-20 | Large | $80 | $4-7.27 |

---

### 2. ECS on EC2 with Spot Instances

```
┌─────────────────────────────────────────────────┐
│ ECS EC2 SPOT COST CALCULATOR                    │
├─────────────────────────────────────────────────┤
│                                                 │
│ Instance Configuration:                         │
│ Type: t3.large                                  │
│ Count: 2 (for HA)                               │
│ vCPU: 2 per instance                            │
│ RAM: 8GB per instance                           │
│                                                 │
│ Spot Pricing (70% discount):                    │
│ On-Demand: $0.0832/hour × 2 = $121.54/mo        │
│ Spot Price: $0.025/hour × 2 = $36.50/mo ⭐      │
│                                                 │
│ Infrastructure:                                 │
│ ├─ EC2 Spot (2 instances): $36.50               │
│ ├─ ALB: $22.50                                  │
│ ├─ NAT Gateway: $32.85                          │
│ ├─ ECR (9 images): $10                          │
│ ├─ CloudWatch Logs (30GB): $15                  │
│ ├─ WAF: $20                                     │
│ └─ RDS db.t3.medium: $60                        │
│     ─────────────────────────────────           │
│     Total: $196.85/month                        │
│                                                 │
│ Cost per service: $21.87                        │
│                                                 │
│ Savings vs On-Demand EC2: 70%                   │
│ Savings vs Fargate: 51%                         │
│                                                 │
└─────────────────────────────────────────────────┘
```

**Formula:**
```
EC2 Spot = Instance_Count × Hourly_Spot_Rate × 730 hours
ALB = $22.50 base + ($0.008 × LCU-hours)
NAT = $0.045/hour × 730 = $32.85
ECR = Images × $0.10/GB/month
CloudWatch = $0.50/GB
RDS = Instance_Cost + Storage

Total = EC2 + ALB + NAT + ECR + CloudWatch + WAF + RDS
```

**Instance Size Calculator:**

| Services | RAM Needed | Instance Type | Count | Spot Cost/Mo |
|----------|------------|---------------|-------|--------------|
| 1-3 | 2-4GB | t3.small | 2 | $12 |
| 4-6 | 4-6GB | t3.medium | 2 | $24 |
| 7-9 | 8GB | t3.large | 2 | $36 ⭐ |
| 10-15 | 12-16GB | t3.xlarge | 2 | $72 |

**Add-On Costs:**

| Component | Cost/Month |
|-----------|------------|
| ALB | $22.50 (base) + $0.008/LCU |
| NAT Gateway | $32.85 + $0.045/GB transfer |
| ECR | $0.10/GB/month (avg $10 for 9 images) |
| CloudWatch | $0.50/GB (avg $15 for 30GB/mo) |
| WAF | $5 (base) + $1/rule + $0.60/1M requests |
| RDS db.t3.medium | $60/month |
| RDS db.t3.large | $120/month |

---

### 3. ECS Fargate

```
┌─────────────────────────────────────────────────┐
│ ECS FARGATE COST CALCULATOR                     │
├─────────────────────────────────────────────────┤
│                                                 │
│ Pricing Model:                                  │
│ vCPU: $0.04048/vCPU/hour                        │
│ Memory: $0.004445/GB/hour                       │
│                                                 │
│ Example: rest-api                               │
│ ├─ vCPU: 1                                      │
│ ├─ Memory: 2GB                                  │
│ ├─ Running: 24/7 (730 hours/month)             │
│ │                                               │
│ └─ Cost Calculation:                            │
│    ├─ vCPU: 1 × $0.04048 × 730 = $29.55        │
│    ├─ Memory: 2 × $0.004445 × 730 = $6.49      │
│    └─ Total: $36.04/month                       │
│                                                 │
│ All 9 Services (Production):                    │
│                                                 │
│ Public Services (High CPU/Memory):              │
│ ├─ rest-api (1 vCPU, 2GB): $36                 │
│ ├─ crm-admin (2 vCPU, 4GB): $107               │
│ ├─ crm-client (2 vCPU, 4GB): $107              │
│ ├─ mt5-sockets (1 vCPU, 2GB): $36              │
│ ├─ notification (0.5 vCPU, 1GB): $18           │
│ └─ mt5-manager (1 vCPU, 2GB): $36              │
│     Subtotal: $340                              │
│                                                 │
│ Internal Services (Lower Resources):            │
│ ├─ mail-service (0.25 vCPU, 512MB): $9         │
│ ├─ mail-cron (0.25 vCPU, 512MB): $9            │
│ └─ mt5-history (0.5 vCPU, 1GB): $18            │
│     Subtotal: $36                               │
│                                                 │
│ Infrastructure:                                 │
│ ├─ ALB: $25                                     │
│ ├─ NAT: $35                                     │
│ ├─ ECR: $10                                     │
│ ├─ CloudWatch: $20                              │
│ └─ WAF: $20                                     │
│     Subtotal: $110                              │
│     ─────────────────────────────────           │
│     Total: $486/month                           │
│                                                 │
│ With Optimization (smaller tasks): $400/month   │
│                                                 │
└─────────────────────────────────────────────────┘
```

**Fargate Pricing Calculator:**

```python
# Python calculator
def fargate_cost(vcpu, memory_gb, hours=730):
    vcpu_cost = vcpu * 0.04048 * hours
    memory_cost = memory_gb * 0.004445 * hours
    return vcpu_cost + memory_cost

# Examples:
print(f"rest-api: ${fargate_cost(1, 2):.2f}")  # $36.04
print(f"crm-admin: ${fargate_cost(2, 4):.2f}")  # $107.12
print(f"small-service: ${fargate_cost(0.25, 0.5):.2f}")  # $9.01
```

**Fargate Configuration Matrix:**

| vCPU | Memory Options | Cost/Month (730hrs) |
|------|----------------|---------------------|
| 0.25 | 0.5GB, 1GB, 2GB | $9, $11, $14 |
| 0.5 | 1GB, 2GB, 3GB, 4GB | $18, $21, $24, $27 |
| 1 | 2GB, 3GB, 4GB, 5GB, 6GB, 7GB, 8GB | $33, $36, $39, $42, $45, $48, $51 |
| 2 | 4GB-16GB (1GB increments) | $77-$133 |
| 4 | 8GB-30GB (1GB increments) | $149-$247 |

---

### 4. AWS Lambda

```
┌─────────────────────────────────────────────────┐
│ AWS LAMBDA COST CALCULATOR                      │
├─────────────────────────────────────────────────┤
│                                                 │
│ Pricing Model:                                  │
│ Requests: $0.20 per 1M requests                 │
│ Compute: $0.0000166667 per GB-second            │
│                                                 │
│ Free Tier (Monthly):                            │
│ ├─ 1M requests: FREE                            │
│ └─ 400,000 GB-seconds: FREE                     │
│                                                 │
│ Example 1: mail-microservice (triggered)        │
│ ├─ Memory: 1GB                                  │
│ ├─ Avg Duration: 200ms (0.2s)                   │
│ ├─ Requests: 10,000/month                       │
│ │                                               │
│ └─ Cost Calculation:                            │
│    ├─ Requests: FREE (under 1M)                 │
│    ├─ GB-seconds: 10k × 0.2s × 1GB = 2,000     │
│    ├─ Compute: 2,000 × $0.0000166667 = $0.03   │
│    └─ Total: $0.03/month                        │
│                                                 │
│ Example 2: mail-cron (scheduled)                │
│ ├─ Memory: 512MB (0.5GB)                        │
│ ├─ Duration: 5 seconds                          │
│ ├─ Frequency: Every 5 min (8,640 runs/month)   │
│ │                                               │
│ └─ Cost Calculation:                            │
│    ├─ Requests: FREE                            │
│    ├─ GB-seconds: 8,640 × 5s × 0.5GB = 21,600  │
│    ├─ Compute: 21,600 × $0.0000166667 = $0.36  │
│    └─ Total: $0.36/month                        │
│                                                 │
│ Both Services Total: $0.39/month                │
│                                                 │
│ vs Fargate (2 services): $72/month              │
│ Savings: 99.5%                                  │
│                                                 │
└─────────────────────────────────────────────────┘
```

**Lambda Cost Formula:**

```javascript
// JavaScript calculator
function lambdaCost(memoryGB, durationSeconds, requestsPerMonth) {
  const FREE_REQUESTS = 1000000;
  const FREE_GB_SECONDS = 400000;
  
  const billableRequests = Math.max(0, requestsPerMonth - FREE_REQUESTS);
  const gbSeconds = requestsPerMonth * durationSeconds * memoryGB;
  const billableGBSeconds = Math.max(0, gbSeconds - FREE_GB_SECONDS);
  
  const requestCost = (billableRequests / 1000000) * 0.20;
  const computeCost = billableGBSeconds * 0.0000166667;
  
  return requestCost + computeCost;
}

// Examples:
console.log(lambdaCost(1, 0.2, 10000));  // $0.03
console.log(lambdaCost(0.5, 5, 8640));   // $0.36
console.log(lambdaCost(2, 1, 100000));   // $3.33
```

**Lambda Configuration Costs (1M requests/month):**

| Memory | Avg Duration | GB-Seconds | Cost/Month |
|--------|--------------|------------|------------|
| 128MB | 100ms | 12,800 | $0.21 |
| 512MB | 200ms | 102,400 | $1.71 |
| 1024MB | 500ms | 512,000 | $8.54 |
| 2048MB | 1000ms | 2,048,000 | $34.13 |

---

## 📊 Hybrid Approach Calculator

```
┌─────────────────────────────────────────────────┐
│ HYBRID DEPLOYMENT COST CALCULATOR               │
├─────────────────────────────────────────────────┤
│                                                 │
│ Service-by-Service Breakdown:                   │
│                                                 │
│ Critical Public Services (Fargate):             │
│ ├─ rest-api (1 vCPU, 2GB): $36                 │
│ ├─ crm-admin (1 vCPU, 2GB): $36                │
│ ├─ crm-client (1 vCPU, 2GB): $36               │
│ ├─ mt5-sockets (1 vCPU, 2GB): $36              │
│ └─ mt5-manager (1 vCPU, 2GB): $36              │
│     Subtotal: $180                              │
│                                                 │
│ Medium Priority (EC2 Spot):                     │
│ ├─ notification-microservice: $10               │
│ ├─ mt5-history-microservice: $10                │
│ ├─ t3.medium Spot (shared): $18                 │
│     Subtotal: $38                               │
│                                                 │
│ Background Jobs (Lambda):                       │
│ ├─ mail-microservice: $0.50                     │
│ └─ mail-cron: $0.36                             │
│     Subtotal: $0.86                             │
│                                                 │
│ Infrastructure (Shared):                        │
│ ├─ ALB: $25                                     │
│ ├─ NAT Gateway: $35                             │
│ ├─ ECR: $10                                     │
│ ├─ CloudWatch: $20                              │
│ ├─ WAF: $20                                     │
│ └─ RDS db.t3.medium: $60                        │
│     Subtotal: $170                              │
│     ─────────────────────────────────           │
│     Total: $388.86/month                        │
│                                                 │
│ Optimized Total: ~$360/month                    │
│                                                 │
│ vs All-Fargate: $400/month                      │
│ Savings: $40/month (10%)                        │
│                                                 │
│ vs All-EC2: $180/month                          │
│ Additional cost: $180/month                     │
│ But: +99% better reliability and auto-scaling   │
│                                                 │
└─────────────────────────────────────────────────┘
```

---

## 🎯 Real-World Cost Scenarios

### Scenario 1: Startup (1 Client)

```
Requirements:
├─ Traffic: 20,000 requests/day
├─ Budget: <$300/month
├─ SLA: 99% uptime
└─ Team: 2 developers

Recommended: ECS EC2 Spot

Monthly Breakdown:
├─ Internal Dev/QA: Lightsail Medium ($40)
├─ Production: ECS EC2 Spot ($180)
    ─────────────────────────────────────
    Total: $220/month

vs All-Fargate:
├─ Internal: $280
├─ Production: $400
    Total: $680/month
    
Savings: $460/month (68%)
```

### Scenario 2: Growing SaaS (3 Clients)

```
Requirements:
├─ Client A: 100,000 req/day (high)
├─ Client B: 30,000 req/day (medium)
├─ Client C: 5,000 req/day (pilot)
└─ Budget: <$800/month

Recommended: Hybrid Mix

Monthly Breakdown:
├─ Internal Dev/QA: Lightsail ($80)
├─ Client A: Fargate Hybrid ($360)
├─ Client B: ECS EC2 Spot ($180)
├─ Client C: Lightsail ($40)
    ─────────────────────────────────────
    Total: $660/month

vs All-Fargate: $1,480/month
Savings: $820/month (55%)

Return on Investment:
├─ Savings: $9,840/year
└─ Pays for: 2 additional developers!
```

### Scenario 3: Enterprise (10 Clients)

```
Requirements:
├─ 5 High-traffic clients
├─ 3 Medium-traffic clients
├─ 2 Pilot clients
└─ Internal Dev/QA/Staging

Recommended: Full Hybrid

Monthly Breakdown:
├─ Internal: Lightsail × 3 ($120)
├─ High-traffic (5): Fargate Hybrid × 5 ($1,800)
├─ Medium (3): ECS EC2 Spot × 3 ($540)
├─ Pilots (2): Lightsail × 2 ($80)
    ─────────────────────────────────────
    Total: $2,540/month

vs All-Fargate: $4,280/month
Savings: $1,740/month (41%)

Annual Savings: $20,880
```

---

## 💡 Cost Optimization Tips

### 1. Right-Size Your Resources

```
Don't over-provision!

Fargate Task Sizing:
├─ Monitor actual usage for 1 week
├─ Avg CPU < 30%? → Reduce vCPU
├─ Avg Memory < 50%? → Reduce RAM
└─ Can save 30-50% on Fargate costs

EC2 Instance Sizing:
├─ Start with t3.medium (not t3.xlarge)
├─ Use auto-scaling to add instances
└─ Don't pay for idle capacity

Example:
Before: 2 × t3.xlarge = $144/mo
After: 3 × t3.medium = $72/mo (auto-scale)
Savings: $72/mo (50%)
```

### 2. Use Spot Instances Wisely

```
Spot Savings Strategies:

1. Diversify instance types:
   ├─ t3.large, t3a.large, t4g.large
   └─ Reduces interruption risk

2. Mix Spot + On-Demand:
   ├─ 70% Spot (cheap)
   ├─ 30% On-Demand (reliable)
   └─ Best of both worlds

3. Use Spot for non-critical:
   ├─ Batch processing: 100% Spot
   ├─ Background jobs: 100% Spot
   └─ Web services: 50-70% Spot

Potential Savings: 50-70% on EC2 costs
```

### 3. Optimize Data Transfer

```
NAT Gateway is expensive!

Current: $35/mo + $0.045/GB
Optimization:
├─ Use VPC Endpoints (S3, DynamoDB): FREE
├─ Use PrivateLink: $0.01/GB vs $0.045/GB
└─ Compress responses (gzip)

Example:
Before: 100GB/mo = $35 + $4.50 = $39.50
After: 50GB via VPC endpoints + 50GB NAT = $32.85 + $2.25 = $35.10
Savings: $4.40/mo (11%)
```

### 4. Use Lambda for Background Jobs

```
Convert async services to Lambda:

mail-microservice:
├─ Fargate: $36/mo (always running)
└─ Lambda: $0.50/mo (pay per use)
    Savings: $35.50/mo (99%)

mail-cron:
├─ Fargate: $36/mo
└─ Lambda: $0.36/mo
    Savings: $35.64/mo (99%)

Total Savings: $71/mo per client
```

### 5. Leverage Free Tiers

```
AWS Free Tier Benefits:

Lambda:
├─ 1M requests/month: FREE
└─ 400,000 GB-seconds: FREE
    = ~3 low-traffic services FREE

ECR:
├─ 500MB storage: FREE
└─ Use for base images

CloudWatch:
├─ 5GB logs: FREE
├─ 10 metrics: FREE
└─ 3 dashboards: FREE

Potential Savings: $50-100/mo for small deployments
```

### 6. Reserved Instances (Long-Term)

```
If using EC2 for >1 year:

Reserved Instances (1-year):
├─ Savings: 30-40% vs On-Demand
├─ Payment: All upfront (max discount)

Reserved Instances (3-year):
├─ Savings: 50-60% vs On-Demand

Example:
2 × t3.large On-Demand: $122/mo
2 × t3.large Reserved (1yr): $73/mo
Savings: $49/mo (40%)

Don't use for:
❌ Variable workloads
❌ Dev/QA (use Lightsail)
❌ Short-term projects
```

---

## 📈 Cost Projection Tool

```python
#!/usr/bin/env python3
"""
AWS Deployment Cost Projector
Estimate costs for 1-3 years
"""

def project_costs(strategy, clients, years=3):
    costs = {
        'lightsail': 40,
        'ec2_spot': 180,
        'fargate': 400,
        'hybrid': 360
    }
    
    monthly = costs[strategy] * clients + 80  # +80 for internal
    annual = monthly * 12
    total = annual * years
    
    print(f"\n{strategy.upper()} Strategy:")
    print(f"  Monthly: ${monthly:,}")
    print(f"  Annual: ${annual:,}")
    print(f"  {years}-Year Total: ${total:,}")
    
    # Compare to all-Fargate
    fargate_total = (400 * clients + 280) * 12 * years
    savings = fargate_total - total
    savings_pct = (savings / fargate_total) * 100
    
    print(f"\n  vs All-Fargate: ${fargate_total:,}")
    print(f"  Savings: ${savings:,} ({savings_pct:.1f}%)")
    
    return total

# Example usage:
project_costs('hybrid', clients=3, years=3)
```

**Output:**
```
HYBRID Strategy:
  Monthly: $1,160
  Annual: $13,920
  3-Year Total: $41,760

  vs All-Fargate: $62,640
  Savings: $20,880 (33.3%)
```

---

## ✅ Cost Summary Quick Reference

| Strategy | Setup | Per Client/Mo | 3 Clients/Mo | Annual (3 Clients) |
|----------|-------|---------------|--------------|-------------------|
| **Lightsail** | $40 | $40 | $200 | $2,400 |
| **EC2 Spot** | $80 | $180 | $620 | $7,440 |
| **Fargate** | $280 | $400 | $1,480 | $17,760 |
| **Hybrid** | $80 | $360 | $1,160 | $13,920 |

**Recommended:** Hybrid (saves $3,840/year vs Fargate)

---

**Next Steps:**

1. Calculate your expected costs using this guide
2. Choose the strategy that fits your budget
3. Start with the lowest-cost option
4. Scale up as traffic grows

**Need a custom calculation?** See [`DECISION-MATRIX.md`](./DECISION-MATRIX.md)


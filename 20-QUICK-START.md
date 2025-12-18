# Quick Start - Hybrid AWS Deployment

**Deploy your 9 microservices in 30-60 minutes**

---

## 🎯 Choose Your Path

### Path A: Internal Dev/QA (Cheapest - $80/month)

**Perfect for:** Development and QA environments

```powershell
cd deployment-strategies\aws\lightsail
.\deploy-dev-qa.ps1
```

📖 **Full Guide:** [`deployment-strategies/aws/lightsail/QUICK-START.md`](./deployment-strategies/aws/lightsail/QUICK-START.md)

---

### Path B: Production Budget ($180/month)

**Perfect for:** Cost-conscious production clients

```powershell
cd deployment-strategies\aws\ec2-spot
terraform init
terraform apply -var-file="tenants\clientA\terraform.tfvars"
```

📖 **Full Guide:** [`deployment-strategies/aws/ec2-spot/QUICK-START.md`](./deployment-strategies/aws/ec2-spot/QUICK-START.md)

---

### Path C: Production High-Traffic ($360/month) ⭐ RECOMMENDED

**Perfect for:** Enterprise clients with variable load

```powershell
cd deployment-strategies\aws\hybrid\reference-implementations\high-traffic-client
terraform init
terraform apply
```

📖 **Full Guide:** [`deployment-strategies/aws/hybrid/README.md`](./deployment-strategies/aws/hybrid/README.md)

---

## 🚀 30-Minute Quick Deploy (Hybrid)

### Step 1: Prerequisites (5 minutes)

```powershell
# Install tools
choco install terraform awscli docker-desktop

# Configure AWS
aws configure
```

### Step 2: Clone & Configure (5 minutes)

```powershell
# Navigate to hybrid deployment
cd c:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\hybrid\reference-implementations\high-traffic-client

# Edit configuration
notepad terraform.tfvars
```

Update these values:

```hcl
client = "your-client-name"
domain = "your-domain.com"
```

### Step 3: Deploy Infrastructure (10 minutes)

```powershell
# Initialize
terraform init

# Review
terraform plan

# Deploy
terraform apply -auto-approve

# Save outputs
terraform output -json > outputs.json
```

### Step 4: Configure DNS (5 minutes)

```powershell
# Get DNS configuration
terraform output dns_configuration_guide
```

Go to your DNS provider (Cloudflare/GoDaddy) and add:

1. **SSL Validation Records** (CNAME from outputs)
2. **Service Records** (point to ALB DNS)

**CRITICAL for Cloudflare:** Disable proxy (orange cloud OFF)

### Step 5: Deploy Services (5 minutes)

Services auto-deploy via GitHub Actions when you push to production branches.

Manual trigger:

```powershell
# Push to production branch
git checkout production
git push origin production

# GitHub Actions will:
# 1. Build Docker images
# 2. Push to ECR
# 3. Deploy to ECS Fargate (Blue/Green)
# 4. Deploy to Lambda
# 5. Deploy to EC2 Spot
```

### Step 6: Verify (5 minutes)

```powershell
# Test API
curl https://rest-api.your-domain.com/api/healthz

# Check all services
.\scripts\test-deployment.ps1
```

---

## 📊 What You Get

### Infrastructure Created

```
✅ VPC with public/private subnets across 3 AZs
✅ Application Load Balancer with SSL
✅ ECS Fargate cluster (6 critical services)
✅ EC2 Auto Scaling Group with Spot instances
✅ Lambda functions (2 background services)
✅ RDS database
✅ CloudWatch monitoring & alarms
✅ WAF for security
✅ ECR repositories for Docker images
```

### Services Deployed

| Service | Platform | Cost/Month | Deployment |
|---------|----------|------------|------------|
| rest-api | Fargate | $36 | Blue/Green |
| crm-admin | Fargate | $36 | Blue/Green |
| crm-client | Fargate | $36 | Blue/Green |
| mt5-sockets | Fargate | $36 | Blue/Green |
| mt5-manager | Fargate | $36 | Blue/Green |
| notification | Fargate | $48 | Blue/Green |
| mt5-history | EC2 Spot | $28 | Rolling |
| mail-service | Lambda | $0.50 | Instant |
| mail-cron | Lambda | $0.36 | Instant |
| **TOTAL** | | **$293** | |
| Infrastructure | | **$110** | |
| **GRAND TOTAL** | | **~$360** | |

---

## ❓ Decision Help

### Not Sure Which Path?

Use our interactive decision tree:

```powershell
cat DECISION-MATRIX.md
```

### Estimate Your Costs

```powershell
cat COST-CALCULATOR.md
```

### Key Questions

```
1. Is this for dev/qa or production?
   └─ Dev/QA → Lightsail ($80/mo)
   └─ Production → Continue...

2. How much traffic do you expect?
   └─ <10k requests/day → Lightsail ($40/mo)
   └─ 10k-100k/day → EC2 Spot ($180/mo)
   └─ >100k/day → Hybrid ($360/mo) ⭐

3. What's your budget?
   └─ <$100/mo → Lightsail only
   └─ $100-250/mo → EC2 Spot
   └─ $250-400/mo → Hybrid ⭐
   └─ >$400/mo → All Fargate (max reliability)

4. Is this mission-critical?
   └─ YES → Hybrid or All-Fargate
   └─ NO → EC2 Spot or Lightsail
```

---

## 🔄 Next Steps After Deployment

### 1. Set Up Monitoring

```powershell
# View CloudWatch dashboard
aws cloudwatch get-dashboard --dashboard-name "hybrid-clientA-production"

# Set up Slack notifications
.\scripts\configure-slack-alerts.ps1 -WebhookUrl $SLACK_WEBHOOK
```

### 2. Configure CI/CD

```powershell
# Each service has GitHub Actions workflow
# Configure secrets in GitHub:

Required Secrets:
├─ AWS_ACCOUNT_ID
├─ AWS_REGION
├─ SLACK_WEBHOOK (optional)
└─ Per-service environment variables
```

### 3. Test Deployment

```powershell
# Make a change to any service
cd ..\..\apps\rest-api

# Make a small change
echo "# Updated" >> README.md

# Commit and push
git add .
git commit -m "Test deployment"
git push origin production

# GitHub Actions will deploy automatically
# Watch in Actions tab
```

### 4. Monitor Costs

```powershell
# View current month costs
aws ce get-cost-and-usage `
  --time-period Start=2025-11-01,End=2025-11-30 `
  --granularity MONTHLY `
  --metrics BlendedCost

# Set up budget alert
aws budgets create-budget `
  --account-id $ACCOUNT_ID `
  --budget file://budget-config.json
```

---

## 🛠️ Common Tasks

### Scale Up Fargate Service

```hcl
# Edit terraform.tfvars
fargate_services = {
  rest-api = {
    min_tasks = 2  # Increase from 1
    max_tasks = 20 # Increase from 10
  }
}

# Apply
terraform apply
```

### Add New Client

```powershell
# Copy reference implementation
cp -r reference-implementations\high-traffic-client reference-implementations\clientB

# Edit terraform.tfvars
cd reference-implementations\clientB
notepad terraform.tfvars

# Deploy
terraform init
terraform apply
```

### View Logs

```powershell
# Fargate service logs
aws logs tail /aws/ecs/fargate/rest-api --follow

# Lambda logs
aws logs tail /aws/lambda/mail-microservice --follow

# EC2 service logs
aws logs tail /aws/ecs/ec2/mt5-history --follow
```

### Rollback Deployment

```powershell
# Fargate (Blue/Green) - Instant rollback
aws deploy stop-deployment --deployment-id $DEPLOYMENT_ID

# Or switch traffic back to Blue
aws elbv2 modify-listener --listener-arn $LISTENER_ARN `
  --default-actions file://blue-target-group.json

# Lambda - Switch to previous version
aws lambda update-alias `
  --function-name mail-microservice `
  --name production `
  --function-version $PREVIOUS_VERSION

# EC2 - Deploy previous task definition
aws ecs update-service `
  --cluster core-clientA `
  --service mt5-history `
  --task-definition mt5-history:$PREVIOUS_VERSION
```

---

## 🚨 Troubleshooting

### Terraform Apply Failed

```
Error: Failed to create ECS service

Solution:
├─ Check AWS permissions
├─ Verify VPC/subnet availability
├─ Check service quotas
└─ Review Terraform state
```

### DNS Not Working

```
Error: Site not reachable

Checklist:
├─ SSL validation CNAME added? (check ACM console)
├─ Service CNAME points to ALB DNS?
├─ Cloudflare proxy disabled (orange cloud OFF)?
├─ Wait 10-15 minutes for DNS propagation
└─ Test with: nslookup rest-api.your-domain.com
```

### Service Unhealthy

```
Error: ECS tasks failing health checks

Diagnosis:
├─ Check CloudWatch logs: /aws/ecs/fargate/SERVICE_NAME
├─ Verify health check path exists (/healthz or /api/healthz)
├─ Check port mapping (container port vs ALB target port)
└─ Increase health check grace period

Solution:
├─ Fix health check endpoint in app
├─ Update ALB health check configuration
└─ Redeploy
```

### High Costs

```
Symptom: Bill higher than expected

Check:
├─ Fargate task count (auto-scaling working?)
├─ NAT Gateway data transfer
├─ CloudWatch Logs retention (reduce to 7 days)
├─ Unused resources (test clusters still running?)

Solution:
├─ Set max task limits
├─ Use VPC endpoints
├─ Clean up old resources
└─ Review Cost Explorer
```

---

## 📖 Full Documentation

### Getting Started
- [`10-README.md`](./10-README.md) - Overview
- [`30-DECISION-MATRIX.md`](./30-DECISION-MATRIX.md) - Choose strategy
- [`40-COST-CALCULATOR.md`](./40-COST-CALCULATOR.md) - Estimate costs

### Deployment Strategies
- [`deployment-strategies/aws/lightsail/`](./deployment-strategies/aws/lightsail/) - Dev/QA ($40/mo)
- [`deployment-strategies/aws/ec2-spot/`](./deployment-strategies/aws/ec2-spot/) - Budget production ($180/mo)
- [`deployment-strategies/aws/fargate/`](./deployment-strategies/aws/fargate/) - Enterprise ($400/mo)
- [`deployment-strategies/aws/lambda/`](./deployment-strategies/aws/lambda/) - Background jobs ($1/mo)
- [`deployment-strategies/aws/hybrid/`](./deployment-strategies/aws/hybrid/) - Best of all ($360/mo) ⭐

### Operations
- [`MONITORING.md`](./MONITORING.md) - Observability
- [`TROUBLESHOOTING.md`](./TROUBLESHOOTING.md) - Common issues
- [`MIGRATION-GUIDE.md`](./MIGRATION-GUIDE.md) - Move between strategies

---

## ✅ Post-Deployment Checklist

```
Infrastructure:
├─ [ ] Terraform apply completed successfully
├─ [ ] All outputs saved (outputs.json)
├─ [ ] DNS records configured
├─ [ ] SSL certificate validated (ACM)
└─ [ ] All services healthy

Monitoring:
├─ [ ] CloudWatch dashboard accessible
├─ [ ] Slack notifications configured
├─ [ ] Cost budget alerts set
└─ [ ] Log retention configured

CI/CD:
├─ [ ] GitHub secrets configured
├─ [ ] Test deployment successful
├─ [ ] Rollback procedure tested
└─ [ ] Team trained on workflows

Documentation:
├─ [ ] Architecture documented
├─ [ ] Runbook created
├─ [ ] On-call procedures defined
└─ [ ] Cost optimization reviewed
```

---

## 🎓 Learning Path

### Week 1: Deploy & Stabilize
```
Day 1-2: Deploy infrastructure
Day 3-4: Configure monitoring & alerts
Day 5-7: Test deployments & rollbacks
```

### Week 2: Optimize
```
Day 1-3: Review actual usage vs provisioned
Day 4-5: Right-size resources
Day 6-7: Implement cost optimizations
```

### Week 3: Scale
```
Day 1-3: Load testing
Day 4-5: Fine-tune auto-scaling
Day 6-7: Documentation & team training
```

---

**Ready to start?** Choose your path above and let's deploy! 🚀

**Need help?** See [`TROUBLESHOOTING.md`](./TROUBLESHOOTING.md) or open an issue.

**Want to understand costs?** See [`40-COST-CALCULATOR.md`](./40-COST-CALCULATOR.md)


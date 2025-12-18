# AWS Account Setup Guide

**Complete step-by-step setup for deploying dev environment**

---

## ✅ **Prerequisites**

- [x] AWS CLI installed
- [x] Docker installed
- [x] AWS account with root access
- [ ] GitHub account
- [ ] Your domain name (for DNS)

---

## 🔐 **Part 1: AWS Credentials Setup**

### Step 1.1: Create IAM User for Terraform

**Why:** Don't use root credentials (security risk!)

**PowerShell Commands:**

```powershell
# Create IAM user (via CLI - easier!)
aws iam create-user --user-name terraform-admin

# Attach admin policy
aws iam attach-user-policy `
  --user-name terraform-admin `
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

# Create access key
$accessKey = aws iam create-access-key --user-name terraform-admin --output json | ConvertFrom-Json

# Display credentials (SAVE THESE!)
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " AWS IAM USER CREDENTIALS - SAVE THESE!" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "Access Key ID: $($accessKey.AccessKey.AccessKeyId)" -ForegroundColor Yellow
Write-Host "Secret Access Key: $($accessKey.AccessKey.SecretAccessKey)" -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
```

**Save these credentials!** You'll need them next.

---

### Step 1.2: Configure AWS CLI

```powershell
# Configure AWS CLI with new IAM user
aws configure

# When prompted, enter:
AWS Access Key ID: [paste Access Key ID from above]
AWS Secret Access Key: [paste Secret Access Key from above]
Default region name: us-east-1
Default output format: json
```

**Verify:**
```powershell
# Test credentials
aws sts get-caller-identity

# Should show:
# {
#   "UserId": "AIDAI...",
#   "Account": "123456789012",
#   "Arn": "arn:aws:iam::123456789012:user/terraform-admin"
# }
```

✅ **If you see your account details, credentials are working!**

---

## 🔑 **Part 2: GitHub Actions OIDC Setup**

### Step 2.1: Get Your AWS Account ID

```powershell
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
Write-Host "Your AWS Account ID: $ACCOUNT_ID" -ForegroundColor Green

# Save this - you'll need it!
```

---

### Step 2.2: Create OIDC Identity Provider

```powershell
# Create OIDC provider for GitHub Actions
aws iam create-open-id-connect-provider `
  --url https://token.actions.githubusercontent.com `
  --client-id-list sts.amazonaws.com `
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1

# Verify
aws iam list-open-id-connect-providers
```

**Expected output:**
```json
{
  "OpenIDConnectProviderList": [{
    "Arn": "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
  }]
}
```

---

### Step 2.3: Create IAM Role for GitHub Actions

**Create trust policy file:**

```powershell
# Create trust-policy.json
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
$GITHUB_ORG = "YOUR-GITHUB-ORG"  # REPLACE THIS!

@"
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::$ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:$GITHUB_ORG/*:*"
        }
      }
    }
  ]
}
"@ | Out-File -FilePath trust-policy.json -Encoding utf8
```

**Replace `YOUR-GITHUB-ORG` with:**
- If personal account: `yourusername`
- If organization: `yourorgname`

**Create the role:**

```powershell
# Create role
aws iam create-role `
  --role-name github-actions-role `
  --assume-role-policy-document file://./trust-policy.json

# Attach admin policy
aws iam attach-role-policy `
  --role-name github-actions-role `
  --policy-arn arn:aws:iam::aws:policy/AdministratorAccess

# Get role ARN (SAVE THIS!)
$ROLE_ARN = aws iam get-role --role-name github-actions-role --query 'Role.Arn' --output text
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " GITHUB ACTIONS ROLE ARN - SAVE THIS!" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host $ROLE_ARN -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
```

**Save this ARN!** You'll add it to GitHub secrets.

---

## 📦 **Part 3: Terraform Backend Resources**

### Step 3.1: Create S3 Bucket for State

```powershell
# Create bucket
aws s3 mb s3://tf-state-internal-hybrid --region us-east-1

# Enable versioning (backup)
aws s3api put-bucket-versioning `
  --bucket tf-state-internal-hybrid `
  --versioning-configuration Status=Enabled `
  --region us-east-1

# Enable encryption (create JSON file first - PowerShell issue with inline JSON)
$sseConfig = @'
{
  "Rules": [{
    "ApplyServerSideEncryptionByDefault": {
      "SSEAlgorithm": "AES256"
    }
  }]
}
'@
[System.IO.File]::WriteAllText("$PWD\sse.json", $sseConfig)

aws s3api put-bucket-encryption `
  --bucket tf-state-internal-hybrid `
  --server-side-encryption-configuration file://sse.json `
  --region us-east-1

# Block public access (security)
aws s3api put-public-access-block `
  --bucket tf-state-internal-hybrid `
  --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" `
  --region us-east-1

Write-Host "✅ S3 bucket created and secured" -ForegroundColor Green
```

---

### Step 3.2: Create DynamoDB Table for Locking

```powershell
# Create DynamoDB table
aws dynamodb create-table `
  --table-name tf-locks-internal-hybrid `
  --attribute-definitions AttributeName=LockID,AttributeType=S `
  --key-schema AttributeName=LockID,KeyType=HASH `
  --billing-mode PAY_PER_REQUEST `
  --region us-east-1

Write-Host "✅ DynamoDB table created" -ForegroundColor Green

# Verify
aws dynamodb describe-table --table-name tf-locks-internal-hybrid --region us-east-1 --query 'Table.TableStatus'
# Should show: "ACTIVE"
```

---

## 🔑 **Part 4: GitHub Secrets Setup**

### Step 4.1: Get Required Values

```powershell
# Get values to add to GitHub
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
$ROLE_ARN = "arn:aws:iam::${ACCOUNT_ID}:role/github-actions-role"
$REGION = "us-east-1"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " ADD THESE TO GITHUB SECRETS (all 9 service repos)" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""
Write-Host "Secret Name: AWS_ROLE_ARN" -ForegroundColor Yellow
Write-Host "Value: $ROLE_ARN" -ForegroundColor White
Write-Host ""
Write-Host "Secret Name: AWS_REGION" -ForegroundColor Yellow
Write-Host "Value: $REGION" -ForegroundColor White
Write-Host ""
Write-Host "Secret Name: SLACK_WEBHOOK_URL (optional)" -ForegroundColor Yellow
Write-Host "Value: https://hooks.slack.com/services/YOUR/WEBHOOK" -ForegroundColor White
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
```

---

### Step 4.2: Add Secrets to GitHub (For Each Service)

**For EACH service repository** (rest-api, crm-admin, crm-client, mt5-sockets-service, notification-microservice, mt5-manager-microservice, mt5-history-microservice, mail-microservice, mail-microservice-cron):

```
1. Go to: https://github.com/YOUR-ORG/rest-api/settings/secrets/actions
2. Click: "New repository secret"

Add Secret 1:
├─ Name: AWS_ROLE_ARN
└─ Value: [paste from above]

Add Secret 2:
├─ Name: AWS_REGION
└─ Value: us-east-1

Add Secret 3 (optional):
├─ Name: SLACK_WEBHOOK_URL
└─ Value: [your Slack webhook]

3. Click: "Add secret"
4. Repeat for all 9 repositories
```

---

## 🚀 **Part 5: Deploy Infrastructure**

### Step 5.1: Edit Configuration

```powershell
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\internal

# Edit terraform.tfvars
notepad terraform.tfvars
```

**Update:**
```hcl
region = "us-east-1"
domain = "yourcompany.com"  # ← CHANGE THIS!

hostnames = {
  dev = {
    rest_api     = "dev-api.yourcompany.com"  # ← CHANGE THIS!
    crm_admin    = "dev-admin.yourcompany.com"
    crm_client   = "dev-app.yourcompany.com"
    mt5_sockets  = "dev-ws.yourcompany.com"
    notification = "dev-notifications.yourcompany.com"
    mt5_manager  = "dev-mt5.yourcompany.com"
  }
  qa = {
    rest_api     = "qa-api.yourcompany.com"  # ← CHANGE THIS!
    crm_admin    = "qa-admin.yourcompany.com"
    crm_client   = "qa-app.yourcompany.com"
    mt5_sockets  = "qa-ws.yourcompany.com"
    notification = "qa-notifications.yourcompany.com"
    mt5_manager  = "qa-mt5.yourcompany.com"
  }
}
```

**Save the file!**

---

### Step 5.2: Initialize Terraform

```powershell
# Initialize Terraform
.\deploy.ps1 -Init
```

**Expected output:**
```
Initializing the backend...
Successfully configured the backend "s3"!
Initializing provider plugins...
Terraform has been successfully initialized!
```

---

### Step 5.3: Review Plan

```powershell
# See what will be created
.\deploy.ps1 -Plan
```

**Review the output** - should show ~60-70 resources to create.

---

### Step 5.4: Deploy!

```powershell
# Deploy everything (takes 15-20 minutes)
.\deploy.ps1 -Apply

# Terraform will ask for confirmation
# Type: yes
```

**Wait for completion...**

---

## 🌐 **Part 6: Configure DNS**

### Step 6.1: Get DNS Records

```powershell
# After Terraform completes successfully
terraform output dns_configuration_guide
```

**Copy the output** - it shows exactly what to add to your DNS.

---

### Step 6.2: Add to Your DNS Provider

**Go to your DNS provider** (Cloudflare, GoDaddy, etc.):

1. **Add SSL Validation CNAME** (1 record)
   - From Terraform output

2. **Add Dev Service CNAMEs** (6 records)
   - dev-api, dev-admin, dev-app, dev-ws, dev-notifications, dev-mt5

3. **Add QA Service CNAMEs** (6 records)
   - qa-api, qa-admin, qa-app, qa-ws, qa-notifications, qa-mt5

**⚠️ If using Cloudflare: Disable proxy (grey cloud)!**

---

### Step 6.3: Wait for SSL Validation

```powershell
# Get certificate ARN
$CERT_ARN = terraform output -raw acm_certificate_arn

# Check status
aws acm describe-certificate --certificate-arn $CERT_ARN --region us-east-1 --query 'Certificate.Status' --output text

# Wait for: "ISSUED"
# Usually takes 5-30 minutes
```

---

## 📦 **Part 7: Deploy First Service**

### Step 7.1: Deploy rest-api to Dev

```powershell
cd C:\10-Projects\gateso\rest-api

# Make sure you're on dev branch
git checkout dev

# Or create it
git checkout -b dev

# Push to trigger deployment
git add .
git commit -m "chore: initial dev deployment"
git push origin dev
```

**GitHub Actions will automatically:**
1. Build Docker image
2. Push to ECR
3. Deploy to ECS Fargate
4. Notify Slack (if configured)

**Time:** 8-12 minutes

---

### Step 7.2: Monitor Deployment

**Watch GitHub Actions:**
```
1. Go to: https://github.com/YOUR-ORG/rest-api/actions
2. Click on latest workflow run
3. Watch progress
```

**Check AWS (while waiting):**
```powershell
# Watch ECS service
aws ecs describe-services `
  --cluster internal-fargate `
  --services internal-fargate-dev-rest-api `
  --region us-east-1 `
  --query 'services[0].{Status:status,Running:runningCount,Desired:desiredCount}'

# Expected:
# Status: ACTIVE
# Running: 1
# Desired: 1
```

---

### Step 7.3: Test Endpoint

```powershell
# Wait for DNS propagation (5-10 min after adding records)
# Then test:
curl https://dev-api.yourcompany.com/api/healthz

# Expected: 200 OK with health status
```

✅ **If you see 200 OK, deployment successful!**

---

## 📋 **Complete Setup Checklist**

### AWS Setup (30 minutes)

- [ ] IAM user created (terraform-admin)
- [ ] AWS CLI configured
- [ ] OIDC provider created
- [ ] IAM role created (github-actions-role)
- [ ] Role ARN saved
- [ ] S3 bucket created (tf-state-internal-hybrid)
- [ ] DynamoDB table created (tf-locks-internal-hybrid)

### Terraform Setup (20 minutes)

- [ ] Edited `terraform.tfvars` (domain, hostnames)
- [ ] Ran `.\deploy.ps1 -Init`
- [ ] Ran `.\deploy.ps1 -Plan` (reviewed)
- [ ] Ran `.\deploy.ps1 -Apply` (deployed)
- [ ] Infrastructure created successfully

### DNS Setup (20-40 minutes)

- [ ] Added SSL validation CNAME (1 record)
- [ ] Added dev service CNAMEs (6 records)
- [ ] Added qa service CNAMEs (6 records)
- [ ] Disabled Cloudflare proxy (if using)
- [ ] SSL certificate status = "ISSUED"
- [ ] DNS resolves to ALB

### GitHub Setup (10 minutes)

- [ ] Added AWS_ROLE_ARN to all 9 repos
- [ ] Added AWS_REGION to all 9 repos
- [ ] Added SLACK_WEBHOOK_URL (optional)
- [ ] Verified secrets are set

### First Deployment (15 minutes)

- [ ] Pushed to dev branch
- [ ] GitHub Actions workflow completed
- [ ] Docker image in ECR
- [ ] Service running in ECS
- [ ] Endpoint responding (curl test)

**Total Time:** ~90-120 minutes for complete setup

---

## 💰 **Expected Costs**

### Monthly Costs (Internal Dev+QA)

```
AWS Infrastructure:
├─ ECS Fargate (12 tasks):     $80/month
├─ EC2 Spot (1-2 instances):   $15/month
├─ Lambda (4 functions):       $1/month
├─ ALB:                        $20/month
├─ NAT Gateway:                $32/month
├─ ECR:                        $5/month
├─ CloudWatch Logs:            $5/month
   ────────────────────────────────────
   Total: ~$158/month
   
   Optimized: ~$120/month

GitHub Actions:
├─ Docker builds: $0-2/month (likely FREE)
└─ Under 2,000 free minutes

TOTAL: ~$120/month
Shared by all clients: $40/client (if 3 clients)
```

---

## 🆘 **Troubleshooting**

### Issue: "AccessDenied" when running Terraform

**Solution:**
```powershell
# Check credentials
aws sts get-caller-identity

# Verify IAM user has admin policy
aws iam list-attached-user-policies --user-name terraform-admin
```

---

### Issue: "InvalidClientTokenId"

**Solution:**
```powershell
# Credentials might be wrong
aws configure

# Re-enter access key and secret
```

---

### Issue: S3 bucket already exists

**Solution:**
```powershell
# Use different bucket name
# Edit: tenants/internal/backend.hcl
# Change: bucket = "tf-state-internal-hybrid-v2"
```

---

### Issue: GitHub Actions can't assume role

**Solution:**
```powershell
# Check OIDC provider exists
aws iam list-open-id-connect-providers

# Check role trust policy
aws iam get-role --role-name github-actions-role --query 'Role.AssumeRolePolicyDocument'

# Verify GitHub org name matches in trust policy
```

---

## 🎯 **Quick Start Script (All-in-One)**

Save as `aws-setup.ps1`:

```powershell
# Complete AWS Setup for Dev Environment
param(
    [Parameter(Mandatory=$true)]
    [string]$GitHubOrg  # Your GitHub organization/username
)

$ErrorActionPreference = "Stop"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " AWS Account Setup for Hybrid Deployment" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan

# Get account ID
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
Write-Host "✅ AWS Account ID: $ACCOUNT_ID" -ForegroundColor Green

# Create S3 bucket
Write-Host "`nCreating S3 bucket..." -ForegroundColor Yellow
aws s3 mb s3://tf-state-internal-hybrid --region us-east-1
aws s3api put-bucket-versioning --bucket tf-state-internal-hybrid --versioning-configuration Status=Enabled --region us-east-1
Write-Host "✅ S3 bucket created" -ForegroundColor Green

# Create DynamoDB table
Write-Host "`nCreating DynamoDB table..." -ForegroundColor Yellow
aws dynamodb create-table --table-name tf-locks-internal-hybrid --attribute-definitions AttributeName=LockID,AttributeType=S --key-schema AttributeName=LockID,KeyType=HASH --billing-mode PAY_PER_REQUEST --region us-east-1 | Out-Null
Write-Host "✅ DynamoDB table created" -ForegroundColor Green

# Create OIDC provider
Write-Host "`nCreating OIDC provider for GitHub..." -ForegroundColor Yellow
try {
    aws iam create-open-id-connect-provider --url https://token.actions.githubusercontent.com --client-id-list sts.amazonaws.com --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 | Out-Null
    Write-Host "✅ OIDC provider created" -ForegroundColor Green
} catch {
    Write-Host "⚠️  OIDC provider might already exist" -ForegroundColor Yellow
}

# Create trust policy
@"
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::$ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {"token.actions.githubusercontent.com:aud": "sts.amazonaws.com"},
      "StringLike": {"token.actions.githubusercontent.com:sub": "repo:$GitHubOrg/*:*"}
    }
  }]
}
"@ | Out-File trust-policy.json -Encoding utf8

# Create role
Write-Host "`nCreating IAM role for GitHub Actions..." -ForegroundColor Yellow
aws iam create-role --role-name github-actions-role --assume-role-policy-document file://trust-policy.json | Out-Null
aws iam attach-role-policy --role-name github-actions-role --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
$ROLE_ARN = aws iam get-role --role-name github-actions-role --query 'Role.Arn' --output text
Write-Host "✅ IAM role created" -ForegroundColor Green

# Summary
Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " SETUP COMPLETE! Save these values:" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""
Write-Host "AWS Account ID: $ACCOUNT_ID" -ForegroundColor White
Write-Host "GitHub Role ARN: $ROLE_ARN" -ForegroundColor Yellow
Write-Host "AWS Region: us-east-1" -ForegroundColor White
Write-Host ""
Write-Host "Add to GitHub Secrets (all 9 repos):" -ForegroundColor Yellow
Write-Host "  AWS_ROLE_ARN = $ROLE_ARN" -ForegroundColor White
Write-Host "  AWS_REGION = us-east-1" -ForegroundColor White
Write-Host ""
Write-Host "Next: Deploy infrastructure with Terraform!" -ForegroundColor Green
Write-Host "  cd infra-terraform\tenants\internal" -ForegroundColor White
Write-Host "  .\deploy.ps1 -Apply" -ForegroundColor White
```

**Usage:**
```powershell
.\aws-setup.ps1 -GitHubOrg "yourcompany"
```

---

## 📖 **Next Steps After AWS Setup**

```powershell
# 1. Navigate to internal tenant
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\internal

# 2. Edit config
notepad terraform.tfvars

# 3. Deploy infrastructure
.\deploy.ps1 -Init
.\deploy.ps1 -Apply

# 4. Configure DNS (follow Terraform output)

# 5. Deploy services
cd C:\10-Projects\gateso\rest-api
git push origin dev
```

---

**Summary:** Complete AWS setup in ~30 minutes!  
**Cost:** ~$120/month (shared dev+qa)  
**Next:** Deploy infrastructure with Terraform!



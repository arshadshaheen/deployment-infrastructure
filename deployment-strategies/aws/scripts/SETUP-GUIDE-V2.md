# AWS Setup Guide v2 - Safe & Practical Approach

**Date:** November 3, 2025  
**Approach:** Separate IAM management from Terraform backend setup

---

## 🎯 **Philosophy: Don't Delete What You're Using!**

### **The Problem with v1:**
```
❌ Script creates IAM user
❌ You configure AWS CLI with that user
❌ Script tries to delete that user
❌ Script deletes itself! (self-destruction)
```

### **The v2 Solution:**
```
✅ IAM user: Create manually ONCE (via AWS Console)
✅ OIDC provider: Create manually ONCE (shared resource)
✅ IAM role: Create manually ONCE (for GitHub Actions)
✅ Terraform backend: Script manages (S3 + DynamoDB)

Result: Safe, repeatable, no self-destruction!
```

---

## 📋 **One-Time Manual Setup (Do Once)**

### **Step 1: Create IAM User (AWS Console)**

```
1. Go to: AWS Console → IAM → Users → Create user

User details:
├─ Username: <org>-terraform-admin
├─ Access type: Programmatic access
└─ Click: Next

Permissions:
├─ Attach existing policies directly
├─ Select: AdministratorAccess
└─ Click: Create user

Credentials (SAVE THESE!):
├─ Access Key ID: AKIAIOSFODNN7EXAMPLE
└─ Secret Access Key: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
```

**Configure AWS CLI:**
```powershell
aws configure

# Enter:
AWS Access Key ID: [your access key]
AWS Secret Access Key: [your secret key]
Default region name: us-east-1
Default output format: json
```

**✅ This user is permanent. Never deleted by scripts.**

---

### **Step 2: Create OIDC Provider (AWS Console)**

```
1. Go to: IAM → Identity providers → Add provider

Provider details:
├─ Provider type: OpenID Connect
├─ Provider URL: https://token.actions.githubusercontent.com
├─ Audience: sts.amazonaws.com
└─ Click: Add provider
```

**✅ This provider is shared. Never deleted by scripts.**

---

### **Step 3: Create IAM Role for GitHub Actions (AWS Console)**

```
1. Go to: IAM → Roles → Create role

Trusted entity:
├─ Trusted entity type: Web identity
├─ Identity provider: token.actions.githubusercontent.com
├─ Audience: sts.amazonaws.com
└─ Click: Next

Permissions:
├─ Attach: AdministratorAccess
└─ Click: Next

Role details:
├─ Role name: <org>-github-actions
└─ Click: Create role
```

**Update Trust Policy:**
```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {"token.actions.githubusercontent.com:aud": "sts.amazonaws.com"},
      "StringLike": {"token.actions.githubusercontent.com:sub": "repo:<YOUR_ORG>/*:*"}
    }
  }]
}
```

**Get Role ARN (for GitHub secrets):**
```
arn:aws:iam::<ACCOUNT_ID>:role/<org>-github-actions
```

**✅ This role is permanent. Never deleted by scripts.**

---

## 🚀 **Repeatable Script Usage (Any Time)**

### **Deploy Terraform Backend**

```powershell
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\scripts

.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp
```

**Creates:**
- ✅ `acmecorp-tf-state` (S3 bucket)
- ✅ `acmecorp-tf-locks` (DynamoDB table)

**Does NOT touch:**
- ✅ IAM users (safe!)
- ✅ IAM roles (safe!)
- ✅ OIDC providers (safe!)

---

### **Destroy Terraform Backend**

```powershell
.\aws-setup-v2.ps1 -Action destroy -OrgPrefix acmecorp
```

**Deletes:**
- ❌ `acmecorp-tf-state` (S3 bucket + all state files)
- ❌ `acmecorp-tf-locks` (DynamoDB table)

**Preserves:**
- ✅ IAM users (safe!)
- ✅ IAM roles (safe!)
- ✅ OIDC providers (safe!)

---

## 📖 **Usage Examples**

### **Example 1: First Time Setup**

```powershell
# Step 1: Create IAM user manually (AWS Console)
# Step 2: Configure AWS CLI
aws configure

# Step 3: Deploy backend with your org prefix
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp

# Output:
# S3 Bucket: acmecorp-tf-state
# DynamoDB Table: acmecorp-tf-locks
```

---

### **Example 2: Multiple Environments**

```powershell
# Development backend
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp-dev

# Staging backend
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp-staging

# Production backend
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp-prod
```

**Result:**
```
acmecorp-dev-tf-state     (dev environment)
acmecorp-staging-tf-state (staging environment)
acmecorp-prod-tf-state    (production environment)
```

---

### **Example 3: Per-Client Backends**

```powershell
# Internal (dev+qa)
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp-internal

# Client A
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp-clienta

# Client B
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp-clientb
```

---

## 🎯 **Resource Naming Convention**

### **With Organization Prefix**

```
Organization: acmecorp

Resources created:
├─ S3 Bucket:       acmecorp-tf-state
├─ DynamoDB Table:  acmecorp-tf-locks
├─ IAM User:        acmecorp-terraform-admin (manual)
└─ IAM Role:        acmecorp-github-actions (manual)

Benefits:
✅ No naming conflicts
✅ Easy to identify ownership
✅ Consistent across AWS account
✅ Supports multiple environments/clients
```

---

## 🔐 **Security Benefits**

### **Manual IAM Creation:**

```
✅ Better security posture
├─ IAM users reviewed by security team
├─ MFA can be enabled
├─ Access keys rotated manually
└─ Audit trail clear

✅ No self-destruction risk
├─ Script can't delete what runs it
├─ IAM resources persist independently
└─ Safe to run destroy anytime

✅ Shared OIDC provider
├─ One provider for all projects
├─ No conflicts between teams
└─ Centrally managed
```

---

## 📊 **Cost Comparison**

### **v1 (Old Script):**
```
IAM User:          FREE (but risky to auto-manage)
OIDC Provider:     FREE (but risky to auto-delete)
IAM Role:          FREE (but risky to auto-manage)
S3 Bucket:         $0.02/month
DynamoDB Table:    FREE

Risk: High (self-destruction possible)
```

### **v2 (New Script):**
```
IAM User:          FREE (manually managed)
OIDC Provider:     FREE (manually managed)
IAM Role:          FREE (manually managed)
S3 Bucket:         $0.02/month (script managed)
DynamoDB Table:    FREE (script managed)

Risk: Low (no self-destruction)
```

**Same cost, much safer!**

---

## ⚡ **Quick Reference**

### **Deploy Backend:**
```powershell
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix yourcompany
```

### **Destroy Backend:**
```powershell
.\aws-setup-v2.ps1 -Action destroy -OrgPrefix yourcompany
```

### **Parameters:**
| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `-Action` | ✅ Yes | - | `deploy` or `destroy` |
| `-OrgPrefix` | ✅ Yes | - | Your organization name |
| `-Region` | No | `us-east-1` | AWS region |

---

## 📋 **Backend Configuration**

After running the script, update your `backend.hcl`:

```hcl
# backend.hcl
bucket         = "acmecorp-tf-state"
key            = "terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "acmecorp-tf-locks"
encrypt        = true
```

Then initialize Terraform:

```powershell
terraform init -backend-config=backend.hcl
```

---

## 🆘 **Troubleshooting**

### **Issue: "Organization prefix is required"**

**Solution:**
```powershell
# Must provide -OrgPrefix
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix yourcompany
```

---

### **Issue: "Bucket already exists"**

**Solution:**
```powershell
# Bucket names are globally unique
# Use a more specific prefix
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix yourcompany-unique123
```

---

### **Issue: "AccessDenied"**

**Solution:**
```powershell
# Check current user
aws sts get-caller-identity

# Verify user has AdministratorAccess
aws iam list-attached-user-policies --user-name yourcompany-terraform-admin
```

---

## ✅ **Advantages of v2**

### **Safety:**
```
✅ No self-destruction
✅ Can't delete active IAM user
✅ Can't break GitHub Actions
✅ Can't delete shared OIDC provider
```

### **Simplicity:**
```
✅ Script only manages what it should
✅ Clear separation of concerns
✅ Easy to understand
✅ Idempotent (safe to re-run)
```

### **Flexibility:**
```
✅ Multiple environments
✅ Multiple clients
✅ Per-project backends
✅ Organization-wide naming
```

### **Maintainability:**
```
✅ IAM managed separately
✅ Backend scripted
✅ Less complexity
✅ Easier to debug
```

---

## 🎓 **Best Practices**

### **1. One IAM User Per Organization**
```
✅ acmecorp-terraform-admin (all projects)
❌ project1-terraform-admin
❌ project2-terraform-admin
```

### **2. One OIDC Provider Per Account**
```
✅ Shared across all GitHub repos
❌ Multiple OIDC providers
```

### **3. One IAM Role for GitHub**
```
✅ acmecorp-github-actions (all repos)
❌ Per-repo roles (unnecessarily complex)
```

### **4. Separate Backends Per Environment**
```
✅ acmecorp-dev-tf-state
✅ acmecorp-staging-tf-state
✅ acmecorp-prod-tf-state
```

---

## 📖 **Migration from v1 to v2**

If you already used v1:

```powershell
# 1. Your IAM resources already exist (good!)
# 2. Just use v2 for NEW backends
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp

# 3. Update backend.hcl to new names
# 4. Re-initialize Terraform
terraform init -backend-config=backend.hcl -migrate-state

# 5. Old v1 resources can stay (they won't interfere)
```

---

## 🎉 **Summary**

### **v2 Approach:**
```
Manual (One-Time):
├─ IAM user
├─ OIDC provider
└─ IAM role

Scripted (Repeatable):
├─ S3 bucket
└─ DynamoDB table

Benefits:
├─ Safe (no self-destruction)
├─ Simple (less complexity)
├─ Flexible (org-wide naming)
└─ Maintainable (clear ownership)
```

### **Commands:**
```powershell
# Deploy
.\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp

# Destroy
.\aws-setup-v2.ps1 -Action destroy -OrgPrefix acmecorp
```

**That's it! Simple, safe, and practical.** ✅


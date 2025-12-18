# AWS Setup Scripts

Automated scripts for AWS infrastructure deployment and teardown.

---

## 📋 **Quick Start**

### **Deploy Everything (Steps 1-5)**

```powershell
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\scripts

.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "yourcompany" `
  -Domain "yourcompany.com"
```

**Time:** ~5 minutes  
**Creates:**
- ✅ IAM User (terraform-admin)
- ✅ OIDC Provider (GitHub Actions)
- ✅ IAM Role (github-actions-role)
- ✅ S3 Bucket (terraform state)
- ✅ DynamoDB Table (state locking)

---

### **Destroy Everything**

```powershell
.\aws-setup.ps1 -Action destroy
```

**Warning:** This deletes ALL resources including Terraform state!

---

## 🎯 **What the Script Does**

### **Deploy Action**

```
Step 1/5: Create IAM User for Terraform
├─ Creates user: terraform-admin
├─ Attaches AdministratorAccess policy
├─ Generates access key
└─ Displays credentials (SAVE THESE!)

Step 2/5: Create OIDC Provider for GitHub Actions
├─ Creates identity provider
├─ URL: token.actions.githubusercontent.com
└─ Audience: sts.amazonaws.com

Step 3/5: Create IAM Role for GitHub Actions
├─ Creates role: github-actions-role
├─ Trust policy: Your GitHub org repos
├─ Attaches AdministratorAccess
└─ Displays Role ARN (for GitHub secrets)

Step 4/5: Create S3 Bucket for Terraform State
├─ Creates bucket: tf-state-internal-hybrid
├─ Enables versioning (backup)
├─ Enables encryption (AES256)
└─ Blocks public access

Step 5/5: Create DynamoDB Table for State Locking
├─ Creates table: tf-locks-internal-hybrid
├─ Key: LockID (String)
└─ Billing: PAY_PER_REQUEST

Result:
├─ Displays GitHub secrets to add
└─ Shows next steps for Terraform
```

---

### **Destroy Action**

```
Reverse Order Deletion:
├─ DynamoDB table
├─ S3 bucket (all versions)
├─ IAM role
├─ OIDC provider
└─ IAM user (access keys + policies)

Safety Features:
├─ Requires typing "DELETE" to confirm
├─ Extra confirmation for S3 bucket
└─ Shows what will be deleted
```

---

## 📖 **Usage Examples**

### **Example 1: First Time Setup**

```powershell
# Deploy with your organization details
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany.com"

# Script will:
# 1. Create all resources
# 2. Display credentials to save
# 3. Show GitHub secrets to add
# 4. Show next steps
```

---

### **Example 2: Custom Resource Names**

```powershell
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany.com" `
  -Region "us-west-2" `
  -BucketName "my-tf-state-bucket" `
  -DynamoTableName "my-tf-locks" `
  -IAMUserName "my-terraform-user" `
  -IAMRoleName "my-github-role"
```

---

### **Example 3: Re-run (Idempotent)**

```powershell
# Script checks if resources exist
# Skips creation if already exists
# Safe to run multiple times
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany.com"

# Output:
# ⚠️  IAM user 'terraform-admin' already exists. Skipping creation.
# ⚠️  OIDC provider already exists. Skipping creation.
# ⚠️  IAM role 'github-actions-role' already exists. Skipping creation.
# ⚠️  S3 bucket 'tf-state-internal-hybrid' already exists. Verifying...
# ✅ Versioning: Enabled
# ✅ Encryption: Enabled
# ...
```

---

### **Example 4: Destroy for Testing**

```powershell
# Test deployment
.\aws-setup.ps1 -Action deploy -GitHubOrg "test" -Domain "test.com"

# Verify resources in AWS Console

# Clean up
.\aws-setup.ps1 -Action destroy

# Confirmation required:
# Type 'DELETE' to confirm destruction: DELETE
# Are you sure you want to delete bucket 'tf-state-internal-hybrid'? (yes/no): yes
```

---

## 🔐 **Security Features**

### **IAM Best Practices**
```
✅ Separate IAM user for Terraform (not root)
✅ OIDC for GitHub (no long-lived credentials)
✅ Principle of least privilege (can restrict later)
✅ Encrypted state storage (AES256)
✅ State locking (prevents concurrent changes)
✅ Versioned state (rollback capability)
✅ Private S3 bucket (public access blocked)
```

---

## 📊 **Resource Costs**

### **Created Resources**

```
IAM User:              FREE
IAM Role:              FREE
OIDC Provider:         FREE
S3 Bucket:             ~$0.02/month (empty)
DynamoDB Table:        FREE (first 25 GB)
─────────────────────────────────────────
Total Setup Cost:      ~$0.02/month

After Terraform Deploy:
Infrastructure:        ~$120/month (dev+qa)
```

---

## ⚡ **Parameters**

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `-Action` | ✅ Yes | - | `deploy` or `destroy` |
| `-GitHubOrg` | For deploy | - | Your GitHub org/username |
| `-Domain` | For deploy | - | Your domain name |
| `-Region` | No | `us-east-1` | AWS region |
| `-BucketName` | No | `tf-state-internal-hybrid` | S3 bucket name |
| `-DynamoTableName` | No | `tf-locks-internal-hybrid` | DynamoDB table name |
| `-IAMUserName` | No | `terraform-admin` | IAM user name |
| `-IAMRoleName` | No | `github-actions-role` | IAM role name |

---

## ✅ **What You Get**

### **After Running Deploy**

```
1. IAM User Credentials
   ├─ Access Key ID
   └─ Secret Access Key
   
   Save these and run:
   aws configure

2. GitHub Secrets
   ├─ AWS_ROLE_ARN
   └─ AWS_REGION
   
   Add to all 9 service repositories

3. Ready for Terraform
   ├─ S3 backend configured
   ├─ State locking enabled
   └─ All prerequisites met
```

---

## 🔄 **After Script Runs**

### **Next Steps**

```powershell
# 1. Configure Terraform
cd ..\infra-terraform\tenants\internal
notepad terraform.tfvars

# Update:
domain = "yourcompany.com"  # Your actual domain
hostnames = {
  dev = {
    rest_api = "dev-api.yourcompany.com"
    # ... etc
  }
}

# 2. Initialize Terraform
.\deploy.ps1 -Init

# 3. Deploy infrastructure
.\deploy.ps1 -Apply

# This creates ~65 AWS resources (~15-20 minutes)
```

---

## 🆘 **Troubleshooting**

### **Issue: "Failed to get AWS Account ID"**

**Solution:**
```powershell
# Configure AWS CLI first
aws configure

# Enter your AWS credentials
# (Can use root credentials temporarily, script creates IAM user)
```

---

### **Issue: "Access Denied" errors**

**Solution:**
```powershell
# Current credentials don't have permissions
# Use AWS account with admin access

# Check current identity
aws sts get-caller-identity
```

---

### **Issue: "Bucket already exists" (different account)**

**Solution:**
```powershell
# S3 bucket names are globally unique
# Use custom bucket name
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany.com" `
  -BucketName "mycompany-tf-state-unique-12345"
```

---

### **Issue: Script fails midway**

**Solution:**
```powershell
# Script is idempotent - safe to re-run
# It will skip resources that already exist
.\aws-setup.ps1 -Action deploy -GitHubOrg "mycompany" -Domain "mycompany.com"

# If you need to start fresh:
.\aws-setup.ps1 -Action destroy
.\aws-setup.ps1 -Action deploy -GitHubOrg "mycompany" -Domain "mycompany.com"
```

---

### **Issue: Want to delete only some resources**

**Solution:**
```powershell
# Manually delete specific resources
aws iam delete-user --user-name terraform-admin
aws s3 rb s3://tf-state-internal-hybrid --force
# etc.

# Or use AWS Console
```

---

## 🧪 **Testing the Script**

### **Test Deploy + Destroy Cycle**

```powershell
# Test deployment
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "test-org" `
  -Domain "test.com" `
  -BucketName "test-bucket-$(Get-Random)" `
  -DynamoTableName "test-table" `
  -IAMUserName "test-user" `
  -IAMRoleName "test-role"

# Verify in AWS Console
# Then destroy
.\aws-setup.ps1 `
  -Action destroy `
  -BucketName "test-bucket-12345" `
  -DynamoTableName "test-table" `
  -IAMUserName "test-user" `
  -IAMRoleName "test-role"
```

---

## 📝 **Script Features**

### **Smart Detection**
- ✅ Checks if resources exist before creating
- ✅ Skips existing resources
- ✅ Verifies configuration of existing resources
- ✅ Updates missing configuration (e.g., encryption)

### **Safety Measures**
- ✅ Requires explicit confirmation for destruction
- ✅ Extra confirmation for S3 bucket deletion
- ✅ Shows exactly what will be deleted
- ✅ Deletes in safe order (reverse of creation)

### **Error Handling**
- ✅ Validates AWS CLI is configured
- ✅ Validates required parameters
- ✅ Provides helpful error messages
- ✅ Safe to interrupt and re-run

### **User Experience**
- ✅ Color-coded output (success/warning/error)
- ✅ Progress indicators
- ✅ Clear section headers
- ✅ Pause for saving credentials
- ✅ Summary at the end

---

## 📖 **Related Documentation**

- **Complete Setup Guide:** `../AWS-ACCOUNT-SETUP.md`
- **Terraform Deployment:** `../infra-terraform/tenants/internal/README.md`
- **DNS Configuration:** `../DNS-CONFIGURATION-GUIDE.md`
- **Main Architecture:** `../10-START-HERE.md`

---

## 💡 **Pro Tips**

### **Tip 1: Save Script Output**

```powershell
# Save output to file for reference
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany.com" | Tee-Object -FilePath setup-log.txt
```

---

### **Tip 2: Use Different Regions for Different Tenants**

```powershell
# Internal (dev/qa) in us-east-1
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany-dev.com" `
  -Region "us-east-1" `
  -BucketName "tf-state-internal"

# Client A in eu-west-1
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "clienta.com" `
  -Region "eu-west-1" `
  -BucketName "tf-state-clienta"
```

---

### **Tip 3: Create Multiple IAM Roles for Different Environments**

```powershell
# Dev role (restricted permissions)
.\aws-setup.ps1 `
  -Action deploy `
  -GitHubOrg "mycompany" `
  -Domain "mycompany.com" `
  -IAMRoleName "github-actions-dev"

# Production role (requires approval)
# Manually configure with more restrictions
```

---

### **Tip 4: Backup State Before Destroy**

```powershell
# Download all state files
aws s3 sync s3://tf-state-internal-hybrid ./backup/

# Then destroy
.\aws-setup.ps1 -Action destroy

# Restore if needed
aws s3 sync ./backup/ s3://tf-state-internal-hybrid
```

---

## 🎓 **Understanding the Script**

### **Why Create IAM User?**
- Root account should never be used for automation
- IAM user has auditable actions
- Can be rotated/revoked if compromised
- Best practice for Terraform

### **Why OIDC Instead of Access Keys?**
- No long-lived credentials in GitHub
- Tokens expire after use
- More secure
- AWS recommended approach

### **Why S3 + DynamoDB for Terraform?**
- S3: Stores state files (versioned, encrypted)
- DynamoDB: Prevents concurrent modifications
- Industry standard
- Free tier eligible

---

## 🚀 **Summary**

```
ONE COMMAND DEPLOYMENT:
.\aws-setup.ps1 -Action deploy -GitHubOrg "yourcompany" -Domain "yourcompany.com"

CREATES:
├─ IAM user (terraform-admin)
├─ OIDC provider (GitHub Actions)
├─ IAM role (github-actions-role)
├─ S3 bucket (terraform state)
└─ DynamoDB table (state locking)

TIME: ~5 minutes
COST: ~$0.02/month (setup only)

NEXT: Deploy infrastructure with Terraform (~15-20 min, ~$120/month)
```

---

**Questions?** Check `../AWS-ACCOUNT-SETUP.md` for detailed explanations!

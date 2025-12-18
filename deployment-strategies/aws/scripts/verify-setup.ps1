# Verify AWS Setup Script
# Checks if all resources from aws-setup.ps1 were created correctly

param(
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",

    [Parameter(Mandatory=$false)]
    [string]$BucketName = "tf-state-internal-hybrid",

    [Parameter(Mandatory=$false)]
    [string]$DynamoTableName = "tf-locks-internal-hybrid",

    [Parameter(Mandatory=$false)]
    [string]$IAMUserName = "terraform-admin",

    [Parameter(Mandatory=$false)]
    [string]$IAMRoleName = "github-actions-role"
)

$ErrorActionPreference = "Continue"

function Write-CheckResult($name, $status, $details = "") {
    if ($status) {
        Write-Host "✅ $name" -ForegroundColor Green
        if ($details) { Write-Host "   $details" -ForegroundColor Gray }
    } else {
        Write-Host "❌ $name" -ForegroundColor Red
        if ($details) { Write-Host "   $details" -ForegroundColor Gray }
    }
}

Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " AWS Setup Verification" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Get Account ID
try {
    $accountId = aws sts get-caller-identity --query Account --output text
    Write-Host "AWS Account ID: $accountId" -ForegroundColor White
    Write-Host "Region: $Region" -ForegroundColor White
    Write-Host ""
} catch {
    Write-Host "❌ Cannot get AWS Account ID - AWS CLI not configured?" -ForegroundColor Red
    exit 1
}

$allGood = $true

# Check IAM User
Write-Host "Checking IAM User..." -ForegroundColor Yellow
try {
    $user = aws iam get-user --user-name $IAMUserName 2>$null
    if ($user) {
        $policies = aws iam list-attached-user-policies --user-name $IAMUserName --query 'AttachedPolicies[].PolicyName' --output text
        $keys = aws iam list-access-keys --user-name $IAMUserName --query 'AccessKeyMetadata[].AccessKeyId' --output text
        Write-CheckResult "IAM User exists" $true "$IAMUserName"
        Write-CheckResult "Policies attached" ($policies -like "*Administrator*") $policies
        Write-CheckResult "Access keys created" ($keys -ne "") ($keys -split '\s+')[0]
    } else {
        Write-CheckResult "IAM User exists" $false "$IAMUserName not found"
        $allGood = $false
    }
} catch {
    Write-CheckResult "IAM User exists" $false "Error checking user"
    $allGood = $false
}
Write-Host ""

# Check OIDC Provider
Write-Host "Checking OIDC Provider..." -ForegroundColor Yellow
try {
    $providers = aws iam list-open-id-connect-providers --query "OpenIDConnectProviderList[?contains(Arn, 'token.actions.githubusercontent.com')].Arn" --output text
    if ($providers) {
        Write-CheckResult "OIDC Provider exists" $true "token.actions.githubusercontent.com"
    } else {
        Write-CheckResult "OIDC Provider exists" $false "Not found"
        $allGood = $false
    }
} catch {
    Write-CheckResult "OIDC Provider exists" $false "Error checking provider"
    $allGood = $false
}
Write-Host ""

# Check IAM Role
Write-Host "Checking IAM Role..." -ForegroundColor Yellow
try {
    $role = aws iam get-role --role-name $IAMRoleName 2>$null
    if ($role) {
        $roleArn = aws iam get-role --role-name $IAMRoleName --query 'Role.Arn' --output text
        $policies = aws iam list-attached-role-policies --role-name $IAMRoleName --query 'AttachedPolicies[].PolicyName' --output text
        Write-CheckResult "IAM Role exists" $true "$IAMRoleName"
        Write-CheckResult "Policies attached" ($policies -like "*Administrator*") $policies
        Write-Host "   Role ARN: $roleArn" -ForegroundColor Gray
    } else {
        Write-CheckResult "IAM Role exists" $false "$IAMRoleName not found"
        $allGood = $false
    }
} catch {
    Write-CheckResult "IAM Role exists" $false "Error checking role"
    $allGood = $false
}
Write-Host ""

# Check S3 Bucket
Write-Host "Checking S3 Bucket..." -ForegroundColor Yellow
try {
    $bucketExists = aws s3api head-bucket --bucket $BucketName --region $Region 2>$null
    if ($?) {
        Write-CheckResult "S3 Bucket exists" $true "$BucketName"
        
        # Check versioning
        $versioning = aws s3api get-bucket-versioning --bucket $BucketName --region $Region --query 'Status' --output text
        Write-CheckResult "Versioning enabled" ($versioning -eq "Enabled") $versioning
        
        # Check encryption
        try {
            $encryption = aws s3api get-bucket-encryption --bucket $BucketName --region $Region --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' --output text 2>$null
            Write-CheckResult "Encryption enabled" ($encryption -eq "AES256") $encryption
        } catch {
            Write-CheckResult "Encryption enabled" $false "Not configured"
            $allGood = $false
        }
        
        # Check public access block
        $publicBlock = aws s3api get-public-access-block --bucket $BucketName --region $Region --query 'PublicAccessBlockConfiguration.BlockPublicAcls' --output text
        Write-CheckResult "Public access blocked" ($publicBlock -eq "True") $publicBlock
    } else {
        Write-CheckResult "S3 Bucket exists" $false "$BucketName not found"
        $allGood = $false
    }
} catch {
    Write-CheckResult "S3 Bucket exists" $false "Error checking bucket"
    $allGood = $false
}
Write-Host ""

# Check DynamoDB Table
Write-Host "Checking DynamoDB Table..." -ForegroundColor Yellow
try {
    $table = aws dynamodb describe-table --table-name $DynamoTableName --region $Region 2>$null
    if ($?) {
        $status = aws dynamodb describe-table --table-name $DynamoTableName --region $Region --query 'Table.TableStatus' --output text
        $billingMode = aws dynamodb describe-table --table-name $DynamoTableName --region $Region --query 'Table.BillingModeSummary.BillingMode' --output text
        Write-CheckResult "DynamoDB Table exists" $true "$DynamoTableName"
        Write-CheckResult "Table status" ($status -eq "ACTIVE") $status
        Write-CheckResult "Billing mode" ($billingMode -eq "PAY_PER_REQUEST") $billingMode
    } else {
        Write-CheckResult "DynamoDB Table exists" $false "$DynamoTableName not found"
        $allGood = $false
    }
} catch {
    Write-CheckResult "DynamoDB Table exists" $false "Error checking table"
    $allGood = $false
}
Write-Host ""

# Summary
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
if ($allGood) {
    Write-Host " ✅ ALL CHECKS PASSED!" -ForegroundColor Green
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Your AWS setup is complete and ready for Terraform!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next Steps:" -ForegroundColor Yellow
    Write-Host "  1. Add GitHub secrets to service repositories" -ForegroundColor White
    Write-Host "  2. Configure Terraform (edit terraform.tfvars)" -ForegroundColor White
    Write-Host "  3. Deploy infrastructure (.\deploy.ps1 -Apply)" -ForegroundColor White
} else {
    Write-Host " ⚠️  SOME CHECKS FAILED" -ForegroundColor Red
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Some resources are missing or misconfigured." -ForegroundColor Yellow
    Write-Host "Run the setup script to fix:" -ForegroundColor Yellow
    Write-Host "  .\aws-setup.ps1 -Action deploy -GitHubOrg 'yourcompany' -Domain 'yourcompany.com'" -ForegroundColor White
}
Write-Host ""


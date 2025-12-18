# AWS Complete Setup Script
# Automates Steps 1-5: IAM, OIDC, S3, DynamoDB, Terraform Deploy
# Usage:
#   .\aws-setup.ps1 -Action deploy -GitHubOrg "yourcompany" -Domain "yourcompany.com"
#   .\aws-setup.ps1 -Action destroy

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("deploy", "destroy")]
    [string]$Action,

    [Parameter(Mandatory=$false)]
    [string]$GitHubOrg = "",

    [Parameter(Mandatory=$false)]
    [string]$Domain = "",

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

$ErrorActionPreference = "Stop"

# Color functions
function Write-Header($message) {
    Write-Host "`n═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host " $message" -ForegroundColor Cyan
    Write-Host "═══════════════════════════════════════════════════════════`n" -ForegroundColor Cyan
}

function Write-Success($message) {
    Write-Host "✅ $message" -ForegroundColor Green
}

function Write-Warning($message) {
    Write-Host "⚠️  $message" -ForegroundColor Yellow
}

function Write-Error($message) {
    Write-Host "❌ $message" -ForegroundColor Red
}

function Write-Info($message) {
    Write-Host "ℹ️  $message" -ForegroundColor White
}

# Get AWS Account ID
function Get-AWSAccountID {
    try {
        $accountId = aws sts get-caller-identity --query Account --output text
        return $accountId
    } catch {
        Write-Error "Failed to get AWS Account ID. Is AWS CLI configured?"
        exit 1
    }
}

# Check if resource exists
function Test-IAMUser($userName) {
    try {
        aws iam get-user --user-name $userName 2>$null | Out-Null
        return $true
    } catch {
        return $false
    }
}

function Test-IAMRole($roleName) {
    try {
        aws iam get-role --role-name $roleName 2>$null | Out-Null
        return $true
    } catch {
        return $false
    }
}

function Test-S3Bucket($bucketName) {
    try {
        aws s3api head-bucket --bucket $bucketName 2>$null
        return $true
    } catch {
        return $false
    }
}

function Test-DynamoDBTable($tableName) {
    try {
        aws dynamodb describe-table --table-name $tableName --region $Region 2>$null | Out-Null
        return $true
    } catch {
        return $false
    }
}

function Test-OIDCProvider($accountId) {
    try {
        $providers = aws iam list-open-id-connect-providers --query "OpenIDConnectProviderList[?contains(Arn, ``token.actions.githubusercontent.com``)].Arn" --output text
        return ($providers -ne "")
    } catch {
        return $false
    }
}

#region DEPLOY FUNCTIONS

function Deploy-IAMUser {
    Write-Header "Step 1/5: Creating IAM User for Terraform"
    
    if (Test-IAMUser $IAMUserName) {
        Write-Warning "IAM user '$IAMUserName' already exists. Skipping creation."
        
        # Check if user has access key
        $keys = aws iam list-access-keys --user-name $IAMUserName --query "AccessKeyMetadata[].AccessKeyId" --output text
        if ($keys) {
            Write-Info "Access key already exists for this user"
            Write-Warning "If you need to recreate credentials, delete the user first with destroy action"
        }
        return $null
    }

    Write-Info "Creating IAM user: $IAMUserName"
    aws iam create-user --user-name $IAMUserName | Out-Null
    Write-Success "IAM user created"

    Write-Info "Attaching AdministratorAccess policy"
    aws iam attach-user-policy `
        --user-name $IAMUserName `
        --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
    Write-Success "Policy attached"

    Write-Info "Creating access key"
    $accessKeyJson = aws iam create-access-key --user-name $IAMUserName --output json
    $accessKey = $accessKeyJson | ConvertFrom-Json
    
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host " AWS IAM CREDENTIALS - SAVE THESE SECURELY!" -ForegroundColor Yellow
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host "Access Key ID: $($accessKey.AccessKey.AccessKeyId)" -ForegroundColor White
    Write-Host "Secret Access Key: $($accessKey.AccessKey.SecretAccessKey)" -ForegroundColor White
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host ""
    Write-Warning "Save these credentials! They won't be shown again."
    Write-Info "Run: aws configure (to configure AWS CLI with these credentials)"
    Write-Host ""
    Read-Host "Press Enter to continue after saving credentials"

    return $accessKey
}

function Deploy-OIDCProvider {
    param($accountId)
    
    Write-Header "Step 2/5: Creating OIDC Provider for GitHub Actions"
    
    if (Test-OIDCProvider $accountId) {
        Write-Warning "OIDC provider already exists. Skipping creation."
        return
    }

    Write-Info "Creating OIDC provider"
    aws iam create-open-id-connect-provider `
        --url https://token.actions.githubusercontent.com `
        --client-id-list sts.amazonaws.com `
        --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 | Out-Null
    
    Write-Success "OIDC provider created"
}

function Deploy-IAMRole {
    param($accountId, $githubOrg)
    
    Write-Header "Step 3/5: Creating IAM Role for GitHub Actions"
    
    if (Test-IAMRole $IAMRoleName) {
        Write-Warning "IAM role '$IAMRoleName' already exists. Skipping creation."
        $roleArn = aws iam get-role --role-name $IAMRoleName --query "Role.Arn" --output text
        Write-Info "Role ARN: $roleArn"
        return $roleArn
    }

    if ([string]::IsNullOrEmpty($githubOrg)) {
        Write-Error "GitHub organization is required for creating IAM role"
        Write-Info "Run with: -GitHubOrg yourcompany"
        exit 1
    }

    Write-Info "Creating trust policy for GitHub org: $githubOrg"
    
    $trustPolicy = @"
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::$accountId:oidc-provider/token.actions.githubusercontent.com"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {"token.actions.githubusercontent.com:aud": "sts.amazonaws.com"},
      "StringLike": {"token.actions.githubusercontent.com:sub": "repo:$githubOrg/*:*"}
    }
  }]
}
"@
    
    [System.IO.File]::WriteAllText("$PWD\trust-policy.json", $trustPolicy)

    Write-Info "Creating IAM role: $IAMRoleName"
    aws iam create-role `
        --role-name $IAMRoleName `
        --assume-role-policy-document file://trust-policy.json | Out-Null
    Write-Success "IAM role created"

    Write-Info "Attaching AdministratorAccess policy"
    aws iam attach-role-policy `
        --role-name $IAMRoleName `
        --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
    Write-Success "Policy attached"

    $roleArn = aws iam get-role --role-name $IAMRoleName --query "Role.Arn" --output text
    
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host " GITHUB ACTIONS ROLE ARN - SAVE THIS!" -ForegroundColor Yellow
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host "$roleArn" -ForegroundColor White
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host ""
    Write-Info "Add this to GitHub Secrets in all 9 service repositories:"
    Write-Host "  Secret Name: AWS_ROLE_ARN" -ForegroundColor White
    Write-Host "  Secret Value: $roleArn" -ForegroundColor White
    Write-Host ""

    # Clean up
    Remove-Item trust-policy.json -ErrorAction SilentlyContinue

    return $roleArn
}

function Deploy-S3Bucket {
    Write-Header "Step 4/5: Creating S3 Bucket for Terraform State"
    
    if (Test-S3Bucket $BucketName) {
        Write-Warning "S3 bucket '$BucketName' already exists. Verifying configuration..."
        
        # Verify versioning
        $versioning = aws s3api get-bucket-versioning --bucket $BucketName --region $Region --query "Status" --output text
        if ($versioning -eq "Enabled") {
            Write-Success "Versioning: Enabled"
        } else {
            Write-Info "Enabling versioning"
            aws s3api put-bucket-versioning --bucket $BucketName --versioning-configuration Status=Enabled --region $Region
            Write-Success "Versioning: Enabled"
        }
        
        # Verify encryption
        try {
            $encryption = aws s3api get-bucket-encryption --bucket $BucketName --region $Region 2>$null
            Write-Success "Encryption: Enabled"
        } catch {
            Write-Info "Enabling encryption"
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
            aws s3api put-bucket-encryption --bucket $BucketName --server-side-encryption-configuration file://sse.json --region $Region
            Remove-Item sse.json -ErrorAction SilentlyContinue
            Write-Success "Encryption: Enabled"
        }
        
        return
    }

    Write-Info "Creating S3 bucket: $BucketName"
    aws s3 mb s3://$BucketName --region $Region
    Write-Success "S3 bucket created"

    Write-Info "Enabling versioning"
    aws s3api put-bucket-versioning `
        --bucket $BucketName `
        --versioning-configuration Status=Enabled `
        --region $Region
    Write-Success "Versioning enabled"

    Write-Info "Enabling encryption"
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
        --bucket $BucketName `
        --server-side-encryption-configuration file://sse.json `
        --region $Region
    Remove-Item sse.json -ErrorAction SilentlyContinue
    Write-Success "Encryption enabled"

    Write-Info "Blocking public access"
    aws s3api put-public-access-block `
        --bucket $BucketName `
        --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" `
        --region $Region
    Write-Success "Public access blocked"
}

function Deploy-DynamoDBTable {
    Write-Header "Step 5/5: Creating DynamoDB Table for State Locking"
    
    if (Test-DynamoDBTable $DynamoTableName) {
        Write-Warning "DynamoDB table '$DynamoTableName' already exists. Skipping creation."
        $status = aws dynamodb describe-table --table-name $DynamoTableName --region $Region --query "Table.TableStatus" --output text
        Write-Info "Table status: $status"
        return
    }

    Write-Info "Creating DynamoDB table: $DynamoTableName"
    aws dynamodb create-table `
        --table-name $DynamoTableName `
        --attribute-definitions AttributeName=LockID,AttributeType=S `
        --key-schema AttributeName=LockID,KeyType=HASH `
        --billing-mode PAY_PER_REQUEST `
        --region $Region | Out-Null
    
    Write-Info "Waiting for table to become active..."
    aws dynamodb wait table-exists --table-name $DynamoTableName --region $Region
    Write-Success "DynamoDB table created and active"
}

#endregion

#region DESTROY FUNCTIONS

function Destroy-IAMUser {
    Write-Header "Destroying IAM User: $IAMUserName"
    
    if (-not (Test-IAMUser $IAMUserName)) {
        Write-Warning "IAM user '$IAMUserName' does not exist. Skipping."
        return
    }

    # Delete access keys
    Write-Info "Deleting access keys"
    $accessKeys = aws iam list-access-keys --user-name $IAMUserName --query "AccessKeyMetadata[].AccessKeyId" --output text
    if ($accessKeys) {
        foreach ($keyId in $accessKeys -split "\s+") {
            if ($keyId) {
                aws iam delete-access-key --user-name $IAMUserName --access-key-id $keyId
                Write-Success "Deleted access key: $keyId"
            }
        }
    }

    # Detach policies
    Write-Info "Detaching policies"
    $policies = aws iam list-attached-user-policies --user-name $IAMUserName --query "AttachedPolicies[].PolicyArn" --output text
    if ($policies) {
        foreach ($policyArn in $policies -split "\s+") {
            if ($policyArn) {
                aws iam detach-user-policy --user-name $IAMUserName --policy-arn $policyArn
                Write-Success "Detached policy: $policyArn"
            }
        }
    }

    # Delete user
    Write-Info "Deleting IAM user"
    aws iam delete-user --user-name $IAMUserName
    Write-Success "IAM user deleted"
}

function Destroy-IAMRole {
    Write-Header "Destroying IAM Role: $IAMRoleName"
    
    if (-not (Test-IAMRole $IAMRoleName)) {
        Write-Warning "IAM role '$IAMRoleName' does not exist. Skipping."
        return
    }

    # Detach policies
    Write-Info "Detaching policies"
    $policies = aws iam list-attached-role-policies --role-name $IAMRoleName --query "AttachedPolicies[].PolicyArn" --output text
    if ($policies) {
        foreach ($policyArn in $policies -split "\s+") {
            if ($policyArn) {
                aws iam detach-role-policy --role-name $IAMRoleName --policy-arn $policyArn
                Write-Success "Detached policy: $policyArn"
            }
        }
    }

    # Delete role
    Write-Info "Deleting IAM role"
    aws iam delete-role --role-name $IAMRoleName
    Write-Success "IAM role deleted"
}

function Destroy-OIDCProvider {
    param($accountId)
    
    Write-Header "Destroying OIDC Provider"
    
    if (-not (Test-OIDCProvider $accountId)) {
        Write-Warning "OIDC provider does not exist. Skipping."
        return
    }

    $providerArn = "arn:aws:iam::${accountId}:oidc-provider/token.actions.githubusercontent.com"
    Write-Info "Deleting OIDC provider"
    aws iam delete-open-id-connect-provider --open-id-connect-provider-arn $providerArn
    Write-Success "OIDC provider deleted"
}

function Destroy-S3Bucket {
    Write-Header "Destroying S3 Bucket: $BucketName"
    
    if (-not (Test-S3Bucket $BucketName)) {
        Write-Warning "S3 bucket '$BucketName' does not exist. Skipping."
        return
    }

    Write-Warning "This will delete all Terraform state files!"
    $confirmation = Read-Host "Are you sure you want to delete bucket $BucketName? (yes/no)"
    if ($confirmation -ne "yes") {
        Write-Info "Skipping S3 bucket deletion"
        return
    }

    # Delete all objects (including versions)
    Write-Info "Deleting all objects and versions"
    $versions = aws s3api list-object-versions --bucket $BucketName --region $Region --query "Versions[].{Key:Key,VersionId:VersionId}" --output json | ConvertFrom-Json
    if ($versions) {
        foreach ($obj in $versions) {
            if ($obj.Key) {
                aws s3api delete-object --bucket $BucketName --key $obj.Key --version-id $obj.VersionId --region $Region | Out-Null
            }
        }
    }

    # Delete delete markers
    $markers = aws s3api list-object-versions --bucket $BucketName --region $Region --query "DeleteMarkers[].{Key:Key,VersionId:VersionId}" --output json | ConvertFrom-Json
    if ($markers) {
        foreach ($obj in $markers) {
            if ($obj.Key) {
                aws s3api delete-object --bucket $BucketName --key $obj.Key --version-id $obj.VersionId --region $Region | Out-Null
            }
        }
    }

    Write-Success "All objects deleted"

    # Delete bucket
    Write-Info "Deleting bucket"
    aws s3 rb s3://$BucketName --region $Region --force
    Write-Success "S3 bucket deleted"
}

function Destroy-DynamoDBTable {
    Write-Header "Destroying DynamoDB Table: $DynamoTableName"
    
    if (-not (Test-DynamoDBTable $DynamoTableName)) {
        Write-Warning "DynamoDB table '$DynamoTableName' does not exist. Skipping."
        return
    }

    Write-Info "Deleting DynamoDB table"
    aws dynamodb delete-table --table-name $DynamoTableName --region $Region | Out-Null
    
    Write-Info "Waiting for table deletion to complete..."
    Start-Sleep -Seconds 5
    Write-Success "DynamoDB table deleted"
}

#endregion

#region MAIN

Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Magenta
Write-Host " AWS Complete Setup Script - $($Action.ToUpper())" -ForegroundColor Magenta
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Magenta
Write-Host ""

# Get AWS Account ID
$accountId = Get-AWSAccountID
Write-Info "AWS Account ID: $accountId"
Write-Info "Region: $Region"
Write-Host ""

if ($Action -eq "deploy") {
    # Validate required parameters
    if ([string]::IsNullOrEmpty($GitHubOrg)) {
        Write-Error "GitHub organization is required for deployment"
        Write-Info "Run with: -Action deploy -GitHubOrg yourcompany -Domain yourcompany.com"
        exit 1
    }
    
    if ([string]::IsNullOrEmpty($Domain)) {
        Write-Error "Domain is required for deployment"
        Write-Info "Run with: -Action deploy -GitHubOrg yourcompany -Domain yourcompany.com"
        exit 1
    }

    # Deploy all resources
    $accessKey = Deploy-IAMUser
    Deploy-OIDCProvider -accountId $accountId
    $roleArn = Deploy-IAMRole -accountId $accountId -githubOrg $GitHubOrg
    Deploy-S3Bucket
    Deploy-DynamoDBTable

    # Summary
    Write-Header "DEPLOYMENT COMPLETE! ✅"
    Write-Host "AWS Resources Created:" -ForegroundColor Green
    Write-Host "  ✅ IAM User: $IAMUserName" -ForegroundColor White
    Write-Host "  ✅ OIDC Provider: token.actions.githubusercontent.com" -ForegroundColor White
    Write-Host "  ✅ IAM Role: $IAMRoleName" -ForegroundColor White
    Write-Host "  ✅ S3 Bucket: $BucketName" -ForegroundColor White
    Write-Host "  ✅ DynamoDB Table: $DynamoTableName" -ForegroundColor White
    Write-Host ""
    
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host " GITHUB SECRETS - Add to all 9 service repos" -ForegroundColor Yellow
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host "AWS_ROLE_ARN = $roleArn" -ForegroundColor White
    Write-Host "AWS_REGION = $Region" -ForegroundColor White
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Next Steps:" -ForegroundColor Cyan
    Write-Host "  1. Add GitHub secrets to all service repositories" -ForegroundColor White
    Write-Host "  2. Configure Terraform:" -ForegroundColor White
    Write-Host "     cd ..\infra-terraform\tenants\internal" -ForegroundColor White
    Write-Host "     notepad terraform.tfvars" -ForegroundColor White
    Write-Host "     (Update domain to: $Domain)" -ForegroundColor White
    Write-Host "  3. Deploy infrastructure:" -ForegroundColor White
    Write-Host "     .\deploy.ps1 -Init" -ForegroundColor White
    Write-Host "     .\deploy.ps1 -Apply" -ForegroundColor White
    Write-Host ""

} elseif ($Action -eq "destroy") {
    Write-Warning "This will DELETE all AWS resources created by this script!"
    Write-Warning "  - IAM User: $IAMUserName"
    Write-Warning "  - IAM Role: $IAMRoleName"
    Write-Warning "  - OIDC Provider"
    Write-Warning "  - S3 Bucket: $BucketName (ALL STATE FILES!)"
    Write-Warning "  - DynamoDB Table: $DynamoTableName"
    Write-Host ""
    
    $confirmation = Read-Host "Type DELETE to confirm destruction"
    if ($confirmation -ne "DELETE") {
        Write-Info "Destruction cancelled"
        exit 0
    }

    # Destroy all resources (reverse order)
    Destroy-DynamoDBTable
    Destroy-S3Bucket
    Destroy-IAMRole
    Destroy-OIDCProvider -accountId $accountId
    Destroy-IAMUser

    Write-Header "DESTRUCTION COMPLETE! ✅"
    Write-Success "All AWS resources have been deleted"
}

#endregion


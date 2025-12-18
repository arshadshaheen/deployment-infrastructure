# AWS Setup Script v2 - Safe Deployment
# Features:
# - Uses organization prefix for all resources
# - Does NOT delete IAM user/role (prevents self-destruction)
# - Does NOT delete OIDC provider (shared resource)
# - Only manages Terraform backend resources (S3, DynamoDB)

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("deploy", "destroy")]
    [string]$Action,

    [Parameter(Mandatory=$false)]
    [string]$OrgPrefix = "",

    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

$ErrorActionPreference = "Stop"

# Color functions
function Write-Header($message) {
    Write-Host "`n===============================================================================" -ForegroundColor Cyan
    Write-Host " $message" -ForegroundColor Cyan
    Write-Host "===============================================================================`n" -ForegroundColor Cyan
}

function Write-Success($message) {
    Write-Host "[SUCCESS] $message" -ForegroundColor Green
}

function Write-Warning($message) {
    Write-Host "[WARNING] $message" -ForegroundColor Yellow
}

function Write-Error($message) {
    Write-Host "[ERROR] $message" -ForegroundColor Red
}

function Write-Info($message) {
    Write-Host "[INFO] $message" -ForegroundColor White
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

#region DEPLOY FUNCTIONS

function Deploy-S3Bucket {
    param($bucketName)
    
    Write-Header "Creating S3 Bucket for Terraform State"
    
    if (Test-S3Bucket $bucketName) {
        Write-Warning "S3 bucket $bucketName already exists. Verifying configuration..."
        
        # Verify versioning
        $versioning = aws s3api get-bucket-versioning --bucket $bucketName --region $Region --query "Status" --output text
        if ($versioning -eq "Enabled") {
            Write-Success "Versioning: Enabled"
        } else {
            Write-Info "Enabling versioning"
            aws s3api put-bucket-versioning --bucket $bucketName --versioning-configuration Status=Enabled --region $Region
            Write-Success "Versioning: Enabled"
        }
        
        # Verify encryption
        try {
            $encryption = aws s3api get-bucket-encryption --bucket $bucketName --region $Region 2>$null
            Write-Success "Encryption: Enabled"
        } catch {
            Write-Info "Enabling encryption"
            $sseConfig = @"
{
  "Rules": [{
    "ApplyServerSideEncryptionByDefault": {
      "SSEAlgorithm": "AES256"
    }
  }]
}
"@
            [System.IO.File]::WriteAllText("$PWD\sse.json", $sseConfig)
            aws s3api put-bucket-encryption --bucket $bucketName --server-side-encryption-configuration file://sse.json --region $Region
            Remove-Item sse.json -ErrorAction SilentlyContinue
            Write-Success "Encryption: Enabled"
        }
        
        return
    }

    Write-Info "Creating S3 bucket: $bucketName"
    aws s3 mb s3://$bucketName --region $Region
    Write-Success "S3 bucket created"

    Write-Info "Enabling versioning"
    aws s3api put-bucket-versioning --bucket $bucketName --versioning-configuration Status=Enabled --region $Region
    Write-Success "Versioning enabled"

    Write-Info "Enabling encryption"
    $sseConfig = @"
{
  "Rules": [{
    "ApplyServerSideEncryptionByDefault": {
      "SSEAlgorithm": "AES256"
    }
  }]
}
"@
    [System.IO.File]::WriteAllText("$PWD\sse.json", $sseConfig)
    aws s3api put-bucket-encryption --bucket $bucketName --server-side-encryption-configuration file://sse.json --region $Region
    Remove-Item sse.json -ErrorAction SilentlyContinue
    Write-Success "Encryption enabled"

    Write-Info "Blocking public access"
    aws s3api put-public-access-block --bucket $bucketName --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" --region $Region
    Write-Success "Public access blocked"
}

function Deploy-DynamoDBTable {
    param($tableName)
    
    Write-Header "Creating DynamoDB Table for State Locking"
    
    if (Test-DynamoDBTable $tableName) {
        Write-Warning "DynamoDB table $tableName already exists. Skipping creation."
        $status = aws dynamodb describe-table --table-name $tableName --region $Region --query "Table.TableStatus" --output text
        Write-Info "Table status: $status"
        return
    }

    Write-Info "Creating DynamoDB table: $tableName"
    aws dynamodb create-table `
        --table-name $tableName `
        --attribute-definitions AttributeName=LockID,AttributeType=S `
        --key-schema AttributeName=LockID,KeyType=HASH `
        --billing-mode PAY_PER_REQUEST `
        --region $Region | Out-Null
    
    Write-Info "Waiting for table to become active..."
    aws dynamodb wait table-exists --table-name $tableName --region $Region
    Write-Success "DynamoDB table created and active"
}

#endregion

#region DESTROY FUNCTIONS

function Destroy-S3Bucket {
    param($bucketName)
    
    Write-Header "Destroying S3 Bucket: $bucketName"
    
    if (-not (Test-S3Bucket $bucketName)) {
        Write-Warning "S3 bucket $bucketName does not exist. Skipping."
        return
    }

    Write-Warning "This will delete all Terraform state files!"
    $confirmation = Read-Host "Are you sure you want to delete bucket $bucketName? (yes/no)"
    if ($confirmation -ne "yes") {
        Write-Info "Skipping S3 bucket deletion"
        return
    }

    # Delete all objects (including versions)
    Write-Info "Deleting all objects and versions"
    $versions = aws s3api list-object-versions --bucket $bucketName --region $Region --query "Versions[].{Key:Key,VersionId:VersionId}" --output json | ConvertFrom-Json
    if ($versions) {
        foreach ($obj in $versions) {
            if ($obj.Key) {
                aws s3api delete-object --bucket $bucketName --key $obj.Key --version-id $obj.VersionId --region $Region | Out-Null
            }
        }
    }

    # Delete delete markers
    $markers = aws s3api list-object-versions --bucket $bucketName --region $Region --query "DeleteMarkers[].{Key:Key,VersionId:VersionId}" --output json | ConvertFrom-Json
    if ($markers) {
        foreach ($obj in $markers) {
            if ($obj.Key) {
                aws s3api delete-object --bucket $bucketName --key $obj.Key --version-id $obj.VersionId --region $Region | Out-Null
            }
        }
    }

    Write-Success "All objects deleted"

    # Delete bucket
    Write-Info "Deleting bucket"
    aws s3 rb s3://$bucketName --region $Region --force
    Write-Success "S3 bucket deleted"
}

function Destroy-DynamoDBTable {
    param($tableName)
    
    Write-Header "Destroying DynamoDB Table: $tableName"
    
    if (-not (Test-DynamoDBTable $tableName)) {
        Write-Warning "DynamoDB table $tableName does not exist. Skipping."
        return
    }

    Write-Info "Deleting DynamoDB table"
    aws dynamodb delete-table --table-name $tableName --region $Region | Out-Null
    
    Write-Info "Waiting for table deletion to complete..."
    Start-Sleep -Seconds 5
    Write-Success "DynamoDB table deleted"
}

#endregion

#region MAIN

Write-Host ""
Write-Host "===============================================================================" -ForegroundColor Magenta
Write-Host " AWS Terraform Backend Setup - $($Action.ToUpper())" -ForegroundColor Magenta
Write-Host "===============================================================================" -ForegroundColor Magenta
Write-Host ""

# Get AWS Account ID
$accountId = Get-AWSAccountID
Write-Info "AWS Account ID: $accountId"
Write-Info "Region: $Region"
Write-Host ""

# Validate organization prefix
if ([string]::IsNullOrEmpty($OrgPrefix)) {
    Write-Error "Organization prefix is required"
    Write-Info "Run with: -OrgPrefix yourcompany"
    Write-Info "Example: .\aws-setup-v2.ps1 -Action deploy -OrgPrefix acmecorp"
    exit 1
}

# Generate resource names with org prefix
$bucketName = "$OrgPrefix-tf-state"
$dynamoTableName = "$OrgPrefix-tf-locks"

Write-Info "Resource names:"
Write-Host "  S3 Bucket: $bucketName" -ForegroundColor White
Write-Host "  DynamoDB Table: $dynamoTableName" -ForegroundColor White
Write-Host ""

if ($Action -eq "deploy") {
    # Deploy only backend resources
    Deploy-S3Bucket -bucketName $bucketName
    Deploy-DynamoDBTable -tableName $dynamoTableName

    # Summary
    Write-Header "DEPLOYMENT COMPLETE!"
    Write-Host "Terraform Backend Resources Created:" -ForegroundColor Green
    Write-Host "  [OK] S3 Bucket: $bucketName" -ForegroundColor White
    Write-Host "  [OK] DynamoDB Table: $dynamoTableName" -ForegroundColor White
    Write-Host ""
    
    Write-Host "===============================================================================" -ForegroundColor Yellow
    Write-Host " TERRAFORM BACKEND CONFIGURATION" -ForegroundColor Yellow
    Write-Host "===============================================================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Add this to your backend.hcl file:" -ForegroundColor White
    Write-Host ""
    Write-Host "bucket         = `"$bucketName`"" -ForegroundColor Cyan
    Write-Host "key            = `"terraform.tfstate`"" -ForegroundColor Cyan
    Write-Host "region         = `"$Region`"" -ForegroundColor Cyan
    Write-Host "dynamodb_table = `"$dynamoTableName`"" -ForegroundColor Cyan
    Write-Host "encrypt        = true" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "===============================================================================" -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Next Steps:" -ForegroundColor Green
    Write-Host "  1. Update backend.hcl with values above" -ForegroundColor White
    Write-Host "  2. Run: terraform init -backend-config=backend.hcl" -ForegroundColor White
    Write-Host "  3. Deploy infrastructure: terraform apply" -ForegroundColor White
    Write-Host ""
    
    Write-Host "Note: IAM user and OIDC provider are NOT managed by this script." -ForegroundColor Yellow
    Write-Host "      Create them manually via AWS Console for better security." -ForegroundColor Yellow
    Write-Host ""

} elseif ($Action -eq "destroy") {
    Write-Warning "This will DELETE Terraform backend resources!"
    Write-Warning "  - S3 Bucket: $bucketName (ALL STATE FILES!)"
    Write-Warning "  - DynamoDB Table: $dynamoTableName"
    Write-Host ""
    Write-Info "The following will NOT be deleted (for safety):"
    Write-Host "  - IAM users (prevents self-destruction)" -ForegroundColor Green
    Write-Host "  - IAM roles (prevents breaking GitHub Actions)" -ForegroundColor Green
    Write-Host "  - OIDC providers (shared across projects)" -ForegroundColor Green
    Write-Host ""
    
    $confirmation = Read-Host "Type DELETE to confirm destruction"
    if ($confirmation -ne "DELETE") {
        Write-Info "Destruction cancelled"
        exit 0
    }

    # Destroy only backend resources (reverse order)
    Destroy-DynamoDBTable -tableName $dynamoTableName
    Destroy-S3Bucket -bucketName $bucketName

    Write-Header "DESTRUCTION COMPLETE!"
    Write-Success "Terraform backend resources have been deleted"
    Write-Host ""
    Write-Info "IAM resources were preserved for safety"
    Write-Host "  If you need to delete IAM users/roles, do so manually via AWS Console" -ForegroundColor White
}

#endregion


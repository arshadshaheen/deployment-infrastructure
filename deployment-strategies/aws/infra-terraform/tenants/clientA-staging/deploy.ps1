# Quick Deploy Script for Windows - Hybrid Deployment
# Client A Production

param(
    [switch]$Init,
    [switch]$Plan,
    [switch]$Apply,
    [switch]$Destroy,
    [switch]$Output
)

$ErrorActionPreference = "Stop"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " Hybrid Deployment - Client A Production" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Get current directory
$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $SCRIPT_DIR

if ($Init) {
    Write-Host "🔧 Initializing Terraform..." -ForegroundColor Yellow
    terraform init -backend-config=backend.hcl
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Terraform initialized!" -ForegroundColor Green
    } else {
        Write-Host "❌ Initialization failed" -ForegroundColor Red
        exit 1
    }
}

if ($Plan) {
    Write-Host "📋 Planning infrastructure changes..." -ForegroundColor Yellow
    terraform plan -out=tfplan
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Plan complete! Review above." -ForegroundColor Green
    } else {
        Write-Host "❌ Plan failed" -ForegroundColor Red
        exit 1
    }
}

if ($Apply) {
    Write-Host "🚀 Applying infrastructure changes..." -ForegroundColor Yellow
    Write-Host "⏱️  This will take 15-20 minutes..." -ForegroundColor Yellow
    Write-Host ""
    
    if (Test-Path "tfplan") {
        terraform apply tfplan
    } else {
        terraform apply
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Green
        Write-Host " ✅ INFRASTRUCTURE DEPLOYED SUCCESSFULLY!" -ForegroundColor Green
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Green
        Write-Host ""
        Write-Host "📋 NEXT STEPS:" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "1. Configure DNS:" -ForegroundColor Yellow
        Write-Host "   terraform output dns_configuration_guide" -ForegroundColor White
        Write-Host ""
        Write-Host "2. Wait for SSL validation (5-30 min)" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "3. Deploy services via GitHub Actions" -ForegroundColor Yellow
        Write-Host ""
        
        # Show DNS guide automatically
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
        terraform output dns_configuration_guide
        
    } else {
        Write-Host "❌ Apply failed" -ForegroundColor Red
        exit 1
    }
}

if ($Destroy) {
    Write-Host "⚠️  DESTROYING INFRASTRUCTURE..." -ForegroundColor Red
    Write-Host "This will DELETE all resources!" -ForegroundColor Red
    $confirm = Read-Host "Type 'yes' to confirm destruction"
    
    if ($confirm -eq "yes") {
        terraform destroy
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Infrastructure destroyed" -ForegroundColor Green
        } else {
            Write-Host "❌ Destroy failed" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "❌ Destruction cancelled" -ForegroundColor Yellow
    }
}

if ($Output) {
    Write-Host "📊 Terraform Outputs:" -ForegroundColor Yellow
    Write-Host ""
    terraform output
}

if (-not ($Init -or $Plan -or $Apply -or $Destroy -or $Output)) {
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  .\deploy.ps1 -Init       Initialize Terraform" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Plan       Review changes" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Apply      Deploy infrastructure" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Output     Show outputs" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Destroy    Destroy infrastructure" -ForegroundColor White
    Write-Host ""
    Write-Host "Quick Start:" -ForegroundColor Cyan
    Write-Host "  .\deploy.ps1 -Init" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Apply" -ForegroundColor White
}


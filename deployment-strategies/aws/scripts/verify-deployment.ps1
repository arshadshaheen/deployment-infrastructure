# Verify Hybrid Deployment Script for Windows
# Tests all services across all platforms

param(
    [Parameter(Mandatory=$true)]
    [string]$Client,
    
    [Parameter(Mandatory=$true)]
    [string]$Environment,
    
    [Parameter(Mandatory=$true)]
    [string]$Domain
)

$ErrorActionPreference = "Continue"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " Hybrid Deployment Verification" -ForegroundColor Cyan
Write-Host " Client: $Client | Environment: $Environment" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Test results
$results = @{
    passed = 0
    failed = 0
    total  = 0
}

# ═══════════════════════════════════════════════════════════
# PHASE 1: Infrastructure Tests
# ═══════════════════════════════════════════════════════════

Write-Host "📦 PHASE 1: Infrastructure Tests" -ForegroundColor Yellow
Write-Host ""

# Test Fargate Cluster
Write-Host "Testing Fargate cluster..." -ForegroundColor White
try {
    $cluster = aws ecs describe-clusters --clusters "$Client-$Environment-fargate" --query 'clusters[0].status' --output text
    if ($cluster -eq "ACTIVE") {
        Write-Host "  ✅ Fargate cluster: ACTIVE" -ForegroundColor Green
        $results.passed++
    } else {
        Write-Host "  ❌ Fargate cluster: $cluster" -ForegroundColor Red
        $results.failed++
    }
} catch {
    Write-Host "  ❌ Fargate cluster: Not found" -ForegroundColor Red
    $results.failed++
}
$results.total++

# Test EC2 Spot Cluster
Write-Host "Testing EC2 Spot cluster..." -ForegroundColor White
try {
    $cluster = aws ecs describe-clusters --clusters "$Client-$Environment-ec2" --query 'clusters[0].status' --output text
    if ($cluster -eq "ACTIVE") {
        Write-Host "  ✅ EC2 Spot cluster: ACTIVE" -ForegroundColor Green
        $results.passed++
    } else {
        Write-Host "  ❌ EC2 Spot cluster: $cluster" -ForegroundColor Red
        $results.failed++
    }
} catch {
    Write-Host "  ❌ EC2 Spot cluster: Not found" -ForegroundColor Red
    $results.failed++
}
$results.total++

# Test ALB
Write-Host "Testing Application Load Balancer..." -ForegroundColor White
try {
    $alb = aws elbv2 describe-load-balancers --names "public-$Client-$Environment" --query 'LoadBalancers[0].State.Code' --output text 2>$null
    if ($alb -eq "active") {
        Write-Host "  ✅ ALB: active" -ForegroundColor Green
        $results.passed++
    } else {
        Write-Host "  ❌ ALB: $alb" -ForegroundColor Red
        $results.failed++
    }
} catch {
    Write-Host "  ❌ ALB: Not found" -ForegroundColor Red
    $results.failed++
}
$results.total++

Write-Host ""

# ═══════════════════════════════════════════════════════════
# PHASE 2: Fargate Services Tests
# ═══════════════════════════════════════════════════════════

Write-Host "☁️  PHASE 2: Fargate Services Tests" -ForegroundColor Yellow
Write-Host ""

$fargateServices = @("rest-api", "crm-admin", "crm-client", "mt5-sockets-service", "notification-microservice", "mt5-manager-microservice")

foreach ($svc in $fargateServices) {
    Write-Host "Testing $svc (Fargate)..." -ForegroundColor White
    
    # Check ECS service
    try {
        $serviceName = "$Client-$Environment-fargate-$svc"
        $status = aws ecs describe-services --cluster "$Client-$Environment-fargate" --services $serviceName --query 'services[0].status' --output text 2>$null
        
        if ($status -eq "ACTIVE") {
            Write-Host "  ✅ ECS Service: ACTIVE" -ForegroundColor Green
            $results.passed++
        } else {
            Write-Host "  ❌ ECS Service: $status" -ForegroundColor Red
            $results.failed++
        }
    } catch {
        Write-Host "  ❌ ECS Service: Not found" -ForegroundColor Red
        $results.failed++
    }
    $results.total++
    
    Write-Host ""
}

# ═══════════════════════════════════════════════════════════
# PHASE 3: EC2 Spot Services Tests
# ═══════════════════════════════════════════════════════════

Write-Host "💻 PHASE 3: EC2 Spot Services Tests" -ForegroundColor Yellow
Write-Host ""

$ec2Services = @("mt5-history-microservice")

foreach ($svc in $ec2Services) {
    Write-Host "Testing $svc (EC2 Spot)..." -ForegroundColor White
    
    try {
        $serviceName = "$Client-$Environment-ec2-$svc"
        $status = aws ecs describe-services --cluster "$Client-$Environment-ec2" --services $serviceName --query 'services[0].status' --output text 2>$null
        
        if ($status -eq "ACTIVE") {
            Write-Host "  ✅ ECS Service: ACTIVE" -ForegroundColor Green
            $results.passed++
        } else {
            Write-Host "  ❌ ECS Service: $status" -ForegroundColor Red
            $results.failed++
        }
    } catch {
        Write-Host "  ❌ ECS Service: Not found" -ForegroundColor Red
        $results.failed++
    }
    $results.total++
    
    Write-Host ""
}

# ═══════════════════════════════════════════════════════════
# PHASE 4: Lambda Functions Tests
# ═══════════════════════════════════════════════════════════

Write-Host "λ  PHASE 4: Lambda Functions Tests" -ForegroundColor Yellow
Write-Host ""

$lambdaFunctions = @("mail-microservice", "mail-microservice-cron")

foreach ($func in $lambdaFunctions) {
    Write-Host "Testing $func (Lambda)..." -ForegroundColor White
    
    try {
        $functionName = "$Client-$Environment-lambda-$func"
        $status = aws lambda get-function --function-name $functionName --query 'Configuration.State' --output text 2>$null
        
        if ($status -eq "Active") {
            Write-Host "  ✅ Lambda Function: Active" -ForegroundColor Green
            $results.passed++
        } else {
            Write-Host "  ❌ Lambda Function: $status" -ForegroundColor Red
            $results.failed++
        }
    } catch {
        Write-Host "  ❌ Lambda Function: Not found" -ForegroundColor Red
        $results.failed++
    }
    $results.total++
    
    Write-Host ""
}

# ═══════════════════════════════════════════════════════════
# PHASE 5: Endpoint Tests (DNS + SSL + Health)
# ═══════════════════════════════════════════════════════════

Write-Host "🌐 PHASE 5: Endpoint Tests" -ForegroundColor Yellow
Write-Host ""

$endpoints = @{
    "rest-api"      = @{url="api.$Domain"; path="/api/healthz"}
    "crm-admin"     = @{url="admin.$Domain"; path="/api/health"}
    "crm-client"    = @{url="app.$Domain"; path="/api/health"}
    "mt5-sockets"   = @{url="ws.$Domain"; path="/healthz"}
    "notification"  = @{url="notifications.$Domain"; path="/healthz"}
    "mt5-manager"   = @{url="mt5.$Domain"; path="/healthz"}
}

foreach ($svc in $endpoints.Keys) {
    $url = $endpoints[$svc].url
    $path = $endpoints[$svc].path
    $fullUrl = "https://$url$path"
    
    Write-Host "Testing $svc endpoint..." -ForegroundColor White
    Write-Host "  URL: $fullUrl" -ForegroundColor Gray
    
    # DNS test
    try {
        $dns = Resolve-DnsName -Name $url -ErrorAction Stop
        Write-Host "  ✅ DNS: Resolves" -ForegroundColor Green
        $results.passed++
    } catch {
        Write-Host "  ❌ DNS: Not found" -ForegroundColor Red
        $results.failed++
    }
    $results.total++
    
    # HTTPS test
    try {
        $response = Invoke-WebRequest -Uri $fullUrl -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        if ($response.StatusCode -eq 200) {
            Write-Host "  ✅ HTTPS: OK (Status: $($response.StatusCode))" -ForegroundColor Green
            $results.passed++
        } else {
            Write-Host "  ⚠️  HTTPS: Unexpected status ($($response.StatusCode))" -ForegroundColor Yellow
            $results.failed++
        }
    } catch {
        Write-Host "  ❌ HTTPS: Failed - $($_.Exception.Message)" -ForegroundColor Red
        $results.failed++
    }
    $results.total++
    
    Write-Host ""
}

# ═══════════════════════════════════════════════════════════
# SUMMARY
# ═══════════════════════════════════════════════════════════

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " TEST SUMMARY" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

$passRate = [math]::Round(($results.passed / $results.total) * 100, 1)

Write-Host "Total Tests:  $($results.total)" -ForegroundColor White
Write-Host "Passed:       $($results.passed)" -ForegroundColor Green
Write-Host "Failed:       $($results.failed)" -ForegroundColor Red
Write-Host "Pass Rate:    $passRate%" -ForegroundColor $(if ($passRate -ge 90) { "Green" } elseif ($passRate -ge 70) { "Yellow" } else { "Red" })
Write-Host ""

if ($results.failed -eq 0) {
    Write-Host "🎉 ALL TESTS PASSED!" -ForegroundColor Green
    Write-Host "✅ Deployment is healthy and ready to use" -ForegroundColor Green
} elseif ($passRate -ge 70) {
    Write-Host "⚠️  SOME TESTS FAILED" -ForegroundColor Yellow
    Write-Host "Review failed tests above and troubleshoot" -ForegroundColor Yellow
} else {
    Write-Host "❌ MANY TESTS FAILED" -ForegroundColor Red
    Write-Host "Review infrastructure and fix issues before proceeding" -ForegroundColor Red
}

Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan

if (-not ($Init -or $Plan -or $Apply -or $Destroy -or $Output)) {
    Write-Host ""
    Write-Host "💡 TIP: Run with flags to manage deployment:" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  .\deploy.ps1 -Init    # Initialize Terraform" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Plan    # Review changes" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Apply   # Deploy everything" -ForegroundColor White
    Write-Host "  .\deploy.ps1 -Output  # Show outputs" -ForegroundColor White
    Write-Host ""
}


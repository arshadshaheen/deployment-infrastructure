# DNS Configuration Guide - External DNS Providers

**For clients using Cloudflare, GoDaddy, Namecheap, or any other DNS provider**  
**NOT using AWS Route53**

---

## 🎯 Overview

Since clients manage their own DNS (not using AWS Route53), you need to:

1. **Create SSL certificate in AWS ACM** (Terraform does this)
2. **Validate certificate via DNS records** (Manual step)
3. **Point your domains to AWS Load Balancer** (Manual step)

---

## Step 1: Deploy Infrastructure & Get DNS Records

### 1.1 Deploy Terraform

```powershell
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\clientA-production

.\deploy.ps1 -Apply
```

### 1.2 Get Required DNS Records

```powershell
# After Terraform completes, get the outputs
terraform output dns_configuration_guide

# You'll see:
# - alb_dns_name: The ALB DNS to point your domains to
# - acm_certificate_validation_records: DNS records for SSL validation
```

**Example Output:**
```
alb_dns_name = "clientA-production-alb-123456789.ap-southeast-1.elb.amazonaws.com"

acm_certificate_validation_records = {
  "*.clientA.naqdi.com" = {
    name  = "_abc123def.clientA.naqdi.com"
    type  = "CNAME"
    value = "_xyz789ghi.acm-validations.aws."
  }
}
```

---

## Step 2: Configure DNS in Your Provider

### Option A: Cloudflare ⭐ (Most Common)

#### 2.1 SSL Validation Record

1. Log in to **Cloudflare Dashboard**: https://dash.cloudflare.com/
2. Select your domain (e.g., `clientA.naqdi.com`)
3. Go to **DNS** tab
4. Click **Add record**

```
Type: CNAME
Name: _abc123def            (from Terraform output)
Target: _xyz789ghi.acm-validations.aws.  (from Terraform output)
Proxy status: DNS only (GREY CLOUD ⚠️ IMPORTANT!)
TTL: Auto
```

Click **Save**

#### 2.2 Service CNAME Records

Add CNAME for each service (all point to same ALB):

**For production:**
```
Type: CNAME | Name: api              | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: admin            | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: app              | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: ws               | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: notifications    | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: mt5              | Target: ALB DNS | Proxy: DNS only (GREY)
```

**For staging:**
```
Type: CNAME | Name: staging-api      | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: staging-admin    | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: staging-app      | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: staging-ws       | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: staging-notifications | Target: ALB DNS | Proxy: DNS only (GREY)
Type: CNAME | Name: staging-mt5      | Target: ALB DNS | Proxy: DNS only (GREY)
```

**⚠️ CRITICAL: Disable Cloudflare Proxy (Orange Cloud → Grey Cloud)**

**Why?**
```
If orange cloud (proxied):
├─ Cloudflare proxies traffic
├─ Your AWS ACM certificate won't be used
├─ SSL errors will occur
└─ ❌ Won't work!

If grey cloud (DNS only):
├─ Direct connection to AWS ALB
├─ AWS ACM certificate used
├─ SSL works perfectly
└─ ✅ Works!
```

---

### Option B: GoDaddy

#### 2.1 SSL Validation Record

1. Log in to **GoDaddy**: https://dcc.godaddy.com/control/dns
2. Select your domain
3. Click **Add** under DNS Records

```
Type: CNAME
Name: _abc123def
Value: _xyz789ghi.acm-validations.aws.
TTL: 600 (default)
```

Click **Save**

#### 2.2 Service CNAME Records

```
Type: CNAME
Name: api (or staging-api)
Value: clientA-production-alb-123456.ap-southeast-1.elb.amazonaws.com
TTL: 600
```

**Repeat for all 6 services.**

---

### Option C: Namecheap

#### 2.1 SSL Validation Record

1. Log in to **Namecheap**: https://ap.www.namecheap.com/
2. Go to **Domain List** → **Manage**
3. Click **Advanced DNS**

```
Type: CNAME Record
Host: _abc123def
Value: _xyz789ghi.acm-validations.aws.
TTL: Automatic
```

#### 2.2 Service CNAME Records

```
Type: CNAME Record
Host: api (or staging-api)
Value: clientA-production-alb-123456.ap-southeast-1.elb.amazonaws.com
TTL: Automatic
```

**Repeat for all 6 services.**

---

### Option D: Google Domains

1. Go to **Google Domains**: https://domains.google.com/
2. Click **Manage** next to your domain
3. Go to **DNS** tab
4. Scroll to **Custom resource records**

```
Name: _abc123def
Type: CNAME
TTL: 1H
Data: _xyz789ghi.acm-validations.aws.
```

**Repeat for service CNAMEs.**

---

## Step 3: Wait for SSL Validation

### 3.1 Check Certificate Status (PowerShell)

```powershell
# Get certificate ARN from Terraform
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\clientA-production

$CERT_ARN = terraform output -raw acm_certificate_arn

# Check status
aws acm describe-certificate --certificate-arn $CERT_ARN --region ap-southeast-1 --query 'Certificate.Status'

# Look for: "ISSUED"
```

**Time:** Usually 5-30 minutes after adding DNS records

### 3.2 Monitor Validation (Windows)

```powershell
# Check every 60 seconds
while ($true) {
    $status = aws acm describe-certificate --certificate-arn $CERT_ARN --region ap-southeast-1 --query 'Certificate.Status' --output text
    Write-Host "Certificate Status: $status" -ForegroundColor $(if($status -eq "ISSUED"){"Green"}else{"Yellow"})
    if ($status -eq "ISSUED") { break }
    Start-Sleep -Seconds 60
}

Write-Host "✅ Certificate validated!" -ForegroundColor Green
```

---

## Step 4: Verify DNS Propagation

### 4.1 Check DNS Resolution (PowerShell)

```powershell
# Test each service DNS
$services = @("api", "admin", "app", "ws", "notifications", "mt5")
$domain = "clientA.naqdi.com"

foreach ($svc in $services) {
    $hostname = "$svc.$domain"
    Write-Host "Testing: $hostname"
    
    try {
        $result = Resolve-DnsName -Name $hostname -Type CNAME
        Write-Host "  ✅ DNS: OK - $($result.NameHost)" -ForegroundColor Green
    } catch {
        Write-Host "  ❌ DNS: Not found" -ForegroundColor Red
    }
}
```

### 4.2 Verify with Online Tools

- Use **https://dnschecker.org/** to check global propagation
- All regions should show correct CNAME to ALB

---

## Step 5: Test SSL Certificate & Endpoints

### 5.1 Test HTTPS Endpoints (PowerShell)

```powershell
# Test each service
$endpoints = @{
    "api"           = "/api/healthz"
    "admin"         = "/api/health"
    "app"           = "/api/health"
    "ws"            = "/healthz"
    "notifications" = "/healthz"
    "mt5"           = "/healthz"
}

foreach ($svc in $endpoints.Keys) {
    $url = "https://$svc.clientA.naqdi.com$($endpoints[$svc])"
    
    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10
        if ($response.StatusCode -eq 200) {
            Write-Host "✅ $svc - OK" -ForegroundColor Green
        }
    } catch {
        Write-Host "❌ $svc - Failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}
```

---

## 🔧 Troubleshooting

### Issue 1: SSL Certificate Stuck "Pending Validation"

**Cause:** DNS validation record not added or incorrect

**Solution (PowerShell):**
```powershell
# 1. Get validation records again
terraform output acm_certificate_validation_records

# 2. Verify DNS record exists
Resolve-DnsName -Name "_abc123def.clientA.naqdi.com" -Type CNAME

# 3. Check exact values match (AWS is strict!)
# 4. Wait up to 30 minutes for DNS propagation
```

---

### Issue 2: DNS Not Resolving

**Cause:** CNAME not added or not propagated

**Solution (PowerShell):**
```powershell
# Check DNS
Resolve-DnsName -Name "api.clientA.naqdi.com" -Type CNAME

# If not found:
# 1. Verify record added in DNS provider
# 2. Check for typos in subdomain
# 3. Wait 5-60 minutes for propagation

# Force DNS refresh with Google DNS
Resolve-DnsName -Name "api.clientA.naqdi.com" -Server 8.8.8.8
```

---

### Issue 3: ⚠️ Cloudflare Proxy Issues (MOST COMMON!)

**Symptom:** SSL errors even though cert is valid

**Cause:** Cloudflare proxy enabled (orange cloud)

**Solution:**
1. Go to Cloudflare DNS
2. Click on each CNAME record
3. Click **orange cloud** to make it **grey**
4. Save
5. Wait 5 minutes
6. Test again

**Visual Guide:**
```
❌ WRONG:  [🟠] api   CNAME   alb-dns.amazonaws.com
✅ CORRECT: [⚪] api   CNAME   alb-dns.amazonaws.com
            ↑ Grey cloud (DNS only)
```

---

### Issue 4: Works on HTTP but not HTTPS

**Cause:** SSL certificate not validated yet

**Solution:**
```powershell
# Check certificate status
aws acm describe-certificate --certificate-arn $CERT_ARN --region ap-southeast-1

# If Status != "ISSUED":
# - Verify DNS validation record is correct
# - Wait for validation (up to 30 minutes)

# If Status == "ISSUED" but still not working:
# - Check ALB listener has correct certificate
# - Verify security group allows 443
```

---

## 📋 Complete Cloudflare Configuration Example

### Domain: clientA.naqdi.com

**Step-by-Step:**

1. **SSL Validation (1 record):**
```
Type: CNAME
Name: _1a2b3c4d5e6f7g8h9i0j
Content: _k1l2m3n4o5p6q7r8s9t0.acm-validations.aws.
Proxy: 🔘 DNS only (GREY)
TTL: Auto
```

2. **Production Services (6 records):**
```
Name: api             → ALB DNS | Proxy: GREY
Name: admin           → ALB DNS | Proxy: GREY
Name: app             → ALB DNS | Proxy: GREY
Name: ws              → ALB DNS | Proxy: GREY
Name: notifications   → ALB DNS | Proxy: GREY
Name: mt5             → ALB DNS | Proxy: GREY
```

3. **Staging Services (6 records):**
```
Name: staging-api     → ALB DNS | Proxy: GREY
Name: staging-admin   → ALB DNS | Proxy: GREY
Name: staging-app     → ALB DNS | Proxy: GREY
Name: staging-ws      → ALB DNS | Proxy: GREY
Name: staging-notifications → ALB DNS | Proxy: GREY
Name: staging-mt5     → ALB DNS | Proxy: GREY
```

### Cloudflare Settings

**SSL/TLS Tab:**
- Encryption mode: **Full** (not Flexible, not Full (strict))
- Always Use HTTPS: **On**
- Minimum TLS Version: **TLS 1.2**

**DNS Tab:**
- All CNAMEs: **DNS only** (grey cloud)
- DNSSEC: **Enabled** (recommended)

---

## 🚀 Quick Setup Script (PowerShell)

Save as `configure-dns.ps1`:

```powershell
# Get DNS configuration from Terraform
param(
    [Parameter(Mandatory=$true)]
    [string]$TenantPath  # e.g., "clientA-production"
)

cd "C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\$TenantPath"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " DNS CONFIGURATION GUIDE" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Get ALB DNS
$ALB_DNS = terraform output -raw alb_dns_name
Write-Host "📍 Point all your CNAMEs to:" -ForegroundColor Yellow
Write-Host "   $ALB_DNS" -ForegroundColor White
Write-Host ""

# Get SSL validation
Write-Host "🔐 SSL VALIDATION RECORD (Add this first):" -ForegroundColor Yellow
terraform output -json acm_certificate_validation_records | ConvertFrom-Json | ForEach-Object {
    $_.PSObject.Properties | ForEach-Object {
        Write-Host "   Type: CNAME" -ForegroundColor White
        Write-Host "   Name: $($_.Value.name)" -ForegroundColor White
        Write-Host "   Value: $($_.Value.value)" -ForegroundColor White
    }
}
Write-Host ""

# Service endpoints
Write-Host "🌐 SERVICE CNAME RECORDS (Add after SSL validates):" -ForegroundColor Yellow
terraform output -json service_endpoints | ConvertFrom-Json | ForEach-Object {
    $_.PSObject.Properties | ForEach-Object {
        $hostname = ([System.Uri]$_.Value).Host
        Write-Host "   $hostname → $ALB_DNS" -ForegroundColor White
    }
}

Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "⚠️  CLOUDFLARE USERS: Disable proxy (grey cloud, NOT orange)" -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
```

**Usage:**
```powershell
.\configure-dns.ps1 -TenantPath "clientA-production"
```

---

## 📋 DNS Configuration Checklist

### Pre-Configuration

- [ ] Terraform infrastructure deployed successfully
- [ ] Have access to client's DNS provider
- [ ] Terraform outputs saved
- [ ] ALB DNS name noted
- [ ] SSL validation records noted

### SSL Validation (Step 1)

- [ ] Add CNAME record for SSL validation
- [ ] Verify record added correctly (no typos!)
- [ ] Wait for DNS propagation (5-30 minutes)
- [ ] Check ACM certificate status = "ISSUED"

### Service DNS Records (Step 2)

- [ ] Add CNAME for all 6 services
- [ ] All point to ALB DNS
- [ ] Verify records added correctly
- [ ] Wait for DNS propagation (5-60 minutes)

### Cloudflare-Specific (IMPORTANT!)

- [ ] **Disable proxy for ALL service CNAMEs** (grey cloud)
- [ ] SSL/TLS mode set to "Full"
- [ ] Verify DNS-only mode active
- [ ] Check firewall rules allow AWS IPs (if any)

### Verification (Step 3)

- [ ] DNS resolves to ALB for all services
- [ ] `curl https://...` works for all services
- [ ] SSL certificate valid (no warnings)
- [ ] All health checks return 200 OK

---

## ⏱️ Time Estimates

| Step | Time | Notes |
|------|------|-------|
| Add DNS records | 5-10 min | Quick in DNS provider |
| SSL validation wait | 5-30 min | AWS ACM validates |
| DNS propagation | 5-60 min | Global DNS update |
| **Total** | **15-100 min** | Usually ~30 min |

**Typical:** 20-40 minutes total

---

## 🎓 Common DNS Providers

| Provider | DNS Management URL | Notes |
|----------|-------------------|-------|
| **Cloudflare** | https://dash.cloudflare.com/ | Most common, **disable proxy!** |
| **GoDaddy** | https://dcc.godaddy.com/control/dns | Straightforward |
| **Namecheap** | https://ap.www.namecheap.com/ | Advanced DNS tab |
| **Google Domains** | https://domains.google.com/ | Clean interface |
| **Route53** | ❌ Not used | Clients manage own DNS |

---

## ✅ Verification Commands (PowerShell)

### Check DNS Resolution

```powershell
# Test all services
$domain = "clientA.naqdi.com"
@("api", "admin", "app", "ws", "notifications", "mt5") | ForEach-Object {
    $hostname = "$_.$domain"
    Write-Host "Testing $hostname..."
    
    try {
        $dns = Resolve-DnsName -Name $hostname -Type CNAME -ErrorAction Stop
        Write-Host "  ✅ Resolves to: $($dns.NameHost)" -ForegroundColor Green
    } catch {
        Write-Host "  ❌ Not found" -ForegroundColor Red
    }
}
```

### Test HTTPS Endpoints

```powershell
# Test all endpoints
$domain = "clientA.naqdi.com"
$endpoints = @{
    "api"           = "/api/healthz"
    "admin"         = "/api/health"
    "app"           = "/api/health"
    "ws"            = "/healthz"
    "notifications" = "/healthz"
    "mt5"           = "/healthz"
}

foreach ($svc in $endpoints.Keys) {
    $url = "https://$svc.$domain$($endpoints[$svc])"
    
    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        Write-Host "✅ $svc - OK (Status: $($response.StatusCode))" -ForegroundColor Green
    } catch {
        Write-Host "❌ $svc - Failed" -ForegroundColor Red
    }
}
```

---

## 📞 Support

### DNS Issues
- **Check propagation:** https://dnschecker.org/
- **Test with Google DNS:** `Resolve-DnsName -Server 8.8.8.8`
- **Contact DNS provider support**

### SSL Issues
- **AWS ACM Docs:** https://docs.aws.amazon.com/acm/
- **Check validation:** AWS Console → Certificate Manager
- **Ensure exact DNS record match** (no extra spaces!)

---

**Last Updated:** November 3, 2025  
**Applies To:** All hybrid deployment environments using external DNS



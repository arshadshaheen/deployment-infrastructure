# DNS Setup Checklist

**Use this checklist when configuring DNS for a new client/environment**  
**For external DNS providers (Cloudflare, GoDaddy, etc.)**

---

## 📋 Pre-Configuration

- [ ] Terraform infrastructure deployed successfully
- [ ] Have access to client's DNS provider (Cloudflare, GoDaddy, etc.)
- [ ] Terraform outputs saved/accessible
- [ ] ALB DNS name noted from outputs
- [ ] SSL validation records noted from outputs

---

## Step 1: Get Information from Terraform

```powershell
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\<tenant>

# Get all required information
terraform output | Out-File dns-config.txt

# Specific outputs needed:
terraform output alb_dns_name
terraform output acm_certificate_validation_records
terraform output dns_configuration_guide
```

**Save this information!**

---

## Step 2: Configure DNS Provider

### For Cloudflare ✅

- [ ] Log in to Cloudflare dashboard
- [ ] Select correct domain
- [ ] Go to **DNS** tab

**Add SSL Validation Record:**
- [ ] Click "Add record"
- [ ] Type: `CNAME`
- [ ] Name: `_abc123...` (from Terraform output)
- [ ] Content: `_xyz789.acm-validations.aws.` (from Terraform output)
- [ ] Proxy status: **DNS only** (GREY CLOUD ⚠️ CRITICAL!)
- [ ] TTL: Auto
- [ ] Click **Save**

**Add Service CNAMEs (6 records per environment):**

**Production:**
- [ ] `api` → ALB DNS | Proxy: **OFF** (grey cloud)
- [ ] `admin` → ALB DNS | Proxy: **OFF**
- [ ] `app` → ALB DNS | Proxy: **OFF**
- [ ] `ws` → ALB DNS | Proxy: **OFF**
- [ ] `notifications` → ALB DNS | Proxy: **OFF**
- [ ] `mt5` → ALB DNS | Proxy: **OFF**

**Staging:**
- [ ] `staging-api` → ALB DNS | Proxy: **OFF**
- [ ] `staging-admin` → ALB DNS | Proxy: **OFF**
- [ ] `staging-app` → ALB DNS | Proxy: **OFF**
- [ ] `staging-ws` → ALB DNS | Proxy: **OFF**
- [ ] `staging-notifications` → ALB DNS | Proxy: **OFF**
- [ ] `staging-mt5` → ALB DNS | Proxy: **OFF**

**Verify Cloudflare Settings:**
- [ ] SSL/TLS mode set to "Full"
- [ ] All service CNAMEs have **grey cloud** (NOT orange!)
- [ ] DNS records saved

---

### For GoDaddy ✅

- [ ] Log in to GoDaddy
- [ ] Go to **My Products** → **DNS**
- [ ] Click "Add" under DNS Records

**Add SSL Validation Record:**
- [ ] Type: `CNAME`
- [ ] Name: `_abc123...`
- [ ] Value: `_xyz789.acm-validations.aws.`
- [ ] TTL: 600
- [ ] Click **Save**

**Add Service CNAMEs (6 records):**
- [ ] Service CNAMEs added (all point to ALB DNS)
- [ ] TTL: 600 for all

---

### For Other Providers ✅

- [ ] Access DNS management panel
- [ ] Add validation CNAME (1 record)
- [ ] Add service CNAMEs (6 records per environment)
- [ ] Save all changes

---

## Step 3: Wait for SSL Validation

### Monitor Certificate Status (PowerShell)

```powershell
# Get certificate ARN
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\<tenant>

$CERT_ARN = terraform output -raw acm_certificate_arn

# Check status
aws acm describe-certificate --certificate-arn $CERT_ARN --region <region> --query 'Certificate.Status' --output text
```

- [ ] Wait for status: "PENDING_VALIDATION" → "ISSUED"
- [ ] Time: Usually 5-30 minutes
- [ ] If stuck > 30 min, verify DNS records are correct

**Monitor loop:**
```powershell
while ($true) {
    $status = aws acm describe-certificate --certificate-arn $CERT_ARN --region ap-southeast-1 --query 'Certificate.Status' --output text
    Write-Host "Status: $status" -ForegroundColor $(if($status -eq "ISSUED"){"Green"}else{"Yellow"})
    if ($status -eq "ISSUED") { break }
    Start-Sleep -Seconds 60
}
```

---

## Step 4: Verify DNS Propagation

### Test DNS Resolution (PowerShell)

```powershell
# Test each service
$services = @("api", "admin", "app", "ws", "notifications", "mt5")
$domain = "clientA.naqdi.com"

foreach ($svc in $services) {
    Resolve-DnsName -Name "$svc.$domain" -Type CNAME
}
```

- [ ] All DNS queries return ALB DNS
- [ ] Test from multiple DNS servers (8.8.8.8, 1.1.1.1)
- [ ] Check from different locations if possible

### Verify with Online Tools

- [ ] Use **https://dnschecker.org/** to check global propagation
- [ ] All regions showing correct CNAME to ALB

---

## Step 5: Test Endpoints

### Test HTTPS Endpoints (PowerShell)

```powershell
# Test each service
$domain = "clientA.naqdi.com"

@("api", "admin", "app", "ws", "notifications", "mt5") | ForEach-Object {
    $url = "https://$_.$domain/api/healthz"  # Adjust path per service
    
    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10
        Write-Host "✅ $_ - OK ($($response.StatusCode))" -ForegroundColor Green
    } catch {
        Write-Host "❌ $_ - Failed" -ForegroundColor Red
    }
}
```

- [ ] All services return 200 OK (or appropriate status)
- [ ] All use valid HTTPS (no SSL warnings)
- [ ] Response times reasonable (<2s)

---

## 🔧 Troubleshooting Checklist

### SSL Certificate Stuck "Pending"

- [ ] DNS validation record added correctly?
- [ ] Exact match (no typos, no extra spaces)?
- [ ] Using CNAME type (not TXT or A)?
- [ ] DNS propagated? (check with `Resolve-DnsName`)
- [ ] Waited at least 30 minutes?

---

### DNS Not Resolving

- [ ] CNAME record added to DNS provider?
- [ ] Pointing to correct ALB DNS?
- [ ] TTL expired and propagated?
- [ ] No typos in subdomain name?
- [ ] Checked with online DNS checker?

---

### Cloudflare Proxy Issues ⚠️

- [ ] **Proxy disabled?** (Grey cloud, NOT orange!)
- [ ] SSL mode set to "Full"?
- [ ] Waited 5 minutes after changing proxy setting?
- [ ] Cleared browser cache?

---

## ✅ Completion Checklist

- [ ] SSL validation record added to DNS
- [ ] 6 service CNAME records added (production or staging)
- [ ] **Cloudflare proxy disabled** (if using Cloudflare) ⚠️
- [ ] SSL certificate status = "ISSUED"
- [ ] DNS resolves to ALB for all services
- [ ] All HTTPS endpoints responding
- [ ] No SSL warnings in browser
- [ ] Services deployed and healthy
- [ ] Documented in client records

---

## 📧 Client Communication Template

**Email to send to client:**

```
Subject: DNS Configuration Required - [Environment] Deployment

Hi [Client Name],

Your infrastructure has been deployed to AWS. We need your help with DNS configuration.

Please add these DNS records in your DNS provider ([Cloudflare/GoDaddy/etc.]):

1. SSL Validation Record (1 CNAME):
   Type: CNAME
   Name: [from Terraform output]
   Value: [from Terraform output]

2. Service Records (6 CNAMEs):
   All point to: [ALB DNS from Terraform output]
   
   - api.[yourdomain.com]
   - admin.[yourdomain.com]
   - app.[yourdomain.com]
   - ws.[yourdomain.com]
   - notifications.[yourdomain.com]
   - mt5.[yourdomain.com]

⚠️ IMPORTANT for Cloudflare users:
- Disable proxy (click orange cloud to make it grey)
- Set SSL mode to "Full"

After adding records:
- SSL will validate in 5-30 minutes
- Services will be accessible via HTTPS
- We'll verify and confirm

Please let us know when records are added!

Best regards,
DevOps Team
```

---

## 🎯 Per-Environment Checklists

### Internal (Dev + QA)

- [ ] SSL validation for `*.yourcompany.com`
- [ ] 6 CNAMEs for dev (`dev-api`, `dev-admin`, etc.)
- [ ] 6 CNAMEs for qa (`qa-api`, `qa-admin`, etc.)
- [ ] Total: 13 DNS records

### Client Staging

- [ ] SSL validation for `*.clientA.naqdi.com`
- [ ] 6 CNAMEs for staging (`staging-api`, `staging-admin`, etc.)
- [ ] Total: 7 DNS records

### Client Production

- [ ] SSL validation for `*.clientA.naqdi.com`
- [ ] 6 CNAMEs for production (`api`, `admin`, etc.)
- [ ] Total: 7 DNS records

---

## 🚀 Quick Reference

### Get DNS Info

```powershell
cd infra-terraform\tenants\<tenant>
terraform output dns_configuration_guide
```

### Check Certificate

```powershell
aws acm describe-certificate --certificate-arn <ARN> --region <region>
```

### Test DNS

```powershell
Resolve-DnsName -Name api.clientA.naqdi.com -Type CNAME
```

### Test HTTPS

```powershell
Invoke-WebRequest -Uri https://api.clientA.naqdi.com/api/healthz
```

---

**Last Updated:** November 3, 2025  
**Use For:** Every new client/environment deployment  
**Critical:** ⚠️ Disable Cloudflare proxy for all service CNAMEs!



# 🐳 Docker-Based Deployment Setup for Client-A

**Complete guide to enable and verify Docker deployment for Client-A Production**

---

## ✅ **Good News: Docker is Already Enabled!**

Docker is the **default and only** deployment method for Client-A. All services run as Docker containers on:
- ☁️ **Fargate** (6 critical services)
- 💻 **EC2 Spot** (1 batch service)  
- λ **Lambda** (2 background services)

---

## 🎯 Quick Start (3 Steps)

### Step 1: Deploy Infrastructure (Creates ECR Repositories)

```powershell
# Navigate to Client-A production directory
cd C:\10-Projects\gateso\10-deployment-infrastructure\deployment-strategies\aws\infra-terraform\tenants\clientA-production

# Initialize Terraform
terraform init

# Review what will be created (includes 9 ECR repositories)
terraform plan

# Deploy infrastructure
terraform apply
```

**This creates:**
- ✅ 9 ECR repositories (one per service)
- ✅ ECS clusters (Fargate + EC2 Spot)
- ✅ Lambda functions
- ✅ All networking and security

**Time:** 15-20 minutes

---

### Step 2: Verify ECR Repositories Created

```powershell
# Get ECR repository URLs
terraform output ecr_repositories

# Or check via AWS CLI
aws ecr describe-repositories `
  --query 'repositories[?starts_with(repositoryName, `clientA-production`)].repositoryName' `
  --region ap-southeast-1
```

**Expected Output:**
```
clientA-production-rest-api
clientA-production-crm-admin
clientA-production-crm-client
clientA-production-mt5-sockets-service
clientA-production-notification-microservice
clientA-production-mt5-manager-microservice
clientA-production-mt5-history-microservice
clientA-production-mail-microservice
clientA-production-mail-microservice-cron
```

---

### Step 3: Build & Push Docker Images

#### Option A: Automated (GitHub Actions) ⭐ RECOMMENDED

**Setup GitHub Actions:**

1. **Add GitHub Secrets** (for each service repository):
   ```
   AWS_ROLE_ARN          → IAM role ARN for GitHub Actions
   AWS_REGION           → ap-southeast-1
   SLACK_WEBHOOK_URL    → (optional) Slack notifications
   ```

2. **Use Hybrid Deployment Workflow:**
   - Copy `shared/github-actions/hybrid-deploy.yml` to each service's `.github/workflows/` directory
   - Or use existing service-specific workflows

3. **Push to Production Branch:**
   ```powershell
   # For each service repository
   git checkout production-clientA
   git push origin production-clientA
   ```

   **GitHub Actions will automatically:**
   - ✅ Build Docker image
   - ✅ Push to ECR
   - ✅ Deploy to appropriate platform (Fargate/EC2/Lambda)

#### Option B: Manual Build & Push

**For each service (example: rest-api):**

```powershell
# 1. Get ECR login token
$ECR_REGISTRY = "YOUR_ACCOUNT_ID.dkr.ecr.ap-southeast-1.amazonaws.com"
aws ecr get-login-password --region ap-southeast-1 | `
  docker login --username AWS --password-stdin $ECR_REGISTRY

# 2. Navigate to service directory
cd C:\10-Projects\gateso\rest-api

# 3. Build Docker image
docker build -f Dockerfile.production `
  -t $ECR_REGISTRY/clientA-production-rest-api:latest `
  -t $ECR_REGISTRY/clientA-production-rest-api:$(git rev-parse --short HEAD) `
  .

# 4. Push to ECR
docker push $ECR_REGISTRY/clientA-production-rest-api:latest
docker push $ECR_REGISTRY/clientA-production-rest-api:$(git rev-parse --short HEAD)

# 5. Update ECS service (if not using GitHub Actions)
aws ecs update-service `
  --cluster clientA-production-fargate `
  --service clientA-production-fargate-rest-api `
  --force-new-deployment `
  --region ap-southeast-1
```

**Repeat for all 9 services:**
- rest-api
- crm-admin
- crm-client
- mt5-sockets-service
- notification-microservice
- mt5-manager-microservice
- mt5-history-microservice
- mail-microservice
- mail-microservice-cron

---

## 📋 Complete Setup Checklist

### Infrastructure Setup

- [ ] Terraform initialized (`terraform init`)
- [ ] Infrastructure deployed (`terraform apply`)
- [ ] ECR repositories created (9 total)
- [ ] ECS clusters created (Fargate + EC2 Spot)
- [ ] Lambda functions created (2 total)
- [ ] ALB and networking configured
- [ ] DNS records configured (see DNS-CONFIGURATION-GUIDE.md)

### Docker Setup

- [ ] Dockerfiles exist in each service repository
  - [ ] `rest-api/Dockerfile.production` or `Dockerfile`
  - [ ] `crm-admin/Dockerfile.production` or `Dockerfile`
  - [ ] `crm-client/Dockerfile.production` or `Dockerfile`
  - [ ] `mt5-sockets-service/Dockerfile.production` or `Dockerfile`
  - [ ] `notification-microservice/Dockerfile.production` or `Dockerfile`
  - [ ] `mt5-manager-microservice/Dockerfile.production` or `Dockerfile`
  - [ ] `mt5-history-microservice/Dockerfile.production` or `Dockerfile`
  - [ ] `mail-microservice/Dockerfile.production` or `Dockerfile`
  - [ ] `mail-microservice-cron/Dockerfile.production` or `Dockerfile`

### CI/CD Setup

- [ ] GitHub Actions workflows configured
- [ ] GitHub Secrets added (AWS_ROLE_ARN, AWS_REGION)
- [ ] Test deployment successful
- [ ] Slack notifications working (optional)

### Verification

- [ ] Docker images pushed to ECR
- [ ] ECS services running with Docker images
- [ ] Health checks passing
- [ ] Services accessible via DNS

---

## 🔍 Verify Docker Deployment

### Check ECR Images

```powershell
# List all images in ECR
aws ecr list-images `
  --repository-name clientA-production-rest-api `
  --region ap-southeast-1

# Check image tags
aws ecr describe-images `
  --repository-name clientA-production-rest-api `
  --region ap-southeast-1 `
  --query 'imageDetails[*].imageTags'
```

### Check ECS Task Definitions

```powershell
# Verify Fargate service uses Docker image
aws ecs describe-task-definition `
  --task-definition clientA-production-fargate-rest-api `
  --query 'taskDefinition.containerDefinitions[0].image' `
  --region ap-southeast-1

# Expected output:
# "ACCOUNT_ID.dkr.ecr.ap-southeast-1.amazonaws.com/clientA-production-rest-api:latest"
```

### Check Running Tasks

```powershell
# List running tasks
aws ecs list-tasks `
  --cluster clientA-production-fargate `
  --service-name clientA-production-fargate-rest-api `
  --region ap-southeast-1

# Get task details (includes Docker image)
aws ecs describe-tasks `
  --cluster clientA-production-fargate `
  --tasks TASK_ARN `
  --query 'tasks[0].containers[0].image' `
  --region ap-southeast-1
```

### Check Lambda Functions

```powershell
# Verify Lambda uses container image
aws lambda get-function `
  --function-name clientA-production-lambda-mail-microservice `
  --query 'Code.ImageUri' `
  --region ap-southeast-1

# Expected output:
# "ACCOUNT_ID.dkr.ecr.ap-southeast-1.amazonaws.com/clientA-production-mail-microservice:latest"
```

---

## 🚀 Docker Image Naming Convention

### Format

```
{ACCOUNT_ID}.dkr.ecr.{REGION}.amazonaws.com/{CLIENT}-{ENV}-{SERVICE}:{TAG}
```

### Examples for Client-A Production

```
123456789.dkr.ecr.ap-southeast-1.amazonaws.com/clientA-production-rest-api:latest
123456789.dkr.ecr.ap-southeast-1.amazonaws.com/clientA-production-rest-api:abc123f
123456789.dkr.ecr.ap-southeast-1.amazonaws.com/clientA-production-rest-api:production-clientA
```

### Tags Used

- `latest` → Always points to newest version
- `{git-sha}` → Specific commit (e.g., `abc123f`)
- `production-clientA` → Environment-specific tag
- `v{version}` → Semantic version (optional, e.g., `v1.2.3`)

---

## 📦 Service-Specific Docker Setup

### Fargate Services (6 services)

**Image Location:** ECR repository `clientA-production-{service-name}`

**Deployment:** Blue/Green via CodeDeploy

**Dockerfile Requirements:**
- Multi-stage build (recommended)
- Health check endpoint
- Proper EXPOSE port
- Non-root user (security best practice)

**Example Dockerfile:**
```dockerfile
# Dockerfile.production
FROM node:20-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

FROM node:20-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY . .
EXPOSE 4000
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s \
  CMD node -e "require('http').get('http://localhost:4000/api/healthz', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"
CMD ["node", "dist/main.js"]
```

### EC2 Spot Services (1 service)

**Image Location:** Same ECR repository as Fargate

**Deployment:** Rolling update

**Dockerfile:** Same as Fargate (no changes needed!)

**Service:** `mt5-history-microservice`

### Lambda Services (2 services)

**Image Location:** ECR repository `clientA-production-{service-name}`

**Deployment:** Instant update

**Dockerfile Requirements:**
- Can use same Dockerfile as Fargate/EC2
- OR use Lambda-specific base image

**Option 1: Same Dockerfile (if app supports Lambda events)**
```dockerfile
# Same Dockerfile.production works!
FROM node:20-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
COPY . .
EXPOSE 8080  # Lambda uses port 8080
CMD ["node", "dist/main.js"]
```

**Option 2: Lambda-Specific Dockerfile**
```dockerfile
FROM public.ecr.aws/lambda/nodejs:20
WORKDIR /var/task
COPY dist ./dist
COPY node_modules ./node_modules
CMD ["dist/main.handler"]  # Lambda handler function
```

**Services:**
- `mail-microservice` (SQS triggered)
- `mail-microservice-cron` (EventBridge scheduled)

---

## 🔄 Deployment Workflow

### Automated (GitHub Actions)

```
Developer pushes code
    ↓
GitHub Actions triggered
    ↓
Build Docker Image
    ├─ docker build -f Dockerfile.production
    ├─ Tag with SHA, latest, env-client
    └─ Multi-stage build
    ↓
Push to ECR
    ├─ docker login (ECR)
    ├─ docker push (all tags)
    └─ Image scanning (automatic)
    ↓
Deploy to Platform
    ├─ Fargate → CodeDeploy Blue/Green
    ├─ EC2 Spot → Rolling update
    └─ Lambda → Function update
    ↓
Health Checks
    ├─ ALB health checks (Fargate)
    ├─ ECS health checks (EC2)
    └─ Lambda invocation test
    ↓
Traffic Switch
    └─ Blue/Green or Rolling
```

### Manual Deployment

```powershell
# 1. Build image
docker build -f Dockerfile.production -t service:tag .

# 2. Tag for ECR
docker tag service:tag $ECR_REGISTRY/clientA-production-service:latest

# 3. Push to ECR
docker push $ECR_REGISTRY/clientA-production-service:latest

# 4. Update ECS service
aws ecs update-service `
  --cluster clientA-production-fargate `
  --service clientA-production-fargate-service `
  --force-new-deployment
```

---

## 🛠️ Troubleshooting

### Issue: Docker image not found in ECR

**Solution:**
```powershell
# Verify image exists
aws ecr describe-images `
  --repository-name clientA-production-rest-api `
  --image-ids imageTag=latest

# If missing, rebuild and push
docker build -f Dockerfile.production -t clientA-production-rest-api:latest .
docker tag clientA-production-rest-api:latest $ECR_REGISTRY/clientA-production-rest-api:latest
docker push $ECR_REGISTRY/clientA-production-rest-api:latest
```

### Issue: ECS task fails to pull image

**Solution:**
```powershell
# Check IAM role has ECR permissions
aws iam get-role-policy `
  --role-name clientA-production-ecs-exec-* `
  --policy-name clientA-production-ecs-exec-additional-*

# Verify task execution role can access ECR
# Should include: ecr:GetAuthorizationToken, ecr:BatchGetImage
```

### Issue: Docker build fails

**Common causes:**
- Missing Dockerfile or Dockerfile.production
- Build context issues
- Missing dependencies

**Solution:**
```powershell
# Verify Dockerfile exists
Test-Path Dockerfile.production

# Test build locally
docker build -f Dockerfile.production -t test-build .

# Check build logs
docker build -f Dockerfile.production -t test-build . 2>&1 | Tee-Object build.log
```

### Issue: Image too large

**Solution:**
- Use multi-stage builds
- Use Alpine base images
- Remove dev dependencies
- Use .dockerignore

**Example .dockerignore:**
```
node_modules
.git
.env
*.log
dist
coverage
```

---

## 📊 Docker Image Status Dashboard

### Check All Services

```powershell
# PowerShell script to check all Docker images
$services = @(
  "rest-api",
  "crm-admin",
  "crm-client",
  "mt5-sockets-service",
  "notification-microservice",
  "mt5-manager-microservice",
  "mt5-history-microservice",
  "mail-microservice",
  "mail-microservice-cron"
)

$registry = "YOUR_ACCOUNT_ID.dkr.ecr.ap-southeast-1.amazonaws.com"

foreach ($service in $services) {
  $repo = "clientA-production-$service"
  Write-Host "`nChecking $repo..." -ForegroundColor Cyan
  
  $images = aws ecr describe-images `
    --repository-name $repo `
    --region ap-southeast-1 `
    --query 'imageDetails[*].imageTags' `
    --output json | ConvertFrom-Json
  
  if ($images) {
    Write-Host "  ✅ Images found: $($images.Count)" -ForegroundColor Green
    Write-Host "  Tags: $($images -join ', ')" -ForegroundColor Gray
  } else {
    Write-Host "  ⚠️  No images found" -ForegroundColor Yellow
  }
}
```

---

## ✅ Success Criteria

### Docker Deployment is Working When:

1. ✅ **ECR Repositories:** All 9 repositories exist
2. ✅ **Docker Images:** At least one image per repository
3. ✅ **ECS Tasks:** Tasks running with Docker images
4. ✅ **Health Checks:** All services passing health checks
5. ✅ **DNS:** Services accessible via configured hostnames
6. ✅ **Logs:** CloudWatch logs showing container startup
7. ✅ **CI/CD:** GitHub Actions successfully building/pushing images

### Verification Commands

```powershell
# 1. Check ECR repositories
aws ecr describe-repositories --query 'repositories[?starts_with(repositoryName, `clientA-production`)].repositoryName'

# 2. Check ECS services
aws ecs list-services --cluster clientA-production-fargate

# 3. Check running tasks
aws ecs list-tasks --cluster clientA-production-fargate --service-name clientA-production-fargate-rest-api

# 4. Check task image
aws ecs describe-tasks --cluster clientA-production-fargate --tasks TASK_ARN --query 'tasks[0].containers[0].image'

# 5. Test endpoint
curl https://api.clientA.naqdi.com/api/healthz
```

---

## 📚 Additional Resources

- **Docker Documentation:** [`50-DOCKER-DEPLOYMENT.md`](./50-DOCKER-DEPLOYMENT.md)
- **Client-A Production:** [`infra-terraform/tenants/clientA-production/README.md`](./infra-terraform/tenants/clientA-production/README.md)
- **GitHub Actions:** [`shared/github-actions/hybrid-deploy.yml`](../shared/github-actions/hybrid-deploy.yml)
- **ECR Module:** [`infra-terraform/modules/ecr/`](./infra-terraform/modules/ecr/)

---

## 🎯 Summary

**Docker is already enabled for Client-A!** 

To activate:
1. ✅ Deploy infrastructure (creates ECR repos)
2. ✅ Build Docker images (manual or CI/CD)
3. ✅ Push to ECR
4. ✅ Deploy services (automatic via GitHub Actions or manual)

**All services use Docker containers by default** - no additional configuration needed!

---

**Last Updated:** November 2025  
**Status:** ✅ Docker-enabled by default  
**Next Steps:** Deploy infrastructure → Build images → Verify deployment

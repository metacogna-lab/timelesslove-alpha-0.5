# Deployment Checklist for Timeless Love

This checklist provides step-by-step instructions for deploying the Timeless Love platform to production (AWS Lightsail) and local development.

## Table of Contents

1. [Pre-Deployment](#pre-deployment)
2. [Local Development Setup](#local-development-setup)
3. [Production Deployment (AWS Lightsail)](#production-deployment-aws-lightsail)
4. [Post-Deployment Verification](#post-deployment-verification)
5. [Rollback Procedure](#rollback-procedure)

---

## Pre-Deployment

### 1. Environment Configuration

- [ ] **Review Environment Variables (Unified)**
  - For local development:
    - Copy `backend/env.example` to `backend/.env.local` (backend only)
    - Copy `backend/demo-frontend/env.example` to `backend/demo-frontend/.env.local` (if using Next.js demo)
  - For production (unified deployment):
    - Copy `env.production.example` to `.env.production` at **project root**
    - This file includes both backend and frontend variables
  
- [ ] **Fill in Required Values in `.env.production` (at project root)**
  - **Backend Variables:**
    - `SUPABASE_URL`
    - `SUPABASE_ANON_KEY`
    - `SUPABASE_SERVICE_ROLE_KEY`
    - `SUPABASE_JWT_SECRET`
    - `JWT_SECRET_KEY` (generate with: `openssl rand -hex 32`)
    - `CORS_ORIGINS` (for production: your domain)
    - `ENVIRONMENT=production`
    - `DEBUG=false`
  - **Frontend Variables (Build-time):**
    - `VITE_SUPABASE_URL` (same as `SUPABASE_URL`)
    - `VITE_SUPABASE_ANON_KEY` (same as `SUPABASE_ANON_KEY`)
    - `VITE_API_BASE_URL` (e.g., `https://api.yourdomain.com`)
    - `VITE_API_VERSION=v1`
    - `VITE_ENVIRONMENT=production`
  - **Cloudflare Tunnel:**
    - `CLOUDFLARE_TUNNEL_TOKEN` (optional, for unified tunnel)

- [ ] **Verify JWT Secret Key**
  ```bash
  # Generate strong secret (minimum 32 bytes)
  openssl rand -hex 32
  ```

- [ ] **Validate Environment File**
  ```bash
  # From project root
  cd backend
  ./scripts/pre-deploy-check.sh ../.env.production
  # Or use path relative to project root
  ```

### 2. Database Migrations

- [ ] **Review Migration Files**
  - Verify all migrations exist in `backend/db/migrations/`
  - Check for combined migration file: `_combined_all_migrations.sql`

- [ ] **Apply Migrations to Supabase**
  1. Go to [Supabase Dashboard](https://app.supabase.com)
  2. Select your project
  3. Navigate to **SQL Editor**
  4. Copy contents from `backend/db/migrations/_combined_all_migrations.sql` (or individual migration files)
  5. Paste into SQL Editor
  6. Click **Run**
  7. Verify all migrations applied successfully

- [ ] **Verify Tables Created**
  - `user_profiles`
  - `family_units`
  - `invitations`
  - `memories`
  - `memory_media`
  - `reactions`
  - `comments`
  - `analytics_events`
  - `analytics_metrics`

### 3. Storage Bucket Setup

- [ ] **Create Storage Bucket**
  1. Go to Supabase Dashboard > **Storage**
  2. Click **Create Bucket**
  3. Name: `memories`
  4. Public: **No** (private)
  5. File size limit: 50MB
  6. Click **Create**

- [ ] **Verify RLS Policies**
  - Check that Row Level Security policies are in place
  - Policies should restrict access to family unit members only

### 4. Code Quality Checks

- [ ] **Run Pre-Deployment Script**
  ```bash
  cd backend
  ./scripts/pre-deploy-check.sh .env.production
  ```

- [ ] **Run Unit Tests**
  ```bash
  cd backend
  pytest tests/ -v
  ```

- [ ] **Run Contract Alignment Tests**
  ```bash
  cd backend
  pytest tests/test_contract_alignment.py -v
  ```

- [ ] **Run E2E Flow Tests**
  ```bash
  cd backend
  pytest tests/test_e2e_flows.py -v
  ```

---

## Local Development Setup

### 1. Prerequisites

- [ ] Docker and Docker Compose installed
- [ ] Python 3.11+ installed (if running backend directly)
- [ ] Node.js 18+ installed (if running frontend directly)

### 2. Environment Setup

- [ ] **Backend Environment (Optional - for direct backend development)**
  ```bash
  cd backend
  cp env.example .env.local
  # Edit .env.local with your values
  ```

- [ ] **Frontend Environment (Optional - for direct frontend development)**
  ```bash
  cd frontend
  # Create .env.local if needed for Bun/Vite frontend
  # For demo-frontend (Next.js):
  cd backend/demo-frontend
  cp env.example .env.local
  # Edit .env.local with your values
  ```
  
  **Note**: When using `docker-compose.dev.yml`, environment variables are loaded from:
  - `./backend/.env.local` (for backend service)
  - `./frontend/.env.local` (for frontend service, if it exists)

### 3. Start Services with Docker Compose

- [ ] **Start Unified Development Stack**
  ```bash
  # From project root (timelesslove-alpha/)
  docker compose -f docker-compose.dev.yml up -d --build
  ```
  
  **Note**: The unified `docker-compose.dev.yml` includes:
  - Backend service (FastAPI on port 8000)
  - Frontend service (Bun/Vite on port 3000)
  - Both services share the `timelesslove-network` network

- [ ] **Verify Services Running**
  ```bash
  # Check container status
  docker compose -f docker-compose.dev.yml ps
  
  # View logs
  docker compose -f docker-compose.dev.yml logs -f
  
  # Test endpoints
  curl http://localhost:8000/health  # Backend
  curl http://localhost:3000/         # Frontend
  ```
  
  - Backend: http://localhost:8000/health
  - Frontend: http://localhost:3000
  - API Docs: http://localhost:8000/docs

### 4. Verify Local Development

- [ ] **Test Backend Health**
  ```bash
  curl http://localhost:8000/health
  # Expected: {"status":"healthy"}
  ```

- [ ] **Test API Endpoints**
  - Register an adult user
  - Login and receive tokens
  - Create a memory
  - View feed

---

## Production Deployment (AWS Lightsail)

### 1. Prerequisites

- [ ] AWS account with Lightsail access
- [ ] Cloudflare account with domain configured
- [ ] SSH access to Lightsail instance
- [ ] Git repository access

### 2. Lightsail Instance Setup

- [ ] **Create Lightsail Instance**
  1. Go to [AWS Lightsail Console](https://lightsail.aws.amazon.com/)
  2. Click **Create instance**
  3. Platform: Linux/Unix → Ubuntu 22.04 LTS
  4. Instance plan: $10/month (2 GB RAM, 1 vCPU, 60 GB SSD)
  5. Name: `timeless-love-api`
  6. Click **Create instance**

- [ ] **Attach Static IP** (Optional but recommended)
  1. Go to **Networking** tab
  2. Click **Create static IP**
  3. Select instance
  4. Name: `timeless-love-api-static-ip`
  5. Click **Create**

### 3. Instance Configuration

- [ ] **Connect via SSH**
  ```bash
  ssh -i ~/Downloads/LightsailDefaultKey-*.pem ubuntu@<static-ip>
  ```

- [ ] **Run Setup Script**
  ```bash
  # Download and run setup script
  wget https://raw.githubusercontent.com/yourusername/timelesslove-alpha/main/backend/deployment/setup-lightsail.sh
  chmod +x setup-lightsail.sh
  ./setup-lightsail.sh
  
  # Log out and log back in for Docker group changes
  exit
  ssh -i ~/Downloads/LightsailDefaultKey-*.pem ubuntu@<static-ip>
  ```

- [ ] **Clone Repository**
  ```bash
  cd /opt
  sudo git clone https://github.com/yourusername/timelesslove-alpha.git timeless-love
  sudo chown -R ubuntu:ubuntu /opt/timeless-love
  cd /opt/timeless-love  # Stay at project root for unified deployment
  ```

### 4. Environment Configuration on Server

- [ ] **Create Unified Production Environment File**
  ```bash
  cd /opt/timeless-love  # Project root
  cp env.production.example .env.production
  nano .env.production
  # Fill in all required values for both backend and frontend
  ```
  
  **Important**: The unified `.env.production` at project root includes:
  - Backend variables (SUPABASE_URL, JWT_SECRET_KEY, etc.)
  - Frontend build-time variables (VITE_SUPABASE_URL, VITE_API_BASE_URL, etc.)
  - Cloudflare Tunnel token (CLOUDFLARE_TUNNEL_TOKEN)

- [ ] **Verify Environment File**
  ```bash
  cd /opt/timeless-love/backend
  ./scripts/pre-deploy-check.sh ../.env.production
  ```
  
  This validates both backend and frontend configuration.

### 5. Cloudflare Tunnel Setup

- [ ] **Install Cloudflare Tunnel**
  ```bash
  wget -O cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  sudo mv cloudflared /usr/local/bin/
  sudo chmod +x /usr/local/bin/cloudflared
  cloudflared --version
  ```

- [ ] **Authenticate cloudflared**
  ```bash
  cloudflared tunnel login
  # Follow browser instructions
  ```

- [ ] **Create Tunnel**
  ```bash
  cloudflared tunnel create timeless-love-tunnel
  # Note the tunnel ID
  ```

- [ ] **Configure Tunnel (Unified - Both Frontend and Backend)**
  
  **Option A: Use Cloudflare Tunnel Token (Recommended for Unified Deployment)**
  
  Get the tunnel token from Cloudflare Dashboard:
  1. Go to Cloudflare Dashboard > Zero Trust > Access > Tunnels
  2. Create or select your tunnel
  3. Copy the tunnel token
  4. Add it to `.env.production`:
     ```bash
     CLOUDFLARE_TUNNEL_TOKEN=your-tunnel-token-here
     ```
  
  **Option B: Manual Configuration File**
  
  ```bash
  mkdir -p ~/.cloudflared
  nano ~/.cloudflared/config.yml
  ```
  
  Add configuration for both services:
  ```yaml
  tunnel: <tunnel-id-from-above>
  credentials-file: /home/ubuntu/.cloudflared/<tunnel-id>.json

  ingress:
    # Frontend route (main domain)
    - hostname: yourdomain.com
      service: http://localhost:80
    # Backend API route (subdomain)
    - hostname: api.yourdomain.com
      service: http://localhost:8000
    # Catch-all for unmatched routes
    - service: http_status:404
  ```

- [ ] **Add DNS Records in Cloudflare**
  1. Go to Cloudflare Dashboard > DNS
  2. Add CNAME records:
     - **Frontend**:
       - Name: `@` (or `www`)
       - Target: `<tunnel-id>.cfargotunnel.com`
       - Proxy status: Proxied (orange cloud)
     - **Backend API**:
       - Name: `api`
       - Target: `<tunnel-id>.cfargotunnel.com`
       - Proxy status: Proxied (orange cloud)

- [ ] **Start Tunnel (if using manual config, not token)**
  ```bash
  sudo cloudflared service install
  sudo systemctl start cloudflared
  sudo systemctl enable cloudflared
  sudo systemctl status cloudflared
  ```
  
  **Note**: If using `docker-compose.production.yml` with `CLOUDFLARE_TUNNEL_TOKEN`, the tunnel runs as a container and doesn't need manual service setup.

### 6. Deploy Application (Unified Frontend + Backend)

- [ ] **Run Unified Deployment Script**
  ```bash
  cd /opt/timeless-love  # Project root
  ./deployment/deploy-production.sh
  ```
  
  This script:
  - Validates environment variables for both backend and frontend
  - Builds Docker images for both services
  - Starts all containers (backend, frontend, cloudflared)
  - Performs health checks on all services
  - Cleans up old Docker images

- [ ] **Verify Deployment**
  ```bash
  # Check container status
  docker compose -f docker-compose.production.yml ps
  
  # View logs
  docker compose -f docker-compose.production.yml logs -f
  
  # Test local endpoints
  curl http://localhost:8000/health  # Backend
  curl http://localhost/health       # Frontend
  ```

- [ ] **Alternative: Manual Deployment**
  ```bash
  cd /opt/timeless-love  # Project root
  
  # Build images
  docker compose -f docker-compose.production.yml build --no-cache
  
  # Start services
  docker compose -f docker-compose.production.yml --env-file .env.production up -d
  
  # Check status
  docker compose -f docker-compose.production.yml ps
  ```

- [ ] **Verify Deployment**
  ```bash
  # Check container status
  docker-compose -f docker-compose.production.yml ps
  
  # Check logs
  docker-compose -f docker-compose.production.yml logs --tail=50
  
  # Test health endpoint locally
  curl http://localhost:8000/health
  ```

---

## Post-Deployment Verification

### 1. Health Checks (Both Services)

- [ ] **Backend Health**
  ```bash
  # External (via Cloudflare Tunnel)
  curl https://api.yourdomain.com/health
  # Expected: {"status":"healthy"}
  
  # Internal (on server)
  curl http://localhost:8000/health
  # Expected: {"status":"healthy"}
  ```

- [ ] **Frontend Health**
  ```bash
  # External (via Cloudflare Tunnel)
  curl https://yourdomain.com/health
  # Expected: "healthy" or 200 OK
  
  # Internal (on server)
  curl http://localhost/health
  # Expected: "healthy" or 200 OK
  ```

- [ ] **Cloudflare Tunnel Status**
  ```bash
  # If using Docker Compose tunnel container
  docker compose -f docker-compose.production.yml ps cloudflared
  
  # If using systemd service
  sudo systemctl status cloudflared
  ```

- [ ] **API Endpoints**
  ```bash
  # Test registration endpoint
  curl -X POST https://api.yourdomain.com/api/v1/auth/register/adult \
    -H "Content-Type: application/json" \
    -d '{"email":"test@example.com","password":"Test123!","display_name":"Test","family_name":"Test"}'
  ```

- [ ] **Frontend Access**
  ```bash
  # Test frontend loads
  curl -I https://yourdomain.com
  # Expected: 200 OK with HTML content type
  ```

### 2. Functionality Tests

- [ ] **User Registration (Backend + Frontend)**
  - [ ] Adult registration works via API
  - [ ] Family unit is created
  - [ ] Authentication tokens are issued
  - [ ] Frontend can call registration endpoint
  - [ ] Frontend displays success/error messages

- [ ] **Authentication (End-to-End)**
  - [ ] Login works via API
  - [ ] Frontend login form submits correctly
  - [ ] Tokens are stored in frontend (localStorage/cookies)
  - [ ] Token refresh works
  - [ ] Invalid tokens are rejected
  - [ ] Frontend handles authentication errors gracefully

- [ ] **Memory Operations (End-to-End)**
  - [ ] Memory creation works via API
  - [ ] Frontend can create memories
  - [ ] Memory retrieval works
  - [ ] Frontend displays memories correctly
  - [ ] Media upload URLs are generated
  - [ ] Frontend can upload media files

- [ ] **Feed Interactions (End-to-End)**
  - [ ] Feed retrieval works via API
  - [ ] Frontend displays feed
  - [ ] Reactions can be added
  - [ ] Frontend shows reaction updates
  - [ ] Comments can be created
  - [ ] Frontend displays comments

### 3. Security Verification

- [ ] **CORS Configuration**
  - [ ] Only allowed origins can access API
  - [ ] Unauthorized origins are blocked

- [ ] **RBAC Enforcement**
  - [ ] Children cannot provision other children
  - [ ] Teens cannot delete adult content
  - [ ] Pets cannot create memories

- [ ] **Environment Variables**
  - [ ] `DEBUG=false` in production
  - [ ] `ENVIRONMENT=production`
  - [ ] Strong JWT secret key

### 4. Monitoring

- [ ] **Logs Accessible**
  ```bash
  # All services
  docker compose -f docker-compose.production.yml logs --tail=100
  
  # Backend only
  docker compose -f docker-compose.production.yml logs --tail=100 backend
  
  # Frontend only
  docker compose -f docker-compose.production.yml logs --tail=100 frontend
  
  # Cloudflare Tunnel
  docker compose -f docker-compose.production.yml logs --tail=100 cloudflared
  ```

- [ ] **Health Monitoring**
  - [ ] Set up external monitoring (UptimeRobot, Pingdom, etc.)
  - [ ] Monitor both endpoints:
    - `https://api.yourdomain.com/health` (backend)
    - `https://yourdomain.com/health` (frontend)
  - [ ] Configure alerts for downtime

---

## Rollback Procedure

If deployment fails, follow these steps:

### 1. Stop Current Deployment

```bash
cd /opt/timeless-love  # Project root
docker compose -f docker-compose.production.yml down
```

### 2. Restore Previous Version

**Option A: Using Git**
```bash
# Find previous commit
git log --oneline

# Checkout previous version
git checkout <previous-commit-hash>
```

**Option B: Using Docker Images**
```bash
# List available images
docker images

# Tag previous image
docker tag <previous-image-id> backend:latest

# Restart with previous image
docker-compose -f docker-compose.production.yml up -d
```

### 3. Verify Rollback

```bash
# Check health
curl http://localhost:8000/health

# Check logs
docker-compose -f docker-compose.production.yml logs --tail=50
```

---

## Maintenance Checklist

### Weekly

- [ ] Check container and tunnel health
- [ ] Review error logs
- [ ] Monitor disk space
- [ ] Review API usage metrics

### Monthly

- [ ] Update system packages
- [ ] Review Cloudflare dashboard
- [ ] Check Supabase metrics
- [ ] Review API error rates
- [ ] Rotate secrets (if needed)

### Quarterly

- [ ] Rotate JWT secret key
- [ ] Update Python dependencies
- [ ] Review/optimize Docker images
- [ ] Backup configuration files
- [ ] Security audit

---

## Troubleshooting

### Container Won't Start

```bash
# Check logs
docker-compose -f docker-compose.production.yml logs backend

# Common issues:
# - Environment variables missing
# - Database connection failed
# - Port conflicts
```

### Cloudflare Tunnel Not Working

```bash
# Check tunnel status
sudo systemctl status cloudflared

# Check tunnel logs
journalctl -u cloudflared.service -n 100 --no-pager

# Restart tunnel
sudo systemctl restart cloudflared
```

### Database Connection Issues

```bash
# Test Supabase connection from container
docker exec -it timeless-love-backend python3 -c "
from app.db.supabase import get_supabase_client
client = get_supabase_client()
print('Connected:', client is not None)
"
```

---

## Support Resources

- [Backend Documentation](../backend/README.md)
- [AWS Lightsail Deployment Guide](../backend/AWS_LIGHTSAIL_DEPLOYMENT.md)
- [API Documentation](http://localhost:8000/docs)
- [Supabase Dashboard](https://app.supabase.com)

---

**Last Updated:** 2024-12-22
**Version:** 1.0


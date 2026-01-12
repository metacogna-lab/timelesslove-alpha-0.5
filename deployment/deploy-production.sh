#!/bin/bash
# Unified Frontend-Backend Production Deployment Script
# Deploys both backend and frontend together with Cloudflare Tunnel

set -e

echo "🚀 Deploying Timeless Love (Frontend + Backend) to Production..."
echo ""

# Get script directory and project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

# Check for .env.production file
if [ ! -f ".env.production" ]; then
    echo "❌ Error: .env.production file not found at project root"
    echo "   Copy env.production.example to .env.production and configure it"
    exit 1
fi
echo "✅ Environment file found"
echo ""

# Validate required environment variables
echo "🔍 Validating environment variables..."
source .env.production

MISSING_VARS=()

# Backend required variables
[ -z "$SUPABASE_URL" ] && MISSING_VARS+=("SUPABASE_URL")
[ -z "$SUPABASE_ANON_KEY" ] && MISSING_VARS+=("SUPABASE_ANON_KEY")
[ -z "$SUPABASE_SERVICE_ROLE_KEY" ] && MISSING_VARS+=("SUPABASE_SERVICE_ROLE_KEY")
[ -z "$JWT_SECRET_KEY" ] && MISSING_VARS+=("JWT_SECRET_KEY")

# Frontend required variables (for build)
[ -z "$VITE_SUPABASE_URL" ] && MISSING_VARS+=("VITE_SUPABASE_URL")
[ -z "$VITE_SUPABASE_ANON_KEY" ] && MISSING_VARS+=("VITE_SUPABASE_ANON_KEY")
[ -z "$VITE_API_BASE_URL" ] && MISSING_VARS+=("VITE_API_BASE_URL")

if [ ${#MISSING_VARS[@]} -gt 0 ]; then
    echo "❌ Error: Missing required environment variables:"
    printf '   - %s\n' "${MISSING_VARS[@]}"
    exit 1
fi
echo "✅ All required environment variables are set"
echo ""

# Pull latest code
echo "📥 Pulling latest code..."
if git rev-parse --git-dir > /dev/null 2>&1; then
    git pull origin main || echo "⚠️  Git pull failed, continuing with existing code"
    echo "✅ Code updated"
else
    echo "⚠️  Not a git repository, skipping pull"
fi
echo ""

# Stop existing containers
echo "🛑 Stopping existing containers..."
docker compose -f docker-compose.production.yml down || true
echo "✅ Existing containers stopped"
echo ""

# Build new images for both services
echo "🏗️  Building Docker images..."
echo "   Building backend..."
docker compose -f docker-compose.production.yml build --no-cache backend
echo "   Building frontend..."
docker compose -f docker-compose.production.yml build --no-cache frontend
echo "✅ Docker images built"
echo ""

# Start all containers
echo "🚀 Starting containers..."
docker compose -f docker-compose.production.yml --env-file .env.production up -d
echo "✅ Containers started"
echo ""

# Wait for health checks
echo "⏳ Waiting for health checks (60 seconds)..."
sleep 60
echo ""

# Check container status
echo "📊 Container Status:"
docker compose -f docker-compose.production.yml ps
echo ""

# Check backend health (local)
echo "🏥 Checking backend health..."
if curl -f http://localhost:8000/health > /dev/null 2>&1; then
    echo "✅ Backend is healthy"
else
    echo "⚠️  Backend health check failed, checking logs..."
    docker compose -f docker-compose.production.yml logs --tail=50 backend
fi
echo ""

# Check frontend health (local)
echo "🏥 Checking frontend health..."
if curl -f http://localhost/health > /dev/null 2>&1; then
    echo "✅ Frontend is healthy"
else
    echo "⚠️  Frontend health check failed, checking logs..."
    docker compose -f docker-compose.production.yml logs --tail=50 frontend
fi
echo ""

# Check Cloudflare Tunnel status (if enabled)
if [ ! -z "$CLOUDFLARE_TUNNEL_TOKEN" ]; then
    echo "🌐 Checking Cloudflare Tunnel status..."
    if docker compose -f docker-compose.production.yml ps cloudflared | grep -q "Up"; then
        echo "✅ Cloudflare Tunnel is running"
    else
        echo "⚠️  Cloudflare Tunnel may not be running, checking logs..."
        docker compose -f docker-compose.production.yml logs --tail=50 cloudflared
    fi
    echo ""
fi

# Clean up old images
echo "🧹 Cleaning up old Docker images..."
docker image prune -f
echo "✅ Cleanup complete"
echo ""

echo "✅ Deployment complete!"
echo ""
echo "📊 Service URLs:"
echo "   - Frontend: https://yourdomain.com (via Cloudflare Tunnel)"
echo "   - API: https://api.yourdomain.com (via Cloudflare Tunnel)"
echo "   - Backend Health: https://api.yourdomain.com/health"
echo "   - Frontend Health: https://yourdomain.com/health"
echo ""
echo "📝 View logs:"
echo "   - All services: docker compose -f docker-compose.production.yml logs -f"
echo "   - Backend only: docker compose -f docker-compose.production.yml logs -f backend"
echo "   - Frontend only: docker compose -f docker-compose.production.yml logs -f frontend"
echo ""
echo "🛑 Stop services: docker compose -f docker-compose.production.yml down"
echo "🔄 Restart services: docker compose -f docker-compose.production.yml restart"
echo ""


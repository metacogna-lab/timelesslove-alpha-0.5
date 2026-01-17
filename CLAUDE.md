# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Timeless Love is a family social platform with a FastAPI backend and Bun-based frontend. The system supports multiple user roles (Adult, Teen, Child, Grandparent, Pet) with strict RBAC and family unit isolation.

**Stack:**
- Backend: FastAPI, Python 3.13, Supabase (PostgreSQL + RLS), LangGraph
- Frontend: Bun with `Bun.serve()`, TypeScript
- Infrastructure: Docker Compose, Nginx reverse proxy, AWS Lightsail (Terraform)

## Development Commands

### Backend (Python)

```bash
cd backend
source venv/bin/activate  # or source .venv/bin/activate with uv

# Development server
uvicorn app.main:app --reload

# Run all tests
pytest

# Run specific test
pytest tests/test_auth.py::TestRegistration::test_register_adult -v

# With coverage
pytest --cov=app tests/
```

### Frontend (Bun)

```bash
cd frontend
bun install
bun run index.ts  # Starts server on port 3000
```

### Docker (Full Stack)

```bash
cd init
docker compose up --build                    # Development
docker compose -f docker-compose.yml up -d   # Production
```

**Ports:** Frontend :3000, Backend :8000, Nginx Proxy :80

### Database Scripts

```bash
cd backend
./scripts/check_supabase_readiness.sh    # Verify setup
python3 scripts/verify_supabase.py       # Test connection
./scripts/apply_migrations_and_bucket.sh # Apply migrations
python3 scripts/populate_test_data.py    # Seed test data
```

## Architecture

### Dual API Layer

The backend exposes two API surfaces:

1. **Backend API** (`/api/v1/*`) - Direct FastAPI endpoints
2. **Adapter Layer** (`/adaptor/v1/*`) - Frontend-facing endpoints with request/response transformation, validation, error translation, and sanitization

Frontend should use adapter endpoints for all API calls.

### Service Layer Pattern

```
app/api/v1/     → Thin route handlers (validation + delegation)
app/services/   → Business logic (auth, memory, feed, reaction, comment, storage, analytics)
app/db/         → Database clients (Supabase, LangGraph)
adapters/       → Frontend integration layer (transformers, validators, middleware)
```

### Authentication

**Two modes:**
- Backend JWT: Custom tokens via `python-jose` (15min access, 7-day refresh)
- Supabase JWT: Frontend handles auth, backend verifies

**Key dependencies:**
- `get_current_user()` - Returns TokenClaims from Bearer token
- `verify_supabase_token()` - Verifies Supabase frontend tokens
- `get_db()` - Supabase client (respects RLS)
- `get_service_db()` - Service client (bypasses RLS for admin ops)

### RBAC

**Roles:** adult, teen, child, grandparent, pet

**Decorators** (`app/services/rbac.py`):
- `@require_role(*roles)` - Enforce specific roles
- `@require_adult` - Adult-only
- `@require_family_member` - Same family validation

All resources scoped to `family_unit_id` with database-level RLS enforcement.

### Database

PostgreSQL via Supabase with Row Level Security. Migrations in `db/migrations/` (numbered SQL files).

**Key tables:** user_profiles, family_units, memories, reactions, comments, invitations, analytics_events

### Frontend Proxy

`frontend/index.ts` runs a Bun server that:
- Serves `index.html` at `/`
- Proxies `/api/*` requests to the backend

## Infrastructure (init/)

```
init/
├── docker-compose.yml      # Production compose (backend, frontend, nginx)
├── docker/                 # Dockerfiles
├── env/                    # Environment file templates
├── nginx/default.conf      # Reverse proxy config
├── terraform/              # AWS Lightsail provisioning
└── scripts/                # Bootstrap scripts
```

**Terraform workflow:**
```bash
cd init/terraform
terraform init
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

## Configuration

Required environment variables (see `.env.example`):
- `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`
- `JWT_SECRET_KEY` (min 32 bytes)

Optional:
- `SUPABASE_DB_URL` - Transaction pooler URL for LangGraph (Port 6543)
- `CORS_ORIGINS` - Comma-separated allowed origins
- `DEBUG` - Controls OpenAPI docs visibility

## Key Constraints

- Always use `bun` for frontend operations
- Backend requires Python 3.13
- Never bypass RBAC checks - all endpoints validate auth and family membership
- Frontend uses `/adaptor/v1/*` endpoints, not `/api/v1/*` directly
- API docs available at `/docs` and `/redoc` only when `DEBUG=true`

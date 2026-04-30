# OpenConstructionERP Deployment Guide

This guide covers deploying OpenConstructionERP to production using Vercel (frontend), Railway (backend), and Supabase (database).

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                           VERCEL                                     │
│  Frontend (React SPA)                                                │
│  URL: https://openconstructionerp.vercel.app                        │
└─────────────────────────────────────────────────────────────────────┘
                              │
                              │ /api/* rewrites to
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│                           RAILWAY                                    │
│  Backend (FastAPI)                                                   │
│  URL: https://openconstructionerp-backend.up.railway.app             │
└─────────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────┐
│                          SUPABASE                                    │
│  PostgreSQL Database                                                 │
│  Project: openconstructionerp (ref: fzyrvfwqzjanedbmvrdw)           │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Prerequisites

- GitHub account
- Vercel account (free tier)
- Railway account (free tier)
- Supabase account (free tier)

---

## Step 1: Supabase Setup (Completed)

Supabase project already created:
- **Organization**: OpenConstructionERP
- **Project**: openconstructionerp
- **Reference ID**: fzyrvfwqzjanedbmvrdw
- **Region**: us-east-1

### Database Schema

The schema has been pushed to Supabase via `supabase db push`.

To update the schema in the future:
```bash
cd backend
supabase db push --linked -p "YOUR_DB_PASSWORD"
```

---

## Step 2: Backend Deployment (Railway)

### 2.1 Login to Railway

```bash
railway login
```

### 2.2 Initialize Railway Project

```bash
cd openconstructionerp
railway init
```

When prompted:
- Select "Empty Project" (we'll configure via railway.toml)
- Project name: `openconstructionerp-backend`

### 2.3 Connect GitHub Repository

1. Go to https://railway.app/dashboard
2. Select the `openconstructionerp-backend` project
3. Click "New Repository" → "GitHub"
4. Connect to `datadrivenconstruction/openconstructionerp`
5. Select the `main` branch

### 2.4 Configure Environment Variables

In Railway dashboard, add these environment variables:

| Variable | Value | Notes |
|----------|-------|-------|
| `APP_ENV` | `production` | |
| `DATABASE_URL` | `postgresql://postgres.fzyrvfwqzjanedbmvrdw:YOUR_DB_PASSWORD@aws-0-us-east-1.pooler.supabase.com:6543/postgres` | Replace YOUR_DB_PASSWORD |
| `DATABASE_SYNC_URL` | `postgresql://postgres.fzyrvfwqzjanedbmvrdw:YOUR_DB_PASSWORD@aws-0-us-east-1.pooler.supabase.com:5432/postgres` | Replace YOUR_DB_PASSWORD |
| `JWT_SECRET` | Generate with `openssl rand -base64 32` | Use a secure random string |
| `ALLOWED_ORIGINS` | `https://openconstructionerp.vercel.app` | Your Vercel frontend URL |
| `FRONTEND_URL` | `https://openconstructionerp.vercel.app` | |
| `STORAGE_BACKEND` | `local` | |
| `VECTOR_BACKEND` | `none` | Disable vector features |
| `REDIS_URL` | Leave empty or remove | Not required for basic deployment |

### 2.5 Configure Build Command

The `railway.toml` is already configured to use the backend Dockerfile. Railway should auto-detect:

- **Build Command**: Uses `deploy/docker/Dockerfile.backend`
- **Health Check**: `/api/health`

### 2.6 Deploy

Railway will automatically deploy when you push to the `main` branch.

To manually trigger a deployment:
```bash
railway up
```

---

## Step 3: Frontend Deployment (Vercel)

The frontend is already connected to Vercel and auto-deploys on push to `main`.

### Current Deployment
- **URL**: https://frontend-h4jezlnwp-johnmatveyev-lab.vercel.app
- **Alias**: https://frontend-alpha-ashen-92.vercel.app

### Update Backend URL

Once Railway deploys, update `frontend/vercel.json` with the actual Railway backend URL:

```json
{
  "framework": "vite",
  "buildCommand": "npm run build",
  "outputDirectory": "dist",
  "rewrites": [
    { "source": "/api/(.*)", "destination": "https://YOUR-RAILWAY-APP.up.railway.app/api/$1" }
  ]
}
```

Then redeploy:
```bash
cd frontend
vercel --prod
```

---

## Step 4: Verify Deployment

### Health Check

Backend health endpoint:
```bash
curl https://YOUR-RAILWAY-APP.up.railway.app/api/health
```

Expected response:
```json
{"status":"ok","version":"2.6.17"}
```

### Frontend

Visit your Vercel frontend URL and verify:
- [ ] Page loads without errors
- [ ] No "Failed to fetch" errors in console
- [ ] API calls are being proxied to backend

---

## Environment Variables Reference

### Backend (Railway)

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `APP_ENV` | Yes | `production` | Set to `production` |
| `DATABASE_URL` | Yes | - | Supabase PostgreSQL connection string |
| `DATABASE_SYNC_URL` | Yes | - | Synchronous DB connection (for migrations) |
| `JWT_SECRET` | Yes | - | JWT signing secret (min 32 chars) |
| `ALLOWED_ORIGINS` | Yes | - | Vercel frontend URL |
| `FRONTEND_URL` | No | - | Public URL for email links |
| `REDIS_URL` | No | - | Redis connection (optional) |
| `STORAGE_BACKEND` | No | `local` | `local` or `s3` |
| `VECTOR_BACKEND` | No | `lancedb` | `lancedb`, `qdrant`, or `none` |

### Frontend (Vercel)

No additional environment variables required. API calls use relative URLs (`/api/*`) which are rewritten to the backend.

---

## Troubleshooting

### Backend Issues

1. **Database connection failed**
   - Verify `DATABASE_URL` is correct
   - Check Supabase dashboard for connection issues
   - Ensure IP whitelist includes Railway's IPs (or use pooled connection)

2. **CORS errors**
   - Verify `ALLOWED_ORIGINS` includes your Vercel frontend URL
   - Check no trailing slashes

3. **Health check failing**
   - Check Railway logs: `railway logs`
   - Ensure all required env vars are set

### Frontend Issues

1. **Build failed**
   - Run `npm run build` locally to see errors
   - Check for TypeScript errors

2. **API calls failing**
   - Verify backend is running
   - Check browser console for CORS errors
   - Verify rewrite rule in `vercel.json`

---

## Future Updates

### Backend Updates
```bash
git push origin main
# Railway auto-deploys
```

### Frontend Updates
```bash
git push origin main
# Vercel auto-deploys
```

### Database Migrations

1. Make changes to `supabase/migrations/`
2. Push migration:
```bash
supabase db push --linked -p "YOUR_DB_PASSWORD"
```

---

## Support

- **GitHub Issues**: https://github.com/datadrivenconstruction/openconstructionerp/issues
- **Supabase Dashboard**: https://supabase.com/dashboard/project/fzyrvfwqzjanedbmvrdw
- **Railway Dashboard**: https://railway.app
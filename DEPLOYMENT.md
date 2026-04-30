# OpenConstructionERP Deployment Guide

Deploy OpenConstructionERP to production using **Vercel** (frontend), **Railway** (backend), **Supabase** (database), and **Firebase** (alternative frontend hosting).

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────┐
│  FRONTEND HOSTING OPTIONS                                                │
│  ┌──────────────────────────────┐  ┌──────────────────────────────┐    │
│  │  Vercel                      │  │  Firebase Hosting            │    │
│  │  https://frontend-xxx.vercel │  │  https://openconstructionerp │    │
│  │  .app                        │  │  .web.app                    │    │
│  └──────────────────────────────┘  └──────────────────────────────┘    │
│                                    │                                   │
│                                    │ /api/* rewrites to               │
│                                    ▼                                   │
├─────────────────────────────────────────────────────────────────────────┤
│  BACKEND (Railway)                                                       │
│  https://openconstructionerp-backend.up.railway.app                      │
│                                                                          │
│  Environment Variables Required:                                         │
│  - DATABASE_URL: Supabase PostgreSQL connection string                   │
│  - JWT_SECRET: Authentication secret                                     │
│  - ALLOWED_ORIGINS: Frontend URLs (comma-separated)                       │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│  SUPABASE (Database)                                                     │
│  Project ID: fzyrvfwqzjanedbmvrdw                                        │
│  Region: us-east-1                                                       │
│                                                                          │
│  Schema: 50+ tables deployed via migration                               │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Current Deployment Status

| Service | Status | URL |
|---------|--------|-----|
| **Firebase Hosting** | ✅ Deployed | https://openconstructionerp.web.app |
| **Vercel Frontend** | ✅ Deployed | https://frontend-h4jezlnwp-johnmatveyev-lab.vercel.app |
| **Supabase DB** | ✅ Schema Ready | Project: fzyrvfwqzjanedbmvrdw |
| **Railway Backend** | ⏳ Pending Setup | Needs `railway login` |

---

## Prerequisites

- [Railway Account](https://railway.app) (free tier)
- [Firebase Account](https://firebase.google.com) (Gmail)
- GitHub account connected to Railway

---

## Quick Start

### Option 1: Firebase Frontend (Already Deployed)

Your Firebase Hosting is live at: **https://openconstructionerp.web.app**

### Option 2: Vercel Frontend (Already Deployed)

Your Vercel deployment is live at: **https://frontend-h4jezlnwp-johnmatveyev-lab.vercel.app**

---

## Railway Backend Setup

Railway requires **one-time browser login**.

```bash
# 1. Login to Railway
railway login

# 2. Initialize project
cd openconstructionerp
railway init
# Select "Empty Project"
# Name: openconstructionerp-backend

# 3. Deploy
railway up
```

### Manual Railway Setup

1. Go to https://railway.app/dashboard
2. Create New Project → Deploy from GitHub
3. Connect repository: `johnmatveyev-lab/construction-estimator-ai`
4. Set environment variables:

| Variable | Value |
|----------|-------|
| `DATABASE_URL` | `postgresql://postgres.fzyrvfwqzjanedbmvrdw:f9c3eAeQNdNU5ZqOcbZ4@aws-0-us-east-1.pooler.supabase.com:6543/postgres` |
| `DATABASE_SYNC_URL` | `postgresql://postgres.fzyrvfwqzjanedbmvrdw:f9c3eAeQNdNU5ZqOcbZ4@aws-0-us-east-1.pooler.supabase.com:6543/postgres` |
| `JWT_SECRET` | `aGNOQiZAvoBH3wko46hRDt+0E+zRQwwgIHD64+XUSqI=` |
| `ALLOWED_ORIGINS` | `https://openconstructionerp.web.app,https://frontend-h4jezlnwp-johnmatveyev-lab.vercel.app` |
| `APP_ENV` | `production` |

5. Railway will auto-deploy from the `main` branch

---

## Supabase Database

**Project Reference:** `fzyrvfwqzjanedbmvrdw`

### Connection String Format

```
postgresql://postgres.fzyrvfwqzjanedbmvrdw:[PASSWORD]@aws-0-us-east-1.pooler.supabase.com:6543/postgres
```

### Verify Connection

```bash
supabase link --project-ref fzyrvfwqzjanedbmvrdw
supabase migration list
```

### Apply Schema Updates

```bash
supabase db push --linked -p "f9c3eAeQNdNU5ZqOcbZ4"
```

---

## Firebase Hosting Deployment

### Deploy Frontend

```bash
cd frontend
firebase deploy --project openconstructionerp --only hosting
```

### CI/CD with GitHub Actions

Create `.github/workflows/firebase-hosting.yml`:

```yaml
name: Deploy to Firebase Hosting

on:
  push:
    branches: [main]
    paths: [frontend/**]

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: '20'
      - run: npm ci
        working-directory: frontend
      - run: npm run build
        working-directory: frontend
      - uses: FirebaseExtended/action-hosting-deploy@v0
        with:
          repoToken: ${{ secrets.GITHUB_TOKEN }}
          firebaseServiceAccount: ${{ secrets.FIREBASE_SERVICE_ACCOUNT }}
          projectId: openconstructionerp
        working-directory: frontend
```

### Generate Firebase Service Account

1. Go to Firebase Console → Project Settings → Service Accounts
2. Click "Generate new private key"
3. Add as `FIREBASE_SERVICE_ACCOUNT` secret in GitHub

---

## Environment Variables Reference

### Backend (Railway)

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `APP_ENV` | Yes | `production` | Set to `production` |
| `DATABASE_URL` | Yes | - | Supabase PostgreSQL pooled connection |
| `DATABASE_SYNC_URL` | Yes | - | Supabase PostgreSQL direct connection |
| `JWT_SECRET` | Yes | - | JWT signing secret (min 32 chars) |
| `ALLOWED_ORIGINS` | Yes | - | Comma-separated frontend URLs |
| `FRONTEND_URL` | No | - | Primary frontend URL for email links |
| `REDIS_URL` | No | - | Redis for Celery (optional) |
| `STORAGE_BACKEND` | No | `local` | `local` or `s3` |
| `VECTOR_BACKEND` | No | `lancedb` | `lancedb`, `qdrant`, or `none` |

### Frontend (Vercel/Firebase)

No additional environment variables required. API calls use relative URLs (`/api/*`) which are rewritten to the Railway backend.

---

## Troubleshooting

### Backend Issues

```bash
# Check Railway logs
railway logs

# Redeploy
railway redeploy

# Check environment variables
railway env list
```

### Database Connection Issues

If you see "Tenant or user not found" error:
1. Verify the connection string is correct
2. Check Supabase dashboard for connection issues
3. Try direct port (5432) instead of pooler port (6543)

### CORS Errors

Ensure `ALLOWED_ORIGINS` includes your exact frontend URL with no trailing slashes.

---

## Future Updates

### Backend (Railway)
```bash
git push origin main
# Railway auto-deploys
```

### Frontend (Firebase)
```bash
cd frontend
firebase deploy --project openconstructionerp --only hosting
```

### Frontend (Vercel)
```bash
cd frontend
vercel --prod
```

---

## Support

- **GitHub Issues**: https://github.com/datadrivenconstruction/openconstructionerp/issues
- **Supabase Dashboard**: https://supabase.com/dashboard/project/fzyrvfwqzjanedbmvrdw
- **Firebase Console**: https://console.firebase.google.com/project/openconstructionerp/overview
- **Railway Dashboard**: https://railway.app
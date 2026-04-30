#!/bin/bash
# Railway Deployment Setup Script
# Run this AFTER you've logged into Railway with `railway login`
#
# Usage: ./scripts/setup_railway.sh

set -e

echo "🚀 Setting up OpenConstructionERP on Railway"
echo "================================================"

# Check if logged in
echo "Checking Railway authentication..."
if ! railway whoami > /dev/null 2>&1; then
    echo "❌ Not logged in to Railway. Run 'railway login' first."
    exit 1
fi

echo "✅ Logged in to Railway"

# Get the Supabase connection details
echo ""
echo "📋 Supabase Database Configuration"
echo "-----------------------------------"
echo "Project Reference: fzyrvfwqzjanedbmvrdw"
echo "Database Password: f9c3eAeQNdNU5ZqOcbZ4"
echo ""
read -p "Enter your Railway project name (default: openconstructionerp-backend): " PROJECT_NAME
PROJECT_NAME=${PROJECT_NAME:-openconstructionerp-backend}

# Initialize Railway project
echo ""
echo "🔧 Creating Railway project..."
cd /Users/john/OpenConstructionERP/openconstructionerp
railway init --name "$PROJECT_NAME" 2>/dev/null || echo "Project may already exist, continuing..."

# Link to existing project if it exists
echo ""
echo "🔗 Linking to Railway project..."
railway link 2>/dev/null || echo "Already linked or linking failed"

# Generate JWT secret
JWT_SECRET=$(openssl rand -base64 32)
echo ""
echo "🔑 Generated JWT_SECRET: $JWT_SECRET"

# Set environment variables
echo ""
echo "⚙️ Setting environment variables..."
railway env set APP_ENV=production
railway env set PYTHONUNBUFFERED=1

# Note: DATABASE_URL should be set manually with proper credentials
echo ""
echo "⚠️ IMPORTANT: Set these environment variables manually in the Railway dashboard:"
echo ""
echo "DATABASE_URL=postgresql://postgres.fzyrvfwqzjanedbmvrdw:[PASSWORD]@aws-0-us-east-1.pooler.supabase.com:6543/postgres"
echo "DATABASE_SYNC_URL=postgresql://postgres.fzyrvfwqzjanedbmvrdw:[PASSWORD]@aws-0-us-east-1.pooler.supabase.com:5432/postgres"
echo "JWT_SECRET=$JWT_SECRET"
echo "ALLOWED_ORIGINS=https://frontend-h4jezlnwp-johnmatveyev-lab.vercel.app"
echo "FRONTEND_URL=https://frontend-h4jezlnwp-johnmatveyev-lab.vercel.app"
echo "STORAGE_BACKEND=local"
echo "VECTOR_BACKEND=none"
echo "VECTOR_AUTO_BACKFILL=false"
echo ""
echo "1. Go to: https://railway.app/dashboard"
echo "2. Select your project: $PROJECT_NAME"
echo "3. Go to Variables tab"
echo "4. Add each variable above"
echo ""

# Deploy
echo ""
read -p "Deploy now? (y/n): " DEPLOY
if [ "$DEPLOY" = "y" ]; then
    echo "🚀 Deploying to Railway..."
    railway up
    echo ""
    echo "✅ Deployment started!"
    echo "Check status at: https://railway.app/dashboard"
fi

echo ""
echo "📖 For detailed instructions, see DEPLOYMENT.md"
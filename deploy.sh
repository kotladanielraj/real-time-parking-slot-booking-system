#!/bin/bash
# ============================================================
# Smart Parking System - AWS EC2 Ubuntu Deployment Script
# Repository: https://github.com/kotladanielraj/real-time-parking-slot-booking-system
# ============================================================

set -e  # Exit immediately if any command fails

REPO_URL="https://github.com/kotladanielraj/real-time-parking-slot-booking-system.git"
PROJECT_DIR="/var/www/smart-parking"
BACKEND_PORT=5000

echo "========================================================"
echo "  Smart Parking System - EC2 Deployment Starting...    "
echo "========================================================"

# ── Step 1: System Update ───────────────────────────────────
echo ""
echo "[1/8] Updating system packages..."
sudo apt update -y && sudo apt upgrade -y

# ── Step 2: Install Node.js 20 LTS ─────────────────────────
echo ""
echo "[2/8] Installing Node.js 20 LTS..."
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs
node -v && npm -v

# ── Step 3: Install Git, Nginx, PM2 ────────────────────────
echo ""
echo "[3/8] Installing Git, Nginx, and PM2..."
sudo apt install -y git nginx
sudo npm install -g pm2
sudo systemctl enable nginx
sudo systemctl start nginx

# ── Step 4: Clone Repository ────────────────────────────────
echo ""
echo "[4/8] Setting up project directory..."
sudo mkdir -p /var/www
sudo chown -R $USER:$USER /var/www

if [ -d "$PROJECT_DIR/.git" ]; then
    echo "  → Project already cloned. Pulling latest changes..."
    cd "$PROJECT_DIR"
    git pull origin main
else
    echo "  → Cloning repository..."
    git clone "$REPO_URL" "$PROJECT_DIR"
    cd "$PROJECT_DIR"
fi

# ── Step 5: Backend Setup ───────────────────────────────────
echo ""
echo "[5/8] Setting up Backend..."
cd "$PROJECT_DIR/backend"

npm install

# Create .env if it doesn't exist (use placeholder values for security)
# Real credentials should be set manually on the server after cloning
if [ ! -f .env ]; then
    echo "  → Creating .env template (you MUST edit this with real values)..."
    cat > .env <<'EOF'
PORT=5000
MONGO_URI=YOUR_MONGODB_CONNECTION_STRING_HERE
JWT_SECRET=YOUR_JWT_SECRET_HERE
NODE_ENV=production
EOF
    echo "  ⚠  .env created with placeholder values – update it before restarting backend!"
    echo "     Run: nano /var/www/smart-parking/backend/.env"
else
    echo "  ✅  .env already exists, keeping existing values."
fi

# Kill anything already running on port 5000 (fixes EADDRINUSE)
echo "  → Checking for processes on port $BACKEND_PORT..."
PIDS=$(lsof -t -i:"$BACKEND_PORT" 2>/dev/null || true)
if [ -n "$PIDS" ]; then
    echo "  → Killing existing process on port $BACKEND_PORT (PID: $PIDS)..."
    kill -9 $PIDS
fi

# Stop previous PM2 process if running
pm2 stop backend 2>/dev/null || true
pm2 delete backend 2>/dev/null || true

# Start backend with PM2
echo "  → Starting backend with PM2..."
pm2 start src/app.js --name "backend" --env production
pm2 save

# Enable PM2 auto-start on reboot
echo "  → Enabling PM2 startup on reboot..."
PM2_STARTUP=$(pm2 startup | grep "sudo" | tail -n 1)
eval "$PM2_STARTUP" || true

# ── Step 6: Frontend Build ──────────────────────────────────
echo ""
echo "[6/8] Building Frontend..."
cd "$PROJECT_DIR/frontend"

npm install
# Fix react-scripts not recognized - it must be in node_modules/.bin
echo "  → Running: npm run build"
CI=false npm run build

echo "  → Build complete!"

# ── Step 7: Configure Nginx ────────────────────────────────
echo ""
echo "[7/8] Configuring Nginx..."

sudo tee /etc/nginx/sites-available/smart-parking > /dev/null <<EOF
server {
    listen 80;
    server_name _;

    # Serve React Frontend
    root $PROJECT_DIR/frontend/build;
    index index.html;

    location / {
        try_files \$uri \$uri/ /index.html;
    }

    # Reverse Proxy: Forward /api requests to Node.js backend
    location /api/ {
        proxy_pass http://localhost:$BACKEND_PORT;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_cache_bypass \$http_upgrade;
    }

    # Logs
    access_log /var/log/nginx/smart-parking-access.log;
    error_log  /var/log/nginx/smart-parking-error.log;
}
EOF

# Enable site and remove default
sudo ln -sf /etc/nginx/sites-available/smart-parking /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default

# Test Nginx config
sudo nginx -t

# Restart Nginx
sudo systemctl restart nginx
echo "  → Nginx restarted successfully!"

# ── Step 8: Summary ─────────────────────────────────────────
echo ""
echo "[8/8] Checking service status..."
pm2 status
sudo systemctl status nginx --no-pager

PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4 2>/dev/null || echo "<your-ec2-public-ip>")

echo ""
echo "========================================================"
echo "  ✅  DEPLOYMENT COMPLETE!"
echo "========================================================"
echo ""
echo "  🌐  Frontend:  http://$PUBLIC_IP"
echo "  🔌  Backend:   http://$PUBLIC_IP/api  (via Nginx proxy)"
echo "  📋  PM2 Logs:  pm2 logs backend"
echo "  📋  Nginx Logs: sudo tail -f /var/log/nginx/smart-parking-error.log"
echo ""
echo "  ⚠️  IMPORTANT - NEXT STEPS:"
echo "  1. Edit your .env with real MongoDB URI:"
echo "     nano $PROJECT_DIR/backend/.env"
echo "  2. Restart backend after editing:"
echo "     pm2 restart backend"
echo "========================================================"

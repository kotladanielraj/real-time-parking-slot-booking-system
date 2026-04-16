# 🅿️ Smart Parking System — AWS EC2 Deployment Guide

Full step-by-step guide to deploy the Smart Parking System on an **AWS EC2 Ubuntu** instance.

---

## 📋 Prerequisites

- An AWS account
- A GitHub account (project is at: https://github.com/kotladanielraj/real-time-parking-slot-booking-system)
- MongoDB Atlas cluster running and IP `0.0.0.0/0` whitelisted

---

## 🖥️ Step 1 — Launch an EC2 Instance

1. Log in to [AWS Console](https://console.aws.amazon.com/) → **EC2** → **Launch Instance**
2. Choose:
   - **Name:** `smart-parking-server`
   - **AMI:** Ubuntu Server 22.04 LTS (Free Tier eligible)
   - **Instance Type:** `t2.micro` (Free Tier) or `t3.small`
3. **Key Pair:** Create or select an existing key pair (.pem file). Download and save it.
4. **Network Settings → Security Group** — Allow these inbound rules:

   | Type  | Protocol | Port | Source    |
   |-------|----------|------|-----------|
   | SSH   | TCP      | 22   | 0.0.0.0/0 |
   | HTTP  | TCP      | 80   | 0.0.0.0/0 |
   | HTTPS | TCP      | 443  | 0.0.0.0/0 |
   | Custom TCP | TCP | 5000 | 0.0.0.0/0 |

5. **Storage:** 8 GB (default is fine)
6. Click **Launch Instance** and wait ~1 minute.

---

## 🔑 Step 2 — SSH Into Your EC2 Instance

On your **local Windows machine** (PowerShell or Git Bash):

```bash
# Navigate to where your .pem key is saved
cd C:\Users\mysel\Downloads

# Fix permissions on the .pem key (run this in Git Bash or WSL)
chmod 400 your-key-file.pem

# SSH into EC2 (replace <Public-IP> with your EC2 Public IPv4 address)
ssh -i your-key-file.pem ubuntu@<Public-IP>
```

> 💡 Find your **Public IPv4 address** on the EC2 dashboard under your instance's details.

---

## ⚙️ Step 3 — MongoDB Atlas: Whitelist EC2 IP

1. Go to [MongoDB Atlas](https://cloud.mongodb.com/) → **Network Access**
2. Click **Add IP Address**
3. Either paste your EC2 Public IP **OR** click **Allow Access from Anywhere** (`0.0.0.0/0`) for simplicity
4. Click **Confirm**

---

## 🚀 Step 4 — Run the Automated Deploy Script

Once SSH'd into your EC2 instance, run:

```bash
# Download the deploy script directly from GitHub
curl -o deploy.sh https://raw.githubusercontent.com/kotladanielraj/real-time-parking-slot-booking-system/main/deploy.sh

# Make it executable
chmod +x deploy.sh

# Run the deployment
bash deploy.sh
```

This single script will:
- ✅ Update Ubuntu packages
- ✅ Install Node.js 20 LTS, npm, Git, Nginx, PM2
- ✅ Clone your repository from GitHub
- ✅ Install backend dependencies and start with PM2
- ✅ Build the React frontend
- ✅ Configure Nginx to serve frontend + reverse proxy `/api` to backend
- ✅ Enable auto-start on reboot

---

## 📝 Step 5 — Set Backend Environment Variables

After the script runs, update the `.env` with your real MongoDB URI:

```bash
nano /var/www/smart-parking/backend/.env
```

Paste these values (update with your real credentials):

```env
PORT=5000
MONGO_URI=mongodb+srv://danielraj:Danielraj123@cluster.dk7f6dy.mongodb.net/?retryWrites=true&w=majority
JWT_SECRET=your_strong_random_secret_here
NODE_ENV=production
```

Save and exit: `Ctrl+O` → `Enter` → `Ctrl+X`

Then restart the backend:

```bash
pm2 restart backend
pm2 save
```

---

## 🌐 Step 6 — Access Your App

Open a browser and go to:

```
http://<your-ec2-public-ip>
```

You should see the Smart Parking System frontend!

---

## 🔧 Common Fixes

### Fix: `EADDRINUSE` — Port 5000 already in use

```bash
# Find what's using port 5000
sudo lsof -i :5000

# Kill the process (replace <PID> with the actual PID)
kill -9 <PID>

# Restart backend
pm2 restart backend
```

### Fix: `react-scripts: command not found`

```bash
cd /var/www/smart-parking/frontend
# Make sure modules are installed properly
rm -rf node_modules
npm install

# Build using the local binary
CI=false npm run build
```

### Fix: Nginx 502 Bad Gateway

```bash
# Check if backend is running
pm2 status

# Check nginx config
sudo nginx -t

# Check backend logs
pm2 logs backend --lines 50
```

---

## 📊 Useful Commands

```bash
# View running processes
pm2 status

# View backend logs (live)
pm2 logs backend

# Restart backend
pm2 restart backend

# View Nginx logs
sudo tail -f /var/log/nginx/smart-parking-error.log

# Restart Nginx
sudo systemctl restart nginx

# Check Nginx status
sudo systemctl status nginx
```

---

## 🔒 Optional: HTTPS with Let's Encrypt

Once you have a domain name pointed to your EC2 IP:

```bash
# Install Certbot
sudo apt install -y certbot python3-certbot-nginx

# Get SSL certificate (replace with your domain)
sudo certbot --nginx -d yourdomain.com

# Certbot auto-renews. Test renewal:
sudo certbot renew --dry-run
```

---

## ✅ Final Checklist

- [ ] EC2 instance launched and running
- [ ] Security group allows ports 22, 80, 443, 5000
- [ ] SSH access confirmed
- [ ] MongoDB Atlas IP whitelisted (`0.0.0.0/0`)
- [ ] `deploy.sh` executed successfully
- [ ] `.env` updated with real MongoDB URI
- [ ] Backend restarted: `pm2 restart backend`
- [ ] App accessible at `http://<public-ip>`

---

## 📡 Deployed URL

```
http://<your-ec2-public-ip>
```

Replace `<your-ec2-public-ip>` with your actual EC2 Public IPv4 address from the AWS console.

# Detailed Setup Guide

Complete setup instructions for n8n self-hosted deployment.

## Prerequisites Checklist

- [ ] VPS or server with root/sudo access
- [ ] Docker installed (version 20.10+)
- [ ] Docker Compose installed (version 2.0+)
- [ ] Minimum 4GB RAM
- [ ] 20GB+ free disk space
- [ ] Port 5678 available (or modify in config)
- [ ] Basic knowledge of Linux commands

## Step 1: Install Docker (if not installed)

### Ubuntu/Debian

```bash
# Update package index
sudo apt update

# Install prerequisites
sudo apt install -y ca-certificates curl gnupg lsb-release

# Add Docker's official GPG key
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

# Set up Docker repository
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker and Docker Compose
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Verify installation
docker --version
docker compose version
```

### CentOS/RHEL

```bash
# Install required packages
sudo yum install -y yum-utils

# Add Docker repository
sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo

# Install Docker and Docker Compose
sudo yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Start Docker
sudo systemctl start docker
sudo systemctl enable docker

# Verify installation
docker --version
docker compose version
```

## Step 2: Download and Configure

```bash
# Navigate to your desired location
cd ~

# If you haven't already, create the project directory
mkdir -p "n8n-vps"
cd "n8n-vps"

# Copy environment template
cp config/.env.example config/.env

# Edit configuration
nano config/.env
```

### Key Configuration Options

```bash
# Database - CHANGE THE PASSWORD!
DB_DATABASE=n8n
DB_USER=n8n
DB_PASSWORD=CHANGE_TO_STRONG_PASSWORD

# Port (default 5678)
N8N_PORT=5678

# For external access, set your VPS IP or domain
N8N_HOST=your-vps-ip-or-domain
WEBHOOK_URL=http://your-vps-ip-or-domain:5678/

# Authentication (ENABLE FOR PRODUCTION!)
N8N_BASIC_AUTH_ACTIVE=false  # Set to true
N8N_BASIC_AUTH_USER=admin
N8N_BASIC_AUTH_PASSWORD=CHANGE_ME
```

## Step 3: Start the Server

```bash
# Make scripts executable (already done)
chmod +x scripts/*.sh

# Start n8n
./scripts/start.sh
```

This will:
- Check prerequisites
- Pull required Docker images
- Start PostgreSQL database
- Start n8n application
- Verify health of both services

## Step 4: Configure Firewall

### UFW (Ubuntu/Debian)

```bash
# Allow SSH (important!)
sudo ufw allow 22/tcp

# Allow n8n port
sudo ufw allow 5678/tcp

# Enable firewall
sudo ufw enable

# Check status
sudo ufw status
```

### Firewalld (CentOS/RHEL)

```bash
# Allow SSH
sudo firewall-cmd --permanent --add-service=ssh

# Allow n8n port
sudo firewall-cmd --permanent --add-port=5678/tcp

# Reload firewall
sudo firewall-cmd --reload

# Check status
sudo firewall-cmd --list-all
```

### Cloud Provider Firewall

- **DigitalOcean**: Go to Networking > Firewalls
- **AWS**: Configure Security Groups
- **Azure**: Configure Network Security Groups
- **Google Cloud**: Configure Firewall Rules

Allow inbound TCP port 5678.

## Step 5: Initial Access

1. Open browser: `http://YOUR_VPS_IP:5678`
2. Complete initial setup wizard:
   - Create admin account
   - Skip/configure integrations
   - Create your first workflow

## Step 6: Post-Installation Tasks

### A. Enable Authentication

```bash
# Edit config
nano config/.env

# Set these values:
N8N_BASIC_AUTH_ACTIVE=true
N8N_BASIC_AUTH_USER=admin
N8N_BASIC_AUTH_PASSWORD=your_secure_password

# Restart
./scripts/restart.sh
```

### B. Set Up Automated Backups

```bash
# Create a cron job for daily backups at 2 AM
crontab -e

# Add this line (adjust the path to your project):
0 2 * * * cd /root/n8n-vps && ./scripts/backup.sh >> logs/backup.log 2>&1
```

### C. Configure Reverse Proxy with HTTPS (Optional but Recommended)

Install Nginx:

```bash
sudo apt install nginx certbot python3-certbot-nginx  # Ubuntu/Debian
# OR
sudo yum install nginx certbot python3-certbot-nginx  # CentOS/RHEL
```

Create Nginx config `/etc/nginx/sites-available/n8n`:

```nginx
server {
    listen 80;
    server_name your-domain.com;

    location / {
        proxy_pass http://localhost:5678;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Enable and get SSL:

```bash
sudo ln -s /etc/nginx/sites-available/n8n /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
sudo certbot --nginx -d your-domain.com
```

Update `.env`:

```bash
N8N_HOST=your-domain.com
WEBHOOK_URL=https://your-domain.com/
```

Restart:

```bash
./scripts/restart.sh
```

## Step 7: Verify Installation

```bash
# Check health
./scripts/health-check.sh

# View logs
./scripts/logs.sh --tail 50

# Check resource usage
docker stats n8n n8n-postgres --no-stream

# Test web interface
curl http://localhost:5678/healthz
```

## Step 8: Create Test Workflow

1. Open n8n interface
2. Click "Add workflow"
3. Create a simple test:
   - Manual Trigger node
   - HTTP Request node (call httpbin.org/get)
   - Execute workflow
4. Verify execution appears in "Executions" tab

## Common Setup Issues

### Docker Permission Denied

```bash
# Add user to docker group
sudo usermod -aG docker $USER

# Re-login or:
newgrp docker

# Verify
docker ps
```

### Port Already in Use

```bash
# Check what's using the port
sudo lsof -i :5678

# Or change port in config/.env
N8N_PORT=5679
```

### Insufficient Disk Space

```bash
# Check space
df -h

# Clean Docker if needed
docker system prune -a

# Check largest directories
du -sh /* 2>/dev/null | sort -hr
```

### Memory Issues

```bash
# Check memory
free -h

# Add swap file (if needed)
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile

# Make permanent
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

## Next Steps

- Read [OPERATIONS.md](OPERATIONS.md) for day-to-day management
- Read [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for help with issues
- Explore n8n [documentation](https://docs.n8n.io/)
- Join the [n8n community](https://community.n8n.io/)

## Security Checklist

Before going to production:

- [ ] Changed default database password
- [ ] Enabled basic authentication
- [ ] Set up HTTPS with valid certificate
- [ ] Configured firewall rules
- [ ] Set up automated backups
- [ ] Secured SSH access
- [ ] Updated system packages
- [ ] Set up log monitoring
- [ ] Configured webhook security
- [ ] Reviewed security settings in n8n

## Getting Help

If you encounter issues:
1. Check logs: `./scripts/logs.sh`
2. Review troubleshooting guide
3. Run health check: `./scripts/health-check.sh`
4. Check n8n documentation
5. Ask in n8n community forum

---

**Setup complete! Start automating with n8n!** 🎉


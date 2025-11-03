# Quick Start Guide

Get your n8n self-hosted server running in 3 steps!

## Prerequisites

Before starting, ensure you have:
- Docker installed (version 20.10+)
- Docker Compose installed (version 2.0+)
- At least 4GB RAM available
- Port 5678 available

## Step 1: Configure

The configuration is already set up for testing. The only thing you might want to change is the database password:

```bash
nano config/.env
```

Change `DB_PASSWORD` to your preferred password.

## Step 2: Start

Simply run:

```bash
./scripts/start.sh
```

This will:
- Check Docker is running
- Pull required images
- Start PostgreSQL database
- Start n8n application
- Verify everything is working

Wait about 30-60 seconds for the first startup.

## Step 3: Access

Open your browser to:
- **Local**: `http://localhost:5678`
- **Remote**: `http://YOUR_VPS_IP:5678`

Complete the initial setup wizard and start creating workflows!

## Next Steps

- Read the full [README.md](README.md) for features and commands
- Check [docs/SETUP.md](docs/SETUP.md) for detailed setup
- Deploy to cloud: [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) (VPS, Cloudflare Containers, AWS, etc.)
- Learn operations in [docs/OPERATIONS.md](docs/OPERATIONS.md)
- Troubleshoot in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

## Common Commands

```bash
./scripts/start.sh      # Start the server
./scripts/stop.sh       # Stop the server
./scripts/restart.sh    # Restart the server
./scripts/logs.sh       # View logs
./scripts/backup.sh     # Create backup
./scripts/health-check.sh  # Check health
```

## For Production

Before using in production:

1. **Enable authentication** in `config/.env`:
   ```bash
   N8N_BASIC_AUTH_ACTIVE=true
   N8N_BASIC_AUTH_USER=admin
   N8N_BASIC_AUTH_PASSWORD=secure_password
   ```

2. **Set up HTTPS** with a reverse proxy (nginx/Traefik)

3. **Configure firewall** to allow port 5678 (or your chosen port)

4. **Set up automated backups** with cron

See [docs/SETUP.md](docs/SETUP.md) for detailed production setup.

---

**That's it! You now have unlimited workflow executions!** 🎉

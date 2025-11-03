# n8n Self-Hosted Server

Production-ready self-hosted deployment of n8n workflow automation platform with Docker Compose, PostgreSQL, and automated backup capabilities.

## Quick Start

1. **Clone and setup:**
   ```bash
   cd "n8n-vps"
   cp config/.env.example config/.env
   # Edit config/.env with your settings
   ```

2. **Start the server:**
   ```bash
   ./scripts/start.sh
   ```

3. **Access n8n:**
   Open your browser to `http://YOUR_VPS_IP:5678`

That's it! You now have unlimited workflow executions without hitting cloud limits.

## Features

- ✅ **Unlimited Workflows** - Run as many workflows as you need
- ✅ **PostgreSQL Database** - Production-grade data persistence
- ✅ **Automated Backups** - Daily backups with 7-day retention
- ✅ **Health Monitoring** - Built-in health checks and monitoring
- ✅ **Easy Management** - Simple scripts for all operations
- ✅ **Production Ready** - Best practices for security and reliability

## Prerequisites

- Docker and Docker Compose installed
- Minimum 4GB RAM recommended
- 20GB+ disk space (grows with data)

## Deployment Options

This setup works on:
- ✅ Traditional VPS (DigitalOcean, Hetzner, AWS EC2, etc.)
- ✅ Cloudflare Containers (Beta) - See [DEPLOYMENT.md](docs/DEPLOYMENT.md)
- ✅ Any Docker-compatible platform

## Project Structure

```
n8n-vps/
├── docker/           # Docker configurations
├── config/           # Environment configuration
├── scripts/          # Management scripts
├── data/             # Persistent data (database, workflows)
├── backups/          # Automated backups
├── logs/             # Application logs
└── docs/             # Documentation
```

## Available Scripts

| Script | Description |
|--------|-------------|
| `./scripts/start.sh` | Start n8n server with health checks |
| `./scripts/stop.sh` | Gracefully stop the server |
| `./scripts/restart.sh` | Restart the server |
| `./scripts/logs.sh` | View container logs |
| `./scripts/backup.sh` | Create manual backup |
| `./scripts/restore.sh` | Restore from backup |
| `./scripts/health-check.sh` | Check service health |

### Examples

```bash
# Start the server
./scripts/start.sh

# View logs (follow mode)
./scripts/logs.sh --follow

# View only n8n logs
./scripts/logs.sh --n8n --follow

# Create backup
./scripts/backup.sh

# Restore from backup
./scripts/restore.sh n8n_backup_20240115_120000.tar.gz

# Check health
./scripts/health-check.sh
```

## Configuration

All configuration is in `config/.env`:

```bash
# Database
DB_DATABASE=n8n
DB_USER=n8n
DB_PASSWORD=your_strong_password

# n8n Access
N8N_PORT=5678
N8N_BASIC_AUTH_ACTIVE=false  # Set to true for production
```

### Enable Authentication (Production)

```bash
# Edit config/.env
N8N_BASIC_AUTH_ACTIVE=true
N8N_BASIC_AUTH_USER=admin
N8N_BASIC_AUTH_PASSWORD=your_secure_password

# Restart
./scripts/restart.sh
```

## Automated Backups

### Setup Cron Job

Add to crontab for daily backups:

```bash
crontab -e

# Add this line (adjust path):
0 2 * * * cd /path/to/n8n-vps && ./scripts/backup.sh
```

Backups are stored in `backups/` with 7-day retention.

## Documentation

- [SETUP.md](docs/SETUP.md) - Detailed setup instructions
- [DEPLOYMENT.md](docs/DEPLOYMENT.md) - Cloud deployment guide (VPS, Cloudflare Containers, AWS, etc.)
- [OPERATIONS.md](docs/OPERATIONS.md) - Operations guide
- [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) - Common issues

## Access Your Workflows

### Initial Setup

1. Navigate to `http://YOUR_VPS_IP:5678`
2. Complete the initial setup wizard
3. Start creating workflows!

### Access from Internet

**Important:** For production use:
- Set up domain/DNS
- Enable HTTPS with reverse proxy (nginx/traefik)
- Enable basic authentication
- Configure firewall rules

See [docs/SETUP.md](docs/SETUP.md) for detailed instructions.

## Troubleshooting

### Containers won't start

```bash
# Check Docker is running
docker info

# Check logs
./scripts/logs.sh

# Restart
./scripts/restart.sh
```

### Database connection errors

```bash
# Check PostgreSQL is healthy
docker exec n8n-postgres pg_isready -U n8n

# View PostgreSQL logs
./scripts/logs.sh --postgres
```

### Can't access n8n interface

```bash
# Check if port is open
curl http://localhost:5678/healthz

# Check firewall
sudo ufw status

# Check container is running
docker ps
```

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for more solutions.

## Updates

```bash
# Pull latest images
cd docker
docker compose pull

# Restart with new images
../scripts/restart.sh
```

## Security Best Practices

1. ✅ Change default database password
2. ✅ Enable authentication for production
3. ✅ Use HTTPS with valid SSL certificate
4. ✅ Keep Docker and images updated
5. ✅ Regular backups
6. ✅ Restrict firewall access
7. ✅ Use strong passwords
8. ✅ Monitor logs regularly

## Monitoring

Check service health anytime:

```bash
./scripts/health-check.sh
```

This checks:
- Docker daemon
- PostgreSQL health
- n8n availability
- Recent errors
- Resource usage

## Resource Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | 2 cores | 4 cores |
| RAM | 2GB | 4GB+ |
| Disk | 10GB | 50GB+ |
| Network | 10Mbps | 100Mbps |

Note: Resource usage scales with workflow complexity and execution frequency.

## Support

- [n8n Documentation](https://docs.n8n.io/)
- [n8n Community](https://community.n8n.io/)
- Check logs: `./scripts/logs.sh`
- View documentation: `docs/`

## License

This deployment configuration is provided as-is. n8n itself is licensed under their own terms.

## Contributing

Found an issue? Need a feature? 
- Check existing documentation first
- Review troubleshooting guide
- Create an issue with logs and details

---

**Ready to automate? Run `./scripts/start.sh` and start building!** 🚀


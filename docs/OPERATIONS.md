# Operations Guide

Day-to-day operations and management for n8n self-hosted server.

## Daily Operations

### Starting the Server

```bash
./scripts/start.sh
```

This performs:
- Health checks
- Container startup
- Service verification
- Status report

### Stopping the Server

```bash
./scripts/stop.sh
```

Graceful shutdown ensures:
- No data loss
- Proper container termination
- Clean state

### Restarting the Server

```bash
./scripts/restart.sh
```

Use when:
- Configuration changes applied
- Memory issues
- Unexplained errors
- After updates

## Monitoring

### Health Checks

Run anytime:

```bash
./scripts/health-check.sh
```

Checks:
- Docker daemon status
- PostgreSQL connectivity
- n8n availability
- Recent errors
- Resource usage

Schedule in cron:

```bash
# Every 5 minutes
*/5 * * * * cd /path/to/n8n-vps && ./scripts/health-check.sh
```

### Viewing Logs

All logs:

```bash
./scripts/logs.sh
```

Follow logs (real-time):

```bash
./scripts/logs.sh --follow
```

Only n8n logs:

```bash
./scripts/logs.sh --n8n --follow
```

Only PostgreSQL logs:

```bash
./scripts/logs.sh --postgres
```

Last 500 lines:

```bash
./scripts/logs.sh --tail 500
```

### Resource Monitoring

Check resource usage:

```bash
docker stats n8n n8n-postgres
```

Check disk usage:

```bash
du -sh data/n8n data/postgres backups/
```

Check disk space:

```bash
df -h
```

## Backups

### Manual Backups

Create backup now:

```bash
./scripts/backup.sh
```

Backup includes:
- PostgreSQL database dump
- n8n workflow files
- Configuration snapshot
- Verified integrity

### Automated Backups

Recommended: Daily backups

```bash
# Add to crontab
crontab -e

# Daily at 2 AM
0 2 * * * cd /root/n8n-vps && ./scripts/backup.sh >> logs/backup.log 2>&1
```

Backup retention:
- Last 7 days kept automatically
- Old backups purged

### Restore from Backup

List backups:

```bash
ls -lh backups/
```

Restore specific backup:

```bash
./scripts/restore.sh n8n_backup_20240115_120000.tar.gz
```

Restore process:
1. Verifies backup integrity
2. Stops n8n
3. Restores database
4. Restores n8n data
5. Restarts services

**Note:** Restore replaces current data!

### Backup Verification

Check backup integrity:

```bash
cd backups
md5sum -c n8n_backup_*.tar.gz.md5
```

### External Backup Storage

Copy to external storage:

```bash
# S3 example
aws s3 cp backups/n8n_backup_*.tar.gz s3://your-bucket/n8n-backups/

# Local NAS/network drive
rsync -av backups/ /mnt/nas/n8n-backups/

# Remote server (SSH)
scp backups/*.tar.gz user@backup-server:/backups/n8n/
```

Schedule:

```bash
# After local backup, upload to S3
0 2 * * * cd /root/n8n-vps && ./scripts/backup.sh && aws s3 sync backups/ s3://bucket/n8n/
```

## Updates

### Check for Updates

```bash
cd docker
docker compose pull
```

### Apply Updates

```bash
# Pull latest images
cd docker
docker compose pull

# Restart with new images
../scripts/restart.sh
```

### Rollback

If issues after update:

```bash
# Restore backup from before update
./scripts/restore.sh n8n_backup_BEFORE_UPDATE.tar.gz
```

## Maintenance

### Database Maintenance

Vacuum database (monthly):

```bash
docker exec n8n-postgres psql -U n8n -d n8n -c "VACUUM ANALYZE;"
```

Check database size:

```bash
docker exec n8n-postgres psql -U n8n -d n8n -c "SELECT pg_size_pretty(pg_database_size('n8n'));"
```

### Clean Old Executions

Configure retention in `.env`:

```bash
EXECUTIONS_MAX_AGE=168  # hours (7 days)
```

Clean manually:

```bash
docker exec n8n n8n executions:prune --count=100
```

### Docker Cleanup

Remove unused images:

```bash
docker image prune -a
```

Remove unused volumes:

```bash
docker volume prune
```

Full cleanup (careful!):

```bash
docker system prune -a --volumes
```

### Log Rotation

n8n logs are auto-rotated by Docker.

Manual cleanup:

```bash
# View log sizes
docker inspect n8n | grep -A 5 "LogPath"

# Configure log rotation (docker-compose.yml)
# Add to n8n service:
logging:
  driver: "json-file"
  options:
    max-size: "10m"
    max-file: "3"
```

## Troubleshooting Workflows

### Failed Executions

Check failed executions in n8n:
1. Open n8n interface
2. Go to "Executions"
3. Filter by "Failed"
4. Review error messages

### Execution Queuing

Check queue length:

```bash
docker logs n8n --tail 100 | grep -i queue
```

If queueing up:
- Scale resources
- Optimize workflows
- Check execution settings

### Webhook Issues

Test webhook:

```bash
curl -X POST http://localhost:5678/webhook/test
```

Check webhook logs:

```bash
./scripts/logs.sh --n8n | grep -i webhook
```

Verify webhook URL in workflow matches configured URL.

## Scaling

### Vertical Scaling (More Resources)

Edit `.env` or `docker-compose.yml` resource limits.

Restart:

```bash
./scripts/restart.sh
```

### Horizontal Scaling (Multiple Workers)

For high-volume workloads, run separate worker instances:

```yaml
# Add to docker-compose.yml
worker:
  image: n8nio/n8n:latest
  environment:
    - EXECUTIONS_PROCESS=main
    - EXECUTIONS_MODE=queue
  # ... same config as main n8n
```

## Configuration Management

### Update Environment

```bash
# Edit config
nano config/.env

# Apply changes
./scripts/restart.sh
```

### Multiple Environments

Create environment-specific configs:

```bash
config/
├── .env.example
├── .env.production
├── .env.staging
└── .env.development
```

Use specific config:

```bash
cp config/.env.production config/.env
./scripts/start.sh
```

## Security Operations

### Change Passwords

Database password:

```bash
# Edit .env
nano config/.env

# Update DB_PASSWORD

# PostgreSQL needs manual update
docker exec n8n-postgres psql -U postgres -c "ALTER USER n8n WITH PASSWORD 'new_password';"

# Restart
./scripts/restart.sh
```

n8n auth password:

```bash
# Edit .env
N8N_BASIC_AUTH_PASSWORD=new_password

# Restart
./scripts/restart.sh
```

### Security Audits

Review access:

```bash
# Check recent logs
./scripts/logs.sh --tail 1000 | grep -i "fail\|unauthorized"

# Check user sessions
docker exec n8n cat /home/node/.n8n/.n8n/
```

### SSL Certificate Renewal

If using certbot:

```bash
sudo certbot renew
sudo nginx -s reload
```

Auto-renewal:

```bash
# Certbot cron already set up
systemctl status certbot.timer
```

## Performance Tuning

### Database Tuning

Edit PostgreSQL settings in `docker-compose.yml`:

```yaml
services:
  postgres:
    environment:
      POSTGRES_SHARED_BUFFERS: 256MB
      POSTGRES_EFFECTIVE_CACHE_SIZE: 1GB
```

### n8n Tuning

Optimize execution settings in `.env`:

```bash
# Keep fewer executions
EXECUTIONS_MAX_AGE=72  # 3 days

# Process type
EXECUTIONS_PROCESS=main  # or queue for separate workers

# Disable diagnostics if privacy concern
N8N_DIAGNOSTICS_ENABLED=false
```

## Disaster Recovery

### Full System Backup

```bash
# Application backup
./scripts/backup.sh

# System backup (optional)
tar -czf system-backup.tar.gz docker/ config/ scripts/
```

### Recovery Procedure

1. Restore from backup

```bash
./scripts/restore.sh backup.tar.gz
```

2. Verify services

```bash
./scripts/health-check.sh
```

3. Test workflows

### Migration to New Server

1. **Old server:**
   ```bash
   ./scripts/backup.sh
   scp backups/latest.tar.gz user@new-server:/tmp/
   ```

2. **New server:**
   ```bash
   # Setup n8n
   cp config/.env.example config/.env
   nano config/.env
   
   # Restore
   ./scripts/restore.sh /tmp/n8n_backup_*.tar.gz
   
   # Start
   ./scripts/start.sh
   ```

## Useful Commands

```bash
# Quick status
docker ps

# Container stats
docker stats --no-stream

# Shell access
docker exec -it n8n sh
docker exec -it n8n-postgres psql -U n8n

# Network inspection
docker network inspect n8n-vps_n8n-network

# Volume inspection
docker volume ls
docker volume inspect n8n-vps_n8n-data

# Export workflow
# Use n8n UI: Workflow > Export

# Import workflow  
# Use n8n UI: Workflow > Import from file
```

## Monitoring Best Practices

### Regular Checks

- Daily: Health check, review recent logs
- Weekly: Backup verification, disk space
- Monthly: Update images, database maintenance
- Quarterly: Security review, performance audit

### Alerts

Set up alerts for:
- Container downtime
- Disk space (>80%)
- Memory usage (>90%)
- Backup failures
- Error rate spikes

Tools: Prometheus, Grafana, UptimeRobot, etc.

## Support Resources

- Check logs: `./scripts/logs.sh`
- Health check: `./scripts/health-check.sh`
- n8n docs: https://docs.n8n.io/
- Community: https://community.n8n.io/
- GitHub: https://github.com/n8n-io/n8n

---

**For issues, see TROUBLESHOOTING.md**


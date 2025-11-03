# Troubleshooting Guide

Common issues and solutions for n8n self-hosted deployment.

## Quick Diagnosis

Run these checks first:

```bash
./scripts/health-check.sh  # Overall health
./scripts/logs.sh --tail 100  # Recent logs
docker ps  # Container status
df -h  # Disk space
free -h  # Memory
```

## Container Issues

### Containers Won't Start

**Symptoms:** `docker ps` shows no containers or exited status

**Diagnosis:**
```bash
./scripts/logs.sh
docker-compose -f docker/docker-compose.yml ps
```

**Solutions:**

1. **Check Docker:**
   ```bash
   docker info
   systemctl status docker  # Linux
   ```

2. **Check ports:**
   ```bash
   netstat -tuln | grep 5678
   # If in use, change port in .env
   ```

3. **Check resources:**
   ```bash
   free -h
   df -h
   ```

4. **Restart Docker:**
   ```bash
   systemctl restart docker
   ./scripts/start.sh
   ```

### Container Keeps Restarting

**Symptoms:** Container starts then immediately stops

**Diagnosis:**
```bash
./scripts/logs.sh --n8n  # or --postgres
docker inspect n8n | grep -A 10 "State"
```

**Solutions:**

1. **Check health checks:**
   ```bash
   # PostgreSQL
   docker exec n8n-postgres pg_isready -U n8n
   
   # n8n
   curl http://localhost:5678/healthz
   ```

2. **Check environment:**
   ```bash
   cat config/.env
   # Ensure all required variables set
   ```

3. **Check database connection:**
   ```bash
   docker exec n8n-postgres psql -U n8n -d n8n -c "SELECT 1;"
   ```

4. **Rebuild containers:**
   ```bash
   cd docker
   docker-compose down -v
   docker-compose up -d
   ```

### Out of Memory

**Symptoms:** Containers killed, system slow, "OOM" in logs

**Solutions:**

1. **Add swap:**
   ```bash
   sudo fallocate -l 2G /swapfile
   sudo chmod 600 /swapfile
   sudo mkswap /swapfile
   sudo swapon /swapfile
   echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
   ```

2. **Reduce resource limits:**
   ```yaml
   # docker-compose.yml
   deploy:
     resources:
       limits:
         cpus: '2.0'
         memory: 2G
   ```

3. **Clean executions:**
   ```bash
   docker exec n8n n8n executions:prune --count=100
   ```

## Database Issues

### Can't Connect to Database

**Symptoms:** "Connection refused" or "Connection timeout" errors

**Diagnosis:**
```bash
./scripts/logs.sh --postgres
docker exec n8n-postgres pg_isready -U n8n
```

**Solutions:**

1. **Check PostgreSQL is running:**
   ```bash
   docker ps | grep postgres
   ```

2. **Check credentials:**
   ```bash
   cat config/.env | grep DB_
   # Verify they match in both .env and docker-compose
   ```

3. **Check network:**
   ```bash
   docker network inspect n8n-vps_n8n-network
   ```

4. **Restart database:**
   ```bash
   docker restart n8n-postgres
   # Wait 30 seconds
   docker restart n8n
   ```

### Database Corruption

**Symptoms:** "Database is corrupted" errors, queries fail

**Diagnosis:**
```bash
docker exec n8n-postgres psql -U n8n -d n8n -c "SELECT COUNT(*) FROM execution_entity;"
```

**Solutions:**

1. **Restore from backup:**
   ```bash
   # Find most recent backup
   ls -lh backups/
   
   # Restore
   ./scripts/restore.sh n8n_backup_LATEST.tar.gz
   ```

2. **If no backup, check logs:**
   ```bash
   ./scripts/logs.sh --postgres | grep -i "corrupt\|error\|fatal"
   ```

3. **Last resort - reset database:**
   ```bash
   # Backup first!
   ./scripts/backup.sh
   
   cd docker
   docker-compose down -v
   docker volume rm $(docker volume ls -q | grep postgres)
   docker-compose up -d
   # Then restore from backup if needed
   ```

## n8n Application Issues

### Can't Access Web Interface

**Symptoms:** Browser shows "Connection refused" or timeout

**Diagnosis:**
```bash
curl http://localhost:5678/healthz
curl http://YOUR_IP:5678/healthz
```

**Solutions:**

1. **Check if running:**
   ```bash
   docker ps | grep n8n
   ```

2. **Check logs:**
   ```bash
   ./scripts/logs.sh --n8n --tail 50
   ```

3. **Check firewall:**
   ```bash
   # UFW
   sudo ufw status
   sudo ufw allow 5678/tcp
   
   # Firewalld
   sudo firewall-cmd --list-all
   sudo firewall-cmd --permanent --add-port=5678/tcp
   sudo firewall-cmd --reload
   
   # Cloud provider
   # Check firewall/security groups in VPS control panel
   ```

4. **Check port binding:**
   ```bash
   docker ps | grep 5678
   # Should show: 0.0.0.0:5678->5678/tcp
   ```

5. **Try restart:**
   ```bash
   ./scripts/restart.sh
   ```

### Workflows Not Executing

**Symptoms:** Workflows create but don't run, pending forever

**Diagnosis:**
```bash
./scripts/logs.sh --n8n | grep -i "execution\|error"
docker exec n8n cat /home/node/.n8n/.n8n/config
```

**Solutions:**

1. **Check execution settings:**
   ```bash
   cat config/.env | grep EXECUTIONS
   ```

2. **Check webhook URL:**
   ```bash
   # In n8n UI: Settings > Environment
   # Should match WEBHOOK_URL in .env
   ```

3. **Check disk space:**
   ```bash
   df -h
   ```

4. **Restart:**
   ```bash
   ./scripts/restart.sh
   ```

### High CPU/Memory Usage

**Symptoms:** System slow, docker stats shows high usage

**Solutions:**

1. **Check resource usage:**
   ```bash
   docker stats --no-stream
   ```

2. **Limit resources:**
   ```yaml
   # docker-compose.yml
   services:
     n8n:
       deploy:
         resources:
           limits:
             cpus: '2.0'
             memory: 2G
   ```

3. **Clean old executions:**
   ```bash
   # Reduce retention
   # In .env:
   EXECUTIONS_MAX_AGE=24  # 1 day
   
   ./scripts/restart.sh
   ```

4. **Optimize workflows:**
   - Remove unnecessary nodes
   - Add delays between API calls
   - Use "Save Data" selectively

## Network Issues

### Can't Access External APIs

**Symptoms:** HTTP Request nodes fail, timeout errors

**Solutions:**

1. **Check connectivity:**
   ```bash
   docker exec n8n ping -c 3 google.com
   ```

2. **Check DNS:**
   ```bash
   docker exec n8n nslookup api.example.com
   ```

3. **Add DNS servers:**
   ```yaml
   # docker-compose.yml
   services:
     n8n:
       dns:
         - 8.8.8.8
         - 1.1.1.1
   ```

### Webhooks Not Working

**Symptoms:** External service can't reach n8n webhooks

**Diagnosis:**
```bash
curl -X POST http://localhost:5678/webhook/test
./scripts/logs.sh --n8n | grep webhook
```

**Solutions:**

1. **Check WEBHOOK_URL:**
   ```bash
   cat config/.env | grep WEBHOOK_URL
   # Should be accessible from internet
   # http://YOUR_IP:5678/ or https://YOUR_DOMAIN/
   ```

2. **Check firewall:**
   ```bash
   # Allow inbound connections
   sudo ufw allow 5678/tcp
   ```

3. **Check authentication:**
   ```bash
   # Webhooks work without auth
   # But check if BASIC_AUTH is blocking
   cat config/.env | grep BASIC_AUTH
   ```

4. **Test webhook:**
   ```bash
   # From another machine
   curl -X POST http://YOUR_IP:5678/webhook/test -d '{"test": "data"}'
   ```

## Backup/Restore Issues

### Backup Fails

**Symptoms:** "Backup failed" error

**Solutions:**

1. **Check disk space:**
   ```bash
   df -h backups/
   ```

2. **Check database is running:**
   ```bash
   docker ps | grep postgres
   ```

3. **Check permissions:**
   ```bash
   ls -la backups/
   chmod 755 backups/
   ```

4. **Manual backup:**
   ```bash
   # PostgreSQL
   docker exec n8n-postgres pg_dump -U n8n n8n > backup.sql
   
   # n8n data
   tar -czf n8n-data.tar.gz data/n8n/
   ```

### Restore Fails

**Symptoms:** Restore script errors or data missing after restore

**Solutions:**

1. **Verify backup:**
   ```bash
   md5sum -c backups/n8n_backup_*.tar.gz.md5
   ```

2. **Check backup contents:**
   ```bash
   tar -tzf backups/n8n_backup_*.tar.gz
   ```

3. **Stop services first:**
   ```bash
   ./scripts/stop.sh
   ./scripts/restore.sh backup.tar.gz
   ```

4. **Manual restore:**
   ```bash
   # Extract
   mkdir /tmp/restore
   tar -xzf backups/n8n_backup_*.tar.gz -C /tmp/restore
   
   # Restore database
   docker exec -i n8n-postgres pg_restore -U n8n -d n8n -c < /tmp/restore/database.tar
   
   # Restore data
   docker stop n8n
   mv data/n8n data/n8n.old
   mkdir data/n8n
   tar -xzf /tmp/restore/n8n-data.tar.gz -C .
   docker start n8n
   ```

## Permission Issues

### Permission Denied Errors

**Symptoms:** "Permission denied" in logs or scripts fail

**Solutions:**

1. **Make scripts executable:**
   ```bash
   chmod +x scripts/*.sh
   ```

2. **Check Docker permissions:**
   ```bash
   groups $USER
   # Should include 'docker'
   
   # If not:
   sudo usermod -aG docker $USER
   newgrp docker
   ```

3. **Check file permissions:**
   ```bash
   ls -la data/
   sudo chown -R $USER:$USER data/
   ```

## Performance Issues

### Slow Workflows

**Solutions:**

1. **Database optimization:**
   ```bash
   docker exec n8n-postgres psql -U n8n -d n8n -c "VACUUM ANALYZE;"
   ```

2. **Clean old data:**
   ```bash
   # In .env
   EXECUTIONS_MAX_AGE=24
   
   ./scripts/restart.sh
   ```

3. **Optimize workflows:**
   - Use fewer API calls
   - Add delays for rate limits
   - Use webhook instead of polling

### High Disk Usage

**Solutions:**

1. **Find large files:**
   ```bash
   du -sh data/* backups/*
   du -sh logs/*
   ```

2. **Clean old backups:**
   ```bash
   ls -lh backups/
   rm backups/old_backup.tar.gz
   ```

3. **Clean Docker:**
   ```bash
   docker system prune -a
   ```

## Getting Help

If issues persist:

1. **Collect diagnostics:**
   ```bash
   ./scripts/health-check.sh > diagnostics.txt
   ./scripts/logs.sh --tail 200 >> diagnostics.txt
   docker ps >> diagnostics.txt
   df -h >> diagnostics.txt
   free -h >> diagnostics.txt
   ```

2. **Check n8n documentation:**
   - https://docs.n8n.io/

3. **Ask community:**
   - https://community.n8n.io/

4. **Create issue:**
   - Include diagnostics
   - Describe steps to reproduce
   - Include relevant logs

---

## Emergency Recovery

If nothing works:

```bash
# 1. Backup current state
./scripts/backup.sh

# 2. Stop everything
./scripts/stop.sh

# 3. Clean start
cd docker
docker-compose down -v

# 4. Remove data volumes
docker volume rm $(docker volume ls -q | grep n8n)

# 5. Restart
cd ..
./scripts/start.sh

# 6. If you have backups
./scripts/restore.sh latest_backup.tar.gz
```

---

**Remember:** Always backup before major changes or troubleshooting!


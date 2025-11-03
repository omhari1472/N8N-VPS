#!/bin/bash

# n8n Backup Script
# This script creates backups of n8n data and PostgreSQL database

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Configuration
BACKUP_DIR="$PROJECT_ROOT/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="n8n_backup_$TIMESTAMP"
RETENTION_DAYS=7

echo -e "${GREEN}Creating n8n backup...${NC}"

# Create backups directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

# Load environment variables
export $(cat "$PROJECT_ROOT/config/.env" | grep -v '^#' | xargs)

# Use 'docker compose' if available, otherwise 'docker-compose'
DOCKER_COMPOSE_CMD="docker compose"
if ! docker compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
fi

# Create temporary directory for backup
TEMP_BACKUP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_BACKUP_DIR" EXIT

# Navigate to docker directory
cd "$PROJECT_ROOT/docker"

# Check if containers are running
if [ ! "$($DOCKER_COMPOSE_CMD ps -q postgres)" ]; then
    echo -e "${RED}Error: PostgreSQL container is not running!${NC}"
    exit 1
fi

# Backup PostgreSQL database
echo -n "Backing up PostgreSQL database... "
docker exec n8n-postgres pg_dump -U "$DB_USER" -F t "$DB_DATABASE" > "$TEMP_BACKUP_DIR/database.tar"
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${RED}✗${NC}"
    exit 1
fi

# Backup n8n data files
echo -n "Backing up n8n data files... "
if [ -d "$PROJECT_ROOT/data/n8n" ]; then
    tar -czf "$TEMP_BACKUP_DIR/n8n-data.tar.gz" -C "$PROJECT_ROOT" data/n8n
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${YELLOW}⚠${NC} No n8n data directory found"
fi

# Backup configuration
echo -n "Backing up configuration... "
tar -czf "$TEMP_BACKUP_DIR/config.tar.gz" -C "$PROJECT_ROOT/config" .env.example
echo -e "${GREEN}✓${NC}"

# Create final backup archive
echo -n "Creating backup archive... "
tar -czf "$BACKUP_DIR/$BACKUP_NAME.tar.gz" -C "$TEMP_BACKUP_DIR" .
echo -e "${GREEN}✓${NC}"

# Create a checksum
md5sum "$BACKUP_DIR/$BACKUP_NAME.tar.gz" > "$BACKUP_DIR/$BACKUP_NAME.tar.gz.md5"

# Cleanup old backups
echo -e "${YELLOW}Cleaning up old backups (keeping last $RETENTION_DAYS days)...${NC}"
find "$BACKUP_DIR" -name "n8n_backup_*.tar.gz" -type f -mtime +$RETENTION_DAYS -delete
find "$BACKUP_DIR" -name "n8n_backup_*.tar.gz.md5" -type f -mtime +$RETENTION_DAYS -delete

echo ""
echo -e "${GREEN}✓ Backup completed successfully!${NC}"
echo ""
echo "Backup file: $BACKUP_DIR/$BACKUP_NAME.tar.gz"
echo "Size: $(du -h "$BACKUP_DIR/$BACKUP_NAME.tar.gz" | cut -f1)"
echo ""
echo "To restore this backup, use:"
echo "  ./scripts/restore.sh $BACKUP_NAME.tar.gz"


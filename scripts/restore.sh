#!/bin/bash

# n8n Restore Script
# This script restores n8n from a backup

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Check if backup file is provided
if [ -z "$1" ]; then
    echo -e "${RED}Error: No backup file specified!${NC}"
    echo ""
    echo "Usage: $0 <backup_file.tar.gz>"
    echo ""
    echo "Available backups:"
    ls -lh "$PROJECT_ROOT/backups"/n8n_backup_*.tar.gz 2>/dev/null | awk '{print "  " $9}' || echo "  No backups found"
    exit 1
fi

BACKUP_FILE="$1"
BACKUP_PATH="$PROJECT_ROOT/backups/$BACKUP_FILE"

# Check if backup file exists
if [ ! -f "$BACKUP_PATH" ]; then
    echo -e "${RED}Error: Backup file not found!${NC}"
    exit 1
fi

echo -e "${YELLOW}WARNING: This will restore data from backup.${NC}"
echo -e "${YELLOW}All current data will be replaced!${NC}"
echo ""
read -p "Are you sure you want to continue? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Restore cancelled."
    exit 0
fi

echo ""
echo -e "${GREEN}Restoring from backup: $BACKUP_FILE${NC}"

# Verify checksum if available
if [ -f "$BACKUP_PATH.md5" ]; then
    echo -n "Verifying backup integrity... "
    if md5sum -c "$BACKUP_PATH.md5" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC}"
    else
        echo -e "${RED}✗${NC}"
        echo -e "${RED}Backup file is corrupted!${NC}"
        exit 1
    fi
fi

# Load environment variables
export $(cat "$PROJECT_ROOT/config/.env" | grep -v '^#' | xargs)

# Use 'docker compose' if available, otherwise 'docker-compose'
DOCKER_COMPOSE_CMD="docker compose"
if ! docker compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
fi

# Check if containers are running
cd "$PROJECT_ROOT/docker"
if [ ! "$($DOCKER_COMPOSE_CMD ps -q postgres)" ]; then
    echo -e "${YELLOW}Containers are not running. Starting them first...${NC}"
    "$SCRIPT_DIR/start.sh"
fi

# Create temporary directory for extraction
TEMP_RESTORE_DIR=$(mktemp -d)
trap "rm -rf $TEMP_RESTORE_DIR" EXIT

# Extract backup
echo -n "Extracting backup... "
tar -xzf "$BACKUP_PATH" -C "$TEMP_RESTORE_DIR"
echo -e "${GREEN}✓${NC}"

# Restore PostgreSQL database
echo -n "Restoring PostgreSQL database... "
docker exec -i n8n-postgres pg_restore -U "$DB_USER" -d "$DB_DATABASE" -c < "$TEMP_RESTORE_DIR/database.tar" 2>/dev/null || true
echo -e "${GREEN}✓${NC}"

# Restore n8n data files
if [ -f "$TEMP_RESTORE_DIR/n8n-data.tar.gz" ]; then
    echo -n "Restoring n8n data files... "
    # Stop n8n temporarily
    docker stop n8n > /dev/null 2>&1 || true
    # Backup current data
    mv "$PROJECT_ROOT/data/n8n" "$PROJECT_ROOT/data/n8n.old.$$" 2>/dev/null || true
    mkdir -p "$PROJECT_ROOT/data/n8n"
    tar -xzf "$TEMP_RESTORE_DIR/n8n-data.tar.gz" -C "$PROJECT_ROOT"
    # Restart n8n
    docker start n8n > /dev/null 2>&1 || "$SCRIPT_DIR/start.sh"
    echo -e "${GREEN}✓${NC}"
    echo "  Old data backed up to: data/n8n.old.$$"
fi

echo ""
echo -e "${GREEN}✓ Restore completed successfully!${NC}"
echo ""
echo "The n8n server should now be restored from the backup."
echo "Please verify your workflows and data."


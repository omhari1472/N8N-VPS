#!/bin/bash

# n8n Health Check Script
# This script checks the health of n8n and PostgreSQL services

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Load environment variables
export $(cat "$PROJECT_ROOT/config/.env" | grep -v '^#' | xargs)

EXIT_CODE=0

# Check Docker
echo -n "Checking Docker... "
if docker info > /dev/null 2>&1; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${RED}✗${NC}"
    EXIT_CODE=1
fi

# Check PostgreSQL container
echo -n "Checking PostgreSQL container... "
if docker ps | grep -q n8n-postgres; then
    echo -e "${GREEN}✓${NC}"
    
    # Check PostgreSQL health
    echo -n "Checking PostgreSQL health... "
    if docker exec n8n-postgres pg_isready -U "$DB_USER" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC}"
    else
        echo -e "${RED}✗${NC}"
        EXIT_CODE=1
    fi
else
    echo -e "${RED}✗${NC} (not running)"
    EXIT_CODE=1
fi

# Check n8n container
echo -n "Checking n8n container... "
if docker ps | grep -q " n8n$"; then
    echo -e "${GREEN}✓${NC}"
    
    # Check n8n health
    echo -n "Checking n8n health endpoint... "
    if curl -s http://localhost:$N8N_PORT/healthz > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC}"
    else
        echo -e "${RED}✗${NC}"
        EXIT_CODE=1
    fi
    
    # Check disk usage
    echo -n "Checking data directory... "
    if [ -d "$PROJECT_ROOT/data/n8n" ]; then
        SIZE=$(du -sh "$PROJECT_ROOT/data/n8n" 2>/dev/null | cut -f1)
        echo -e "${GREEN}✓${NC} (Size: $SIZE)"
    else
        echo -e "${YELLOW}⚠${NC} (No data directory)"
    fi
else
    echo -e "${RED}✗${NC} (not running)"
    EXIT_CODE=1
fi

# Check recent logs for errors
echo -n "Checking for recent errors... "
ERROR_COUNT=$(docker logs n8n --since 5m 2>&1 | grep -i "error" | wc -l)
if [ "$ERROR_COUNT" -gt 0 ]; then
    echo -e "${YELLOW}⚠${NC} (Found $ERROR_COUNT recent errors)"
else
    echo -e "${GREEN}✓${NC} (No recent errors)"
fi

# Display system resources
echo ""
echo "System Resources:"
echo "  CPU Usage:  $(docker stats n8n --no-stream --format "table {{.CPUPerc}}" | tail -n 1)"
echo "  Memory:     $(docker stats n8n --no-stream --format "table {{.MemUsage}}" | tail -n 1)"

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo -e "${GREEN}All health checks passed!${NC}"
else
    echo -e "${RED}Some health checks failed!${NC}"
    echo "View logs with: ./scripts/logs.sh"
fi

exit $EXIT_CODE


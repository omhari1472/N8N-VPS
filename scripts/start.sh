#!/bin/bash

# n8n Start Script
# This script starts the n8n server with proper checks and health verification

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo -e "${GREEN}Starting n8n self-hosted server...${NC}"

# Check if .env file exists
if [ ! -f "$PROJECT_ROOT/config/.env" ]; then
    echo -e "${RED}Error: .env file not found!${NC}"
    echo "Please copy config/.env.example to config/.env and configure it."
    exit 1
fi

# Load environment variables
export $(cat "$PROJECT_ROOT/config/.env" | grep -v '^#' | xargs)

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}Error: Docker is not running!${NC}"
    echo "Please start Docker and try again."
    exit 1
fi

# Check if Docker Compose is available
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo -e "${RED}Error: Docker Compose is not installed!${NC}"
    exit 1
fi

# Use 'docker compose' if available (newer syntax), otherwise 'docker-compose'
DOCKER_COMPOSE_CMD="docker compose"
if ! docker compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
fi

# Navigate to docker directory
cd "$PROJECT_ROOT/docker"

# Check if containers are already running
if [ "$($DOCKER_COMPOSE_CMD ps -q)" ]; then
    echo -e "${YELLOW}Containers are already running.${NC}"
    echo "Use ./scripts/restart.sh to restart, or ./scripts/stop.sh to stop first."
    exit 0
fi

# Start services
echo -e "${GREEN}Starting Docker containers...${NC}"
$DOCKER_COMPOSE_CMD up -d

# Wait for services to be healthy
echo -e "${YELLOW}Waiting for services to be healthy...${NC}"
sleep 5

# Check PostgreSQL health
echo -n "Checking PostgreSQL health... "
for i in {1..30}; do
    if docker exec n8n-postgres pg_isready -U "$DB_USER" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC}"
        break
    fi
    if [ $i -eq 30 ]; then
        echo -e "${RED}✗${NC}"
        echo -e "${RED}PostgreSQL failed to start properly${NC}"
        exit 1
    fi
    sleep 2
done

# Check n8n health
echo -n "Checking n8n health... "
for i in {1..30}; do
    if curl -s http://localhost:$N8N_PORT/healthz > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC}"
        break
    fi
    if [ $i -eq 30 ]; then
        echo -e "${RED}✗${NC}"
        echo -e "${RED}n8n failed to start properly${NC}"
        echo "Check logs with: ./scripts/logs.sh"
        exit 1
    fi
    sleep 2
done

echo ""
echo -e "${GREEN}✓ n8n server is running!${NC}"
echo ""
echo "Access n8n at:"
echo -e "  Local:  ${GREEN}http://localhost:${N8N_PORT}${NC}"
echo ""
echo "Useful commands:"
echo "  View logs:    ./scripts/logs.sh"
echo "  Stop server:  ./scripts/stop.sh"
echo "  Restart:      ./scripts/restart.sh"
echo ""


#!/bin/bash

# n8n Stop Script
# This script gracefully stops the n8n server

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo -e "${YELLOW}Stopping n8n self-hosted server...${NC}"

# Use 'docker compose' if available, otherwise 'docker-compose'
DOCKER_COMPOSE_CMD="docker compose"
if ! docker compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
fi

# Navigate to docker directory
cd "$PROJECT_ROOT/docker"

# Check if containers are running
if [ ! "$($DOCKER_COMPOSE_CMD ps -q)" ]; then
    echo -e "${YELLOW}No containers are running.${NC}"
    exit 0
fi

# Stop services gracefully
echo -e "${YELLOW}Stopping Docker containers...${NC}"
$DOCKER_COMPOSE_CMD down

echo -e "${GREEN}✓ n8n server stopped successfully${NC}"


#!/bin/bash

# n8n Logs Script
# This script displays logs from n8n and PostgreSQL containers

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Use 'docker compose' if available, otherwise 'docker-compose'
DOCKER_COMPOSE_CMD="docker compose"
if ! docker compose version &> /dev/null; then
    DOCKER_COMPOSE_CMD="docker-compose"
fi

# Navigate to docker directory
cd "$PROJECT_ROOT/docker"

# Parse arguments
FOLLOW=""
SERVICE=""
LINES=100

while [[ $# -gt 0 ]]; do
    case $1 in
        -f|--follow)
            FOLLOW="--follow"
            shift
            ;;
        -t|--tail)
            LINES=$2
            shift 2
            ;;
        -n|--n8n)
            SERVICE="n8n"
            shift
            ;;
        -p|--postgres|--db)
            SERVICE="postgres"
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  -f, --follow       Follow log output (like tail -f)"
            echo "  -t, --tail NUM     Show last NUM lines (default: 100)"
            echo "  -n, --n8n         Show only n8n logs"
            echo "  -p, --postgres    Show only PostgreSQL logs"
            echo "  -h, --help        Show this help message"
            echo ""
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Display logs
if [ -n "$SERVICE" ]; then
    $DOCKER_COMPOSE_CMD logs $FOLLOW --tail $LINES $SERVICE
else
    $DOCKER_COMPOSE_CMD logs $FOLLOW --tail $LINES


#!/bin/bash

# n8n Restart Script
# This script restarts the n8n server

set -e

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Restarting n8n self-hosted server..."

# Run stop then start
"$SCRIPT_DIR/stop.sh"
echo ""
"$SCRIPT_DIR/start.sh"


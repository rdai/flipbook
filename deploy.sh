#!/bin/bash
set -e

SSH_KEY="$HOME/.ssh/newserver.pem"
SSH_USER="ubuntu"
SSH_HOST="46.137.218.235"
REMOTE_DIR="/var/www/html/flipbook"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/app/build/web"

# Check key exists
if [ ! -f "$SSH_KEY" ]; then
  echo "SSH key not found at $SSH_KEY"
  exit 1
fi

echo "Building..."
cd "$SCRIPT_DIR/app"
../flutter/bin/flutter build web

echo "Deploying web build to $SSH_HOST:$REMOTE_DIR ..."
rsync -avz --delete \
  -e "ssh -i $SSH_KEY -o StrictHostKeyChecking=accept-new" \
  "$BUILD_DIR/" \
  "$SSH_USER@$SSH_HOST:$REMOTE_DIR/"

echo "Deploying scripts to $SSH_HOST:/home/$SSH_USER/flipbook-scripts ..."
rsync -avz --exclude='node_modules' \
  -e "ssh -i $SSH_KEY -o StrictHostKeyChecking=accept-new" \
  "$SCRIPT_DIR/scripts/" \
  "$SSH_USER@$SSH_HOST:/home/$SSH_USER/flipbook-scripts/"

echo "Done. https://story.surehope.net"

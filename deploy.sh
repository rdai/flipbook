#!/bin/bash
set -e

SSH_KEY="$HOME/.ssh/newserver.pem"
SSH_USER="ubuntu"
SSH_HOST="46.137.218.235"
REMOTE_WEB="/var/www/html/flipbook"
REMOTE_STORIES="$REMOTE_WEB/stories"
REMOTE_SCRIPTS="/home/$SSH_USER/flipbook-scripts"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/app/build/web"
STORIES_DIR="$SCRIPT_DIR/app/assets/stories"

SSH="ssh -i $SSH_KEY -o StrictHostKeyChecking=accept-new"

# Check key exists
if [ ! -f "$SSH_KEY" ]; then
  echo "SSH key not found at $SSH_KEY"
  exit 1
fi

echo "Building..."
cd "$SCRIPT_DIR/app"
../flutter/bin/flutter build web

echo "Deploying web build to $SSH_HOST:$REMOTE_WEB ..."
rsync -avz --delete \
  -e "$SSH" \
  "$BUILD_DIR/" \
  "$SSH_USER@$SSH_HOST:$REMOTE_WEB/"

echo "Deploying story content to $SSH_HOST:$REMOTE_STORIES ..."
rsync -avz \
  -e "$SSH" \
  "$STORIES_DIR/" \
  "$SSH_USER@$SSH_HOST:$REMOTE_STORIES/"

echo "Generating stories/index.json on server ..."
$SSH "$SSH_USER@$SSH_HOST" "
  cd $REMOTE_STORIES &&
  ls -d story_*/ 2>/dev/null \
    | sed 's|/||' \
    | sort -t_ -k2 -n \
    | python3 -c \"import sys,json; print(json.dumps([l.strip() for l in sys.stdin]))\" \
    > index.json
"

echo "Deploying scripts to $SSH_HOST:$REMOTE_SCRIPTS ..."
rsync -avz --exclude='node_modules' \
  -e "$SSH" \
  "$SCRIPT_DIR/scripts/" \
  "$SSH_USER@$SSH_HOST:$REMOTE_SCRIPTS/"

echo "Done. https://story.surehope.net"

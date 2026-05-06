#!/bin/bash
# Starts a CORS-enabled stories server then launches flutter run.
# The stories server is killed automatically when flutter exits.
set -e
cd "$(dirname "$0")"

python3 serve.py --stories-only &
STORIES_PID=$!
trap "kill $STORIES_PID 2>/dev/null" EXIT

cd app
flutter run -d chrome --dart-define=STORIES_BASE=http://localhost:8081/stories/

#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/simple-notes-manager-264027-264036/notes_native_app"
cd "$WORKSPACE"
export DISPLAY=${DISPLAY:-:99}
# Prefer local electron binary; start app in background and print only PID to stdout on success
ELECTRON_BIN="./node_modules/.bin/electron"
if [ ! -x "$ELECTRON_BIN" ]; then echo "Local electron binary missing" >&2; exit 1; fi
# Start electron pointing to main - ensure logs to electron.log
"$ELECTRON_BIN" . > electron.log 2>&1 &
PID=$!
# print only PID
echo "$PID"

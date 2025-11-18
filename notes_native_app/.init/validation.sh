#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/simple-notes-manager-264027-264036/notes_native_app"
cd "$WORKSPACE"
export DISPLAY=${DISPLAY:-:99}
if [ -z "${DISPLAY:-}" ]; then echo "ERROR: DISPLAY not set" >&2; exit 12; fi
# Optional X sanity check
if command -v xdpyinfo >/dev/null 2>&1; then xdpyinfo -display "$DISPLAY" >/dev/null 2>&1 || { echo "Warning: X server not responding on $DISPLAY" >&2; }; fi
# Ensure local electron binary exists
if [ -x ./node_modules/.bin/electron ]; then ./node_modules/.bin/electron --version > electron_version.txt 2>&1 || true; else echo "ERROR: Local electron binary missing; aborting validation" >&2; exit 13; fi
# Ensure pack exists (create if absent)
if [ -z "$(ls -1t ./*.tgz 2>/dev/null || true)" ]; then npm pack --silent >/dev/null 2>&1 || true; fi
# Start app via scaffold start-bg.sh and capture PID (start-bg prints only PID to stdout on success)
PID_OUTPUT=$(./start-bg.sh 2>start_bg.err || true)
# Validate PID is numeric
if [[ "$PID_OUTPUT" =~ ^[0-9]+$ ]]; then PID="$PID_OUTPUT"; else echo "ERROR: start-bg.sh did not return numeric PID. stdout: '$PID_OUTPUT' stderr: '$(cat start_bg.err 2>/dev/null || true)'" >&2; exit 14; fi
# wait up to 12s for process
i=0; while [ $i -lt 12 ]; do if ps -p "$PID" >/dev/null 2>&1; then break; fi; sleep 1; i=$((i+1)); done
if ! ps -p "$PID" >/dev/null 2>&1; then echo "ERROR: app failed to start, see electron.log" >&2; tail -n 200 electron.log 2>/dev/null || true; exit 15; fi
echo "app-started:$PID"
# collect evidence
./node_modules/.bin/electron --version 2>/dev/null || true
sleep 1
# Stop app cleanly
kill "$PID" >/dev/null 2>&1 || true
sleep 2
if ps -p "$PID" >/dev/null 2>&1; then kill -9 "$PID" >/dev/null 2>&1 || true; fi
echo "validation-complete"

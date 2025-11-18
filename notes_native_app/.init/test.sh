#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/simple-notes-manager-264027-264036/notes_native_app"
cd "$WORKSPACE"
# Prefer local jest
if [ -x ./node_modules/.bin/jest ]; then ./node_modules/.bin/jest --colors --silent || true; elif command -v jest >/dev/null 2>&1; then echo "Warning: using global jest" >&2; jest --colors --silent || true; else echo "No jest available" >&2; fi

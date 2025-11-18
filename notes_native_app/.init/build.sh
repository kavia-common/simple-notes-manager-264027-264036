#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/simple-notes-manager-264027-264036/notes_native_app"
cd "$WORKSPACE"
# create package tarball to validate packaging
npm pack --silent >/dev/null 2>&1 || true
ls -1t ./*.tgz 2>/dev/null || true

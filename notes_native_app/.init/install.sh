#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/simple-notes-manager-264027-264036/notes_native_app"
cd "$WORKSPACE"
# Ensure NODE_ENV persistence
if [ ! -f /etc/profile.d/node_env.sh ]; then
echo 'export NODE_ENV=development' | sudo tee /etc/profile.d/node_env.sh >/dev/null
fi
# Validate node/npm
if ! command -v node >/dev/null 2>&1; then echo "ERROR: node not found. Install Node >=16." >&2; exit 2; fi
NODE_V=$(node -v 2>/dev/null || true)
if [[ ! "$NODE_V" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]]; then echo "ERROR: unexpected node version string: ${NODE_V:-missing}. Require Node >=16." >&2; exit 4; fi
NODE_MAJOR=$(echo "$NODE_V" | sed 's/^v//' | cut -d. -f1)
if [ "$NODE_MAJOR" -lt 16 ]; then echo "ERROR: Node >=16 required. Found $NODE_V" >&2; exit 5; fi
NPM_V=$(npm -v 2>/dev/null || echo "unknown")
# Choose electron heuristic
ELECTRON_VER="^25.0.0"; [ "$NODE_MAJOR" -lt 18 ] && ELECTRON_VER="^22.0.0"
# Minimal system libs - tolerant list
REQUIRED_PKGS=(libgtk-3-0 libgbm1 libx11-6 libxkbcommon0 libnss3 libasound2 fonts-liberation libatk-1.0-0 libgdk-pixbuf2.0-0 libxss1 libxcomposite1 libxrandr2 libxcursor1)
if command -v apt-get >/dev/null 2>&1; then
  MISSING=()
  for pkg in "${REQUIRED_PKGS[@]}"; do dpkg -s "$pkg" >/dev/null 2>&1 || MISSING+=("$pkg"); done
  if [ ${#MISSING[@]} -gt 0 ]; then
    sudo apt-get update -q >/dev/null 2>&1 || true
    sudo apt-get install -y -qq "${MISSING[@]}" >/tmp/apt_install.log 2>&1 || { echo "WARNING: apt-get install had errors; continuing. See /tmp/apt_install.log" >&2; }
  fi
fi
# Ensure package.json exists
if [ ! -f package.json ]; then echo "ERROR: package.json missing; run scaffold step" >&2; exit 6; fi
# Snapshot package.json
PKG_BEFORE=$(mktemp)
cat package.json > "$PKG_BEFORE"
# Add electron and jest to devDependencies if absent (preserve existing versions)
node -e "const f='./package.json',fs=require('fs');const p=fs.existsSync(f)?JSON.parse(fs.readFileSync(f)):{name:'simple-notes-manager',version:'0.1.0'};p.dependencies=p.dependencies||{};p.devDependencies=p.devDependencies||{};if(!p.devDependencies.electron) p.devDependencies.electron='${ELECTRON_VER}'; if(!p.devDependencies.jest) p.devDependencies.jest='^29.0.0';fs.writeFileSync(f,JSON.stringify(p,null,2))"
# Detect change
if ! cmp -s "$PKG_BEFORE" package.json; then PKG_CHANGED=true; else PKG_CHANGED=false; fi
rm -f "$PKG_BEFORE"
# Choose package manager
USE_YARN=false; [ -f yarn.lock ] && USE_YARN=true
LOG=install.log
if $USE_YARN; then
  yarn install --silent >"$LOG" 2>&1 || { echo "yarn install failed, see $WORKSPACE/$LOG" >&2; tail -n 200 "$LOG" >&2 || true; exit 7; }
else
  if [ -f package-lock.json ] && [ "$PKG_CHANGED" = false ]; then
    npm ci --no-audit --no-fund --loglevel=error >"$LOG" 2>&1 || { echo "npm ci failed, see $WORKSPACE/$LOG" >&2; tail -n 200 "$LOG" >&2 || true; exit 8; }
  else
    npm i --no-audit --no-fund --loglevel=error >"$LOG" 2>&1 || { echo "npm install failed, see $WORKSPACE/$LOG" >&2; tail -n 200 "$LOG" >&2 || true; exit 9; }
  fi
fi
# Verify local electron binary and report versions
ELECTRON_V_LOCAL="missing"
if [ -x ./node_modules/.bin/electron ]; then
  ELECTRON_V_LOCAL=$(./node_modules/.bin/electron --version 2>/dev/null || true)
fi
GLOBAL_JEST_VER=$(command -v jest >/dev/null 2>&1 && jest --version 2>/dev/null || echo "none")
LOCAL_JEST_SPEC=$(node -e "try{const p=require('./package.json');console.log((p.devDependencies&&p.devDependencies.jest)||'none')}catch(e){console.log('none')}")
# Prefer local jest binary path
LOCAL_JEST_BIN="./node_modules/.bin/jest"
LOCAL_JEST_VER="none"
if [ -x "$LOCAL_JEST_BIN" ]; then
  LOCAL_JEST_VER=$($LOCAL_JEST_BIN --version 2>/dev/null || echo "unknown")
fi
echo "node=$NODE_V npm=$NPM_V electron_local=${ELECTRON_V_LOCAL:-unknown} local_jest_spec=$LOCAL_JEST_SPEC local_jest_bin_ver=$LOCAL_JEST_VER global_jest=$GLOBAL_JEST_VER"
if [ ! -x "$LOCAL_JEST_BIN" ] && [ "$GLOBAL_JEST_VER" != "none" ]; then
  echo "WARNING: using global jest ($GLOBAL_JEST_VER) as fallback; behavior may differ from project's devDependency $LOCAL_JEST_SPEC" >&2
fi

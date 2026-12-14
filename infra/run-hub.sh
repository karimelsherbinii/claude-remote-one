#!/bin/zsh
# Starts the hub for launchd: launchd gives a bare environment, so build PATH
# here, keep the Mac awake while the hub runs, and never bill the API.
set -eu

HUB_DIR="${0:A:h}/../hub"
NODE_DIR="$(ls -d "$HOME"/.nvm/versions/node/v*/bin 2>/dev/null | sort -V | tail -1)"
export PATH="${NODE_DIR:+$NODE_DIR:}$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
unset ANTHROPIC_API_KEY

cd "$HUB_DIR"
# node_modules is not in git and has been wiped once (2026-11-25); without it
# every start fails, so restore it from the lockfile instead of crash-looping.
if [[ ! -d node_modules/tsx ]]; then
  echo "$(date -u +%FT%TZ) node_modules missing, running npm ci"
  npm ci --no-audit --no-fund
fi
exec /usr/bin/caffeinate -i node --import tsx src/server.ts

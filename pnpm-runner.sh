#!/usr/bin/env bash
set -euo pipefail

# Ensure Node & pnpm paths are resolved from fnm or system
FNM_PATHS=(
    "$HOME/.local/share/fnm/node-versions/v24.12.0/installation/bin"
    "$HOME/.local/share/fnm/node-versions/v22.22.0/installation/bin"
    "$HOME/.local/bin"
    "$HOME/bin"
    "/usr/local/bin"
)

for p in "${FNM_PATHS[@]}"; do
    if [ -d "$p" ]; then
        export PATH="$p:$PATH"
    fi
done

if ! command -v pnpm &>/dev/null; then
    echo "Error: pnpm binary not found in PATH." >&2
    echo "Please ensure pnpm is installed: npm install -g pnpm" >&2
    exit 1
fi

exec pnpm "$@"

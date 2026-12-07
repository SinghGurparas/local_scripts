#!/usr/bin/env bash
# local_scripts/agy-pre-tool.sh: Wrapper to locate and run antigravity-command-guard.py
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUARD_SCRIPT="$SCRIPT_DIR/antigravity-command-guard.py"

if [ -f "$GUARD_SCRIPT" ]; then
  exec python3 "$GUARD_SCRIPT"
elif [ -f "./local_scripts/antigravity-command-guard.py" ]; then
  exec python3 "./local_scripts/antigravity-command-guard.py"
elif [ -f "../local_scripts/antigravity-command-guard.py" ]; then
  exec python3 "../local_scripts/antigravity-command-guard.py"
else
  # Fallback: allow by default if guard script not found
  echo '{"decision": "allow"}'
fi

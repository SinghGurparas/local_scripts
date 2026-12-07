#!/usr/bin/env bash
# local_scripts/agent-runner.sh: Token-optimizing test and command runner
# Strips ANSI escape sequences, isolates actionable failure traces, and limits token volume.
set -o pipefail

if [ $# -eq 0 ]; then
  echo "Usage: $0 <command> [args...]" >&2
  exit 1
fi

# Execute command and capture merged stdout/stderr
RAW_OUTPUT=$("$@" 2>&1)
EXIT_CODE=$?

# Strip ANSI color codes and terminal cursor sequences portably
CLEAN_OUTPUT=$(echo "$RAW_OUTPUT" | sed -E $'s/\x1B\\[[0-9;]*[a-zA-Z]//g')

if [ $EXIT_CODE -eq 0 ]; then
  # Command succeeded: emit summary tail (max 15 lines)
  echo "$CLEAN_OUTPUT" | tail -n 15
else
  # Command failed: isolate actionable failure lines and stack traces (max 35 lines)
  FILTERED=$(echo "$CLEAN_OUTPUT" | grep -E -i "(error|fail|exception|fatal|cannot find|assertion|status 5)" -B 2 -A 4 | head -n 35)
  if [ -n "$FILTERED" ]; then
    echo "=== Filtered Failure Output (agent-runner) ==="
    echo "$FILTERED"
  else
    echo "=== Command Failure Output (tail 25) ==="
    echo "$CLEAN_OUTPUT" | tail -n 25
  fi
fi

exit $EXIT_CODE

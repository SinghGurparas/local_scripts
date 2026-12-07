#!/usr/bin/env bash
# local_scripts/compress-cmd.sh: Universal output compressor (run or pipe)
# Strips ANSI escape codes and truncates long terminal logs.
set -o pipefail

if [ $# -gt 0 ]; then
  RAW_OUTPUT=$("$@" 2>&1)
  EXIT_CODE=$?
else
  RAW_OUTPUT=$(cat)
  EXIT_CODE=0
fi

CLEAN_OUTPUT=$(echo "$RAW_OUTPUT" | sed -E $'s/\x1B\\[[0-9;]*[a-zA-Z]//g')

if [ $EXIT_CODE -eq 0 ]; then
  echo "$CLEAN_OUTPUT" | tail -n 15
else
  FILTERED=$(echo "$CLEAN_OUTPUT" | grep -E -i "(error|fail|exception|fatal)" -B 2 -A 4 | head -n 35)
  if [ -n "$FILTERED" ]; then
    echo "$FILTERED"
  else
    echo "$CLEAN_OUTPUT" | tail -n 25
  fi
fi

exit $EXIT_CODE

#!/usr/bin/env bash
# Usage: ./local_scripts/find-symbol.sh <symbol-name> [target-dir-or-file]
# Polyglot symbol finder for functions, classes, types, structs, variables, object keys, and methods.
# Supports JS/TS, Python, Go, Rust, Java, C/C++, and Shell.
set -o pipefail

SYMBOL="$1"
TARGET_DIR="${2:-.}"

if [ -z "$SYMBOL" ]; then
  echo "Usage: $0 <symbol-name> [target-dir-or-file]" >&2
  exit 1
fi

if [ ! -e "$TARGET_DIR" ]; then
  echo "Error: target path '$TARGET_DIR' does not exist" >&2
  exit 1
fi

PATTERN="(def|class|fn|func|function|interface|type|struct|enum|trait|const|let|var|val)[[:space:]]+${SYMBOL}([[:space:]]|[(:;=]|$)|func[[:space:]]+\([^)]+\)[[:space:]]+${SYMBOL}[[:space:]]*\(|(^|:)[[:space:]]*((static|public|private|protected|override)[[:space:]]+)*(async[[:space:]]+)?${SYMBOL}[[:space:]]*\(|(^|:)[[:space:]]*['\"]?${SYMBOL}['\"]?[[:space:]]*:|(exports\.|module\.exports\.|\.)${SYMBOL}[[:space:]]*=([^=]|$)|module\.exports[[:space:]]*=[[:space:]]*${SYMBOL}([[:space:]]|;|$)|export[[:space:]]+default[[:space:]]+${SYMBOL}([[:space:]]|;|$)|\b${SYMBOL}[[:space:]]*:[[:space:]]*async[[:space:]]*\(|(^|:)[[:space:]]*${SYMBOL}[[:space:]]*(,|$|\})|(const|let|var)[[:space:]]*\{[^}]{0,80}\b${SYMBOL}\b"

# If TARGET_DIR is a single file, run direct search on that file
if [ -f "$TARGET_DIR" ]; then
  RESULTS=$(grep -H -n -F "$SYMBOL" "$TARGET_DIR" 2>/dev/null | grep -E "$PATTERN" | head -n 15)
  if [ -n "$RESULTS" ]; then
    echo "$RESULTS"
    exit 0
  fi
  exit 1
fi

# If inside a git repository, use two-stage fast lookup:
# Stage 1: git grep -F <SYMBOL> (Boyer-Moore literal search across files, ~0.05s)
# Stage 2: grep -E <PATTERN> (filter declarations from matching lines only)
if git -C "$TARGET_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  RESULTS=$(git -C "$TARGET_DIR" grep --untracked -n -F "$SYMBOL" 2>/dev/null | grep -E "$PATTERN" | head -n 15)
  if [ -n "$RESULTS" ]; then
    if [ "$TARGET_DIR" != "." ] && [ "$TARGET_DIR" != "./" ]; then
      PREFIX="${TARGET_DIR%/}/"
      echo "$RESULTS" | awk -v prefix="$PREFIX" '{print prefix $0}'
    else
      echo "$RESULTS"
    fi
    exit 0
  fi
  exit 1
fi

# Fallback to portable two-stage grep with comprehensive exclusions when not in a git repo
RESULTS=$(grep -rnF \
  --exclude-dir={node_modules,vendor,.venv,venv,target,dist,build,out,coverage,.docker,.git,.claude,.gemini,.antigravity} \
  --exclude='*.json' --exclude='*.map' --exclude='*.lock' \
  "$SYMBOL" "$TARGET_DIR" 2>/dev/null | grep -E "$PATTERN" | head -n 15)

if [ -n "$RESULTS" ]; then
  echo "$RESULTS"
  exit 0
fi

exit 1

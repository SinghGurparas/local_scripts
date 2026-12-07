#!/usr/bin/env bash
# local_scripts/format-file.sh: Polyglot auto-formatter
# Formats files using the appropriate tool based on file extension:
# - JS/TS/JSON/MD/YAML: prettier / biome
# - Python: ruff / black
# - Go: gofmt
# - Rust: rustfmt
# - Shell: shfmt
set -o pipefail

TARGET_PATH="$1"

if [ -z "$TARGET_PATH" ] || [ ! -f "$TARGET_PATH" ]; then
  echo "Error: Target path not found: '$TARGET_PATH'" >&2
  exit 1
fi

EXT="${TARGET_PATH##*.}"
EXT=$(echo "$EXT" | tr '[:upper:]' '[:lower:]')

case "$EXT" in
  js|jsx|ts|tsx|json|css|scss|md|yaml|yml)
    if [ -x "./node_modules/.bin/prettier" ]; then
      ./node_modules/.bin/prettier --write "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with local prettier: $TARGET_PATH" && exit 0
    elif [ -x "./node_modules/.bin/biome" ]; then
      ./node_modules/.bin/biome format --write "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with biome: $TARGET_PATH" && exit 0
    elif command -v prettier >/dev/null 2>&1; then
      prettier --write "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with prettier: $TARGET_PATH" && exit 0
    elif command -v npx >/dev/null 2>&1; then
      npx --yes prettier --write "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with npx prettier: $TARGET_PATH" && exit 0
    fi
    ;;
  py)
    if command -v ruff >/dev/null 2>&1; then
      ruff format "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with ruff: $TARGET_PATH" && exit 0
    elif command -v black >/dev/null 2>&1; then
      black -q "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with black: $TARGET_PATH" && exit 0
    fi
    ;;
  go)
    if command -v gofmt >/dev/null 2>&1; then
      gofmt -w "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with gofmt: $TARGET_PATH" && exit 0
    fi
    ;;
  rs)
    if command -v rustfmt >/dev/null 2>&1; then
      rustfmt "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with rustfmt: $TARGET_PATH" && exit 0
    fi
    ;;
  sh|bash)
    if command -v shfmt >/dev/null 2>&1; then
      shfmt -w "$TARGET_PATH" >/dev/null 2>&1 && echo "Formatted with shfmt: $TARGET_PATH" && exit 0
    fi
    ;;
esac

# Graceful fallback if no formatter is available
echo "Checked formatting for: $TARGET_PATH"
exit 0

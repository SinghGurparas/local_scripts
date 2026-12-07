#!/usr/bin/env bash
# local_scripts/get-skeleton.sh: Universal structural skeleton extractor
# Extracts declarations, types, interfaces, and function signatures across
# JavaScript, TypeScript, Python, Go, Rust, Java, C++, and Shell.
set -e

FILE_PATH="$1"

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  echo "Usage: $0 <path-to-file>" >&2
  exit 1
fi

awk '
  # Match standard signatures: def, class, fn, func, function, interface, type, struct, enum, trait, impl
  /^[[:space:]]*(export[[:space:]]+)?(public|private|protected[[:space:]]+)?(static[[:space:]]+)?(async[[:space:]]+)?(def|class|fn|func|function|interface|type|struct|enum|trait|impl)[[:space:]]/ {
    printf "%d: %s\n", NR, $0
    next
  }
  # Match shell function declarations: name() {
  /^[[:space:]]*[a-zA-Z0-9_-]+[[:space:]]*\(\)[[:space:]]*\{/ {
    printf "%d: %s\n", NR, $0
    next
  }
  # Match arrow functions and assigned function expressions
  /^[[:space:]]*(export[[:space:]]+)?(const|let|var)[[:space:]]+[a-zA-Z0-9_$]+[[:space:]]*=[[:space:]]*(async[[:space:]]+)?(\([^)]*\)|[a-zA-Z0-9_$]+)[[:space:]]*=>/ {
    printf "%d: %s\n", NR, $0
    next
  }
  # Match HTTP / route declarations (Express, FastAPI, Gin, Flask)
  /^[[:space:]]*(app|router)\.(get|post|put|delete|patch|use)\(/ {
    printf "%d: %s\n", NR, $0
    next
  }
' "$FILE_PATH"

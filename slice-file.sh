#!/usr/bin/env bash
# Usage: ./local_scripts/slice-file.sh path/to/file.ts <target-line> <buffer-radius>
FILE="$1"
LINE="$2"
RADIUS="${3:-25}"

START=$(( LINE - RADIUS > 1 ? LINE - RADIUS : 1 ))
END=$(( LINE + RADIUS ))

sed -n "${START},${END}p" "$FILE"

#!/usr/bin/env bash
# local_scripts/claude-pre-tool-scratchpad.sh
# PreToolUse hook for Claude Code to prevent corruption of .scratchpad.md
set -eo pipefail

python3 - << 'PYEOF'
import sys, json

try:
    raw = sys.stdin.read()
    if not raw.strip():
        sys.exit(0)
    payload = json.loads(raw)
except Exception:
    sys.exit(0)

tool_name = payload.get("tool_name", "")
tool_input = payload.get("tool_input", {})
file_path = tool_input.get("file_path", "")

if not file_path or not (file_path == ".scratchpad.md" or file_path.endswith("/.scratchpad.md")):
    sys.exit(0)

# If tool is Write, BLOCK IT!
if tool_name == "Write":
    sys.stderr.write(
        "❌ BLOCKED BY PRE-TOOL GUARD: Direct full-file 'Write' on .scratchpad.md is prohibited!\n\n"
        "REASON: .scratchpad.md is a persistent indexed log with >8,000 lines. Rewriting it via Write "
        "truncates content, strips code blocks, and breaks glossary/body 1:1 invariants.\n\n"
        "CORRECT ACTION:\n"
        "1. To add a new note/task trace, run:\n"
        "   ./local_scripts/append-scratchpad.sh <section> \"<title>\" \"<glossary-summary>\" [content-or-file]\n"
        "   Example:\n"
        "   ./local_scripts/append-scratchpad.sh 2.1 \"Investigation Trace (2026-11-04)\" \"Analyzed submit endpoint.\" \"Details here...\"\n\n"
        "2. To edit an existing note, read its exact lines via:\n"
        "   ./local_scripts/read-scratchpad-glossary.sh --entry X.Y.NN\n"
        "   then use the Edit tool for a surgical replacement of just that body block, and run:\n"
        "   ./local_scripts/rebuild-scratchpad.sh\n"
    )
    sys.exit(2)

# If tool is Edit, check if it attempts to edit META line
if tool_name == "Edit":
    old_string = tool_input.get("old_string", "")
    if "<!-- META" in old_string or "GLOSSARY_LINES=" in old_string:
        sys.stderr.write(
            "❌ BLOCKED BY PRE-TOOL GUARD: Manual edits to the META line in .scratchpad.md are prohibited!\n"
            "Run ./local_scripts/rebuild-scratchpad.sh instead to automatically compute GLOSSARY_LINES and validate.\n"
        )
        sys.exit(2)

sys.exit(0)
PYEOF

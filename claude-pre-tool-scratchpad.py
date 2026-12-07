#!/usr/bin/env python3
"""
local_scripts/claude-pre-tool-scratchpad.py
PreToolUse hook for Claude Code to enforce scratchpad integrity and prevent corruption.
"""

import sys
import json
import os

def main():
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

    # Normalize file path
    base_name = os.path.basename(file_path)
    if base_name != ".scratchpad.md":
        sys.exit(0)

    # 1. Block full-file Write tool on .scratchpad.md
    if tool_name == "Write":
        sys.stderr.write(
            "\n"
            "================================================================================\n"
            "❌ BLOCKED BY PRE-TOOL GUARD: Direct full-file 'Write' on .scratchpad.md is PROHIBITED!\n"
            "================================================================================\n"
            "REASON:\n"
            "  .scratchpad.md is a persistent, indexed ledger (>8,000 lines). Using 'Write' truncates\n"
            "  content, corrupts code fences, and breaks glossary/body 1:1 invariants.\n\n"
            "HOW TO PROCEED:\n"
            "  A. To add a new note, task trace, or mistake:\n"
            "     Run: ./local_scripts/append-scratchpad.sh <section> \"<title>\" \"<summary>\" \"<content>\"\n"
            "     Example:\n"
            "       ./local_scripts/append-scratchpad.sh 2.1 \"Title (2026-11-04)\" \"Brief summary\" \"Markdown body\"\n\n"
            "  B. To edit an existing note:\n"
            "     1. Locate exact lines: ./local_scripts/read-scratchpad-glossary.sh --entry X.Y.NN\n"
            "     2. Use 'Edit' tool for a surgical replacement of that specific body block.\n"
            "     3. Run: ./local_scripts/rebuild-scratchpad.sh\n"
            "================================================================================\n\n"
        )
        sys.exit(2)

    # 2. Block manual edits to META line
    if tool_name == "Edit":
        old_string = tool_input.get("old_string", "")
        if "<!-- META" in old_string or "GLOSSARY_LINES=" in old_string or "SECTION_COUNT=" in old_string:
            sys.stderr.write(
                "\n"
                "================================================================================\n"
                "❌ BLOCKED BY PRE-TOOL GUARD: Manual edits to the META line in .scratchpad.md are PROHIBITED!\n"
                "================================================================================\n"
                "REASON:\n"
                "  GLOSSARY_LINES and SECTION_COUNT must be computed automatically to prevent drift.\n\n"
                "HOW TO PROCEED:\n"
                "  Run: ./local_scripts/rebuild-scratchpad.sh\n"
                "  It will recalculate META boundaries and validate 100% integrity.\n"
                "================================================================================\n\n"
            )
            sys.exit(2)

    sys.exit(0)

if __name__ == "__main__":
    main()

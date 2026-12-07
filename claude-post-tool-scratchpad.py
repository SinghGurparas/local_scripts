#!/usr/bin/env python3
"""
local_scripts/claude-post-tool-scratchpad.py
PostToolUse hook for Claude Code to automatically validate .scratchpad.md after any Edit.
"""

import sys
import json
import os
import subprocess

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

    base_name = os.path.basename(file_path)
    if base_name != ".scratchpad.md":
        sys.exit(0)

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    rebuild_script = os.path.join(repo_root, "local_scripts", "rebuild-scratchpad.sh")
    validate_script = os.path.join(repo_root, "local_scripts", "read-scratchpad-glossary.sh")
    scratchpad_path = os.path.join(repo_root, ".scratchpad.md")

    # Run rebuild to recompute META lines and check 1:1 anchors
    res_rebuild = subprocess.run([rebuild_script, scratchpad_path], capture_output=True, text=True)
    if res_rebuild.returncode != 0:
        sys.stderr.write(
            f"\n❌ POST-TOOL INTEGRITY CHECK FAILED on .scratchpad.md:\n"
            f"{res_rebuild.stderr or res_rebuild.stdout}\n"
            f"You MUST remediate .scratchpad.md before concluding this step!\n"
        )
        sys.exit(1)

    sys.exit(0)

if __name__ == "__main__":
    main()

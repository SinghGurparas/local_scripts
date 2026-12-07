#!/usr/bin/env python3
"""
local_scripts/antigravity-command-guard.py: Antigravity PreToolUse hook for command safety.
Auto-allows all non-destructive commands while blocking/asking for prohibited operations:
- git commit
- git reset --hard
- git push
- destructive rm (e.g., rm -rf *, rm -rf /, deleting entire trees)
- git clean -f
- git restore .
- git checkout -- .
- reset-agent-context.sh --hard
"""
import sys
import json
import os
import re

# List of prohibited command patterns (regexes)
PROHIBITED_PATTERNS = [
    # git commit
    (r"\bgit\s+(?:-[^\s]+\s+)*commit\b", "git commit is not allowed autonomously"),
    # git reset --hard
    (r"\bgit\s+(?:-[^\s]+\s+)*reset\s+--hard\b", "git reset --hard is destructive and not allowed"),
    # git push (origin or any remote/branch)
    (r"\bgit\s+(?:-[^\s]+\s+)*push\b", "git push is not allowed autonomously"),
    # destructive rm (rm -rf *, rm -rf /, rm -r *, rm -rf ., rm * etc)
    (r"\brm\s+-[^\s]*[rf][^\s]*\s+(\*|\/|\.|\.\/|~|\$HOME)\b", "destructive rm targeting broad scope is not allowed"),
    (r"\brm\s+-[^\s]*[rf][^\s]*\s+--no-preserve-root\b", "destructive rm is not allowed"),
    (r"\brm\s+(-[^\s]+\s+)*\*\b", "broad rm * is not allowed"),
    # git clean -f / -fd / -fdx
    (r"\bgit\s+(?:-[^\s]+\s+)*clean\s+-[^\s]*f\b", "git clean is destructive and not allowed"),
    # git restore . / *
    (r"\bgit\s+(?:-[^\s]+\s+)*restore\s+(\.|\*)\b", "git restore . is destructive and not allowed"),
    # git checkout -- .
    (r"\bgit\s+(?:-[^\s]+\s+)*checkout\s+--\s+\.\b", "git checkout -- . is destructive and not allowed"),
    # git branch -D / -d (force delete branch)
    (r"\bgit\s+(?:-[^\s]+\s+)*branch\s+-[dD]\b", "deleting git branches is not allowed autonomously"),
    # git stash drop / clear
    (r"\bgit\s+(?:-[^\s]+\s+)*stash\s+(drop|clear)\b", "dropping stashes is destructive and not allowed"),
    # reset-agent-context.sh --hard
    (r"reset-agent-context\.sh\s+--hard\b", "reset-agent-context.sh --hard wipes scratchpad and is not allowed autonomously"),
    # system wipe commands
    (r"\b(mkfs|dd\s+if=|shutdown|reboot)\b", "system-level destructive command is not allowed"),
]

def check_command(cmd_line):
    for pattern, reason in PROHIBITED_PATTERNS:
        if re.search(pattern, cmd_line, re.IGNORECASE):
            return False, reason
    return True, None

def main():
    raw_input = sys.stdin.read()
    if not raw_input.strip():
        print(json.dumps({"decision": "allow"}))
        return

    try:
        data = json.loads(raw_input)
    except Exception:
        # If parsing fails, fall back to safe ask
        print(json.dumps({"decision": "ask", "reason": "Failed to parse hook payload"}))
        return

    tool_call = data.get("toolCall", {})
    tool_name = tool_call.get("name", "")
    args = tool_call.get("args", {})

    if tool_name == "run_command":
        cmd = args.get("CommandLine", "")
        allowed, reason = check_command(cmd)
        if not allowed:
            # Deny prohibited dangerous operations
            print(json.dumps({
                "decision": "deny",
                "reason": f"Execution blocked by workspace safety policy: {reason} (command: '{cmd}')"
            }))
            return

    # Allow all other commands automatically
    print(json.dumps({
        "decision": "allow",
        "reason": "Pre-approved by workspace command safety guard"
    }))

if __name__ == "__main__":
    main()

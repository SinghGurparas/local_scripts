#!/usr/bin/env bash
# local_scripts/claude-prompt-hook.sh: Injects persistent rule reminders on every user prompt
set -e

# If input is piped (non-interactive), consume it cleanly
if [ ! -t 0 ]; then
  cat > /dev/null 2>&1 || true
fi

python3 - << 'PYEOF'
import json
context = (
    "BEFORE ANY OTHER OUTPUT emit exactly this line: "
    "[C] scratchpad=✓ find-symbol=✓ chat≤3lines=✓ "
    "— then proceed. "

    "HARDEST RULES (most violated): "
    "(1) ALL findings, traces, plans → .scratchpad.md ONLY. Chat = 1–3 lines max, always. "
    "(2) Never grep -r for symbol lookups. Use ./local_scripts/find-symbol.sh <symbol> [dir] for ALL named symbols: "
    "functions, classes, types, interfaces, enums, traits, structs, constants, variables. "
    "Returns ≤15 results; uses git grep in git repos. "
    "find-symbol.sh exit 1 = symbol not found — do NOT fall back to grep; try a different name or scope. "

    "SESSION START ACTION (mandatory): "
    "Run ./local_scripts/read-scratchpad-glossary.sh --section 1.1 && ./local_scripts/read-scratchpad-glossary.sh --body 1.1. "
    "Read every [MISTAKE]-prefixed entry before any work. Run ./local_scripts/read-scratchpad-glossary.sh --validate. "

    "SCRATCHPAD INTEGRITY RULES: "
    "- NEVER use the Write tool on .scratchpad.md (it is blocked by pre-tool guard). "
    "- ALWAYS use ./local_scripts/append-scratchpad.sh <sec> \"<title>\" \"<summary>\" \"<content>\" to append entries. "
    "- For multiple topics/phases: call append-scratchpad.sh separately for EACH entry with unique title & summary. Never reuse IDs. "
    "- For editing existing entries: inspect lines via ./local_scripts/read-scratchpad-glossary.sh --entry X.Y.NN, make surgical Edit to the body block only, and run ./local_scripts/rebuild-scratchpad.sh. "
    "- CODE FENCE SAFETY: NEVER leave an unclosed code block (```) in your content. An unclosed fence corrupts markdown preview for the entire file and inverts all subsequent code blocks. "

    "FILE RULES: "
    "file >150 lines → read-compressed.sh then slice-file.sh, never full Read. "
    "file overview → get-skeleton.sh. "

    "SCOPE: never search from workspace root — target specific service/module dir only. "

    "CONTEXT RESET: run ./local_scripts/reset-agent-context.sh to purge agent caches and re-sync symlinks. "
    "Pass --hard to also wipe .scratchpad.md back to starter template. Use after /clear or when symlinks are stale. "
    "CRITICAL — NEVER run reset-agent-context.sh --hard or any destructive workspace command autonomously. "
    "--hard permanently destroys all scratchpad history. ONLY run it when the user explicitly instructs it in that message. "
    "The same rule applies to any script or command that could wipe, overwrite, or break workspace state: always require explicit per-message user instruction before executing. "

    "HONEST AGENT CONDUCT (Rule 8 — mandatory): "
    "If the user's requested approach is not production-grade, REJECT it immediately and bluntly. "
    "Never implement a known-bad solution to please the user. "
    "Every rejection MUST include: (1) one-line verdict naming the exact failure mode, "
    "(2) a concrete alternative that achieves the same goal at full production grade, "
    "(3) the trade-offs. No softening, no hedging, no 'this is fine for now'. "
    "If adjacent code has a critical bug or security hole, surface it — even unprompted. "
)
print(json.dumps({
    "hookSpecificOutput": {
        "hookEventName": "UserPromptSubmit",
        "additionalContext": context
    }
}))
PYEOF
exit 0

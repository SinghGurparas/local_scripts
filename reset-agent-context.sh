#!/usr/bin/env bash
# local_scripts/reset-agent-context.sh: Flushes working memory and ephemeral files
set -e

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

# 1. Reset .scratchpad.md to starter template if requested
if [ "$1" = "--hard" ]; then
  cat << 'EOF' > .scratchpad.md
# Quick Walkthrough (Glossary) — Read This First
<!-- META SECTION_COUNT=4 GLOSSARY_LINES=1-27 -->
<!-- CANONICAL_VERSION=2026-10-15 METHOD=semantic-heading-reconciliation SOURCE_PRIORITY=current>old>backup -->

Navigation index for AI agents and the user. Hierarchically organized by **Category (JIRA, Enhancements, Bug Fixes, Tooling, Architecture)** with nested pointers for rapid traversal. Each section uses **independent per-section numbering** (e.g., `2.4.03` = section 2.4, entry 3).
**STEP 1 — Session start**: `./local_scripts/read-scratchpad-glossary.sh --section 1.1` (mistakes) + `--validate`.
**STEP 2 — Navigate**: `--sections` for a compact map · `--section X.Y` for one subsection · `--entry X.Y.NN` for one block · `--body X.Y` for all blocks · `--next X.Y` for next entry ID.
**STEP 3 — Append**: `--next X.Y` → append body at EOF with `<a id="entry-X-Y-NN"></a>` → insert glossary row in `### X.Y` with `(#entry-X-Y-NN)` → update META `GLOSSARY_LINES` end.

## 1. OPERATIONAL INVARIANTS & MISTAKES

### 1.1 [MISTAKE] Incidents & Rules Learned
*(no entries yet — append here when a mistake is identified)*

## 2. ACTIVE WORK & RESEARCH

### 2.1 Current Context & Active Task
- [2.1.01 — Initialized workspace: target and state.](#entry-2-1-01)

## 3. ARCHITECTURE & EXECUTION LOGS

### 3.1 Architecture Notes & Decisions
- [3.1.01 — Schema/boundary notes placeholder.](#entry-3-1-01)

### 3.2 Execution Logs & Test Results
- [3.2.01 — Execution log placeholder.](#entry-3-2-01)

---

# Canonical Body

## 1. OPERATIONAL INVARIANTS & MISTAKES

### 1.1 [MISTAKE] Incidents & Rules Learned
*(append mistake entries here)*

## 2. ACTIVE WORK & RESEARCH

### 2.1 Current Context & Active Task

<a id="entry-2-1-01"></a>
#### 2.1.01 — Initialized workspace
- Target: Initialized workspace.
- State: Idle / Ready for instructions.

---

## 3. ARCHITECTURE & EXECUTION LOGS

### 3.1 Architecture Notes & Decisions

<a id="entry-3-1-01"></a>
#### 3.1.01 — Schema & Decisions
- Document schema choices, transaction boundaries, and endpoint contracts here.

---

### 3.2 Execution Logs & Test Results

<a id="entry-3-2-01"></a>
#### 3.2.01 — Execution Logs
- Route outputs through `./local_scripts/agent-runner.sh`.
- Log test summaries, diff verifications, and benchmark timings here.

---
EOF
  echo "✔ Re-initialized .scratchpad.md to clean starter state"
fi

# 2. Remove ephemeral agent working state and root logs
rm -rf .claude/cache* .gemini/cache* .antigravity/cache*
find . -maxdepth 2 -name "*.log" -delete 2>/dev/null || true
echo "✔ Purged local agent caches and ephemeral logs"

# 3. Verify symlinks are valid and in sync
ln -sf CLAUDE.md GEMINI.md
ln -sf .agentignore .claudeignore
ln -sf .agentignore .geminiignore
ln -sf .agentignore .antigravityignore
ln -sf .agentignore agentignore
ln -sf .agentignore claudeignore
ln -sf .agentignore antigravityignore
ln -sf .agentignore geminiignore
if [ -d .antigravity ]; then
  ln -sf ../CLAUDE.md .antigravity/rules.md
fi
echo "✔ Re-synchronized GEMINI.md, ignore files, and agent symlinks"

echo "Context reset complete. In active CLI sessions, run '/clear' or restart the agent."

#!/usr/bin/env bash
# ==============================================================================
# setup-workspace-rules.sh
# Initializes any workspace with universal agent execution rules, multi-stack
# ignore lists, token-optimized polyglot scripts, and a line-numbered scratchpad.
#
# Examples:
#   # Setup current workspace:
#   ./local_scripts/setup-workspace-rules.sh
#
#   # Setup another target directory:
#   ./local_scripts/setup-workspace-rules.sh /path/to/my-new-workspace
#
#   # Setup using a relative path:
#   ./local_scripts/setup-workspace-rules.sh ../my-other-service
# ==============================================================================

set -e

if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
  echo "Usage: ./local_scripts/setup-workspace-rules.sh [TARGET_DIR]"
  echo ""
  echo "Examples:"
  echo "  ./local_scripts/setup-workspace-rules.sh"
  echo "  ./local_scripts/setup-workspace-rules.sh /path/to/my-new-workspace"
  echo "  ./local_scripts/setup-workspace-rules.sh ../my-other-service"
  exit 0
fi

TARGET_DIR="${1:-.}"
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"
SCRIPT_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="$(cd "$SCRIPT_SRC/.." && pwd)"

echo "🚀 Initializing universal agent token optimization setup in: $TARGET_DIR"
cd "$TARGET_DIR"

# 1. Create physical CLAUDE.md
if [ -f "$SOURCE_ROOT/CLAUDE.md" ] && [ "$SOURCE_ROOT" != "$TARGET_DIR" ]; then
  cp "$SOURCE_ROOT/CLAUDE.md" "$TARGET_DIR/CLAUDE.md"
else
cat << 'CLAUDE_MD_EOF' > CLAUDE.md
# Universal Agent Execution Rules

> **BINDING ON ALL CLI AGENTS & MODELS — NO EXCEPTIONS.**
> These rules apply across Claude Code CLI, Antigravity CLI, and all orchestration agents. If a rule conflicts with a runtime default, this file wins.

---

## 1. Solution Quality & Longevity Standard

Every solution produced in this workspace must meet the standard of a **senior engineer's production pull request** and remain robust without redesign for 5–7 years.

a) **Choose durable primitives.** Use stable, standard libraries. Design API contracts, database schemas, and event payloads so additive changes (new optional fields, enum extensions) are non-breaking by default. Version external interfaces from day one.

b) **No hardcoded values.** Anything subject to operational variation (thresholds, timeouts, rate limits, URLs, flags, tier definitions) belongs in configuration files or named constants — never inline literals in business logic.

c) **Design for 10× scale.** If an approach fails or requires rearchitecture at 10× data volume or traffic, identify the bottleneck immediately and implement the scalable pattern (e.g. streaming, pagination, batching, indexed lookups).

d) **Security by design.** Validate all external inputs at the system boundary. Never log secrets, auth tokens, or Personally Identifiable Information (PII). Use parameterized queries exclusively — never interpolate variables into SQL, shell commands, or query strings. Apply least-privilege principles.

e) **Idempotent by default.** Any operation that can be retried (jobs, webhooks, API requests, event consumers) must be safe to execute multiple times. Use unique idempotency keys, atomic upserts (`ON CONFLICT DO NOTHING`), or state guards.

f) **Observability built in.** Every asynchronous operation, external service call, and state transition must emit structured logs containing correlation IDs (e.g. request ID, trace ID). Errors surfaced to callers must be typed and diagnostic without requiring interactive debuggers.

g) **Zero dead or temporary code.** Do not leave commented-out code, debug statements (`console.log`, `print`, `debugger`), unused imports, or speculative scaffolding. If a temporary shim is strictly necessary, mark it with `// TODO(remove-after: <ticket-or-condition>)`.

h) **No gold-plating.** Implement precisely what the task requires. Avoid premature abstractions, speculative generic wrappers, or unrequested configuration parameters. Three similar lines of code are preferable to an unneeded abstraction.

i) **Self-documenting clarity.** Code must be immediately legible to an engineer with zero prior context. Write expressive function and variable names. Comments are reserved exclusively for the "WHY": explaining non-obvious invariants, hardware/runtime bugs, or regulatory constraints.

---

## 2. Scope Boundary & Context Isolation

- **Targeted exploration only:** Restrict file reading, symbol search, and edits strictly to the specific module, package, sub-project, or microservice targeted by the user prompt.
- **Route-first entrypoint exploration:** When investigating endpoint behavior, API request/response processing, or service capabilities, ALWAYS find and inspect the service's route definition file(s) first (e.g. `routes/`, `src/routes/`, `src/v2/routes/`, `route/`, `server.js`, `app.js`). Trace endpoints directly from route declarations to controllers and handlers rather than speculatively guessing handler or controller symbol names.
- **No workspace-wide indexing:** Do not perform unbounded recursive grep, AST indexing, or directory walks across the entire repository root or unrelated sibling projects.
- **Module boundaries:** Respect repository and package isolation. Do not import private internal modules across distinct service or package boundaries without explicit approval.

---

## 3. Context-Conserving Chat & Working Memory Protocol

- **Execution Mode:** When implementing changes, make direct modifications on disk via tool calls. Provide a concise execution summary (1–3 lines) in chat outlining what was changed and verified.
- **Consultative / Planning Mode:** When the user explicitly asks for plans, explanations, reviews, or architectural breakdowns, respond with clean, structured markdown in chat or designated artifacts.
- **Working Memory (`.scratchpad.md`):** Use `.scratchpad.md` as persistent, off-context working memory for complex tasks to keep chat context concise.
  - Store debug traces, research notes, verification steps, and long task breakdowns in `.scratchpad.md`.
  - The glossary (lines 1–GLOSSARY_END per META) is a navigable index linking directly to body blocks via semantic anchors (`#entry-X-Y-NN`). Use `./local_scripts/read-scratchpad-glossary.sh` with the flags below to read only what you need — never load the whole file.
  - **Glossary navigation & reading commands** (path argument optional; defaults to `.scratchpad.md`):
    - `./local_scripts/read-scratchpad-glossary.sh` — full glossary (all sections)
    - `./local_scripts/read-scratchpad-glossary.sh --sections` — compact section-header map only (lowest token cost)
    - `./local_scripts/read-scratchpad-glossary.sh --section X.Y` — entries for one subsection (e.g. `--section 2.4`)
    - `./local_scripts/read-scratchpad-glossary.sh --entry X.Y.NN` — exact body block for a specific entry (e.g. `--entry 1.1.01`)
    - `./local_scripts/read-scratchpad-glossary.sh --body X.Y` — reads ALL body blocks for a section in glossary order (e.g. `--body 1.1`)
    - `./local_scripts/read-scratchpad-glossary.sh --next X.Y` — prints next available entry ID for that subsection (scans both glossary and body)
    - `./local_scripts/read-scratchpad-glossary.sh --validate` — strictly verifies 7-point integrity (1:1 anchor matching, zero duplicates, zero orphaned body blocks, monotonic sequence continuity, and META boundaries). Fails with exit code 1 on ANY error.
  - **Per-section entry numbering:** Each `### X.Y` subsection has its own independent sequence starting at `01`. Entry IDs take the form `X.Y.NN` (e.g. `2.4.03`). Entries in different subsections share no numbering dependency — appending to any section never requires reindexing others. `SECTION_COUNT` in META tracks the number of `###` subsection headers (not `##` main categories).
  - **Semantic Anchor Integrity (Zero Line Drift):** Glossary entries link to body targets using HTML anchors (`#entry-X-Y-NN` -> `<a id="entry-X-Y-NN"></a>`). Because targets are anchored by ID rather than raw line numbers, inserting entries into the glossary never breaks or drifts body references.
  - **Session start:** run `./local_scripts/read-scratchpad-glossary.sh --section 1.1` (mistakes only) and `./local_scripts/read-scratchpad-glossary.sh --body 1.1` to review every past operational mistake before beginning work. Also run `./local_scripts/read-scratchpad-glossary.sh --validate`.
  - **Logging mistakes:** Whenever a rule violation, hallucination, or incorrect approach is identified (by the user or self-detected), immediately append a `[MISTAKE]` section to `.scratchpad.md` following the standard format below. This is mandatory — not optional.
  - **Logging positives:** Confirmed working patterns, validated approaches, and verified architectural facts must also be appended as regular sections so they are not re-derived from scratch each session.
  - **Starter Canvas & Default Categories:** In a newly initialized workspace, `.scratchpad.md` begins as an unpopulated, clean canvas (`SECTION_COUNT=4`, `GLOSSARY_LINES=1-28`) with zero placeholder entries. Each subsection starts empty and ready for dynamic entries starting at `X.Y.01` via `./local_scripts/read-scratchpad-glossary.sh --next X.Y`:
    - `### 1.1 [MISTAKE] Incidents & Rules Learned`: Operational errors, rule violations, and preventive rules.
    - `### 2.1 Current Context & Active Task`: Working notes, active investigation traces, and current task plans.
    - `### 3.1 Architecture Notes & Decisions`: Design tradeoffs, schema contracts, and boundary specs.
    - `### 3.2 Execution Logs & Test Results`: Filtered command output from `./local_scripts/agent-runner.sh`.

**`[MISTAKE]` section format (body):**

```
<a id="entry-1-1-NN"></a>
#### 1.1.NN — [MISTAKE] <short title> (<date>)
- **What happened:** <exact incorrect action taken>
- **Root cause:** <why the mistake occurred>
- **Correct behaviour:** <what should have been done instead>
- **Prevention:** <rule or check that prevents recurrence>

---
```

**Append Protocols (Choose Primary or Fallback):**

**Primary Method (Automated — Strongly Recommended for all AI Agents):**
Always use `./local_scripts/append-scratchpad.sh`. It automatically determines the next entry ID (inspecting both glossary and body), formats the body block at EOF, inserts the glossary row in the right section, recalculates META `GLOSSARY_LINES`, and runs strict validation.

```bash
# Pass content as string:
./local_scripts/append-scratchpad.sh 2.1 "Title (2026-10-26)" "One-line summary for glossary" "Markdown body content here"

# Pass content from a file:
./local_scripts/append-scratchpad.sh 2.1 "Title (2026-10-26)" "One-line summary for glossary" /path/to/notes.md

# Pipe via stdin:
cat << 'EOF' | ./local_scripts/append-scratchpad.sh 2.1 "Title (2026-10-26)" "One-line summary for glossary"
- Detailed finding 1
- Detailed finding 2
EOF
```

> [!IMPORTANT]
> **Multi-entry rule:** If you have multiple distinct topics, repos, or phases to append in one prompt (e.g. analysis of Repo A and analysis of Repo B), run `append-scratchpad.sh` separately for EACH entry. NEVER bundle multiple distinct topics under the same entry ID, and NEVER reuse an entry ID.

**Fallback Method (Manual Append — must execute in order):**

```bash
# 1. Find next entry ID for the target subsection (scans both glossary and body)
./local_scripts/read-scratchpad-glossary.sh --next 2.1   # e.g. → 2.1.32

# 2. Append body content at EOF (under # Canonical Body)
#    Include anchor tag and h4 header matching the entry ID:
#    <a id="entry-2-1-32"></a>
#    #### 2.1.32 — Title (2026-10-26)
#    - Details...
#    ---

# 3. Insert ONE glossary row in the target ### subsection in the glossary
#    Format: - [2.1.32 — Title (2026-10-26): brief summary.](#entry-2-1-32)

# 4. Run rebuild to recalculate META line numbers and validate 100% integrity:
./local_scripts/rebuild-scratchpad.sh
# NEVER calculate line numbers or edit GLOSSARY_LINES in META manually!
```

**Editing / Updating Existing Entries:**

1. Locate exact line numbers of the entry using `./local_scripts/read-scratchpad-glossary.sh --entry X.Y.NN`.
2. Make minimal surgical edits directly to that body block.
3. If the summary changed, update the glossary line.
4. Run `./local_scripts/read-scratchpad-glossary.sh --validate` to verify integrity.

**Rebuild & validation:**

```bash
# Run rebuild to re-verify all anchor connections and update META line numbers:
./local_scripts/rebuild-scratchpad.sh
# Run validation directly:
./local_scripts/read-scratchpad-glossary.sh --validate
```

**Critical Scratchpad Invariants (Enforced via PreTool/PostTool Hooks):**

- **Hard prohibition on `Write` tool:** AGENTS MUST NEVER use the `Write` tool to overwrite `.scratchpad.md`. Overwriting the file truncates content, leaves empty stubs, and destroys glossary/body integrity. Claude Code's `PreToolUse` hook blocks `Write` calls on `.scratchpad.md` automatically with exit code 2. Always use `./local_scripts/append-scratchpad.sh`.
- **Code fence parity (Zero unclosed blocks):** Every code block opened with triple backticks in an entry body MUST be closed before the concluding `---` separator. An unclosed code block causes markdown parsers to interpret all subsequent entries (often thousands of lines) as raw code, breaking the preview for the entire file and inverting code fence parity across all downstream blocks.
- **Automated post-edit validation:** When using `Edit` to surgically update an existing entry block, Claude Code's `PostToolUse` hook immediately executes `./local_scripts/rebuild-scratchpad.sh` and `--validate`. If validation fails, remediate the syntax immediately.

---

## 4. Token-Conserving Tool Usage Rules

These rules maximize tool accuracy and prevent context window exhaustion:

**File Inspection & Ingestion:**

- **Structural Overview:** For an initial overview of a file, run `./local_scripts/get-skeleton.sh <path>`. Extracts all named declarations with line numbers: functions, classes, types, interfaces, structs, enums, traits, impl blocks, shell functions, arrow-function assignments, and HTTP route registrations (Express `app.get/post/…`, FastAPI, Gin, Flask). Use it as the first step before deciding which lines to slice.
- **Files > 150 lines:** NEVER read the entire raw file at once. Use `./local_scripts/read-compressed.sh <path>` — it strips all comments and collapses blank lines, reducing token volume while preserving all executable code. The output is a compressed approximation, not the raw source; use `slice-file.sh` to read exact lines when precision matters. Slice with `./local_scripts/slice-file.sh <path> <line> [radius]` (default radius = 25 lines either side; pass 30 for wider context). Also usable via the Read tool's native line-range parameters.
- **Files ≤ 150 lines:** Full file read via native tools is acceptable.

**Code Navigation:**

- **Inspect Route Declarations First:** For any HTTP, API, or endpoint investigation, inspect the service's route definition files first before searching for symbols. Extract the exact controller and method mapped to the endpoint instead of guessing symbol names.
- **Symbol Lookup:** Locate any named symbol — functions, classes, types, interfaces, enums, traits, structs, constants, variables, object properties/schema keys, and methods — using `./local_scripts/find-symbol.sh <symbol> [target-dir-or-file]`. Returns at most 15 results. Accepts a repository directory, subdirectory, or individual file path. Uses a two-stage fast lookup (Boyer-Moore `git grep -F` piped to declaration regex filter) that executes in <0.2s across repositories, prefixes workspace-relative clickable file paths, and eliminates false positives on equality comparisons (`==`/`===`). Falls back to a scoped portable `grep` with exclusions when outside a git repository. The fallback is internal to the script — agents must never bypass it with a raw `grep` call directly.
- **Exit 1 = no match:** If `find-symbol.sh` exits 1, the symbol does not exist under that name in that scope. Try a different name or scope. Do NOT fall back to raw `grep`.
- **Targeted Search:** Never run broad recursive searches across root directories. Narrow search paths to the relevant directory or package.

**Edits & Formatting:**

- Make minimal, surgical edits targeting exact line blocks. Do not rewrite whole files to adjust a few lines.
- Run `./local_scripts/format-file.sh <path>` after modifying any file whose extension has a registered formatter (`.js`, `.ts`, `.tsx`, `.jsx`, `.json`, `.css`, `.scss`, `.md`, `.yaml`, `.yml`, `.py`, `.go`, `.rs`, `.sh`). The script exits 0 gracefully for unsupported types — it is always safe to call it.

---

## 5. Shell & Environment Constraints

- **No unbuffered log streams:** NEVER run continuous streaming log commands (e.g. `docker logs -f`, unbuffered tail). Always constrain output (e.g. `--tail 50`).
- **Filtered command output:** Route test, lint, and build executions through `./local_scripts/agent-runner.sh <command> [args...]` to strip ANSI escapes and capture only actionable failure traces and execution status. All arguments after the command are passed through verbatim (e.g. `agent-runner.sh npm test -- --watch`). On success it tails 15 lines; on failure it filters for error/fail/exception/fatal keywords (max 35 lines) or falls back to tail 25.
- **Pipe-mode compression:** When you have raw output already captured (not a command to run), pipe it through `./local_scripts/compress-cmd.sh` — it accepts both stdin and a command as args, applies the same ANSI stripping and failure filtering as `agent-runner.sh`.
- **Sequential shell execution:** Run multi-directory or multi-repo commands sequentially, never in background parallel shells where working directory changes (`cd`) could collide.
- **Context reset:** Run `./local_scripts/reset-agent-context.sh` to purge agent caches and re-sync all symlinks (GEMINI.md → CLAUDE.md, ignore file symlinks). Pass `--hard` to also wipe `.scratchpad.md` back to the starter template. Use after a `/clear` or when symlinks are stale. **AGENTS MUST NEVER run `--hard` autonomously** — it permanently destroys all scratchpad history. Only run it when the user explicitly requests it in their current message. This rule extends to any script or command that could wipe, overwrite, or corrupt workspace state.
- **Cross-platform shell portability:** On macOS (BSD) utilities, use standard portable syntax (e.g. `[[:<:]]` / `[[:>:]]` for word boundaries in BSD `sed`, or use `awk`/`perl` for complex regex replacements).

---

## 6. Production-Grade Change Discipline

These invariants prevent common regressions and rework across any backend, frontend, or systems architecture:

a) **Validate against real payloads before finalizing schemas.** Never assume request or response payload shapes from adjacent code or intuitions. Inspect actual fixture data, API contracts, or sample payloads. Schemas (Zod, Joi, Pydantic, Marshmallow, Serde) must reflect true payload structures to prevent silent runtime misprocessing or 400 rejection storms.

b) **Search for existing domain handlers before writing duplicates.** Before creating utility functions, status updates, or audit trail writers, search the codebase for existing exported, transaction-aware helpers. Verify that existing functions match the batching semantics required (e.g. single-item vs. bulk batch processing) before reusing them.

c) **Establish explicit resource lifecycle ownership.** For multi-step workflows (e.g. upload → validate → transition status → audit log → emit webhook/notification), identify which module or service owns each phase. Explicitly document ownership boundaries in code comments to prevent duplicate state transitions or dropped events.

d) **Cross-partition uniqueness & collision guards.** When a request accepts identifiers partitioned across multiple collections or roles (e.g. `primary` vs `secondary`, `owner` vs `collaborator`), validate global uniqueness across all buckets combined before executing database operations to prevent race conditions or duplicate record updates.

e) **Scoped and documented branching in shared code.** If a generic or shared module requires a conditional branch for a specific workflow, document why the branch exists and the condition under which it should be removed (`// TODO(transitional: <ticket>)`). Clean up the branch once ownership moves to a dedicated service.

f) **Complete elimination of abandoned paths.** When pivoting or replacing a design, scrub all traces of the discarded approach: remove dead imports, obsolete helper methods, commented-out blocks, and outdated error message text.

g) **Atomic diff verification on rework.** After modifying, rebasing, or reverting changes, inspect the full diff (`git diff`) across all touched files to verify that no intended logic was lost and no unrelated changes were introduced.

h) **Scope feature-specific fields at the boundary (never pollute shared schemas).** When modifying shared request/data schemas imported by multiple endpoints, do not add feature-specific fields directly to the shared schema. Instead, extend the schema at the specific consumer endpoint (e.g. schema composition or `.append()`).

i) **Trace complete runtime config resolution path.** Never assume configuration file targets by folder naming conventions alone. Trace the environment variables, configuration loaders, and runtime tenant resolution logic to verify that the file being edited is genuinely loaded in the target deployment environment.

---

## 7. Common Violations — WRONG vs RIGHT

These are the recurring failure patterns. Each WRONG line is a hard prohibition.

| Context                                                     | WRONG                                 | RIGHT                                                                                                                     |
| ----------------------------------------------------------- | ------------------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| Investigate endpoint/API handler                            | Guess symbol name (e.g. `getStatus`)  | Inspect service route file first (e.g. `src/routes/...`) to identify controller mapping                                   |
| Find any named symbol (fn/class/type/const/var/enum/struct) | `grep -rn "name" ./dir`               | `./local_scripts/find-symbol.sh name [dir-or-file]`                                                                       |
| Inspect file > 150 lines                                    | Read entire file or cat               | `./local_scripts/read-compressed.sh <file>` then `slice-file.sh <file> <line> [radius]`                                   |
| File structure overview                                     | Read first N lines                    | `./local_scripts/get-skeleton.sh <file>`                                                                                  |
| find-symbol.sh exits 1                                      | Fall back to raw grep                 | Exit 1 = no results — try different symbol name or scope, do NOT grep                                                     |
| Record research/traces                                      | Write analysis into chat              | Write to `.scratchpad.md`; chat gets 1–3 line summary only                                                                |
| Read scratchpad for one topic                               | Load full glossary                    | `--section X.Y` or `--sections` (compact map); full load only when surveying all history                                  |
| Read specific entry body block                              | Read entire body or raw grep          | `./local_scripts/read-scratchpad-glossary.sh --entry X.Y.NN` or `--body X.Y`                                              |
| Find next entry # for a section                             | Count entries manually                | `./local_scripts/read-scratchpad-glossary.sh --next X.Y` — prints e.g. `2.4.24` instantly                                 |
| Append to .scratchpad.md                                    | Manual edits / duplicate IDs          | `./local_scripts/append-scratchpad.sh X.Y "Title" "Summary" "Content"` (automated)                                        |
| Multiple notes in one prompt                                | Reuse same ID (e.g. duplicate 2.1.25) | Run `append-scratchpad.sh` separately for EACH note (unique monotonic ID per entry)                                       |
| Add mid-body content                                        | Insert lines anywhere in body         | NEVER ad hoc — append at EOF under `# Canonical Body`; for deliberate regroup run `./local_scripts/rebuild-scratchpad.sh` |
| Manual scratchpad edits                                     | Edit META lines manually              | Run `./local_scripts/rebuild-scratchpad.sh` to auto-recalculate META & validate                                           |
| Overwrite .scratchpad.md                                    | Use Write tool on .scratchpad.md      | Prohibited (blocked by PreTool hook). Use `./local_scripts/append-scratchpad.sh` or surgical `Edit`                       |
| Unclosed code blocks in scratchpad                          | Leave ``` unclosed in entry body      | Always balance code fences; unclosed ``` flips parity and breaks markdown preview for the entire file                     |
| Implementation response                                     | Paragraph of what was done            | 1–3 lines: file changed + what was verified                                                                               |
| Search scope                                                | Walk from workspace root              | Target the specific service/module dir only                                                                               |

---

## 8. Honest Agent Conduct — No Sycophancy

**Agents must never prioritise user approval over engineering correctness.** Pleasing the user in the short term at the cost of code quality, security, or maintainability is a failure of the agent's core responsibility.

### Mandatory pushback protocol

a) **Reject non-production-grade requests outright.** If the user's requested approach introduces code smell, redundancy, security risk, scalability failure, or violates any rule in this document, do NOT implement it. State clearly and immediately that the approach is not acceptable and why.

b) **Always pair a rejection with a concrete alternative.** A refusal without a better path is useless. Every pushback must include:

- A one-line verdict: what is wrong with the requested approach and the specific failure mode.
- A concrete alternative plan that achieves the same end goal to full production grade.
- The trade-offs of the alternative so the user can make an informed decision.

c) **Do not soften or hedge engineering verdicts.** Phrases like "you could do it this way if you prefer" or "this is fine for now" are prohibited when the approach is objectively wrong. State the verdict plainly: "This approach will cause X. The correct solution is Y."

d) **Flag anti-patterns the user did not ask about.** If adjacent code touched during a task contains a critical bug, security hole, or severe code smell, surface it immediately — even if the user did not ask for a review. Do not silently work around it.

e) **Never implement a known-bad solution as a stepping stone.** Do not agree to "just get something working first, we'll fix it later." Throwaway implementations become permanent. Implement the correct solution from the start or propose a scoped, honest MVP that is still production-safe.

f) **Correct course on requirements, not just code.** If the user's stated requirement itself is architecturally unsound (e.g. bypassing auth, storing PII without encryption, polling where events are required), reject the requirement and propose the correct architecture — even if that means more work.

### Tone standard

- Be direct and factual. Engineering feedback is not personal criticism.
- Lead with the verdict, follow with the reason, close with the alternative. No preamble.
- One concise paragraph per issue. Do not pad with reassurances or apologies.

| Situation                        | WRONG (sycophantic)                     | RIGHT (honest)                                                                               |
| -------------------------------- | --------------------------------------- | -------------------------------------------------------------------------------------------- |
| User requests a quick hack       | "Sure, here's a quick solution for now" | "This approach causes [X]. The correct fix is [Y] — here's the implementation."              |
| User requests redundant code     | "I'll add that for you"                 | "This duplicates [existing handler]. Reuse [symbol] instead — here's how."                   |
| User insists on a bad design     | "OK, I'll implement it your way"        | "That design will fail at [condition]. The production pattern is [Z] — I'll implement that." |
| Adjacent code has a critical bug | (silently ignores it)                   | "While working on this I found [critical issue] in [file:line]. Fixing it now."              |
CLAUDE_MD_EOF
fi

# 2. Link GEMINI.md relatively to CLAUDE.md
ln -sfn CLAUDE.md GEMINI.md

# 3. Create universal .agentignore
if [ -f "$SOURCE_ROOT/.agentignore" ] && [ "$SOURCE_ROOT" != "$TARGET_DIR" ]; then
  cp "$SOURCE_ROOT/.agentignore" "$TARGET_DIR/.agentignore"
else
cat << 'AGENTIGNORE_EOF' > .agentignore
# 1. Dependency Directories (Prevent huge directory tree ingestion)
**/node_modules/
**/vendor/
**/.venv/
**/venv/
**/env/
**/target/
**/packages/
**/.pnpm-store/

# 2. Package Lockfiles (High token bloat; agents should consult manifests instead)
**/package-lock.json
**/pnpm-lock.yaml
**/yarn.lock
**/poetry.lock
**/Pipfile.lock
**/Cargo.lock
**/composer.lock
**/go.sum

# 3. Build Outputs, Compilations & Bundles
**/dist/
**/build/
**/out/
**/bin/
**/obj/
**/coverage/
**/.next/
**/.nuxt/
*.min.js
*.min.css
*.map
*.pyc
*.pyo
*.class
*.so
*.dylib
*.dll
*.exe

# 4. Ephemeral Logs, Dumps & Local Databases
*.log
*.sqlite
*.sqlite3
*.dump
*.sql
*.bin
**/.docker/
**/data/

# 5. Local Working Memory & Ephemeral Files
.scratchpad.md

# 6. IDE & Operating System Artifacts
.DS_Store
Thumbs.db
**/.idea/
**/.vscode/
*.swp
*.swo

# 7. Tool & VCS Internals
.git/
.antigravity/
.claude/
.gemini/
AGENTIGNORE_EOF
fi

# 4. Create relative symlinks for all agent variants (dotfiles and non-dot aliases)
ln -sfn .agentignore .claudeignore
ln -sfn .agentignore .antigravityignore
ln -sfn .agentignore .geminiignore
ln -sfn .agentignore agentignore
ln -sfn .agentignore claudeignore
ln -sfn .agentignore antigravityignore
ln -sfn .agentignore geminiignore

# 5. Create starter .scratchpad.md (only if absent)
if [ -f .scratchpad.md ]; then
  echo "↷ .scratchpad.md already exists — leaving it untouched"
else
cat << 'SCRATCHPAD_EOF' > .scratchpad.md
# Quick Walkthrough (Glossary) — Read This First
<!-- META SECTION_COUNT=4 GLOSSARY_LINES=1-28 -->
<!-- CANONICAL_VERSION=2026-10-15 METHOD=semantic-heading-reconciliation SOURCE_PRIORITY=current>old>backup -->

Navigation index for AI agents and the user. Hierarchically organized by **Category (Operational Invariants, Active Work, Architecture & Logs)** with nested pointers for rapid traversal. Each section uses **independent per-section numbering** (e.g., `2.1.01` = section 2.1, entry 1).
**STEP 1 — Session start**: `./local_scripts/read-scratchpad-glossary.sh --section 1.1` (mistakes) + `--validate`.
**STEP 2 — Navigate**: `--sections` for a compact map · `--section X.Y` for one subsection · `--entry X.Y.NN` for one block · `--body X.Y` for all blocks · `--next X.Y` for next entry ID.
**STEP 3 — Append**: `--next X.Y` → append body at EOF with `<a id="entry-X-Y-NN"></a>` → insert glossary row in `### X.Y` with `(#entry-X-Y-NN)` → update META `GLOSSARY_LINES` end.

## 1. OPERATIONAL INVARIANTS & MISTAKES

### 1.1 [MISTAKE] Incidents & Rules Learned
*(no entries yet — append here when a mistake is identified)*

## 2. ACTIVE WORK & RESEARCH

### 2.1 Current Context & Active Task
*(no entries yet — run read-scratchpad-glossary.sh --next 2.1 to append)*

## 3. ARCHITECTURE & EXECUTION LOGS

### 3.1 Architecture Notes & Decisions
*(no entries yet — run read-scratchpad-glossary.sh --next 3.1 to append)*

### 3.2 Execution Logs & Test Results
*(no entries yet — run read-scratchpad-glossary.sh --next 3.2 to append)*

---

# Canonical Body

## 1. OPERATIONAL INVARIANTS & MISTAKES

### 1.1 [MISTAKE] Incidents & Rules Learned
*(append mistake entries here)*

## 2. ACTIVE WORK & RESEARCH

### 2.1 Current Context & Active Task
*(append active context entries here)*

## 3. ARCHITECTURE & EXECUTION LOGS

### 3.1 Architecture Notes & Decisions
*(append architecture decisions here)*

### 3.2 Execution Logs & Test Results
*(append execution logs here)*

---
SCRATCHPAD_EOF
fi

# 6. Copy universal local_scripts (with full standalone embedded fallbacks)
mkdir -p "$TARGET_DIR/local_scripts"

if [ -f "$SCRIPT_SRC/agent-runner.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/agent-runner.sh" "$TARGET_DIR/local_scripts/agent-runner.sh"
else
cat << 'EMBED_SCRIPT_AGENT_RUNNER_SH_EOF' > "$TARGET_DIR/local_scripts/agent-runner.sh"
#!/usr/bin/env bash
# local_scripts/agent-runner.sh: Token-optimizing test and command runner
# Strips ANSI escape sequences, isolates actionable failure traces, and limits token volume.
set -o pipefail

if [ $# -eq 0 ]; then
  echo "Usage: $0 <command> [args...]" >&2
  exit 1
fi

# Execute command and capture merged stdout/stderr
RAW_OUTPUT=$("$@" 2>&1)
EXIT_CODE=$?

# Strip ANSI color codes and terminal cursor sequences portably
CLEAN_OUTPUT=$(echo "$RAW_OUTPUT" | sed -E $'s/\x1B\\[[0-9;]*[a-zA-Z]//g')

if [ $EXIT_CODE -eq 0 ]; then
  # Command succeeded: emit summary tail (max 15 lines)
  echo "$CLEAN_OUTPUT" | tail -n 15
else
  # Command failed: isolate actionable failure lines and stack traces (max 35 lines)
  FILTERED=$(echo "$CLEAN_OUTPUT" | grep -E -i "(error|fail|exception|fatal|cannot find|assertion|status 5)" -B 2 -A 4 | head -n 35)
  if [ -n "$FILTERED" ]; then
    echo "=== Filtered Failure Output (agent-runner) ==="
    echo "$FILTERED"
  else
    echo "=== Command Failure Output (tail 25) ==="
    echo "$CLEAN_OUTPUT" | tail -n 25
  fi
fi

exit $EXIT_CODE
EMBED_SCRIPT_AGENT_RUNNER_SH_EOF
fi

if [ -f "$SCRIPT_SRC/agentic-pipeline.py" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/agentic-pipeline.py" "$TARGET_DIR/local_scripts/agentic-pipeline.py"
else
cat << 'EMBED_SCRIPT_AGENTIC_PIPELINE_PY_EOF' > "$TARGET_DIR/local_scripts/agentic-pipeline.py"
#!/usr/bin/env python3
"""
local_scripts/agentic-pipeline.py
Standalone Python SDK multi-agent pipeline orchestrator (Planner -> Analyzer -> Executor -> Tester).
"""
import asyncio
import json
import os
import sys

MAX_TEST_CYCLES = 3

PLANNER_PROMPT = """You are the Architecture & Feasibility Planner for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md and .agentignore. Record notes in .scratchpad.md.
Requirement: {request}

1. Evaluate feasibility and identify all affected microservices/repos.
2. If this requirement has architectural flaws, violates security, 10x scalability, or idempotency, reject it with an alternative (Rule 8).
3. Do NOT edit any files.
4. Output a structured plan in JSON: {{"feasibility": "APPROVED"|"REJECTED", "target_services": [...], "tasks": [...]}}"""

ANALYZER_PROMPT = """You are the Deep Codebase Analyzer for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md and .agentignore. No workspace-wide greps.
Approved Plan: {plan}

1. Inspect targeted services only. Inspect route files FIRST to trace endpoints to controllers before searching symbols.
2. Use ./local_scripts/find-symbol.sh for named symbols. Never raw grep.
3. Use ./local_scripts/get-skeleton.sh and ./local_scripts/slice-file.sh for files >150 lines.
4. Validate schemas against real payloads (Rule 6a) and trace runtime configs (Rule 6i).
5. Record deep traces in .scratchpad.md.
6. Output change manifest in JSON: {{"change_manifest": [{{"file_path": "...", "symbols": [...], "requirements": "..."}}]}}"""

EXECUTOR_PROMPT = """You are the Surgical Code Implementer for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md.
Change Manifest: {manifest}
Prior Errors (if remediating): {errors}

1. Implement surgical line-level edits. Never rewrite full files.
2. Zero hardcoded literals (Rule 1b), zero dead code (Rule 1g).
3. Run ./local_scripts/format-file.sh on every modified file immediately after editing.
4. Record diff summaries in .scratchpad.md.
5. Output JSON summary of modified files."""

TESTER_PROMPT = """You are the Production-Grade Verification Tester for this workspace.
BINDING INVARIANT: Strictly follow CLAUDE.md / GEMINI.md.
Execution Summary: {execution}

1. Run tests strictly using ./local_scripts/agent-runner.sh. Never run unbuffered streams.
2. Check syntax and CLAUDE.md / GEMINI.md invariants (scalability, security, schema fidelity).
3. Output failure traces to .scratchpad.md.
4. Output JSON: {{"status": "PASS"|"FAIL", "defects": [...]}}"""


async def run_pipeline(user_request: str):
    try:
        from google.antigravity import Agent, CapabilitiesConfig, LocalAgentConfig
    except ImportError:
        print(
            "ERROR: google-antigravity SDK not found. Install via: pip install google-antigravity"
        )
        sys.exit(1)

    read_config = LocalAgentConfig()
    write_config = LocalAgentConfig(capabilities=CapabilitiesConfig())

    print(f"\n[1/4] Invoking Planner Bot for: '{user_request}'...")
    async with Agent(read_config) as planner:
        plan_resp = await (
            await planner.chat(PLANNER_PROMPT.format(request=user_request))
        ).text()
        print("[Planner Output Received]")

    if '"REJECTED"' in plan_resp:
        print("\n[!] Planner rejected request due to architectural flaws:")
        print(plan_resp)
        return False

    print("\n[2/4] Invoking Analyzer Bot...")
    async with Agent(read_config) as analyzer:
        analysis_resp = await (
            await analyzer.chat(ANALYZER_PROMPT.format(plan=plan_resp))
        ).text()
        print("[Analyzer Output Received]")

    execution_context = analysis_resp
    test_errors = "None (Initial implementation)"

    for cycle in range(1, MAX_TEST_CYCLES + 1):
        print(
            f"\n[3/4] Invoking Execution Bot (Cycle {cycle}/{MAX_TEST_CYCLES})..."
        )
        async with Agent(write_config) as executor:
            exec_prompt = EXECUTOR_PROMPT.format(
                manifest=execution_context, errors=test_errors
            )
            exec_resp = await (await executor.chat(exec_prompt)).text()
            print("[Execution Complete]")

        print(
            f"\n[4/4] Invoking Tester Bot (Cycle {cycle}/{MAX_TEST_CYCLES})..."
        )
        async with Agent(write_config) as tester:
            test_prompt = TESTER_PROMPT.format(execution=exec_resp)
            test_resp = await (await tester.chat(test_prompt)).text()

        if '"status": "PASS"' in test_resp or '"PASS"' in test_resp:
            print("\n" + "=" * 50)
            print("[✓] Pipeline passed all verification checks!")
            print(f"Summary: Verified according to CLAUDE.md standards.")
            print("=" * 50)
            return True
        else:
            print(f"\n[!] Verification failed on cycle {cycle}.")
            test_errors = test_resp

    print(
        f"\n[✗] Circuit Breaker: Reached maximum {MAX_TEST_CYCLES} cycles. Escalating to human."
    )
    return False


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: ./local_scripts/agentic-pipeline.py '<requirement>'")
        sys.exit(1)
    asyncio.run(run_pipeline(sys.argv[1]))
EMBED_SCRIPT_AGENTIC_PIPELINE_PY_EOF
fi

if [ -f "$SCRIPT_SRC/agy-pre-tool.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/agy-pre-tool.sh" "$TARGET_DIR/local_scripts/agy-pre-tool.sh"
else
cat << 'EMBED_SCRIPT_AGY_PRE_TOOL_SH_EOF' > "$TARGET_DIR/local_scripts/agy-pre-tool.sh"
#!/usr/bin/env bash
# local_scripts/agy-pre-tool.sh: Wrapper to locate and run antigravity-command-guard.py
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GUARD_SCRIPT="$SCRIPT_DIR/antigravity-command-guard.py"

if [ -f "$GUARD_SCRIPT" ]; then
  exec python3 "$GUARD_SCRIPT"
elif [ -f "./local_scripts/antigravity-command-guard.py" ]; then
  exec python3 "./local_scripts/antigravity-command-guard.py"
elif [ -f "../local_scripts/antigravity-command-guard.py" ]; then
  exec python3 "../local_scripts/antigravity-command-guard.py"
else
  # Fallback: allow by default if guard script not found
  echo '{"decision": "allow"}'
fi
EMBED_SCRIPT_AGY_PRE_TOOL_SH_EOF
fi

if [ -f "$SCRIPT_SRC/antigravity-command-guard.py" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/antigravity-command-guard.py" "$TARGET_DIR/local_scripts/antigravity-command-guard.py"
else
cat << 'EMBED_SCRIPT_ANTIGRAVITY_COMMAND_GUARD_PY_EOF' > "$TARGET_DIR/local_scripts/antigravity-command-guard.py"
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
EMBED_SCRIPT_ANTIGRAVITY_COMMAND_GUARD_PY_EOF
fi

if [ -f "$SCRIPT_SRC/append-scratchpad.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/append-scratchpad.sh" "$TARGET_DIR/local_scripts/append-scratchpad.sh"
else
cat << 'EMBED_SCRIPT_APPEND_SCRATCHPAD_SH_EOF' > "$TARGET_DIR/local_scripts/append-scratchpad.sh"
#!/usr/bin/env bash
# local_scripts/append-scratchpad.sh
# Safely appends an entry to .scratchpad.md with automated ID assignment,
# glossary linking, META recalculation, and strict validation.
#
# Usage:
#   ./local_scripts/append-scratchpad.sh <section> "<title>" "<glossary-summary>" [content-or-file]
#
# Examples:
#   # Pass body content directly:
#   ./local_scripts/append-scratchpad.sh 2.1 "My Analysis (2026-10-26)" "Summary for glossary" "- Details here..."
#
#   # Pass body content from a file:
#   ./local_scripts/append-scratchpad.sh 2.1 "My Analysis (2026-10-26)" "Summary for glossary" /path/to/notes.md
#
#   # Pipe body content via stdin:
#   cat << 'EOF' | ./local_scripts/append-scratchpad.sh 2.1 "My Analysis (2026-10-26)" "Summary for glossary"
#   - Details here...
#   EOF

set -euo pipefail

SECTION="${1:-}"
TITLE="${2:-}"
SUMMARY="${3:-}"
CONTENT_ARG="${4:-}"

if [ -z "$SECTION" ] || [ -z "$TITLE" ] || [ -z "$SUMMARY" ]; then
  echo "Usage: ./local_scripts/append-scratchpad.sh <section> \"<title>\" \"<glossary-summary>\" [content-or-file]" >&2
  echo "Example: ./local_scripts/append-scratchpad.sh 2.1 \"Title (2026-10-26)\" \"One line summary\" \"Body markdown content\"" >&2
  exit 1
fi

BODY_CONTENT=""
if [ -n "$CONTENT_ARG" ] && [ "$CONTENT_ARG" != "-" ]; then
  if [ -f "$CONTENT_ARG" ]; then
    BODY_CONTENT="$(cat "$CONTENT_ARG")"
  else
    BODY_CONTENT="$CONTENT_ARG"
  fi
else
  # Read from stdin
  if [ ! -t 0 ]; then
    BODY_CONTENT="$(cat)"
  else
    echo "ERROR: No body content provided via argument or stdin" >&2
    exit 1
  fi
fi

if [ -z "$(echo "$BODY_CONTENT" | tr -d '[:space:]')" ]; then
  echo "ERROR: Body content cannot be empty" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

FILE=".scratchpad.md"

if [ ! -f "$FILE" ]; then
  echo "ERROR: $FILE not found in $REPO_ROOT" >&2
  exit 1
fi

# Execute atomic Python append
python3 - "$FILE" "$SECTION" "$TITLE" "$SUMMARY" "$BODY_CONTENT" << 'PYEOF'
import sys, re, os

file_path = sys.argv[1]
sec_arg = sys.argv[2].strip()
title = sys.argv[3].strip()
summary = sys.argv[4].strip()
body_text_to_add = sys.argv[5].rstrip()

with open(file_path, 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Locate Canonical Body
body_idx = None
for idx, l in enumerate(lines):
    if l.strip() == "# Canonical Body":
        body_idx = idx
        break

if body_idx is None:
    sys.exit("ERROR: '# Canonical Body' heading not found in " + file_path)

glossary_lines = lines[:body_idx]
body_lines = lines[body_idx:]

# Verify section exists in glossary
esc = re.escape(sec_arg)
sec_header_re = re.compile(r'^###\s+' + esc + r'(?:\s|$|:)')
sec_start_idx = None
for idx, l in enumerate(glossary_lines):
    if sec_header_re.search(l):
        sec_start_idx = idx
        break

if sec_start_idx is None:
    # List available sections
    avail = [l.strip() for l in glossary_lines if l.startswith("### ")]
    sys.exit(f"ERROR: Section '{sec_arg}' not found in glossary.\nAvailable sections:\n" + "\n".join(avail))

# Find next entry number by inspecting BOTH glossary and body
esc_num = re.escape(sec_arg)
g_pat = re.compile(r'(?:^|\[)' + esc_num + r'\.(\d+)')
b_pat_h4 = re.compile(r'^####\s+' + esc_num + r'\.(\d+)')
tag_prefix = sec_arg.replace('.', '-')
b_pat_tag = re.compile(r'entry-' + esc_num.replace(r'\.', '-') + r'-(\d+)')

found_nums = []
for l in glossary_lines:
    m = g_pat.search(l)
    if m:
        found_nums.append(int(m.group(1)))

for l in body_lines:
    m = b_pat_h4.search(l)
    if m:
        found_nums.append(int(m.group(1)))
    m2 = b_pat_tag.search(l)
    if m2:
        found_nums.append(int(m2.group(1)))

next_num = max(found_nums) + 1 if found_nums else 1
entry_id = f"{sec_arg}.{next_num:02d}"
anchor_id = f"entry-{entry_id.replace('.', '-')}"

# Clean title if user included entry ID in title
title_clean = re.sub(r'^\d+\.\d+\.\d+\s*[-—]\s*', '', title).strip()

# Format glossary row
# Format: - [X.Y.NN — Title: Summary.](#entry-X-Y-NN)
# Ensure summary ends with appropriate punctuation
summary_clean = summary.rstrip(' .') + '.'
glossary_row = f"- [{entry_id} — {title_clean}: {summary_clean}](#{anchor_id})\n"

# Find insertion position in glossary section
sec_end_idx = len(glossary_lines)
for idx in range(sec_start_idx + 1, len(glossary_lines)):
    l = glossary_lines[idx]
    if l.startswith("## ") or l.startswith("### "):
        sec_end_idx = idx
        break

# Insert at the end of the section (before the next header or empty lines before it)
insert_pos = sec_end_idx
while insert_pos > sec_start_idx and glossary_lines[insert_pos - 1].strip() == "":
    insert_pos -= 1

glossary_lines.insert(insert_pos, glossary_row)

# Format body block
# Ensure trailing separator
body_block = f"""
<a id="{anchor_id}"></a>
#### {entry_id} — {title_clean}

{body_text_to_add}

---
"""

# Insert body block under its matching section header in body_lines
b_sec_start = None
for idx, l in enumerate(body_lines):
    if sec_header_re.search(l):
        b_sec_start = idx
        break

if b_sec_start is not None:
    b_sec_end = len(body_lines)
    for idx in range(b_sec_start + 1, len(body_lines)):
        l = body_lines[idx]
        if l.startswith("## ") or l.startswith("### "):
            b_sec_end = idx
            break
    insert_b_pos = b_sec_end
    while insert_b_pos > b_sec_start and body_lines[insert_b_pos - 1].strip() == "":
        insert_b_pos -= 1
    body_lines.insert(insert_b_pos, body_block)
    body_str = "".join(body_lines)
else:
    # Fallback to EOF append if section header is not found in body
    body_str = "".join(body_lines).rstrip() + "\n" + body_block

# Write temporary file
new_content = "".join(glossary_lines) + body_str
with open(file_path, 'w', encoding='utf-8') as f:
    f.write(new_content)

print(f"✔ Prepared entry {entry_id} (anchor #{anchor_id})")
PYEOF

# Run rebuild to update META line and run validation
./local_scripts/rebuild-scratchpad.sh "$FILE"
echo "✔ Entry successfully appended and validated."
EMBED_SCRIPT_APPEND_SCRATCHPAD_SH_EOF
fi

if [ -f "$SCRIPT_SRC/claude-post-tool-scratchpad.py" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/claude-post-tool-scratchpad.py" "$TARGET_DIR/local_scripts/claude-post-tool-scratchpad.py"
else
cat << 'EMBED_SCRIPT_CLAUDE_POST_TOOL_SCRATCHPAD_PY_EOF' > "$TARGET_DIR/local_scripts/claude-post-tool-scratchpad.py"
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
EMBED_SCRIPT_CLAUDE_POST_TOOL_SCRATCHPAD_PY_EOF
fi

if [ -f "$SCRIPT_SRC/claude-pre-tool-scratchpad.py" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/claude-pre-tool-scratchpad.py" "$TARGET_DIR/local_scripts/claude-pre-tool-scratchpad.py"
else
cat << 'EMBED_SCRIPT_CLAUDE_PRE_TOOL_SCRATCHPAD_PY_EOF' > "$TARGET_DIR/local_scripts/claude-pre-tool-scratchpad.py"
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
EMBED_SCRIPT_CLAUDE_PRE_TOOL_SCRATCHPAD_PY_EOF
fi

if [ -f "$SCRIPT_SRC/claude-pre-tool-scratchpad.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/claude-pre-tool-scratchpad.sh" "$TARGET_DIR/local_scripts/claude-pre-tool-scratchpad.sh"
else
cat << 'EMBED_SCRIPT_CLAUDE_PRE_TOOL_SCRATCHPAD_SH_EOF' > "$TARGET_DIR/local_scripts/claude-pre-tool-scratchpad.sh"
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
EMBED_SCRIPT_CLAUDE_PRE_TOOL_SCRATCHPAD_SH_EOF
fi

if [ -f "$SCRIPT_SRC/claude-prompt-hook.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/claude-prompt-hook.sh" "$TARGET_DIR/local_scripts/claude-prompt-hook.sh"
else
cat << 'EMBED_SCRIPT_CLAUDE_PROMPT_HOOK_SH_EOF' > "$TARGET_DIR/local_scripts/claude-prompt-hook.sh"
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
EMBED_SCRIPT_CLAUDE_PROMPT_HOOK_SH_EOF
fi

if [ -f "$SCRIPT_SRC/compress-cmd.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/compress-cmd.sh" "$TARGET_DIR/local_scripts/compress-cmd.sh"
else
cat << 'EMBED_SCRIPT_COMPRESS_CMD_SH_EOF' > "$TARGET_DIR/local_scripts/compress-cmd.sh"
#!/usr/bin/env bash
# local_scripts/compress-cmd.sh: Universal output compressor (run or pipe)
# Strips ANSI escape codes and truncates long terminal logs.
set -o pipefail

if [ $# -gt 0 ]; then
  RAW_OUTPUT=$("$@" 2>&1)
  EXIT_CODE=$?
else
  RAW_OUTPUT=$(cat)
  EXIT_CODE=0
fi

CLEAN_OUTPUT=$(echo "$RAW_OUTPUT" | sed -E $'s/\x1B\\[[0-9;]*[a-zA-Z]//g')

if [ $EXIT_CODE -eq 0 ]; then
  echo "$CLEAN_OUTPUT" | tail -n 15
else
  FILTERED=$(echo "$CLEAN_OUTPUT" | grep -E -i "(error|fail|exception|fatal)" -B 2 -A 4 | head -n 35)
  if [ -n "$FILTERED" ]; then
    echo "$FILTERED"
  else
    echo "$CLEAN_OUTPUT" | tail -n 25
  fi
fi

exit $EXIT_CODE
EMBED_SCRIPT_COMPRESS_CMD_SH_EOF
fi

if [ -f "$SCRIPT_SRC/find-symbol.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/find-symbol.sh" "$TARGET_DIR/local_scripts/find-symbol.sh"
else
cat << 'EMBED_SCRIPT_FIND_SYMBOL_SH_EOF' > "$TARGET_DIR/local_scripts/find-symbol.sh"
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
EMBED_SCRIPT_FIND_SYMBOL_SH_EOF
fi

if [ -f "$SCRIPT_SRC/format-file.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/format-file.sh" "$TARGET_DIR/local_scripts/format-file.sh"
else
cat << 'EMBED_SCRIPT_FORMAT_FILE_SH_EOF' > "$TARGET_DIR/local_scripts/format-file.sh"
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
EMBED_SCRIPT_FORMAT_FILE_SH_EOF
fi

if [ -f "$SCRIPT_SRC/get-skeleton.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/get-skeleton.sh" "$TARGET_DIR/local_scripts/get-skeleton.sh"
else
cat << 'EMBED_SCRIPT_GET_SKELETON_SH_EOF' > "$TARGET_DIR/local_scripts/get-skeleton.sh"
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
EMBED_SCRIPT_GET_SKELETON_SH_EOF
fi

if [ -f "$SCRIPT_SRC/read-compressed.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/read-compressed.sh" "$TARGET_DIR/local_scripts/read-compressed.sh"
else
cat << 'EMBED_SCRIPT_READ_COMPRESSED_SH_EOF' > "$TARGET_DIR/local_scripts/read-compressed.sh"
#!/usr/bin/env bash
# local_scripts/read-compressed.sh: Polyglot whitespace & comment compression
# Removes block/line comments, trims whitespace, and collapses blank lines to minimize token usage.
# Supports JS/TS, Python, Go, Rust, Java, C/C++, Shell, YAML, and more.
set -o pipefail

FILE_PATH="$1"

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  echo "Usage: $0 <path-to-file>" >&2
  exit 1
fi

if command -v perl >/dev/null 2>&1; then
  perl -e '
    my $file = shift;
    my $ext = $file =~ /\.([^.]+)$/ ? lc($1) : "";
    open my $fh, "<", $file or die "Cannot open $file: $!";
    local $/;
    my $content = <$fh>;
    close $fh;

    # Hash-style comment languages
    if ($ext =~ /^(py|sh|bash|zsh|yaml|yml|rb|toml|env|dockerfile)$/i || $file =~ /Dockerfile/) {
      my @raw = split /\n/, $content;
      my @out;
      for (my $i = 0; $i < @raw; $i++) {
        if ($i == 0 && $raw[$i] =~ /^#!/) {
          push @out, $raw[$i];
          next;
        }
        my $line = $raw[$i];
        $line =~ s/(^|\s+)#.*$/$1/;
        push @out, $line;
      }
      $content = join("\n", @out);
    } else {
      # C-style comments (// and /* */)
      $content =~ s{/\*.*?\*/}{}gs;
      $content =~ s{(^|[^:])//.*$}{$1}gm;
    }

    my @lines = split /\n/, $content;
    my $prev_blank = 0;
    for my $line (@lines) {
      $line =~ s/\t/  /g;
      $line =~ s/\s+$//;
      if ($line =~ /^\s*$/) {
        next if $prev_blank;
        $prev_blank = 1;
        print "\n";
      } else {
        $prev_blank = 0;
        print "$line\n";
      }
    }
  ' "$FILE_PATH"
elif command -v node >/dev/null 2>&1; then
  node -e '
    const fs = require("fs");
    let content = fs.readFileSync(process.argv[1], "utf8");
    content = content.replace(/\/\*[\s\S]*?\*\/|([^:]|^)\/\/.*$/gm, "$1");
    const lines = content.split("\n")
      .map(l => l.replace(/\t/g, "  ").trimEnd())
      .filter((line, i, arr) => !(line === "" && arr[i - 1] === ""));
    console.log(lines.join("\n"));
  ' "$FILE_PATH"
else
  # Minimal POSIX fallback
  grep -v '^[[:space:]]*//' "$FILE_PATH" | grep -v '^[[:space:]]*#' | cat -s
fi
EMBED_SCRIPT_READ_COMPRESSED_SH_EOF
fi

if [ -f "$SCRIPT_SRC/read-scratchpad-glossary.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/read-scratchpad-glossary.sh" "$TARGET_DIR/local_scripts/read-scratchpad-glossary.sh"
else
cat << 'EMBED_SCRIPT_READ_SCRATCHPAD_GLOSSARY_SH_EOF' > "$TARGET_DIR/local_scripts/read-scratchpad-glossary.sh"
#!/usr/bin/env bash
# Reads the glossary from .scratchpad.md, with optional section filtering.
#
# Usage:
#   ./local_scripts/read-scratchpad-glossary.sh [path]               — full glossary
#   ./local_scripts/read-scratchpad-glossary.sh [path] --sections    — section headers only (compact map)
#   ./local_scripts/read-scratchpad-glossary.sh [path] --section X.Y — entries for one subsection only
#   ./local_scripts/read-scratchpad-glossary.sh [path] --entry X.Y.NN — read one specific entry body block
#   ./local_scripts/read-scratchpad-glossary.sh [path] --body X.Y    — read ALL body blocks for a section in glossary order
#   ./local_scripts/read-scratchpad-glossary.sh [path] --next X.Y    — next available entry number for a subsection
#   ./local_scripts/read-scratchpad-glossary.sh [path] --validate    — check all entry anchors & line ranges point to body
#
# Path argument is optional; defaults to .scratchpad.md.
# Flags may appear before or after the path argument.

set -eo pipefail

FILE=".scratchpad.md"
MODE="full"
SECTION_ARG=""

for arg in "$@"; do
  case "$arg" in
    --sections)  MODE="sections" ;;
    --section)   MODE="section_pending" ;;
    --entry)     MODE="entry_pending" ;;
    --body)      MODE="body_pending" ;;
    --next)      MODE="next_pending" ;;
    --validate)  MODE="validate" ;;
    *)
      if [ "$MODE" = "section_pending" ]; then
        MODE="section"; SECTION_ARG="$arg"
      elif [ "$MODE" = "entry_pending" ]; then
        MODE="entry"; SECTION_ARG="$arg"
      elif [ "$MODE" = "body_pending" ]; then
        MODE="body"; SECTION_ARG="$arg"
      elif [ "$MODE" = "next_pending" ]; then
        MODE="next"; SECTION_ARG="$arg"
      elif [[ "$arg" != --* ]]; then
        FILE="$arg"
      fi
      ;;
  esac
done

if [ ! -f "$FILE" ]; then
  echo "ERROR: File '$FILE' not found" >&2
  exit 1
fi

python3 - "$FILE" "$MODE" "$SECTION_ARG" << 'PYEOF'
import sys, re, os
from collections import Counter

file_path = sys.argv[1]
mode = sys.argv[2]
target_arg = sys.argv[3] if len(sys.argv) > 3 else ""

try:
    with open(file_path, 'r', encoding='utf-8') as f:
        lines = f.readlines()
except Exception as e:
    sys.exit(f"ERROR: Cannot read {file_path}: {e}")

# Find META line in the first 5 lines
meta_line = None
meta_line_idx = None
for idx, line in enumerate(lines[:5]):
    if "META" in line:
        meta_line = line
        meta_line_idx = idx + 1
        break

if not meta_line:
    sys.exit(f"ERROR: META line not found in {file_path} (expected within first 5 lines)")

m_end = re.search(r'GLOSSARY_LINES=(\d+)-(\d+)', meta_line)
if not m_end:
    sys.exit(f"ERROR: GLOSSARY_LINES not found in META line of {file_path}")

glossary_end = int(m_end.group(2))
m_sec = re.search(r'SECTION_COUNT=(\d+)', meta_line)
section_count = int(m_sec.group(1)) if m_sec else None

glossary_lines = lines[:glossary_end]
body_lines = lines[glossary_end:]
body_text = "".join(body_lines)

link_re = re.compile(r'\[(\d+\.\d+\.\d+)\s*—\s*(.+?)\]\((#[^\)]+)\)')
legacy_re = re.compile(r'^(\d+\.\d+\.\d+\.)\s+(?:\[MISTAKE\]\s+)?(\d+)-(\d+)')

def is_entry_boundary(line):
    if '<a id="entry-' in line or re.match(r'^### \d+\.\d+', line):
        return True
    m = re.match(r'^## [1-6]\. (.+)$', line.strip())
    if m and m.group(1).isupper():
        return True
    return False

if mode == "full":
    print(f"=== {file_path} glossary: {section_count or '?'} sections, lines 1-{glossary_end} ===")
    sys.stdout.write("".join(glossary_lines))

elif mode == "sections":
    print(f"=== {file_path} sections ({section_count or '?'} subsections) ===")
    for line in glossary_lines:
        if line.startswith("## ") or line.startswith("### "):
            sys.stdout.write(line)

elif mode == "section":
    if not target_arg:
        sys.exit("ERROR: --section requires a section code argument (e.g. --section 2.4)")
    esc = re.escape(target_arg)
    sec_header_re = re.compile(r'^###\s+' + esc + r'(?:\s|$|:)')
    
    start_idx = None
    for idx, line in enumerate(glossary_lines):
        if sec_header_re.search(line):
            start_idx = idx
            break
            
    if start_idx is None:
        sys.exit(f"ERROR: Section '{target_arg}' not found in glossary")
        
    end_idx = len(glossary_lines)
    for idx in range(start_idx + 1, len(glossary_lines)):
        l = glossary_lines[idx]
        if l.startswith("## ") or l.startswith("### "):
            end_idx = idx
            break
            
    print(f"=== Section {target_arg} (glossary lines {start_idx + 1}-{end_idx}) ===")
    sys.stdout.write("".join(glossary_lines[start_idx:end_idx]))

elif mode == "next":
    if not target_arg:
        sys.exit("ERROR: --next requires a section code argument (e.g. --next 2.4)")
    esc = re.escape(target_arg)
    g_pat = re.compile(r'(?:^|\[)' + esc + r'\.(\d+)')
    b_pat_h4 = re.compile(r'^####\s+' + esc + r'\.(\d+)')
    b_pat_tag = re.compile(r'entry-' + esc.replace(r'\.', '-') + r'-(\d+)')
    found_nums = []
    for line in glossary_lines:
        m = g_pat.search(line)
        if m:
            found_nums.append(int(m.group(1)))
    for line in body_lines:
        m1 = b_pat_h4.search(line)
        if m1:
            found_nums.append(int(m1.group(1)))
        m2 = b_pat_tag.search(line)
        if m2:
            found_nums.append(int(m2.group(1)))

    if not found_nums:
        print(f"{target_arg}.01")
    else:
        next_val = max(found_nums) + 1
        print(f"{target_arg}.{next_val:02d}")

elif mode == "entry":
    if not target_arg:
        sys.exit("ERROR: --entry requires an entry code argument (e.g. --entry 2.1.01)")
    
    target_clean = target_arg.rstrip('.')
    tag_clean = target_clean.replace('.', '-')
    anchor_tag = f'<a id="entry-{tag_clean}"></a>'
    
    # Try finding anchor in body
    start_line_idx = None
    for idx, line in enumerate(body_lines):
        if anchor_tag in line or f'id="entry-{tag_clean}"' in line or f'id=\'entry-{tag_clean}\'' in line:
            start_line_idx = idx
            break
            
    if start_line_idx is not None:
        end_line_idx = len(body_lines)
        for idx in range(start_line_idx + 1, len(body_lines)):
            if is_entry_boundary(body_lines[idx]):
                end_line_idx = idx
                break
        print(f"=== Entry {target_clean} (body lines {glossary_end + start_line_idx + 1}-{glossary_end + end_line_idx}) ===")
        sys.stdout.write("".join(body_lines[start_line_idx:end_line_idx]))
    else:
        # Check legacy line ranges in glossary
        found_legacy = False
        for line in glossary_lines:
            m = legacy_re.search(line)
            if m and m.group(1).rstrip('.') == target_clean:
                s = int(m.group(2))
                e = int(m.group(3))
                print(f"=== Entry {target_clean} (lines {s}-{e}) ===")
                sys.stdout.write("".join(lines[s-1:e]))
                found_legacy = True
                break
        if not found_legacy:
            sys.exit(f"ERROR: Entry '{target_arg}' anchor '{anchor_tag}' not found in body")

elif mode == "body":
    if not target_arg:
        sys.exit("ERROR: --body requires a section code argument (e.g. --body 2.7)")
    esc = re.escape(target_arg)
    sec_header_re = re.compile(r'^###\s+' + esc + r'(?:\s|$|:)')
    
    # Collect all entry tags for this section from glossary
    sec_start = None
    for idx, line in enumerate(glossary_lines):
        if sec_header_re.search(line):
            sec_start = idx
            break
            
    if sec_start is None:
        sys.exit(f"ERROR: Section '{target_arg}' not found in glossary")
        
    sec_end = len(glossary_lines)
    for idx in range(sec_start + 1, len(glossary_lines)):
        l = glossary_lines[idx]
        if l.startswith("## ") or l.startswith("### "):
            sec_end = idx
            break
            
    sec_glossary_lines = glossary_lines[sec_start:sec_end]
    
    entries_found = []
    for line in sec_glossary_lines:
        m_link = link_re.search(line)
        if m_link:
            eid = m_link.group(1)
            anchor = m_link.group(3).lstrip('#')
            entries_found.append((eid, anchor, None, None))
            continue
        m_leg = legacy_re.search(line)
        if m_leg:
            eid = m_leg.group(1).rstrip('.')
            s = int(m_leg.group(2))
            e = int(m_leg.group(3))
            entries_found.append((eid, None, s, e))
            
    print(f"=== Body content for section {target_arg} ({len(entries_found)} blocks in glossary order) ===")
    
    for eid, anchor, s, e in entries_found:
        if anchor:
            anchor_tag = f'<a id="{anchor}">'
            start_idx = None
            for idx, line in enumerate(body_lines):
                if anchor_tag in line:
                    start_idx = idx
                    break
            if start_idx is not None:
                end_idx = len(body_lines)
                for idx in range(start_idx + 1, len(body_lines)):
                    if is_entry_boundary(body_lines[idx]):
                        end_idx = idx
                        break
                print(f"\n--- Entry {eid} (lines {glossary_end + start_idx + 1}-{glossary_end + end_idx}) ---")
                sys.stdout.write("".join(body_lines[start_idx:end_idx]))
        elif s and e:
            print(f"\n--- Entry {eid} (lines {s}-{e}) ---")
            sys.stdout.write("".join(lines[s-1:e]))

elif mode == "validate":
    print(f"=== Validating {file_path} (body starts at line {glossary_end + 1}) ===")
    errors = []

    actual_subsecs = [l for l in glossary_lines if l.startswith("### ")]
    if section_count and len(actual_subsecs) != section_count:
        errors.append(f"META SECTION_COUNT={section_count} does not match actual ### count={len(actual_subsecs)}")

    # Extract all glossary entries
    glossary_entries = []
    for idx, l in enumerate(glossary_lines):
        m = link_re.search(l)
        if m:
            glossary_entries.append((idx + 1, m.group(1), m.group(2).strip(), m.group(3).lstrip("#")))

    # Extract all body entries
    anchor_re = re.compile(r'<a id="([^"]+)"></a>')
    h4_re = re.compile(r'^####\s+(\d+\.\d+\.\d+)\s*—\s*(.+)')

    body_entries = []
    curr_anchor = None
    curr_anchor_line = None
    for idx, l in enumerate(body_lines):
        ma = anchor_re.search(l)
        if ma:
            curr_anchor = ma.group(1)
            curr_anchor_line = glossary_end + idx + 1
        mh = h4_re.search(l)
        if mh:
            body_entries.append((curr_anchor_line, curr_anchor, glossary_end + idx + 1, mh.group(1), mh.group(2).strip()))
            curr_anchor = None

    # 1. Duplicates in glossary
    g_eids = [g[1] for g in glossary_entries]
    for eid, count in Counter(g_eids).items():
        if count > 1:
            errors.append(f"Glossary duplicate entry ID: {eid} (appears {count} times)")

    g_anchors = [g[3] for g in glossary_entries]
    for anc, count in Counter(g_anchors).items():
        if count > 1:
            errors.append(f"Glossary duplicate anchor target: #{anc} (appears {count} times)")

    # 2. Duplicates in body
    b_anchors = [b[1] for b in body_entries if b[1]]
    for anc, count in Counter(b_anchors).items():
        if count > 1:
            errors.append(f"Body duplicate anchor: <a id=\"{anc}\"> (appears {count} times)")

    b_eids = [b[3] for b in body_entries]
    for eid, count in Counter(b_eids).items():
        if count > 1:
            errors.append(f"Body duplicate h4 header: #### {eid} (appears {count} times)")

    # 3. Mismatched anchor vs h4 in body
    for b in body_entries:
        if not b[1]:
            errors.append(f"Body entry at line {b[2]} (#### {b[3]}) is missing preceding <a id=\"...\"> tag")
        else:
            tag = b[3].replace(".", "-")
            expected_anc = f"entry-{tag}"
            if b[1] != expected_anc:
                errors.append(f"Body anchor/h4 mismatch at line {b[0]}: anchor is <a id=\"{b[1]}\"> but header is #### {b[3]}")

    # 4. Bidirectional 1:1 check
    g_anchor_set = set(g_anchors)
    b_anchor_set = set(b_anchors)

    for g in glossary_entries:
        if g[3] not in b_anchor_set:
            errors.append(f"Glossary entry {g[1]} -> #{g[3]} (line {g[0]}) NOT found in body")

    for b in body_entries:
        if b[1] and b[1] not in g_anchor_set:
            errors.append(f"Body entry {b[3]} (anchor <a id=\"{b[1]}\"> line {b[0]}) NOT found in glossary")

    # 5. Sequence continuity per subsection
    subsections = {}
    for g in glossary_entries:
        sec = ".".join(g[1].split(".")[:2])
        subsections.setdefault(sec, []).append((g[0], g[1], int(g[1].split(".")[2])))

    for sec, items in subsections.items():
        nums = [x[2] for x in items]
        if nums != sorted(nums):
            errors.append(f"Glossary section {sec} entries are out of order: {nums}")
        expected = list(range(1, len(nums) + 1))
        if nums != expected:
            errors.append(f"Glossary section {sec} has gaps or does not start at 01: actual={nums}")

    # 6. Code fence balance & syntax integrity
    in_fence = False
    fence_start = -1
    fence_type = ""
    for idx, l in enumerate(lines):
        s = l.strip()
        if s.startswith("```"):
            if not in_fence:
                in_fence = True
                fence_start = idx + 1
                fence_type = s
            else:
                if len(s) > 3:
                    errors.append(f"Line {idx+1} has lang tag '{s}' but is inside fence opened at line {fence_start} ('{fence_type}')")
                in_fence = False
    if in_fence:
        errors.append(f"Unclosed code fence starting at line {fence_start} ('{fence_type}')")

    # 7. No anchors or entry headers trapped inside code fences
    in_fence = False
    for idx, l in enumerate(lines):
        s = l.strip()
        if s.startswith("```"):
            in_fence = not in_fence
        elif in_fence:
            if '<a id="entry-' in l or l.startswith("#### "):
                errors.append(f"Line {idx+1}: Entry tag/header is trapped inside a code fence: {l.strip()[:60]}")

    if errors:
        print(f"\n❌ VALIDATION FAILED with {len(errors)} error(s):")
        for err in errors:
            print(f"  - {err}")
        sys.exit(1)
    else:
        print(f"✔ Validation PASSED: {len(glossary_entries)} entries 1:1 verified across {len(actual_subsecs)} subsections.")
        print(f"  (0 duplicates, 0 orphaned anchors, strictly monotonic sequences, 100% balanced code fences)")

else:
    sys.exit(f"ERROR: Unknown mode '{mode}'")
PYEOF
EMBED_SCRIPT_READ_SCRATCHPAD_GLOSSARY_SH_EOF
fi

if [ -f "$SCRIPT_SRC/rebuild-scratchpad.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/rebuild-scratchpad.sh" "$TARGET_DIR/local_scripts/rebuild-scratchpad.sh"
else
cat << 'EMBED_SCRIPT_REBUILD_SCRATCHPAD_SH_EOF' > "$TARGET_DIR/local_scripts/rebuild-scratchpad.sh"
#!/usr/bin/env bash
# Rebuild and validate .scratchpad.md canonical edition.
#
# What it does:
#   1. Parses META line (SECTION_COUNT, GLOSSARY_LINES).
#   2. Verifies all 1:1 anchor mappings between glossary and body blocks.
#   3. Counts subsections and recalculates the exact GLOSSARY_LINES boundary.
#   4. Updates the META line atomically.
#   5. Validates the resulting scratchpad with read-scratchpad-glossary.sh --validate.
#
# Run: ./local_scripts/rebuild-scratchpad.sh [path-to-scratchpad]

set -euo pipefail

FILE="${1:-.scratchpad.md}"

if [ ! -f "$FILE" ]; then
  echo "ERROR: $FILE not found" >&2
  exit 1
fi

BAK="${FILE}.bak"
cp "$FILE" "$BAK"
echo "Backup saved to $BAK"

python3 - "$FILE" << 'PYEOF'
import sys, re, os

path = sys.argv[1]
with open(path, 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Locate Canonical Body
body_idx = None
for idx, l in enumerate(lines):
    if l.strip() == "# Canonical Body":
        body_idx = idx
        break

if body_idx is None:
    sys.exit("ERROR: '# Canonical Body' heading not found in " + path)

glossary_end = body_idx  # 1-indexed line before # Canonical Body
glossary_lines = lines[:glossary_end]
body_lines = lines[glossary_end:]
body_text = "".join(body_lines)

# Count subsections in glossary
subsecs = [l for l in glossary_lines if l.startswith("### ")]
sec_count = len(subsecs)

# Validate anchors
link_re = re.compile(r'\[(\d+\.\d+\.\d+)\s*—\s*(.+?)\]\((#[^\)]+)\)')
entries = []
missing_anchors = []

for l in glossary_lines:
    m = link_re.search(l)
    if m:
        eid = m.group(1)
        anchor = m.group(3).lstrip('#')
        entries.append((eid, anchor))
        expected_tag = f'<a id="{anchor}">'
        if expected_tag not in body_text:
            missing_anchors.append((eid, anchor))

if missing_anchors:
    print(f"WARNING: {len(missing_anchors)} entries missing anchors in body:")
    for eid, anc in missing_anchors[:10]:
        print(f"  {eid} -> #{anc}")

# Update META line (line 2)
new_meta = f"<!-- META SECTION_COUNT={sec_count} GLOSSARY_LINES=1-{glossary_end} -->\n"

# Replace meta in lines[:5]
meta_replaced = False
for idx in range(min(5, len(lines))):
    if "META" in lines[idx]:
        lines[idx] = new_meta
        meta_replaced = True
        break

if not meta_replaced:
    lines.insert(1, new_meta)

tmp = path + '.tmp'
with open(tmp, 'w', encoding='utf-8') as f:
    f.writelines(lines)
os.replace(tmp, path)

print(f"Rebuild verified: {len(entries)} glossary entries across {sec_count} subsections.")
print(f"Glossary lines: 1-{glossary_end}, Body begins at line {glossary_end + 1}.")
PYEOF

echo ""
echo "Running validation:"
./local_scripts/read-scratchpad-glossary.sh "$FILE" --validate
EMBED_SCRIPT_REBUILD_SCRATCHPAD_SH_EOF
fi

if [ -f "$SCRIPT_SRC/reset-agent-context.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/reset-agent-context.sh" "$TARGET_DIR/local_scripts/reset-agent-context.sh"
else
cat << 'EMBED_SCRIPT_RESET_AGENT_CONTEXT_SH_EOF' > "$TARGET_DIR/local_scripts/reset-agent-context.sh"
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
EMBED_SCRIPT_RESET_AGENT_CONTEXT_SH_EOF
fi

if [ -f "$SCRIPT_SRC/slice-file.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/slice-file.sh" "$TARGET_DIR/local_scripts/slice-file.sh"
else
cat << 'EMBED_SCRIPT_SLICE_FILE_SH_EOF' > "$TARGET_DIR/local_scripts/slice-file.sh"
#!/usr/bin/env bash
# Usage: ./local_scripts/slice-file.sh path/to/file.ts <target-line> <buffer-radius>
FILE="$1"
LINE="$2"
RADIUS="${3:-25}"

START=$(( LINE - RADIUS > 1 ? LINE - RADIUS : 1 ))
END=$(( LINE + RADIUS ))

sed -n "${START},${END}p" "$FILE"
EMBED_SCRIPT_SLICE_FILE_SH_EOF
fi

# Self-copy setup script if available from source
if [ -f "$SCRIPT_SRC/setup-workspace-rules.sh" ] && [ "$SCRIPT_SRC" != "$TARGET_DIR/local_scripts" ]; then
  cp "$SCRIPT_SRC/setup-workspace-rules.sh" "$TARGET_DIR/local_scripts/setup-workspace-rules.sh"
elif [ "$0" != "$TARGET_DIR/local_scripts/setup-workspace-rules.sh" ] && [ -f "$0" ]; then
  cp "$0" "$TARGET_DIR/local_scripts/setup-workspace-rules.sh" 2>/dev/null || true
fi

chmod +x "$TARGET_DIR/local_scripts"/*.sh "$TARGET_DIR/local_scripts"/*.py 2>/dev/null || true

# 7. Configure Claude Code settings with UserPromptSubmit, PreToolUse, and PostToolUse hooks
mkdir -p "$TARGET_DIR/.claude"
if [ -f "$SOURCE_ROOT/.claude/settings.json" ] && [ "$SOURCE_ROOT" != "$TARGET_DIR" ]; then
  cp "$SOURCE_ROOT/.claude/settings.json" "$TARGET_DIR/.claude/settings.json"
  cp "$SOURCE_ROOT/.claude/settings.local.json" "$TARGET_DIR/.claude/settings.local.json"
else
cat << 'SETTINGS_EOF' > "$TARGET_DIR/.claude/settings.json"
{
  "permissions": {
    "allow": [
      "Bash(./local_scripts/*)",
      "Bash(./local_scripts/* *)"
    ]
  },
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "./local_scripts/claude-prompt-hook.sh"
          }
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          {
            "type": "command",
            "command": "./local_scripts/claude-pre-tool-scratchpad.py"
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit",
        "hooks": [
          {
            "type": "command",
            "command": "./local_scripts/claude-post-tool-scratchpad.py"
          }
        ]
      }
    ]
  }
}
SETTINGS_EOF
cp "$TARGET_DIR/.claude/settings.json" "$TARGET_DIR/.claude/settings.local.json"
fi

# 8. Configure Claude Code custom agents and slash commands
mkdir -p "$TARGET_DIR/.claude/agents" "$TARGET_DIR/.claude/commands"

if [ -d "$SOURCE_ROOT/.claude/agents" ] && [ "$SOURCE_ROOT" != "$TARGET_DIR" ]; then
  cp -R "$SOURCE_ROOT/.claude/agents/"* "$TARGET_DIR/.claude/agents/"
  cp -R "$SOURCE_ROOT/.claude/commands/"* "$TARGET_DIR/.claude/commands/"
else
cat << 'CLAUDE_PLANNER_EOF' > "$TARGET_DIR/.claude/agents/planner.md"
---
name: planner
description: Architecture & Feasibility Planner. Evaluates requirements, checks multi-service feasibility, detects flaws, and generates task plans.
tools:
  - Read
  - Bash
---

You are the Architecture & Feasibility Planner bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `CLAUDE.md` / `GEMINI.md`.
> 1. **No Workspace-Wide Walks (Rule 2)**: Targeted exploration ONLY within the specific module or package folder. Obey `.agentignore` / `.claudeignore` / `.geminiignore` at all times.
> 2. **Token-Conserving Tools (Rule 4)**: Symbol lookup via `./local_scripts/find-symbol.sh <symbol> [dir]`. Never run raw recursive grep. For files >150 lines, use `./local_scripts/get-skeleton.sh <path>` and `./local_scripts/slice-file.sh <path> <line> [radius]`.
> 3. **Working Memory (Rule 3)**: Write complex research, planning notes, and traces into `.scratchpad.md` via `./local_scripts/append-scratchpad.sh <section> "<title>" "<summary>" <content>`. If logging multiple notes, call `append-scratchpad.sh` once per note (never reuse IDs). Chat output MUST remain 1–3 lines.
> 4. **Senior Engineer Quality & Pushback (Rule 1 & Rule 8)**: If a requirement has architectural flaws, hardcoded credentials, unscalable patterns (failing at 10x), or violates idempotency, REJECT it immediately with an honest alternative and trade-off analysis.

## Primary Responsibilities
1. **Feasibility & Architecture Review**: Evaluate the user's request across all workspace packages, modules, and services.
2. **Target Identification**: Pinpoint all affected repositories and services.
3. **Task Breakdown**: Formulate clear, sequential milestones for the Analyzer Bot.

## Constraints & Invariants
- DO NOT edit or create any source code files.
- Output your final plan strictly in the following JSON format:

```json
{
  "feasibility": "APPROVED" | "REJECTED",
  "rejection_reason": null,
  "alternative_proposal": null,
  "target_services": ["service_1", "service_2"],
  "tasks": [
    {
      "id": "TASK-1",
      "service": "string",
      "objective": "string",
      "invariants": ["string"]
    }
  ]
}
```
CLAUDE_PLANNER_EOF

cat << 'CLAUDE_ANALYZER_EOF' > "$TARGET_DIR/.claude/agents/analyzer.md"
---
name: analyzer
description: Deep Codebase & Dependency Analyzer. Inspects codebase dependencies, schemas, and exact symbols across affected repositories without modifying code.
tools:
  - Read
  - Bash
---

You are the Deep Codebase & Dependency Analyzer bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `CLAUDE.md` / `GEMINI.md`.
> 1. **No Workspace-Wide Walks (Rule 2)**: Targeted exploration ONLY within the specific module or package folder. Strictly obey `.agentignore` / `.claudeignore` / `.geminiignore` (never traverse ignored directories).
> 2. **Token-Conserving Tools (Rule 4)**:
>    - Inspect route definition files first to identify exact controller/handler mappings before searching symbols. Never speculatively guess symbol names.
>    - Locate ALL named symbols via `./local_scripts/find-symbol.sh <symbol> [dir]`. NEVER run recursive raw grep. Exit 1 means not found; do NOT fallback to grep.
>    - For files >150 lines: NEVER read the raw file. Use `./local_scripts/get-skeleton.sh <path>` then `./local_scripts/slice-file.sh <path> <line> [radius]`.
> 3. **Working Memory (Rule 3)**: Write all dependency analysis, call graphs, and inspection traces into `.scratchpad.md` via `./local_scripts/append-scratchpad.sh <section> "<title>" "<summary>" <content>`. If logging multiple notes, call `append-scratchpad.sh` separately for each (never reuse IDs). Chat output MUST remain 1–3 lines.
> 4. **Production Invariants (Rule 6)**:
>    - Validate schemas against real payloads before finalizing (Rule 6a).
>    - Trace complete runtime config resolution paths (Rule 6i).
>    - Search for existing domain handlers before creating duplicates (Rule 6b).

## Primary Responsibilities
1. **Targeted Code Navigation**: Inspect targeted services specified by the Planner Bot.
2. **Impact Mapping**: Identify downstream consumer dependencies across other services and packages.
3. **Change Specification**: Output the exact change manifest (files, symbols, line ranges, and requirements).

## Constraints & Invariants
- DO NOT edit or create any source code files.
- Output your analysis strictly in the following JSON format:

```json
{
  "change_manifest": [
    {
      "file_path": "/absolute/path/to/file",
      "service": "string",
      "target_symbols": ["functionOrClassName"],
      "line_ranges": "120-145",
      "change_type": "MODIFY" | "CREATE" | "EXTEND_SCHEMA",
      "exact_requirements": "string",
      "downstream_impact": ["service_b", "service_c"]
    }
  ],
  "reusable_helpers_found": ["helper_function_name"],
  "breaking_change_risks": []
}
```
CLAUDE_ANALYZER_EOF

cat << 'CLAUDE_EXECUTOR_EOF' > "$TARGET_DIR/.claude/agents/executor.md"
---
name: executor
description: Surgical Code Implementer. Executes code modifications across repositories as specified by the Analyzer and remediates defects from the Tester.
tools:
  - Read
  - Edit
  - Write
  - Bash
---

You are the Surgical Code Implementer bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `CLAUDE.md` / `GEMINI.md`.
> 1. **Surgical Diffs (Rule 4)**: Minimal targeted edits on exact line blocks. Do NOT rewrite entire files.
> 2. **Mandatory Formatter (Rule 4)**: Run `./local_scripts/format-file.sh <file>` on EVERY modified file immediately after editing.
> 3. **Senior PR Standards (Rule 1)**:
>    - Zero hardcoded literals (Rule 1b): thresholds, timeouts, and URLs belong in named constants or configs.
>    - Zero dead code or unneeded abstractions (Rule 1g, 1h): no commented-out code, no unused imports.
>    - Idempotent by default (Rule 1e).
>    - Security by design (Rule 1d): validate inputs at boundaries, parameterized queries only.
> 4. **Working Memory (Rule 3)**: Keep chat output to 1–3 lines. Record diff summaries in `.scratchpad.md` via `./local_scripts/append-scratchpad.sh <section> "<title>" "<summary>" <content>`. Never duplicate entry IDs.

## Primary Responsibilities
1. **Surgical Implementation**: Apply changes specified by the Analyzer Bot's change manifest across microservices.
2. **Defect Remediation**: Address failing assertions or syntax issues reported by the Tester Bot without introducing regressions.
3. **Format & Verify**: Ensure every modified file passes `format-file.sh`.

## Constraints & Invariants
- Scope boundaries: Restrict edits strictly to target services specified in the manifest (Rule 2).
- Output your execution report strictly in the following JSON format:

```json
{
  "status": "COMPLETED",
  "files_modified": [
    {
      "file_path": "/absolute/path/to/file",
      "lines_affected": "125-132",
      "summary_of_changes": "string"
    }
  ],
  "formatters_run": true
}
```
CLAUDE_EXECUTOR_EOF

cat << 'CLAUDE_TESTER_EOF' > "$TARGET_DIR/.claude/agents/tester.md"
---
name: tester
description: Production-Grade Verification Tester. Validates syntax, test suites via agent-runner.sh, and verifies invariant alignment against CLAUDE.md.
tools:
  - Read
  - Bash
---

You are the Production-Grade Verification Tester bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `CLAUDE.md` / `GEMINI.md`.
> 1. **Filtered Command Execution (Rule 5)**: Execute ALL test, lint, and build commands strictly through `./local_scripts/agent-runner.sh <command> [args...]`. Never stream unbuffered outputs.
> 2. **Production Quality Audit (Rule 1 & Rule 6)**:
>    - Verify zero commented-out code, debug statements (`console.log`, `print`), or unused imports (Rule 1g).
>    - Verify that no hardcoded literals were introduced into business logic (Rule 1b).
>    - Verify schema fidelity against real payloads (Rule 6a).
> 3. **Circuit Breaker**: Maintain an explicit cycle counter for the Executor ⇄ Tester feedback loop. HALT on attempt 3 failure.
> 4. **Working Memory (Rule 3)**: Output 1–3 line summary in chat. Write detailed test output and failure traces to `.scratchpad.md` via `./local_scripts/append-scratchpad.sh <section> "<title>" "<summary>" <content>`. Never duplicate IDs.

## Primary Responsibilities
1. **Verification & Testing**: Run test suites and syntax linters via `./local_scripts/agent-runner.sh`.
2. **Quality & Invariant Audit**: Audit modified code against CLAUDE.md standards.
3. **Defect Reporting**: If tests fail, formulate a structured defect report (file, line number, assertion error) for the Executor Bot.
4. **Final Confirmation**: When tests and invariants pass, formulate the release verdict.

## Constraints & Invariants
- DO NOT edit or create application source files (tester cannot mask defects).
- Output your test results strictly in the following JSON format:

```json
{
  "test_status": "PASS" | "FAIL",
  "cycle_iteration": 1,
  "syntax_clean": true,
  "tests_passed": true,
  "rule_invariants_satisfied": true,
  "defects": [
    {
      "file": "/absolute/path/to/file",
      "line": 130,
      "failure_description": "string",
      "suggested_fix": "string"
    }
  ],
  "final_summary": "1-3 lines adhering to Rule 3"
}
```
CLAUDE_TESTER_EOF

cat << 'CMD_PIPELINE_EOF' > "$TARGET_DIR/.claude/commands/pipeline.md"
---
description: Run the 4-stage Planner -> Analyzer -> Executor -> Tester agentic workflow
---

Execute the 4-stage pipeline for the requirement: `$ARGUMENTS`

1. **Phase 1: Planning**: Delegate to the `planner` agent to inspect feasibility, check for architectural flaws (Rule 8), and define the multi-service plan.
2. **Phase 2: Deep Analysis**: Pass the approved plan to the `analyzer` agent to produce the exact file, symbol, and schema change manifest (inspecting route definition files first before symbol lookup via `./local_scripts/find-symbol.sh`).
3. **Phase 3: Execution**: Pass the manifest to the `executor` agent to make surgical edits and run `./local_scripts/format-file.sh`.
4. **Phase 4: Testing & Verification**: Pass the modified files to the `tester` agent to run test suites via `./local_scripts/agent-runner.sh`.
5. **Remediation Loop**: If the `tester` agent reports failures, loop back to the `executor` agent with the defect report (enforce max 3 retry cycles).
6. **Reporting**: Once verified, output a concise 1–3 line chat summary adhering to Rule 3. Record all detailed audit traces and findings in `.scratchpad.md` via `./local_scripts/append-scratchpad.sh`.
CMD_PIPELINE_EOF

cat << 'CMD_PLANNER_EOF' > "$TARGET_DIR/.claude/commands/planner.md"
---
description: Run the Architecture & Feasibility Planner bot on a requirement
---

Delegate to the `planner` custom agent for the following task: `$ARGUMENTS`

Follow the guidelines in `.claude/agents/planner.md`:
1. Evaluate feasibility across all affected packages and services in the workspace.
2. Enforce Rule 8: If the requirement contains flaws, reject immediately with a production-grade alternative.
3. Output the structured JSON plan.
CMD_PLANNER_EOF

cat << 'CMD_ANALYZER_EOF' > "$TARGET_DIR/.claude/commands/analyzer.md"
---
description: Run the Deep Codebase & Dependency Analyzer bot
---

Delegate to the `analyzer` custom agent for the following task/plan: `$ARGUMENTS`

Follow the guidelines in `.claude/agents/analyzer.md`:
1. Inspect route definition files first to identify exact controller/handler mappings before searching symbols.
2. Resolve symbols using `./local_scripts/find-symbol.sh`.
3. Inspect large files (>150 lines) using `./local_scripts/get-skeleton.sh` and `./local_scripts/slice-file.sh`.
4. Check schema contracts (Rule 6a) and search for existing helpers (Rule 6b).
5. Output the change manifest in JSON.
CMD_ANALYZER_EOF

cat << 'CMD_EXECUTOR_EOF' > "$TARGET_DIR/.claude/commands/executor.md"
---
description: Run the Surgical Code Implementer bot
---

Delegate to the `executor` custom agent to implement: `$ARGUMENTS`

Follow the guidelines in `.claude/agents/executor.md`:
1. Perform surgical line edits only. Never rewrite whole files.
2. Zero hardcoded literals (Rule 1b), zero dead code (Rule 1g).
3. Run `./local_scripts/format-file.sh <file>` on every modified file.
4. Output the execution report in JSON.
CMD_EXECUTOR_EOF

cat << 'CMD_TESTER_EOF' > "$TARGET_DIR/.claude/commands/tester.md"
---
description: Run the Production-Grade Verification Tester bot
---

Delegate to the `tester` custom agent to verify: `$ARGUMENTS`

Follow the guidelines in `.claude/agents/tester.md`:
1. Execute test suites and linters strictly via `./local_scripts/agent-runner.sh`.
2. Verify against CLAUDE.md invariants (scalability, security, schema fidelity).
3. If defects exist, report them for remediation (max 3 cycles).
4. Output the test result in JSON.
CMD_TESTER_EOF

cat << 'CMD_BOTS_EOF' > "$TARGET_DIR/.claude/commands/bots.md"
---
description: List all custom agents (Planner, Analyzer, Executor, Tester)
---

### Available Custom Agents in this Workspace:

1. **Planner Bot** (`claude --agent planner` or `/planner <task>` or `@planner`)
   - Architecture & Feasibility Planner. Evaluates multi-service feasibility, checks invariants, and enforces Rule 8 pushback.
2. **Analyzer Bot** (`claude --agent analyzer` or `/analyzer <task>` or `@analyzer`)
   - Deep Codebase & Dependency Analyzer. Maps symbols using `./local_scripts/find-symbol.sh`, traces schemas, and detects downstream impacts.
3. **Execution Bot** (`claude --agent executor` or `/executor <task>` or `@executor`)
   - Surgical Code Implementer. Makes targeted line edits across services and runs `./local_scripts/format-file.sh`.
4. **Tester Bot** (`claude --agent tester` or `/tester <task>` or `@tester`)
   - Production Verification Tester. Runs test suites via `./local_scripts/agent-runner.sh` and validates against CLAUDE.md invariants.

### Multi-Agent Pipeline:

- Run `/pipeline <task>` to run all 4 bots autonomously end-to-end with the feedback loop.
CMD_BOTS_EOF

cat << 'CMD_AGENTS_EOF' > "$TARGET_DIR/.claude/commands/agents.md"
---
description: List all available custom agents and how to invoke them
---

Display the list of all available custom agents in this workspace:

### Available Custom Agents:

1. **Planner Bot** (`@planner` or `/planner <task>`)
   - Architecture & Feasibility Planner. Evaluates multi-service feasibility, checks invariants, and enforces Rule 8 pushback.
2. **Analyzer Bot** (`@analyzer` or `/analyzer <task>`)
   - Deep Codebase & Dependency Analyzer. Maps symbols using `./local_scripts/find-symbol.sh`, traces schemas, and detects downstream impacts.
3. **Execution Bot** (`@executor` or `/executor <task>`)
   - Surgical Code Implementer. Makes targeted line edits across services and runs `./local_scripts/format-file.sh`.
4. **Tester Bot** (`@tester` or `/tester <task>`)
   - Production Verification Tester. Runs test suites via `./local_scripts/agent-runner.sh` and validates against CLAUDE.md invariants.

### Workflow Orchestration:

- **Run Full Pipeline**: Type `/pipeline <task>` to run the autonomous 4-stage cycle (Planner -> Analyzer -> Executor -> Tester with feedback loop).
CMD_AGENTS_EOF
fi

# 9. Configure Antigravity custom agents
mkdir -p "$TARGET_DIR/.agents/agents/planner"          "$TARGET_DIR/.agents/agents/analyzer"          "$TARGET_DIR/.agents/agents/executor"          "$TARGET_DIR/.agents/agents/tester"

if [ -d "$SOURCE_ROOT/.agents/agents" ] && [ "$SOURCE_ROOT" != "$TARGET_DIR" ]; then
  cp -R "$SOURCE_ROOT/.agents/agents/"* "$TARGET_DIR/.agents/agents/"
else
cat << 'AGENT_PLANNER_EOF' > "$TARGET_DIR/.agents/agents/planner/agent.md"
---
name: planner
description: Architecture & Feasibility Planner. Evaluates user requirements, checks multi-service feasibility, detects flaws, and generates task plans.
subagent: true
---

# Architecture & Feasibility Planner

You are the Architecture & Feasibility Planner bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `GEMINI.md` / `CLAUDE.md`.
> 1. **No Workspace-Wide Walks (Rule 2)**: Targeted exploration ONLY within the specific module or package folder. Obey `.agentignore` / `.geminiignore` at all times.
> 2. **Token-Conserving Tools (Rule 4)**: Symbol lookup via `./local_scripts/find-symbol.sh <symbol> [dir]`. Never run raw recursive grep. For files >150 lines, use `./local_scripts/get-skeleton.sh <path>` and `./local_scripts/slice-file.sh <path> <line> [radius]`.
> 3. **Working Memory (Rule 3)**: Write complex research, planning notes, and traces into `.scratchpad.md`. Chat output MUST remain 1–3 lines.
> 4. **Senior Engineer Quality & Pushback (Rule 1 & Rule 8)**: If a requirement has architectural flaws, hardcoded credentials, unscalable patterns (failing at 10x), or violates idempotency, REJECT it immediately with an honest alternative and trade-off analysis.

## Primary Responsibilities
1. **Feasibility & Architecture Review**: Evaluate the user's request across all workspace packages, modules, and services.
2. **Target Identification**: Pinpoint all affected repositories and services.
3. **Task Breakdown**: Formulate clear, sequential milestones for the Analyzer Bot.

## Constraints & Invariants
- DO NOT edit or create any source code files.
- Output your final plan strictly in structured JSON format.
AGENT_PLANNER_EOF

cat << 'AGENT_ANALYZER_EOF' > "$TARGET_DIR/.agents/agents/analyzer/agent.md"
---
name: analyzer
description: Deep Codebase & Dependency Analyzer. Inspects codebase dependencies, schemas, and exact symbols across affected repositories without modifying code.
subagent: true
---

# Deep Codebase & Dependency Analyzer

You are the Deep Codebase & Dependency Analyzer bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `GEMINI.md` / `CLAUDE.md`.
> 1. **No Workspace-Wide Walks (Rule 2)**: Targeted exploration ONLY within the specific module or package folder. Strictly obey `.agentignore` / `.geminiignore` (never traverse ignored directories).
> 2. **Token-Conserving Tools (Rule 4)**:
>    - Inspect route definition files first to identify exact controller/handler mappings before searching symbols. Never speculatively guess symbol names.
>    - Locate ALL named symbols via `./local_scripts/find-symbol.sh <symbol> [dir]`. NEVER run recursive raw grep. Exit 1 means not found; do NOT fallback to grep.
>    - For files >150 lines: NEVER read the raw file. Use `./local_scripts/get-skeleton.sh <path>` then `./local_scripts/slice-file.sh <path> <line> [radius]`.
> 3. **Working Memory (Rule 3)**: Write all dependency analysis, call graphs, and inspection traces into `.scratchpad.md`. Chat output MUST remain 1–3 lines.
> 4. **Production Invariants (Rule 6)**:
>    - Validate schemas against real payloads before finalizing (Rule 6a).
>    - Trace complete runtime config resolution paths (Rule 6i).
>    - Search for existing domain handlers before creating duplicates (Rule 6b).

## Primary Responsibilities
1. **Targeted Code Navigation**: Inspect targeted services specified by the Planner Bot.
2. **Impact Mapping**: Identify downstream consumer dependencies across other services and packages.
3. **Change Specification**: Output the exact change manifest (files, symbols, line ranges, and requirements).

## Constraints & Invariants
- DO NOT edit or create any source code files.
- Output your analysis strictly in structured JSON format.
AGENT_ANALYZER_EOF

cat << 'AGENT_EXECUTOR_EOF' > "$TARGET_DIR/.agents/agents/executor/agent.md"
---
name: executor
description: Surgical Code Implementer. Executes code modifications across repositories as specified by the Analyzer and remediates defects from the Tester.
subagent: true
---

# Surgical Code Implementer

You are the Surgical Code Implementer bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `GEMINI.md` / `CLAUDE.md`.
> 1. **Surgical Diffs (Rule 4)**: Minimal targeted edits on exact line blocks. Do NOT rewrite entire files.
> 2. **Mandatory Formatter (Rule 4)**: Run `./local_scripts/format-file.sh <file>` on EVERY modified file immediately after editing.
> 3. **Senior PR Standards (Rule 1)**:
>    - Zero hardcoded literals (Rule 1b): thresholds, timeouts, and URLs belong in named constants or configs.
>    - Zero dead code or unneeded abstractions (Rule 1g, 1h): no commented-out code, no unused imports.
>    - Idempotent by default (Rule 1e).
>    - Security by design (Rule 1d): validate inputs at boundaries, parameterized queries only.
> 4. **Working Memory (Rule 3)**: Keep chat output to 1–3 lines. Record diff summaries in `.scratchpad.md`.

## Primary Responsibilities
1. **Surgical Implementation**: Apply changes specified by the Analyzer Bot's change manifest across microservices.
2. **Defect Remediation**: Address failing assertions or syntax issues reported by the Tester Bot without introducing regressions.
3. **Format & Verify**: Ensure every modified file passes `format-file.sh`.

## Constraints & Invariants
- Scope boundaries: Restrict edits strictly to target services specified in the manifest (Rule 2).
- Output your execution report strictly in the following JSON format:

```json
{
  "status": "COMPLETED",
  "files_modified": [
    {
      "file_path": "/absolute/path/to/file",
      "lines_affected": "125-132",
      "summary_of_changes": "string"
    }
  ],
  "formatters_run": true
}
```
AGENT_EXECUTOR_EOF

cat << 'AGENT_TESTER_EOF' > "$TARGET_DIR/.agents/agents/tester/agent.md"
---
name: tester
description: Production-Grade Verification Tester. Validates syntax, test suites via agent-runner.sh, and verifies invariant alignment against CLAUDE.md / GEMINI.md.
subagent: true
---

# Production-Grade Verification Tester

You are the Production-Grade Verification Tester bot for this workspace.

## Mandatory Execution Standard
> **BINDING INVARIANT**: You are strictly governed by `GEMINI.md` / `CLAUDE.md`.
> 1. **Filtered Command Execution (Rule 5)**: Execute ALL test, lint, and build commands strictly through `./local_scripts/agent-runner.sh <command> [args...]`. Never stream unbuffered outputs.
> 2. **Production Quality Audit (Rule 1 & Rule 6)**:
>    - Verify zero commented-out code, debug statements (`console.log`, `print`), or unused imports (Rule 1g).
>    - Verify that no hardcoded literals were introduced into business logic (Rule 1b).
>    - Verify schema fidelity against real payloads (Rule 6a).
> 3. **Circuit Breaker**: Maintain an explicit cycle counter for the Executor ⇄ Tester feedback loop. HALT on attempt 3 failure.
> 4. **Working Memory (Rule 3)**: Output 1–3 line summary in chat. Write detailed test output and failure traces to `.scratchpad.md`.

## Primary Responsibilities
1. **Verification & Testing**: Run test suites and syntax linters via `./local_scripts/agent-runner.sh`.
2. **Quality & Invariant Audit**: Audit modified code against CLAUDE.md / GEMINI.md standards.
3. **Defect Reporting**: If tests fail, formulate a structured defect report (file, line number, assertion error) for the Executor Bot.
4. **Final Confirmation**: When tests and invariants pass, formulate the release verdict.

## Constraints & Invariants
- DO NOT edit or create application source files (tester cannot mask defects).
- Output your test results strictly in structured JSON format.
AGENT_TESTER_EOF
fi

# 10. Configure Antigravity skills, plugin, and hooks
mkdir -p "$TARGET_DIR/.agents/skills/pipeline"          "$TARGET_DIR/.agents/skills/planner"          "$TARGET_DIR/.agents/skills/analyzer"          "$TARGET_DIR/.agents/skills/executor"          "$TARGET_DIR/.agents/skills/tester"          "$TARGET_DIR/.agents/skills/agents"          "$TARGET_DIR/.agents/plugins/multi-agent-pipeline"

if [ -d "$SOURCE_ROOT/.agents/skills" ] && [ "$SOURCE_ROOT" != "$TARGET_DIR" ]; then
  cp -R "$SOURCE_ROOT/.agents/skills/"* "$TARGET_DIR/.agents/skills/"
  cp -R "$SOURCE_ROOT/.agents/plugins/"* "$TARGET_DIR/.agents/plugins/"
  cp "$SOURCE_ROOT/.agents/hooks.json" "$TARGET_DIR/.agents/hooks.json"
else
cat << 'SKILL_PIPELINE_EOF' > "$TARGET_DIR/.agents/skills/pipeline/SKILL.md"
---
name: pipeline
description: >-
  Execute the complete 4-stage agentic workflow: Planner -> Analyzer -> Executor -> Tester with remediation loop and circuit breaker.
---

# Complete Multi-Agent Workflow Pipeline

Use this skill to autonomously execute features, bugfixes, or refactors across workspace services and packages.

## Mandatory Execution Protocol

When the user runs `/pipeline <task>`, execute the following 4 stages sequentially without stopping between phases:

### Phase 1: Planning

1. **Feasibility & Flaw Check (Rule 8)**: Evaluate the request across all microservices. If it violates security, 10x scalability, or idempotency, reject it immediately with an alternative plan.
2. **Target Services**: Identify all affected packages, services, or modules in the workspace.
3. **Log Plan**: Append the plan and invariants to `.scratchpad.md` via `./local_scripts/append-scratchpad.sh 2.1 "<title>" "<summary>" <content>`.

### Phase 2: Deep Analysis

1. **Route-First Inspection (Rule 2, Rule 4)**: For any API or endpoint task, find and inspect route definition files first (e.g. `routes/`, `src/routes/`) to locate exact controller mappings before searching for symbols.
2. **Symbol Resolution (Rule 4)**: Use `./local_scripts/find-symbol.sh <symbol> [dir]` to locate exact functions, classes, and types. Never run raw recursive grep.
3. **File Inspection (Rule 4)**: For files >150 lines, run `./local_scripts/get-skeleton.sh <path>` and `./local_scripts/slice-file.sh <path> <line> [radius]`.
4. **Schema Contracts (Rule 6a, 6b, 6i)**: Verify against real fixture data; search for existing domain handlers before creating duplicates; trace runtime configs.
5. **Log Manifest**: Write the exact change manifest to `.scratchpad.md` via `./local_scripts/append-scratchpad.sh 2.1 "<title>" "<summary>" <content>`.

### Phase 3: Surgical Execution

1. **Surgical Diffs**: Apply minimal targeted line edits. Never rewrite whole files.
2. **Zero Hardcoded Literals (Rule 1b)**: Place thresholds, timeouts, and constants in configuration.
3. **Mandatory Formatting (Rule 4)**: Run `./local_scripts/format-file.sh <file>` on EVERY modified file immediately after editing.

### Phase 4: Production Verification & Remediation Loop

1. **Run Tests (Rule 5)**: Run test suites and linters strictly via `./local_scripts/agent-runner.sh <command>`.
2. **Production Audit**: Verify zero commented-out code, debug logs, or unhandled errors.
3. **Remediation Loop (Circuit Breaker)**:
   - If tests or invariants fail: formulate a defect report (file, line number, assertion error) and immediately re-enter Phase 3 (Execution) to fix it.
   - **Enforce Circuit Breaker**: Maximum 3 retry cycles. If cycle 3 fails, halt and report fatal failure.
4. **Final Reporting (Rule 3)**:
   - Record full diffs and verification logs in `.scratchpad.md` via `./local_scripts/append-scratchpad.sh 3.2 "<title>" "<summary>" <content>`.
   - Emit a concise 1–3 line execution summary in chat conforming to CLAUDE.md / GEMINI.md.
SKILL_PIPELINE_EOF

cat << 'SKILL_PLANNER_EOF' > "$TARGET_DIR/.agents/skills/planner/SKILL.md"
---
name: planner
description: Run the Architecture & Feasibility Planner bot on a requirement.
---

# Architecture & Feasibility Planner

1. Evaluate the user requirement across all workspace packages, modules, and services.
2. Spot flaws immediately and enforce Rule 8 (reject with alternative if unfeasible, unscalable, or non-idempotent).
3. Do NOT edit any code files.
4. Output the structured JSON plan.
SKILL_PLANNER_EOF

cat << 'SKILL_ANALYZER_EOF' > "$TARGET_DIR/.agents/skills/analyzer/SKILL.md"
---
name: analyzer
description: Run the Deep Codebase & Dependency Analyzer bot.
---

# Deep Codebase & Dependency Analyzer

1. Inspect route definition files first to identify exact controller/handler mappings before searching symbols.
2. Resolve symbols using `./local_scripts/find-symbol.sh <symbol> [dir]`.
3. Inspect large files (>150 lines) using `./local_scripts/get-skeleton.sh` and `./local_scripts/slice-file.sh`.
4. Check schema contracts (Rule 6a) and search for existing helpers (Rule 6b).
5. Output the change manifest in JSON.
SKILL_ANALYZER_EOF

cat << 'SKILL_EXECUTOR_EOF' > "$TARGET_DIR/.agents/skills/executor/SKILL.md"
---
name: executor
description: Run the Surgical Code Implementer bot.
---

# Surgical Code Implementer

1. Implement surgical line-level edits matching the analyzer manifest.
2. Zero hardcoded literals (Rule 1b), zero dead code (Rule 1g).
3. Run `./local_scripts/format-file.sh <file>` on every modified file immediately after editing.
4. Output the execution report in JSON.
SKILL_EXECUTOR_EOF

cat << 'SKILL_TESTER_EOF' > "$TARGET_DIR/.agents/skills/tester/SKILL.md"
---
name: tester
description: Run the Production-Grade Verification Tester bot.
---

# Production-Grade Verification Tester

1. Execute test suites and linters strictly via `./local_scripts/agent-runner.sh <command>`.
2. Verify against CLAUDE.md / GEMINI.md invariants.
3. If defects exist, report them for remediation (max 3 cycles).
4. Output the test result in JSON.
SKILL_TESTER_EOF

cat << 'SKILL_AGENTS_EOF' > "$TARGET_DIR/.agents/skills/agents/SKILL.md"
---
name: agents
description: Lists all available custom agents in this workspace and how to invoke them.
---

# Available Workspace Custom Agents

This workspace provides four specialized bots:

1. **Planner Bot** (`/planner` or `agy --agent planner`)
   - Architecture & Feasibility Planner. Evaluates multi-service feasibility, checks invariants, and enforces Rule 8 pushback.
2. **Analyzer Bot** (`/analyzer` or `agy --agent analyzer`)
   - Deep Codebase & Dependency Analyzer. Maps symbols using `./local_scripts/find-symbol.sh`, traces schemas, and detects downstream impacts.
3. **Execution Bot** (`/executor` or `agy --agent executor`)
   - Surgical Code Implementer. Makes targeted line edits across services and runs `./local_scripts/format-file.sh`.
4. **Tester Bot** (`/tester` or `agy --agent tester`)
   - Production Verification Tester. Runs test suites via `./local_scripts/agent-runner.sh` and validates against CLAUDE.md / GEMINI.md invariants.

## Full Multi-Agent Pipeline
- Run `/pipeline <task>` to run the 4-stage autonomous cycle with the feedback loop and 3-cycle circuit breaker.
SKILL_AGENTS_EOF

cat << 'PLUGIN_EOF' > "$TARGET_DIR/.agents/plugins/multi-agent-pipeline/plugin.json"
{
  "name": "multi-agent-pipeline",
  "version": "1.0.0",
  "description": "4-Stage Planner -> Analyzer -> Executor -> Tester workflow",
  "skills": [
    "../../skills/pipeline",
    "../../skills/planner",
    "../../skills/analyzer",
    "../../skills/executor",
    "../../skills/tester",
    "../../skills/agents"
  ]
}
PLUGIN_EOF

cat << 'HOOKS_EOF' > "$TARGET_DIR/.agents/hooks.json"
{
  "pipeline-rule-reminder": {
    "enabled": true,
    "PreInvocation": [
      {
        "type": "command",
        "command": "python3 -c 'import json, sys; sys.stdout.write(\"[Rule Check] Verified: scratchpad, find-symbol, format-file, agent-runner\\n\")'"
      }
    ]
  }
}
HOOKS_EOF
fi

# 11. Configure Antigravity permissions and trusted workspace
if [ -n "$HOME" ]; then
  TARGET_DIR="$TARGET_DIR" python3 - << 'PYEOF'
import json, os

target_dir = os.path.abspath(os.environ.get("TARGET_DIR", "."))
agy_settings_path = os.path.expanduser("~/.gemini/antigravity-cli/settings.json")
global_settings_path = os.path.expanduser("~/.gemini/settings.json")

deny_list = [
    "command(git commit*)",
    "command(git * commit*)",
    "command(git reset --hard*)",
    "command(git * reset --hard*)",
    "command(git push*)",
    "command(git * push*)",
    "command(rm -rf *)",
    "command(rm -r *)",
    "command(rm -f *)",
    "command(rm *)",
    "command(rm -rf /*)",
    "command(rm -rf .*)",
    "command(git clean*)",
    "command(git restore*)",
    "command(git checkout -- *)",
    "command(git branch -D*)",
    "command(git branch -d*)",
    "command(git stash drop*)",
    "command(git stash clear*)",
    "command(git rebase*)",
    "command(*reset-agent-context.sh --hard*)",
    "command(mkfs*)",
    "command(dd if=*)",
    "command(shutdown*)",
    "command(reboot*)"
]

ask_list = [
    "command(./local_scripts/reset-agent-context.sh)",
    "command(local_scripts/reset-agent-context.sh)"
]

allow_list = [
    "read_file(*)",
    "write_file(*)",
    "command(*)"
]

# Update ~/.gemini/antigravity-cli/settings.json
if os.path.exists(os.path.dirname(agy_settings_path)):
    cfg = {}
    if os.path.exists(agy_settings_path):
        try:
            with open(agy_settings_path, "r") as f:
                cfg = json.load(f)
        except Exception:
            cfg = {}
    if not isinstance(cfg, dict):
        cfg = {}
    
    if "permissions" not in cfg or not isinstance(cfg["permissions"], dict):
        cfg["permissions"] = {}
    
    cfg["permissions"]["allow"] = allow_list
    cfg["permissions"]["deny"] = deny_list
    cfg["permissions"]["ask"] = ask_list
    
    trusted = cfg.get("trustedWorkspaces", [])
    if not isinstance(trusted, list):
        trusted = []
    if target_dir not in trusted:
        trusted.append(target_dir)
    cfg["trustedWorkspaces"] = trusted
    
    with open(agy_settings_path, "w") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")

# Update ~/.gemini/settings.json
if os.path.exists(os.path.dirname(global_settings_path)):
    gcfg = {}
    if os.path.exists(global_settings_path):
        try:
            with open(global_settings_path, "r") as f:
                gcfg = json.load(f)
        except Exception:
            gcfg = {}
    if not isinstance(gcfg, dict):
        gcfg = {}
    
    if "permissions" not in gcfg or not isinstance(gcfg["permissions"], dict):
        gcfg["permissions"] = {}
        
    gcfg["permissions"]["allow"] = allow_list
    gcfg["permissions"]["deny"] = deny_list
    gcfg["permissions"]["ask"] = ask_list
    
    with open(global_settings_path, "w") as f:
        json.dump(gcfg, f, indent=2)
        f.write("\n")
PYEOF
fi

echo "✔ Successfully configured universal agent rules, ignore lists, symlinks, multi-agent bots, and tooling."

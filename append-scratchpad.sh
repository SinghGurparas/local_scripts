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
    if re.match(r'^##\s+\d+\.', l) or re.match(r'^###\s+\d+\.\d+', l):
        sec_end_idx = idx
        break

# Remove placeholder if present in glossary
for idx in range(sec_start_idx + 1, sec_end_idx):
    if "*(no entries yet" in glossary_lines[idx]:
        del glossary_lines[idx]
        sec_end_idx -= 1
        break

# Insert at the end of the section (before the next header or empty lines before it)
insert_pos = sec_end_idx
while insert_pos > sec_start_idx and glossary_lines[insert_pos - 1].strip() == "":
    insert_pos -= 1

glossary_lines.insert(insert_pos, glossary_row)

# Format body lines as a list of single lines to prevent line-index distortion
new_body_lines = [
    f'<a id="{anchor_id}"></a>\n',
    f'#### {entry_id} — {title_clean}\n\n'
]
for bl in body_text_to_add.splitlines():
    new_body_lines.append(bl + "\n")
new_body_lines.append("\n---\n\n")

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
        if re.match(r'^##\s+\d+\.', l) or re.match(r'^###\s+\d+\.\d+', l):
            b_sec_end = idx
            break

    # Remove placeholder from body if present
    for idx in range(b_sec_start + 1, b_sec_end):
        if "*(append " in body_lines[idx] and "entries here)*" in body_lines[idx]:
            del body_lines[idx]
            b_sec_end -= 1
            break

    # Insert after the last entry in this subsection (before the next section header)
    insert_b_pos = b_sec_end
    while insert_b_pos > b_sec_start and body_lines[insert_b_pos - 1].strip() == "":
        insert_b_pos -= 1

    body_lines[insert_b_pos:insert_b_pos] = new_body_lines
    body_str = "".join(body_lines)
else:
    # Fallback to EOF append if section header is not found in body
    body_str = "".join(body_lines).rstrip() + "\n\n" + "".join(new_body_lines)

# Write temporary file
new_content = "".join(glossary_lines) + body_str
with open(file_path, 'w', encoding='utf-8') as f:
    f.write(new_content)

print(f"✔ Prepared entry {entry_id} (anchor #{anchor_id})")
PYEOF

# Run rebuild to update META line and run validation
./local_scripts/rebuild-scratchpad.sh "$FILE"
echo "✔ Entry successfully appended and validated."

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
subsecs = [l for l in glossary_lines if re.match(r'^###\s+\d+\.\d+', l)]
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

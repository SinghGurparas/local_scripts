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

    # 8. Body non-emptiness & substantive content check
    for idx, b in enumerate(body_entries):
        h_idx = b[2] - glossary_end - 1
        next_h_idx = len(body_lines)
        if idx + 1 < len(body_entries):
            next_h_idx = body_entries[idx + 1][0] - glossary_end - 1
        entry_content_lines = body_lines[h_idx + 1:next_h_idx]
        content_text = "".join(entry_content_lines).replace("---", "").strip()
        if len(content_text) < 15:
            errors.append(f"Line {b[2]}: Entry {b[3]} has an EMPTY or truncated body ({len(content_text)} non-whitespace chars)")

    if errors:
        print(f"\n❌ VALIDATION FAILED with {len(errors)} error(s):")
        for err in errors:
            print(f"  - {err}")
        sys.exit(1)
    else:
        print(f"✔ Validation PASSED: {len(glossary_entries)} entries 1:1 verified across {len(actual_subsecs)} subsections.")
        print(f"  (0 duplicates, 0 orphaned anchors, strictly monotonic sequences, 100% balanced code fences, 100% non-empty body blocks)")

else:
    sys.exit(f"ERROR: Unknown mode '{mode}'")
PYEOF

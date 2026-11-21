#!/bin/bash
# Rule-file lint for ~/agent-setup. The agent's read tool shows ~20000 chars of a file and
# cuts lines over ~2000 bytes, so a too-long line or file hides rule text silently. Fails
# on any *.md line over 1800 bytes and any file over 18000 bytes (headroom for edits),
# printing file:line and size. projects/ is excluded: work-log archives pass the cap
# legitimately and are never read whole (workflow.md ARCHIVE).
# Usage: lint-rules.sh   (also runs from review-gate.sh — every Stop and --mark)
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools.
set -euo pipefail
DIR=$(cd "$(dirname "$0")/.." && pwd)
bad=0
while IFS= read -r f; do
  sz=$(wc -c < "$f" | tr -d ' ')
  if [ "$sz" -gt 18000 ]; then printf '%s: %d bytes (file over 18000)\n' "$f" "$sz"; bad=1; fi
  out=$(LC_ALL=C awk 'length($0) > 1800 { printf "%s:%d: %d bytes (line over 1800)\n", FILENAME, NR, length($0) }' "$f")
  if [ -n "$out" ]; then printf '%s\n' "$out"; bad=1; fi
done < <(find "$DIR" -name '*.md' -not -path '*/.git/*' -not -path '*/projects/*' | sort)
# the SEARCH rule lives in both rule files and must stay identical
s1=$(grep '^SEARCH:' "$DIR/global-rules.md" | head -n 1 || true)
s2=$(grep '^SEARCH:' "$DIR/workflow.md" | head -n 1 || true)
if [ "$s1" != "$s2" ]; then
  printf '%s\n' "SEARCH rule differs between global-rules.md and workflow.md"
  bad=1
fi
if [ "$bad" = 0 ]; then echo "rules ok"; else exit 1; fi

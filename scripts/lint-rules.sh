#!/bin/bash
# Rule-file lint for ~/agent-workflow.
# Checks:
# - rules/AGENTS.md stays under 22000 bytes (headroom under Antigravity's 24000-byte rule cap)
#   and contains the ^SEARCH: rule (agents/*.md point subagents to it).
# - Every tracked/non-scratch *.md file stays under 44000 bytes and 750 lines (headroom under
#   Antigravity's read_file cap of 46080 bytes / 800 lines).
# Usage: lint-rules.sh
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools.
set -euo pipefail
DIR=$(cd "$(dirname "$0")/.." && pwd)
bad=0

rules_file="$DIR/rules/AGENTS.md"
if [ ! -f "$rules_file" ]; then
  printf '%s\n' "missing $rules_file"
  bad=1
else
  rules_sz=$(wc -c < "$rules_file" | tr -d ' ')
  if [ "$rules_sz" -gt 22000 ]; then
    printf '%s: %d bytes (rule file over 22000)\n' "$rules_file" "$rules_sz"
    bad=1
  fi
  grep -q '^SEARCH:' "$rules_file" || { printf '%s\n' "SEARCH rule missing from rules/AGENTS.md"; bad=1; }
fi

while IFS= read -r f; do
  sz=$(wc -c < "$f" | tr -d ' ')
  lines=$(wc -l < "$f" | tr -d ' ')
  if [ "$sz" -gt 44000 ]; then
    printf '%s: %d bytes (file over 44000)\n' "$f" "$sz"
    bad=1
  fi
  if [ "$lines" -gt 750 ]; then
    printf '%s: %d lines (file over 750)\n' "$f" "$lines"
    bad=1
  fi
done < <(find "$DIR" -name '*.md' -not -path '*/.git/*' -not -path '*/projects/*' -not -path '*/.agents/*' | sort)

if [ "$bad" = 0 ]; then echo "rules ok"; else exit 1; fi

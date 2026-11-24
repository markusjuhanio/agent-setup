#!/bin/bash
# Plan check (~/agent-setup/planned-mode.md). Run on the plan file before asking
# "Approve the plan?": every required section must exist as a heading and have content;
# "For the owner" and "Test it yourself" must be the first two sections; a section that
# says only "none" must also give a reason ("none — <reason>"); a plan without
# `Repo: <absolute repo root>` or `Complexity: N/10 — <reason>` fails; a <placeholder>
# inside "Test it yourself"
# fails; more than 25 files under "Files to change" fails unless the
# plan has "Split: owner approved one task (<date>)" or "Split: stays one task — <reason>"
# (planned-mode.md size rule).
# Checks structure only, not whether the content is right:
# the owner still reads the plan.
# Usage: check-plan.sh <plan-file>
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools.
set -euo pipefail

case "${1:-}" in
  -h|--help|"") echo "usage: check-plan.sh <plan-file>"; [ -n "${1:-}" ]; exit $? ;;
esac
PLAN=$1
[ -f "$PLAN" ] || { echo "plan file not found: $PLAN"; exit 1; }

# heading prefixes, lowercase; a heading matches when its text starts with one of them
SECTIONS="for the owner|test it yourself|files to change|docs to update|couplings|success criteria|tests|limits"

awk -v sections="$SECTIONS" '
  function flush() {
    if (cur == "") return
    if (lines[cur] == 0)                       problem[cur] = "is empty"
    else if (lines[cur] == 1 && bare[cur] == 1) problem[cur] = "says \"none\" without a reason"
  }
  function scanph(line,   s) {
    s = line
    while (match(s, /<[A-Za-z][A-Za-z0-9_-]*>/)) { ph[substr(s, RSTART, RLENGTH)] = 1; s = substr(s, RSTART + RLENGTH) }
  }
  # one file per line: only the first file name counts, names in its description do not
  function scanfiles(line,   s, tok) {
    s = line
    while (match(s, /[A-Za-z0-9_.\/-]+\.(ts|js|mjs|cjs|json|md|sh|lua|conf|yml|yaml|toml|txt|service|timer|rules|py)/)) {
      tok = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      if (s !~ /^[A-Za-z0-9]/) { files[tok] = 1; return }
    }
  }
  BEGIN { n = split(sections, want, "|"); cur = "" }
  {
    if (tolower($0) ~ /split:[ \t]*owner approved one task/) approved = 1
    if (tolower($0) ~ /split:[ \t]*stays one task/) whole = 1
    if (tolower($0) ~ /^repo:[ \t]*\//) repo = 1
    if (tolower($0) ~ /^complexity:[ \t]*([1-9]|10)\/10[ \t]*—[ \t]*[^ \t]/) complex = 1
    # fence state: opener = a run of ` or ~ (>=3) after leading space; closes only
    # on the same char, at least as long, with nothing but whitespace after it
    if (match($0, /^[ \t]*(`+|~+)/)) {
      run = substr($0, RSTART, RLENGTH); rest = substr($0, RSTART + RLENGTH)
      gsub(/[ \t]/, "", run)
      if (inblock == "") { if (length(run) >= 3) inblock = run }
      else if (rest ~ /^[ \t]*$/ && index(run, substr(inblock, 1, 1)) == 1 && length(run) >= length(inblock)) inblock = ""
    }
  }
  inblock == "" && /^#+[ \t]/ {
    level = match($0, /[^#]/) - 1
    text = tolower($0); sub(/^#+[ \t]+/, "", text)
    hit = ""
    for (i = 1; i <= n; i++) if (index(text, want[i]) == 1) hit = want[i]
    hlevel[++nh] = level; hname[nh] = hit
    if (hit == "" && cur != "" && level > curlevel) {
      lines[cur]++
      if (cur == "test it yourself") scanph($0)
      next
    }   # subheading inside a section counts as content
    flush()
    if (hit != "") { cur = hit; curlevel = level; seen[hit] = 1; lines[hit] = 0; bare[hit] = 0; next }
    cur = ""; next
  }
  cur != "" && /[^ \t]/ {
    lines[cur]++
    t = tolower($0); gsub(/^[ \t>*+-]+|[ \t.`*_]+$/, "", t)
    if (t == "none") bare[cur] = 1
    if (cur == "test it yourself") scanph($0)
    if (cur == "files to change") scanfiles($0)
  }
  END {
    flush(); bad = 0
    for (i = 1; i <= n; i++) {
      s = want[i]
      if (!(s in seen))       { print "missing section: " s; bad = 1 }
      else if (s in problem)  { print "section \"" s "\" " problem[s]; bad = 1 }
    }
    if (seen["for the owner"] && seen["test it yourself"]) {
      for (j = 1; j <= nh; j++) if (hname[j] == "for the owner") { sl = hlevel[j]; break }
      p1 = p2 = ord = 0
      for (j = 1; j <= nh; j++) if (hlevel[j] == sl) {
        ord++
        if (p1 == 0 && hname[j] == "for the owner")    p1 = ord
        if (p2 == 0 && hname[j] == "test it yourself") p2 = ord
      }
      if (p1 != 1 || p2 != 2) { print "first sections must be \"for the owner\" then \"test it yourself\""; bad = 1 }
    }
    if (!repo) { print "missing top line: Repo: <absolute repo root>"; bad = 1 }
    if (!complex) { print "missing top line: Complexity: N/10 — <reason>"; bad = 1 }
    nf = 0; for (f in files) nf++
    if (nf > 25 && !approved && !whole) { print "plan touches " nf " files (> 25): propose a split to the owner first, or mark \"Split: stays one task — <reason>\" (planned-mode.md size rule)"; bad = 1 }
    for (p in ph) { print "placeholder " p " in section \"test it yourself\""; bad = 1 }
    if (bad) { print "plan not ok: fix the plan file and run check-plan.sh again"; exit 1 }
    print "plan ok"
  }
' "$PLAN"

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
# Checks structure first, then simple file and command facts:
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

if ! STRUCT=$(awk -v sections="$SECTIONS" '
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
' "$PLAN"); then
  printf '%s\n' "$STRUCT"
  exit 1
fi

PLAN=$PLAN python3 - <<'PY'
import os, re, subprocess, sys

plan = os.environ["PLAN"]
try:
    lines = open(plan, encoding="utf-8").read().splitlines()
except OSError as e:
    print(f"plan not readable: {e}")
    sys.exit(1)

problems = []
repo = None
for line in lines:
    m = re.match(r"^Repo:\s*(/\S+)\s*$", line)
    if m:
        repo = m.group(1)
        break
if repo is not None and not os.path.isdir(repo):
    problems.append(f"repo path does not exist: {repo}")
root = os.path.realpath(repo) if repo else None

def section(name):
    out = []
    active = False
    level = 0
    for line in lines:
        m = re.match(r"^(#+)\s+(.*)$", line)
        if m:
            lvl = len(m.group(1))
            title = m.group(2).strip().lower()
            if active and lvl <= level:
                break
            if title.startswith(name):
                active = True
                level = lvl
                continue
        if active:
            out.append(line)
    return out

file_line = re.compile(r"^\s*-\s*\[(NEW|MODIFY|DELETE)\]\s+(/\S.*?)\s+—\s*(.+?)\s*$")
for line in section("files to change"):
    if not re.match(r"^\s*-\s*\[", line):
        continue
    m = file_line.match(line)
    if not m:
        problems.append(f"files to change line is not '- [TAG] /absolute/path — change': {line.strip()}")
        continue
    tag, path = m.group(1), m.group(2)
    full = os.path.realpath(path)
    if root and os.path.commonpath([root, full]) != root:
        problems.append(f"{tag} path is outside Repo: {path}")
    if tag in ("MODIFY", "DELETE") and not os.path.exists(path):
        problems.append(f"{tag} path does not exist: {path}")
    if tag == "NEW":
        parent = os.path.dirname(path)
        if parent and not os.path.isdir(parent) and "(create parent)" not in line.lower():
            problems.append(f"NEW parent directory does not exist (mark '(create parent)' if intentional): {path}")

in_fence = False
fence_ch = ""
fence_len = 0
cmdno = 0
for raw in section("test it yourself"):
    m = re.match(r"^\s*(`{3,}|~{3,})", raw)
    if m:
        fence = m.group(1)
        if not in_fence:
            in_fence = True
            fence_ch = fence[0]
            fence_len = len(fence)
            continue
        if fence[0] == fence_ch and len(fence) >= fence_len and not raw[m.end():].strip():
            in_fence = False
            continue
    if not in_fence:
        continue
    cmd = raw.strip()
    if not cmd:
        continue
    cmdno += 1
    p = subprocess.run(["bash", "-n", "/dev/stdin"], input=cmd, text=True,
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if p.returncode != 0:
        err = (p.stderr or p.stdout).strip().splitlines()
        detail = err[-1] if err else f"exit {p.returncode}"
        problems.append(f"test command {cmdno} has broken shell syntax: {cmd} ({detail})")

if problems:
    for p in problems:
        print(p)
    print("plan not ok: fix the plan file and run check-plan.sh again")
    sys.exit(1)
PY

printf '%s\n' "$STRUCT"

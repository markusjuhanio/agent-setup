#!/bin/bash
# Plan check (~/agent-setup/planned-mode.md). Run on the plan file before asking
# for approval: every required section must exist as a heading and have content;
# "Proposed Changes" must come before "Verification Plan" in the owner part;
# a section that says only "none" must also give a reason ("none — <reason>");
# a plan without `Repo: <absolute repo root>` or `Complexity: N/10 — <reason>`
# fails; a <placeholder> inside "Verification Plan" or "Automated Tests" fails; a Medium plan
# (`Mode: Medium`) uses the shorter section list and fails past 10 files;
# more than 25 files under "Files to Modify" fails a full plan unless the plan
# has "Split: owner approved one task (<date>)" or "Split: stays one task —
# <reason>" (planned-mode.md size rule).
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
MEDIUM=0
if awk 'NR <= 40 && tolower($0) ~ /^mode:[ \t]*medium[ \t]*$/ { found=1 } END { exit !found }' "$PLAN"; then
  MEDIUM=1
  SECTIONS="description|proposed changes|verification plan|implementation steps|files to modify|risks and limits"
else
  SECTIONS="description|proposed changes|verification plan|implementation steps|files to modify|docs to update|couplings|success criteria|limits"
fi

if ! STRUCT=$(awk -v sections="$SECTIONS" -v medium="$MEDIUM" '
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
    if (match(s, /file:\/\/\/[^) \t]+/)) {
      tok = substr(s, RSTART, RLENGTH)
      sub(/^file:\/\//, "", tok)
      addfile(tok)
      return
    }
    while (match(s, /[A-Za-z0-9_.\/-]+\.(ts|js|mjs|cjs|json|md|sh|lua|conf|yml|yaml|toml|txt|service|timer|rules|py)/)) {
      tok = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      if (s !~ /^[A-Za-z0-9]/) { addfile(tok); return }
    }
  }
  # test files count toward no file limit (workflow.md MODES definition)
  function istest(tok,   n, base) {
    if (tok ~ /(^|\/)(test|tests|__tests__|spec|e2e)\//) return 1
    n = split(tok, parts, "/"); base = parts[n]
    return base ~ /\.test\./ || base ~ /\.spec\./ || base ~ /^test_/ || base ~ /_test\./
  }
  function addfile(tok) { if (!istest(tok)) files[tok] = 1 }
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
    hlevel[++nh] = level; hname[nh] = hit; htext[nh] = text
    if (hit == "" && cur != "" && level > curlevel) {
      lines[cur]++
      if (cur == "verification plan") scanph($0)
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
    if (cur == "verification plan") scanph($0)
    if (cur == "files to modify") scanfiles($0)
  }
  END {
    flush(); bad = 0
    for (i = 1; i <= n; i++) {
      s = want[i]
      if (!(s in seen))       { print "missing section: " s; bad = 1 }
      else if (s in problem)  { print "section \"" s "\" " problem[s]; bad = 1 }
    }
    if (seen["proposed changes"] && seen["verification plan"]) {
      for (j = 1; j <= nh; j++) if (hname[j] == "proposed changes") { sl = hlevel[j]; break }
      p1 = p2 = early = 0
      for (j = 1; j <= nh; j++) if (hlevel[j] == sl) {
        if (hname[j] == "proposed changes" && p1 == 0) p1 = j
        if (hname[j] == "verification plan" && p2 == 0) p2 = j
        if (hname[j] != "" && hname[j] != "description" && hname[j] != "proposed changes" && hname[j] != "verification plan" && (p1 == 0 || p2 == 0)) early = 1
      }
      if (p1 == 0 || p2 == 0 || p1 > p2 || early) { print "owner sections must be \"Proposed Changes\" then \"Verification Plan\""; bad = 1 }
      if (seen["description"]) {
        oend = nh + 1; ofirst = 0
        for (j = 1; j <= nh; j++) if (htext[j] ~ /^agent implementation details/) { oend = j; break }
        for (j = 1; j < oend; j++) if (hlevel[j] == sl) { ofirst = j; break }
        if (ofirst == 0 || hname[ofirst] != "description") { print "owner part must start with \"Description\""; bad = 1 }
      }
    }
    if (!repo) { print "missing top line: Repo: <absolute repo root>"; bad = 1 }
    if (!complex) { print "missing top line: Complexity: N/10 — <reason>"; bad = 1 }
    nf = 0; for (f in files) nf++
    if (medium == "1" && nf > 10) { print "medium plan touches " nf " files (> 10): split the task or use a full Planned plan"; bad = 1 }
    else if (medium != "1" && nf > 25 && !approved && !whole) { print "plan touches " nf " files (> 25): propose a split to the owner first, or mark \"Split: stays one task — <reason>\" (planned-mode.md size rule)"; bad = 1 }
    for (p in ph) { print "placeholder " p " in section \"verification plan\""; bad = 1 }
    if (bad) { print "plan not ok: fix the plan file and run check-plan.sh again"; exit 1 }
    print "plan ok"
  }
' "$PLAN"); then
  printf '%s\n' "$STRUCT"
  exit 1
fi

PLAN=$PLAN python3 - <<'PY'
import os, re, subprocess, sys
from urllib.parse import unquote

plan = os.environ["PLAN"]
try:
    lines = open(plan, encoding="utf-8").read().splitlines()
except OSError as e:
    print(f"plan not readable: {e}")
    sys.exit(1)

problems = []
repo = None
mode_medium = any(re.match(r"^Mode:\s*Medium\s*$", line, re.I) for line in lines[:40])
for line in lines:
    m = re.match(r"^Repo:\s*(/\S+)\s*$", line)
    if m:
        repo = m.group(1)
        break
if repo is not None and not os.path.isdir(repo):
    problems.append(f"repo path does not exist: {repo}")
root = os.path.realpath(repo) if repo else None

for line in lines:
    m = re.match(r"^Complexity:\s*(\d+)/10\s*—", line)
    if m and mode_medium and int(m.group(1)) >= 6:
        problems.append("medium plan has Complexity 6-10: use a full Planned plan")
        break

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

if not any(re.match(r"^##\s+Agent Implementation Details\b", line, re.I) for line in lines):
    problems.append('missing section: Agent Implementation Details')

verification = section("verification plan")
agent = section("agent implementation details")
if not any(re.match(r"^###\s+Manual Verification\b", line, re.I) for line in verification):
    problems.append('missing subsection: Manual Verification')
if not any(re.match(r"^###\s+Automated Tests\b", line, re.I) for line in agent):
    problems.append('missing subsection: Automated Tests')
for subsection in ("automated tests", "manual verification"):
    if not any(line.strip() for line in section(subsection)):
        problems.append(f'section "{subsection}" is empty')
for line in section("automated tests"):
    for ph in re.finditer(r"<[A-Za-z][A-Za-z0-9_-]*>", line):
        problems.append(f'placeholder {ph.group(0)} in section "automated tests"')

file_line = re.compile(r"^\s*-\s*\[(NEW|MODIFY|DELETE)\]\s+\[[^\]]+\]\(file://(/[^)\s]+)\)\s+—\s*(.+?)\s*$")
for line in section("files to modify"):
    if not re.match(r"^\s*-\s*\[", line):
        continue
    m = file_line.match(line)
    if not m:
        problems.append(f"files to modify line is not '- [TAG] [basename](file:///absolute/path) — change': {line.strip()}")
        continue
    tag, path = m.group(1), unquote(m.group(2))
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
for raw in section("manual verification"):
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

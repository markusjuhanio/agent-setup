#!/bin/bash
# Review gate for the agent's hooks (~/agent-setup/workflow.md REVIEW). Tool hooks
# record each file the agent's own tools touch, per git repo, as repo-relative paths
# in <gitdir>/info/agent-touched:
# - PostToolUse edit|write|notebook_edit → the tool's file path (on success only)
# - PreToolUse exec → a porcelain path snapshot of the exec's working repo in
#   <gitdir>/info/agent-exec-before; PostToolUse exec → paths whose status line is
#   new against that snapshot are promoted into the touched set (a file already
#   dirty before the exec keeps its status line and stays out — documented limit)
# The Stop hook blocks only while recorded paths are still dirty — changes the
# owner made, changes dirty before the session and repos the agent never touched
# all pass free. `--mark` clears the touched set after a review; a later agent
# edit re-adds the path. Checks the cwd repo (or DEVIN_PROJECT_DIR) and, off-repo
# mode only, ~/agent-setup/projects/<repo name> when it is its own git repo, so
# KI changes stay gated. In-repo mode the durable docs are tracked in the code
# repo, so the single scan covers them.
# lint-rules.sh runs on --mark and on a Stop with unreviewed files, not on tool events or clean stops.
# Work-log files, mistakes.md and (in-repo mode) .agents/ are never gated.
# Usage: review-gate.sh          (hook: reads the hook JSON on stdin)
#        review-gate.sh --mark   (after a review: clear the touched set)
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools. Needs python3.
set -euo pipefail

excluded() {  # $1 = repo top, $2 = repo-relative path → 0 when never gated
  case "$2" in
    docs/work-log.md|*/docs/work-log.md|docs/work-log-archive/*|*/docs/work-log-archive/*|mistakes.md|*/mistakes.md) return 0 ;;
    .agents|.agents/*) [ -f "$1/docs/ki/conventions.md" ] && return 0 ;;
  esac
  return 1
}

record() {  # $1 = file path → append to the touched set of the repo holding it
  local f top gitdir rel d
  f=$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$1" 2>/dev/null) || return 0
  [ -n "$f" ] || return 0
  d=$(dirname "$f")   # an exec may have deleted the dir — resolve from the first existing ancestor
  while [ ! -d "$d" ] && [ "$d" != "/" ]; do d=$(dirname "$d"); done
  top=$(git -C "$d" rev-parse --show-toplevel 2>/dev/null) || return 0
  case "$f" in "$top"/*) ;; *) return 0 ;; esac
  rel=${f#"$top"/}
  excluded "$top" "$rel" && return 0
  gitdir=$(git -C "$top" rev-parse --absolute-git-dir 2>/dev/null) || return 0
  mkdir -p "$gitdir/info"
  { [ ! -f "$gitdir/info/agent-touched" ] || ! grep -Fxq -- "$rel" "$gitdir/info/agent-touched"; } &&
    printf '%s\n' "$rel" >> "$gitdir/info/agent-touched"
  return 0
}

paths_of() {  # stdin porcelain → decoded path set, one per line
  python3 -c '
import sys, ast
def unq(p):
    if len(p) > 1 and p[0] == chr(34) and p[-1] == chr(34):
        try: return ast.literal_eval("b" + p).decode("utf-8", "replace")
        except Exception: return p[1:-1]
    return p
for l in sys.stdin.read().splitlines():
    p = l[3:]
    if ("R" in l[:2] or "C" in l[:2]) and " -> " in p:
        p = p.rsplit(" -> ", 1)[1]
    print(unq(p))
'
}

exec_top() {  # the repo the exec runs in: its workdir's repo, else the hook cwd's
  git -C "${WDIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null ||
    git rev-parse --show-toplevel 2>/dev/null || true
}

pre_exec() {
  local top gitdir
  top=$(exec_top); [ -n "$top" ] || return 0
  gitdir=$(git -C "$top" rev-parse --absolute-git-dir 2>/dev/null) || return 0
  mkdir -p "$gitdir/info"
  git -C "$top" status --porcelain | paths_of > "$gitdir/info/agent-exec-before"
}

post_exec() {
  local top gitdir snap
  top=$(exec_top); [ -n "$top" ] || return 0
  gitdir=$(git -C "$top" rev-parse --absolute-git-dir 2>/dev/null) || return 0
  snap="$gitdir/info/agent-exec-before"
  [ -f "$snap" ] || return 0
  git -C "$top" status --porcelain | paths_of | python3 -c '
import sys
pre = set(open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines())
new = [l for l in sys.stdin.read().splitlines() if l and l not in pre]
sys.stdout.write("".join(l + "\n" for l in new))
' "$snap" | while IFS= read -r rel; do
    record "$top/$rel"
  done
}

resolve() {  # REPO + its gitdir, plus PROJ/PGITDIR when the project folder is its own repo
  REPO="${DEVIN_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
  cd "$REPO" 2>/dev/null || exit 0
  git rev-parse --git-dir >/dev/null 2>&1 || return 1
  REPO=$(git rev-parse --show-toplevel)   # DEVIN_PROJECT_DIR may be a subdirectory
  GITDIR=$(git rev-parse --absolute-git-dir)
  PROJ_GIT=0; PROJ=""; PGITDIR=""
  if [ ! -f "$REPO/docs/ki/conventions.md" ]; then
    PROJ="$HOME/agent-setup/projects/$(basename "$REPO")"
    local ptop pphys
    ptop=$(git -C "$PROJ" rev-parse --show-toplevel 2>/dev/null || true)
    pphys=$(cd "$PROJ" 2>/dev/null && pwd -P || true)
    if [ -n "$ptop" ] && [ "$ptop" = "$pphys" ]; then
      PROJ_GIT=1
      PGITDIR=$(git -C "$PROJ" rev-parse --absolute-git-dir)
    fi
  fi
}

pending() {  # $1 top, $2 gitdir → each recorded path still dirty, one per line
  local t="$2/info/agent-touched" rel
  [ -f "$t" ] || return 0
  while IFS= read -r rel || [ -n "$rel" ]; do
    [ -n "$rel" ] || continue
    excluded "$1" "$rel" && continue
    [ -n "$(git -C "$1" --literal-pathspecs status --porcelain -- "$rel" 2>/dev/null)" ] &&
      printf '%s\n' "$rel"
  done < "$t"
  return 0
}

if [ "${1:-}" = "--mark" ]; then
  "$HOME/agent-setup/scripts/lint-rules.sh" >&2
  resolve || exit 0
  had=0
  for g in "$GITDIR" "$PGITDIR"; do
    [ -n "$g" ] || continue
    [ -f "$g/info/agent-touched" ] && had=1
    rm -f "$g/info/agent-touched" "$g/info/agent-exec-before"
  done
  if [ "$had" = 1 ]; then echo "review recorded"; else echo "no changes to record"; fi
  exit 0
fi
[ $# -eq 0 ] || { echo "usage: $0 [--mark]" >&2; exit 1; }

input=$(cat || true)
EV="" TOOL="" FPATH="" WDIR="" TOK=0 STOPA=0
eval "$(printf '%s' "$input" | python3 -c '
import sys, json, shlex
ev = tool = fpath = wdir = ""; ok = stop = "0"
try:
    d = json.loads(sys.stdin.read() or "{}")
    ev = d.get("hook_event_name") or ""
    tool = d.get("tool_name") or ""
    ti = d.get("tool_input") or {}
    fpath = ti.get("file_path") or ti.get("notebook_path") or ""
    wdir = ti.get("workdir") or ""
    ok = "1" if (d.get("tool_response") or {}).get("success") else "0"
    stop = "1" if d.get("stop_hook_active") else "0"
except Exception:
    pass
for k, v in [("EV", ev), ("TOOL", tool), ("FPATH", fpath), ("WDIR", wdir), ("TOK", ok), ("STOPA", stop)]:
    print(k + "=" + shlex.quote(str(v)))
')"

case "$EV" in
  PreToolUse) [ "$TOOL" = "exec" ] && pre_exec; exit 0 ;;
  PostToolUse)
    case "$TOOL" in
      edit|write|notebook_edit) [ "$TOK" = 1 ] && [ -n "$FPATH" ] && record "$FPATH" ;;
      exec) post_exec ;;
    esac
    exit 0 ;;
  Stop) ;;
  *) exit 0 ;;
esac

# Stop path
[ "$STOPA" = 1 ] && exit 0
resolve || exit 0
PEND=$(pending "$REPO" "$GITDIR")
if [ "$PROJ_GIT" = 1 ]; then
  p2=$(pending "$PROJ" "$PGITDIR")
  [ -n "$p2" ] && PEND="${PEND:+$PEND
}$p2"
fi
[ -n "$PEND" ] || exit 0

"$HOME/agent-setup/scripts/lint-rules.sh" >&2

step=reviewer
while IFS= read -r rel; do
  case "$rel" in docs/*|*.md) ;; *) step=code-reviewer ;; esac
done <<EOF
$PEND
EOF

PEND="$PEND" STEP="$step" python3 -c '
import os, json
pend = [l for l in os.environ["PEND"].splitlines() if l]
n = len(pend)
shown = ", ".join(pend[:3]) + (", …" if n > 3 else "")
reason = (f"{n} file(s) you changed are still unreviewed: {shown}. Run the `" +
          os.environ["STEP"] + "` skill now (~/agent-setup/workflow.md REVIEW; it ends with "
          "~/agent-setup/scripts/review-gate.sh --mark), then end with the HANDOFF, "
          "including the Change review line. If you are only asking the owner a "
          "question mid-task (HALT), say so in one line and stop.")
print(json.dumps({"decision": "block", "reason": reason}))
'

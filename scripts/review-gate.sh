#!/bin/bash
# Review gate for the agent's Stop hook (user-level config or .devin/hooks.v1.json).
# Blocks the agent from finishing its turn while the working tree has changes that the
# review step (~/agent-setup/workflow.md REVIEW: `verify-changes` for code/config, `reviewer`
# for docs and *.md) has not covered. The review step runs `--mark` after a review,
# which stores a fingerprint of the reviewed changes in $SCRATCH/.review-ok
# (git-ignored); the marker is removed again once the trees are clean.
# Checks the code repo (cwd / DEVIN_PROJECT_DIR) and, off-repo mode only, the project
# folder ~/agent-setup/projects/<repo name> too when it is a git repo, so KI changes
# stay gated. In-repo mode (repo has docs/ki/conventions.md) the durable docs are
# tracked in the code repo, so the single scan covers them; .agents/ scratch is
# git-ignored and never gated.
# Work-log files and mistakes.md are left out, so save-progress and mistake reports never trigger a review.
# Usage: review-gate.sh          (Stop hook: reads the hook JSON on stdin)
#        review-gate.sh --mark   (after a review: record the current changes as reviewed)
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools.
set -euo pipefail
"$HOME/agent-setup/scripts/lint-rules.sh" >&2   # rule-file size limits (line >1800 B, file >18000 B); stderr keeps stdout free for the hook JSON
REPO="${DEVIN_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
cd "$REPO"
git rev-parse --git-dir >/dev/null 2>&1 || exit 0   # not a repo: nothing to gate
NAME=$(basename "$REPO")
# two modes (~/agent-setup/workflow.md ROOTS): the repo has docs/ki/conventions.md →
# durable docs are tracked in the repo itself, scratch in .agents/ (git-ignored);
# otherwise everything lives in ~/agent-setup/projects/<repo name>/.
IN_REPO=0
if [ -f "$REPO/docs/ki/conventions.md" ]; then
  IN_REPO=1
  PROJ=$REPO
  SCRATCH=$REPO/.agents
  PROJ_GIT=0    # same repo: the single scan below already covers the durable docs
else
  PROJ="$HOME/agent-setup/projects/$NAME"
  SCRATCH=$PROJ
  PROJ_GIT=0
  if [ -d "$PROJ" ] && git -C "$PROJ" rev-parse --git-dir >/dev/null 2>&1; then PROJ_GIT=1; fi
fi
MARK="${TMPDIR:-/tmp}/devin-review-gate-$NAME"
if [ "$IN_REPO" = 1 ] || [ -d "$PROJ" ]; then MARK="$SCRATCH/.review-ok"; fi
EXCLUDE=(':(exclude)docs/work-log.md' ':(exclude)docs/work-log-archive' ':(exclude)mistakes.md')
# in-repo scratch is never gated — also covers a repo whose .gitignore lacks the .agents lines
[ "$IN_REPO" = 1 ] && EXCLUDE+=(':(exclude).agents')
# a repo without commits diffs against the empty tree
base() { git -C "$1" rev-parse -q --verify HEAD >/dev/null && echo HEAD || echo 4b825dc642cb6eb9a060e54bf8d69288fbee4904; }

hash() { if command -v shasum >/dev/null 2>&1; then shasum | cut -d' ' -f1; else sha1sum | cut -d' ' -f1; fi; }

# fingerprint of one repo's tracked changes and untracked files (names and contents), work-log excluded
fp_repo() {
  local b; b=$(base "$1")
  {
    git -C "$1" diff "$b" --binary -- . "${EXCLUDE[@]}"
    git -C "$1" ls-files -o --exclude-standard -z -- . "${EXCLUDE[@]}" | while IFS= read -r -d '' f; do
      printf '%s\n' "$f"; cat "$1/$f" 2>/dev/null || true
    done
  }
}
fingerprint() { { fp_repo "$REPO"; if [ "$PROJ_GIT" = 1 ]; then fp_repo "$PROJ"; fi; } | hash; }

changed_repo() { [ -n "$(git -C "$1" status --porcelain -- . "${EXCLUDE[@]}")" ]; }
changed() { changed_repo "$REPO" || { if [ "$PROJ_GIT" = 1 ]; then changed_repo "$PROJ"; else return 1; fi; }; }

case "${1:-}" in
  --mark)
    if changed; then mkdir -p "$(dirname "$MARK")"; fingerprint > "$MARK"; echo "review recorded"; else rm -f "$MARK"; echo "no changes to record"; fi
    exit 0 ;;
  "") ;;
  *) echo "usage: $0 [--mark]" >&2; exit 1 ;;
esac

input=$(cat || true)
# the hook already blocked once this turn: let the agent stop (prevents a loop)
if printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then exit 0; fi
# clean tree (e.g. after the commit): drop the old marker, nothing to review
changed || { rm -f "$MARK"; exit 0; }
[ -f "$MARK" ] && [ "$(cat "$MARK")" = "$(fingerprint)" ] && exit 0

# code/config changes need verify-changes; docs and *.md changes need the reviewer step
# (the project folder is all docs or *.md except its .gitignore, which counts as config)
step=reviewer
scan_step() { while IFS= read -r line; do
  p=${line:3}; p=${p##* -> }; p=${p#\"}; p=${p%\"}
  case "$p" in docs/*|*.md) ;; *) step=verify-changes ;; esac
done; }
scan_step < <(git -C "$REPO" status --porcelain -- . "${EXCLUDE[@]}")
if [ "$PROJ_GIT" = 1 ]; then scan_step < <(git -C "$PROJ" status --porcelain -- . "${EXCLUDE[@]}"); fi

printf '{"decision": "block", "reason": "The working tree has changes that have not been reviewed. Run the `%s` skill now (~/agent-setup/workflow.md REVIEW; it ends with ~/agent-setup/scripts/review-gate.sh --mark), then end with the HANDOFF, including the Change review line. If you are only asking the owner a question mid-task (HALT), say so in one line and stop."}\n' "$step"
exit 0

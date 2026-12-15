#!/bin/bash
# Behavioral checks for ~/agent-workflow helper scripts. Uses only temp dirs.
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }

run_cmd() {
  set +e
  OUT=$("$@" 2>&1)
  CODE=$?
  set -e
}

check_hook() {
  local expected=$1
  local cmd=$2
  local payload
  payload=$(python3 -c 'import json, sys; print(json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": sys.argv[1]}}}))' "$cmd")
  local out
  out=$(printf '%s' "$payload" | "$ROOT/scripts/git-safety-hook.sh")
  local got
  got=$(printf '%s' "$out" | python3 -c 'import json, sys; print(json.load(sys.stdin)["decision"])')
  [ "$got" = "$expected" ] || fail "git-safety-hook.sh for '$cmd': expected '$expected', got '$got' ($out)"
}

# lint-rules.sh: passes on the current repo
run_cmd "$ROOT/scripts/lint-rules.sh"
[ "$CODE" -eq 0 ] || fail "lint-rules.sh failed: $OUT"
printf '%s' "$OUT" | grep -q 'rules ok' || fail "lint-rules.sh output missing 'rules ok': $OUT"

# archive-work-log.sh: dry-run and --apply move finished entries while keeping newest and open items
REPO=$W/repo
mkdir -p "$REPO/docs/ki"
git -C "$REPO" init -q
touch "$REPO/docs/ki/conventions.md"
cat > "$REPO/docs/work-log.md" <<'EOF'
## [2026-12-11 12:00] [repo] [main] newest done entry

- [x] done

## [2026-12-10 12:00] [repo] [main] older open entry

- [ ] still open

## [2026-12-09 12:00] [repo] [main] older done entry

- [x] finished
EOF

run_cmd bash -c "cd '$REPO' && '$ROOT/scripts/archive-work-log.sh'"
[ "$CODE" -eq 0 ] || fail "archive-work-log.sh dry run failed: $OUT"
printf '%s' "$OUT" | grep -q 'older done entry' || fail "dry run did not list finished entry: $OUT"

run_cmd bash -c "cd '$REPO' && '$ROOT/scripts/archive-work-log.sh' --apply"
[ "$CODE" -eq 0 ] || fail "archive-work-log.sh --apply failed: $OUT"
[ -f "$REPO/docs/work-log-archive/2026-12.md" ] || fail "archive file was not created"
grep -q 'older done entry' "$REPO/docs/work-log-archive/2026-12.md" || fail "archived entry missing from archive"
grep -q 'newest done entry' "$REPO/docs/work-log.md" || fail "newest entry was wrongly archived"
grep -q 'older open entry' "$REPO/docs/work-log.md" || fail "open entry was wrongly archived"

# git-safety-hook.sh: allow normal commands and quoted text, deny force-push, force_ask on discard/stash
check_hook allow 'git status'
check_hook allow 'git commit -m "block git reset"'
check_hook allow 'grep "git push --force" file'
check_hook deny 'git push --force'
check_hook deny 'git push -f'
check_hook deny 'git push --force-with-lease'
check_hook deny 'git push origin +main:main'
check_hook deny 'git -C /tmp/r push -f'
check_hook force_ask 'git reset --hard'
check_hook force_ask 'git clean -fd'
check_hook force_ask 'git checkout -- file'
check_hook force_ask 'git restore file'
check_hook force_ask 'git stash'
check_hook force_ask 'git status && git reset --hard'
check_hook deny $'# checking status\ngit push --force'
check_hook force_ask $'git status # comment\ngit reset --hard'
check_hook force_ask 'if true; then git reset --hard; fi'

out=$(printf 'garbage' | "$ROOT/scripts/git-safety-hook.sh")
got=$(printf '%s' "$out" | python3 -c 'import json, sys; print(json.load(sys.stdin)["decision"])')
[ "$got" = "allow" ] || fail "git-safety-hook.sh malformed JSON: expected allow, got $got"

# agy plugin validate: strict check when agy CLI is installed
if command -v agy >/dev/null 2>&1; then
  run_cmd agy plugin validate "$ROOT" --strict
  [ "$CODE" -eq 0 ] || fail "agy plugin validate --strict failed: $OUT"
fi

printf 'agent-workflow tests ok\n'

#!/bin/bash
# Behavioral checks for ~/agent-setup helper scripts. Uses only temp dirs.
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

printf 'agent-setup tests ok\n'

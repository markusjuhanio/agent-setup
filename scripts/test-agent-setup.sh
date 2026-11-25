#!/bin/bash
# Behavioral checks for plan validation and the hook scripts. Uses only temp dirs.
# Portable: bash 3.2 and BSD tools (macOS) as well as GNU tools.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
REPO=$W/repo
mkdir -p "$REPO"
printf 'existing\n' > "$REPO/existing.md"

fail() { echo "FAIL: $*" >&2; exit 1; }

run_cmd() {
  set +e
  OUT=$("$@" 2>&1)
  CODE=$?
  set -e
}

run_hook() {  # $1 script, $2 JSON
  set +e
  OUT=$(printf '%s' "$2" | "$1" 2>&1)
  CODE=$?
  set -e
}

make_plan() {  # $1 plan path, $2 file line, $3 owner command
  cat > "$1" <<EOF
# Fixture plan

Repo: $REPO
Complexity: 1/10 — fixture plan for check-plan tests

## For the owner

A fixture plan for testing.

## Test it yourself

1. Check the test command — before commit

\`\`\`bash
$3
\`\`\`

Expected: the command parses.

## Files to change

**fixture**
$2

## Docs to update

none — fixture

## Couplings

none — fixture

## Success criteria

- The fixture validates.

## Tests

Run the fixture check.

## Limits

This fixture tests the validator only.
EOF
}

# check-plan.sh: valid plan
P=$W/valid.md
make_plan "$P" "- [MODIFY] $REPO/existing.md — update the fixture" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "valid plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "valid plan did not print plan ok: $OUT"

# check-plan.sh: missing MODIFY file
P=$W/missing-modify.md
make_plan "$P" "- [MODIFY] $REPO/missing.md — update a missing file" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "missing MODIFY plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'MODIFY path does not exist' || fail "missing MODIFY message missing: $OUT"

# check-plan.sh: missing NEW parent is rejected
P=$W/missing-parent.md
make_plan "$P" "- [NEW] $REPO/newdir/file.sh — add a script" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "missing NEW parent unexpectedly passed"
printf '%s' "$OUT" | grep -q 'NEW parent directory does not exist' || fail "missing NEW parent message missing: $OUT"

# check-plan.sh: explicit (create parent) allows an intentional new directory
P=$W/create-parent.md
make_plan "$P" "- [NEW] $REPO/newdir/file.sh — add a script (create parent)" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "create-parent plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "create-parent plan did not print plan ok: $OUT"

# check-plan.sh: broken owner-test shell syntax is rejected
P=$W/bad-command.md
make_plan "$P" "- [MODIFY] $REPO/existing.md — update the fixture" "if ["
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "bad-command plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'broken shell syntax' || fail "bad-command message missing: $OUT"

# delegate-tag-gate.sh: a 4-item list with an untagged item blocks
TAG_INPUT='{"hook_event_name":"PreToolUse","tool_input":{"todos":[{"content":"self: one"},{"content":"self: two"},{"content":"self: three"},{"content":"untagged"}]}}'
run_hook "$ROOT/scripts/delegate-tag-gate.sh" "$TAG_INPUT"
[ "$CODE" -eq 2 ] || fail "delegate-tag-gate did not block untagged list: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'tag every todo item' || fail "delegate-tag-gate block reason missing: $OUT"

# delegate-tag-gate.sh: a 4-item list with no delegate item gets the worth-a-spawn reminder
TAG_INPUT='{"hook_event_name":"PostToolUse","tool_input":{"todos":[{"content":"self: one"},{"content":"self: two"},{"content":"self: three"},{"content":"self: four"}]}}'
run_hook "$ROOT/scripts/delegate-tag-gate.sh" "$TAG_INPUT"
[ "$CODE" -eq 0 ] || fail "delegate-tag-gate reminder failed: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'worth a spawn' || fail "delegate-tag-gate reminder did not say worth a spawn: $OUT"

# delegate-spawn-gate.sh: a pending delegate item blocks Stop without a matching spawn
TMPDIR=$W/tmp
mkdir -p "$TMPDIR"
export TMPDIR
SID=test-delegate-spawn
SPAWN_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"in_progress"},{"content":"self: other","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SPAWN_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-spawn todo setup failed: $OUT"
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" '{"session_id":"'$SID'","hook_event_name":"Stop"}'
[ "$CODE" -eq 2 ] || fail "delegate-spawn-gate did not block missing spawn: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'no free subagent spawn' || fail "delegate-spawn block reason missing: $OUT"

# delegate-spawn-gate.sh: a matching recorded spawn lets Stop pass
SPAWN_CALL='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"test chunk","profile":"worker"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SPAWN_CALL"
[ "$CODE" -eq 0 ] || fail "delegate-spawn record failed: $OUT"
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" '{"session_id":"'$SID'","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "delegate-spawn-gate did not pass matching spawn: code $CODE output $OUT"

# review-gate.sh: an agent edit blocks Stop until --mark clears it
REVIEW_REPO=$W/review-repo
mkdir -p "$REVIEW_REPO"
git -C "$REVIEW_REPO" init -q
printf 'before\n' > "$REVIEW_REPO/a.txt"
REVIEW_EDIT='{"hook_event_name":"PostToolUse","tool_name":"edit","tool_input":{"file_path":"'$REVIEW_REPO'/a.txt"},"tool_response":{"success":true}}'
export DEVIN_PROJECT_DIR="$REVIEW_REPO"
run_hook "$ROOT/scripts/review-gate.sh" "$REVIEW_EDIT"
[ "$CODE" -eq 0 ] || fail "review-gate edit record failed: $OUT"
run_hook "$ROOT/scripts/review-gate.sh" '{"hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "review-gate Stop failed: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q '"decision": "block"' || fail "review-gate did not emit a block: $OUT"
printf '%s' "$OUT" | grep -q 'unreviewed' || fail "review-gate block reason missing: $OUT"
run_cmd "$ROOT/scripts/review-gate.sh" --mark
[ "$CODE" -eq 0 ] || fail "review-gate --mark failed: $OUT"
printf '%s' "$OUT" | grep -q 'review recorded' || fail "review-gate --mark output missing: $OUT"
run_hook "$ROOT/scripts/review-gate.sh" '{"hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "review-gate did not pass after --mark: code $CODE output $OUT"
unset DEVIN_PROJECT_DIR

# continue-gate.sh: successful todo_write marks the session, then Stop blocks once
CG_SID=test-continue-gate
CG_TODO='{"session_id":"'$CG_SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"self: one","status":"in_progress"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO"
[ "$CODE" -eq 0 ] || fail "continue-gate todo setup failed: $OUT"
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID'","hook_event_name":"Stop"}'
[ "$CODE" -eq 2 ] || fail "continue-gate did not block first stop: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q '"decision": "block"' || fail "continue-gate did not emit a block: $OUT"

# continue-gate.sh: the blocked stop's retry (stop_hook_active) passes
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID'","hook_event_name":"Stop","stop_hook_active":true}'
[ "$CODE" -eq 0 ] || fail "continue-gate did not pass stop_hook_active: code $CODE output $OUT"

# continue-gate.sh: a fresh session without todo_write passes Stop
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"test-continue-fresh","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "continue-gate did not pass fresh session: code $CODE output $OUT"

# continue-gate.sh: a failed todo_write does not mark the session
CG_SID2=test-continue-gate-fail
CG_TODO_FAIL='{"session_id":"'$CG_SID2'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"self: one","status":"pending"}]},"tool_response":{"success":false}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO_FAIL"
[ "$CODE" -eq 0 ] || fail "continue-gate failed todo setup failed: $OUT"
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID2'","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "continue-gate did not pass after failed todo_write: code $CODE output $OUT"

# continue-gate.sh: the Stop block names open todo items
CG_SID3=test-continue-gate-open
CG_TODO_OPEN='{"session_id":"'$CG_SID3'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"self: alpha task","status":"in_progress"},{"content":"self: done task","status":"completed"},{"content":"delegate: beta survey","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO_OPEN"
[ "$CODE" -eq 0 ] || fail "continue-gate open-items todo setup failed: $OUT"
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID3'","hook_event_name":"Stop"}'
[ "$CODE" -eq 2 ] || fail "continue-gate did not block stop with open items: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'self: alpha task' || fail "continue-gate block reason missing open item: $OUT"
printf '%s' "$OUT" | grep -q 'delegate: beta survey' || fail "continue-gate block reason missing second open item: $OUT"
printf '%s' "$OUT" | grep -q 'done task' && fail "continue-gate block reason named a completed item: $OUT" || true

# continue-gate.sh: a later todo_write replaces the open list; all completed -> generic reason
CG_TODO_DONE='{"session_id":"'$CG_SID3'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"self: alpha task","status":"completed"},{"content":"delegate: beta survey","status":"completed"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO_DONE"
[ "$CODE" -eq 0 ] || fail "continue-gate done-items todo setup failed: $OUT"
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID3'","hook_event_name":"Stop"}'
[ "$CODE" -eq 2 ] || fail "continue-gate did not block stop after all-completed list: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'alpha task' && fail "continue-gate named an item after all completed: $OUT" || true
printf '%s' "$OUT" | grep -q 'has a task list' || fail "continue-gate lost the generic reason: $OUT"

# continue-gate.sh: a failed todo_write leaves the stored open list untouched
CG_SID4=test-continue-gate-fail-keeps
CG_TODO_EPS='{"session_id":"'$CG_SID4'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"self: epsilon task","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO_EPS"
[ "$CODE" -eq 0 ] || fail "continue-gate epsilon todo setup failed: $OUT"
CG_TODO_FAIL2='{"session_id":"'$CG_SID4'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"self: zeta task","status":"pending"}]},"tool_response":{"success":false}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO_FAIL2"
[ "$CODE" -eq 0 ] || fail "continue-gate failed todo setup failed: $OUT"
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID4'","hook_event_name":"Stop"}'
[ "$CODE" -eq 2 ] || fail "continue-gate did not block stop after failed todo_write: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'epsilon task' || fail "continue-gate lost open items after failed todo_write: $OUT"
printf '%s' "$OUT" | grep -q 'zeta task' && fail "continue-gate kept items from a failed todo_write: $OUT" || true

# continue-gate.sh: a null tool_input still marks the session (state write must not throw)
CG_SID5=test-continue-gate-null-input
CG_TODO_NULL='{"session_id":"'$CG_SID5'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":null,"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/continue-gate.sh" "$CG_TODO_NULL"
[ "$CODE" -eq 0 ] || fail "continue-gate null-input todo setup failed: $OUT"
run_hook "$ROOT/scripts/continue-gate.sh" '{"session_id":"'$CG_SID5'","hook_event_name":"Stop"}'
[ "$CODE" -eq 2 ] || fail "continue-gate did not block stop after null tool_input: code $CODE output $OUT"

printf 'agent-setup tests ok\n'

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

## Description

- Fixture description for check-plan tests.

## Proposed Changes

- Update the fixture rules in a safer format.

## Verification Plan

### Manual Verification

1. Check the test command — before commit

\`\`\`bash
$3
\`\`\`

Expected: the command parses.

---

## Agent Implementation Details

### Implementation Steps

1. Update the fixture.

### Automated Tests

- Run the existing fixture check.

### Files to Modify

**fixture**
$2

### Docs to Update

none — fixture

### Couplings

none — fixture

### Success Criteria

- The fixture validates.

### Limits

This fixture tests the validator only.
EOF
}

make_medium_plan() {  # $1 plan path, $2 file line, $3 owner command, $4 complexity
  cat > "$1" <<EOF
# Fixture medium plan

Repo: $REPO
Mode: Medium
Complexity: $4/10 — fixture plan for medium check-plan tests

## Description

- Fixture description for check-plan tests.

## Proposed Changes

- Update the fixture rules in a safer format.

## Verification Plan

### Manual Verification

1. Check the test command — before commit

\`\`\`bash
$3
\`\`\`

Expected: the command parses.

---

## Agent Implementation Details

### Implementation Steps

1. Update the fixture.

### Automated Tests

- Run the existing fixture check.

### Files to Modify

**fixture**
$2

### Risks and Limits

- Fixture risk only; rollback is to edit the file again.
EOF
}

# check-plan.sh: valid full plan
P=$W/valid.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "valid plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "valid plan did not print plan ok: $OUT"

# check-plan.sh: optional User Review Required may lead the owner part
P=$W/review-required.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok"
awk '/^## Proposed Changes$/ && !done { print "## User Review Required"; print ""; print "- Fixture decision."; print ""; done=1 } { print }' "$P" > "$W/review-required.tmp"
mv "$W/review-required.tmp" "$P"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "review-required plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "review-required plan did not print plan ok: $OUT"

# check-plan.sh: missing Description section is rejected
P=$W/missing-description.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok"
awk '/^## Description$/{f=1;next} f&&/^## /{f=0} !f{print}' "$P" > "$W/missing-description.tmp"
mv "$W/missing-description.tmp" "$P"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "missing-description plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'missing section: description' || fail "missing-description message missing: $OUT"

# check-plan.sh: Description may lead the owner part before Proposed Changes
P=$W/description-first.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "description-first plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "description-first plan did not print plan ok: $OUT"

# check-plan.sh: a Description that does not lead the owner part is rejected
P=$W/late-description.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok"
awk '/^## Description$/{f=1;next} f&&/^## /{f=0} !f{print}' "$P" > "$W/late-description.tmp"
printf '\n## Description\n\n- Late description.\n' >> "$W/late-description.tmp"
mv "$W/late-description.tmp" "$P"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "late-description plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'must start with "Description"' || fail "late-description message missing: $OUT"

# check-plan.sh: missing MODIFY file
P=$W/missing-modify.md
make_plan "$P" "- [MODIFY] [missing.md](file://$REPO/missing.md) — update a missing file" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "missing MODIFY plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'MODIFY path does not exist' || fail "missing MODIFY message missing: $OUT"

# check-plan.sh: missing NEW parent is rejected
P=$W/missing-parent.md
make_plan "$P" "- [NEW] [file.sh](file://$REPO/newdir/file.sh) — add a script" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "missing NEW parent unexpectedly passed"
printf '%s' "$OUT" | grep -q 'NEW parent directory does not exist' || fail "missing NEW parent message missing: $OUT"

# check-plan.sh: explicit (create parent) allows an intentional new directory
P=$W/create-parent.md
make_plan "$P" "- [NEW] [file.sh](file://$REPO/newdir/file.sh) — add a script (create parent)" "echo ok"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "create-parent plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "create-parent plan did not print plan ok: $OUT"

# check-plan.sh: broken Manual Verification shell syntax is rejected
P=$W/bad-command.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "if ["
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "bad-command plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'broken shell syntax' || fail "bad-command message missing: $OUT"

# check-plan.sh: placeholder in Automated Tests is rejected
P=$W/placeholder-tests.md
make_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok"
awk '{ if ($0 == "- Run the existing fixture check.") print "- Run <test-command> here."; else print }' "$P" > "$W/placeholder-tests.tmp"
mv "$W/placeholder-tests.tmp" "$P"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "placeholder-tests plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'placeholder <test-command>' || fail "placeholder message missing: $OUT"

# check-plan.sh: valid Medium plan uses the short section list
P=$W/medium-valid.md
make_medium_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok" 4
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "valid medium plan failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "valid medium plan did not print plan ok: $OUT"

# check-plan.sh: Medium plan requires Risks and Limits
P=$W/medium-missing-risks.md
make_medium_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok" 4
awk '/^### Risks and Limits$/ { exit } { print }' "$P" > "$W/medium-missing-risks.tmp"
mv "$W/medium-missing-risks.tmp" "$P"
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "medium plan without Risks and Limits unexpectedly passed"
printf '%s' "$OUT" | grep -q 'missing section: risks and limits' || fail "medium missing-risks message missing: $OUT"

# check-plan.sh: Medium Complexity 6-10 must use a full Planned plan
P=$W/medium-complexity.md
make_medium_plan "$P" "- [MODIFY] [existing.md](file://$REPO/existing.md) — update the fixture" "echo ok" 6
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "medium complexity 6 plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'Complexity 6-10' || fail "medium complexity message missing: $OUT"

# check-plan.sh: Medium has a hard 10-file limit
LINES=""
i=1
while [ "$i" -le 11 ]; do
  LINES="$LINES
- [NEW] [f$i.txt](file://$REPO/f$i.txt) — add fixture file"
  i=$((i + 1))
done
LINES=${LINES#?}
P=$W/medium-too-many.md
make_medium_plan "$P" "$LINES" "echo ok" 4
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -ne 0 ] || fail "medium 11-file plan unexpectedly passed"
printf '%s' "$OUT" | grep -q 'medium plan touches 11 files' || fail "medium file-limit message missing: $OUT"

# check-plan.sh: test files do not count toward the Medium 10-file limit
mkdir -p "$REPO/tests"
LINES=""
i=1
while [ "$i" -le 8 ]; do
  LINES="$LINES
- [NEW] [f$i.txt](file://$REPO/f$i.txt) — add fixture file"
  i=$((i + 1))
done
i=1
while [ "$i" -le 4 ]; do
  LINES="$LINES
- [NEW] [t$i.test.ts](file://$REPO/tests/t$i.test.ts) — add fixture test"
  i=$((i + 1))
done
LINES=${LINES#?}
P=$W/medium-test-files.md
make_medium_plan "$P" "$LINES" "echo ok" 4
run_cmd "$ROOT/scripts/check-plan.sh" "$P"
[ "$CODE" -eq 0 ] || fail "medium plan with test files failed: $OUT"
printf '%s' "$OUT" | grep -q 'plan ok' || fail "medium test-files plan did not print plan ok: $OUT"

# hooks.json: valid JSON, no delegation hooks in PreToolUse or Stop, no read_subagent no-op
run_cmd python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); s=json.dumps(d); assert "read_subagent" not in s; assert not any("delegate" in h.get("command", "") for g in d.get("PreToolUse", []) for h in g.get("hooks", [])); assert not any("delegate" in h.get("command", "") for g in d.get("Stop", []) for h in g.get("hooks", []))' "$ROOT/config/hooks.json"
[ "$CODE" -eq 0 ] || fail "hooks.json wiring check failed: $OUT"

# delegate-tag-gate.sh: untagged 4-item list passes but warns after the write
TAG_INPUT='{"hook_event_name":"PostToolUse","tool_input":{"todos":[{"content":"self: one"},{"content":"self: two"},{"content":"self: three"},{"content":"untagged"}]}}'
run_hook "$ROOT/scripts/delegate-tag-gate.sh" "$TAG_INPUT"
[ "$CODE" -eq 0 ] || fail "delegate-tag-gate warned run failed: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'tag todo items' || fail "delegate-tag-gate tag warning missing: $OUT"

# delegate-tag-gate.sh: a 4-item list with no delegate item gets the worth-a-spawn reminder
TAG_INPUT='{"hook_event_name":"PostToolUse","tool_input":{"todos":[{"content":"self: one"},{"content":"self: two"},{"content":"self: three"},{"content":"self: four"}]}}'
run_hook "$ROOT/scripts/delegate-tag-gate.sh" "$TAG_INPUT"
[ "$CODE" -eq 0 ] || fail "delegate-tag-gate reminder failed: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'worth a spawn' || fail "delegate-tag-gate reminder did not say worth a spawn: $OUT"

# delegate-tag-gate.sh: PreToolUse is a silent no-op, not a block
TAG_INPUT='{"hook_event_name":"PreToolUse","tool_input":{"todos":[{"content":"untagged"}]}}'
run_hook "$ROOT/scripts/delegate-tag-gate.sh" "$TAG_INPUT"
[ "$CODE" -eq 0 ] || fail "delegate-tag-gate PreToolUse did not pass: code $CODE output $OUT"
[ -z "$OUT" ] || fail "delegate-tag-gate PreToolUse was not silent: $OUT"

TMPDIR=$W/tmp
mkdir -p "$TMPDIR"
export TMPDIR

# delegate-spawn-gate.sh: completing without a spawn passes but warns
SID=test-delegate-warn
TODO_PENDING='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"in_progress"},{"content":"self: other","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_PENDING"
[ "$CODE" -eq 0 ] || fail "delegate-spawn todo setup failed: $OUT"
TODO_DONE='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"completed"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_DONE"
[ "$CODE" -eq 0 ] || fail "delegate-spawn completion did not pass: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'no matching subagent spawn' || fail "delegate-spawn warning missing: $OUT"

# delegate-spawn-gate.sh: an exact-title spawn funds completion without a warning
SID=test-delegate-funded
TODO_PENDING='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"in_progress"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_PENDING"
[ "$CODE" -eq 0 ] || fail "delegate-spawn funded setup failed: $OUT"
SPAWN_CALL='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"test chunk","profile":"worker"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SPAWN_CALL"
[ "$CODE" -eq 0 ] || fail "delegate-spawn record failed: $OUT"
TODO_DONE='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"completed"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_DONE"
[ "$CODE" -eq 0 ] || fail "delegate-spawn funded completion failed: code $CODE output $OUT"
[ -z "$OUT" ] || fail "delegate-spawn funded completion warned: $OUT"

# delegate-spawn-gate.sh: an extra: spawn is untracked and cannot fund the item
SID=test-delegate-extra
TODO_PENDING='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"in_progress"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_PENDING"
EXTRA_CALL='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"extra: test chunk","profile":"worker"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$EXTRA_CALL"
TODO_DONE='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: test chunk","status":"completed"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_DONE"
printf '%s' "$OUT" | grep -q 'no matching subagent spawn' || fail "delegate-spawn extra spawn wrongly funded the item: $OUT"

# delegate-spawn-gate.sh: a review-profile spawn can fund a review item
SID=test-delegate-review
TODO_PENDING='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: independent review of the diff","status":"in_progress"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_PENDING"
REVIEW_CALL='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"P1 round 1","profile":"full-review"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REVIEW_CALL"
TODO_DONE='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: independent review of the diff","status":"completed"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$TODO_DONE"
[ -z "$OUT" ] || fail "delegate-spawn review spawn did not fund the review item: $OUT"

# delegate-spawn-gate.sh: Stop is a silent no-op, not a block
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" '{"session_id":"test-delegate-warn","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "delegate-spawn Stop did not pass: code $CODE output $OUT"
[ -z "$OUT" ] || fail "delegate-spawn Stop was not silent: $OUT"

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
printf '%s' "$OUT" | grep -q 'rules ok' || fail "review-gate pending Stop skipped lint: $OUT"
printf '%s' "$OUT" | grep -q '"decision": "block"' || fail "review-gate did not emit a block: $OUT"
printf '%s' "$OUT" | grep -q 'unreviewed' || fail "review-gate block reason missing: $OUT"
run_cmd "$ROOT/scripts/review-gate.sh" --mark
[ "$CODE" -eq 0 ] || fail "review-gate --mark failed: $OUT"
printf '%s' "$OUT" | grep -q 'review recorded' || fail "review-gate --mark output missing: $OUT"
run_hook "$ROOT/scripts/review-gate.sh" '{"hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "review-gate did not pass after --mark: code $CODE output $OUT"
[ -z "$OUT" ] || fail "review-gate clean Stop did not skip lint: $OUT"
unset DEVIN_PROJECT_DIR

# review-gate.sh: Stop gates only the repos the session touched
RG_SID=gate-session-a
GA=$W/gate-a
GB=$W/gate-b
for r in "$GA" "$GB"; do
  mkdir -p "$r"
  git -C "$r" init -q
  printf 'x\n' > "$r/f.txt"
done
printf 'y\n' >> "$GA/f.txt"
export DEVIN_PROJECT_DIR="$GB"
EDIT_GA='{"session_id":"'$RG_SID'","hook_event_name":"PostToolUse","tool_name":"edit","tool_input":{"file_path":"'$GA'/f.txt"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/review-gate.sh" "$EDIT_GA"
[ "$CODE" -eq 0 ] || fail "review-gate session edit record failed: $OUT"
run_hook "$ROOT/scripts/review-gate.sh" '{"session_id":"'$RG_SID'","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "review-gate session Stop failed: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q '"decision": "block"' || fail "review-gate session Stop did not block: $OUT"
printf '%s' "$OUT" | grep -q 'gate-a' || fail "review-gate session block did not name gate-a: $OUT"
run_hook "$ROOT/scripts/review-gate.sh" '{"session_id":"gate-session-b","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "review-gate untouched Stop failed: code $CODE output $OUT"
[ -z "$OUT" ] || fail "review-gate untouched Stop was not silent: $OUT"
export DEVIN_PROJECT_DIR="$GA"
run_cmd "$ROOT/scripts/review-gate.sh" --mark
[ "$CODE" -eq 0 ] || fail "review-gate session --mark failed: $OUT"
printf '%s' "$OUT" | grep -q 'review recorded' || fail "review-gate session --mark output missing: $OUT"
run_hook "$ROOT/scripts/review-gate.sh" '{"session_id":"'$RG_SID'","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "review-gate session Stop after --mark failed: code $CODE output $OUT"
[ -z "$OUT" ] || fail "review-gate session Stop after --mark was not silent: $OUT"
unset DEVIN_PROJECT_DIR

printf 'agent-setup tests ok\n'

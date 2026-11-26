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

## Proposed Changes

- Update the fixture rules in a safer format.

## Verification Plan

### Automated Tests

- Run the existing fixture check.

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

# check-plan.sh: valid plan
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

# delegate-spawn-gate.sh: an exact-title spawn passes PreToolUse while its item is unfunded
EXACT_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"test chunk","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$EXACT_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-spawn exact-title PreToolUse blocked: code $CODE output $OUT"

# delegate-spawn-gate.sh: a matching recorded spawn lets Stop pass
SPAWN_CALL='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"test chunk","profile":"worker"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SPAWN_CALL"
[ "$CODE" -eq 0 ] || fail "delegate-spawn record failed: $OUT"
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" '{"session_id":"'$SID'","hook_event_name":"Stop"}'
[ "$CODE" -eq 0 ] || fail "delegate-spawn-gate did not pass matching spawn: code $CODE output $OUT"

# delegate-spawn-gate.sh: a paraphrased title is blocked while an unfunded item is pending
# (recorded failure: "Update docs for inspect whitelist split")
SID=delegate-title-docs
DOCS_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: update 3 KI docs + 3 manual docs (Finnish) per plan","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$DOCS_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title docs todo setup failed: $OUT"
DOCS_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"Update docs for inspect whitelist split","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$DOCS_SPAWN"
[ "$CODE" -eq 2 ] || fail "delegate-title docs paraphrase not blocked: code $CODE output $OUT"
printf '%s' "$OUT" | grep -q 'extra:' || fail "delegate-title docs block reason missing extra: hint: $OUT"
printf '%s' "$OUT" | grep -qi 'exactly' || fail "delegate-title docs block reason missing exact-copy hint: $OUT"

# delegate-spawn-gate.sh: second recorded paraphrase is blocked too
# ("continue-gate plan implementation" vs "worker implements the continue-gate plan")
SID=delegate-title-continue
CONT_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: worker implements the continue-gate plan","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$CONT_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title continue todo setup failed: $OUT"
CONT_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"continue-gate plan implementation","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$CONT_SPAWN"
[ "$CODE" -eq 2 ] || fail "delegate-title continue paraphrase not blocked: code $CODE output $OUT"

# delegate-spawn-gate.sh: an extra: spawn passes untracked and cannot fund the item
SID=delegate-title-extra
EXTRA_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: extra marker chunk","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$EXTRA_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title extra todo setup failed: $OUT"
EXTRA_PRE='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"extra: check one small fact","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$EXTRA_PRE"
[ "$CODE" -eq 0 ] || fail "delegate-title extra PreToolUse blocked: code $CODE output $OUT"
EXTRA_POST='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"extra: check one small fact","profile":"worker"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$EXTRA_POST"
[ "$CODE" -eq 0 ] || fail "delegate-title extra PostToolUse failed: code $CODE output $OUT"
EXTRA_DONE='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: extra marker chunk","status":"completed"}]}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$EXTRA_DONE"
[ "$CODE" -eq 2 ] || fail "delegate-title extra spawn wrongly funded the item: code $CODE output $OUT"

# delegate-spawn-gate.sh: review-profile and resumed spawns pass with an unfunded item pending
SID=delegate-title-review
REV_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: non-review implementation chunk","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REV_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title review todo setup failed: $OUT"
REV_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"review the diff for edge cases","profile":"full-review"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REV_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-title review spawn blocked: code $CODE output $OUT"
RESUME_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"continue prior review round","profile":"full-review","resume":"agent-42"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$RESUME_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-title resumed spawn blocked: code $CODE output $OUT"

# delegate-spawn-gate.sh: a worker-profile review fallback title still funds a review item
SID=delegate-title-review-worker
REVW_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: independent review of the diff","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REVW_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title review-worker todo setup failed: $OUT"
REVW_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"P1 round 1","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REVW_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-title worker review fallback blocked: code $CODE output $OUT"

# delegate-spawn-gate.sh: a fast-review spawn passes with an unfunded non-review item pending
SID=delegate-title-fast-review
REVF_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: non-review implementation chunk","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REVF_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title fast-review todo setup failed: $OUT"
REVF_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"small diff check","profile":"fast-review"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$REVF_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-title fast-review spawn blocked: code $CODE output $OUT"

# delegate-spawn-gate.sh: a fast-review PostToolUse spawn funds a pending reviewish item
SID=delegate-title-fast-review-fund
RFF_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: verify the restore output","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$RFF_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title fast-review-fund todo setup failed: $OUT"
RFF_SPAWN='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"P1 helper","profile":"fast-review"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$RFF_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-title fast-review-fund spawn record failed: code $CODE output $OUT"
RFF_DONE='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: verify the restore output","status":"completed"}]}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$RFF_DONE"
[ "$CODE" -eq 0 ] || fail "delegate-title fast-review-fund spawn did not fund the item: code $CODE output $OUT"

# delegate-spawn-gate.sh: pre-rename profile names still count as review profiles
SID=delegate-title-review-oldnames
OLDN_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: non-review implementation chunk","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$OLDN_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title oldnames todo setup failed: $OUT"
OLDN_REVIEW='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"small diff check","profile":"review"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$OLDN_REVIEW"
[ "$CODE" -eq 0 ] || fail "delegate-title old review spawn blocked: code $CODE output $OUT"
OLDN_REVIEWFAST='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"small diff check","profile":"review-fast"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$OLDN_REVIEWFAST"
[ "$CODE" -eq 0 ] || fail "delegate-title old review-fast spawn blocked: code $CODE output $OUT"

# delegate-spawn-gate.sh: a split part for a funded item passes while another item is unfunded
SID=delegate-title-suffix
SUF_TODOS='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"todo_write","tool_input":{"todos":[{"content":"delegate: port the auth module","status":"pending"},{"content":"delegate: scan the scripts for dead code","status":"pending"}]},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SUF_TODOS"
[ "$CODE" -eq 0 ] || fail "delegate-title suffix todo setup failed: $OUT"
SUF1_PRE='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"port the auth module (part 1)","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SUF1_PRE"
[ "$CODE" -eq 0 ] || fail "delegate-title suffix part 1 PreToolUse blocked: code $CODE output $OUT"
SUF1_POST='{"session_id":"'$SID'","hook_event_name":"PostToolUse","tool_name":"run_subagent","tool_input":{"title":"port the auth module (part 1)","profile":"worker"},"tool_response":{"success":true}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SUF1_POST"
[ "$CODE" -eq 0 ] || fail "delegate-title suffix part 1 PostToolUse failed: code $CODE output $OUT"
SUF_SPAWN='{"session_id":"'$SID'","hook_event_name":"PreToolUse","tool_name":"run_subagent","tool_input":{"title":"port the auth module (part 2)","profile":"worker"}}'
run_hook "$ROOT/scripts/delegate-spawn-gate.sh" "$SUF_SPAWN"
[ "$CODE" -eq 0 ] || fail "delegate-title funded split part blocked: code $CODE output $OUT"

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

printf 'agent-setup tests ok\n'

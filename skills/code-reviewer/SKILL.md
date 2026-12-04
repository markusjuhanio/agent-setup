---
name: code-reviewer
description: >-
  Start an independent review of code or config changes. The review step for
  changes outside docs/ and *.md (~/agent-setup/workflow.md REVIEW); findings go
  to a markdown report.
---

# Verify Code Changes

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. KIs/conventions: `$PROJ/docs/ki/`; work log: `$PROJ/docs/work-log.md`; reports: `$SCRATCH/reports/`; scripts: `~/agent-setup/scripts/`; owner docs = the location `$PROJ/docs/ki/conventions.md` → Owner docs sets.

## Run it independently (read first)

The agent that made the change should not verify it: it shares the assumptions it made while working.

- **You made the change in this session:** do not verify it yourself. If the tool has a subagent that can run commands (in Devin: the one the Review profile section of `~/agent-setup/delegate.md` selects — `full-review` or `fast-review`), start it in the background, one at a time (spawn rules `~/agent-setup/delegate.md` SUBAGENT-REVIEW — a missing report file means retry once, then stop and tell the owner) with only: the task goal (one or two lines), the changed files (`git status --short`), any changed plan "Manual Verification" steps with the plan file path (only when any changed), the review round number, the previous round's findings (later rounds only — copied from `$SCRATCH/reports/verification-findings.md`; "no findings" when the last round found none), and this instruction, word for word: "You are the verifier. Read `~/agent-setup/skills/code-verifier/SKILL.md` and follow it exactly. Do not edit any file except `$SCRATCH/reports/verification-findings.md`; tests run only in a temp copy (`~/agent-setup/workflow.md` TESTS). Return only one line, e.g. `Change review #1: 4 findings (1 critical, 2 low, 1 style)` (#N is the round number you were given); counts by severity in the order critical, high, medium, low, style, leaving out zero counts (`Change review #2: no findings` when none); appended with ` · N scouts` for spawned children (left out at 0); no report path." A later round may resume the same subagent (run_subagent `resume`) instead of spawning a fresh one — pass the previous round's findings and the round number as usual.
  Then link the owner to its report file unedited (`$SCRATCH/reports/verification-findings.md`, per `~/agent-setup/workflow.md` LINKS). Do not show the review output in chat, not even as a summary of findings or checked files — the running and result status lines excepted (`~/agent-setup/workflow.md` OWNER-CHAT); chat gets those plus HANDOFF's one-line Change review and the link. Run the `save-progress` skill to record the Verification Status — a Fast-mode task gets no work-log entry (`~/agent-setup/workflow.md` MODES), so skip it there — and record the review: `~/agent-setup/scripts/review-gate.sh --mark` — prefix `DEVIN_PROJECT_DIR=<repo>` when the reviewed files are in a repo other than the cwd repo (the Stop block names each pending repo) — (the Stop hook then lets you finish; edit any file after this → verify again).
- **No such subagent:** tell the owner to run the `code-verifier` skill in a new session (ideally with a different model) — hand the owner any changed plan "Manual Verification" steps and the plan path, a fresh `git status --short` (for the `??` files) and the previous round's findings (from `$SCRATCH/reports/verification-findings.md`; "no findings" when the last round found none) to relay into that session — and stop.
- **You are the verifier, or this session did not make the change:** use the `code-verifier` skill and follow it exactly.

This skill only starts the independent review. The verifier's ground rules and procedure live in `code-verifier`. Existing quality problems are for `scan-quality`, and existing vulnerabilities are for `scan-vulnerabilities`.

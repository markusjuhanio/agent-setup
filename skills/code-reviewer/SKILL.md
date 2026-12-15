---
name: code-reviewer
description: >-
  Start an independent review of code or config changes. The review step for
  changes outside docs/ and *.md (~/agent-workflow/workflow.md REVIEW); findings go
  to a markdown report.
---

# Verify Code Changes

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

## Run it independently (read first)

The agent that made the change should not verify it: it shares the assumptions it made while working.

- **You made the change in this session:** do not verify it yourself. Start a verifier subagent in the background with `invoke_subagent` (`TypeName` `full-review` or `fast-review` per the Review profile section of `~/agent-workflow/delegate.md`, with the matching `Model` — `pro` or `flash`), one at a time (spawn rules `~/agent-workflow/delegate.md` SUBAGENT-REVIEW — a missing report file means retry once, then stop and tell the owner) with only: the task goal (one or two lines), the changed files (`git status --short`), any changed plan manual verification steps (`Verification` → `Manual`) with the plan path (only when any changed), the review round number, the previous round's findings (later rounds only — copied from `$SCRATCH/reports/verification-findings.md`; "no findings" when the last round found none), and this instruction, word for word: "You are the verifier. Read `~/agent-workflow/skills/code-verifier/SKILL.md` and follow it exactly. Do not edit any file except `$SCRATCH/reports/verification-findings.md`; tests run only in a temp copy (`~/agent-workflow/workflow.md` TESTS). Return only one line, e.g. `Change review #1: 4 findings (1 critical, 2 low, 1 style)` (#N is the round number you were given); counts by severity in the order critical, high, medium, low, style, leaving out zero counts (`Change review #2: no findings` when none); appended with ` · N helpers` for spawned children (left out at 0); no report path." A later round resumes the same subagent (`send_message` to its `conversationId`) — pass the previous round's findings and the round number; spawn fresh only when it is gone.
  Then link the owner to its report file unedited (`$SCRATCH/reports/verification-findings.md`, per `~/agent-workflow/workflow.md` LINKS). Do not show the review output in chat, not even as a summary of findings or checked files; chat gets only HANDOFF's short review line and report link. Run the `save-progress` skill to record the Verification Status — a Fast-mode task gets no work-log entry (`~/agent-workflow/workflow.md` MODES), so skip it there. Edit any file after this → verify again.
- **You are the verifier, or this session did not make the change:** use the `code-verifier` skill and follow it exactly.

This skill only starts the independent review. The verifier's ground rules and procedure live in `code-verifier`. Existing bugs and reliability problems are for `scan-quality`, existing structural and architecture problems are for `scan-architecture`, and existing vulnerabilities are for `scan-vulnerabilities`.

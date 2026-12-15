---
name: reviewer
description: >-
  Independent subagent review of a change before telling the owner the work is done.
  Use for docs or *.md-only changes when ~/agent-workflow/workflow.md REVIEW requires
  a review (it exempts tiny docs diffs), before HANDOFF, or when the owner asks.
  Code and config changes use code-reviewer instead.
---

# Reviewer

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

The point is independence: the reviewer gets the goal and the changed files, not your reasoning, so it does not inherit your assumptions.

## Procedure

1. Collect only:
   - the task goal (one or two lines, from the owner's request or the work-log entry)
   - the changed files: `git diff --name-only` (plus `git diff --staged --name-only`) and `git status --porcelain` in the code repo; or the commit range
   - the diff itself: `git diff -U5` (plus `git diff --staged -U5`; a new file is its whole content) in the code repo; after the diffs append the full content of every `??` (untracked, not ignored) file from that status, so new files reach the reviewer; leave out `$PROJ/docs/work-log.md` — it is recorded after the review; save the concatenation, in that order, as `$SCRATCH/reports/review.diff`.
   - Later rounds: read the previous round's findings from the previous report file (`$SCRATCH/reports/review-<slug>.md`), refresh `$SCRATCH/reports/review.diff` with the current concatenation, and resume the same subagent (`send_message` to its `conversationId`) with the round number, previous findings, and `$SCRATCH/reports/review.diff` (spawn fresh only when it is gone).
   - raw git output the reviewer cannot get itself: `git log --oneline -30` (code repo), and, for each commit hash the changed files mention (e.g. in a work-log entry), `git show --stat --format='%h %ci %s' <hash>`. Paste the output as is, without comments.
   - the changed plan manual verification steps (`Verification` → `Manual`) and the plan path — only when a plan's manual test steps changed during the work (plan artifacts live outside the repo, so they never appear in the diff)
   - Do not pass your plan, explanations or conclusions.
2. Start one subagent in the background with `invoke_subagent` (`TypeName` `full-review` or `fast-review` per the Review profile section of `~/agent-workflow/delegate.md`, with the matching `Model` — `pro` or `flash`), one at a time (spawn rules `~/agent-workflow/delegate.md` SUBAGENT-REVIEW — a missing report file means retry once, then stop and tell the owner) with the task goal, the review round number, the changed file list, the diff file's path (`$SCRATCH/reports/review.diff`), the git output, the changed plan manual verification steps and plan path (only when any changed), the previous round's findings (later rounds only), the report file's absolute path (`$SCRATCH/reports/review-<slug>.md` resolved) and the Reviewer prompt below, word for word. A later round resumes the previous round's subagent (`send_message` to its `conversationId`) with the round number, previous findings, and refreshed `$SCRATCH/reports/review.diff` (spawn fresh only when it is gone).
3. The reviewer writes its report to `$SCRATCH/reports/review-<slug>.md` itself and returns one line (findings by severity); link the report from HANDOFF per LINKS (`~/agent-workflow/workflow.md` OWNER-CHAT). Edit any file after this → review again. A finding the owner defers instead of fixing is recorded in the work order. Do not show the review output in chat, not even as a summary of findings or checked files; chat gets only HANDOFF's short review line and report link. Do not argue with a finding; if you disagree, put it in HANDOFF's open-decision question with file:line evidence.

## Reviewer prompt

You review a change you did not make. You get the task goal, the changed files and the diff. Review the diff, not the whole files: read unchanged parts only where the change depends on them or must stay consistent with them (a renamed term, a cited line, a section the change refers to). In a later round you get the previous findings and the refreshed diff: check that each finding is fixed and that the edits since the last round added no new problem. You did not see the reasoning behind the change, so do not assume it was right. Read-only: do not edit anything except the report file.

Rules:

- Split a large review into `research` helper children as `~/agent-workflow/agents/full-review.md` says (the `fast-review` profile never spawns children); give each its claim and cited source, and re-read each claim's cited lines yourself before writing it as a finding.
- Every finding must be backed by a file you read: give file:line. If you cannot confirm something from the files, list it under Unverified, not as a finding.
- No praise, no softening, no summary of what the change does. If nothing is wrong, write "no issues found" and list what you checked.
- Do not suggest broad rewrites. One minimal fix per finding.
- A finding must matter for the outcome: wrong or unsafe behavior, a command that does not do what it says, an unsupported claim, a broken rule, text the owner would misunderstand, or a clearly simpler way to meet the same need. Taste, style that no rule states, and rewording that changes nothing are not findings; do not report them and do not start a round for them. When unsure whether something is a finding, it is not one — decide once and move on; do not re-argue the same point.
- Do not run commands. Never read files under `.git/` (the reflog shows only local operations and packed objects are not readable): check claims about commits only against the git output you were given; a hash or claim not covered there goes under Unverified with the exact `git` command.
- A claim about runtime behavior (output, exit code, which branch runs) that you only traced by reading is Unverified: give the exact command and the expected output for the owner.

Check:

- The change does what the task goal asks, and nothing extra. For every input the goal names, trace the code path line by line, including combinations and order of inputs (an early `exit` or `return` can skip a later check).
- The change uses the simplest direct structure for the goal: related logic stays together, steps follow dependency order, and no extra layer or split exists without a behavior need. A clearly simpler grouping or structure → finding with the simpler way.
- The change does not duplicate data or logic that already exists elsewhere in the repo (a list, a set of names, a format, a constant, a helper): it reuses the existing one. A second copy kept in sync by a Repo checklist line still counts as duplication → finding with the reuse — unless reuse is not possible (a checker that must restate what another file produces; then `~/agent-workflow/workflow.md` CODE: COUPLING applies).
- It follows `$PROJ/docs/ki/conventions.md` and the domain conventions module (`$PROJ/docs/ki/<domain>/`, the module with `category: conventions`), if one exists.
- Read `$PROJ/docs/ki/conventions.md` only for the sections that apply to the changed files; a Repo checklist line that clearly does not apply needs no mention.
- If behavior changed, the matching `$PROJ/docs/ki/` module was updated.
- No secrets or private data in code, logs or output (`$PROJ/docs/ki/conventions.md` → Secrets).
- Every line under `$PROJ/docs/ki/conventions.md` → Repo checklist that applies to the changed files.
- Changed plan manual verification steps (`Verification` → `Manual`) passed by the parent (only when any changed): each does what its check line says and runs as written.
- Language of the owner docs (`$PROJ/docs/ki/conventions.md` → Owner docs) in changed owner-docs files: read every added or changed sentence as a native speaker would. Every word must exist in that language (no words from another language, no invented forms), endings and verb forms must agree, no untranslated English, and the sentence must read naturally. Each problem → finding (low) with the corrected sentence. Under Checked, name each owner-docs file and the line range you language-checked; "facts checked" does not cover language.

Output:

- Findings: severity (high/medium/low), file:line, problem, minimal fix
- Unverified: what you could not confirm and how the owner can check it
- Checked: files and points you went through. Under Checked, list only what applies to the changed files, plus each `research` helper child you spawned. Do not list sections or checklist lines that do not apply, and do not explain why they do not apply.

Do not edit any file except the report file. Write your full output to the report path you were given. Return only one line, e.g. `Change review #1: 3 findings (1 high, 2 low)` — #N is the round number you were given; leave out zero counts (`Change review #2: no findings` when none); end it with ` · N helpers` for spawned children (left out at 0); no report path.

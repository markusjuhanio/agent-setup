---
name: code-reviewer
description: >-
  Review and verify code or config changes (goal match, bugs, regressions, security, style)
  in an independent subagent that can run tests. The review step for changes outside docs/
  and *.md (~/agent-setup/workflow.md REVIEW); findings go to a markdown report.
---

# Verify Code Changes

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. KIs/conventions: `$PROJ/docs/ki/`; work log: `$PROJ/docs/work-log.md`; reports: `$SCRATCH/reports/`; scripts: `~/agent-setup/scripts/`; owner docs = the location `$PROJ/docs/ki/conventions.md` → Owner docs sets.

## Run it independently (read first)

The agent that made the change should not verify it: it shares the assumptions it made while working.

- **You made the change in this session:** do not verify it yourself. If the tool has a subagent that can run commands (in Devin: the one the Review profile section of `~/agent-setup/delegate.md` selects — `full-review` or `fast-review`), start it in the background, one at a time (spawn rules `~/agent-setup/delegate.md` SUBAGENT-REVIEW — a missing report file means retry once, then stop and tell the owner) with only: the task goal (one or two lines), the changed files (`git status --short`), any changed plan "Manual Verification" steps with the plan file path (only when any changed), the review round number, the previous round's findings (later rounds only — copied from `$SCRATCH/reports/verification-findings.md`; "no findings" when the last round found none), and this instruction, word for word: "You are the verifier. Read `~/agent-setup/skills/code-reviewer/SKILL.md` and follow its Ground rules and Procedure exactly; skip the section 'Run it independently'. Do not edit any file except `$SCRATCH/reports/verification-findings.md`; tests run only in a temp copy (`~/agent-setup/workflow.md` TESTS). Return only one line, e.g. `Change review #1: 4 findings (1 critical, 2 low, 1 style)` (#N is the round number you were given); counts by severity in the order critical, high, medium, low, style, leaving out zero counts (`Change review #2: no findings` when none); appended with ` · N scouts` for spawned children (left out at 0); no report path." A later round may resume the same subagent (run_subagent `resume`) instead of spawning a fresh one — pass the previous round's findings and the round number as usual.
  Then link the owner to its report file unedited (`$SCRATCH/reports/verification-findings.md`, per `~/agent-setup/workflow.md` LINKS). Do not show the review output in chat, not even as a summary of findings or checked files — the running and result status lines excepted (`~/agent-setup/workflow.md` OWNER-CHAT); chat gets those plus HANDOFF's one-line Change review and the link. Run the `save-progress` skill to record the Verification Status — a Fast-mode task gets no work-log entry (`~/agent-setup/workflow.md` MODES), so skip it there — and record the review: `~/agent-setup/scripts/review-gate.sh --mark` — prefix `DEVIN_PROJECT_DIR=<repo>` when the reviewed files are in a repo other than the cwd repo (the Stop block names each pending repo) — (the Stop hook then lets you finish; edit any file after this → verify again).
- **No such subagent:** tell the owner to run this skill in a new session (ideally with a different model) — hand the owner any changed plan "Manual Verification" steps and the plan path, a fresh `git status --short` (for the `??` files) and the previous round's findings (from `$SCRATCH/reports/verification-findings.md`; "no findings" when the last round found none) to relay into that session — and stop.
- **You are the verifier subagent, or this session did not make the change:** skip this section and continue below.

## Ground rules (read first)

- What to look for depends on the kind of code in the changed files. Pick from the matching list, skip what cannot apply, and do not mention skipped items in the report:
  - Shell scripts and config files: shell and config bugs, command injection, secrets, file permissions. Not SQL injection, event listeners or circular references.
  - Backend or API code: input validation on every entry point, authentication and ownership checks (a user reaches only their own data), SQL and command injection, sessions, CSRF and CORS, secrets or personal data in logs, unhandled errors and promise rejections, new dependencies and the lock file.
  - Frontend code: XSS (raw HTML binding, bypassed sanitizing), secrets or tokens in browser storage or the bundle, subscriptions, listeners and timers that are never cleaned up, API errors that are not handled.
  - `docs/` and `*.md`: facts, duplicates and language (Repo Checklist), no code checks.
- Under Checked (the report's "Checked Without Findings" section), list only what applies to the changed files, plus each `scout` child you spawned. Do not list sections or checklist lines that do not apply, and do not explain why they do not apply.
- Goal check first: the change does what the task goal asks, and nothing extra. For every input the goal names, trace the code path and test it where you can, including combinations and order of inputs (an early `exit` or `return` can skip a later check). A behavior you could only trace, not run, goes under Evidence as not reproduced, with the exact command for the owner.
- Code that checks another file's output (test, validator, restore or health check): compare each expectation with the producing line (file:line). An expectation stricter than the source (required where the source writes it only if something exists and no consumer names it, non-empty where the source allows empty) → finding; a wholesale copy step names only its top folder. A check lowered (FAIL → note, or removed) on an unverified claim about the producer while a cited consumer needs it → finding. Copied knowledge without a Repo checklist line → finding (Low) (`~/agent-setup/workflow.md` CODE: SOURCE-BOUND, COUPLING).
- New output that does not fit its neighbours (a label longer than the `printf` field width, different case or separators) → finding (`~/agent-setup/workflow.md` CODE: FIT). A KI or owner-docs file that names something the change touched but was neither updated nor listed in the plan's docs section → finding (Low).
- New file in a new top-level folder, or away from its existing peers, without the owner's OK in the plan → finding (`~/agent-setup/workflow.md` CODE: PLACEMENT).
- "Is there a clearly simpler or more direct way to meet the same need? Does the change keep related logic together in dependency order, without extra layers or splits that no behavior need explains? Does it add a part only to compensate for another part?" → finding with the simpler way (`~/agent-setup/workflow.md` CODE: SIMPLE).
- Does the change duplicate data or logic that already exists elsewhere in the repo (a list, a set of names, a format, a constant, a helper)? It must reuse the existing one; a second copy kept in sync by a Repo checklist line still counts as duplication → finding — unless reuse is not possible (a checker that must restate what another file produces; then `~/agent-setup/workflow.md` CODE: COUPLING applies).
- Changed plan "Manual Verification" steps passed by the parent or relayed by the owner → each does what its check line says and runs as written (the PLAN-REVIEW check; `~/agent-setup/planned-mode.md`).
- Domain rules come from that domain's KI modules (`$PROJ/docs/ki/<domain>/`) and `$PROJ/docs/ki/conventions.md`. Do not invent conventions the KIs do not state.
- A finding needs a changed line you read this session (file:line) and a concrete way it goes wrong. No finding without both.
- A finding must matter for the outcome: wrong or unsafe behavior, a command that does not do what it says, an unsupported claim, a broken rule, text the owner would misunderstand, or a clearly simpler way to meet the same need. Taste, style that no rule states, and rewording that changes nothing are not findings; do not report them and do not start a round for them. When unsure whether something is a finding, it is not one — decide once and move on; do not re-argue the same point.
- "No issues found" is a valid result. Never pad the report with generic advice, style opinions or praise to look thorough.
- Read-only apart from the findings file: do not fix anything while verifying.

## Procedure

1. **Identify changes** (report which set you verify):
   - Every round, `$SCRATCH/reports/verification-prev.diff` is the baseline: line 1 `# base <hash>` — the committed-range base, `-` when none — then the concatenation `git diff <base>..HEAD -U5` + `git diff -U5` + `git diff --staged -U5` (`$PROJ` is never a git repo — off-repo KI/plan/report files are not in any diff; `$PROJ/docs/work-log.md` is left out — it is recorded after the review).
   - First round or file missing: resolve the base fresh (`git rev-parse @{upstream}`, else the base the set uses — owner-given or a named range's start — else `git rev-parse HEAD`, so the range part then holds exactly the commits made after it; unresolvable → `-`), write `verification-prev.diff`, pick the set per the bullets below. Later round (the previous findings were passed or relayed): reuse the recorded base (a `-` base whose HEAD now resolves → the empty tree via `git hash-object -t tree /dev/null` as that base), regenerate the same concatenation, `diff "$SCRATCH/reports/verification-prev.diff" -` → the delta is the set to verify, then overwrite `verification-prev.diff` with the new text and the current base line; check each earlier finding is fixed (in the file, not the diff text) and the delta hunks — plus any `??` files in the passed status — add no new problem; the rest of this Procedure and the Ground rules apply to the delta hunks.
   - The owner named a commit or range → exactly that (`git show <hash>`, `git diff <a>..<b>`)
   - Else staged changes (`git diff --staged --name-status`), else unpushed commits (`git fetch -q && git log @{upstream}..HEAD --name-status`; no upstream → ask for the base), else unstaged changes (`git diff --name-status`), else ask which files to verify

2. **Context**: the newest `$PROJ/docs/work-log.md` entry (objective, files, git context) and the plan file it names — only when they belong to this task; a Fast-mode task has no entry or plan of its own, so the task goal passed in the prompt is the context then. Judge whether a change is intended against the goal, not against the log's claims.

3. **Analyze**: read each changed file and its callers or neighbours. For a small review (at most 3 files or about 150 changed lines), do all read-only checking yourself; do not spawn `scout` children. For a larger review, spawn `scout` children (at most 9) only when the work splits into at least 3 independent file or claim groups; give each the claim and its cited source, spawn them in the background, and re-read the cited lines yourself before writing a finding. Command and test runs stay with you. Look for bugs, regressions (changed interfaces with callers not updated, changed behavior that something depends on) and security problems, using the Ground rules list for this kind of code.

4. **Repo checklist**:
   - Every line under `$PROJ/docs/ki/conventions.md` → Repo checklist (mistakes that have happened in this repo) that applies to the changed files
   - No secrets or private data in the diff (`$PROJ/docs/ki/conventions.md` → Secrets; grep long hex and base64 strings)
   - Docs changes (owner docs, `$PROJ/docs/ki/`): each changed fact checked against code (file:line); no section that duplicates an existing one
   - Language of the owner docs (`$PROJ/docs/ki/conventions.md` → Owner docs) in changed owner-docs files: read every added or changed sentence as a native speaker would. Every word must exist in that language (no words from another language, no invented forms), endings and verb forms must agree, no untranslated English, and the sentence must read naturally. Each problem → finding (low) with the corrected sentence. Under Checked, name each owner-docs file and the line range you language-checked; "facts checked" does not cover language.
   - Behavior change without matching KI/owner-docs update → finding (Low)
   - Test weakening: a diff that removes or loosens an existing test — dropped or weakened assertion, skip or disable tag, deleted test, lower coverage — is a finding unless the task goal or plan names that test change.
   - New dependency only if the task asked for it (`~/agent-setup/workflow.md` CODE: ✗unrequested_deps), lock file updated in the same change, no dependency or build folders (`node_modules/`, `dist/`) in the diff

5. **Style**: compare with neighbouring files: naming, error handling, comments, output format (`~/agent-setup/workflow.md` CODE: FIT). Only deviations from what the codebase does, not your preferences.

6. **Confirm each finding**:
   - Re-read the code; look for handling elsewhere in the call chain and for the same pattern used on purpose elsewhere; drop or downgrade false positives
   - Reproduce bugs where feasible: a minimal test in a temp dir with stubbed commands (`~/agent-setup/workflow.md` TESTS). Never run anything that changes a system (`$PROJ/docs/ki/conventions.md` → Local checks "Never run")
   - Not reproducible here → say so under Evidence, with the command the owner can run

7. **Write `$SCRATCH/reports/verification-findings.md`** (create the folder if missing; git-ignored; never commit it):

   ```markdown
   # Code Verification Findings

   ## Summary
   - Files analyzed: <files>
   - Critical: <n> | High: <n> | Medium: <n> | Low: <n> | Style: <n>

   ## Findings
   ### <severity>: <title>
   - **Location**: <file:line>
   - **Problem**: <what goes wrong, concretely>
   - **Evidence**: <Reproduced: command + output | Not reproduced: why, and how the owner can check>
   - **Fix**: <minimal fix>

   ## Checked Without Findings
   - <file or checklist point you went through> (facts only, no praise; this shows coverage)
   - Language: <owner-docs file>:<lines> (one line per changed owner-docs file; omit if none changed)
   ```

   Severity: Critical = security hole, data loss, crash; High = major bug or regression; Medium = edge case, minor bug; Low = docs, small quality issue; Style = naming or formatting only. No findings → write "No issues found" and the Checked list.

8. **Finish**: verifier subagent → return only one line, e.g. `Change review #1: 4 findings (1 critical, 2 low, 1 style)` (#N is the round number) — counts by severity (critical, high, medium, low, style), zero counts left out (`Change review #2: no findings` when none); appended with ` · N scouts` for spawned children (left out at 0); stop here, the parent records the result. Otherwise report the counts by severity, the most serious findings and the file path as a clickable markdown link in `file://` form (`~/agent-setup/workflow.md` LINKS), then run the `save-progress` skill to record the Verification Status (its Finalize deletes the findings file), then `~/agent-setup/scripts/review-gate.sh --mark` (`DEVIN_PROJECT_DIR=<repo>` prefix when the reviewed files are in another repo).

This skill checks only what the change introduced; existing quality problems are for `scan-quality`, and existing vulnerabilities are for `scan-vulnerabilities`. A finding the owner defers instead of fixing is recorded in the work order.

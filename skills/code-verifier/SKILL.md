---
name: code-verifier
description: >-
  Verify a code or config change you did not make, with tests where useful.
  Normally used by code-reviewer subagents or by a fresh verifier session.
---

# Verify Code Changes

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs).

## Ground rules (read first)

- What to look for depends on the kind of code in the changed files. Pick from the matching list, skip what cannot apply, and do not mention skipped items in the report:
  - Shell scripts and config files: shell and config bugs, command injection, secrets, file permissions. Not SQL injection, event listeners or circular references.
  - Backend or API code: input validation on every entry point, authentication and ownership checks (a user reaches only their own data), SQL and command injection, sessions, CSRF and CORS, secrets or personal data in logs, unhandled errors and promise rejections, new dependencies and the lock file.
  - Frontend code: XSS (raw HTML binding, bypassed sanitizing), secrets or tokens in browser storage or the bundle, subscriptions, listeners and timers that are never cleaned up, API errors that are not handled.
  - `docs/` and `*.md`: facts, duplicates and language (Repo Checklist), no code checks.
- Under Checked (the report's "Checked Without Findings" section), list only what applies to the changed files, plus each `research` helper child you spawned. Do not list sections or checklist lines that do not apply, and do not explain why they do not apply.
- Goal check first: the change does what the task goal asks, and nothing extra. For every input the goal names, trace the code path and test it where you can, including combinations and order of inputs (an early `exit` or `return` can skip a later check). A behavior you could only trace, not run, goes under Evidence as not reproduced, with the exact command for the owner.
- Code that checks another file's output (test, validator, restore or health check): compare each expectation with the producing line (file:line). An expectation stricter than the source (required where the source writes it only if something exists and no consumer names it, non-empty where the source allows empty) → finding; a wholesale copy step names only its top folder. A check lowered (FAIL → note, or removed) on an unverified claim about the producer while a cited consumer needs it → finding. Copied knowledge without a Repo checklist line → finding (Low) (`~/agent-workflow/workflow.md` CODE: SOURCE-BOUND, COUPLING).
- New output that does not fit its neighbours (a label longer than the `printf` field width, different case or separators) → finding (`~/agent-workflow/workflow.md` CODE: FIT). A KI or owner-docs file that names something the change touched but was neither updated nor listed in the plan's docs section → finding (Low).
- New file in a new top-level folder, or away from its existing peers, without the owner's OK in the plan → finding (`~/agent-workflow/workflow.md` CODE: PLACEMENT).
- "Is there a clearly simpler or more direct way to meet the same need? Does the change keep related logic together in dependency order, without extra layers or splits that no behavior need explains? Does it add a part only to compensate for another part?" → finding with the simpler way (`~/agent-workflow/workflow.md` CODE: SIMPLE).
- **Structural "boring code" gate (fail on violation):** reject (fail) any code change that violates `~/agent-workflow/rules/AGENTS.md` CODE-STYLE:
  - **Control flow:** non-linear execution, missing upfront guard clauses, or nesting deeper than 2 levels.
  - **Abstractions:** helper functions or classes extracted for single-use logic without a clear, standalone responsibility; deep inheritance; or unnecessary wrapper layers.
  - **Explicitness:** hidden side effects, implicit global state, or "magic" that hides data flow or error handling instead of keeping them directly readable in place.
    Report every violation as a blocking finding (**Medium** or **High**, never `Style`), even when older untouched files in the repo break the same rule.
- Does the change duplicate data or logic that already exists elsewhere in the repo (a list, a set of names, a format, a constant, a helper)? It must reuse the existing one; a second copy kept in sync by a Repo checklist line still counts as duplication → finding — unless reuse is not possible (a checker that must restate what another file produces; then `~/agent-workflow/workflow.md` CODE: COUPLING applies).
- Changed plan manual verification steps (`Verification` → `Manual`) passed by the parent or relayed by the owner → each does what its check line says and runs as written (the PLAN-REVIEW check; `~/agent-workflow/planned-mode.md`).
- Domain rules come from that domain's KI modules (`$PROJ/docs/ki/<domain>/`) and `$PROJ/docs/ki/conventions.md`. Do not invent conventions the KIs do not state.
- A finding needs a changed line you read this session (file:line) and either a concrete way it goes wrong or the exact rule it breaks (such as the structural "boring code" gate or Repo checklist). No finding without both.
- A finding must matter for the outcome: wrong or unsafe behavior, a command that does not do what it says, an unsupported claim, a broken rule, text the owner would misunderstand, or a clearly simpler way to meet the same need. Taste, style that no rule states, and rewording that changes nothing are not findings; do not report them and do not start a round for them. When unsure whether something is a finding, it is not one — decide once and move on; do not re-argue the same point.
- "No issues found" is a valid result. Never pad the report with generic advice, style opinions or praise to look thorough.
- Read-only apart from the findings file: do not fix anything while verifying.

## Procedure

1. **Identify changes** (report which set you verify):
   - First round: pick the set per the bullets below. `$PROJ` is never a git repo — off-repo KI/plan/report files are not in any diff; `$PROJ/docs/work-log.md` is left out — it is recorded after the review.
   - Later round (the previous findings were passed or relayed): read the same set again with fresh `git diff` output. Check each earlier finding is fixed (in the file, not the diff text) and that the edits since the last round — plus any `??` files in the passed status — add no new problem. A resumed verifier compares with the diff it saw last round; a fresh one checks the whole set again.
   - The owner named a commit or range → exactly that (`git show <hash>`, `git diff <a>..<b>`)
   - Else staged changes (`git diff --staged --name-status`), else unpushed commits (`git fetch -q && git log @{upstream}..HEAD --name-status`; no upstream → ask for the base), else unstaged changes (`git diff --name-status`), else ask which files to verify

2. **Context**: the newest `$PROJ/docs/work-log.md` entry (objective, files, git context) and the plan file it names — only when they belong to this task; a Fast-mode task has no entry or plan of its own, so the task goal passed in the prompt is the context then. Judge whether a change is intended against the goal, not against the log's claims.

3. **Analyze**: read each changed file and its callers or neighbours. Split a large review into `research` helper children as `~/agent-workflow/agents/full-review.md` says (the `fast-review` profile never spawns children); give each the claim and its cited source, and re-read the cited lines yourself before writing a finding. Command and test runs stay with you. Look for bugs, regressions (changed interfaces with callers not updated, changed behavior that something depends on) and security problems, using the Ground rules list for this kind of code.

4. **Repo checklist**:
   - Every line under `$PROJ/docs/ki/conventions.md` → Repo checklist (mistakes that have happened in this repo) that applies to the changed files
   - No secrets or private data in the diff (`$PROJ/docs/ki/conventions.md` → Secrets; grep long hex and base64 strings)
   - Docs changes (owner docs, `$PROJ/docs/ki/`): each changed fact checked against code (file:line); no section that duplicates an existing one
   - Language of the owner docs (`$PROJ/docs/ki/conventions.md` → Owner docs) in changed owner-docs files: read every added or changed sentence as a native speaker would. Every word must exist in that language (no words from another language, no invented forms), endings and verb forms must agree, no untranslated English, and the sentence must read naturally. Each problem → finding (low) with the corrected sentence. Under Checked, name each owner-docs file and the line range you language-checked; "facts checked" does not cover language.
   - Behavior change without matching KI/owner-docs update → finding (Low)
   - Test weakening: a diff that removes or loosens an existing test — dropped or weakened assertion, skip or disable tag, deleted test, lower coverage — is a finding unless the task goal or plan names that test change.
   - New dependency only if the task asked for it (`~/agent-workflow/workflow.md` CODE: ✗unrequested_deps), lock file updated in the same change, no dependency or build folders (`node_modules/`, `dist/`) in the diff

5. **Structure and style**: check every changed code file against the structural "boring code" gate above (control flow, abstractions, explicitness — always enforced, even when neighbouring legacy files break it). Also compare naming, error handling, comments, and output format with neighbouring files (`~/agent-workflow/workflow.md` CODE: FIT); report only rule violations or deviations from codebase patterns, not personal preferences.

6. **Confirm each finding**:
   - Re-read the code; look for handling elsewhere in the call chain and for the same pattern used on purpose elsewhere; drop or downgrade false positives
   - Reproduce bugs where feasible: a minimal test in a temp dir with stubbed commands (`~/agent-workflow/workflow.md` TESTS). Never run anything that changes a system (`$PROJ/docs/ki/conventions.md` → Local checks "Never run")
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

   Severity: Critical = security hole, data loss, crash; High = major bug, regression, or severe structural rule violation (hidden state/side effects or convoluted flow hiding behavior); Medium = edge case, minor bug, or structural "boring code" gate violation (nesting > 2, missing upfront guards, unnecessary single-use abstraction/wrapper, deep inheritance, hidden magic); Low = docs, small quality issue; Style = naming or formatting only. Any structural gate violation fails the review. No findings → write "No issues found" and the Checked list.

8. **Finish**:
   - **Verifier subagent**: return only one line, e.g. `Change review #1: 4 findings (1 critical, 2 low, 1 style)` (#N is the round number) — counts by severity (critical, high, medium, low, style), zero counts left out (`Change review #2: no findings` when none); appended with ` · N helpers` for spawned children (left out at 0); stop here, the parent records the result.
   - **Output Confirmation (standalone session)**:
     - Keep the chat message compact per `~/agent-workflow/workflow.md` OWNER-CHAT. Full details, code snippets, `file:line` lists, and evidence stay in the `.md` report file.
     - Report the finding counts by severity (or confirm none found).
     - Link the findings file with a clickable `file://` path per LINKS.
     - Highlight the top findings (and any non-trivial finding) in plain, everyday language without jargon (omit if none found):
       - State what is wrong and why it matters.
       - If a finding is complex, explain it step by step with a short concrete example so the owner understands it at a glance without opening the report.
     - Run the `save-progress` skill to record the Verification Status (`finalize-task` later deletes the findings file).

This skill checks only what the change introduced; existing bugs and reliability problems are for `scan-quality`, existing structural and architecture problems are for `scan-architecture`, and existing vulnerabilities are for `scan-vulnerabilities`. A finding the owner defers instead of fixing is recorded in the work order.

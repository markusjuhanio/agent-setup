---
name: save-progress
description: >-
  Save work progress to the project work log ($PROJ/docs/work-log.md). Use when
  asked to save progress, before major context switches, at milestones, or after a
  plan is approved. Finished-task finalization uses finalize-task.
---

# Save Progress to Work Log

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. `$PROJ/docs/ki/` = KIs + conventions, `$PROJ/docs/work-log*.md` = work log, `$PROJ/docs/plans/` = design plans, `$SCRATCH/plans/` = fallback plan files, `$SCRATCH/reports/` = reports. Owner docs live in the code repo at the location `$PROJ/docs/ki/conventions.md` → Owner docs sets. Scripts: `~/agent-setup/scripts/`.

## Procedure

1. **Gather Context**: objective, approach, key decisions, blockers, status and pending TODOs.

2. **Determine Entry Header**:
   - Format: `## [YYYY-MM-DD HH:MM] [repo] [branch] <brief title>`
   - Date and time from `date '+%F %H:%M'` (never guess)
   - Detect repo name with `basename "$(git rev-parse --show-toplevel)"`
   - Detect current git branch with `git rev-parse --abbrev-ref HEAD`
   - Create a concise, descriptive title for the work

3. **Structure the Entry**: this format (no previous entries → create the file with it). Keep it short: the log is read at the start of every task; details belong in commits, code and the plan. One line per bullet.

   ```markdown
   ## [YYYY-MM-DD HH:MM] [repo] [branch] <title>

   **Objective & Rationale**: <1–2 sentences: the problem or goal and why>

   **Implementation Plan Summary**:
   - <approach and key decisions, at most 4 bullets>

   **Walkthrough Summary**:
   - <what was done, problems hit and how they were solved, at most 5 bullets>

   **Evidence**:
   - Verified: <claim> — <how: file read, command + result, owner confirmation>
   - Unverified: <assumption or untested claim> — <how to check it>
   (Verified only with a file read, command output or owner confirmation from this session.)

   **Execution Rules**: <any constraints or rules to follow for future work>

   **Current Status / TODOs**:
   - [x] <completed items>
   - [ ] <pending items>

   **Blockers**: <one line, or "None">

   **Files Modified**: <list of files changed in this session, if any>
   **Plan**: <path of this task's plan file (native `~/.devin/plans/...` or fallback `$SCRATCH/plans/...`), or "None">
   **Git Context**: <relevant commit hashes, branch info, or "None if no commits">
   **Cycle**: Started <YYYY-MM-DD HH:MM>; Finished <YYYY-MM-DD HH:MM or "-">; Plan rounds <n or "-">; Change rounds <n or "-">; Owner steps <passed>/<total or "-">

   **Verification Status**: <check $SCRATCH/reports/verification-findings.md and set to "Not Verified", "Verified - No Issues", "Verified - Issues Found", or "N/A"; docs-only change → the newest $SCRATCH/reports/review-*.md instead: "Reviewed (docs) - no open findings" or "Reviewed (docs) - findings open"; REVIEW-exempt tiny docs diff (self-check) → "Reviewed (docs) - self-check">
   **Pushed**: <"Yes (<short hash>)" if `git status -sb` shows nothing ahead of origin, "With this commit" for a one-commit finish (see `finalize-task`), "N/A" if the repo has no remote, otherwise "No">
   **Deployed**: <"Yes (<version or hash>)" only from owner-provided output of the confirm command (`$PROJ/docs/ki/conventions.md` → Deploy), "Not needed" for changes outside the paths that need a deploy or when Deploy is `none`, otherwise "No">
   **Status**: <"In progress" or "Done" (Done only via `finalize-task`)>
   ```

   Cycle guidance: keep the original Started time when updating an entry; set Finished only when Status becomes Done; count owner test steps only for this task.

4. **Check Verification Status**:
   - Check if `$SCRATCH/reports/verification-findings.md` exists
   - If it exists, read it to determine verification status:
     - If file doesn't exist or is older than the work session: set to "Not Verified"
     - If Critical or High severity issues found: set to "Verified - Issues Found"
     - If only Medium/Low/Style issues or no issues: set to "Verified - No Issues"
     - If no verification was relevant (e.g., no code changes): set to "N/A"
   - Only docs or *.md changed → the `reviewer` skill ran instead of code-reviewer (no verification-findings.md): read the newest `$SCRATCH/reports/review-*.md` → no findings: "Reviewed (docs) - no open findings"; findings listed: "Reviewed (docs) - findings open"; no report: "Not Verified" — unless REVIEW exempted the change as a tiny docs diff (self-check, HANDOFF `skipped — tiny docs diff`): "Reviewed (docs) - self-check"
   - Determine "Pushed": run `git status -sb`; "Yes (<hash>)" only when the branch is not ahead of origin and the tree is clean
   - Determine "Deployed": never assume; use only output the owner pasted this session from the confirm command in `$PROJ/docs/ki/conventions.md` → Deploy, and only when it shows the pushed commit or version is the deployed one

5. **Write to Work Log**:
   - Read the current `$PROJ/docs/work-log.md` to understand the latest entry
   - Same task as the newest entry (same objective, work continues): update that entry in place (new time in the header, merged Walkthrough, Evidence and TODOs) instead of adding a second entry for it. New task: add the new entry at the top of the file (newest first)
   - Never copy an open `[ ]` item into two entries
   - Keep current state only (`~/agent-setup/workflow.md` LOG): finished entries are archived, not deleted (step 6)
   - Preserve the exact formatting (spacing, bolding, list style)
   - Ensure markdown syntax is valid
   - No secrets or private data (`$PROJ/docs/ki/conventions.md` → Secrets): never write real tokens, passwords, keys or emails; describe them ("rotated the API token of service X")

6. **Archive Finished Entries** (keeps `$PROJ/docs/work-log.md` short, ~150 lines):
   - Run `~/agent-setup/scripts/archive-work-log.sh` (dry run). It lists entries with no open `- [ ]` item, except the newest entry
   - If the dry run lists entries, run it with `--apply` without asking — the move is reversible, nothing is lost — and report the moved entries in the confirmation
   - An open TODO in an old entry is never dropped silently: carry it into the newest entry, or mark it `[x]` with evidence or as dropped by the owner, then re-run
   - The script moves entries unchanged to `$PROJ/docs/work-log-archive/YYYY-MM.md` (newest first); do not copy entries by hand

7. **Output Confirmation**:
   - Confirm the entry was added
   - Walkthrough: always print a plain-English summary of the task's changes for the owner (`~/agent-setup/workflow.md` OWNER-CHAT) — what was done and why, problems hit and how they were solved; scale to the entry: a small save gets a few lines, a finished task gets the full picture
   - If the task is finished, use `finalize-task`; this procedure does not mark Status Done
   - Otherwise briefly say what is missing (open TODOs, not pushed, not deployed, unverified), and end the message with a ready prompt for a later session, in its own code block: `/resume-task <work-log entry title> — next: <the next step>` (e.g. `next: owner test step 2 on mini`)
   - Do not output the full entry (user can read the file)

## Plan approved, not started

The owner approves a plan (`planned-mode.md`) → write one work-log line before implementation starts — the task, the plan link, "approved, not started" — whether implementation continues in this session or a later one. No other cases.

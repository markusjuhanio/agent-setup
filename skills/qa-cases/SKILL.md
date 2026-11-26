---
name: qa-cases
description: >-
  Turn a planned task's test material into a manual QA case list that pastes into Jira.
  Triggers: "qa cases", "testitapaukset" — during or after a planned task, before
  Finalize deletes the plan.
---
# QA Cases

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (never a git repo — `projects/` is git-ignored). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. Plan file: the one named under **Plan** in the newest `$PROJ/docs/work-log.md` entry (native under `~/.devin/plans/`, fallback under `$SCRATCH/plans/`); reports: `$SCRATCH/reports/`.

Input — read the plan file and the task's tests:
- "Manual Verification" → the positive cases
- Success Criteria and Limits → more cases, and the edge of what is covered
- the plan's Automated Tests section and the test files the change added → case ideas; a case that only repeats an automated test adds nothing for a manual run

No plan named in the work log → ask which task before writing.

Output — one file `$SCRATCH/reports/qa-<slug>.md` (`<slug>` = the plan file's slug; git-ignored, never committed), linked per LINKS. Plain markdown that pastes into Jira as is. One block per case:

    ### <title>
    - Type: positive | negative | edge
    - Preconditions: <environment, access, data — or "none">
    - Steps:
      1. <one action each>
    - Expected: <what the owner should see>

Add the negative and edge cases the plan implies but does not test — wrong input, missing file, no permission — marked `not run` in the Type line, since nobody ran them.

Same rules as the plan's owner sections (`planned-mode.md`, OWNER-CHAT): plain English, real values (no `<placeholder>` tokens), no secrets (`$PROJ/docs/ki/conventions.md` → Secrets), no internal names — say what the thing does, not its function or variable name.

Chat gets a short summary plus the report link.

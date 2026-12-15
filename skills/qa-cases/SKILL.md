---
name: qa-cases
description: >-
  Turn a planned task's test material into a manual QA case list that pastes into Jira.
  Triggers: "qa cases", "testitapaukset" — during or after a planned task.
---

# QA Cases

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs). Plan file: the Antigravity plan artifact named under **Plan** in the newest `$PROJ/docs/work-log.md` entry.

Input — read the plan artifact and the task's tests:

- `Verification` → `Manual` → the positive cases
- `Proposed Changes` (including limits and rollback notes) → more cases, and the edge of what is covered
- `Verification` → `Automated` and the test files the change added → case ideas; a case that only repeats an automated test adds nothing for a manual run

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

## Output Confirmation

- Keep the chat message compact per `~/agent-workflow/workflow.md` OWNER-CHAT. Full test steps and preconditions stay in the `.md` report file.
- Report the case counts by type (positive, negative, edge) and how many are marked `not run`.
- Link the report file with a clickable `file://` path per LINKS.
- Highlight any non-trivial negative or edge case in plain, everyday language without jargon:
  - State what could go wrong and why it matters.
  - If a scenario is complex, explain it step by step with a short concrete example so the owner understands it at a glance without opening the report.

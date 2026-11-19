---
name: decision-report
description: >-
  An expensive model makes a design decision once; a cheaper model plans and implements it later.
  Report only — no code, no plan, no implementation. Triggers: "decision report", "päätösraportti".
---
# Decision Report

Paths: repo = the cwd's git toplevel. `$PROJ` = repo root if it has `docs/ki/conventions.md`, else `~/agent-setup/projects/<repo basename>` (may be its own git repo → `git -C`). `$SCRATCH` = `repo/.agents/` in-repo (git-ignored), `$PROJ/` off-repo. In-repo `$PROJ` is the code repo — not a second git repo. Decision reports are durable, tracked docs: `$PROJ/docs/plans/decisions/<YYYY-MM-DD>-<slug>.md`.

Report only — no code changes, no plan file, no plan review, no implementation. The report holds:

- the question in one line
- the current state with concrete examples (file:line)
- at most three options — one may be "keep as is" — each with cost, risk, what it makes easier
- the recommendation and the reason
- open questions for the owner
- what could not be verified

Write the report to the decisions path, plain language per OWNER-CHAT; chat gets a short summary plus the link, ending with the handoff line: "To implement: new session, cheaper model: plan from decision <path>." Scheduled follow-up work is recorded in `$PROJ/docs/plans/roadmap.md` (the work order).

Draft mode — the owner adds "draft" (e.g. `/decision-report draft …`): write the report to `$SCRATCH/reports/decision-<slug>.md` instead, skip the change review, do not commit. Handoff line: "To finish: new session, SWE-2 Flash Max: review <path>, move it into place and commit."
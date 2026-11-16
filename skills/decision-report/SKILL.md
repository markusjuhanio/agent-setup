---
name: decision-report
description: >-
  An expensive model makes a design decision once; a cheaper model plans and implements it later.
  Report only — no code, no plan, no implementation. Triggers: "decision report", "päätösraportti".
---
# Decision Report

Paths: code repo = the cwd's git toplevel. Durable docs `$PROJ`: the repo has `docs/ki/conventions.md` → the repo root itself (its `docs/` is tracked); else `~/agent-setup/projects/<repo name>` (`<repo name>` = basename of `git rev-parse --show-toplevel`; may be its own git repo — then `git -C "$PROJ"` reaches it). Scratch `$SCRATCH`: in-repo mode → `<repo>/.agents/` (git-ignored); off-repo mode → `$PROJ/` — holds `plans/`, `reports/`, `.review-ok`. In in-repo mode `$PROJ` is the code repo: do not run its git commands as a second repo. Decision reports are durable, tracked docs: `$PROJ/docs/plans/decisions/<YYYY-MM-DD>-<slug>.md`.

Report only — no code changes, no plan file, no plan review, no implementation. The report holds:

- the question in one line
- the current state with concrete examples (file:line)
- at most three options — one may be "keep as is" — each with cost, risk, what it makes easier
- the recommendation and the reason
- open questions for the owner
- what could not be verified

Write the report to the decisions path, plain language per OWNER-CHAT; chat gets a short summary plus the link, ending with the handoff line: "To implement: new session, cheaper model: plan from decision <path>."

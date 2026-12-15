---
name: decision-report
description: >-
  An expensive model makes a design decision once; a cheaper model plans and implements it later.
  Report only — no code, no plan, no implementation. Triggers: "decision report", "päätösraportti".
---

# Decision Report

Paths: per `~/agent-workflow/workflow.md` ROOTS (`$PROJ`, `$SCRATCH`, KIs, work log, reports, owner docs). Decision reports are durable, tracked docs: `$PROJ/docs/plans/decisions/<YYYY-MM-DD>-<slug>.md`.

Report only — no code changes, no plan file, no plan review, no implementation. The report holds:

- the question in one line
- the current state with concrete examples (file:line)
- at most three options — one may be "keep as is" — each with cost, risk, what it makes easier
- the recommendation and the reason
- open questions for the owner
- what could not be verified

Write the report to the decisions path, plain language per OWNER-CHAT. Scheduled follow-up work is recorded in the work order.

Draft mode — the owner adds "draft" (e.g. `/decision-report draft …`): write the report to `$SCRATCH/reports/decision-<slug>.md` instead, skip the change review, and do not commit.

## Output Confirmation

- Keep the chat message compact per `~/agent-workflow/workflow.md` OWNER-CHAT. Full details, option comparisons, code snippets, and `file:line` evidence stay in the `.md` report file.
- State the recommended option, number of options compared, and count of open questions or unverified items.
- Link the report file with a clickable `file://` path per LINKS.
- Report review rounds and result with a clickable `file://` link to the review report per LINKS (in draft mode, state that change review was skipped).
- Explain the recommendation and any non-trivial trade-off, risk, or open question in plain, everyday language without jargon:
  - State what the problem or choice is and why it matters.
  - If a trade-off or mechanism is complex, explain it step by step with a short concrete example so the owner understands it at a glance without opening the report.
- End with the handoff line:
  - Normal mode: "To implement: new session, cheaper model: implement decision <path>."
  - Draft mode: "To finish: new session — review <path>, move it into place and commit."
